#!/usr/bin/env bash
set -euo pipefail

image=${1:?Usage: smoke-test.sh IMAGE}
container="sls-srtla-smoke-$$"
volume="sls-srtla-smoke-$$"
# Test-only credential, never a production secret.
admin_key="ak_smoke_test_only_0123456789abcdef"
created=0
config=$(mktemp)
cleanup() {
    local status=$?
    if (( created )); then
        if (( status != 0 )); then docker logs "$container" >&2 || true; fi
        docker rm -f "$container" >/dev/null 2>&1 || true
    fi
    docker volume rm "$volume" >/dev/null 2>&1 || true
    rm -f "$config"
}
trap cleanup EXIT

docker run --rm "$image" --print-config > "$config"
# Verify the resolved configuration, not just the TOML syntax.
for setting in 'max_streams = 16384' 'max_sessions_per_player_key = 16384' \
    'max_groups_per_source = 16384' 'max_connections = 65536' \
    'rate_limit = 100000' 'rate_limit_stats = 100000' \
    'ban_after_wrong_keys = 1000' 'long_key_length = 0' 'keys = "masked"'; do
    grep -Fxq "$setting" "$config"
done
revision=$(docker run --rm --entrypoint cat "$image" /usr/local/share/licenses/sls-srtla/REVISION)
[[ "$revision" =~ ^[0-9a-f]{40}$ ]]
echo "Testing upstream revision $revision"

docker volume create "$volume" >/dev/null
docker run -d --name "$container" -p 127.0.0.1::8080 \
    -v "$volume:/var/lib/sls" -e "SLS_ADMIN_KEY=$admin_key" "$image" >/dev/null
created=1
ready() {
    # Docker can assign a different ephemeral host port on every start.
    base="http://$(docker port "$container" 8080/tcp)"
    echo "Waiting for HTTP readiness at $base"
    for ((attempt=0; attempt<60; attempt++)); do
        if curl --noproxy '*' -fsS --max-time 3 "$base/readyz" >/dev/null 2>&1; then return; fi
        if [[ "$(docker inspect -f '{{.State.Running}}' "$container")" != true ]]; then return 1; fi
        sleep 1
    done
    echo "Server did not become ready at $base" >&2
    return 1
}
api() {
    curl --noproxy '*' -fsS --max-time 10 -H "Authorization: Bearer $admin_key" "$@"
}
stats() {
    curl --noproxy '*' -fsS --max-time 10 "$base/stats?key=$1"
}
ready
curl --noproxy '*' -fsS --max-time 10 "$base/healthz" | jq -e '.status == "ok" and .schema == "stats.v1"'
curl --noproxy '*' -fsS --max-time 10 "$base/metrics" >/dev/null
api "$base/api/v1/server" | jq -e '.srtla.enabled == true'
[[ "$(curl --noproxy '*' -sS --max-time 10 -o /dev/null -w '%{http_code}' "$base/api/v1/streams")" == 401 ]]
[[ "$(curl --noproxy '*' -sS --max-time 10 -o /dev/null -w '%{http_code}' "$base/stats")" == 404 ]]

stream=$(api -X POST -H 'Content-Type: application/json' -d '{"name":"Container smoke test"}' "$base/api/v1/streams")
id=$(jq -er '.id' <<< "$stream")
publisher=$(jq -er '.publisher_key | select(startswith("live_"))' <<< "$stream")
player=$(jq -er '.player_keys[0] | select(startswith("play_"))' <<< "$stream")
stream_stats=$(jq -er '.stats_key | select(startswith("sts_"))' <<< "$stream")
player_stats=$(jq -er --arg player "$player" '.player_stats_keys[$player] | select(startswith("sts_"))' <<< "$stream")
for key in "$stream_stats" "$player_stats" "$player"; do
    # Stats must never reveal the publisher key or the internal stream id.
    stats "$key" | jq -e --arg publisher "$publisher" --arg id "$id" '.schema == "stats.v1" and .publisher_connected == false and (has("publisher") | not) and (has("stream_id") | not) and ([.. | strings] | (index($publisher) == null and index($id) == null))'
done
curl --noproxy '*' -fsS --max-time 10 "$base/stats?key=$stream_stats&slsstats" | jq -e '.status == "ok" and .publishers == {}'
curl --noproxy '*' -fsS --max-time 10 "$base/stats?key=$stream_stats&openirlstats" | jq -e '.status == "ok" and (has("publisher") | not)'
rotated=$(api -X POST "$base/api/v1/streams/$id/players/$player/rotate-stats-key" | jq -er '.stats_key')
[[ "$rotated" != "$player_stats" ]]
[[ "$(curl --noproxy '*' -sS --max-time 10 -o /dev/null -w '%{http_code}' "$base/stats?key=$player_stats")" == 404 ]]
stats "$rotated" | jq -e '.schema == "stats.v1"'

# The compatibility options are off in the bundled configuration.
legacy_stats() {
    curl --noproxy '*' -sS --max-time 10 -o /dev/null -w '%{http_code}' "$base/stats/$1"
}
api "$base/api/v1/server" | jq -e '.capabilities.legacy_publisher_aliases.enabled == false'
[[ "$(legacy_stats "$player")" == 404 ]]

docker stop -t 30 "$container" >/dev/null
[[ "$(docker inspect -f '{{.State.ExitCode}}' "$container")" == 0 ]]
docker start "$container" >/dev/null
ready
api "$base/api/v1/streams/$id" | jq -e --arg publisher "$publisher" --arg player "$player" '.publisher_key == $publisher and (.player_keys | index($player) != null)'
stats "$stream_stats" | jq -e '.schema == "stats.v1"'
stats "$rotated" | jq -e '.schema == "stats.v1"'
docker stop -t 30 "$container" >/dev/null
[[ "$(docker inspect -f '{{.State.ExitCode}}' "$container")" == 0 ]]

# The same volume again with the compatibility options on.
docker run --rm "$image" --print-config \
    | sed -e 's/^legacy_publisher_aliases = .*/legacy_publisher_aliases = true/' \
          -e 's/^legacy_stats_mode = .*/legacy_stats_mode = "legacy_sls_1_5"/' > "$config"
chmod 644 "$config"
docker rm "$container" >/dev/null
docker run -d --name "$container" -p 127.0.0.1::8080 -v "$volume:/var/lib/sls" \
    -v "$config:/etc/sls-srtla/config.toml:ro" "$image" >/dev/null
ready
api "$base/api/v1/server" | jq -e '.capabilities.legacy_publisher_aliases.enabled == true'
api -X POST -H 'Content-Type: application/json' -d '{"alias":"srt-handy/live_smoke_test"}' \
    "$base/api/v1/streams/$id/publisher-aliases" >/dev/null
[[ "$(legacy_stats "$player")" == 200 ]]
[[ "$(legacy_stats unknown_player)" == 404 ]]
docker stop -t 30 "$container" >/dev/null
[[ "$(docker inspect -f '{{.State.ExitCode}}' "$container")" == 0 ]]
docker run --rm -v "$volume:/var/lib/sls" "$image" --check

# The same options from the environment, with and without the admin key.
settings() {
    docker run --rm "$@" "$image" --print-config | grep -E '^legacy_(publisher_aliases|stats_mode) = '
}
wanted=$'legacy_publisher_aliases = true\nlegacy_stats_mode = "legacy_sls_1_0"'
options=(-e SLS_LEGACY_PUBLISHER_ALIASES=true -e SLS_LEGACY_STATS_MODE=legacy_sls_1_0)
[[ "$(settings "${options[@]}")" == "$wanted" ]]
[[ "$(settings "${options[@]}" -e "SLS_ADMIN_KEY=$admin_key")" == "$wanted" ]]
# They win over a mounted file; empty values leave it alone.
mount=(-v "$config:/etc/sls-srtla/config.toml:ro")
[[ "$(settings "${mount[@]}" -e SLS_LEGACY_PUBLISHER_ALIASES=false)" \
    == $'legacy_publisher_aliases = false\nlegacy_stats_mode = "legacy_sls_1_5"' ]]
[[ "$(settings "${mount[@]}" -e SLS_LEGACY_PUBLISHER_ALIASES= -e SLS_LEGACY_STATS_MODE=)" \
    == $'legacy_publisher_aliases = true\nlegacy_stats_mode = "legacy_sls_1_5"' ]]
for bad in SLS_LEGACY_PUBLISHER_ALIASES=yes SLS_LEGACY_STATS_MODE=1.5; do
    status=0
    docker run --rm -e "$bad" "$image" --print-config >/dev/null 2>&1 || status=$?
    [[ "$status" == 78 ]]
done
docker rm "$container" >/dev/null
docker run -d --name "$container" -p 127.0.0.1::8080 -v "$volume:/var/lib/sls" \
    "${options[@]}" "$image" >/dev/null
ready
api "$base/api/v1/server" | jq -e '.capabilities.legacy_publisher_aliases.enabled == true and .capabilities.legacy_stats.mode == "legacy_sls_1_0"'
docker stop -t 30 "$container" >/dev/null
[[ "$(docker inspect -f '{{.State.ExitCode}}' "$container")" == 0 ]]
echo "Container smoke test passed."

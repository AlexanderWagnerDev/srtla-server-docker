#!/usr/bin/env bash
set -euo pipefail

image=${1:?Usage: smoke-test.sh IMAGE}
container="sls-legacy-smoke-$$"
volume="sls-legacy-smoke-$$"
# Test-only key, stored as a hash in the isolated test database.
admin_key="legacy_smoke_test_only_0123456789"
created=0
cleanup() {
    local status=$?
    if (( created )); then
        if (( status != 0 )); then docker logs "$container" >&2 || true; fi
        docker rm -f "$container" >/dev/null 2>&1 || true
    fi
    docker volume rm "$volume" >/dev/null 2>&1 || true
}
trap cleanup EXIT

docker volume create "$volume" >/dev/null
# The legacy image runs SLS as uid 3001 and expects a writable data directory.
docker run --rm --entrypoint sh --mount "type=volume,source=$volume,target=/var/lib/sls,volume-nocopy" "$image" \
    -c 'chown sls:sls /var/lib/sls && chmod 755 /var/lib/sls'
docker run -d --name "$container" -p 127.0.0.1::8080 \
    --mount "type=volume,source=$volume,target=/var/lib/sls,volume-nocopy" "$image" >/dev/null
created=1
ready() {
    # Docker can assign a different ephemeral host port on every start.
    base="http://$(docker port "$container" 8080/tcp)"
    echo "Waiting for HTTP readiness at $base"
    for ((attempt=0; attempt<60; attempt++)); do
        if curl --noproxy '*' -fsS --max-time 3 "$base/health" 2>/dev/null |
            jq -e '.status == "ok" and .service == "srt-live-server"' >/dev/null; then return; fi
        if [[ "$(docker inspect -f '{{.State.Running}}' "$container")" != true ]]; then return 1; fi
        sleep 1
    done
    echo "Legacy server did not become ready at $base" >&2
    return 1
}
api() {
    curl --noproxy '*' -fsS --max-time 10 -H "Authorization: Bearer $admin_key" "$@"
}
ready
# Check the actual configured persistent database, not a fallback database.
docker exec "$container" sh -ec 'test -s /var/lib/sls/streams.db'
hash=$(printf '%s' "$admin_key" | sha256sum | cut -d ' ' -f 1)
docker exec -u sls "$container" sqlite3 -bail -cmd '.timeout 5000' /var/lib/sls/streams.db \
    "INSERT INTO api_keys (key_hash, name, permissions) VALUES ('$hash', 'Smoke test', 'admin');"
[[ "$(curl --noproxy '*' -sS --max-time 10 -o /dev/null -w '%{http_code}' "$base/api/stream-ids")" == 401 ]]
api "$base/api/stream-ids" | jq -e '.status == "success" and (.data | type == "array")'
api -X POST -H 'Content-Type: application/json' \
    -d '{"publisher":"live_smoke","player":"play_smoke","description":"Container smoke test"}' \
    "$base/api/stream-ids" | jq -e '.status == "success"'
assert_stream() {
    api "$base/api/stream-ids" | jq -e '.status == "success" and any(.data[]; .publisher == "live_smoke" and .player == "play_smoke")'
}
assert_stream
curl --noproxy '*' -fsS --max-time 10 "$base/stats/play_smoke" | jq -e '.status == "ok" and (has("publisher") | not)'
curl --noproxy '*' -fsS --max-time 10 "$base/stats/play_smoke?legacy=1" | jq -e '.status == "ok" and .publishers == {}'
[[ "$(curl --noproxy '*' -sS --max-time 10 -o /dev/null -w '%{http_code}' "$base/stats/nonexistent_smoke")" == 404 ]]
docker stop -t 30 "$container" >/dev/null
docker start "$container" >/dev/null
ready
assert_stream
api -X DELETE "$base/api/stream-ids/play_smoke" | jq -e '.status == "success"'
[[ "$(curl --noproxy '*' -sS --max-time 10 -o /dev/null -w '%{http_code}' "$base/stats/play_smoke")" == 404 ]]
docker stop -t 30 "$container" >/dev/null
echo "Legacy container smoke test passed."

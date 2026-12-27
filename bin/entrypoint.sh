#!/bin/sh
# Entrypoint for the srtla-server image: prepares the data volume and the
# environment settings, then runs sls-srtla as the unprivileged sls user.
set -eu

# Pass leading flags to sls-srtla.
if [ "${1#-}" != "$1" ]; then
    set -- sls-srtla "$@"
fi

if [ "$1" != "sls-srtla" ]; then
    exec "$@"
fi

# The compatibility options without a custom configuration file; empty is unset.
legacy_aliases=${SLS_LEGACY_PUBLISHER_ALIASES:-}
legacy_stats=${SLS_LEGACY_STATS_MODE:-}
case "$legacy_aliases" in
    ''|true|false) ;;
    *)
        echo "entrypoint: SLS_LEGACY_PUBLISHER_ALIASES must be true or false" >&2
        exit 78
        ;;
esac
case "$legacy_stats" in
    ''|disabled|legacy_sls_1_5|legacy_sls_1_0) ;;
    *)
        echo "entrypoint: SLS_LEGACY_STATS_MODE must be disabled, legacy_sls_1_5 or legacy_sls_1_0" >&2
        exit 78
        ;;
esac

if [ "$(id -u)" != "0" ]; then
    if [ -n "$legacy_aliases$legacy_stats" ]; then
        echo "entrypoint: SLS_LEGACY_* requires the root entrypoint; use [compatibility] in the config for non-root runs" >&2
        exit 78
    fi
    if [ -n "${SLS_ADMIN_KEY:-}" ]; then
        echo "entrypoint: SLS_ADMIN_KEY requires the root entrypoint; use database.admin_key_file for non-root runs" >&2
        exit 78
    fi
    exec "$@"
fi

data_dir=/var/lib/sls
mkdir -p "$data_dir"
# Older SLS images ran as nobody; hand an existing volume to the sls user.
find "$data_dir" \! -user sls -exec chown sls:sls {} +

# Seed the admin API key only when the database holds no API key yet.
if [ -n "${SLS_ADMIN_KEY:-}" ] && [ "${#SLS_ADMIN_KEY}" -lt 24 ]; then
    echo "entrypoint: SLS_ADMIN_KEY must be at least 24 characters" >&2
    exit 78
fi

if [ -n "${SLS_ADMIN_KEY:-}$legacy_aliases$legacy_stats" ]; then
    # A CLI config path would override SLS_CONFIG and bypass the generated file.
    for arg in "$@"; do
        case "$arg" in
            -c*|--config|--config=*)
                echo "entrypoint: with SLS_ADMIN_KEY or SLS_LEGACY_*, select the config via SLS_CONFIG, not --config/-c" >&2
                exit 78
                ;;
            *)
                ;;
        esac
    done

    source_config=${SLS_CONFIG:-/etc/sls-srtla/config.toml}
    runtime_dir=/run/sls-srtla
    mkdir -p "$runtime_dir"
    chown root:sls "$runtime_dir"
    chmod 750 "$runtime_dir"

    # Let the server parse arbitrary TOML and serialize its effective config.
    # Only edit the canonical output, never the mounted source or its comments.
    if ! (
        umask 077
        su-exec sls:sls sls-srtla --config "$source_config" --print-config \
            > "$runtime_dir/config.original.toml" &&
        awk -v admin="${SLS_ADMIN_KEY:+1}" -v aliases="$legacy_aliases" -v stats="$legacy_stats" '
            /^\[/ { section = $0 }
            admin && section == "[database]" && /^admin_key_file[[:space:]]*=/ { conflict = 1 }
            aliases && section == "[compatibility]" && /^legacy_publisher_aliases[[:space:]]*=/ {
                $0 = "legacy_publisher_aliases = " aliases
                aliases_set++
            }
            stats && section == "[compatibility]" && /^legacy_stats_mode[[:space:]]*=/ {
                $0 = "legacy_stats_mode = \"" stats "\""
                stats_set++
            }
            { print }
            admin && $0 == "[database]" {
                print "admin_key_file = \"/run/sls-srtla/admin_key\""
                admin_set++
            }
            END {
                if (conflict || (admin && admin_set != 1) || (aliases && aliases_set != 1) ||
                    (stats && stats_set != 1)) exit 1
            }
        ' "$runtime_dir/config.original.toml" > "$runtime_dir/config.toml" &&
        printf '%s\n' "${SLS_ADMIN_KEY:-}" > "$runtime_dir/admin_key" &&
        chmod 600 "$runtime_dir/config.toml" "$runtime_dir/admin_key" &&
        chown sls:sls "$runtime_dir/config.toml" "$runtime_dir/admin_key" &&
        su-exec sls:sls sls-srtla --config "$runtime_dir/config.toml" --print-config \
            > /dev/null
    ); then
        rm -f "$runtime_dir/config.original.toml" "$runtime_dir/config.toml"
        echo "entrypoint: cannot apply SLS_ADMIN_KEY or SLS_LEGACY_*; use valid TOML, with SLS_ADMIN_KEY without an existing database.admin_key_file" >&2
        exit 78
    fi
    rm -f "$runtime_dir/config.original.toml"
    export SLS_CONFIG="$runtime_dir/config.toml"
    unset SLS_ADMIN_KEY SLS_LEGACY_PUBLISHER_ALIASES SLS_LEGACY_STATS_MODE
fi

exec su-exec sls:sls "$@"

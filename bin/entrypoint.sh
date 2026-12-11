#!/bin/sh
# Entrypoint for the srtla-server image: prepares the data volume and the
# optional admin key, then runs sls-srtla as the unprivileged sls user.
set -eu

# Pass leading flags to sls-srtla.
if [ "${1#-}" != "$1" ]; then
    set -- sls-srtla "$@"
fi

if [ "$1" != "sls-srtla" ]; then
    exec "$@"
fi
if [ "$(id -u)" != "0" ]; then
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
if [ -n "${SLS_ADMIN_KEY:-}" ]; then
    if [ "${#SLS_ADMIN_KEY}" -lt 24 ]; then
        echo "entrypoint: SLS_ADMIN_KEY must be at least 24 characters" >&2
        exit 78
    fi
    # A CLI config path would override SLS_CONFIG and bypass the generated file.
    for arg in "$@"; do
        case "$arg" in
            -c*|--config|--config=*)
                echo "entrypoint: with SLS_ADMIN_KEY, select the config via SLS_CONFIG, not --config/-c" >&2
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
        awk '
            /^\[/ { in_database = ($0 == "[database]") }
            in_database && /^admin_key_file[[:space:]]*=/ { conflict = 1 }
            { print }
            $0 == "[database]" {
                print "admin_key_file = \"/run/sls-srtla/admin_key\""
                found++
            }
            END { if (found != 1 || conflict) exit 1 }
        ' "$runtime_dir/config.original.toml" > "$runtime_dir/config.toml" &&
        printf '%s\n' "$SLS_ADMIN_KEY" > "$runtime_dir/admin_key" &&
        chmod 600 "$runtime_dir/config.toml" "$runtime_dir/admin_key" &&
        chown sls:sls "$runtime_dir/config.toml" "$runtime_dir/admin_key" &&
        su-exec sls:sls sls-srtla --config "$runtime_dir/config.toml" --print-config \
            > /dev/null
    ); then
        rm -f "$runtime_dir/config.original.toml" "$runtime_dir/config.toml"
        echo "entrypoint: cannot apply SLS_ADMIN_KEY; use valid TOML without an existing database.admin_key_file" >&2
        exit 78
    fi
    rm -f "$runtime_dir/config.original.toml"
    export SLS_CONFIG="$runtime_dir/config.toml"
    unset SLS_ADMIN_KEY
fi

exec su-exec sls:sls "$@"

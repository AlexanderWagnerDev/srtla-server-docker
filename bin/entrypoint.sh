#!/bin/sh
# Entrypoint for the srtla-server image: prepares the data volume and the
# optional admin key, then runs sls-srtla as the unprivileged sls user.
set -eu

# `docker run image --check` passes flags to sls-srtla.
if [ "${1#-}" != "$1" ]; then
    set -- sls-srtla "$@"
fi

if [ "$1" != "sls-srtla" ] || [ "$(id -u)" != "0" ]; then
    exec "$@"
fi

data_dir=/var/lib/sls
mkdir -p "$data_dir"
# Older SLS images ran as `nobody`; hand an existing volume to the sls user.
find "$data_dir" \! -user sls -exec chown sls:sls {} +

# SLS_ADMIN_KEY seeds the admin API key on the first start (when the database
# holds no API key yet). Without it, sls-srtla generates one and prints it to
# the container log once.
if [ -n "${SLS_ADMIN_KEY:-}" ]; then
    if [ "${#SLS_ADMIN_KEY}" -lt 24 ]; then
        echo "entrypoint: SLS_ADMIN_KEY must be at least 24 characters" >&2
        exit 78
    fi
    runtime_dir=/run/sls-srtla
    mkdir -p "$runtime_dir"
    chown sls:sls "$runtime_dir"
    chmod 700 "$runtime_dir"
    (umask 077 && printf '%s\n' "$SLS_ADMIN_KEY" > "$runtime_dir/admin_key")
    chown sls:sls "$runtime_dir/admin_key"
    if [ "${SLS_CONFIG:-}" = "/etc/sls-srtla/config.toml" ]; then
        sed 's|^# admin_key_file = |admin_key_file = |' /etc/sls-srtla/config.toml \
            > "$runtime_dir/config.toml"
        chmod 644 "$runtime_dir/config.toml"
        export SLS_CONFIG="$runtime_dir/config.toml"
    else
        echo "entrypoint: custom SLS_CONFIG in use; set database.admin_key_file = \"$runtime_dir/admin_key\" there" >&2
    fi
    unset SLS_ADMIN_KEY
fi

exec su-exec sls:sls "$@"

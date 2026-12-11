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
    # Run with a copy of the configuration that points database.admin_key_file
    # at the key, whether it is the bundled file or a mounted one.
    config="${SLS_CONFIG:-/etc/sls-srtla/config.toml}"
    if [ ! -r "$config" ]; then
        echo "entrypoint: cannot read configuration $config" >&2
        exit 78
    fi
    if grep -Eq '^[[:space:]]*admin_key_file[[:space:]]*=' "$config"; then
        echo "entrypoint: SLS_ADMIN_KEY is set but $config already sets database.admin_key_file; use one of them" >&2
        exit 78
    fi
    key_line="admin_key_file = \"$runtime_dir/admin_key\""
    (
        umask 077
        if grep -Eq '^[[:space:]]*\[database\][[:space:]]*(#.*)?$' "$config"; then
            awk -v line="$key_line" '{ print } /^[[:space:]]*\[database\][[:space:]]*(#.*)?$/ { print line }' "$config"
        else
            cat "$config"
            printf '\n[database]\n%s\n' "$key_line"
        fi > "$runtime_dir/config.toml"
    )
    chown sls:sls "$runtime_dir/config.toml"
    export SLS_CONFIG="$runtime_dir/config.toml"
    unset SLS_ADMIN_KEY
fi

exec su-exec sls:sls "$@"

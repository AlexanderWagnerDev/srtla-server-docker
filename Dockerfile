FROM alexanderwagnerdev/alpine:builder AS sls-builder

# sls-srtla: SRT Live Server with integrated SRTLA, one Rust binary built on
# unmodified Haivision libsrt (vendored in the source tree).
ARG SLS_SRTLA_REPO=https://github.com/AlexanderWagnerDev/sls-srtla.git
# Branch, tag or full SHA-1 commit id. Default builds use upstream main.
ARG SLS_SRTLA_REF=main

WORKDIR /tmp

RUN apk update && \
    apk upgrade && \
    apk add --no-cache build-base cargo cmake git linux-headers openssl-dev rust && \
    git config --global http.version HTTP/1.1 && \
    rm -rf /var/cache/apk/*

RUN for attempt in 1 2 3; do \
        rm -rf /tmp/sls-srtla; \
        if git init -q --object-format=sha1 /tmp/sls-srtla && \
           git -C /tmp/sls-srtla fetch -q --depth 1 "${SLS_SRTLA_REPO}" "${SLS_SRTLA_REF}" && \
           git -C /tmp/sls-srtla checkout -q FETCH_HEAD; then \
            break; \
        fi; \
        if [ "${attempt}" -eq 3 ]; then \
            exit 1; \
        fi; \
        sleep $((attempt * 5)); \
    done

WORKDIR /tmp/sls-srtla

RUN rustc --version && cargo build --release --locked --bin sls-srtla && \
    install -D -m 755 target/release/sls-srtla /tmp/install/usr/local/bin/sls-srtla && \
    mkdir -p /tmp/install/usr/local/share/licenses/sls-srtla/libsrt && \
    git rev-parse HEAD > /tmp/install/usr/local/share/licenses/sls-srtla/REVISION && \
    cp LICENSE LICENSING.md /tmp/install/usr/local/share/licenses/sls-srtla/ && \
    cp LICENSES/* /tmp/install/usr/local/share/licenses/sls-srtla/ && \
    cp third_party/srt/LICENSE /tmp/install/usr/local/share/licenses/sls-srtla/libsrt/LICENSE && \
    rm -rf /tmp/sls-srtla/target /root/.cargo/registry

FROM alexanderwagnerdev/alpine:latest

RUN apk update && \
    apk upgrade && \
    apk add --no-cache libatomic libcrypto3 libgcc libssl3 libstdc++ su-exec && \
    rm -rf /var/cache/apk/* && \
    adduser -D -H -u 3001 -s /sbin/nologin sls

COPY --from=sls-builder /tmp/install/ /

COPY --chmod=755 bin/entrypoint.sh /usr/local/bin/entrypoint.sh
COPY conf/config.toml /etc/sls-srtla/config.toml

RUN mkdir -p /var/lib/sls && \
    chown sls:sls /var/lib/sls && \
    chmod 755 /etc/sls-srtla && \
    chmod 644 /etc/sls-srtla/config.toml

ENV SLS_CONFIG=/etc/sls-srtla/config.toml \
    RUST_LOG=info \
    NO_COLOR=1 \
    SLS_HEALTHCHECK_URL=http://127.0.0.1:8080/readyz

# Reject invalid bundled configuration on every target before publishing.
RUN su-exec sls:sls sls-srtla --print-config > /dev/null

VOLUME ["/var/lib/sls"]

EXPOSE 4000/udp 4001/udp 5000/udp 8080/tcp

HEALTHCHECK --interval=30s --timeout=5s --start-period=20s --retries=3 \
    CMD wget -q -O /dev/null "$SLS_HEALTHCHECK_URL" || exit 1

STOPSIGNAL SIGTERM

ENTRYPOINT ["/usr/local/bin/entrypoint.sh"]
CMD ["sls-srtla"]

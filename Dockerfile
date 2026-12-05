FROM alexanderwagnerdev/alpine:builder AS sls-builder

WORKDIR /tmp

RUN apk update && \
    apk upgrade && \
    apk add --no-cache alpine-sdk cmake linux-headers openssl-dev spdlog spdlog-dev sqlite-dev tcl zlib-dev && \
    git config --global http.version HTTP/1.1 && \
    rm -rf /var/cache/apk/*

RUN for attempt in 1 2 3; do \
        rm -rf /tmp/cpp-httplib; \
        if git clone --depth 1 --branch v0.69.0 https://github.com/yhirose/cpp-httplib.git /tmp/cpp-httplib; then \
            break; \
        fi; \
        if [ "${attempt}" -eq 3 ]; then \
            exit 1; \
        fi; \
        sleep $((attempt * 5)); \
    done && \
    cp /tmp/cpp-httplib/httplib.h /usr/include/ && \
    rm -rf /tmp/cpp-httplib

RUN for attempt in 1 2 3; do \
        rm -rf /tmp/srt; \
        if git clone --depth 1 --branch v1.5.7+openirl.0 https://github.com/OpenIRL/srt.git /tmp/srt; then \
            break; \
        fi; \
        if [ "${attempt}" -eq 3 ]; then \
            exit 1; \
        fi; \
        sleep $((attempt * 5)); \
    done && \
    cmake -S /tmp/srt -B /tmp/srt \
          -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
          -DCMAKE_BUILD_TYPE=Release \
          -DENABLE_SHARED=ON && \
    make -C /tmp/srt -j$(nproc) && \
    make -C /tmp/srt install

COPY patches/sls-1.5.2-openirl-srt.patch /tmp/sls-openirl-srt.patch

RUN for attempt in 1 2 3; do \
        rm -rf /tmp/srt-live-server; \
        if git clone --depth 1 --branch 1.5.2 https://github.com/OpenIRL/srt-live-server.git /tmp/srt-live-server; then \
            break; \
        fi; \
        if [ "${attempt}" -eq 3 ]; then \
            exit 1; \
        fi; \
        sleep $((attempt * 5)); \
    done && \
    git -C /tmp/srt-live-server apply --check /tmp/sls-openirl-srt.patch && \
    git -C /tmp/srt-live-server apply /tmp/sls-openirl-srt.patch && \
    make -C /tmp/srt-live-server -j$(nproc) && \
    mkdir -p /tmp/image-licenses/openirl-srt /tmp/image-licenses/srt-live-server && \
    cp /tmp/srt/LICENSE /tmp/srt/LICENSE.AGPL /tmp/srt/LICENSING.md /tmp/image-licenses/openirl-srt/ && \
    cp /tmp/srt-live-server/LICENSE /tmp/image-licenses/srt-live-server/LICENSE

FROM alexanderwagnerdev/alpine:latest

RUN apk update && \
    apk upgrade && \
    apk add --no-cache coreutils libstdc++ openssl perl procps spdlog sqlite supervisor && \
    rm -rf /var/cache/apk/* && \
    adduser -D -u 3001 -s /bin/sh sls

COPY --from=sls-builder /tmp/srt-live-server/bin /usr/local/bin
COPY --from=sls-builder /usr/local/bin/srt-* /usr/local/bin
COPY --from=sls-builder /usr/local/lib/libsrt* /usr/local/lib
COPY --from=sls-builder /tmp/image-licenses/ /usr/local/share/licenses/
COPY --from=sls-builder /usr/include/httplib.h /usr/include/

COPY --chmod=755 bin/logprefix /bin/logprefix

COPY conf/sls.conf /etc/sls/
COPY conf/supervisord.conf /etc/supervisord.conf

RUN mkdir -p /etc/sls /var/lib/sls /tmp/sls && \
    chmod 755 /etc/sls /var/lib/sls /tmp/sls && \
    chmod 666 /etc/sls/sls.conf

EXPOSE 4000/udp 4001/udp 5000/udp 8080/tcp

CMD ["/usr/bin/supervisord", "--nodaemon", "--configuration", "/etc/supervisord.conf"]

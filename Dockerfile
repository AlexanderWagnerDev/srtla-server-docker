FROM alexanderwagnerdev/alpine:builder AS sls-builder

WORKDIR /tmp

RUN apk update && \
    apk upgrade && \
    apk add --no-cache alpine-sdk cmake linux-headers openssl-dev spdlog spdlog-dev sqlite-dev tcl zlib-dev && \
    rm -rf /var/cache/apk/*

RUN git clone -b v0.69.0 https://github.com/yhirose/cpp-httplib.git cpp-httplib && \
    cp /tmp/cpp-httplib/httplib.h /usr/include/ && \
    rm -rf /tmp/cpp-httplib

RUN git clone -b v1.5.7+openirl.0 https://github.com/OpenIRL/srt.git srt && \
    cd srt && \
    cmake -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
          -DCMAKE_BUILD_TYPE=Release \
          -DENABLE_SHARED=ON . && \
    make -j$(nproc) && \
    make install

COPY patches/sls-1.5.2-openirl-srt.patch /tmp/sls-openirl-srt.patch

RUN git clone -b 1.5.2 https://github.com/OpenIRL/srt-live-server.git srt-live-server && \
    cd srt-live-server && \
    git apply --check /tmp/sls-openirl-srt.patch && \
    git apply /tmp/sls-openirl-srt.patch && \
    make -j$(nproc)

FROM alexanderwagnerdev/alpine:latest

RUN apk update && \
    apk upgrade && \
    apk add --no-cache coreutils libstdc++ openssl perl procps spdlog sqlite supervisor && \
    rm -rf /var/cache/apk/* && \
    adduser -D -u 3001 -s /bin/sh sls

COPY --from=sls-builder /tmp/srt-live-server/bin /usr/local/bin
COPY --from=sls-builder /usr/local/bin/srt-* /usr/local/bin
COPY --from=sls-builder /usr/local/lib/libsrt* /usr/local/lib
COPY --from=sls-builder /tmp/srt/LICENSE /usr/local/share/licenses/openirl-srt/LICENSE
COPY --from=sls-builder /tmp/srt/LICENSE.AGPL /usr/local/share/licenses/openirl-srt/LICENSE.AGPL
COPY --from=sls-builder /tmp/srt/LICENSING.md /usr/local/share/licenses/openirl-srt/LICENSING.md
COPY --from=sls-builder /tmp/srt-live-server/LICENSE /usr/local/share/licenses/srt-live-server/LICENSE
COPY --from=sls-builder /usr/include/httplib.h /usr/include/

COPY --chmod=755 bin/logprefix /bin/logprefix

COPY conf/sls.conf /etc/sls/
COPY conf/supervisord.conf /etc/supervisord.conf

RUN mkdir -p /etc/sls /var/lib/sls /tmp/sls && \
    chmod 755 /etc/sls /var/lib/sls /tmp/sls && \
    chmod 666 /etc/sls/sls.conf

EXPOSE 4000/udp 4001/udp 5000/udp 8080/tcp

CMD ["/usr/bin/supervisord", "--nodaemon", "--configuration", "/etc/supervisord.conf"]

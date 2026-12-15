ARG ALPINE_VERSION=latest

FROM alpine:${ALPINE_VERSION} AS build
RUN apk add --no-cache \
    build-base \
    cmake \
    curl \
    curl-dev \
    libdeflate-dev \
    libpsl-dev \
    linux-headers \
    miniupnpc-dev \
    openssl-dev \
    xz

ARG TRANSMISSION_VERSION=latest
RUN v=${TRANSMISSION_VERSION} && \
    if [ "$v" = latest ]; then \
        v=$(curl -fsSLo /dev/null -w '%{url_effective}' https://github.com/transmission/transmission/releases/latest) && \
        v=${v##*/}; \
    fi && \
    echo "building transmission $v" && \
    curl -fsSL "https://github.com/transmission/transmission/releases/download/$v/transmission-$v.tar.xz" | tar -xJ -C /tmp && \
    CMAKE_POLICY_VERSION_MINIMUM=3.5 cmake -S "/tmp/transmission-$v" -B /tmp/build \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX=/usr \
        -DENABLE_GTK=OFF \
        -DENABLE_NLS=OFF \
        -DENABLE_QT=OFF \
        -DENABLE_TESTS=OFF \
        -DINSTALL_DOC=OFF \
        -DWITH_CRYPTO=openssl && \
    cmake --build /tmp/build -j"$(nproc)" && \
    DESTDIR=/out cmake --install /tmp/build

FROM alpine:${ALPINE_VERSION}
RUN apk add --no-cache \
    jq \
    libcurl \
    libdeflate \
    libpsl \
    libstdc++ \
    miniupnpc

COPY --from=build /out/ /
COPY entrypoint.sh /usr/local/bin/entrypoint.sh

ENTRYPOINT ["entrypoint.sh"]

# syntax=docker/dockerfile:1
FROM ubuntu:16.04 AS build
ARG SHND_COMMIT=d869297d7525a5d46b3dbeece7b7a2a5dbb25b4c
ARG SHND_ARCHIVE_SHA256=786597b9015d7297a0137aefdb0f73eb87fcb37b7a95b73ab522b3d478f231d3
RUN apt-get update && apt-get install -y --no-install-recommends \
      autoconf automake build-essential ca-certificates curl libtool pkg-config \
      libboost-chrono-dev libboost-filesystem-dev libboost-program-options-dev \
      libboost-system-dev libboost-thread-dev libssl-dev \
    && rm -rf /var/lib/apt/lists/*
WORKDIR /src
RUN curl --fail --silent --show-error --location --retry 3 \
      "https://codeload.github.com/arqop/SHND-NewSource/tar.gz/${SHND_COMMIT}" \
      --output source.tar.gz \
    && echo "${SHND_ARCHIVE_SHA256}  source.tar.gz" | sha256sum --check --strict \
    && tar -xzf source.tar.gz --strip-components=1 \
    && rm source.tar.gz

# Build the Berkeley DB 4.8 wallet library required by this upstream release.
# Rename legacy atomic helpers that collide with GCC built-ins.
RUN curl --fail --silent --show-error --location --retry 3 \
      https://download.oracle.com/berkeley-db/db-4.8.30.NC.tar.gz -o /tmp/bdb.tar.gz \
    && echo "12edc0df75bf9abd7f82f821795bcee50f42cb2e5f76a6a281b85732798364ef  /tmp/bdb.tar.gz" | sha256sum --check --strict \
    && mkdir /tmp/bdb \
    && tar -xzf /tmp/bdb.tar.gz -C /tmp/bdb --strip-components=1 \
    && cd /tmp/bdb \
    && sed -i 's/__atomic_compare_exchange/__atomic_compare_exchange_db/g; s/atomic_init/atomic_init_db/g' dbinc/atomic.h \
    && sed -i 's/atomic_init/atomic_init_db/g' mp/mp_region.c mp/mp_mvcc.c mp/mp_fget.c mutex/mut_method.c mutex/mut_tas.c \
    && cd build_unix \
    && ../dist/configure --prefix=/opt/bdb --enable-cxx --disable-shared --disable-replication --with-pic \
    && make -j2 libdb_cxx-4.8.a libdb-4.8.a \
    && make install_include install_lib \
    && rm -rf /tmp/bdb /tmp/bdb.tar.gz

# Preserve the BDB library search path with the upstream linker hardening flags.
RUN sed -i 's/LDFLAGS="-Wl,-z,/LDFLAGS="$LDFLAGS -Wl,-z,/g' configure.ac \
    && chmod +x share/genbuild.sh src/leveldb/build_detect_platform \
    && sh autogen.sh \
    && (./configure --without-qt --without-miniupnpc --enable-wallet --disable-tests --disable-debug \
      CPPFLAGS="-I/opt/bdb/include" LDFLAGS="-L/opt/bdb/lib" CXXFLAGS="-O2 -std=gnu++98" || { cat config.log; exit 1; }) \
    && grep -qx '#define ENABLE_WALLET 1' src/bitcoin-config.h \
    && make -j4 -C src stronghandsd stronghands-cli \
    && install -Dm755 src/stronghandsd /out/bin/stronghandsd \
    && install -Dm755 src/stronghands-cli /out/bin/stronghands-cli \
    && mkdir /out/lib \
    && ldd /out/bin/stronghandsd /out/bin/stronghands-cli > /tmp/linked-libraries \
    && awk '$1 ~ /^lib(boost_|ssl[.]|crypto[.])/ { print $3 }' /tmp/linked-libraries | sort -u | xargs -r cp -L -t /out/lib

FROM debian:bookworm-slim
ARG SHND_VERSION=0.7.3.01
ARG SHND_COMMIT=d869297d7525a5d46b3dbeece7b7a2a5dbb25b4c
LABEL org.opencontainers.image.title="StrongHands Classic" \
      org.opencontainers.image.description="StrongHands Classic built from pinned upstream source" \
      org.opencontainers.image.source="https://github.com/arqop/docker-stronghands" \
      org.opencontainers.image.documentation="https://github.com/arqop/docker-stronghands" \
      org.opencontainers.image.revision="${SHND_COMMIT}" \
      org.opencontainers.image.version="${SHND_VERSION}"
RUN apt-get update && apt-get install -y --no-install-recommends libstdc++6 \
    && rm -rf /var/lib/apt/lists/* \
    && groupadd --system --gid 10001 stronghands \
    && useradd --system --uid 10001 --gid 10001 --create-home --home-dir /home/stronghands --shell /usr/sbin/nologin stronghands \
    && install -d -o 10001 -g 10001 /home/stronghands/.SHND /usr/share/doc/stronghands
COPY --from=build /out/bin/ /usr/local/bin/
COPY --from=build /out/lib/ /usr/local/lib/stronghands/
COPY licenses/upstream-COPYING /usr/share/doc/stronghands/upstream-COPYING
COPY --chmod=0755 docker-entrypoint.sh /usr/local/bin/docker-entrypoint.sh
RUN echo /usr/local/lib/stronghands > /etc/ld.so.conf.d/stronghands.conf \
    && ldconfig \
    && ldd /usr/local/bin/stronghandsd /usr/local/bin/stronghands-cli > /tmp/linked-libraries \
    && ! grep -F "not found" /tmp/linked-libraries \
    && rm /tmp/linked-libraries \
    && (HOME=/home/stronghands stronghandsd -? >/tmp/daemon-help 2>&1 || test $? -eq 1) \
    && grep -q "Stronghands version" /tmp/daemon-help \
    && rm /tmp/daemon-help
ENV HOME=/home/stronghands
WORKDIR /home/stronghands
USER 10001:10001
VOLUME ["/home/stronghands/.SHND"]
EXPOSE 29001
HEALTHCHECK --interval=30s --timeout=60s --start-period=30m --retries=10 CMD stronghands-cli -datadir=/home/stronghands/.SHND -conf=/home/stronghands/.SHND/stronghands.conf -rpcconnect=127.0.0.1 -rpcport=29002 getblockcount >/dev/null || exit 1
ENTRYPOINT ["docker-entrypoint.sh"]
CMD ["-datadir=/home/stronghands/.SHND", "-conf=/home/stronghands/.SHND/stronghands.conf", "-daemon=0", "-printtoconsole", "-testnet=0", "-listen=1", "-port=29001", "-rpcport=29002", "-rpcallowip=127.0.0.1", "-gen=0", "-nominting=1"]

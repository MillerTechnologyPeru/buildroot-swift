# A Linux image that compiles and links Mach-O: swift.org's Linux toolchain, whose
# swiftc and clang emit Mach-O for any Darwin target, and ld64 with the rest of
# cctools from cctools-port, built with libtapi so that ld64 reads .tbd stubs.
# After Docker/darwin-cross/Dockerfile of https://github.com/TunkiOS/frameworks.
ARG SWIFT_IMAGE=swift:6.4.4
FROM ${SWIFT_IMAGE}

ARG LIBTAPI_TAG=1600.0.11.8
ARG CCTOOLS_TAG=1035.1.102-ld64-957.1

RUN apt-get update \
 && DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
      autoconf automake libtool make cmake ninja-build python3 pkg-config \
      git ca-certificates file \
      libssl-dev libxml2-dev uuid-dev zlib1g-dev libbz2-dev \
 && rm -rf /var/lib/apt/lists/*

ENV CC=clang CXX=clang++

RUN git clone -q --depth 1 --branch "${LIBTAPI_TAG}" \
      https://github.com/tpoechtrager/apple-libtapi.git /tmp/libtapi \
 && cd /tmp/libtapi \
 && INSTALLPREFIX=/opt/cctools ./build.sh \
 && ./install.sh \
 && rm -rf /tmp/libtapi

# cctools uses blocks and libdispatch, both from the Swift toolchain. ld64
# includes the blocks header as <block/Block.h>.
RUN mkdir -p /usr/local/include/block \
 && ln -s /usr/lib/swift/Block/Block.h /usr/local/include/block/Block.h

# cctools is built optimized, as configure's default flags would build it:
# setting CFLAGS and CXXFLAGS replaces them. Without optimization, this
# image's libstdc++ (GCC 15) checks vector indexes by default, and ld64
# aborts on one of those checks when it links Objective-C; the libc++ ld64
# is normally built against makes no such check. _GLIBCXX_NO_ASSERTIONS
# keeps them off whatever the optimization level.
RUN git clone -q --depth 1 --branch "${CCTOOLS_TAG}" \
      https://github.com/tpoechtrager/cctools-port.git /tmp/cctools \
 && cd /tmp/cctools/cctools \
 && ./configure --prefix=/opt/cctools --with-libtapi=/opt/cctools \
      CFLAGS="-O2 -I/usr/lib/swift" CXXFLAGS="-O2 -I/usr/lib/swift -D_GLIBCXX_NO_ASSERTIONS" \
      LDFLAGS="-L/usr/lib/swift/linux -Wl,-rpath,/usr/lib/swift/linux" \
 && make -j"$(nproc)" \
 && make install \
 && rm -rf /tmp/cctools

RUN git config --system --add safe.directory '*'
ENV DARWIN_CCTOOLS=/opt/cctools \
    LD_LIBRARY_PATH=/opt/cctools/lib
RUN /opt/cctools/bin/ld -v 2>&1 | grep -q ld64

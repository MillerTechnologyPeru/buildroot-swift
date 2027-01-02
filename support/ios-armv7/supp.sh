#!/bin/bash
# usage: supp.sh <project dir under /swift/Runtimes> [cmake arguments]
# Configures, builds and installs one of the runtime's other projects for
# 32-bit iOS, over the Core that core.sh installed in /work/install-$ARCH.
. /ios/env.sh
p=$1; shift; n=$(basename $p); b=/work/b-$n-$ARCH
cmake -G Ninja -S /swift/Runtimes/$p -B $b \
  -DCMAKE_SYSTEM_NAME=Darwin -DCMAKE_OSX_SYSROOT=$SDK -DCMAKE_OSX_DEPLOYMENT_TARGET=10.0 -DCMAKE_OSX_ARCHITECTURES=$ARCH \
  -C /swift/Runtimes/$p/cmake/caches/Vendors/Apple/$ARCH-iPhoneOS.cmake \
  -DCMAKE_C_COMPILER=$tools/clang -DCMAKE_CXX_COMPILER=$tools/clang++ -DCMAKE_Swift_COMPILER=$tools/swiftc \
  -DCMAKE_C_COMPILER_WORKS=YES -DCMAKE_CXX_COMPILER_WORKS=YES -DCMAKE_Swift_COMPILER_WORKS=YES \
  -DCMAKE_AR=/usr/bin/llvm-ar -DCMAKE_RANLIB=/usr/bin/llvm-ranlib -DCMAKE_INSTALL_NAME_TOOL=$tools/install_name_tool \
  -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/work/install-$ARCH/usr -DCMAKE_PREFIX_PATH=/work/install-$ARCH/usr \
  -DSwiftCore_LIBRARY=$RES/iphoneos/libswiftCore.dylib -DSwiftCore_INCLUDE_DIR=$RES/iphoneos -DSwiftShims_INCLUDE_DIR=$RES \
  -DSwiftOnoneSupport_LIBRARY=$RES/iphoneos/libswiftSwiftOnoneSupport.dylib -DSwiftOnoneSupport_INCLUDE_DIR=$RES/iphoneos \
  -DSwiftConcurrency_LIBRARY=$RES/iphoneos/libswift_Concurrency.dylib -DSwiftConcurrency_INCLUDE_DIR=$RES/iphoneos \
  -DCMAKE_CXX_FLAGS=-I/work/install-$ARCH/usr/include -DCMAKE_C_FLAGS=-I/work/install-$ARCH/usr/include \
  "-DCMAKE_Swift_FLAGS=-disable-clang-target -Xfrontend -disable-availability-checking -resource-dir $RES -runtime-compatibility-version none -Xfrontend -disable-autolinking-runtime-compatibility-concurrency -Xfrontend -disable-autolinking-runtime-compatibility-dynamic-replacements" "$@" > /work/$n-$ARCH-cfg.log 2>&1 || { echo "$n configure failed"; grep -A6 "CMake Error" /work/$n-$ARCH-cfg.log | head -20; exit 1; }
ninja -C $b -k 0 > /work/$n-$ARCH-build.log 2>&1; rc=$?
[ $rc = 0 ] && cmake --install $b > /dev/null && echo "$n built and installed" || { echo "$n build failed"; grep -a "error:\|^  \"" /work/$n-$ARCH-build.log | sed -E 's/^[^ ]*:[0-9]+:[0-9]+: //' | cut -c1-220 | sort | uniq -c | sort -rn | head -12; }

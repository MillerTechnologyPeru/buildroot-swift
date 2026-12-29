#!/bin/bash
. /ios/env.sh
C=/swift/Runtimes/Core/cmake/caches/Vendors/Apple
cmake -G Ninja -S /swift/Runtimes/Core -B /work/b-core-$ARCH \
  -DCMAKE_SYSTEM_NAME=Darwin -DCMAKE_OSX_SYSROOT=$SDK -DCMAKE_OSX_DEPLOYMENT_TARGET=10.0 -DCMAKE_OSX_ARCHITECTURES=$ARCH \
  -C $C/$ARCH-iPhoneOS.cmake \
  -DCMAKE_C_COMPILER=$tools/clang -DCMAKE_CXX_COMPILER=$tools/clang++ -DCMAKE_Swift_COMPILER=$tools/swiftc \
  -DCMAKE_C_COMPILER_WORKS=YES -DCMAKE_CXX_COMPILER_WORKS=YES -DCMAKE_Swift_COMPILER_WORKS=YES \
  -DCMAKE_AR=/usr/bin/llvm-ar -DCMAKE_RANLIB=/usr/bin/llvm-ranlib -DCMAKE_INSTALL_NAME_TOOL=$tools/install_name_tool \
  -DCMAKE_BUILD_TYPE=Release -DSwiftCore_ENABLE_STRICT_AVAILABILITY=OFF -DSwiftCore_OPTIMIZATION_REMARKS= \
  -DCMAKE_INSTALL_PREFIX=/work/install-$ARCH/usr "$@" > /work/core-$ARCH-cfg.log 2>&1; echo "configure $?"

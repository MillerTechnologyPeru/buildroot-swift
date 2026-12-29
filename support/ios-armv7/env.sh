# Sourced inside the container, where this directory is /ios and the work
# directory /work: wrappers that make clang and swiftc link Mach-O
# with ld64, and the armv7 iOS pieces the Linux toolchain lacks.
export SDK=/work/iPhoneOS.sdk TARGET=${TARGET:-armv7-apple-ios10.0}
tools=/work/tools; mkdir -p $tools
rt=/work/toolchain/clang-rt/libclang_rt.ios-armv7.a
for t in clang clang++; do
  printf '#!/bin/sh\nexec /usr/bin/%s --ld-path=/opt/cctools/bin/ld -Wno-unused-command-line-argument -Wl,%s "$@"\n' $t $rt > $tools/$t
done
# 32-bit iOS takes the layouts of some types from a file the Linux toolchain
# does not have; the Swift sources do.
layouts=/swift/stdlib/toolchain/legacy_layouts/iphoneos/layouts-armv7.yaml
printf '#!/bin/sh\nexec /usr/bin/swiftc -ld-path=/opt/cctools/bin/ld -Xclang-linker -Wl,%s -Xfrontend -read-legacy-type-info-path=%s "$@"\n' $rt $layouts > $tools/swiftc
chmod +x $tools/clang $tools/clang++ $tools/swiftc
for t in ld lipo libtool otool install_name_tool codesign_allocate nm strip; do ln -sf /opt/cctools/bin/$t $tools/$t; done
export RES=/work/toolchain/lib/swift IOS_SDK=$SDK IOS_TARGET=$TARGET IOS_CLANG_RT=$rt IOS_RESOURCE_DIR=/work/toolchain/lib/swift

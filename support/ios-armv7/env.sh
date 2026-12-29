# Sourced inside the container, where this directory is /ios and the work
# directory /work: wrappers that make clang and swiftc link Mach-O
# with ld64, and the 32-bit iOS pieces the Linux toolchain lacks. ARCH chooses
# the architecture, armv7 (the default) or armv7s; each has its own build directories.
export ARCH=${ARCH:-armv7}
export SDK=/work/iPhoneOS.sdk TARGET=$ARCH-apple-ios10.0
tools=/work/tools-$ARCH; mkdir -p $tools
rt=/work/toolchain/clang-rt/libclang_rt.ios-$ARCH.a
for t in clang clang++; do
  printf '#!/bin/sh\nexec /usr/bin/%s --ld-path=/opt/cctools/bin/ld -Wno-unused-command-line-argument -Wl,%s "$@"\n' $t $rt > $tools/$t
done
# 32-bit iOS takes the layouts of some types from a file the Linux toolchain
# does not have; the Swift sources do.
layouts=/swift/stdlib/toolchain/legacy_layouts/iphoneos/layouts-$ARCH.yaml
printf '#!/bin/sh\nexec /usr/bin/swiftc -ld-path=/opt/cctools/bin/ld -Xclang-linker -Wl,%s -Xfrontend -read-legacy-type-info-path=%s "$@"\n' $rt $layouts > $tools/swiftc
chmod +x $tools/clang $tools/clang++ $tools/swiftc
for t in ld lipo libtool otool install_name_tool codesign_allocate nm strip; do ln -sf /opt/cctools/bin/$t $tools/$t; done
export RES=/work/toolchain/lib/swift IOS_SDK=$SDK IOS_TARGET=$TARGET IOS_CLANG_RT=$rt IOS_RESOURCE_DIR=/work/toolchain/lib/swift
# Puts a library built for $ARCH in a directory, beside the other architecture's
# slice of the same library if that is there already.
install_dylib() { # <library> <directory>
  local to=$2/$(basename $1) parts=() a
  if [ -f $to ]; then
    for a in $(/opt/cctools/bin/lipo -archs $to); do
      [ $a = $ARCH ] && continue
      /opt/cctools/bin/lipo $to -thin $a -output $to.$a 2>/dev/null || cp $to $to.$a
      parts+=($to.$a)
    done
  fi
  if [ ${#parts[@]} -eq 0 ]; then cp $1 $to; else /opt/cctools/bin/lipo -create "${parts[@]}" $1 -output $to; rm -f "${parts[@]}"; fi
}

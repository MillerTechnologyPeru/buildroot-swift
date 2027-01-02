#!/bin/bash
# Lays out the Swift resource directory for 32-bit iOS and puts the runtime
# that core.sh built in it.
. /ios/env.sh
mkdir -p $RES/iphoneos
# The Linux resource directory also holds libdispatch's headers for Linux
# (dispatch/, os/), which would hide the SDK's; this one has only what Darwin needs.
ln -sfn /usr/lib/swift/clang $RES/clang
ln -sfn /usr/lib/swift/apinotes $RES/apinotes
rm -rf $RES/shims; cp -R /work/install-$ARCH/usr/lib/swift/shims $RES/
# clang does not search subdirectories for module maps with an SDK this new.
echo 'extern module SwiftShims "shims/module.modulemap"' > $RES/module.modulemap
cp /swift/stdlib/toolchain/legacy_layouts/iphoneos/layouts-armv7*.yaml $RES/iphoneos/
i=/work/install-$ARCH/usr/lib/swift
cp -R $i/*.swiftmodule $RES/iphoneos/
for f in $i/*.dylib $i/iphoneos/$ARCH/*.dylib; do [ ! -f $f ] || install_dylib $f $RES/iphoneos; done
# What supp.sh built (Synchronization, StringProcessing, Observation), where it has any.
cp -R $i/iphoneos/*.swiftmodule $RES/iphoneos/ 2>/dev/null || true
# Macro plugins run on the host, from the Linux toolchain.
ln -sfn /usr/lib/swift/host $RES/host
# The compiler that built these modules is the one that reads them, so the
# binary modules are enough; it would otherwise rebuild each from its interface.
find $RES/iphoneos -name '*.swiftinterface' -delete
ls $RES $RES/iphoneos | tr '\n' ' '

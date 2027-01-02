#!/bin/bash
# Builds compiler-rt's builtins for 32-bit iOS from LLVM's sources and adds them
# to the archive the link wrappers pass, since a current SDK's libSystem stubs
# no longer export them for 32-bit.
. /ios/env.sh
src=/compiler-rt/lib/builtins; out=/work/b-builtins-$ARCH; rm -rf $out; mkdir -p $out; ok=0; bad=0
for f in $src/*.c $src/arm/*.S $src/arm/*.c; do
  n=$(basename $f); case $n in aeabi_*|*vfp*|sync_*|chkstk*|emutls*|atomic*|enable_execute_stack*|eprintf*|gcc_personality*|cpu_model*|crt*|fp_mode.c|trampoline*|*tf[0-9].c|*tf[a-z]*|*tc3.c|*xf*|*xc3*|*ti[0-9].c|*ti[a-z]*.c|*bf*|*hf*) continue;; esac
  # the arm directory's file replaces the generic one of the same name
  o=$out/${n%.*}.o
  if /usr/bin/clang -target $TARGET -isysroot $SDK -O2 -fvisibility=hidden -fno-builtin -DVISIBILITY_HIDDEN -I$src -c $f -o $o 2>>$out/log; then ok=$((ok+1)); else bad=$((bad+1)); echo "skip $n" >> $out/skipped; rm -f $o; fi
done
echo "compiled $ok skipped $bad"
mkdir -p /work/toolchain/clang-rt; base=()
# Xcode's libclang_rt.ios.a, where build.sh was given one: its slice for the architecture goes in too.
if [ -f /work/toolchain/clang-rt/libclang_rt.ios.a ]; then
  /opt/cctools/bin/lipo -thin $ARCH /work/toolchain/clang-rt/libclang_rt.ios.a -output $out/base.a && base=($out/base.a)
fi
/usr/bin/clang -target $TARGET -isysroot $SDK -O2 -c /ios/compat/dynamic-replacement.c -o $out/swift-dynamic-replacement.o
/usr/bin/llvm-ar rcs $out/libbuiltins.a $out/*.o
/opt/cctools/bin/libtool -static -o $rt "${base[@]}" $out/libbuiltins.a 2>&1 | grep -v "same member name\|has no symbols" | head -5
/opt/cctools/bin/nm $rt 2>/dev/null | grep -c " T ___divdi3\| t ___divdi3\| T ___udivsi3\| t ___udivsi3"

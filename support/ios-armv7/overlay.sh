#!/bin/bash
# usage: overlay.sh <Module>...   builds Overlays/<Module> of the frameworks
# checkout (mounted at /src) for 32-bit iOS and installs it in the resource directory.
. /ios/env.sh
d=$RES/iphoneos; o=/work/b-overlays-$ARCH; mkdir -p $o; failed=0
cp -n /src/Overlays/Darwin/include/*.swiftinterface $d/ 2>/dev/null || true
for m in "$@"; do
  src=/src/Overlays/$m; flags=(); inc=(); lib=libswift$m.dylib; under=(-import-underlying-module)
  # One of Frameworks/ that the overlays need (Combine): bundled as a plain library.
  if [ ! -d $src ]; then src=/src/Frameworks/$m; lib=lib$m.dylib; under=(); flags+=(-module-link-name $m); [ -d $src/InternalHeaders ] && inc+=(-I $src/InternalHeaders); fi
  [ -f $src/swiftc-flags ] && while IFS= read -r f; do [ -n "$f" ] && flags+=("$f"); done < $src/swiftc-flags
  [ -d $src/include ] && inc+=(-I $src/include)
  find $src/Sources -name '*.swift' | grep -v "${SKIP:-^$}" | sort > $o/$m.rsp
  objs=(); for c in $(find $src/Sources -name '*.c' -o -name '*.cpp' 2>/dev/null | sort); do x=$o/$m-$(basename ${c%.*}).o; std=; case $c in *.cpp) std='-std=c++17 -lc++';; esac; /ios/bin/$ARCH-apple-ios-clang -O2 -fPIC $std "${inc[@]}" -c $c -o $x && objs+=($x); done
  case " ${objs[*]} " in *Helpers*) flags+=(-lc++);; esac
  fw=(); [ -d $SDK/System/Library/Frameworks/$m.framework ] && fw=(-framework $m)
  /ios/bin/$ARCH-apple-ios-swiftc -module-name $m -parse-as-library "${under[@]}" -enable-library-evolution \
    -swift-version 5 -O -wmo -emit-library -emit-module -emit-module-path $o/$m.swiftmodule "${inc[@]}" "${flags[@]}" @$o/$m.rsp "${objs[@]}" "${fw[@]}" \
    -Xlinker -install_name -Xlinker @rpath/$lib -o $o/$lib > $o/$m.log 2>&1
  rc=$?; echo "$m exit $rc errors $(grep -ac "error:" $o/$m.log)"
  if [ $rc = 0 ]; then mkdir -p $d/$m.swiftmodule; cp $o/$m.swiftmodule $d/$m.swiftmodule/$ARCH-apple-ios.swiftmodule; install_dylib $o/$lib $d
  else failed=1; grep -ah "error:\|Undefined\|^  \"" $o/$m.log | sed -E 's/^[^ ]*:[0-9]+:[0-9]+: //' | cut -c1-220 | sort | uniq -c | sort -rn | head -12; fi
done
exit $failed

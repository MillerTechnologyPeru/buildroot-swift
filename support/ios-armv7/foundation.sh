#!/bin/bash
# Builds Foundation for 32-bit iOS: swift-foundation's two modules merged into
# one named Foundation, over Overlays/Foundation, as Scripts/build-foundation.sh
# does for macOS. /src is the frameworks checkout, /pkg the packages it pins,
# already fetched and patched (swift-foundation, swift-foundation-icu,
# swift-collections).
. /ios/env.sh
swiftc=/ios/bin/$ARCH-apple-ios-swiftc; clang=/ios/bin/$ARCH-apple-ios-clang
root=/src; work=/work/b-foundation-$ARCH; packages=/pkg; foundation=$packages/swift-foundation
obj=$work/objects; modules=$work/modules; mkdir -p $obj $modules; objects=()
jobs=$(nproc); n=0
spawn() { "$@" & n=$((n+1)); [ $n -lt $jobs ] || { wait -n || touch $work/failed; n=$((n-1)); }; }
rm -f $work/failed
# "noc" as the first argument keeps the C and ICU objects of an earlier run.
if [ "${1:-}" != noc ]; then
c=(-O2 -fPIC -fblocks -DSWIFT_PACKAGE=1)
shims_dir=$foundation/Sources/_FoundationCShims
for f in $shims_dir/*.c; do spawn $clang "${c[@]}" -I $shims_dir/include -c $f -o $obj/_FoundationCShims_$(basename ${f%.c}).o 2>>$work/c.log; done
icu_dir=$packages/swift-foundation-icu/icuSources
icu=("${c[@]}" -std=c++17 -w -I $icu_dir/include -DU_ATTRIBUTE_DEPRECATED= -DU_SHOW_CPLUSPLUS_API=1 -DU_SHOW_INTERNAL_API=1 -DU_STATIC_IMPLEMENTATION
    -DU_TIMEZONE=timezone '-DU_TIMEZONE_PACKAGE="icutz44l"' -DFORTIFY_SOURCE=2 -DSTD_INSPIRED
    -DU_HAVE_STRTOD_L=1 -DU_HAVE_XLOCALE_H=1 -DU_HAVE_STRING_VIEW=1
    -DU_DISABLE_RENAMING=1 -DU_COMBINED_IMPLEMENTATION -DU_COMMON_IMPLEMENTATION -DU_I18N_IMPLEMENTATION
    -DU_IO_IMPLEMENTATION '-DICU_DATA_DIR="/usr/share/icu/"' -DUSE_PACKAGE_DATA=1 -DAPPLE_ICU_CHANGES=1
    -DUCHAR_TYPE=char16_t -DU_PLATFORM_IS_DARWIN_BASED=0 -I $icu_dir/common -I $icu_dir/io -I $icu_dir/i18n)
while IFS= read -r f; do r=${f#$icu_dir/}; spawn $clang "${icu[@]}" -c $f -o $obj/_FoundationICU_${r//\//_}.o 2>>$work/c.log
done < <(find $icu_dir -path $icu_dir/stubdata -prune -o -name '*.cpp' -print | sort)
wait; [ ! -e $work/failed ] || { echo "C/ICU compile failed"; grep "error" $work/c.log | sed -E 's/^[^ ]*:[0-9]+:[0-9]+: //' | sort | uniq -c | sort -rn | head -12; exit 1; }
echo "C shims and ICU: $(ls $obj | wc -l) objects"
fi
for each in InternalCollectionsUtilities:InternalCollectionsUtilities DequeModule:DequeModule OrderedCollections:OrderedCollections _RopeModule:RopeModule; do
    name=${each%%:*}; find $packages/swift-collections/Sources/${each#*:} -name '*.swift' | sort | sed 's/.*/"&"/' > $work/$name.rsp
    $swiftc -module-name $name -parse-as-library -swift-version 5 -wmo -O -D SWIFT_PACKAGE -D SWIFT_MODULE_RESOURCE_BUNDLE_UNAVAILABLE \
        -D COLLECTIONS_RANDOMIZED_TESTING -I $modules -emit-module -emit-module-path $modules/$name.swiftmodule -c @$work/$name.rsp -o $obj/$name.o > $work/$name.log 2>&1 \
        || { echo "$name failed"; grep -a "error:" $work/$name.log | cut -c1-200 | head -8; exit 1; }
    echo "$name compiled"
done
# The merge of the two modules into one and the compiler settings, taken from
# Scripts/build-foundation.sh itself so that they stay the same.
eval "$(sed -n '/^merged=\$work\/merged/,/^icu=\$packages/p' /src/Scripts/build-foundation.sh)"
# With Xcode's SDK, C's log10 is in the clang module _DarwinFoundation1 and the
# Darwin overlay has its own for Double, so a call is ambiguous even when
# qualified; the one call there is, of a constant, becomes its value.
perl -i -pe 's/(?<![.\w])log10\(2\.0\)/(0.3010299956639812 as Double)/' $merged/FoundationEssentials/Formatting/BinaryInteger+NumericStringRepresentation.swift
find $merged $root/Overlays/Foundation/Sources -name '*.swift' | sort | sed 's/.*/"&"/' > $work/Foundation.rsp
$swiftc -module-name Foundation -module-link-name swiftFoundation -package-name swift_foundation -parse-as-library \
    -enable-library-evolution -swift-version 5 -O -wmo -import-underlying-module -D FOUNDATION_OBJC_TYPES -D DATA_LEGACY_ABI \
    -emit-library -emit-module -emit-module-path $work/Foundation.swiftmodule -I $modules \
    -Xcc -fmodule-map-file=$shims/module.modulemap -Xcc -I$shims \
    -Xcc -fmodule-map-file=$icu/_foundation_unicode/module.modulemap -Xcc -I$icu \
    "${settings[@]}" @$work/Foundation.rsp $obj/*.o -lc++ -framework Foundation \
    -Xlinker -install_name -Xlinker @rpath/libswiftFoundation.dylib -o $work/libswiftFoundation.dylib > $work/Foundation.log 2>&1
rc=$?; echo "Foundation exit $rc errors $(grep -ac 'error:' $work/Foundation.log)"
grep -a "error:\|^  \"" $work/Foundation.log | sed -E 's/^[^ ]*:[0-9]+:[0-9]+: //' | cut -c1-220 | sort | uniq -c | sort -rn | head -25
[ $rc != 0 ] || { d=$RES/iphoneos; for m in Foundation InternalCollectionsUtilities DequeModule OrderedCollections _RopeModule; do mkdir -p $d/$m.swiftmodule; s=$modules/$m.swiftmodule; [ -f $s ] || s=$work/$m.swiftmodule; cp $s $d/$m.swiftmodule/$ARCH-apple-ios.swiftmodule; done; install_dylib $work/libswiftFoundation.dylib $d; echo installed; }
exit $rc

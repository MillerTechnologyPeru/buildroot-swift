#!/bin/bash
# Builds a Linux toolchain that cross compiles Swift and C for 32-bit iOS 10
# (armv7 and armv7s, or those named with --arch), as
# the Docker image swift-ios-armv7. README.md says what it is made of.
#
#   build.sh --sdk <iPhoneOS.sdk> [--clang-rt <libclang_rt.ios.a>] [--work <dir>]
#            [--arch armv7|armv7s]... [step...]
#
# --sdk is an iOS SDK from Xcode; it is copied, never changed. --clang-rt is
# Xcode's libclang_rt.ios.a, optional: its armv7 slice joins LLVM's builtins.
# The work directory (default: ./work) holds the sources it fetches and all it
# builds. With no step, every step runs in order; a step that is named runs alone:
#   image sdk sources builtins core overlays runtime os foundation toolchain test
set -eu
here=$(cd "$(dirname "$0")" && pwd)
patches=$here/../../package/swift
sdk= clang_rt= work=$PWD/work steps=() archs=()
while [ $# -gt 0 ]; do
    case $1 in
    --sdk) sdk=$2; shift ;;
    --clang-rt) clang_rt=$2; shift ;;
    --work) work=$2; shift ;;
    --arch) archs+=("$2"); shift ;;
    -*) sed -n '2,14p' "$0" >&2; exit 1 ;;
    *) steps+=("$1") ;;
    esac
    shift
done
[ ${#steps[@]} -gt 0 ] || steps=(image sdk sources builtins core overlays runtime os foundation toolchain test)
[ ${#archs[@]} -gt 0 ] || archs=(armv7 armv7s)
mkdir -p "$work"; work=$(cd "$work" && pwd)
tag=$(sed -n 's/^SWIFT_VERSION = \(.*\)$/swift-\1-RELEASE/p' "$patches/swift.mk")
src=$work/src

fetch() { # directory url ref: one commit, or a tag
    [ -e "$1/.ref" ] && [ "$(cat "$1/.ref")" = "$3" ] && return
    rm -rf "$1"; mkdir -p "$1"
    git -C "$1" init -q
    git -C "$1" fetch -q --depth 1 "$2" "$3"
    git -C "$1" checkout -q FETCH_HEAD
    echo "$3" > "$1/.ref"
}
# Runs a command in the cross image, this directory at /ios and the work directory at /work.
run() {
    docker run --rm -e "ARCH=${arch:-armv7}" -v "$here:/ios:ro" -v "$work:/work" -v "$src/swift:/swift" \
        -v "$src/frameworks:/src:ro" -v "$src/packages:/pkg:ro" \
        -v "$src/llvm-project/compiler-rt:/compiler-rt:ro" swift-darwin-cross "$@"
}

step_image() {
    version=${tag#swift-}
    docker build -t swift-darwin-cross --build-arg "SWIFT_IMAGE=swift:${version%-RELEASE}" "$here"
}

step_sdk() {
    [ -n "$sdk" ] || { echo "--sdk <iPhoneOS.sdk> is required for the sdk step" >&2; exit 1; }
    rm -rf "$work/iPhoneOS.sdk"
    python3 "$here/prepare-sdk.py" "$sdk" "$work/iPhoneOS.sdk"
    if [ -n "$clang_rt" ]; then
        mkdir -p "$work/toolchain/clang-rt"
        cp "$clang_rt" "$work/toolchain/clang-rt/libclang_rt.ios.a"
    fi
}

step_sources() {
    # Swift at the release this tree builds, with its three 32-bit iOS patches.
    if [ ! -e "$src/swift/.ref" ] || [ "$(cat "$src/swift/.ref")" != "refs/tags/$tag" ]; then
        fetch "$src/swift" https://github.com/swiftlang/swift.git "refs/tags/$tag"
        for patch in "$patches"/0023-*.patch "$patches"/0024-*.patch "$patches"/0025-*.patch; do
            git -C "$src/swift" apply "$patch"
        done
    fi
    fetch "$src/swift-experimental-string-processing" \
        https://github.com/swiftlang/swift-experimental-string-processing.git "refs/tags/$tag"
    # compiler-rt alone, of the LLVM that release's clang is built from.
    if [ ! -e "$src/llvm-project/.ref" ]; then
        rm -rf "$src/llvm-project"
        git -c advice.detachedHead=false clone -q --depth 1 --filter=blob:none --sparse --branch "$tag" \
            https://github.com/swiftlang/llvm-project.git "$src/llvm-project"
        git -C "$src/llvm-project" sparse-checkout set compiler-rt/lib/builtins
        echo "$tag" > "$src/llvm-project/.ref"
    fi
    # The overlays and Foundation come from TunkiOS/frameworks, at the commit
    # named here, with the packages its Foundation build pins.
    fetch "$src/frameworks" https://github.com/TunkiOS/frameworks.git "${FRAMEWORKS_COMMIT:-4baa8574d5b208ca00eeb66e826137393a2b73d4}"
    sed -n '/^fetch "\$packages\//{N;s/ *\\\n */ /;p;}' "$src/frameworks/Scripts/build-foundation.sh" | grep -v swift-syntax |
    while read -r _ directory url commit; do
        name=$(basename "${directory%\"}")
        [ -e "$src/packages/$name/.ref" ] && [ "$(cat "$src/packages/$name/.ref")" = "$commit" ] && continue
        fetch "$src/packages/$name" "$url" "$commit"
        [ "$name" != swift-foundation ] || git -C "$src/packages/$name" apply "$src/frameworks/Scripts/swift-foundation.patch"
    done
    # The runtime's projects build from a copy of the standard library's sources.
    run cmake -DStringProcessing_ROOT_DIR=/work/src -P /swift/Runtimes/Resync.cmake > "$work/resync.log"
}

step_builtins() { run /ios/builtins.sh; }

step_core() {
    run bash -c '/ios/core.sh "-DCMAKE_Swift_FLAGS=-disable-clang-target -Xfrontend -disable-availability-checking" \
        -DSwiftCore_ENABLE_CONCURRENCY=YES -Ddispatch_IMPLIB=/work/iPhoneOS.sdk/usr/lib/libSystem.tbd \
        -Ddispatch_INCLUDE_DIR=/work/iPhoneOS.sdk/usr/include \
        && ninja -C /work/b-core-$ARCH > /work/core-$ARCH-build.log 2>&1 && cmake --install /work/b-core-$ARCH > /work/core-$ARCH-install.log \
        && /ios/install-runtime.sh'
}

# CoreFoundation's C module imports Dispatch, so that overlay comes first.
step_overlays() { run /ios/overlay.sh Darwin ObjectiveC Combine Dispatch CoreFoundation; }

step_runtime() {
    run bash -c 'set -e; r=/work/toolchain/lib/swift/iphoneos
        /ios/supp.sh Supplemental/Synchronization
        /ios/supp.sh Supplemental/StringProcessing
        /ios/supp.sh Supplemental/Observation -Dswift_Builtin_float_LIBRARY=$r/libswiftDarwin.dylib -Dswift_Builtin_float_INCLUDE_DIR=$r
        /ios/install-runtime.sh'
}

# os/workgroup.h does not declare its classes for 32-bit, so that file is left out.
step_os() { run env SKIP=Workgroup.swift /ios/overlay.sh os; }

step_foundation() { run /ios/foundation.sh; }

step_toolchain() {
    rm -rf "$work/toolchain/bin"; cp -R "$here/bin" "$work/toolchain/bin"
    printf 'b-*\ninstall\ntools\nsrc\n*.log\n' > "$work/.dockerignore"
    docker build -f "$here/Dockerfile.toolchain" -t swift-ios-armv7 "$work"
}

step_test() {
    for program in hello system regex foundation; do
        docker run --rm -v "$here/test:/test:ro" swift-ios-armv7 bash -c \
            "$arch-apple-ios-swiftc -O -parse-as-library /test/$program.swift -o /tmp/$program && /opt/cctools/bin/lipo -info /tmp/$program" |
            grep "is architecture: $arch\$" || { echo "$program.swift did not build for $arch" >&2; exit 1; }
    done
}

for step in "${steps[@]}"; do
    case $step in
    image | sdk | sources | toolchain) echo "== $step"; "step_$step" ;;
    *) for arch in "${archs[@]}"; do echo "== $step ($arch)"; "step_$step"; done ;;
    esac
done

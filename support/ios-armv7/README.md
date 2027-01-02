# 32-bit iOS 10 cross toolchain

Builds a Linux toolchain that cross compiles Swift and C for
`armv7-apple-ios10.0` and `armv7s-apple-ios10.0`, as the Docker image `swift-ios-armv7`. It is separate
from the Buildroot packages: nothing in a defconfig uses it. It shares this
tree's Swift version and its three 32-bit iOS patches (`package/swift/0023` to
`0025`), which the runtime here is built with.

## Building it

It needs Docker, `git`, `python3` and an iOS SDK from Xcode, which is not
redistributable and so is not fetched:

    support/ios-armv7/build.sh --sdk /path/to/iPhoneOS.sdk

`--clang-rt /path/to/libclang_rt.ios.a` adds the matching slice of Xcode's
compiler runtime to LLVM's builtins; `--arch armv7` (or `armv7s`) builds one
architecture, not both; `--work <dir>` chooses where sources and
build products go (default `./work`). Steps can be named to run alone; `build.sh`
lists them. The image has Apple's SDK in it: keep it private.

## Using it

    docker run --rm -v "$PWD:/src" -w /src swift-ios-armv7 armv7-apple-ios-swiftc main.swift -o main
    docker run --rm -v "$PWD:/src" -w /src swift-ios-armv7 armv7-apple-ios-clang main.c -o main

`armv7s-apple-ios-swiftc` and `armv7s-apple-ios-clang` do the same for armv7s.

The Swift libraries are in `/opt/ios-armv7/lib/swift/iphoneos`, each with a
slice for both architectures and an `@rpath` install name: 32-bit iOS never had Swift in the OS, so an app bundles the ones
it links and sets its own rpath. Output is not signed.

## What it is made of

| Piece | From |
| --- | --- |
| `swiftc`, `clang` | swift.org's Linux toolchain, unmodified, at this tree's Swift version |
| `ld64`, `lipo`, `otool`, ... | [cctools-port](https://github.com/tpoechtrager/cctools-port) with [apple-libtapi](https://github.com/tpoechtrager/apple-libtapi) |
| Sysroot | the SDK given, with armv7 added to its link stubs (`prepare-sdk.py`) |
| Compiler builtins | compiler-rt, from the LLVM of the same Swift release (`builtins.sh`) |
| Standard library, Concurrency | Swift's `Runtimes/Core`, with this tree's patches (`core.sh`) |
| Synchronization, StringProcessing, Observation | Swift's `Runtimes/Supplemental` (`supp.sh`) |
| Darwin, ObjectiveC, CoreFoundation, Dispatch, os, Combine | [TunkiOS/frameworks](https://github.com/TunkiOS/frameworks) (`overlay.sh`) |
| Foundation | swift-foundation over the same repository's overlay (`foundation.sh`) |

The compiler is the stock one, so `bin/armv7-apple-ios-swiftc` passes the flags
that a compiler with this tree's patches would not all need; the script says
what each is for. Two things stand in for what such a compiler does itself:
availability checking is off, and `compat/dynamic-replacement.c` forwards two
back-deployment entry points to the bundled runtime.

## Limits

- Nothing built with it has been run: the checks are that programs compile and
  link into Mach-O executables for each architecture (`test/`, which
  `build.sh test` builds).
- The link stubs come from a current SDK. A symbol that iOS 10 lacks links
  anyway and fails on the device.
- `-g` links, but no dSYM is written: the Linux toolchain has no `dsymutil`.
- The `os` overlay is built without `Workgroup.swift`, and one call of `log10`
  in swift-foundation is replaced by its value (`foundation.sh` says why).
- Foundation carries ICU and its data, about 50 MB.

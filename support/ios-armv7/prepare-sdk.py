#!/usr/bin/env python3
"""usage: prepare-sdk.py <Xcode's iPhoneOS.sdk> <output directory>

Copies an iOS SDK and makes the copy a sysroot for 32-bit iOS. A current SDK
has the headers 32-bit needs but describes only the 64-bit architectures, so:

- every link stub (.tbd) that lists an iOS target also lists armv7 and armv7s;
- the stubs gain the exports only 32-bit has: the setjmp/longjmp unwinder of
  libunwind, its C++ personality, and the Objective-C runtime's struct-return
  message sends;
- libc++'s stub reexports libc++abi, as the library did on 32-bit iOS;
- the SDK's Swift modules and Swift library stubs, which are 64-bit only, are
  set aside (renamed to *.off): the toolchain brings its own.

The stubs say what a current iOS exports. A symbol iOS 10 lacks still links.
"""
import pathlib, re, shutil, sys

EXPORTS = {
    '/usr/lib/system/libunwind.dylib': [
        '__Unwind_SjLj_Register', '__Unwind_SjLj_Unregister', '__Unwind_SjLj_Resume',
        '__Unwind_SjLj_RaiseException', '__Unwind_SjLj_Resume_or_Rethrow', '__Unwind_SjLj_ForcedUnwind'],
    '/usr/lib/libc++abi.dylib': ['___gxx_personality_sj0'],
    '/usr/lib/libobjc.A.dylib': [
        '_objc_msgSend_stret', '_objc_msgSendSuper_stret', '_objc_msgSendSuper2_stret',
        '_method_invoke_stret', '__objc_msgForward_stret'],
}
TARGETS = 'armv7-ios, armv7s-ios'


def add_targets(text):
    def add(match):
        items = [item.strip() for item in match.group(2).split(',')]
        if 'armv7-ios' in items or not any(item.endswith('-ios') for item in items):
            return match.group(0)
        return match.group(1) + ', '.join(items) + ', ' + TARGETS + ' ]'
    return re.sub(r'(targets:\s*\[\s*)([^\]]*?)\s*\]', add, text)


def add_exports(text):
    documents = text.split('--- !tapi-tbd')
    for index, document in enumerate(documents):
        for install_name, symbols in EXPORTS.items():
            if f"install-name:    '{install_name}'" in document and symbols[0] not in document \
                    and '\nexports:\n' in document:
                entry = f"  - targets:         [ {TARGETS} ]\n    symbols:         [ {', '.join(symbols)} ]\n"
                documents[index] = document.replace('\nexports:\n', '\nexports:\n' + entry, 1)
    return '--- !tapi-tbd'.join(documents)


def reexport_abi(text):
    if 'reexported-libraries' in text:
        return text
    entry = f"reexported-libraries:\n  - targets:         [ {TARGETS} ]\n    libraries:       [ '/usr/lib/libc++abi.dylib' ]\n"
    return text.replace('\nexports:\n', '\n' + entry + 'exports:\n', 1)


def main():
    if len(sys.argv) != 3:
        sys.exit(__doc__)
    source, sdk = pathlib.Path(sys.argv[1]).resolve(), pathlib.Path(sys.argv[2])
    if not (source / 'usr/lib/libSystem.tbd').exists():
        sys.exit(f'{source} is not an iOS SDK: it has no usr/lib/libSystem.tbd')
    if sdk.exists():
        sys.exit(f'{sdk} exists; remove it first')
    shutil.copytree(source, sdk, symlinks=True)
    for path in sdk.rglob('*'):
        if not path.is_symlink():
            path.chmod(path.stat().st_mode | 0o200)
    for path in sorted(sdk.rglob('*.swiftmodule'), reverse=True):
        path.rename(path.with_name(path.name + '.off'))
    for path in (sdk / 'usr/lib/swift').glob('*.tbd'):
        path.rename(path.with_name(path.name + '.off'))
    count = 0
    for path in sdk.rglob('*.tbd'):
        if path.is_symlink():
            continue
        text = path.read_text()
        new = add_exports(add_targets(text))
        if path.name == 'libc++.1.tbd':
            new = reexport_abi(new)
        if new != text:
            path.write_text(new)
            count += 1
    print(f'{sdk}: {count} stubs updated')


if __name__ == '__main__':
    main()

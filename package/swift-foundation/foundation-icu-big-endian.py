#!/usr/bin/env python3
"""Rewrite swift-foundation-icu's packaged ICU data for a big-endian target.

swift-foundation-icu compiles its ICU data into lib_FoundationICU from C
byte arrays (icu_packaged_main_data.N.inc.h) holding a little-endian common
data package (icudtNNl). ICU on a big-endian machine looks for icudtNNb and
rejects little-endian data, so every locale lookup comes back empty. This
reads the arrays, swaps the package to big-endian with host-icu's icupkg,
and writes the arrays again with the same macro names and chunk sizes.

icupkg keeps item names in a fixed store (100000 bytes) that the package's
item names overflow, so the package is swapped in parts: each holds the
pool bundles (pool.res) its resource bundles share, and the swapped parts
are merged into one package, its table sorted by name as ICU searches it.

Usage: foundation-icu-big-endian.py <source common dir> <output common dir> <icupkg>
"""
import os
import re
import struct
import subprocess
import sys
import tempfile

CHUNKS = 4
PARTS = 3
NAME = 'icu_packaged_main_data.%d.inc.h'
MACRO = '__ICU_PACKAGED_MAIN_DATA_CHUNK_%d'


def read_chunks(directory):
    """The package's bytes, and each chunk file's header and byte count."""
    data = bytearray()
    headers, sizes = [], []
    for index in range(CHUNKS):
        with open(os.path.join(directory, NAME % index)) as file:
            text = file.read()
        start = text.index('#define ' + MACRO % index)
        headers.append(text[:start])
        chunk = bytes(int(value, 16) for value in re.findall(r'0x([0-9A-Fa-f]{2})', text[start:]))
        sizes.append(len(chunk))
        data += chunk
    return bytes(data), headers, sizes


def parse(data):
    """A package's header, byte order and (name, item bytes) list."""
    order = '>' if data[8] == 1 else '<'
    header_size = struct.unpack_from(order + 'H', data, 0)[0]
    toc = header_size
    count = struct.unpack_from(order + 'I', data, toc)[0]
    entries = [struct.unpack_from(order + 'II', data, toc + 4 + 8 * i) for i in range(count)]
    items = []
    for index, (name_offset, data_offset) in enumerate(entries):
        name = data[toc + name_offset:data.index(b'\0', toc + name_offset)]
        end = entries[index + 1][1] if index + 1 < count else len(data) - toc
        items.append((name, data[toc + data_offset:toc + end]))
    return data[:header_size], order, items


def build(header, order, items):
    """A package of the items, each 16-byte aligned from its start."""
    count = len(items)
    table_size = 4 + 8 * count
    names = bytearray()
    name_offsets = []
    for name, _ in items:
        name_offsets.append(table_size + len(names))
        names += name + b'\0'
    offset = table_size + len(names)
    while (len(header) + offset) % 16:
        offset += 1
    body = bytearray()
    data_offsets = []
    for _, item in items:
        while (len(header) + offset + len(body)) % 16:
            body += b'\0'
        data_offsets.append(offset + len(body))
        body += item
    out = bytearray(header)
    out += struct.pack(order + 'I', count)
    for name_offset, data_offset in zip(name_offsets, data_offsets):
        out += struct.pack(order + 'II', name_offset, data_offset)
    out += names
    out += b'\0' * (offset - table_size - len(names))
    out += body
    return bytes(out)


def swap(data, icupkg):
    """The little-endian package swapped to big-endian."""
    header, order, items = parse(data)
    if order == '>':
        return data
    prefix = items[0][0].split(b'/')[0].decode()        # icudtNNl
    if not prefix.endswith('l'):
        sys.exit('unexpected package name %s' % prefix)
    shared = [item for item in items if item[0].endswith(b'pool.res')]
    rest = [item for item in items if not item[0].endswith(b'pool.res')]
    size = (len(rest) + PARTS - 1) // PARTS
    merged = {}
    big_header = None
    with tempfile.TemporaryDirectory() as work:
        for part in range(PARTS):
            directory = os.path.join(work, str(part))
            os.mkdir(directory)
            little = os.path.join(directory, prefix + '.dat')
            big = os.path.join(directory, prefix[:-1] + 'b.dat')
            with open(little, 'wb') as file:
                file.write(build(header, order, sorted(shared + rest[part * size:(part + 1) * size])))
            # Its parts lack items others depend on (root.res, a converter's
            # base table), which the merged package has again.
            subprocess.run([icupkg, '--ignore-deps', '-tb', little, big], cwd=directory, check=True)
            with open(big, 'rb') as file:
                big_header, _, swapped = parse(file.read())
            merged.update(swapped)
    return build(big_header, '>', sorted(merged.items()))


def write_chunks(directory, data, headers, sizes):
    if len(data) != sum(sizes):
        sys.exit('the swapped package is %d bytes, not %d' % (len(data), sum(sizes)))
    position = 0
    for index in range(CHUNKS):
        chunk = data[position:position + sizes[index]]
        position += sizes[index]
        path = os.path.join(directory, NAME % index)
        if os.path.islink(path):
            os.unlink(path)
        with open(path, 'w') as file:
            file.write(headers[index])
            file.write('#define %s \\\n' % (MACRO % index))
            lines = [', '.join('0x%02X' % byte for byte in chunk[at:at + 32]) for at in range(0, len(chunk), 32)]
            file.write(', \\\n'.join('    ' + line for line in lines))
            file.write('\n')


def main():
    source, output, icupkg = sys.argv[1:4]
    data, headers, sizes = read_chunks(source)
    write_chunks(output, swap(data, icupkg), headers, sizes)


if __name__ == '__main__':
    main()

"""Minimal BA2 (GNRL) reader: list and extract files."""
import struct, sys, zlib, os

def read_ba2(path):
    with open(path, 'rb') as f:
        data = f.read()
    magic, ver, typ, count, nameoff = struct.unpack_from('<4sI4sIQ', data, 0)
    assert magic == b'BTDX', magic
    hdr = 24
    if ver in (2, 3):  # newer (Next-Gen / Starfield-style) headers carry extra fields
        hdr += 8
    if ver == 3:
        hdr += 4
    recs = []
    for i in range(count):
        nh, ext, dh, flags, off, packed, unpacked, align = struct.unpack_from('<I4sIIQIII', data, hdr + i * 36)
        recs.append((off, packed, unpacked))
    names = []
    p = nameoff
    for i in range(count):
        (n,) = struct.unpack_from('<H', data, p); p += 2
        names.append(data[p:p + n].decode('latin-1')); p += n
    return data, (magic, ver, typ, count), list(zip(names, recs))

def extract(data, rec):
    off, packed, unpacked = rec
    if packed:
        return zlib.decompress(data[off:off + packed])
    return data[off:off + unpacked]

if __name__ == '__main__':
    data, hdr, files = read_ba2(sys.argv[1])
    print(hdr)
    if len(sys.argv) > 2:
        out = sys.argv[2]
        for name, rec in files:
            dst = os.path.join(out, name.replace('\\', '/'))
            os.makedirs(os.path.dirname(dst), exist_ok=True)
            with open(dst, 'wb') as f:
                f.write(extract(data, rec))
    for name, rec in files:
        print(name, rec[1], rec[2])

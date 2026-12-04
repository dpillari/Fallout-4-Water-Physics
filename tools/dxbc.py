"""DXBC (SM4/SM5) container parser: chunks, signatures, and declaration summary."""
import struct

PROGRAM_TYPES = {0: 'ps', 1: 'vs', 2: 'gs', 3: 'hs', 4: 'ds', 5: 'cs'}
COMP_TYPES = {0: '?', 1: 'uint', 2: 'int', 3: 'float'}
SYSVAL = {0: '', 1: 'SV_Position', 9: 'SV_IsFrontFace', 6: 'SV_VertexID', 8: 'SV_InstanceID', 64: 'SV_Target', 65: 'SV_Depth'}


def chunks(blob):
    assert blob[:4] == b'DXBC'
    total, n = struct.unpack_from('<II', blob, 24)
    out = {}
    for i in range(n):
        (off,) = struct.unpack_from('<I', blob, 32 + 4 * i)
        fourcc = blob[off:off + 4].decode('latin-1')
        (size,) = struct.unpack_from('<I', blob, off + 4)
        out[fourcc] = blob[off + 8: off + 8 + size]
    return out


def signature(chunk, kind):
    """ISGN/OSGN (24-byte elements) and ISG1/OSG1/OSG5 (variants)."""
    if chunk is None:
        return []
    n, _ = struct.unpack_from('<II', chunk, 0)
    elems = []
    stride = 24
    base = 8
    if kind in ('OSG5',):
        stride = 28
    if kind in ('ISG1', 'OSG1'):
        stride = 32
    for i in range(n):
        p = base + i * stride
        if kind in ('OSG5',):
            stream, name_off, sem_idx, sysval, ctype, reg, mask, rwmask = struct.unpack_from('<IIIIIIBB', chunk, p)
        elif kind in ('ISG1', 'OSG1'):
            stream, name_off, sem_idx, sysval, ctype, reg, mask, rwmask = struct.unpack_from('<IIIIIIBB', chunk, p)
        else:
            name_off, sem_idx, sysval, ctype, reg, mask, rwmask = struct.unpack_from('<IIIIIBB', chunk, p)
        end = chunk.index(b'\0', name_off)
        name = chunk[name_off:end].decode('latin-1')
        elems.append(dict(name=name, idx=sem_idx, sysval=sysval, type=COMP_TYPES.get(ctype, ctype), reg=reg, mask=mask, rw=rwmask))
    return elems


def mask_str(m):
    return ''.join(c for b, c in zip((1, 2, 4, 8), 'xyzw') if m & b)


def shader_info(blob):
    c = chunks(blob)
    code = c.get('SHEX') or c.get('SHDR')
    (ver,) = struct.unpack_from('<I', code, 0)
    ptype = PROGRAM_TYPES.get(ver >> 16, '?')
    info = dict(type=ptype, major=(ver >> 4) & 0xF, minor=ver & 0xF, chunks=list(c.keys()))
    for k in ('ISGN', 'ISG1'):
        if k in c:
            info['inputs'] = signature(c[k], k)
    for k in ('OSGN', 'OSG1', 'OSG5'):
        if k in c:
            info['outputs'] = signature(c[k], k)
    info.update(scan_decls(code))
    return info


# --- light SM4/5 token walker: enough for declarations + instruction counts ---
OP_DCL_RESOURCE = 0x58
OP_DCL_CONSTANT_BUFFER = 0x59
OP_DCL_SAMPLER = 0x5A
OP_DCL_TEMPS = 0x68
OP_CUSTOMDATA = 0x35


def scan_decls(code):
    (ver, length) = struct.unpack_from('<II', code, 0)
    toks = struct.unpack_from('<%dI' % length, code, 0)
    i = 2
    cbs, srvs, samplers, ninstr, temps = [], [], [], 0, 0
    opcounts = {}
    while i < length:
        t = toks[i]
        op = t & 0x7FF
        if op == OP_CUSTOMDATA:
            ln = toks[i + 1]
            i += ln
            continue
        ln = (t >> 24) & 0x7F
        if ln == 0:
            break
        if op == OP_DCL_CONSTANT_BUFFER:
            # operand: token, then 2 indices (reg, size)
            reg, size = toks[i + 2], toks[i + 3]
            cbs.append((reg, size))
        elif op == OP_DCL_RESOURCE:
            dim = (t >> 11) & 0x1F
            srvs.append((toks[i + 2], dim))
        elif op == OP_DCL_SAMPLER:
            samplers.append(toks[i + 2])
        elif op == OP_DCL_TEMPS:
            temps = toks[i + 1]
        elif op < 0x58 or op > 0x6A and op not in (0x6B, 0x6C, 0x6D, 0x8F, 0x90, 0x91, 0x92, 0x93, 0x94, 0x95, 0x96, 0x97, 0x98, 0x99, 0x9A, 0x9B, 0x9C, 0x9D, 0x9E, 0x9F, 0xA0, 0xA1, 0xA2, 0xA3, 0xA4):
            ninstr += 1
            opcounts[op] = opcounts.get(op, 0) + 1
        i += ln
    return dict(cbs=cbs, srvs=srvs, samplers=samplers, ninstr=ninstr, temps=temps, ops=opcounts)

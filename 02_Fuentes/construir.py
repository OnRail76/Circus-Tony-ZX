"""Construye CIRCUS TONY: ensambla circus.asm (+ datos de arte.py) y genera .tap y .sna.
Uso:  python3 construir.py            (genera circus_tony.tap y circus_tony.sna en esta carpeta)"""
import os, struct, sys
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import arte
from z80asm import Asm

SPR_RAM = 0xB000
NAME = "CircusTony"


def build_source():
    src = open(os.path.join(HERE, 'circus.asm'), encoding='utf-8').read()
    return arte.data_asm_head(SPR_RAM) + "\n" + src + "\n" + open(os.path.join(HERE, "giant.asm")).read() + "\n" + open(os.path.join(HERE, "giant_art.asm")).read() + "\n" + arte.data_asm(SPR_RAM)


def tap_block(flag, data):
    body = bytes([flag]) + data
    c = 0
    for x in body: c ^= x
    return struct.pack('<H', len(body) + 1) + body + bytes([c])


def basic_line(n, toks):
    return struct.pack('>H', n) + struct.pack('<H', len(toks) + 1) + toks + b'\x0d'


def numfp(n):
    return b'\x0e\x00\x00' + struct.pack('<H', n) + b'\x00'


def make_tap(code, org, name=NAME):
    nm = name.ljust(10).encode()
    prog = basic_line(10, b'\xfd' + b'%d' % (org - 1) + numfp(org - 1) + b':\xef""\xaf:\xf9\xc0' + b'%d' % org + numfp(org))
    h1 = bytes([0]) + nm + struct.pack('<HHH', len(prog), 10, len(prog))
    h2 = bytes([3]) + nm + struct.pack('<HHH', len(code), org, 32768)
    return tap_block(0, h1) + tap_block(0xFF, prog) + tap_block(0, h2) + tap_block(0xFF, code)


def make_sna(code, org):
    ram = bytearray(49152)
    ram[org - 0x4000: org - 0x4000 + len(code)] = code
    sp = 0xFF00
    ram[sp - 0x4000: sp - 0x4000 + 2] = struct.pack('<H', org)
    for i in range(8): ram[0x5C00 - 0x4000 + i] = 0xFF
    ram[0x5C09 - 0x4000] = 35; ram[0x5C0A - 0x4000] = 5
    for i in range(0x1800, 0x1B00): ram[i] = 0x38
    hdr = bytearray(27)
    hdr[0] = 0x3F
    struct.pack_into('<H', hdr, 15, 0x5C3A)
    hdr[19] = 4
    struct.pack_into('<H', hdr, 23, sp)
    hdr[25] = 1
    hdr[26] = 0
    return bytes(hdr) + bytes(ram)


def main(outdir=None):
    outdir = outdir or HERE
    src = build_source()
    a = Asm()
    org, code = a.assemble(src)
    end = org + len(code)
    print("org %04X  tamano %d bytes  fin %04X" % (org, len(code), end))
    assert end <= SPR_RAM, "el codigo invade la zona de sprites"
    open(os.path.join(outdir, 'circus_tony.tap'), 'wb').write(make_tap(code, org))
    open(os.path.join(outdir, 'circus_tony.sna'), 'wb').write(make_sna(code, org))
    return a, org, code


if __name__ == '__main__':
    main(sys.argv[1] if len(sys.argv) > 1 else None)

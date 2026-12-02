"""Pruebas estructurales reproducibles; no sustituye un emulador Z80."""
import construir, struct
from pathlib import Path
from functools import reduce
from operator import xor
a, org, code = construir.main()
b=Path('circus_tony.tap').read_bytes(); i=0; blocks=[]
while i<len(b):
    n=struct.unpack_from('<H',b,i)[0]; block=b[i+2:i+2+n]
    assert len(block)==n and reduce(xor,block)==0
    blocks.append(block); i+=n+2
assert i==len(b) and len(blocks)==4 and blocks[-1][1:-1]==code
s=Path('circus_tony.sna').read_bytes()
assert len(s)==49179 and s[27+org-0x4000:27+org-0x4000+len(code)]==code
assert org+len(code)<=0xB000 and 0xB000+construir.arte.NF*384<=0xDC00
print('OK: TAP (4 bloques, checksums y carga), SNA (tamano y carga), limites RAM.')

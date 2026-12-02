"""Ensamblador Z80 minimo pero bastante completo (sin instrucciones no documentadas).
Soporta: ORG, EQU, DB, DW, DS, REPT/ENDR, etiquetas, expresiones, IX/IY, CB, ED."""
import re

R8 = {'B': 0, 'C': 1, 'D': 2, 'E': 3, 'H': 4, 'L': 5, 'A': 7}
RP = {'BC': 0, 'DE': 1, 'HL': 2, 'SP': 3}
RPAF = {'BC': 0, 'DE': 1, 'HL': 2, 'AF': 3}
CC = {'NZ': 0, 'Z': 1, 'NC': 2, 'C': 3, 'PO': 4, 'PE': 5, 'P': 6, 'M': 7}
ALU = {'ADD': 0, 'ADC': 1, 'SUB': 2, 'SBC': 3, 'AND': 4, 'XOR': 5, 'OR': 6, 'CP': 7}
ROT = {'RLC': 0, 'RRC': 1, 'RL': 2, 'RR': 3, 'SLA': 4, 'SRA': 5, 'SLL': 6, 'SRL': 7}
SIMPLE = {'NOP': [0x00], 'HALT': [0x76], 'DI': [0xF3], 'EI': [0xFB], 'RET': [0xC9],
          'RLCA': [0x07], 'RRCA': [0x0F], 'RLA': [0x17], 'RRA': [0x1F], 'DAA': [0x27],
          'CPL': [0x2F], 'SCF': [0x37], 'CCF': [0x3F], 'EXX': [0xD9],
          'NEG': [0xED, 0x44], 'RETI': [0xED, 0x4D], 'RETN': [0xED, 0x45],
          'LDI': [0xED, 0xA0], 'LDD': [0xED, 0xA8], 'LDIR': [0xED, 0xB0], 'LDDR': [0xED, 0xB8],
          'CPI': [0xED, 0xA1], 'CPIR': [0xED, 0xB1], 'CPD': [0xED, 0xA9], 'CPDR': [0xED, 0xB9],
          'RLD': [0xED, 0x6F], 'RRD': [0xED, 0x67]}
IDX = {'IX': 0xDD, 'IY': 0xFD}


class AsmError(Exception):
    pass


class Asm:
    def __init__(self):
        self.sym = {}
        self.pc = 0

    # ---------------------------------------------------------- expresiones
    def ev(self, e, final):
        e = e.strip()
        e = re.sub(r"'(.)'", lambda m: str(ord(m.group(1))), e)
        e = e.replace('$', str(self.pc)) if re.search(r"\$(?![0-9A-Fa-f])", e) else e
        e = re.sub(r"(?<![\w])/(?!/)", "//", e)
        names = {}
        for n in re.findall(r"0[xX][0-9a-fA-F]+|[A-Za-z_][A-Za-z_0-9]*", e):
            if n[:2].lower() == '0x':
                continue
            if n in self.sym:
                names[n] = self.sym[n]
            else:
                if final:
                    raise AsmError("simbolo no definido: " + n)
                names[n] = 0
        try:
            return int(eval(e, {"__builtins__": {}}, names))
        except Exception as ex:
            raise AsmError("expresion mala %r: %s" % (e, ex))

    # ---------------------------------------------------------- operandos
    def kind(self, o):
        u = o.strip().upper()
        if u in R8: return ('r', R8[u])
        if u == '(HL)': return ('r', 6)
        if u in RP: return ('rp', u)
        if u == 'AF': return ('af',)
        if u == "AF'": return ('af2',)
        if u in IDX: return ('ix', u)
        if u in ('(BC)', '(DE)', '(SP)', '(C)'): return ('ind', u[1:-1])
        if u in ('I', 'R'): return ('ir', u)
        m = re.fullmatch(r"\((IX|IY)\s*([+-].*)?\)", u)
        if m:
            return ('idx', m.group(1), m.group(2) or '+0')
        if u in ('(IX)', '(IY)'): return ('idx', u[1:3], '+0')
        m = re.fullmatch(r"\((.*)\)", o.strip())
        if m: return ('mem', m.group(1))
        return ('imm', o.strip())

    def enc(self, mn, ops, final):
        K = [self.kind(o) for o in ops]
        v = lambda e: self.ev(e, final)
        b = lambda n: [n & 0xFF]
        w = lambda n: [n & 0xFF, (n >> 8) & 0xFF]

        def disp(k):
            d = v(k[2])
            if final and not -128 <= d <= 127: raise AsmError("desplazamiento fuera de rango")
            return d & 0xFF

        def chk8(n):
            if final and not -128 <= n <= 255: raise AsmError("valor 8 bits fuera de rango: %d" % n)
            return n & 0xFF

        if mn in SIMPLE and not ops: return SIMPLE[mn]
        if mn == 'IM': return [0xED, {0: 0x46, 1: 0x56, 2: 0x5E}[v(ops[0])]]
        if mn == 'EX':
            u = [o.upper() for o in ops]
            if u == ['DE', 'HL']: return [0xEB]
            if u == ['AF', "AF'"]: return [0x08]
            if u == ['(SP)', 'HL']: return [0xE3]
            if u[0] == '(SP)' and u[1] in IDX: return [IDX[u[1]], 0xE3]
        if mn == 'LD':
            d, s = K
            # 8 bit
            if d[0] == 'r' and s[0] == 'r': return [0x40 | d[1] << 3 | s[1]]
            if d[0] == 'r' and s[0] == 'imm': return [0x06 | d[1] << 3] + [chk8(v(s[1]))]
            if d[0] == 'r' and s[0] == 'idx' and d[1] != 6: return [IDX[s[1]], 0x46 | d[1] << 3, disp(s)]
            if d[0] == 'idx' and s[0] == 'r' and s[1] != 6: return [IDX[d[1]], 0x70 | s[1], disp(d)]
            if d[0] == 'idx' and s[0] == 'imm': return [IDX[d[1]], 0x36, disp(d), chk8(v(s[1]))]
            if d == ('r', 7) and s[0] == 'ind' and s[1] in ('BC', 'DE'): return [0x0A if s[1] == 'BC' else 0x1A]
            if d[0] == 'ind' and d[1] in ('BC', 'DE') and s == ('r', 7): return [0x02 if d[1] == 'BC' else 0x12]
            if d == ('r', 7) and s[0] == 'mem': return [0x3A] + w(v(s[1]))
            if d[0] == 'mem' and s == ('r', 7): return [0x32] + w(v(d[1]))
            if d == ('r', 7) and s[0] == 'ir': return [0xED, 0x57 if s[1] == 'I' else 0x5F]
            if d[0] == 'ir' and s == ('r', 7): return [0xED, 0x47 if d[1] == 'I' else 0x4F]
            # 16 bit
            if d[0] == 'rp' and s[0] == 'imm': return [0x01 | RP[d[1]] << 4] + w(v(s[1]))
            if d[0] == 'ix' and s[0] == 'imm': return [IDX[d[1]], 0x21] + w(v(s[1]))
            if d == ('rp', 'HL') and s[0] == 'mem': return [0x2A] + w(v(s[1]))
            if d[0] == 'mem' and s == ('rp', 'HL'): return [0x22] + w(v(d[1]))
            if d[0] == 'ix' and s[0] == 'mem': return [IDX[d[1]], 0x2A] + w(v(s[1]))
            if d[0] == 'mem' and s[0] == 'ix': return [IDX[s[1]], 0x22] + w(v(d[1]))
            if d[0] == 'rp' and s[0] == 'mem': return [0xED, 0x4B | RP[d[1]] << 4] + w(v(s[1]))
            if d[0] == 'mem' and s[0] == 'rp': return [0xED, 0x43 | RP[s[1]] << 4] + w(v(d[1]))
            if d == ('rp', 'SP') and s == ('rp', 'HL'): return [0xF9]
            if d == ('rp', 'SP') and s[0] == 'ix': return [IDX[s[1]], 0xF9]
        if mn in ALU:
            a = ALU[mn]
            if len(ops) == 2 and K[0] == ('rp', 'HL') and mn in ('ADD', 'ADC', 'SBC'):
                if K[1][0] != 'rp': raise AsmError("operando HL invalido")
                r = RP[K[1][1]]
                return [0x09 | r << 4] if mn == 'ADD' else [0xED, (0x4A if mn == 'ADC' else 0x42) | r << 4]
            if len(ops) == 2 and K[0][0] == 'ix' and mn == 'ADD':
                p = IDX[K[0][1]]
                if K[1][0] == 'rp': return [p, 0x09 | RP[K[1][1]] << 4]
                if K[1][0] == 'ix' and K[1][1] == K[0][1]: return [p, 0x29]
            if len(ops) == 2:
                if ops[0].upper() != 'A': raise AsmError("ALU necesita A")
                K = K[1:]
            s = K[0]
            if s[0] == 'r': return [0x80 | a << 3 | s[1]]
            if s[0] == 'idx': return [IDX[s[1]], 0x86 | a << 3, disp(s)]
            if s[0] == 'imm': return [0xC6 | a << 3, chk8(v(s[1]))]
        if mn in ('INC', 'DEC'):
            s = K[0]
            i = mn == 'INC'
            if s[0] == 'r': return [(0x04 if i else 0x05) | s[1] << 3]
            if s[0] == 'rp': return [(0x03 if i else 0x0B) | RP[s[1]] << 4]
            if s[0] == 'ix': return [IDX[s[1]], 0x23 if i else 0x2B]
            if s[0] == 'idx': return [IDX[s[1]], 0x34 if i else 0x35, disp(s)]
        if mn in ('PUSH', 'POP'):
            s = K[0]
            base = 0xC5 if mn == 'PUSH' else 0xC1
            if s[0] == 'rp' and s[1] != 'SP': return [base | RPAF[s[1]] << 4]
            if s[0] == 'af': return [base | 3 << 4]
            if s[0] == 'ix': return [IDX[s[1]], base | 2 << 4]
        if mn in ('JP', 'CALL', 'JR', 'RET', 'DJNZ', 'RST'):
            cc = None
            if mn == 'RET' and len(ops) == 1: cc = CC[ops[0].upper()]
            elif mn in ('JP', 'CALL', 'JR') and len(ops) == 2: cc = CC[ops[0].upper()]
            if mn == 'RET': return [0xC9] if cc is None else [0xC0 | cc << 3]
            if mn == 'RST': return [0xC7 | v(ops[0])]
            if mn == 'JP' and len(ops) == 1:
                if K[0] == ('r', 6): return [0xE9]
                if K[0][0] == 'ix': return [IDX[K[0][1]], 0xE9]
                if K[0][0] == 'idx' and K[0][2] == '+0': return [IDX[K[0][1]], 0xE9]
            t = v(ops[-1])
            if mn == 'JP': return ([0xC3] if cc is None else [0xC2 | cc << 3]) + w(t)
            if mn == 'CALL': return ([0xCD] if cc is None else [0xC4 | cc << 3]) + w(t)
            d = t - (self.pc + 2)
            if final and not -128 <= d <= 127: raise AsmError("salto relativo fuera de rango a %s (%d)" % (ops[-1], d))
            if mn == 'DJNZ': return [0x10, d & 0xFF]
            return ([0x18] if cc is None else [0x20 | cc << 3]) + [d & 0xFF]
        if mn == 'IN':
            if K[0] == ('r', 7) and K[1][0] == 'mem': return [0xDB, chk8(v(K[1][1]))]
            if K[0][0] == 'r' and K[1] == ('ind', 'C'): return [0xED, 0x40 | K[0][1] << 3]
        if mn == 'OUT':
            if K[0][0] == 'mem' and K[1] == ('r', 7): return [0xD3, chk8(v(K[0][1]))]
            if K[0] == ('ind', 'C') and K[1][0] == 'r': return [0xED, 0x41 | K[1][1] << 3]
        if mn in ROT:
            s = K[-1]
            if s[0] == 'r': return [0xCB, ROT[mn] << 3 | s[1]]
            if s[0] == 'idx': return [IDX[s[1]], 0xCB, disp(s), ROT[mn] << 3 | 6]
        if mn in ('BIT', 'RES', 'SET'):
            base = {'BIT': 0x40, 'RES': 0x80, 'SET': 0xC0}[mn]
            n = v(ops[0])
            if not 0 <= n <= 7: raise AsmError("bit fuera de rango")
            s = K[1]
            if s[0] == 'r': return [0xCB, base | n << 3 | s[1]]
            if s[0] == 'idx': return [IDX[s[1]], 0xCB, disp(s), base | n << 3 | 6]
        raise AsmError("no se puede codificar: %s %s" % (mn, ", ".join(ops)))

    def split_ops(self, s):
        out, cur, q, par = [], '', False, 0
        i = 0
        while i < len(s):
            ch = s[i]
            if ch == "'" and i + 2 < len(s) + 0 and s[i + 2] == "'" and not q:
                cur += s[i:i + 3]; i += 3; continue
            if ch == '"': q = not q
            if not q:
                if ch == '(': par += 1
                if ch == ')': par -= 1
            if ch == ',' and not q and par == 0:
                out.append(cur); cur = ''
            else:
                cur += ch
            i += 1
        if cur.strip(): out.append(cur)
        return [o.strip() for o in out]

    @staticmethod
    def strip_comment(raw):
        q = False
        out = ''
        i = 0
        while i < len(raw):
            ch = raw[i]
            if ch == "'" and i + 2 < len(raw) and raw[i + 2] == "'" and not q:
                out += raw[i:i + 3]; i += 3; continue
            if ch == '"': q = not q
            if ch == ';' and not q: break
            out += ch
            i += 1
        return out.rstrip()

    def expand(self, src):
        lines = [self.strip_comment(l) for l in src.splitlines()]
        out = []
        i = 0
        while i < len(lines):
            l = lines[i]
            m = re.match(r"\s*REPT\s+(\d+)\s*$", l, re.I)
            if m:
                n = int(m.group(1)); j = i + 1; body = []
                while not re.match(r"\s*ENDR\s*$", lines[j], re.I):
                    body.append(lines[j]); j += 1
                out += body * n
                i = j + 1
                continue
            out.append(l); i += 1
        return out

    def assemble(self, src):
        lines = self.expand(src)
        org = None
        mem = bytearray()
        for final in (False, True):
            self.pc = 0
            org = None
            mem = bytearray()
            seen = set()
            for ln, line in enumerate(lines, 1):
                try:
                    if not line.strip(): continue
                    m = re.match(r"\s*([A-Za-z_]\w*)\s+EQU\s+(.*)", line, re.I)
                    if m:
                        self.sym[m.group(1)] = self.ev(m.group(2), final); continue
                    m = re.match(r"\s*([A-Za-z_]\w*):(.*)", line)
                    if m:
                        if final and m.group(1) in seen: raise AsmError("etiqueta duplicada " + m.group(1))
                        seen.add(m.group(1))
                        self.sym[m.group(1)] = self.pc; line = m.group(2)
                    line = line.strip()
                    if not line: continue
                    parts = line.split(None, 1)
                    mn = parts[0].upper(); rest = parts[1] if len(parts) > 1 else ''
                    if mn == 'ORG':
                        org = self.pc = self.ev(rest, final); continue
                    if mn == 'DB':
                        bs = []
                        for o in self.split_ops(rest):
                            if o.startswith('"'): bs += [ord(c) for c in o.strip('"')]
                            else: bs.append(self.ev(o, final) & 0xFF)
                        mem += bytes(bs); self.pc += len(bs); continue
                    if mn == 'DW':
                        for o in self.split_ops(rest):
                            x = self.ev(o, final); mem += bytes([x & 0xFF, (x >> 8) & 0xFF]); self.pc += 2
                        continue
                    if mn == 'DS':
                        ps = self.split_ops(rest)
                        n = self.ev(ps[0], final); val = self.ev(ps[1], final) if len(ps) > 1 else 0
                        mem += bytes([val & 0xFF]) * n; self.pc += n; continue
                    ops = self.split_ops(rest)
                    by = self.enc(mn, ops, final)
                    mem += bytes(by); self.pc += len(by)
                except AsmError as ex:
                    raise AsmError("linea %d: %s  [%s]" % (ln, ex, line.strip()))
        return org, bytes(mem)


if __name__ == '__main__':
    # autotest de codificaciones conocidas
    tests = [
        ("ld a,(hl)", [0x7E]), ("xor a", [0xAF]), ("ld hl,0x4000", [0x21, 0, 0x40]), ("ldir", [0xED, 0xB0]),
        ("bit 7,a", [0xCB, 0x7F]), ("sbc hl,de", [0xED, 0x52]), ("add hl,de", [0x19]), ("ld (0x1234),hl", [0x22, 0x34, 0x12]),
        ("ld de,(0x1234)", [0xED, 0x5B, 0x34, 0x12]), ("ex de,hl", [0xEB]), ("ld a,r", [0xED, 0x5F]),
        ("out (0xFE),a", [0xD3, 0xFE]), ("in a,(0xFE)", [0xDB, 0xFE]), ("srl a", [0xCB, 0x3F]), ("sla c", [0xCB, 0x21]),
        ("rr b", [0xCB, 0x18]), ("neg", [0xED, 0x44]), ("ld (hl),5", [0x36, 5]), ("jp (hl)", [0xE9]),
        ("push af", [0xF5]), ("pop ix", [0xDD, 0xE1]), ("ld a,(ix+3)", [0xDD, 0x7E, 3]), ("ld (ix-1),b", [0xDD, 0x70, 0xFF]),
        ("ld (ix+2),9", [0xDD, 0x36, 2, 9]), ("inc (ix+1)", [0xDD, 0x34, 1]), ("add a,(ix+4)", [0xDD, 0x86, 4]),
        ("bit 0,(ix+5)", [0xDD, 0xCB, 5, 0x46]), ("ld ix,0x8000", [0xDD, 0x21, 0, 0x80]), ("add ix,de", [0xDD, 0x19]),
        ("ld bc,(0x5000)", [0xED, 0x4B, 0, 0x50]), ("ld (0x5000),de", [0xED, 0x53, 0, 0x50]), ("ld sp,hl", [0xF9]),
        ("cp 24", [0xFE, 24]), ("sub b", [0x90]), ("and 0x1F", [0xE6, 0x1F]), ("adc a,c", [0x89]), ("sbc a,1", [0xDE, 1]),
        ("ex af,af'", [0x08]), ("im 1", [0xED, 0x56]), ("ld a,i", [0xED, 0x57]), ("out (c),a", [0xED, 0x79]),
        ("dec bc", [0x0B]), ("inc hl", [0x23]), ("ld a,(bc)", [0x0A]), ("ld (de),a", [0x12]), ("ret nz", [0xC0]),
        ("ret c", [0xD8]), ("call nc,0x8000", [0xD4, 0, 0x80]), ("jp z,0x8000", [0xCA, 0, 0x80]), ("rst 0x38", [0xFF]),
        ("res 0,(hl)", [0xCB, 0x86]), ("set 7,h", [0xCB, 0xFC]), ("ex (sp),hl", [0xE3]), ("ld l,(ix+0)", [0xDD, 0x6E, 0]),
    ]
    for t, exp in tests:
        a = Asm()
        org, code = a.assemble("ORG 0x8000\n" + t)
        assert list(code) == exp, (t, list(code), exp)
    a = Asm()
    org, code = a.assemble("ORG 0x8000\nl1: jr nz,l1\n djnz l1\n jr l2\nl2: nop")
    assert list(code) == [0x20, 0xFE, 0x10, 0xFC, 0x18, 0x00, 0x00], list(code)
    print("ensamblador OK (%d pruebas)" % (len(tests) + 1))

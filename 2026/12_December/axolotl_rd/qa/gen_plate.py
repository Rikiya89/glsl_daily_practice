#!/usr/bin/env python3
"""REACTION-DIFFUSION AXOLOTL | TAB. II. plate generator.
Splices the Tinos outline font + paper/hatch/typography helpers from the SIPHONOPHORE ORACLE plate into
plate_template.glsl, encodes the plate strings, writes ../shaders/axolotl_plate.frag.
usage: python3 gen_plate.py <oracle_plate.frag>"""
import sys, pathlib

HERE = pathlib.Path(__file__).resolve().parent
OUT = HERE.parent / 'shaders' / 'axolotl_plate.frag'

UP = {' ': 0, '.': 63, ',': 64, '-': 65, '/': 66, "'": 68, '(': 69, ')': 70, '&': 71}
for i, c in enumerate('ABCDEFGHIJKLMNOPQRSTUVWXYZ'): UP[c] = 1 + i
for i, c in enumerate('abcdefghijklmnopqrstuvwxyz'): UP[c] = 27 + i
for i, c in enumerate('0123456789'): UP[c] = 53 + i
IT = dict(UP)
for i, c in enumerate('abcdefghijklmnopqrstuvwxyz'): IT[c] = 73 + i
for i, c in enumerate('ABCDEFGHIJKLMNOPQRSTUVWXYZ'): IT[c] = 99 + i
IT[' '] = 127


def enc(s):
    """'_' toggles italic."""
    out, ital = [], False
    for ch in s:
        if ch == '_':
            ital = not ital; continue
        out.append((IT if ital else UP)[ch])
    return out


STRINGS = {
    'TAB': 'Tab. II.',
    'SPEC': 'Specimen / 002',
    'PHASIS': 'Phasis ',
    'T1': 'REACTION-DIFFUSION',
    'T2': 'AXOLOTL',
    'SUB': '_Ambystoma synthetica / life emerges from equations_',
    'CAP': 'Fig. 2. _Axolotl e reactione et diffusione natus._',
    'L1A': 'A. Branchiae externae, VI     C. Cutis Gray-Scott, F ',
    'L2A': 'B. Pedes IV, digiti IV / V     D. Pinna caudalis, filamenta ',
    'DISC': '_Every cell on this plate is computed from two equations, none is drawn._',
    'LA': 'A', 'LB': 'B', 'LC': 'C', 'LD': 'D',
}
APPEND = {'L1B': ', k '}


def glsl_strings():
    lines = []
    for name, s in STRINGS.items():
        g = enc(s)
        assert len(g) <= 96 - 12, (name, len(g))
        lines.append('int s_{}(){{{}return {};}}'.format(name, ''.join('gB[{}]={};'.format(i, v) for i, v in enumerate(g)), len(g)))
    for name, s in APPEND.items():
        lines.append('int s_{}(int n){{{}return n;}}'.format(name, ''.join('gB[n++]={};'.format(v) for v in enc(s))))
    return '\n'.join(lines)


def main(src_path):
    src = pathlib.Path(src_path).read_text(encoding='utf-8')
    f0 = src.index('// ---------- Times-style outline font')
    f1 = src.index('int gB[72];') + len('int gB[72];')
    font = src[f0:f1].replace('int gB[72];', 'int gB[96];')
    p0 = src.index('// ---------- plate palette')
    p1 = src.index('float typography(')
    plate = src[p0:p1]
    tpl = (HERE / 'plate_template.glsl').read_text(encoding='utf-8')
    out = tpl.replace('// {{FONT}}', font).replace('// {{STRINGS}}', glsl_strings()).replace('// {{PLATE}}', plate)
    assert '{{' not in out
    OUT.write_text(out, encoding='utf-8')
    print('wrote', OUT, len(out), 'bytes')


if __name__ == '__main__':
    main(sys.argv[1])

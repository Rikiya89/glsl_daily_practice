# REACTION-DIFFUSION AXOLOTL | one flat, wired network inside AXOLOTL_RD (no section COMPs). Positions + docking only.
#
#   grid -> copy -> rest -> deform(GLSL POP) -> geo_*  (x4)          tissue_mat   cam1   lighting_notes
#                              ^ sRD                                       \ geometry/camera/material by parameter
#                              |                                  render1 -> level1 -> bloom1 --+
#   [gray_scott COMP: seed->feedback->16 steps->switch] -> rd_out --> plate1 -----------+-> style_switch -> AXOLOTL_out -> moviefileout_axolotl
#                                                       \-> out1               (Style)              \-> out2
from td import *  # noqa: F401,F403

PARTS = ('body', 'fin', 'gill', 'limb')
DX = 220
DOCK = {  # docked DAT -> host op (moves with it, like glsl50_pixel on December_08)
    'tissue_vertex': 'tissue_mat', 'tissue_pixel': 'tissue_mat',
    'plate_pixel': 'plate1', 'body_compute': 'body_deform', 'fin_compute': 'fin_deform',
    'gill_compute': 'gill_deform', 'limb_compute': 'limb_deform',
}


def positions():
    p = {'gray_scott': (-3 * DX, 0), 'rd_out': (-2 * DX, 0), 'out1': (-DX, -250), 'plate1': (0, 0)}
    for k, part in enumerate(PARTS):
        y = 1300 - 250 * k
        for j, n in enumerate(('_grid', '_copy', '_rest', '_deform')):
            p[part + n] = ((-8 + j) * DX, y)
        p['geo_' + part] = (-3 * DX, y)
    p.update({'tissue_mat': (-3 * DX, 1650), 'cam1': (-DX, 1650), 'lighting_notes': (DX, 1650),
              'render1': (-2 * DX, 700), 'level1': (-DX, 700), 'bloom1': (0, 700),
              'style_switch': (3 * DX, 350), 'AXOLOTL_out': (4 * DX, 350), 'moviefileout_axolotl': (5 * DX, 450),
              'out2': (5 * DX, 250), 'control_callbacks': (-8 * DX, -450), 'force_cook': (-7 * DX, -450)})
    return p


def build(ctx):
    log = ctx['log']
    r = ctx['root']()
    missing = []
    for name, (x, y) in positions().items():
        o = r.op(name)
        if o is None:
            if name.endswith('_copy'):          # parts without a copy step (no ncy) have no <part>_copy
                continue
            missing.append(name)
            continue
        o.nodeX, o.nodeY = x, y
    for d, host in DOCK.items():
        dat, h = r.op(d), r.op(host)
        if dat is not None and h is not None and dat.dock is not h:
            dat.dock = h
    if missing:
        raise RuntimeError('layout: missing ops {}'.format(missing))
    comps = [c.name for c in r.children if c.OPType == 'baseCOMP']
    wires = sum(len(c.connections) for k in r.children for c in k.inputConnectors)
    log('layout: flat network, {} ops, {} wires, COMPs: {}'.format(len(r.children), wires, comps))
    return r

# REACTION-DIFFUSION AXOLOTL | geometry: rest-space topology only (grids + copies). Shape comes from the <part>_deform GLSL POPs.
# Topology changes (geometry density, filament density) are parameter expressions -> POPs regenerate on the GPU, no Python rebuild.
from td import *  # noqa: F401,F403

# name: (rows expr, cols expr, copies expr or None)
PARTS = {
    'body': ('int(200 * {X}Geodensity) + 2', 'int(80 * {X}Geodensity) + 1', None),
    'fin':  ('int(140 * {X}Geodensity) + 2', '9', '2'),
    'gill': ('20', '8', '6 * (1 + int(round(24 * {X}Filamentdensity)))'),
    'limb': ('22', '10', '26'),
}


def build(ctx):
    log, ensure, setp, set_menu = ctx['log'], ctx['ensure'], ctx['setp'], ctx['set_menu']
    X = ctx['X']
    r = ctx['root']()
    c = r
    outs = {}
    for i, (name, (rows, cols, ncy)) in enumerate(PARTS.items()):
        y = -i * 200
        g = ensure(c, gridPOP, name + '_grid', 0, y)
        set_menu(g, 'surftype', 'quads')
        set_menu(g, 'texture', 'point')
        set_menu(g, 'normal', 'none')
        setp(g, 'rows', expr=rows.format(X=X))
        setp(g, 'cols', expr=cols.format(X=X))
        src = g
        if ncy:
            cp = ensure(c, copyPOP, name + '_copy', 200, y)
            ctx['connect'](g, cp)
            setp(cp, 'ncy', expr=ncy.format(X=X))
            set_menu(cp, 'copyid', 'point')
            setp(cp, 'copyidname', 'CopyId')
            src = cp
        n = ensure(c, nullPOP, name + '_rest', 400, y)
        ctx['connect'](src, n)
        outs[name] = n
    log('geometry: rest topology for ' + ', '.join(outs))
    return outs

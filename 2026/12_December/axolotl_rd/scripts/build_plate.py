# REACTION-DIFFUSION AXOLOTL | TAB. II. plate edition: single GLSL TOP pixel shader fed by the live Gray-Scott state.
# rd_out -> plate1 (input 0). EXTERNAL_CONTROLS is switched to 1 and every CONTROL() uniform is bound on the Vectors page.
# style_switch selects Plate (0) or Optical render (1) -> AXOLOTL_out.
from td import *  # noqa: F401,F403
import re

BIND = {  # CONTROL uniform -> expression on the central controls (others keep their shader default)
    'uBodyLength': 'Bodylength', 'uHeadWidth': 'Headwidth', 'uGillLength': 'Gilllength',
    'uFilaments': 'round(30 * {X}Filamentdensity)', 'uFinHeight': 'Finheight', 'uSwimSpeed': 'max(1, min(4, int({X}Swimspeed) - 1))',
    'uBreathing': 'Breathamp', 'uRDInfluence': 'Rdinfluence', 'uFeed': 'Feed', 'uKill': 'Kill',
    'uEmission': '{X}Emission / 0.35', 'uCameraDistance': 'Camdist',
}


def bind_controls(ctx, top, src):
    """Bind uTimeSeconds + every CONTROL() uniform of `src` on `top`'s Vectors page."""
    X = ctx['X']
    specs = [('uTimeSeconds', ['absTime.seconds * {}Animspeed'.format(X), 0, 0, 0])]
    for name, default in re.findall(r'^CONTROL\((\w+),([^)]+)\);', src, flags=re.M):
        b = BIND.get(name)
        if b is None:
            specs.append((name, [float(default), 0, 0, 0]))
        else:
            specs.append((name, [b.format(X=X) if '{X}' in b else X + b, 0, 0, 0]))
    ctx['set_vecs'](top, specs)
    return specs


def build(ctx):
    log, ensure, setp, set_menu = ctx['log'], ctx['ensure'], ctx['setp'], ctx['set_menu']
    X = ctx['X']
    r = ctx['root']()
    src = ctx['read_shader'](ctx['AX_ROOT'], 'axolotl_plate.frag')
    src = src.replace('#define EXTERNAL_CONTROLS 0', '#define EXTERNAL_CONTROLS 1', 1)
    controls = re.findall(r'^CONTROL\((\w+),([^)]+)\);', src, flags=re.M)
    rc = r
    dat = ctx['text_dat'](rc, 'plate_pixel', src, 0, -300)
    sel = r.op('rd_out')
    pl = ensure(rc, glslTOP, 'plate1', 0, -450)
    ctx['connect'](sel, pl)
    setp(pl, 'pixeldat', dat.path)
    set_menu(pl, 'outputresolution', 'custom')
    setp(pl, 'resolutionw', ctx['OUT_W'])
    setp(pl, 'resolutionh', ctx['OUT_H'])
    set_menu(pl, 'format', 'rgba32float')
    set_menu(pl, 'inputextenduv', 'repeat')
    specs = bind_controls(ctx, pl, src)
    log('plate: {} uniforms bound ({} to central controls)'.format(len(specs), sum(1 for n, _ in controls if n in BIND)))

    oc = r
    sw = ensure(oc, switchTOP, 'style_switch', 100, -150)
    want = [pl, r.op('bloom1')]
    if list(sw.inputs) != want:
        for c in sw.inputConnectors:
            c.disconnect()
        for s in want:
            s.outputConnectors[0].connect(sw)
    setp(sw, 'index', expr="0 if {}Style == 'plate' else 1".format(X))
    ctx['connect'](sw, oc.op('AXOLOTL_out'))
    log('output: style_switch [plate, optical] -> AXOLOTL_out (Style = {})'.format(r.par.Style.eval()))
    return pl

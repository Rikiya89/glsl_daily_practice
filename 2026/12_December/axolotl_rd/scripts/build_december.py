# REACTION-DIFFUSION AXOLOTL | wire the plate into the December convention (run explicitly, NOT part of build_all):
#   AXOLOTL_RD (Gray-Scott out) -> December_08 (GLSL TOP, docked glsl50_pixel / glsl50_info) -> null41 -> moviefileout43
# Overwrites December/glsl50_pixel (backup first: toe/checkpoints/December_glsl50_pixel_before_axolotl.frag;
# the identical SIPHONOPHORE plate also lives in November/glsl50_pixel) and the repo slot 2026/12_December/20261208.frag.
# Textport:
#   from pathlib import Path; s = Path(project.folder).parent / '2026/12_December/axolotl_rd/scripts/build_december.py'; exec(compile(s.read_text(encoding='utf-8'), str(s), 'exec'))
from td import *  # noqa: F401,F403
from pathlib import Path


def build(ctx):
    log, setp, set_menu = ctx['log'], ctx['setp'], ctx['set_menu']
    r = ctx['root']()
    dec = op(ctx['PARENT_PATH'])
    g, pix, nul, mfo = dec.op('December_08'), dec.op('glsl50_pixel'), dec.op('null41'), dec.op('moviefileout43')
    for o, n in ((g, 'December_08'), (pix, 'glsl50_pixel'), (nul, 'null41'), (mfo, 'moviefileout43')):
        if o is None:
            raise RuntimeError('December/{} missing - refusing to guess'.format(n))
    src = ctx['read_shader'](ctx['AX_ROOT'], 'axolotl_plate.frag')
    bk = Path(project.folder) / 'checkpoints' / 'December_glsl50_pixel_before_axolotl.frag'
    if not bk.exists() and 'REACTION-DIFFUSION AXOLOTL' not in pix.text:
        bk.parent.mkdir(parents=True, exist_ok=True)
        bk.write_text(pix.text, encoding='utf-8')
        log('backup {} -> {}'.format(pix.path, bk))
    live = src.replace('#define EXTERNAL_CONTROLS 0', '#define EXTERNAL_CONTROLS 1', 1)
    if pix.text != live:
        pix.text = live
        log('wrote  {} (TAB. II. plate, {} chars)'.format(pix.path, len(live)))
    setp(g, 'pixeldat', pix.path)
    # vertical 9:16 (was 'useinput' -> inherited the 512x256 Gray-Scott texture). The shader lays out in 1080x1920
    # plate space, so any 9:16 size gives the identical composition. Recording is always full 720x1280; the live preview
    # scales with Quality (preview .5 / balanced .75 / high 1) to keep the M2 GPU cool while editing.
    set_menu(g, 'outputresolution', 'custom')
    sc = ("(1.0 if op('{m}').par.record else {{'preview': .5, 'balanced': .75, 'high': 1.0}}"
          ".get({X}Quality.eval(), 1.0))").format(m=mfo.path, X=ctx['X'])
    setp(g, 'resolutionw', expr='int(round({} * {} / 2) * 2)'.format(ctx['OUT_W'], sc))
    setp(g, 'resolutionh', expr='int(round({} * {} / 2) * 2)'.format(ctx['OUT_H'], sc))
    set_menu(g, 'format', 'rgba16float')                   # 8-bit JPEG/.mov output: identical image, half the bandwidth
    ctx['wire'](r, 'out1', g)                               # AXOLOTL_RD out1 = live Gray-Scott texture -> input 0
    set_menu(g, 'inputextenduv', 'repeat')
    ctx['load']('build_plate')['bind_controls'](ctx, g, live)
    ctx['connect'](g, nul)
    ctx['connect'](nul, mfo)
    setp(mfo, 'record', False)
    setp(mfo, 'file', str(Path.home() / 'Desktop' / '20261208.mov'))
    r.nodeX, r.nodeY = g.nodeX - 300, g.nodeY              # Gray-Scott source sits left of the GLSL TOP
    setp(r, 'Forcecook', False)                            # December_08 / moviefileout pull the simulation now
    pl = r.op('plate1')
    if pl is not None and not pl.bypass:                   # December_08 renders the plate; don't run the same shader twice
        pl.bypass = True
        log('bypass {} (plate is rendered by {})'.format(pl.path, g.path))
    daily = Path(project.folder).parent / '2026' / '12_December' / '20261208.frag'
    if daily.read_text(encoding='utf-8') != src:
        daily.write_text(src, encoding='utf-8')
        log('repo   {} <- axolotl_plate.frag'.format(daily))
    g.cook(force=True)
    log('december: {} -> {} -> {} -> {} | errors: {}'.format(r.name, g.name, nul.name, mfo.name, g.errors() or 'none'))
    return g


if __name__ != 'axrd_build_december':
    _p = Path(project.folder).parent / '2026/12_December/axolotl_rd/scripts/build_all.py'
    _ns = {'__name__': 'axrd_build_all'}
    exec(compile(_p.read_text(encoding='utf-8'), str(_p), 'exec'), _ns)
    _ns['build_all']()
    build(_ns['make_ctx']())

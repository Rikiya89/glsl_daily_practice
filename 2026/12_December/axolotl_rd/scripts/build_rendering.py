# REACTION-DIFFUSION AXOLOTL | lighting notes, camera, render, postprocess, output (flat network)
# Output keeps the December convention: 720x1280, NAVY background, level -> bloom (preblacklevel .78), null -> moviefileout (record off).
from td import *  # noqa: F401,F403

LIGHT_NOTE = '''REACTION-DIFFUSION AXOLOTL - lighting
Lighting is analytic inside tissue_pixel (no Light COMPs are rendered):
  key   dir (-0.55, 0.75, 0.45)  wrap-diffuse + GGX specular (SILVER)
  rim   dir ( 0.60, 0.25,-0.90)  back-light subsurface (COBALT/CYAN) + grazing rim (CYAN/SILVER)
  env   procedural lab panels: NAVY void, COBALT floor glow, SILVER light strips
Intensity: AXOLOTL_RD > Composition > Lighting Intensity.
'''


def build(ctx):
    log, ensure, setp, set_menu = ctx['log'], ctx['ensure'], ctx['setp'], ctx['set_menu']
    X = ctx['X']
    NAVY = ctx['PALETTE']['NAVY']
    r = ctx['root']()

    lc = r
    ctx['text_dat'](lc, 'lighting_notes', LIGHT_NOTE)

    cc = r
    cam = ensure(cc, cameraCOMP, 'cam1', 0, 0)
    set_menu(cam, 'xord', 'trs')                      # translate out, then rotate about the creature -> orbit
    set_menu(cam, 'rord', 'yxz') if 'yxz' in cam.par.rord.menuNames else None
    setp(cam, 'tz', expr='3.1 * {}Camdist'.format(X))
    setp(cam, 'ty', 0.0)
    setp(cam, 'tx', 0.0)
    setp(cam, 'ry', expr='{0}Camrot + {0}Camorbit * math.sin(2 * math.pi * int({0}Camorbitspeed) * absTime.seconds * {0}Animspeed / 10)'.format(X))
    setp(cam, 'rx', expr='-{}Camelev'.format(X))
    setp(cam, 'fov', 30.0)
    setp(cam, 'near', 0.05)
    setp(cam, 'far', 50.0)

    rc = r
    rt = ensure(rc, renderTOP, 'render1', 0, 0)
    setp(rt, 'camera', cam.path)
    setp(rt, 'geometry', r.path + '/geo_*')
    setp(rt, 'lights', '')
    set_menu(rt, 'outputresolution', 'custom')
    setp(rt, 'resolutionw', ctx['OUT_W'])
    setp(rt, 'resolutionh', ctx['OUT_H'])
    set_menu(rt, 'format', 'rgba16float')
    for ch, v in zip('rgb', NAVY):
        setp(rt, 'bgcolor' + ch, v)
    setp(rt, 'bgcolora', 1.0)
    set_menu(rt, 'transparency', 'orderind')
    setp(rt, 'depthpeel', True) if getattr(rt.par, 'depthpeel', None) is not None else None
    setp(rt, 'transpeellayers', expr='[3, 5, 8][int({}Opticalq)]'.format(X))
    setp(rt, 'antialias', expr="['aa2', 'aa4', 'aa8'][int({}Opticalq)]".format(X))
    set_menu(rt, 'cullface', 'neither')

    pc = r
    sel = rt
    lv = ensure(pc, levelTOP, 'level1', 200, 0)
    ctx['connect'](sel, lv)
    setp(lv, 'brightness1', 1.0)
    bl = ensure(pc, bloomTOP, 'bloom1', 400, 0)
    ctx['connect'](lv, bl)
    setp(bl, 'preblacklevel', 0.78)                    # same restrained bloom as 2026GLSL/November/bloom1
    setp(bl, 'bloomintensity', 0.35)

    oc = r
    sel2 = bl                                              # build_plate inserts style_switch between bloom1 and AXOLOTL_out
    out = ensure(oc, nullTOP, 'AXOLOTL_out', 200, 0)
    ctx['connect'](sel2, out)
    mo = ensure(oc, moviefileoutTOP, 'moviefileout_axolotl', 400, 0)
    ctx['connect'](out, mo)
    setp(mo, 'record', False)
    set_menu(mo, 'imagefiletype', 'jpeg')
    setp(mo, 'file', '/Users/okawa_rikiya/Desktop/20261208.mov')
    o1 = ensure(r, outTOP, 'out1')                       # out1 = live Gray-Scott state (December_08 input)
    ctx['connect'](r.op('rd_out'), o1)
    o2 = ensure(r, outTOP, 'out2')                       # out2 = finished image (plate / optical by Style)
    ctx['connect'](out, o2)
    ctx['retire'](r, 'final_select')
    log('rendering: {} {}x{} -> {} -> {}'.format(rt.path, ctx['OUT_W'], ctx['OUT_H'], bl.path, out.path))
    return out

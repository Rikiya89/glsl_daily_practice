# REACTION-DIFFUSION AXOLOTL | root COMP + centralized custom parameters + quality presets (10_controls)
from td import *  # noqa: F401,F403

PRESETS = {   # Preview / Balanced / High  (spec table; geometry & filaments as fractions)
    'preview':  dict(Simres=256,  Iterations=4,  Geodensity=0.50, Filamentdensity=0.40, Opticalq=0),
    'balanced': dict(Simres=512,  Iterations=8,  Geodensity=0.75, Filamentdensity=0.70, Opticalq=1),
    'high':     dict(Simres=1024, Iterations=16, Geodensity=1.00, Filamentdensity=1.00, Opticalq=2),
}

# (page, kind, name, label, default, min, max)
PARS = [
    ('Reaction Diffusion', 'f', 'Feed', 'Feed Rate F', 0.035, 0.0, 0.1),
    ('Reaction Diffusion', 'f', 'Kill', 'Kill Rate k', 0.060, 0.0, 0.1),
    ('Reaction Diffusion', 'f', 'Du', 'Diffusion U', 0.16, 0.0, 0.4),
    ('Reaction Diffusion', 'f', 'Dv', 'Diffusion V', 0.08, 0.0, 0.2),
    ('Reaction Diffusion', 'f', 'Timestep', 'Time Step', 1.0, 0.05, 1.5),
    ('Reaction Diffusion', 'f', 'Simspeed', 'Simulation Speed', 1.0, 0.0, 1.5),
    ('Reaction Diffusion', 'i', 'Iterations', 'Iterations / Frame', 8, 1, 16),
    ('Reaction Diffusion', 'i', 'Simres', 'Sim Resolution (along body)', 512, 128, 1024),
    ('Reaction Diffusion', 'f', 'Patternscale', 'Pattern Scale', 1.0, 0.5, 1.5),
    ('Reaction Diffusion', 'i', 'Seed', 'Initialization Seed', 7, 0, 999),
    ('Reaction Diffusion', 'i', 'Seedcount', 'Seed Count', 40, 1, 128),
    ('Reaction Diffusion', 't', 'Pause', 'Pause Simulation', 0, 0, 1),
    ('Reaction Diffusion', 'p', 'Resetsim', 'Reset Simulation', 0, 0, 1),
    ('Anatomy', 'f', 'Bodylength', 'Body Length', 1.0, 0.7, 1.4),
    ('Anatomy', 'f', 'Bodythickness', 'Body Thickness', 1.0, 0.6, 1.5),
    ('Anatomy', 'f', 'Headwidth', 'Head Width', 1.0, 0.7, 1.4),
    ('Anatomy', 'f', 'Headlength', 'Head Length', 1.0, 0.7, 1.4),
    ('Anatomy', 'f', 'Gilllength', 'Gill Length', 1.0, 0.4, 1.6),
    ('Anatomy', 'f', 'Gillcurvature', 'Gill Curvature', 1.0, 0.0, 2.0),
    ('Anatomy', 'f', 'Filamentdensity', 'Gill Filament Density', 0.70, 0.2, 1.0),
    ('Anatomy', 'f', 'Finheight', 'Fin Height', 1.0, 0.0, 2.0),
    ('Anatomy', 'f', 'Geodensity', 'Geometry Resolution', 0.75, 0.3, 1.0),
    ('Movement', 'f', 'Breathamp', 'Breathing Amplitude', 1.0, 0.0, 2.0),
    ('Movement', 'i', 'Breathfreq', 'Breathing Cycles / 10 s', 2, 0, 6),
    ('Movement', 'i', 'Swimspeed', 'Swim Cycles / 10 s', 3, 0, 8),
    ('Movement', 'f', 'Tailamp', 'Tail Wave Amplitude', 1.0, 0.0, 2.0),
    ('Movement', 'f', 'Tailfreq', 'Tail Wave Frequency', 0.9, 0.3, 2.0),
    ('Movement', 'f', 'Gillmotion', 'Gill Movement', 1.0, 0.0, 2.0),
    ('Movement', 'f', 'Limbmotion', 'Limb Movement', 1.0, 0.0, 2.0),
    ('Movement', 'f', 'Chemdeform', 'Chemical Deformation', 1.0, 0.0, 2.0),
    ('Movement', 'f', 'Animspeed', 'Global Animation Speed', 1.0, 0.0, 2.0),
    ('Optics', 'f', 'Transmission', 'Transmission', 0.75, 0.0, 1.0),
    ('Optics', 'f', 'Roughness', 'Roughness', 0.12, 0.02, 0.6),
    ('Optics', 'f', 'Ior', 'Index of Refraction', 1.38, 1.0, 1.8),
    ('Optics', 'f', 'Fresnelpow', 'Fresnel Power', 5.0, 1.0, 8.0),
    ('Optics', 'f', 'Reflection', 'Reflection Intensity', 1.0, 0.0, 2.0),
    ('Optics', 'f', 'Attenuation', 'Optical Attenuation', 1.0, 0.0, 3.0),
    ('Optics', 'f', 'Emission', 'Emission Intensity', 0.35, 0.0, 1.5),
    ('Optics', 'f', 'Normalpert', 'Normal Perturbation', 1.0, 0.0, 3.0),
    ('Optics', 'f', 'Rdinfluence', 'Reaction-Diffusion Influence', 1.0, 0.0, 2.0),
    ('Composition', 'f', 'Camrot', 'Camera Rotation (deg)', 30.0, -180.0, 180.0),
    ('Composition', 'f', 'Camelev', 'Camera Elevation (deg)', 18.0, -10.0, 70.0),
    ('Composition', 'f', 'Camdist', 'Camera Distance', 1.0, 0.6, 2.0),
    ('Composition', 'f', 'Camorbit', 'Camera Orbit Amplitude (deg)', 8.0, 0.0, 45.0),
    ('Composition', 'i', 'Camorbitspeed', 'Camera Orbit Cycles / 10 s', 1, 0, 3),
    ('Composition', 'f', 'Posetilt', 'Pose Tilt (deg)', 50.0, -90.0, 90.0),
    ('Composition', 'f', 'Poseyaw', 'Pose Yaw (deg)', -20.0, -180.0, 180.0),
    ('Composition', 's', 'Style', 'Render Style', 'plate', ['plate', 'optical'], None),
    ('Composition', 'f', 'Lightintensity', 'Lighting Intensity', 1.0, 0.0, 2.0),
    ('Quality', 'm', 'Quality', 'Quality Preset', 'balanced', None, None),
    ('Quality', 'p', 'Applyquality', 'Apply Quality Preset', 0, 0, 1),
    ('Quality', 'i', 'Opticalq', 'Optical Complexity (0-2)', 1, 0, 2),
    ('Quality', 't', 'Forcecook', 'Force Cook Every Frame', 1, 0, 1),
]

PAREXEC = r'''# REACTION-DIFFUSION AXOLOTL | control callbacks (fire only on parameter change - no per-frame Python)
PRESETS = %r
def _reset():
    fb = op.AXRD.op('gray_scott/rd_feedback')
    fb.par.resetpulse.pulse()
    print('[AXRD][INFO] simulation reset (seed %%d, %%d seeds, %%dx%%d)' %% (op.AXRD.par.Seed.eval(), op.AXRD.par.Seedcount.eval(), op.AXRD.par.Simres.eval(), op.AXRD.par.Simres.eval() // 2))
def onPulse(par):
    if par.name == 'Resetsim':
        _reset()
    elif par.name == 'Applyquality':
        q = PRESETS[par.owner.par.Quality.eval()]
        for k, v in q.items():
            setattr(par.owner.par, k, v)
        print('[AXRD][INFO] quality preset applied:', par.owner.par.Quality.eval(), q)
        run('op.AXRD.par.Resetsim.pulse()', delayFrames=2)
def onValueChange(par, prev):
    if par.name in ('Seed', 'Seedcount', 'Simres'):
        run('op.AXRD.par.Resetsim.pulse()', delayFrames=2)
''' % (PRESETS,)

FORCECOOK = r'''# REACTION-DIFFUSION AXOLOTL | keeps the living simulation advancing when no viewer pulls it (toggle: Forcecook)
def onFrameStart(frame):
    if op.AXRD.par.Forcecook.eval():
        op.AXRD.op('AXOLOTL_out').cook(force=True)
'''


SECTIONS = ('01_geometry', '02_reaction_diffusion', '03_deformation', '04_materials', '05_lighting', '06_camera',
            '07_render', '08_postprocess', '09_output', '10_controls')


def _add(page, kind, name, label, default, lo, hi):
    if kind == 'f':
        p = page.appendFloat(name, label=label)[0]
    elif kind == 'i':
        p = page.appendInt(name, label=label)[0]
    elif kind == 't':
        p = page.appendToggle(name, label=label)[0]
    elif kind == 'p':
        p = page.appendPulse(name, label=label)[0]
    elif kind == 'm':
        p = page.appendMenu(name, label=label)[0]
        p.menuNames = list(PRESETS)
        p.menuLabels = [k.title() for k in PRESETS]
    elif kind == 's':
        p = page.appendMenu(name, label=label)[0]
        p.menuNames = lo
        p.menuLabels = [k.title() for k in lo]
    if kind in ('f', 'i'):
        p.normMin, p.normMax = lo, hi
        p.min, p.max = lo, hi
        p.clampMin = True
        p.clampMax = kind == 'i'
    if kind != 'p':
        p.default = default
        p.val = default
    return p


def build(ctx):
    log = ctx['log']
    ensure = ctx['ensure']
    parent = op(ctx['PARENT_PATH'])
    if parent is None:
        raise RuntimeError('parent {} not found'.format(ctx['PARENT_PATH']))
    r = ensure(parent, baseCOMP, ctx['ROOT_NAME'], 900, -600)
    ctx['setp'](r, 'opshortcut', ctx['SHORTCUT'])
    r.color = (0.05, 0.17, 0.55)
    r.comment = 'REACTION-DIFFUSION AXOLOTL - LIFE EMERGES FROM EQUATIONS.'
    pages = {p.name: p for p in r.customPages}
    created = 0
    for page, kind, name, label, default, lo, hi in PARS:
        pg = pages.get(page) or r.appendCustomPage(page)
        pages[page] = pg
        if getattr(r.par, name, None) is None:
            _add(pg, kind, name, label, default, lo, hi)
            created += 1
    log('controls: {} custom pars ({} new) on {} pages'.format(len(PARS), created, len(pages)))
    ctx['retire'](r, *SECTIONS)                           # migrate: old section COMPs -> one flat wired network
    c = r
    pe = ctx['text_or'](c, parameterexecuteDAT, 'control_callbacks', PAREXEC)
    setp = ctx['setp']
    setp(pe, 'op', r.path)
    setp(pe, 'pars', '*')
    setp(pe, 'valuechange', True)
    setp(pe, 'onpulse', True)
    setp(pe, 'active', True)
    fc = ctx['text_or'](c, executeDAT, 'force_cook', FORCECOOK, y=-150)
    setp(fc, 'framestart', True)
    setp(fc, 'active', True)
    return r

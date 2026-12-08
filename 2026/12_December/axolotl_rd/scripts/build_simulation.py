# REACTION-DIFFUSION AXOLOTL | simulation: GPU Gray-Scott (seed -> feedback -> 16 chained substeps -> switch -> out)
# Every substep TOP consumes the previous substep. The switch selects substep N = Iterations (0 = Pause, feedback passthrough),
# so only the first N substeps are pulled/cooked each frame. All textures are rgba32float, never read back.
from td import *  # noqa: F401,F403

MAX_STEPS = 16


def _sim_res(ctx, t):
    X = ctx['X']
    ctx['set_menu'](t, 'outputresolution', 'custom')
    ctx['setp'](t, 'resolutionw', expr='int({}Simres)'.format(X))
    ctx['setp'](t, 'resolutionh', expr='int({}Simres) // 2'.format(X))
    ctx['set_menu'](t, 'format', 'rgba32float')


def build(ctx):
    log, ensure, setp, set_menu = ctx['log'], ctx['ensure'], ctx['setp'], ctx['set_menu']
    X = ctx['X']
    r = ctx['root']()
    # the 20-node solver lives collapsed in one COMP; its single output is wired to the root null rd_out
    ctx['retire'](r, 'rd_seed', 'rd_feedback', 'rd_iter', 'rd_seed_pixel', 'rd_step_pixel',
                  *['rd_step{:02d}'.format(i) for i in range(1, MAX_STEPS + 1)])
    c = ensure(r, baseCOMP, 'gray_scott')
    c.color = (0.05, 0.17, 0.55)
    c.comment = 'Gray-Scott solver: seed -> feedback -> 16 substeps -> switch(Iterations)'
    seed_dat = ctx['text_dat'](c, 'rd_seed_pixel', ctx['read_shader'](ctx['AX_ROOT'], 'rd_seed.frag'), -400, 300)
    step_dat = ctx['text_dat'](c, 'rd_step_pixel', ctx['read_shader'](ctx['AX_ROOT'], 'rd_step.frag'), -200, 300)

    seed = ensure(c, glslTOP, 'rd_seed', -400, 0)
    setp(seed, 'pixeldat', seed_dat.path)
    _sim_res(ctx, seed)
    ctx['set_vecs'](seed, [('uSeed', [X + 'Seed', X + 'Seedcount', 6.0, '{}Simres / 512'.format(X)])])

    fb = ensure(c, feedbackTOP, 'rd_feedback', -200, 0)
    ctx['connect'](seed, fb)
    set_menu(fb, 'format', 'rgba32float')

    prev = fb
    steps = []
    for i in range(1, MAX_STEPS + 1):
        s = ensure(c, glslTOP, 'rd_step{:02d}'.format(i), -200 + 150 * i, -200 - 0 * i)
        setp(s, 'pixeldat', step_dat.path)
        _sim_res(ctx, s)
        ctx['set_vecs'](s, [
            ('uRD', [X + 'Du', X + 'Dv', X + 'Feed', X + 'Kill']),
            ('uRD2', ['{0}Timestep * {0}Simspeed'.format(X), '({0}Patternscale * {0}Simres / 512) ** 2'.format(X), 0.0, 0.0]),
        ])
        ctx['connect'](prev, s)
        steps.append(s)
        prev = s

    sw = ensure(c, switchTOP, 'rd_iter', -200 + 150 * (MAX_STEPS + 1), 0)
    want = [fb] + steps
    if list(sw.inputs) != want:
        for conn in sw.inputConnectors:
            conn.disconnect()
        for s in want:
            s.outputConnectors[0].connect(sw)        # multi-input op: appends to next free input
    if list(sw.inputs) != want:
        raise RuntimeError('rd_iter inputs mismatch: ' + str([o.name for o in sw.inputs]))
    idx = 'index' if getattr(sw.par, 'index', None) is not None else None
    if idx is None:
        raise AttributeError('switchTOP has no "index" par: ' + str([p.name for p in sw.pars()][:20]))
    setp(sw, 'index', expr='0 if {0}Pause else max(1, min({1}, int({0}Iterations)))'.format(X, MAX_STEPS))
    setp(fb, 'top', sw.path)

    state = ensure(c, outTOP, 'out1', -200 + 150 * (MAX_STEPS + 2), 0)
    ctx['connect'](sw, state)
    out = ensure(r, nullTOP, 'rd_out')                    # root-level handle: plate1, tissue_mat, deform POPs, out1 read this
    ctx['connect'](c, out)
    out.viewer = True
    log('simulation: seed -> feedback -> {} substeps -> switch(Iterations) -> {}'.format(MAX_STEPS, out.path))
    return out

# REACTION-DIFFUSION AXOLOTL | validation (Textport). Part A runs now; part B is scheduled 120 frames later via run(delayFrames)
# so time-dependent checks (clock, sim evolution, FPS) compare two real frames instead of one frozen frame.
from td import *  # noqa: F401,F403
import time
import numpy as np

R = op('/project1/2026GLSL/December/AXOLOTL_RD')
NAVY = (0.004, 0.008, 0.024)
SNAP = '/private/tmp/claude-501/s/960428052193/scratchpad/renders'


def log(m, lvl='INFO'):
    print('[AXRD][VALIDATE][{}] {}'.format(lvl, m))


def rd():
    return R.op('rd_out').numpyArray()


def part_a():
    if R is None:
        log('AXOLOTL_RD not found - run build_all.py first', 'ERROR'); return
    out = R.op('AXOLOTL_out')
    out.cook(force=True, recurse=True)
    errs = [(o.path, o.errors()) for o in R.findChildren() if o.errors()]
    for p, e in errs:
        log('{} -> {}'.format(p, e), 'ERROR')
    log('compile/cook errors: {}'.format(len(errs)))
    sw = R.op('gray_scott/rd_iter')
    ok_chain = [i.name for i in sw.inputs] == ['rd_feedback'] + ['rd_step{:02d}'.format(i) for i in range(1, 17)]
    log('substep chain feedback->step01..16->switch: {} | active substeps {}'.format(ok_chain, int(sw.par.index.eval())))
    fmts = {o.name: o.par.format.eval() for o in R.op('gray_scott').findChildren(type=glslTOP)}
    log('sim formats all rgba32float: {}'.format(all(v == 'rgba32float' for v in fmts.values())))
    Du, Dv, dt = R.par.Du.eval(), R.par.Dv.eval(), R.par.Timestep.eval() * R.par.Simspeed.eval()
    ls = (R.par.Patternscale.eval() * R.par.Simres.eval() / 512.0) ** 2
    lam = dt * max(Du, Dv) * ls * 16.0 / 3.0
    log('stability dt*D*|lambda_min| = {:.3f} (explicit Euler limit 2.0, shader guard 1.8) -> {}'.format(lam, 'OK' if lam < 2 else 'GUARDED'))
    a = rd()
    log('RD {}x{} | finite {} | U [{:.3f},{:.3f}] V [{:.3f},{:.3f}] Vvar {:.6f}'.format(
        a.shape[1], a.shape[0], bool(np.isfinite(a).all()), a[..., 0].min(), a[..., 0].max(), a[..., 1].min(), a[..., 1].max(), a[..., 1].var()))
    o = R.op('render1')
    log('render {}x{} (target 720x1280)'.format(o.width, o.height))
    img = out.numpyArray()
    corner = img[8:40, 8:40, :3].reshape(-1, 3).mean(0)
    log('background corner {} vs NAVY {} (after level/bloom)'.format(np.round(corner, 4).tolist(), NAVY))
    R.store('axv', dict(f=absTime.frame, t=time.perf_counter(), v=float(a[..., 1].var())))
    log('part A done at absTime.frame {} - part B in 120 frames...'.format(absTime.frame))
    run(_B, delayFrames=120)


_B = r'''
import time, numpy as np
R = op('/project1/2026GLSL/December/AXOLOTL_RD')
s = R.fetch('axv', None)
a = R.op('rd_out').numpyArray()
df = absTime.frame - s['f']; dtw = time.perf_counter() - s['t']
print('[AXRD][VALIDATE][INFO] clock advanced {} frames in {:.2f}s -> {:.1f} FPS (measured)'.format(df, dtw, df / max(dtw, 1e-6)))
print('[AXRD][VALIDATE][INFO] sim evolving: Vvar {:.6f} -> {:.6f} ({}) | finite {}'.format(s['v'], float(a[...,1].var()), 'CHANGED' if abs(a[...,1].var() - s['v']) > 1e-7 else 'STATIC', bool(np.isfinite(a).all())))
for p in ('gray_scott/rd_step08', 'body_deform', 'gill_deform', 'render1', 'bloom1'):
    o = R.op(p); print('[AXRD][VALIDATE][INFO] gpu {:<34} {:.3f} ms'.format(p, getattr(o, 'gpuCookTime', -1)))
R.op('AXOLOTL_out').save('/private/tmp/claude-501/s/960428052193/scratchpad/renders/validate_out.png')
R.op('rd_out').save('/private/tmp/claude-501/s/960428052193/scratchpad/renders/validate_rd.png')
print('[AXRD][VALIDATE][INFO] stills saved to scratchpad/renders/validate_*.png | VALIDATION COMPLETE')
'''


part_a()

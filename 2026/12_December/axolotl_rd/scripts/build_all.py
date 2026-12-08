# REACTION-DIFFUSION AXOLOTL | single entry point (idempotent). Textport:
#   from pathlib import Path; s = Path(project.folder).parent / '2026/12_December/axolotl_rd/scripts/build_all.py'; exec(compile(s.read_text(encoding='utf-8'), str(s), 'exec'))
from td import *  # noqa: F401,F403
from pathlib import Path
import time as _time

AX_ROOT = Path(project.folder).parent / '2026' / '12_December' / 'axolotl_rd'
_SCRIPTS = AX_ROOT / 'scripts'
ORDER = ['build_controls', 'build_simulation', 'build_geometry', 'build_materials', 'build_deformation', 'build_rendering', 'build_plate', 'build_layout']


def _load(name, base=None):
    p = _SCRIPTS / (name + '.py')
    ns = dict(base or {})
    ns['__name__'] = 'axrd_' + name
    exec(compile(p.read_text(encoding='utf-8'), str(p), 'exec'), ns)
    return ns


def make_ctx():
    u = _load('ax_util')
    ctx = {k: u[k] for k in ('log', 'ensure', 'setp', 'set_menu', 'text_dat', 'text_or', 'connect', 'set_vecs',
                             'set_sampler', 'read_shader', 'root', 'report_errors', 'retire', 'wire',
                             'PARENT_PATH', 'ROOT_NAME', 'SHORTCUT', 'X', 'PALETTE', 'OUT_W', 'OUT_H')}
    ctx['AX_ROOT'] = AX_ROOT
    ctx['load'] = _load
    return ctx


def build_all(only=None):
    ctx = make_ctx()
    log = ctx['log']
    t0 = _time.perf_counter()
    log('=== REACTION-DIFFUSION AXOLOTL build start | TD {} build {} | {}'.format(app.version, app.build, AX_ROOT))
    for name in (only or ORDER):
        log('--- ' + name)
        _load(name)['build'](ctx)
    r = ctx['root']()
    r.op('AXOLOTL_out').cook(force=True)       # cook before reporting so errors are current, not stale
    for o in r.findChildren(type=glslPOP) + r.findChildren(type=glslTOP) + r.findChildren(type=glslMAT):
        o.cook(force=True)
    bad = ctx['report_errors'](r.findChildren())
    log('=== build done in {:.2f}s | ops {} | ops with errors {}'.format(_time.perf_counter() - t0, len(r.findChildren()), bad))
    return bad


if __name__ != 'axrd_build_all':
    build_all()

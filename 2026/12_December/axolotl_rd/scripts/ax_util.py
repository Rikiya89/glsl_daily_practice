# REACTION-DIFFUSION AXOLOTL | shared helpers for the Textport build modules (idempotent create/reuse, logging)
from td import *  # noqa: F401,F403  (TouchDesigner runtime)
from pathlib import Path

PARENT_PATH = '/project1/2026GLSL/December'
ROOT_NAME = 'AXOLOTL_RD'
SHORTCUT = 'AXRD'
X = 'op.AXRD.par.'          # expression prefix for centralized controls

# exact palette shared with the Oct-Nov 2026 creature series (20261020 / 20261103 / 20261208 slot)
PALETTE = {
    'COBALT': (0.035, 0.17, 0.62),
    'ULTRA': (0.05, 0.03, 0.40),
    'CYAN': (0.12, 0.82, 1.0),
    'SILVER': (0.80, 0.85, 0.95),
    'NAVY': (0.004, 0.008, 0.024),
}
OUT_W, OUT_H = 720, 1280


def log(msg, level='INFO'):
    print('[AXRD][{}] {}'.format(level, msg))


def shader_dir(ax_root):
    return Path(ax_root) / 'shaders'


def read_shader(ax_root, *names):
    parts = []
    for n in names:
        p = shader_dir(ax_root) / n
        parts.append(p.read_text(encoding='utf-8'))
    return '\n'.join(parts)


def root():
    r = op(PARENT_PATH + '/' + ROOT_NAME)
    if r is None:
        raise RuntimeError('AXOLOTL_RD not built yet - run build_controls first')
    return r


def ensure(parent, optype, name, x=None, y=None):
    """Return existing child `name` if it has the right type, else create it. Never silently replaces a foreign op."""
    o = parent.op(name)
    if o is not None:
        if o.OPType != optype.__name__:
            raise RuntimeError('{} exists with type {} (expected {}) - refusing to overwrite'.format(o.path, o.OPType, optype.__name__))
        log('reuse  {}'.format(o.path))
    else:
        o = parent.create(optype, name)
        log('create {} ({})'.format(o.path, optype.__name__))
    if x is not None:
        o.nodeX = x
    if y is not None:
        o.nodeY = y
    return o


def setp(o, name, value=None, expr=None):
    p = getattr(o.par, name, None)
    if p is None:
        raise AttributeError('{} has no parameter "{}"'.format(o.path, name))
    if expr is not None:
        p.expr = expr
        p.mode = ParMode.EXPRESSION
    else:
        if p.mode != ParMode.CONSTANT:
            p.mode = ParMode.CONSTANT
        p.val = value
    return p


def set_menu(o, name, token):
    p = getattr(o.par, name, None)
    if p is None:
        raise AttributeError('{} has no parameter "{}"'.format(o.path, name))
    if token not in p.menuNames:
        raise ValueError('{}.{}: "{}" not in {}'.format(o.path, name, token, list(p.menuNames)))
    p.mode = ParMode.CONSTANT
    p.val = token


def text_dat(parent, name, text, x=None, y=None):
    d = ensure(parent, textDAT, name, x, y)
    if d.text != text:
        d.text = text
        log('wrote  {} ({} chars)'.format(d.path, len(text)))
    return d


def connect(src, dst, index=0):
    if len(dst.inputConnectors) <= index:
        raise RuntimeError('{} has no input {}'.format(dst.path, index))
    cur = dst.inputs[index] if len(dst.inputs) > index else None
    if cur is not src:
        src.outputConnectors[0].connect(dst.inputConnectors[index])


def set_vecs(o, specs, typed=False):
    """specs: list of (name, [x,y,z,w] each a number or an expression string)."""
    o.seq.vec.numBlocks = max(len(specs), 1)
    for i, (nm, vals) in enumerate(specs):
        setp(o, 'vec{}name'.format(i), nm)
        if typed:
            set_menu(o, 'vec{}type'.format(i), 'vec4')
        for c, v in zip('xyzw', vals):
            pn = 'vec{}value{}'.format(i, c)
            if isinstance(v, str):
                setp(o, pn, expr=v)
            else:
                setp(o, pn, float(v))


def set_sampler(o, idx, name, top_path, filt='linear', eu='hold', ev='repeat'):
    o.seq.sampler.numBlocks = max(o.seq.sampler.numBlocks, idx + 1)
    setp(o, 'sampler{}name'.format(idx), name)
    setp(o, 'sampler{}top'.format(idx), top_path)
    set_menu(o, 'sampler{}extendu'.format(idx), eu)
    set_menu(o, 'sampler{}extendv'.format(idx), ev)
    set_menu(o, 'sampler{}filter'.format(idx), filt)


def report_errors(ops_):
    bad = 0
    for o in ops_:
        e, w = o.errors(recurse=False), o.warnings(recurse=False)
        if e:
            bad += 1
            log('{}: {}'.format(o.path, e), 'ERROR')
        if w:
            log('{}: {}'.format(o.path, w), 'WARN')
    return bad


def text_or(parent, optype, name, text, x=None, y=None):
    """Ensure a DAT of any text-bearing type (text/parameterexecute/execute) holds `text`."""
    d = ensure(parent, optype, name, x, y)
    if d.text != text:
        d.text = text
        log('wrote  {} ({} chars)'.format(d.path, len(text)))
    return d


def retire(parent, *names):
    """Destroy legacy ops replaced by wired In/Out operators (only the named ones, only if present)."""
    for n in names:
        o = parent.op(n)
        if o is not None:
            log('retire {} ({})'.format(o.path, o.OPType))
            o.destroy()


def _out_conn(src, out_name):
    if out_name is None:
        return src.outputConnectors[0]
    for c in src.outputConnectors:
        if c.outOP is not None and c.outOP.name == out_name:
            return c
    raise RuntimeError('{} has no output connector for out op "{}"'.format(src.path, out_name))


def _in_conn(dst, in_name, index):
    if in_name is None:
        return dst.inputConnectors[index]
    for c in dst.inputConnectors:
        if c.inOP is not None and c.inOP.name == in_name:
            return c
    raise RuntimeError('{} has no input connector for in op "{}"'.format(dst.path, in_name))


def wire(src, out_name, dst, in_name=None, index=0):
    """Connect COMP connectors by the NAME of their Out/In operator (connector order depends on node layout)."""
    oc, ic = _out_conn(src, out_name), _in_conn(dst, in_name, index)
    if not any(c.owner is oc.owner and c.index == oc.index for c in ic.connections):
        oc.connect(ic)
        log('wire   {}[{}] -> {}[{}]'.format(src.name, out_name or 0, dst.name, in_name or index))

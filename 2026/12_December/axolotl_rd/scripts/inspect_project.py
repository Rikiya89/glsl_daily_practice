# REACTION-DIFFUSION AXOLOTL | Phase 00 read-only inspection (prints; changes nothing)
from td import *  # noqa: F401,F403


def inspect(parent_path='/project1/2026GLSL/December'):
    print('[AXRD][INSPECT] TD', app.version, 'build', app.build, app.osName, '| project', project.name, project.folder)
    print('[AXRD][INSPECT] cookRate', project.cookRate, 'realTime', project.realTime)
    m = op(parent_path)
    for c in m.children:
        extra = ''
        if c.isTOP:
            extra = '{}x{} {}'.format(c.width, c.height, c.par.format.eval() if hasattr(c.par, 'format') else '')
        print('  {:<24} {:<18} {:<26} in={} {}'.format(c.name, c.OPType, extra, [i.name for i in c.inputs],
                                                     ('ERR ' + c.errors()) if c.errors() else ''))
    import td
    print('[AXRD][INSPECT] POP types available:', len([n for n in dir(td) if n.endswith('POP')]))
    print('[AXRD][INSPECT] render/geo in project:', [o.path for o in op('/project1').findChildren(type=renderTOP)])


inspect()

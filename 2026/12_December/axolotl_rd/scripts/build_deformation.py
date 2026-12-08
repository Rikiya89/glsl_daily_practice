# REACTION-DIFFUSION AXOLOTL | deformation: GLSL POPs (anatomy + animation + chemical coupling) -> Geometry COMPs
# Each part: <part>_rest -> glslPOP (shared anatomy_common.glsl + part shader) -> geo_<part> (in1 -> out1, render flag)
from td import *  # noqa: F401,F403

PART_SHADERS = {'body': 'body_pop.glsl', 'fin': 'fin_pop.glsl', 'gill': 'gills_pop.glsl', 'limb': 'limbs_pop.glsl'}


def pop_uniforms(X):
    return [
        ('uT', ['absTime.seconds * {}Animspeed'.format(X), X + 'Breathamp', X + 'Breathfreq', X + 'Swimspeed']),
        ('uTail', [X + 'Tailamp', X + 'Tailfreq', 1.0, X + 'Chemdeform']),
        ('uBody', [X + 'Bodylength', X + 'Bodythickness', X + 'Headwidth', X + 'Headlength']),
        ('uGill', [X + 'Gilllength', X + 'Gillcurvature', 'int(round(24 * {}Filamentdensity))'.format(X), X + 'Gillmotion']),
        ('uMisc', [X + 'Finheight', X + 'Limbmotion', X + 'Rdinfluence', 0.0]),
    ]


def build(ctx):
    log, ensure, setp, set_menu = ctx['log'], ctx['ensure'], ctx['setp'], ctx['set_menu']
    X = ctx['X']
    r = ctx['root']()
    c = r
    rd_path = r.op('rd_out').path
    common = ctx['read_shader'](ctx['AX_ROOT'], 'anatomy_common.glsl')
    geos = []
    for i, (name, fname) in enumerate(PART_SHADERS.items()):
        y = -i * 250
        sel = r.op(name + '_rest')                          # wired: <part>_rest -> <part>_deform -> geo_<part>
        dat = ctx['text_dat'](c, name + '_compute', common + '\n' + ctx['read_shader'](ctx['AX_ROOT'], fname), 200, y + 120)
        g = ensure(c, glslPOP, name + '_deform', 200, y)
        ctx['connect'](sel, g)
        setp(g, 'computedat', dat.path)
        set_menu(g, 'attrclass', 'point')
        setp(g, 'outputattrs', 'P')                 # P is rewritten; N and Rest are created on the Create Attributes page
        for d in list(g.docked):                     # drop the unused default compute DAT TD docks to a new GLSL POP
            if d.OPType == 'textDAT' and d.name == g.name + '_compute':
                d.destroy()
        g.seq.attr.numBlocks = 2
        set_menu(g, 'attr0name', 'n')
        set_menu(g, 'attr0type', 'dir')
        set_menu(g, 'attr0numcomps', '3')
        set_menu(g, 'attr1name', 'custom')
        setp(g, 'attr1customname', 'Rest')
        set_menu(g, 'attr1type', 'float')
        set_menu(g, 'attr1numcomps', '4')
        ctx['set_vecs'](g, pop_uniforms(X), typed=True)
        ctx['set_sampler'](g, 0, 'sRD', rd_path)
        geo = ensure(c, geometryCOMP, 'geo_' + name, 450, y)
        kids = {k.name for k in geo.children}
        if 'out1' not in kids:                       # fresh Geometry COMP: replace the default content with in1 -> out1
            for k in list(geo.children):
                k.destroy()
            i1 = geo.create(inPOP, 'in1')
            o1 = geo.create(outPOP, 'out1')
            i1.outputConnectors[0].connect(o1)
            o1.render = True
            o1.display = True
            log('geo    {} -> in1/out1'.format(geo.path))
        ctx['connect'](g, geo)
        setp(geo, 'material', r.path + '/tissue_mat')
        set_menu(geo, 'rord', 'yxz') if 'yxz' in geo.par.rord.menuNames else None
        setp(geo, 'rz', expr=X + 'Posetilt')                 # creature pose: rises diagonally through the portrait frame
        setp(geo, 'ry', expr=X + 'Poseyaw')
        geos.append(geo)
    log('deformation: {} GLSL POPs sampling {}'.format(len(geos), rd_path))
    return geos

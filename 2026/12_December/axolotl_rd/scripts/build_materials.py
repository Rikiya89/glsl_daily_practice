# REACTION-DIFFUSION AXOLOTL | materials: optical tissue GLSL MAT (samples the Gray-Scott state directly on the GPU)
from td import *  # noqa: F401,F403


def build(ctx):
    log, ensure, setp, set_menu = ctx['log'], ctx['ensure'], ctx['setp'], ctx['set_menu']
    X = ctx['X']
    r = ctx['root']()
    c = r
    vd = ctx['text_dat'](c, 'tissue_vertex', ctx['read_shader'](ctx['AX_ROOT'], 'tissue_vertex.glsl'), 0, 200)
    pd = ctx['text_dat'](c, 'tissue_pixel', ctx['read_shader'](ctx['AX_ROOT'], 'tissue_pixel.glsl'), 200, 200)
    m = ensure(c, glslMAT, 'tissue_mat', 100, 0)
    set_menu(m, 'glslversion', 'glsl460') if 'glsl460' in m.par.glslversion.menuNames else None
    setp(m, 'vdat', vd.path)
    setp(m, 'pdat', pd.path)
    m.seq.attr.numBlocks = 1
    setp(m, 'attr0name', 'Rest')
    set_menu(m, 'attr0type', 'float4')
    ctx['set_sampler'](m, 0, 'sRD', r.op('rd_out').path)
    ctx['set_vecs'](m, [
        ('uOpt', [X + 'Transmission', X + 'Roughness', X + 'Ior', X + 'Fresnelpow']),
        ('uOpt2', [X + 'Reflection', X + 'Attenuation', X + 'Emission', X + 'Normalpert']),
        ('uOpt3', [X + 'Rdinfluence', X + 'Lightintensity', 'absTime.seconds', X + 'Opticalq']),
    ])
    # premultiplied output, double-sided translucent tissue
    setp(m, 'blending', True)
    set_menu(m, 'srcblend', 'one')
    set_menu(m, 'destblend', 'omsa')
    set_menu(m, 'cullface', 'neither')
    log('materials: {} (vertex {}, pixel {})'.format(m.path, vd.name, pd.name))
    return m

// REACTION-DIFFUSION AXOLOTL | optical tissue vertex shader (positions/normals already deformed on GPU by GLSL POPs)
out Vertex{
    vec3 wp;
    vec3 wn;
    vec4 rest;
    flat int cam;
}oVert;
void main(){
    vec4 w=TDDeform(TDPos());
    oVert.wp=w.xyz;
    oVert.wn=normalize(TDDeformNorm(TDNormal()));
    oVert.rest=TDAttrib_Rest();
    oVert.cam=TDCameraIndex();
    gl_Position=TDWorldToProj(w);
#ifdef TD_PICKING_ACTIVE
    TDWritePickingValues();
#endif
}

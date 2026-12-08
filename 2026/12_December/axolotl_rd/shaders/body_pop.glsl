// REACTION-DIFFUSION AXOLOTL | body + head deformation (GLSL POP, point class). Input: grid (Tex.x -> theta, Tex.y -> s)
void main(){
    const uint id=TDIndex();
    if(id>=TDNumElements()) return;
    vec3 tx=TDIn_Tex();
    float s=clamp(tx.y,0.,1.), th=tx.x*TAU;
    float thick;
    vec3 p=bodyPointRD(s,th,thick);
    const float es=.0025,et=.012;
    float d0;
    vec3 ps=bodyPointRD(min(s+es,1.),th,d0)-bodyPointRD(max(s-es,0.),th,d0);
    vec3 pt=bodyPointRD(s,th+et,d0)-bodyPointRD(s,th-et,d0);
    vec3 n=cross(pt,ps);
    vec3 C,T,Nf,Bf; spineFrame(s,C,T,Nf,Bf);
    if(dot(n,n)<1e-12) n=(s<.5)?-T:T;                                     // closed poles at snout / tail tip
    n=normalize(n);
    if(dot(n,p-C)<0.) n=-n;
    P[id]=p;
    N[id]=n;
    Rest[id]=vec4(s,tx.x,0.,thick);
}

// REACTION-DIFFUSION AXOLOTL | one Gray-Scott forward-Euler substep, isotropic 9-point Laplacian (1/6)[1 4 1;4 -20 4;1 4 1]
// boundaries: x (body s) zero-flux (clamped fetch), y (circumference theta) periodic (wrapped fetch)
// in: sTD2DInputs[0] previous substep (r=U g=V)   out: r=U g=V b=3x3 gaussian V a=U*V*V
out vec4 fragColor;
uniform vec4 uRD;    // Du, Dv, F, k
uniform vec4 uRD2;   // dt, laplacian scale (patternScale*res/512)^2, 0, 0
vec2 at(ivec2 p,ivec2 o,ivec2 res){
    ivec2 q=ivec2(clamp(p.x+o.x,0,res.x-1),(p.y+o.y+res.y)%res.y);
    return texelFetch(sTD2DInputs[0],q,0).rg;
}
void main(){
    ivec2 res=ivec2(uTDOutputInfo.res.zw);
    ivec2 p=ivec2(gl_FragCoord.xy);
    vec2 c=at(p,ivec2(0,0),res);
    vec2 e=at(p,ivec2(1,0),res)+at(p,ivec2(-1,0),res)+at(p,ivec2(0,1),res)+at(p,ivec2(0,-1),res);
    vec2 d=at(p,ivec2(1,1),res)+at(p,ivec2(-1,1),res)+at(p,ivec2(1,-1),res)+at(p,ivec2(-1,-1),res);
    vec2 lap=(4.*e+d-20.*c)*(uRD2.y/6.);
    float Dmax=max(uRD.x,uRD.y)*uRD2.y;
    float dt=min(uRD2.x,1.8/(5.3334*max(Dmax,1e-6)));          // explicit-diffusion stability guard: dt*D*|lambda_min| < 1.8 (< 2)
    float U=c.x,V=c.y,uvv=U*V*V;
    float nU=U+dt*(uRD.x*lap.x-uvv+uRD.z*(1.-U));
    float nV=V+dt*(uRD.y*lap.y+uvv-(uRD.z+uRD.w)*V);
    if(isnan(nU)||isinf(nU)||isnan(nV)||isinf(nV)){nU=1.;nV=0.;}
    nU=clamp(nU,0.,1.); nV=clamp(nV,0.,1.);
    float vs=(4.*c.y+2.*e.y+d.y)/16.;
    fragColor=vec4(nU,nV,vs,nU*nV*nV);
}

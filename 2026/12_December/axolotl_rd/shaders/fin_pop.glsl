// REACTION-DIFFUSION AXOLOTL | dorsal-to-caudal + ventral fin membrane (GLSL POP). Input: 2 copies of a grid (CopyId 0 dorsal, 1 ventral)
vec3 finPoint(float u,float v,float dors,out float s,out float thick){
    s=dors>0.?mix(.27,1.,u):mix(.60,1.,u);
    float th=dors>0.?PI*.5:-PI*.5;
    vec3 C,T,N,B; spineFrame(s,C,T,N,B);
    float tk; vec3 base=bodyPointRD(s,th,tk);
    base=mix(C,base,.86);                                                 // root sunk into the body: no gap
    float tipR=sqrt(max(1.-pow(max(s-.74,0.)/.262,2.),0.));
    float hf=uMisc.x*WS()*(dors>0.?.125*smoothstep(.27,.66,s):.095*smoothstep(.58,.82,s))*tipR;
    hf*=1.+.05*sin(s*71.)*v;                                              // soft scalloped rim
    float t=uT.x;
    float rip=uTail.z*.020*WS()*v*v*sin(TAU*3.*s-lw(uT.w)*t*1.+1.1+dors);  // secondary edge ripple, inherits spine wave
    thick=.022*WS()*(1.-v)+.002;
    return base+N*(dors*hf*(.08+.92*v))+B*rip;
}
void main(){
    const uint id=TDIndex();
    if(id>=TDNumElements()) return;
    vec3 tx=TDIn_Tex();
    float dors=(int(TDIn_CopyId())==0)?1.:-1.;
    float u=tx.y,v=tx.x,s,thick,d0;float sd;
    vec3 p=finPoint(u,v,dors,s,thick);
    vec3 pu=finPoint(min(u+.004,1.),v,dors,sd,d0)-finPoint(max(u-.004,0.),v,dors,sd,d0);
    vec3 pv=finPoint(u,min(v+.02,1.),dors,sd,d0)-finPoint(u,max(v-.02,0.),dors,sd,d0);
    vec3 n=cross(pu,pv);
    n=dot(n,n)<1e-12?vec3(0,0,1):normalize(n);
    P[id]=p;
    N[id]=n;
    Rest[id]=vec4(s,(dors>0.?.25:.75)-dors*.09*v,4.,thick);
}

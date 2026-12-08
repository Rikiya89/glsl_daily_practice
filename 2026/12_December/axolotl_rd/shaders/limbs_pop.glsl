// REACTION-DIFFUSION AXOLOTL | 4 articulated limbs (4 front toes / 5 hind toes) + 2 eyes (GLSL POP)
// Input: 26 copies of a tube grid. CopyId = limb*6 + sub (sub 0 arm, 1..5 toes); 24,25 = eyes. Tex.y along, Tex.x around
vec3 rotAxis(vec3 v,vec3 a,float ang){return v*cos(ang)+cross(a,v)*sin(ang)+a*dot(a,v)*(1.-cos(ang));}
const float LPH[4]=float[4](0.,2.3,3.7,1.1);
const float LCY[4]=float[4](2.,2.,3.,3.);
void limbFrame(int L,out vec3 S,out vec3 E,out vec3 W,out vec3 hf,out vec3 hs,out vec3 N,out vec3 T){
    bool front=L<2; float side=(L%2==0)?1.:-1.;
    float s=front?.285:.545;
    vec3 C,B; spineFrame(s,C,T,N,B);
    float tk; vec3 sp=bodyPointRD(s,sideTheta(-.42,side),tk);
    S=mix(C,sp,.70);
    vec3 lat=side*B;
    float t=uT.x;
    float sw=uMisc.y*uTail.z*(.30*sin(lw(LCY[L])*t+LPH[L])+.08*sin(lw(LCY[L]+3.)*t+2.*LPH[L]));
    float lift=uMisc.y*uTail.z*.18*sin(lw(LCY[L])*t+LPH[L]+1.2);
    vec3 d1=normalize(lat*.95-N*(.16-lift)+T*(front?-.18:.22));          // upper limb splays sideways (elbow lateral)
    vec3 d2=normalize(-N*.55+lat*.30+T*(front?-.55:-.20));                // forearm reaches forward / down
    d1=rotAxis(d1,N,sw*side); d2=rotAxis(d2,N,sw*side*1.3);
    float l1=WS()*(front?.070:.080), l2=WS()*(front?.062:.070);
    E=S+d1*(l1+length(sp-S)); W=E+d2*l2;
    hf=normalize(-T*(front?.75:.35)+lat*.55); hs=normalize(cross(N,hf))*side;
}
vec3 tube(vec3 c,vec3 dc,float r,float ph,vec3 up){
    vec3 Q1=normalize(cross(dc,up)); vec3 Q2=cross(dc,Q1);
    return c+r*(cos(ph)*Q1+sin(ph)*Q2);
}
vec3 limbPoint(int cid,float u,float v,out float thick,out vec4 rest){
    float ph=v*TAU;
    if(cid>=24){                                                          // eyes: small, lateral, slightly embedded
        float side=cid==24?1.:-1.;
        float s=.072*uBody.w;
        vec3 C,T,N,B; spineFrame(s,C,T,N,B);
        float tk; vec3 sp=bodyPointRD(s,sideTheta(.50,side),tk);
        float r=WS()*.021;
        vec3 o=normalize(sp-C);
        vec3 c=sp-o*r*.45;
        float pol=u*PI;
        vec3 a1=normalize(cross(o,T)),a2=cross(o,a1);
        thick=2.*r; rest=vec4(s,.5,3.,thick);
        return c+r*(cos(pol)*o+sin(pol)*(cos(ph)*a1+sin(ph)*a2));
    }
    int L=cid/6, sub=cid%6;
    vec3 S,E,W,hf,hs,N,T; limbFrame(L,S,E,W,hf,hs,N,T);
    bool front=L<2;
    if(sub==0){                                                           // arm: quadratic Bezier S-E-W (smooth elbow)
        vec3 c=mix(mix(S,E,u),mix(E,W,u),u);
        vec3 dc=normalize(2.*(1.-u)*(E-S)+2.*u*(W-E));
        float r=WS()*mix(.030,.015,u)*(1.+.25*exp(-pow((u-.52)/.12,2.)));
        r=mix(r,r*1.45,1.-smoothstep(0.,.25,u));
        thick=2.*r; rest=vec4((front?.285:.545)+.03*u,(L%2==0?.88:.62)+.05*v,2.,thick);
        return tube(c,dc,r,ph,N);
    }
    int nt=front?4:5, i=sub-1;
    if(i>=nt){thick=0.;rest=vec4(0,0,2,0);return W;}                      // unused 5th slot on front limbs collapses inside the wrist
    float a=mix(-.95,.95,float(i)/float(nt-1));
    vec3 dir=normalize(cos(a)*hf+sin(a)*hs-N*.28);
    float lt=WS()*.046*(.80+.30*sin(float(i)*1.3+1.));
    float curl=.25+.1*sin(lw(4.)*uT.x+float(i+L));
    vec3 c=W+dir*lt*u-N*curl*lt*u*u;
    vec3 dc=normalize(dir-2.*N*curl*u);
    float r=WS()*.0075*(1.-.45*u)*sqrt(max(1.-pow(max(u-.86,0.)/.14,2.),0.))+WS()*.0012;
    r=mix(r,WS()*.013,1.-smoothstep(0.,.25,u));
    thick=2.*r; rest=vec4((front?.30:.56)+.02*u,(L%2==0?.88:.62)+.03*float(i),2.,thick);
    return tube(c,dc,r,ph,N);
}
void main(){
    const uint id=TDIndex();
    if(id>=TDNumElements()) return;
    vec3 tx=TDIn_Tex();
    int cid=int(TDIn_CopyId());
    float u=tx.y,v=tx.x,thick,d0; vec4 rest,r0;
    vec3 p=limbPoint(cid,u,v,thick,rest);
    vec3 pu=limbPoint(cid,min(u+.01,1.),v,d0,r0)-limbPoint(cid,max(u-.01,0.),v,d0,r0);
    vec3 pv=limbPoint(cid,u,v+.02,d0,r0)-limbPoint(cid,u,v-.02,d0,r0);
    vec3 n=cross(pv,pu);
    n=dot(n,n)<1e-14?vec3(0,1,0):normalize(n);
    P[id]=p;
    N[id]=n;
    Rest[id]=rest;
}

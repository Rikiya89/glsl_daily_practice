// REACTION-DIFFUSION AXOLOTL | 6 external gill stalks + pinnate filaments (GLSL POP)
// Input: copies of a tube grid. CopyId 0..5 = stalks, 6.. = filaments (stalk = f%6, index along stalk = f/6)
// Tex.y = along (0 root .. 1 tip), Tex.x = around
const float GLEN[3]=float[3](.36,.43,.33);
void stalkRoot(int k,out vec3 R,out vec3 T,out vec3 N,out vec3 B,out float side,out float kk){
    side=k<3?1.:-1.; kk=float(k%3);
    float s=(.170+.024*kk)*uBody.w;
    float psi=.62-.30*kk;
    vec3 C; spineFrame(s,C,T,N,B);
    float tk; R=bodyPointRD(s,sideTheta(psi,side),tk);
    R=mix(C,R,.85);
}
float curlish(float a,float b,float t,float ph){                        // smooth divergence-free-like 2-octave field (loop-safe)
    return sin(a+lw(3.)*t+ph)*.6+sin(1.7*a-b+lw(5.)*t+2.*ph)*.3+sin(2.9*b+lw(7.)*t-ph)*.1;
}
vec3 stalkPos(int k,float t,out vec3 tanD,out vec3 P1,out vec3 P2,out float V){
    vec3 R,T,N,B; float side,kk; stalkRoot(k,R,T,N,B,side,kk);
    vec3 lat=side*B;
    vec3 d0=normalize(lat*(.50+.22*kk)+N*(1.05-.42*kk)+T*(.12+.22*kk));    // crown: upper stalk rises, lower stalk fans out
    float L=uGill.x*GLEN[int(kk)]*WS();
    float tt=uT.x;
    V=rdAt(vec2(.06+.05*t,(kk*.33+(side>0.?0.:.5))+.08*t)).g;
    float amp=uGill.w*uTail.z*(.75+uMisc.z*1.6*clamp(V-.12,-.1,.3));
    vec3 bend=T*.30*uGill.y+lat*.16-N*.10*kk;
    vec3 sway=amp*.045*pow(t,1.4)*(N*curlish(TAU*1.1*t,kk,tt,1.9*float(k))+T*.6*curlish(TAU*.8*t+1.3,kk+2.,tt,3.1*float(k)+.7));
    vec3 g=R+L*(d0*t+bend*t*t)+sway*WS();
    vec3 dg=L*(d0+2.*bend*t);
    tanD=normalize(dg);
    P1=normalize(cross(tanD,N)); if(dot(P1,T)<0.) P1=-P1;                 // P1 points backward-ish along the body
    P2=cross(tanD,P1);
    return g;
}
vec3 gillPoint(int cid,float u,float v,out float thick,out vec2 ruv){
    float F=max(uGill.z,1.);
    float ph=v*TAU;
    if(cid<6){
        vec3 tn,P1,P2; float V;
        vec3 c=stalkPos(cid,u,tn,P1,P2,V);
        float r=WS()*.026*(1.-.66*u)*sqrt(max(1.-pow(max(u-.94,0.)/.06,2.),0.))+WS()*.0035*step(u,.999);
        r=mix(r,r*1.6,1.-smoothstep(0.,.10,u));                           // flared root blends into the head
        thick=2.*r;
        ruv=vec2(.06+.05*u,float(cid%3)*.33+(cid<3?0.:.5)+.08*u+.06*v);
        return c+r*(cos(ph)*P1+sin(ph)*P2);
    }
    int f=cid-6, k=f%6, j=f/6;
    float fj=float(j), hk=h11(fj*7.3+float(k)*13.1);
    float tj=.14+.82*(fj+.5+.35*(hk-.5))/F;
    vec3 tn,P1,P2; float V;
    vec3 base=stalkPos(k,tj,tn,P1,P2,V);
    float sg=(j%2==0)?1.:-1.;
    vec3 fd=normalize(P1*sg*.95+tn*.38+P2*.22*(hk-.5));
    float lf=WS()*(.115-.060*tj)*(.85+.3*hk)*uGill.x;
    float tt=uT.x;
    float osc=uGill.w*uTail.z*(.6+uMisc.z*1.8*clamp(V,0.,.5))*.018*WS();
    vec3 droop=-P2*.22+tn*.35;
    vec3 c=base+lf*(fd*u+droop*u*u)+osc*u*u*P2*sin(TAU*1.3*u-lw(6.)*tt+fj*.9+float(k)*1.7);
    vec3 dc=normalize(lf*(fd+2.*droop*u)+1e-5);
    vec3 Q1=normalize(cross(dc,P2+1e-4)); vec3 Q2=cross(dc,Q1);
    float r=WS()*.0056*(1.-.55*u)*sqrt(max(1.-pow(max(u-.9,0.)/.1,2.),0.))+WS()*.0008;
    thick=2.*r;
    ruv=vec2(.06+.05*tj+.03*u,float(k%3)*.33+(k<3?0.:.5)+.08*tj+.04*sg*u);
    return c+r*(cos(ph)*Q1+sin(ph)*Q2);
}
void main(){
    const uint id=TDIndex();
    if(id>=TDNumElements()) return;
    vec3 tx=TDIn_Tex();
    int cid=int(TDIn_CopyId());
    float u=tx.y,v=tx.x,thick,d0; vec2 ruv,r0;
    vec3 p=gillPoint(cid,u,v,thick,ruv);
    vec3 pu=gillPoint(cid,min(u+.01,1.),v,d0,r0)-gillPoint(cid,max(u-.01,0.),v,d0,r0);
    vec3 pv=gillPoint(cid,u,v+.02,d0,r0)-gillPoint(cid,u,v-.02,d0,r0);
    vec3 n=cross(pv,pu);
    n=dot(n,n)<1e-14?vec3(0,1,0):normalize(n);
    P[id]=p;
    N[id]=n;
    Rest[id]=vec4(ruv,1.,thick);
}

// REACTION-DIFFUSION AXOLOTL | TAB. II. -- antique natural-history plate edition (single GLSL TOP pixel shader)
// 10 s loop (any fps), portrait 9:16 (layout in 1080x1920 units, renders at any 9:16 res). Every time term is TAU*integer*phase => frame(10 s)==frame(0).
// Input 0 (optional): live Gray-Scott state from 02_reaction_diffusion/rd_out (r U, g V, b smoothed V, a UV^2), x = body s, y = theta/TAU.
// Set EXTERNAL_CONTROLS=1 ONLY after binding all CONTROL uniforms on the Vectors page (build_plate.py does it).
#define EXTERNAL_CONTROLS 0
out vec4 fragColor;
uniform float uTimeSeconds;
#if EXTERNAL_CONTROLS
#define CONTROL(name,value) uniform float name
#else
#define CONTROL(name,value) const float name=value
#endif
CONTROL(uBodyLength,1.0);       // .7..1.4
CONTROL(uHeadWidth,1.0);        // .7..1.4  broad flat head
CONTROL(uGillLength,1.0);       // .4..1.6
CONTROL(uFilaments,18.);        // 6..30    rounded: filaments per gill stalk
CONTROL(uFinHeight,1.0);        // 0..2
CONTROL(uSwimSpeed,2.);         // 1..4     rounded: tail waves per loop
CONTROL(uBreathing,1.);         // 0..2
CONTROL(uMotion,1.);            // 0..2     tail / gill / limb sway
CONTROL(uAnimPhase,0.);         // 0..1     loop offset
CONTROL(uRDInfluence,1.);       // 0..2     Gray-Scott field -> cellular skin pigment, gilt, gill sway
CONTROL(uFeed,.035);            // caption only (live value of the solver)
CONTROL(uKill,.060);            // caption only
CONTROL(uMembraneOpacity,1.);   // 0..2
CONTROL(uFresnel,1.);           // 0..2
CONTROL(uEmission,1.);          // 0..3     gilt bioluminescence (UV^2)
CONTROL(uGlow,1.);              // 0..3     watery halo
CONTROL(uShowAnnotations,1.);   // 0/1
CONTROL(uShowText,1.);          // 0/1
CONTROL(uGraphicOpacity,1.);    // 0..1
CONTROL(uInkStrength,1.);       // 0..1.5
CONTROL(uHatch,1.);             // 0..1.5
CONTROL(uWash,1.);              // 0..1.5
CONTROL(uPaperAge,1.);          // 0..1.5
CONTROL(uCameraDistance,1.);
#define MAX_STEPS 160
#define MAX_LAYERS 6
const float PI=3.14159265359,TAU=6.28318530718,LOOP_SECONDS=10.;
const float SHELL_T=.0045;
// ---------- per-frame state ----------
float phase,WS,CW,BL,WSc,HL;
int NF;
float gMat,gS,gV,gIdx,gMinI,gMinIW;bool gTrack;
// ---------- helpers ----------
mat3 rotY3(float a){float c=cos(a),s=sin(a);return mat3(c,0.,-s,0.,1.,0.,s,0.,c);}
mat3 rotX3(float a){float c=cos(a),s=sin(a);return mat3(1.,0.,0.,0.,c,s,0.,-s,c);}
mat3 rotZ3(float a){float c=cos(a),s=sin(a);return mat3(c,s,0.,-s,c,0.,0.,0.,1.);}
float harmonic(float x,float lo,float hi){return clamp(floor(x+.5),lo,hi);}
float h11(float x){return fract(sin(x*127.1+311.7)*43758.5453);}
float smin(float a,float b,float k){float h=clamp(.5+.5*(b-a)/k,0.,1.);return mix(b,a,h)-k*h*(1.-h);}
float capsule(vec3 p,vec3 a,vec3 b,float ra,float rb,out float h){vec3 pa=p-a,ba=b-a;h=clamp(dot(pa,ba)/max(dot(ba,ba),1e-8),0.,1.);return length(pa-ba*h)-mix(ra,rb,h);}
vec4 rdTex(vec2 uv){
    uv.x=clamp(uv.x,.002,.998);uv.y=fract(uv.y);
    if(textureSize(sTD2DInputs[0],0).x<8)return vec4(1.,0.,0.,0.);   // no solver connected
    return texture(sTD2DInputs[0],uv);
}
// ---------- anatomy (same proportions as the POP edition: anatomy_common.glsl) ----------
// Body axis +x = snout, s in 0..1 snout -> tail tip. Lateral traveling wave: z = A(s) sin(2 pi f s - w t + phi).
float tailA(float s){return uMotion*(.025+.17*pow(smoothstep(.16,1.,s),1.6));}
vec3 spine(float s){
    float tr=TAU*(.9*s-WS*phase)+.6;
    float lat=tailA(s)*sin(tr)-tailA(0.)*sin(TAU*(-WS*phase)+.6)*.6;
    lat+=WSc*(.085*sin(PI*1.55*s+.35)-.085*sin(.35))*smoothstep(.12,.45,s);   // graceful static S-curve
    lat+=WSc*.16*pow(smoothstep(.58,1.,s),2.);                                     // tail curls back into the frame
    float bob=.020*uMotion*sin(TAU*phase-1.4*s)+.02*sin(PI*s);
    return vec3(BL*(.42-s),bob,lat);
}
void spineFrame(float s,out vec3 C,out vec3 T,out vec3 N,out vec3 B){
    C=spine(s);T=normalize(spine(min(s+.004,1.))-spine(max(s-.004,0.)));
    N=normalize(vec3(0,1,0)-T.y*T);B=cross(T,N);
}
float snoutK(float s){float q=clamp(s/.070,0.,1.);return pow(1.-pow(1.-q,2.6),.42);}
float tipK(float s){float q=clamp((s-.90)/.10,0.,1.);return sqrt(max(1.-q*q,0.));}
float halfW(float s){
    float w=mix(.190*uHeadWidth,.108,smoothstep(.11*HL,.25*HL,s));
    w-=.020*exp(-pow((s-.215*HL)/.03,2.));
    w=mix(w,.020,smoothstep(.50,.82,s));
    return w*WSc*snoutK(s)*tipK(s);
}
float halfH(float s){
    float h=mix(.060,.098,smoothstep(.10*HL,.30*HL,s));
    h=mix(h,.045,smoothstep(.50,1.,s));
    return h*WSc*snoutK(s)*tipK(s);
}
float breath(float s){return 1.+.028*uBreathing*sin(TAU*CW*phase-2.*s)*smoothstep(.05,.18,s)*(1.-smoothstep(.45,.7,s));}
vec3 surfPoint(float s,float th){                                       // body surface (gill / limb / eye attachment)
    vec3 C,T,N,B;spineFrame(s,C,T,N,B);
    float sn=sin(th),bel=sn<0.?mix(.80,.95,smoothstep(.25,.7,s)):1.;
    return C+halfW(s)*breath(s)*cos(th)*B+halfH(s)*breath(s)*sn*bel*N;
}
float sideTheta(float psi,float side){return side>0.?psi:PI-psi;}
// ----- gills: 3 stalks per side, quadratic curves, pinnate filaments -----
const float GLEN[3]=float[3](.36,.43,.33);
void stalk(int k,out vec3 R,out vec3 d0,out vec3 bend,out float L,out vec3 N,out vec3 T){
    float side=k<3?1.:-1.,kk=float(k%3);
    float s=(.170+.024*kk)*HL;
    vec3 C,B;spineFrame(s,C,T,N,B);
    R=mix(C,surfPoint(s,sideTheta(.62-.30*kk,side)),.85);
    vec3 lat=side*B;
    d0=normalize(lat*(.80+.10*kk)+N*(.42-.22*kk)+T*(.05+.42*kk));          // crown fans sideways and back
    float sw=uMotion*(.10*sin(TAU*(3.*phase)+1.9*float(k))+.05*sin(TAU*(5.*phase)+3.1*float(k)));
    bend=T*(.38+sw)-lat*.10+N*(.08-.10*kk+sw*.5);
    L=uGillLength*GLEN[int(kk)]*WSc;
}
vec3 stalkAt(vec3 R,vec3 d0,vec3 bend,float L,float t){return R+L*(d0*t+bend*t*t);}
// ----- limbs: 4 (front 4 toes, hind 5 toes) -----
vec3 rotAxis(vec3 v,vec3 a,float ang){return v*cos(ang)+cross(a,v)*sin(ang)+a*dot(a,v)*(1.-cos(ang));}
void limb(int L,out vec3 S,out vec3 E,out vec3 W,out vec3 hf,out vec3 hs,out vec3 N){
    bool front=L<2;float side=(L%2==0)?1.:-1.;
    float s=front?.305:.545;
    vec3 C,T,B;spineFrame(s,C,T,N,B);
    vec3 sp=surfPoint(s,sideTheta(-.42,side));
    S=mix(C,sp,.70);
    vec3 lat=side*B;
    float ph=float(L)*1.7;
    float cyc=front?2.:3.;
    float sw=uMotion*.30*sin(TAU*cyc*phase+ph);
    vec3 d1=normalize(lat*.95-N*(.10-.14*uMotion*sin(TAU*cyc*phase+ph+1.2))+T*(front?-.05:.22));
    vec3 d2=normalize(-N*.55+lat*.30+T*(front?-.55:-.20));
    d1=rotAxis(d1,N,sw*side);d2=rotAxis(d2,N,sw*side*1.3);
    E=S+d1*(WSc*(front?.090:.085)+length(sp-S));W=E+d2*WSc*(front?.072:.072);
    hf=normalize(-T*(front?.75:.35)+lat*.55);hs=normalize(cross(N,hf))*side;
}
// ---------- per-frame anatomy cache (identical for every pixel / march step: computed once, read by map()) ----------
vec3 cLS[4],cLE[4],cLW[4],cLhf[4],cLhs[4],cLN[4];
vec3 cGR[6],cGd0[6],cGb[6],cGN[6],cGT[6],cGmid[6];float cGL[6];
vec3 cEye[2];
void precomputeAnatomy(){
    for(int L=0;L<4;L++)limb(L,cLS[L],cLE[L],cLW[L],cLhf[L],cLhs[L],cLN[L]);
    for(int k=0;k<6;k++){stalk(k,cGR[k],cGd0[k],cGb[k],cGL[k],cGN[k],cGT[k]);cGmid[k]=stalkAt(cGR[k],cGd0[k],cGb[k],cGL[k],.5);}
    for(int e=0;e<2;e++){
        float side=e==0?1.:-1.;float se=.072*HL;
        vec3 sp=surfPoint(se,sideTheta(.50,side));vec3 Ce=spine(se);
        cEye[e]=sp-normalize(sp-Ce)*.009*WSc;
    }
}
// ---------- SDF ----------
// Materials: 1 skin shell, 2 gill stalk, 3 gill filament, 4 limb (inside skin), 5 eye, 6 fin (inside skin), 7 vertebral column
float bodySolid(vec3 p,out float s,out float th,out float fin){
    s=clamp((.42*BL-p.x)/BL,0.,1.);
    for(int it=0;it<2;it++){                                                 // Newton: true closest spine point (curled tail)
        vec3 c0=spine(s),dc=(spine(min(s+.004,1.))-spine(max(s-.004,0.)))/.008;
        s=clamp(s+dot(p-c0,dc)/max(dot(dc,dc),1e-6),0.,1.);
    }
    vec3 C,T,N,B;spineFrame(s,C,T,N,B);
    vec3 q=p-C;
    float qz=dot(q,B),qy=dot(q,N),qx=dot(q,T);
    float a=max(halfW(s)*breath(s),1e-4),b=max(halfH(s)*breath(s),1e-4);
    float bel=qy<0.?mix(.80,.95,smoothstep(.25,.7,s)):1.;
    th=atan(qy,qz);
    float psi=atan(qy,abs(qz));
    float headM=1.-smoothstep(.10*HL,.22*HL,s);
    float r=1.-.10*headM*smoothstep(.2,1.,sin(th));
    float mouthM=smoothstep(.012,.035,s)*(1.-smoothstep(.10*HL,.14*HL,s));
    r*=1.-.075*mouthM*exp(-pow((psi-(-.42+2.2*(s-.03)))/.055,2.));
    float e=(length(vec2(qz/a,qy/(b*bel)))-1.)*min(a,b*bel)*r;
    float ends=max((.42*BL-p.x)-BL,p.x-.42*BL);
    float d=max(max(e,ends),abs(qx)-max(a,b)*1.3);
    // dorsal-to-caudal + ventral fin membrane
    float tipR=sqrt(max(1.-pow(max(s-.86,0.)/.145,2.),0.));                           // fin carries to a rounded caudal tip
    float hd=uFinHeight*WSc*.125*smoothstep(.27,.66,s)*tipR, hv=uFinHeight*WSc*.095*smoothstep(.58,.82,s)*tipR;
    float rip=uMotion*.016*WSc*sin(TAU*(3.*s-WS*phase)+1.1);
    float v=clamp((qy-b)/max(hd,1e-4),0.,1.);
    float th1=.0035*WSc*(1.-.7*v)+.0012;
    float dfin=max(abs(qz-rip*v*v)-th1,max(qy-(b+hd),.4*b-qy));
    float vv=clamp((-qy-b)/max(hv,1e-4),0.,1.);
    float dven=max(abs(qz-rip*vv*vv)-th1,max(-qy-(b*bel+hv),.4*b-(-qy)));
    if(hd<.002)dfin=1e3;if(hv<.002)dven=1e3;
    fin=max(min(dfin,dven),abs(qx)-(b+max(hd,hv))*1.2);                         // bounded along the tangent (no extrusion)
    return smin(d,fin,.012);
}
float limbs(vec3 p){
    float d=1e3,h;
    for(int L=0;L<4;L++){
        vec3 S=cLS[L];
        vec3 E=cLE[L],W=cLW[L],hf=cLhf[L],hs=cLhs[L],N=cLN[L];
        float dl=capsule(p,S,E,.030*WSc,.020*WSc,h);
        dl=smin(dl,capsule(p,E,W,.020*WSc,.015*WSc,h),.012*WSc);
        int nt=L<2?4:5;
        for(int i=0;i<5;i++){
            if(i>=nt)break;
            float a=mix(-.95,.95,float(i)/float(nt-1));
            vec3 dir=normalize(cos(a)*hf+sin(a)*hs-N*.28);
            float lt=WSc*.046*(.80+.30*sin(float(i)*1.3+1.));
            dl=smin(dl,capsule(p,W,W+dir*lt-N*.012*WSc,.0085*WSc,.0045*WSc,h),.008*WSc);
        }
        d=min(d,dl);
    }
    return d;
}
float gills(vec3 p,out float tBest,out float isFil){
    float d=1e3;tBest=0.;isFil=0.;
    for(int k=0;k<6;k++){
        vec3 R=cGR[k],d0=cGd0[k],bend=cGb[k],N=cGN[k],T=cGT[k];float L=cGL[k];
        vec3 mid=cGmid[k];
        if(length(p-mid)>L*.75+.16*WSc*uGillLength+.05)continue;      // bounding sphere per stalk
        float ds=1e3,tk=0.;
        vec3 prev=R;
        for(int i=1;i<=5;i++){
            float t1=float(i)/5.;vec3 cur=stalkAt(R,d0,bend,L,t1);
            float h;float dd=capsule(p,prev,cur,WSc*.015*(1.-.62*(t1-.2)),WSc*.015*(1.-.62*t1)+.0015,h);
            if(dd<ds){ds=dd;tk=t1-.2+.2*h;}
            prev=cur;
        }
        if(ds<d){d=ds;tBest=tk;isFil=0.;gIdx=float(k);}
        // filaments: nearest 3 by parameter, alternating sides (pinnate)
        float F=float(NF);
        float jf=floor((tk-.14)/.82*F);
        for(int o=-1;o<=1;o++){
            float j=jf+float(o);
            if(j<0.||j>=F)continue;
            float hk=h11(j*7.3+float(k)*13.1);
            float tj=.14+.82*(j+.5+.35*(hk-.5))/F;
            vec3 g=stalkAt(R,d0,bend,L,tj),tn=normalize(d0+2.*bend*tj);
            vec3 P1=normalize(cross(tn,N));if(dot(P1,T)<0.)P1=-P1;vec3 P2=cross(tn,P1);
            float sg=mod(j,2.)<.5?1.:-1.;
            vec3 fd=normalize(P1*sg*.95+tn*.38+P2*.22*(hk-.5));
            float lf=WSc*(.130-.075*tj)*(.85+.3*hk)*uGillLength;
            float sway=uMotion*.25*sin(TAU*(6.*phase)+j*.9+float(k)*1.7);
            vec3 m1=g+fd*lf*.55-P2*lf*(.06+sway*.15),e1=g+fd*lf-P2*lf*(.22+sway*.35)+tn*lf*.25;
            float h;
            float df=min(capsule(p,g,m1,.0040*WSc,.0030*WSc,h),capsule(p,m1,e1,.0030*WSc,.0011*WSc,h));
            if(df<d){d=df;tBest=tj;isFil=1.;gIdx=float(k);}
        }
    }
    return d;
}
vec2 map(vec3 p){
    float s,th,fin;
    float dB=bodySolid(p,s,th,fin);
    float dL=limbs(p);
    float dSolid=smin(dB,dL,.02*WSc);
    float d=abs(dSolid)-SHELL_T,m=1.;
    float limbMat=dL<dB+.004?1.:0.;
    gS=s;gV=th/TAU;
    if(fin<dB+.003&&fin<.02)m=6.;else if(limbMat>.5)m=4.;
    // vertebral column + bead-like centra (internal structure seen through the skin)
    vec3 C=spine(s);
    float cent=pow(abs(cos(PI*s*38.)),6.);
    float dv=length(p-C)-WSc*(.010+.006*cent)*(1.-smoothstep(.85,.98,s))*smoothstep(.06,.12,s);
    if(dv<d){d=dv;m=7.;}
    // eyes: small, lateral, slightly embedded
    for(int e=0;e<2;e++){
        float de=length(p-cEye[e])-.021*WSc;
        if(de<d){d=de;m=5.;}
    }
    float tg,isF;float dg=gills(p,tg,isF);
    if(dg<d){d=dg;m=isF>.5?3.:2.;gS=tg;}
    float dIn=min(dv,dg);
    if(gTrack&&dIn<gMinI){gMinI=dIn;gMinIW=s;}
    gMat=m;
    return vec2(d,m);
}
vec3 normalAt(vec3 p,float e){
    bool tr=gTrack;gTrack=false;
    vec2 k=vec2(1.,-1.);
    vec3 n=normalize(k.xyy*map(p+k.xyy*e).x+k.yyx*map(p+k.yyx*e).x+k.yxy*map(p+k.yxy*e).x+k.xxx*map(p+k.xxx*e).x);
    gTrack=tr;return n;
}
// {{FONT}}
// {{STRINGS}}
// {{PLATE}}
// ---------- typography ----------
float typography(vec2 pr,float ps,float phase){
    float tcov=0.;
    TEXT(120.,3.6,s_TAB(),.1,0.,540.,1)
    TEXT(120.,2.9,s_SPEC(),.08,0.,110.,0)
    if(abs(pr.y-(120.-2.4*2.9))<13.9){int n=s_PHASIS();int ph=int(phase*1000.);n=appendInt(n,ph/1000,1);gB[n++]=DOT;n=appendInt(n,ph%1000,3);tcov=max(tcov,drawText(pr,vec2(970.,120.),2.9,.08,0.,n,2,ps));}
    TEXT(236.,7.6,s_T1(),.16,0.,540.,1)
    TEXT(313.,10.4,s_T2(),.22,0.,540.,1)
    TEXT(394.,3.2,s_SUB(),.06,0.,540.,1)
    TEXT(1600.,3.7,s_CAP(),.05,0.,540.,1)
    if(abs(pr.y-(1644.-2.4*3.1))<14.9){int n=s_L1A();int f=int(uFeed*1000.+.5);gB[n++]=DIG0;gB[n++]=DOT;n=appendInt(n,f,3);n=s_L1B(n);int k=int(uKill*1000.+.5);gB[n++]=DIG0;gB[n++]=DOT;n=appendInt(n,k,3);tcov=max(tcov,drawText(pr,vec2(540.,1644.),3.1,.05,0.,n,1,ps));}
    if(abs(pr.y-(1670.-2.4*3.1))<14.9){int n=s_L2A();n=appendInt(n,NF,2);tcov=max(tcov,drawText(pr,vec2(540.,1670.),3.1,.05,0.,n,1,ps));}
    TEXT(1718.,2.9,s_DISC(),.05,0.,540.,1)
    tcov=max(tcov,rectRule(pr,vec2(40.),vec2(1040.,1880.),2.4,ps));
    tcov=max(tcov,rectRule(pr,vec2(52.),vec2(1028.,1868.),1.,ps));
    tcov=max(tcov,cov(segD(pr,vec2(110.,142.),vec2(970.,142.)),1.2,ps));
    tcov=max(tcov,cov(segD(pr,vec2(300.,352.),vec2(500.,352.)),1.2,ps));
    tcov=max(tcov,cov(segD(pr,vec2(580.,352.),vec2(780.,352.)),1.2,ps));
    tcov=max(tcov,clamp(.5-(abs(pr.x-540.)+abs(pr.y-352.)-8.)/ps,0.,1.));
    return tcov;
}
// ---------- shading ----------
float plateHit(vec3 p,vec3 n,vec3 rd,float eps,out float thick,out vec3 pig,out float pa,out float ink,out float hd,out float gilt){
    float m=gMat,s=gS;
    float ndv=clamp(dot(n,-rd),0.,1.);
    float F=pow(1.-ndv,3.2);
    float dif=.5+.5*dot(n,Lk);
    float pl=pow(.5+.5*cos(TAU*(1.4*s-WS*phase)),8.);
    float al;
    pig=vec3(1.);pa=0.;ink=0.;hd=0.;gilt=0.;
    vec4 rd4=rdTex(vec2(s,gV));
    float ki=uRDInfluence;
    float Vn=clamp(rd4.b/.30,0.,1.)*ki,Rn=clamp(rd4.a/.03,0.,1.)*ki;
    float cellEdge=smoothstep(.05,0.,abs(rd4.b-.16))*ki;
    if(m<1.5){                                  // skin: leucistic rose wash, Gray-Scott cells, engraved cell outlines
        pig=mix(ROSE,mix(BLUE,TEAL,.45),smoothstep(.20,.80,Vn));
        pa=clamp((.05+.22*F*uFresnel+.30*Vn)*uWash*uMembraneOpacity,0.,.55);
        ink=clamp(pow(F,3.)*1.3*uFresnel+cellEdge*.55,0.,1.)*uInkStrength;
        hd=clamp((1.-dif)*1.2-.45+F*.25,0.,1.)*.65*uHatch;
        gilt=Rn*.30+pl*.06*Vn;
        al=clamp((.07+.46*F*uFresnel+.22*Vn)*uMembraneOpacity,0.,.85);
        thick=2.3*SHELL_T+2.*eps;
    }else if(m<2.5){ pig=mix(MADDER,ROSE,.35);pa=.60;ink=(.45+.4*F)*uInkStrength;hd=clamp(.8-dif,0.,1.)*.35*uHatch;gilt=pl*.25;al=.70;thick=.012;     // gill stalk
    }else if(m<3.5){ pig=mix(ROSE,VERM,.25+.6*s);pa=.42;ink=.32*uInkStrength;gilt=pl*.15;al=.38;thick=.006;                            // filament
    }else if(m<4.5){                                                                                                              // limb skin
        pig=mix(ROSE,BLUE,Vn*.6);pa=clamp((.16+.3*F)*uWash,0.,.7);ink=clamp(pow(F,2.5)*1.2,0.,1.)*uInkStrength;
        hd=clamp((1.-dif)*1.2-.4,0.,1.)*.6*uHatch;al=clamp(.12+.5*F,0.,.85);thick=2.3*SHELL_T+2.*eps;
    }else if(m<5.5){ pig=INK*1.6;pa=.95;ink=.9*uInkStrength;gilt=step(.985,dot(reflect(rd,n),Lk))*.9;al=1.;thick=.05;               // eye
    }else if(m<6.5){                                                                                                              // fin membrane with radial fin rays
        float rays=pow(abs(cos(s*PI*70.)),24.);
        pig=mix(TEAL,ROSE,.5);pa=clamp((.05+.22*F)*uWash,0.,.4);ink=clamp(pow(F,3.)+rays*.30,0.,1.)*uInkStrength;
        al=clamp(.04+.30*F+.06*rays,0.,.6);thick=2.3*SHELL_T+2.*eps;
    }else{ pig=OCHRE;pa=.55;ink=(.35+.3*pow(abs(cos(PI*s*38.)),6.))*uInkStrength;gilt=pl*.3;al=.6;thick=.012;                      // vertebrae
    }
    return al;
}
void main(){
    float seconds=uTimeSeconds;
    if(isnan(seconds)||isinf(seconds))seconds=0.;
    phase=fract(seconds/LOOP_SECONDS+uAnimPhase);
#ifdef DEBUG_T
    phase=DEBUG_T;
#endif
    WS=harmonic(uSwimSpeed,1.,4.);CW=WS+1.;
    NF=int(harmonic(uFilaments,6.,30.));
    BL=2.4*clamp(uBodyLength,.6,1.5);WSc=BL/2.4;HL=1.;
    precomputeAnatomy();
    vec2 res=uTDOutputInfo.res.zw;float aspect=res.x/max(res.y,1.);float ps=1920./max(res.y,1.);
    vec2 pr=vec2(vUV.x*1080.,(1.-vUV.y)*1920.);
    // camera loop (integer harmonics): orbit +-24 deg around the long axis, elevation drift, gentle dolly
    float az=radians(24.*sin(TAU*phase)),elv=radians(7.+5.*sin(TAU*phase+1.3)+2.*sin(TAU*2.*phase));
    vec3 eyeDir=vec3(sin(az)*cos(elv),sin(elv),cos(az)*cos(elv));
    vec3 fw=-eyeDir,rt=normalize(cross(fw,vec3(0.,1.,0.))),up=cross(rt,fw);
    float tanH=tan(radians(26.)*.5);
    vec3 tgt=vec3(0.,-.04+.04*sin(TAU*phase+.4),0.);
    vec3 ro=tgt+eyeDir*(10.6+.55*cos(TAU*phase))*max(uCameraDistance,.5);
    vec2 uv=(vUV.st-.5)*vec2(aspect,1.)*2.;
    vec3 rd=normalize(fw+(uv.x*rt+uv.y*up)*tanH);
    // pose: body +x (snout) -> screen up, dorsum toward the viewer, rolled 26 deg so fin and flank read; slight diagonal lean
    mat3 Mb=mat3(vec3(0.,1.,0.),vec3(0.,0.,1.),vec3(1.,0.,0.));
    mat3 Rbw=rotZ3(radians(-7.+3.*sin(TAU*phase+2.)))*Mb*rotX3(radians(22.+10.*sin(TAU*phase+.9)));
    vec3 bo=vec3(-.05*BL,0.,0.);
    vec3 rob=(ro-tgt)*Rbw+bo,rdb=rd*Rbw;
    Lk=normalize(vec3(-.55,.65,.55))*Rbw;Lr=normalize(vec3(.6,.2,-.7))*Rbw;
    vec3 cB=vec3(-.08*BL,.05,0.);float RB=.62*BL+.32;                  // bounding sphere (body space)
    vec3 oc=rob-cB;float bq=dot(oc,rdb),cq=dot(oc,oc)-RB*RB,disc=bq*bq-cq;
    float tmin=1e3,tmax=-1e3;
    if(disc>0.){float sq=sqrt(disc);tmin=-bq-sq;tmax=-bq+sq;}
    vec3 Pm=vec3(1.);float Tr=1.,inkC=0.,hd=0.,gilt=0.;
    gMinI=1e3;gMinIW=0.;gTrack=true;
    if(tmax>tmin){
        float t=max(tmin,0.);int layers=0;
        for(int i=0;i<MAX_STEPS;i++){
            vec3 pos=rob+rdb*t;
            float eps=max(.0005,t*.00012);
            float dist=map(pos).x;
            if(dist<eps){
                vec3 n=normalAt(pos,max(.0008,t*.0002));
                if(dot(n,rdb)>0.)n=-n;
                gTrack=false;map(pos);gTrack=true;
                float matId=gMat,thick,pa,ink,hdn,gl;vec3 pig;
                float al=plateHit(pos,n,rdb,eps,thick,pig,pa,ink,hdn,gl);
                Pm=max(Pm*mix(vec3(1.),pig,pa),vec3(.42,.40,.44));
                inkC=max(inkC,ink*(.35+.65*Tr));
                hd=min(1.,hd+hdn*Tr);
                gilt=max(gilt,gl*(.5+.5*Tr));
                Tr*=1.-al*(matId==1.||matId==4.||matId==6.?1.:.35);
                t+=thick;layers++;
                if(layers>=MAX_LAYERS||Tr<.02)break;
            }else t+=max(dist*.7,eps*.5);
            if(t>tmax)break;
        }
    }
    gTrack=false;
    float mi=max(gMinI,0.);
    float halo=(.10*exp(-26.*mi)+.035*exp(-7.*mi))*uGlow;
    Pm*=mix(vec3(1.),TEAL,clamp(halo*2.,0.,.35)*uWash);
    vec3 col=paperAt(pr);
    col*=pow(Pm,vec3(.85+.3*fbm(pr/7.)));
    float fj=floor(phase*120.);
    vec2 pj=pr+(vec2(vh(vec2(fj,1.)),vh(vec2(fj,2.)))-.5)*1.4;
    float lines=max(inkC,hatch(pj,hd,ps)*smoothstep(.03,.12,hd)*.7)*clamp(uGraphicOpacity,0.,1.);
    col=mix(col,INK,lines*.92);
    col=mix(col,GOLD*(.85+.3*vn(pr*.12)),clamp(gilt*uEmission,0.,1.)*.85);
    // ----- lettered callouts (A gills, B fore limb, C Gray-Scott skin, D caudal fin), projected through the same camera -----
    float ink2=0.;
    if(uShowAnnotations>.5){
        vec3 R,d0,bend,Ng,Tg;float L;stalk(0,R,d0,bend,L,Ng,Tg);
        vec3 R2,d2,bend2,Ng2,Tg2;float L2;stalk(3,R2,d2,bend2,L2,Ng2,Tg2);
        if(projectW(Rbw*(stalkAt(R2,d2,bend2,L2,.9)-bo)+tgt,ro,fw,rt,up,tanH,aspect).x>projectW(Rbw*(stalkAt(R,d0,bend,L,.9)-bo)+tgt,ro,fw,rt,up,tanH,aspect).x){R=R2;d0=d2;bend=bend2;L=L2;}
        vec3 S,E,W,hf,hs,Nl;limb(0,S,E,W,hf,hs,Nl);
        vec3 Sb,Eb,Wb,hfb,hsb,Nlb;limb(1,Sb,Eb,Wb,hfb,hsb,Nlb);if(projectW(Rbw*(Wb-bo)+tgt,ro,fw,rt,up,tanH,aspect).x<projectW(Rbw*(W-bo)+tgt,ro,fw,rt,up,tanH,aspect).x)W=Wb;
        vec3 b1=stalkAt(R,d0,bend,L,.92),b2=W,b3=surfPoint(.40,1.2),b4=surfPoint(.80,PI*.5)+vec3(0.,.07*WSc*uFinHeight,0.);
        vec3 off=bo;
        vec3 wp1=Rbw*(b1-off)+tgt,wp2=Rbw*(b2-off)+tgt,wp3=Rbw*(b3-off)+tgt,wp4=Rbw*(b4-off)+tgt;
        vec2 A1=projectW(wp1,ro,fw,rt,up,tanH,aspect),A2=projectW(wp2,ro,fw,rt,up,tanH,aspect);
        vec2 A3=projectW(wp3,ro,fw,rt,up,tanH,aspect),A4=projectW(wp4,ro,fw,rt,up,tanH,aspect);
        vec2 S1=vec2(962.,560.),S2=vec2(118.,760.),S3=vec2(962.,1060.),S4=vec2(118.,1400.);
        vec2 E1=S1+vec2(-22.,0.),E2=S2+vec2(22.,0.),E3=S3+vec2(-22.,0.),E4=S4+vec2(22.,0.);
        ink2=max(ink2,cov(segD(pr,A1,E1),1.1,ps));ink2=max(ink2,cov(segD(pr,A2,E2),1.1,ps));
        ink2=max(ink2,cov(segD(pr,A3,E3),1.1,ps));ink2=max(ink2,cov(segD(pr,A4,E4),1.1,ps));
        ink2=max(ink2,clamp(.5-(length(pr-A1)-2.6)/ps,0.,1.));ink2=max(ink2,clamp(.5-(length(pr-A2)-2.6)/ps,0.,1.));
        ink2=max(ink2,clamp(.5-(length(pr-A3)-2.6)/ps,0.,1.));ink2=max(ink2,clamp(.5-(length(pr-A4)-2.6)/ps,0.,1.));
        float tc=0.;
        if(abs(pr.y-S1.y)<40.){int n=s_LA();tc=max(tc,drawText(pr,vec2(S1.x,S1.y+12.),4.1,0.,0.,n,1,ps));}
        if(abs(pr.y-S2.y)<40.){int n=s_LB();tc=max(tc,drawText(pr,vec2(S2.x,S2.y+12.),4.1,0.,0.,n,1,ps));}
        if(abs(pr.y-S3.y)<40.){int n=s_LC();tc=max(tc,drawText(pr,vec2(S3.x,S3.y+12.),4.1,0.,0.,n,1,ps));}
        if(abs(pr.y-S4.y)<40.){int n=s_LD();tc=max(tc,drawText(pr,vec2(S4.x,S4.y+12.),4.1,0.,0.,n,1,ps));}
        ink2=max(ink2,tc);
    }
    if(uShowText>.5)ink2=max(ink2,typography(pr,ps,phase));
    col=mix(col,INK*(.95+.1*vh(pr+3.)),ink2*.93*clamp(uGraphicOpacity,0.,1.));
    fragColor=TDOutputSwizzle(vec4(col,1.));
}

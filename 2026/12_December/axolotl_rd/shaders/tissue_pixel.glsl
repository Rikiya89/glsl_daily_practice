// REACTION-DIFFUSION AXOLOTL | optical biological tissue
// Field mapping: U -> transmission, V -> skin pattern, UV^2 -> emission, grad V -> normal perturbation, U-V -> roughness
// Palette (exact, project series): COBALT ULTRA CYAN SILVER NAVY - no other hues.
uniform vec4 uOpt;    // transmission, roughness, ior, fresnel power
uniform vec4 uOpt2;   // reflection, attenuation, emission, normal perturbation
uniform vec4 uOpt3;   // rd influence, light intensity, time, optical quality (0 low 1 med 2 high)
uniform sampler2D sRD;
in Vertex{
    vec3 wp;
    vec3 wn;
    vec4 rest;
    flat int cam;
}iVert;
layout(location=0) out vec4 oFragColor;
const float PI=3.14159265359,TAU=6.28318530718;
const vec3 COBALT=vec3(.035,.17,.62),ULTRA=vec3(.05,.03,.40),CYAN=vec3(.12,.82,1.),SILVER=vec3(.80,.85,.95),NAVY=vec3(.004,.008,.024);
vec3 envRefl(vec3 R,float rough){                                        // abstract lab: navy void, cobalt floor-glow, silver light panels
    float w=mix(.10,.45,rough);
    vec3 c=mix(NAVY,COBALT*.22,smoothstep(-.4,.9,R.y));
    float panel=exp(-pow((R.x-.45)/w,2.))*smoothstep(-.1,.6,R.y)*smoothstep(.0,.5,-R.z+.4);
    float strip=exp(-pow((R.y-.82)/(w*.6),2.))*.55;
    return c+SILVER*(panel*.9+strip)*(1.-.6*rough);
}
void main(){
    TDCheckDiscard();
    vec4 rs=iVert.rest;
    int part=int(rs.z+.5);
    vec3 n=normalize(iVert.wn);
    if(!gl_FrontFacing) n=-n;
    vec3 camP=uTDMats[iVert.cam].camInverse[3].xyz;
    vec3 V=normalize(camP-iVert.wp);
    if(dot(n,V)<0.) n=normalize(n-V*dot(n,V)*1.02);
    vec4 rd=texture(sRD,vec2(clamp(rs.x,.001,.999),rs.y));
    float ki=uOpt3.x;
    float Uc=rd.r,Vc=rd.g,Vs=rd.b;
    float Vn=clamp(Vs/.32,0.,1.);
    float Rn=clamp(rd.a/.030,0.,1.);
    // gradient-based normal perturbation (surface gradient, no tangent frame needed)
    float h=Vs*uOpt2.w*ki*.045;
    vec3 dpx=dFdx(iVert.wp),dpy=dFdy(iVert.wp);
    vec3 r1=cross(dpy,n),r2=cross(n,dpx);
    float det=dot(dpx,r1);
    vec3 sg=sign(det)*(dFdx(h)*r1+dFdy(h)*r2);
    if(abs(det)>1e-12) n=normalize(abs(det)*n-sg);
    float NoV=clamp(dot(n,V),1e-3,1.);
    // optics
    float ior=uOpt.z;
    float F0=pow((ior-1.)/(ior+1.),2.);
    float F=F0+(1.-F0)*pow(1.-NoV,uOpt.w);
    float rough=clamp(uOpt.y*(.55+ki*.9*clamp(Uc-Vc,0.,1.)),.03,.7);
    float a2=rough*rough*rough*rough;
    float li=uOpt3.y;
    vec3 Lk=normalize(vec3(-.55,.75,.45)),Lr=normalize(vec3(.6,.25,-.9));
    vec3 Hk=normalize(Lk+V);
    float NoH=clamp(dot(n,Hk),0.,1.);
    float D=a2/(PI*pow(NoH*NoH*(a2-1.)+1.,2.));
    float spec=D*.25*clamp(dot(n,Lk),0.,1.)*li;
    // tissue: U modulates transmission, V draws the cellular skin, thickness attenuates
    float thick=max(rs.w,.002);
    float od=thick*uOpt2.y*(part==4?2.:2.6);
    float trans=clamp(uOpt.x*mix(.80,1.05,Uc*ki+(1.-ki)),0.,.97);
    vec3 tissue=mix(ULTRA*.55,COBALT*.85,smoothstep(.1,.9,1.-Vn*.8));
    vec3 cells=mix(COBALT,CYAN,.35)*Vn;
    float wrap=clamp((dot(n,Lk)+.45)/1.45,0.,1.);
    vec3 diff=(tissue*(.10+.32*wrap)+cells*(.65*ki+.15))*li;
    float back=pow(clamp(dot(V,-Lr+n*.35),0.,1.),6.)*pow(1.-NoV,1.5)*exp(-od);   // light bleeding through thin edges only
    vec3 sss=mix(COBALT,CYAN,.45)*back*.45*li;
    float rim=pow(1.-NoV,3.)*(part==1?1.3:.7);
    vec3 rimC=mix(CYAN,SILVER,.55)*rim*li*smoothstep(-.3,.6,dot(n,Lr)+.4);
    // internal structure: spine / vertebral banding seen through the thick core of the body
    float core=0.;
    if(part==0){
        float ax=pow(NoV,2.2)*smoothstep(.06,.25,rs.x)*(1.-smoothstep(.85,.98,rs.x));
        core=ax*(.55+.45*cos(TAU*rs.x*30.))*.5;
    }
    vec3 internal=ULTRA*core*li*.8;
    vec3 refl=envRefl(reflect(-V,n),rough)*F*uOpt2.x;
    float emis=uOpt2.z*smoothstep(.12,.95,Rn)*(.75+.25*Vn);
    vec3 E=CYAN*emis*(part==3?.0:1.);
    vec3 col=diff*(1.-trans*.55)+sss+rimC+internal+refl+SILVER*spec*uOpt2.x+E;
    if(part==3){                                                          // eye: dark ultramarine lens with a silver catch-light
        col=NAVY+ULTRA*.35*wrap+SILVER*(pow(NoH,180.)*1.8+F*.25)*li;
    }
    float alpha=1.-trans*(1.-F)*exp(-od);
    alpha=clamp(max(alpha,.18+.5*Vn*ki),.12,1.);
    if(part==3) alpha=1.;
    if(part==4) alpha*=.80;
    col=min(col,vec3(1.6));
    oFragColor=TDOutputSwizzle(vec4(col*alpha,alpha));
}

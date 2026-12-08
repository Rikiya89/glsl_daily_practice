// REACTION-DIFFUSION AXOLOTL | shared anatomy (prepended to every GLSL POP by build_deformation.py)
// Uniforms come from the Vectors page:
//   uT    = (time s, breath amp, breath cycles/10s, swim cycles/10s)
//   uTail = (tail amp, tail spatial freq, global motion, chem deform)
//   uBody = (body length, thickness, head width, head length)
//   uGill = (gill length, gill curvature, filaments/stalk, gill motion)
//   uMisc = (fin height, limb motion, rd influence, 0)
// sampler sRD : Gray-Scott state (r U, g V, b smoothed V, a UV^2), x = s, y = theta/TAU
// Loop: every time term is TAU*integer*t/10  ->  seamless 10 s geometric loop at Animspeed 1.
const float PI=3.14159265359,TAU=6.28318530718;
float BL(){return 2.4*uBody.x;}
float WS(){return BL()/2.4;}
float h11(float x){return fract(sin(x*127.1+311.7)*43758.5453);}
float lw(float c){return TAU*floor(c+.5)/10.;}          // integer cycles per 10 s -> angular freq
vec4 rdAt(vec2 uv){uv.x=clamp(uv.x,.002,.998);return textureLod(sRD,uv,0.);}

// ---------- animated spine C(s,t): traveling wave y = A(s) sin(2 pi f s - w t + phi) in the lateral plane ----------
float tailA(float s){return uTail.x*uTail.z*(.030+.26*pow(smoothstep(.16,1.,s),1.6));}
vec3 spine(float s){
    float t=uT.x,w=lw(uT.w);
    float lat=tailA(s)*sin(TAU*uTail.y*s-w*t+.6);
    lat-=tailA(0.)*sin(-w*t+.6)*.6;                                   // head stays steadier than tail
    float bob=.022*uTail.z*sin(lw(1.)*t-1.4*s)+.05*sin(PI*s)*.4;         // slow vertical drift, slight arch
    return vec3(BL()*(.42-s),bob,lat);
}
void spineFrame(float s,out vec3 C,out vec3 T,out vec3 N,out vec3 B){
    const float e=.004;
    C=spine(s);
    T=normalize(spine(min(s+e,1.))-spine(max(s-e,0.)));
    N=normalize(vec3(0,1,0)-dot(vec3(0,1,0),T)*T);   // planar lateral wave -> T never near +-Y, frame is stable
    B=cross(T,N);
}

// ---------- radius profiles ----------
float snoutK(float s){float q=clamp(s/.070,0.,1.);return pow(1.-pow(1.-q,2.6),.42);}       // blunt, rounded snout
float tipK(float s){float q=clamp((s-.90)/.10,0.,1.);return sqrt(max(1.-q*q,0.));}
float halfW(float s){
    float hl=uBody.w;
    float w=mix(.190*uBody.z,.108,smoothstep(.11*hl,.25*hl,s));
    w-=.020*exp(-pow((s-.215*hl)/.03,2.));                               // neck behind the gills
    w=mix(w,.020,smoothstep(.50,.82,s));                                 // laterally flattened tail
    return w*WS()*uBody.y*snoutK(s)*tipK(s);
}
float halfH(float s){
    float hl=uBody.w;
    float h=mix(.060,.098,smoothstep(.10*hl,.30*hl,s));
    h=mix(h,.030,smoothstep(.50,1.,s));                                  // tail tapers to the caudal point
    return h*WS()*uBody.y*snoutK(s)*tipK(s);
}

// P(s,th,t) = C + a cos(th) B + b sin(th) N  (+ head shaping, breathing, chemical swelling)
vec3 bodyPoint(float s,float th,float chem,out float thick){
    vec3 C,T,N,B; spineFrame(s,C,T,N,B);
    float a=halfW(s),b=halfH(s),c=cos(th),sn=sin(th);
    float psi=atan(sn,abs(c));                                           // elevation from the lateral line (mirror-symmetric)
    float hl=uBody.w;
    float r=1.;
    float headM=1.-smoothstep(.10*hl,.22*hl,s);
    r*=1.-.10*headM*smoothstep(.2,1.,sn);                                // flat skull top
    float belly=sn<0.?mix(.80,.95,smoothstep(.25,.7,s)):1.;
    float mouthM=smoothstep(.012,.035,s)*(1.-smoothstep(.10*hl,.14*hl,s));
    float mAng=-.42+2.2*(s-.03);                                         // gentle upward-curving mouth line
    r*=1.-.075*mouthM*exp(-pow((psi-mAng)/.055,2.));
    float t=uT.x;
    float breath=uT.y*.028*sin(lw(uT.z)*t-2.*s)*smoothstep(.05,.18,s)*(1.-smoothstep(.45,.7,s));
    float throat=uT.y*.05*sin(lw(uT.z)*t)*headM*smoothstep(.1,-.6,sn);   // buccal pumping under the head
    r*=1.+breath+throat;
    r+=uTail.w*.10*clamp(chem-.18,-.18,.30)*smoothstep(.04,.2,s)*(1.-smoothstep(.85,1.,s));
    thick=2.*min(a,b)*r;
    return C+(a*c*r)*B+(b*sn*belly*r)*N;
}
vec3 bodyPointRD(float s,float th,out float thick){
    float chem=rdAt(vec2(s,th/TAU)).b;
    return bodyPoint(s,th,chem,thick);
}
float sideTheta(float psi,float side){return side>0.?psi:PI-psi;}       // side +1 -> +B, -1 -> -B

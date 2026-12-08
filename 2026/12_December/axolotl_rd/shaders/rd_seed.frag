// REACTION-DIFFUSION AXOLOTL | Gray-Scott seed (deterministic). x = body s (0 snout .. 1 tail), y = circumference theta (periodic)
// out: r=U g=V b=smoothed V a=U*V*V
out vec4 fragColor;
uniform vec4 uSeed;   // x seed, y seed count, z seed radius (texels at 512), w res scale
float h1(float n){return fract(sin(n*12.9898+uSeed.x*78.233)*43758.5453);}
void main(){
    vec2 res=uTDOutputInfo.res.zw;
    vec2 p=gl_FragCoord.xy;
    float U=1.,V=0.;
    int n=int(uSeed.y);
    for(int i=0;i<128;i++){
        if(i>=n) break;
        float fi=float(i);
        vec2 c=vec2(.02+.96*h1(fi),h1(fi+101.))*res;
        vec2 d=p-c; d.y-=res.y*floor(d.y/res.y+.5);
        float r=uSeed.z*uSeed.w*(.6+.8*h1(fi+211.));
        float m=1.-smoothstep(.45*r,r,length(d));
        U=mix(U,.50,m); V=mix(V,.25,m);
    }
    fragColor=vec4(U,V,V,U*V*V);
}

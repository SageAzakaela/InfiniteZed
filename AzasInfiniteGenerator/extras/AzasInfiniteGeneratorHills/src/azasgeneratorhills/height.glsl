#ifndef AIG_HEIGHT_FIELD
#define AIG_HEIGHT_FIELD
uniform int aigSeed;
uniform vec4 aigSettings; // amplitude, hill scale, water level, enabled
uniform vec2 aigCamera;
uniform vec2 aigBasins; // level-water enabled, normalised lake surface
uniform vec4 aigShape; // generation revision, relief contrast, fine hill detail, spawn height
uniform vec2 aigRidges; // angular ridge strength, ridge spacing in tiles
uniform vec4 aigLandforms; // model, ridge strength, valley depth, meander
uniform int aigPaintCount;
uniform vec4 aigPaintA[64];
uniform vec4 aigPaintB[64];
uint aigMix(uint n){n^=n>>16u;n*=0x7feb352du;n^=n>>15u;n*=0x846ca68bu;return n^(n>>16u);}
float aigLattice(ivec2 p,int salt){return float(aigMix(uint(p.x)*0x1f123bb5u ^ uint(p.y)*0x5f356495u ^ uint(aigSeed) ^ uint(salt))>>8u)*(1.0/16777216.0);}
float aigNoise(vec2 p,int salt){ivec2 i=ivec2(floor(p));vec2 f=fract(p);f=f*f*(3.0-2.0*f);return mix(mix(aigLattice(i,salt),aigLattice(i+ivec2(1,0),salt),f.x),mix(aigLattice(i+ivec2(0,1),salt),aigLattice(i+ivec2(1,1),salt),f.x),f.y);}
float aigCorner(ivec2 i,vec2 d,int salt){
  float a=.5-d.x*d.x-d.y*d.y;if(a<=0.0)return 0.0;
  uint h=aigMix(uint(i.x)*0x1f123bb5u ^ uint(i.y)*0x5f356495u ^ uint(aigSeed) ^ uint(salt))&7u;
  float g=h==0u?d.x+d.y:h==1u?-d.x+d.y:h==2u?d.x-d.y:h==3u?-d.x-d.y:h==4u?d.x:h==5u?-d.x:h==6u?d.y:-d.y;
  a*=a;return a*a*g;
}
float aigSimplex(vec2 p,int salt){
  float skew=(p.x+p.y)*.3660254;ivec2 i=ivec2(floor(p+vec2(skew)));
  float unskew=float(i.x+i.y)*.21132487;vec2 d=p-(vec2(i)-vec2(unskew));
  ivec2 next=d.x>d.y?ivec2(1,0):ivec2(0,1);
  return 70.0*(aigCorner(i,d,salt)+aigCorner(i+next,d-vec2(next)+vec2(.21132487),salt)+aigCorner(i+ivec2(1),d-vec2(1)+vec2(.42264974),salt));
}
float aigLandform(vec2 p){
  vec2 q=(p-vec2(32771.0))/aigSettings.y;
  vec2 uv=vec2(q.x*.8+q.y*.6,q.y*.8-q.x*.6);
  float wx=aigSimplex(uv*.18,6101),wy=aigSimplex(uv*.18+vec2(19,-31),6103);
  uv+=vec2(wx,wy)*.85*aigLandforms.w;
  float region=aigSimplex(uv*.16,6113),upland=smoothstep(-.4,.5,region);
  float ridged=aigSimplex(uv*vec2(.6,.35),6121),ridge=1.0-sqrt(ridged*ridged+.025);
  float channel=abs(aigSimplex(uv*.22+vec2(7,-13),6131));
  float valley=1.0-smoothstep(.06,.5,channel);
  float field=.5+region*.24+aigSimplex(uv*.46,6117)*.12;
  field+=(ridge-.5)*.28*aigLandforms.y*(.35+.65*upland);
  field-=.22*aigLandforms.z*valley;
  field+=aigSimplex(uv*1.4,6143)*(.05+.08*aigShape.z)*(1.0-.9*valley)*(.3+.7*upland);
  float delta=(field-.5)*aigShape.y;return .5+delta/(1.0+2.0*abs(delta));
}
float aigFacet(vec2 p,int salt){
  ivec2 i=ivec2(floor(p));vec2 f=fract(p);float b=aigLattice(i+ivec2(1,0),salt),c=aigLattice(i+ivec2(0,1),salt);
  if(f.x+f.y<=1.0){float a=aigLattice(i,salt);return a+(b-a)*f.x+(c-a)*f.y;}
  float d=aigLattice(i+ivec2(1,1),salt);return d+(c-d)*(1.0-f.x)+(b-d)*(1.0-f.y);
}
float aigRugged(vec2 p){
  vec2 delta=p-vec2(32771.0);float u=(delta.x*.8+delta.y*.6)/aigRidges.y,v=(delta.y*.8-delta.x*.6)/aigRidges.y;
  float ridge=1.0-abs(2.0*aigFacet(vec2(u,v),91)-1.0);
  float rubble=aigFacet(vec2(-v*2.0+17.0,u*2.0+41.0),97);
  return (ridge-.65)*.24+(rubble-.5)*.08;
}
float aigPaintHeight(vec2 p,float field){
  for(int i=0;i<aigPaintCount;i++){
    vec4 a=aigPaintA[i],b=aigPaintB[i];float d;
    float pad=abs(b.x)+10.0;
    if(any(lessThan(p,min(a.xy,a.zw)-vec2(pad)))||any(greaterThan(p,max(a.xy,a.zw)+vec2(pad))))continue;
    if(b.x<0.0)d=max(max(a.x-p.x,p.x-a.z),max(a.y-p.y,p.y-a.w));
    else {vec2 delta=a.zw-a.xy;float den=dot(delta,delta);float f=den==0.0?0.0:clamp(dot(p-a.xy,delta)/den,0.0,1.0);d=length(p-a.xy-f*delta);}
    float weight=b.x<0.0?1.0-smoothstep(0.0,-b.x,max(0.0,d)):b.z<0.0?1.0-smoothstep(b.x+2.0,b.x+10.0,d):1.0-smoothstep(b.x*.4,b.x,d);
    if(weight>0.0){float target=clamp(b.y+(aigNoise(p/17.0,4721)-.5)*.16*b.w,0.0,1.0);field=mix(field,target,weight*abs(b.z));}
  }return field;
}
float aigSurvey(vec2 p){
  if(aigSettings.w<0.5)return 0.0;
  vec2 q=p/aigSettings.y;
  if(aigShape.x>1.5){
    float field;
    if(aigLandforms.x>1.5)field=aigLandform(p);
    else {
      field=aigNoise(q,11)*.7+aigNoise(q*2.0,12)*(.3*(1.0-aigShape.z))+aigNoise(q*4.0,13)*(.3*aigShape.z);
      field=clamp(.5+(field-.5)*aigShape.y,0.0,1.0);
    }
    if(aigRidges.x>0.0)field=clamp(field+aigRidges.x*aigRugged(p),0.0,1.0);
    field=mix(aigShape.w,field,smoothstep(12.0,40.0,distance(p,vec2(32771.0))));
    field=aigPaintHeight(p,field);
    if(aigBasins.x>0.5&&aigBasins.y>0.0){float above=max(0.0,field-aigBasins.y);field=aigBasins.y+above*smoothstep(0.0,.06,above);}
    return aigSettings.x*field;
  }
  float field=aigNoise(q,11)*0.57+aigNoise(q*2.0,12)*0.29+aigNoise(q*4.0,13)*0.14;
  field=mix(0.65,field,smoothstep(18.0,56.0,distance(p,vec2(32771.0))));
  float land=max(0.0,(field-aigSettings.z)/(1.0-aigSettings.z));
  return aigSettings.x*land*land;
}
uniform int aigAtlasEnabled;
uniform sampler2D aigNearHeight;
uniform sampler2D aigFarHeight;
uniform vec4 aigNearGrid;
uniform vec4 aigFarGrid;
float aigGridWeight(vec2 p,vec4 grid,float fade){
  vec2 d=min(p-grid.xy,grid.xy+vec2((grid.w-1.0)*grid.z)-p);
  return smoothstep(0.0,fade,min(d.x,d.y));
}
float aigGridHeight(sampler2D field,vec4 grid,vec2 p){
  vec2 q=clamp((p-grid.xy)/grid.z,vec2(0.0),vec2(grid.w-1.001));
  ivec2 at=ivec2(floor(q));vec2 f=fract(q);
  return mix(mix(texelFetch(field,at,0).r,texelFetch(field,at+ivec2(1,0),0).r,f.x),
    mix(texelFetch(field,at+ivec2(0,1),0).r,texelFetch(field,at+ivec2(1,1),0).r,f.x),f.y);
}
float aigHeight(vec2 p){
  if(aigSettings.w<.5)return 0.0;
  float h=aigSurvey(p);
  if(aigAtlasEnabled!=0){
    float w=aigGridWeight(p,aigFarGrid,512.0);if(w>0.0)h=mix(h,aigGridHeight(aigFarHeight,aigFarGrid,p),w);
    w=aigGridWeight(p,aigNearGrid,64.0);if(w>0.0)h=mix(h,aigGridHeight(aigNearHeight,aigNearGrid,p),w);
  }return h;
}
float aigLift(vec2 sceneXZ){return aigHeight(aigCamera-sceneXZ);}
vec3 aigNormal(vec3 n,vec2 sceneXZ){
  if(aigSettings.w<0.5 || abs(n.y)<0.9)return n;
  vec2 p=aigCamera-sceneXZ;
  float dx=(aigHeight(p+vec2(.25,0))-aigHeight(p-vec2(.25,0)))*2.0;
  float dz=(aigHeight(p+vec2(0,.25))-aigHeight(p-vec2(0,.25)))*2.0;
  return normalize(vec3(dx,n.y,dz));
}
#endif

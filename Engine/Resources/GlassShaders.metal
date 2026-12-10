#include <metal_stdlib>
using namespace metal;
struct U { float4 boxes[24]; float4 radii[24]; float4 material; float4 geometry; };
struct V { float4 position [[position]]; float2 uv; };
vertex V lcVertex(uint id [[vertex_id]]) {
    const float2 positions[] = {float2(-1,-1),float2(1,-1),float2(-1,1),float2(1,1)};
    float2 p = positions[id]; return {float4(p,0,1),float2((p.x+1)*.5,(1-p.y)*.5)};
}
float sd(float2 p,float2 h,float r) {float2 q=abs(p)-h+r;return min(max(q.x,q.y),0.0f)+length(max(q,0.0f))-r;}
float3 bg(texture2d<float> t,float2 p) {constexpr sampler s(filter::linear,address::clamp_to_edge);return t.sample(s,p/float2(414,896)).rgb;}
float3 softBG(texture2d<float> t,float2 p,float radius){
 if(radius<=0)return bg(t,p);
 float2 a=float2(radius,0),b=a.yx;
 return (4*bg(t,p)+2*(bg(t,p+a)+bg(t,p-a)+bg(t,p+b)+bg(t,p-b))
        +bg(t,p+a+b)+bg(t,p-a-b)+bg(t,p+a-b)+bg(t,p-a+b))/16;
}
fragment float4 lcFragment(V v [[stage_in]],constant U &u [[buffer(0)]],texture2d<float> t [[texture(0)]]) {
 float2 p=v.uv*float2(414,896);float3 c=bg(t,p);float alpha=u.geometry.w;bool hit=false;
 for(int i=0;i<min(24,int(u.geometry.x));i++){
  float4 b=u.boxes[i];float2 h=b.zw*.5,q=p-b.xy-h;float r=u.radii[i].x,d=sd(q,h,r);
  if(d>0 && d<15 && alpha>0)c*=1-.13*exp(-d/5);
  if(d<=0){
   hit=true;float2 n=normalize(float2(sd(q+float2(.25,0),h,r)-sd(q-float2(.25,0),h,r),sd(q+float2(0,.25),h,r)-sd(q-float2(0,.25),h,r))+float2(.0001));
   float strength=u.material.x,transparency=u.material.y,shine=u.material.z,quality=u.material.w;
   float2 light=u.geometry.yz;
   // Adapted from Liquid (Gl)ass by dylv, CC BY-NC 4.0. See docs/LiquidAss.md.
   float depth=max(0.f,-d);
   float bezel=min(15.5f,min(h.x,h.y));
   float edgeT=clamp(depth/bezel,0.f,1.f);
   float profile=1.f-sqrt(edgeT*(2.f-edgeT));
   float2 offset=-n*profile*bezel*1.8f*strength;
   float2 uv=p+offset;
   float3 glass=softBG(t,uv,0.f);
   if(quality>1.5f && dot(offset,offset)>.0001f){
     // Seven weighted samples across the spectrum. Two source pixels per point.
     float2 split=-n*profile*8.f*strength;
     float3 sum=float3(0.f);
     for(int k=-3;k<=3;k++){
       float f=float(k)/3.f;
       float3 weights=float3(max(f,0.f),1.f-abs(f),max(-f,0.f));
       sum+=softBG(t,uv+split*f,0.f)*weights;
     }
     glass=sum*float3(.5f,1.f/3.f,.5f);
   }
   c=mix(float3(.12f,.10f,.15f),glass,transparency);
   c=mix(c,float3(1.f),.102f);
   // LiquidCC uses pointer-directed light plus a weaker opposite edge.
   float2 L=normalize(light-(b.xy+h)+float2(.0001f));
   float facing=dot(n,L);
   float lightArc=clamp((max(facing,-.78f*facing)-.15f)/.85f,0.f,1.f);
   float width=clamp(bezel*.24f,.5f,1.25f);
   float ring=clamp(depth*2.f+.5f,0.f,1.f)*clamp((width-depth)*2.f+.5f,0.f,1.f);
   float glow=ring*(1.f-clamp(depth/width,0.f,1.f))*lightArc;
   glow/=1.f+(1.f-glow)*1.35f;
   float lum=dot(c,float3(.2126f,.7152f,.0722f));
   float spec=min(.22f,glow*mix(.32f,1.f,lum));
   float rim=(1.f-smoothstep(.2f,.82f,abs(depth-.54f)))*(.12f+.65f*lightArc*lightArc);
   c=mix(c,float3(1.f),clamp(shine*(spec+rim),0.f,1.f));
   alpha=1;
  }
 }
 return (!hit && u.geometry.w==0) ? float4(0) : float4(c,alpha);
}

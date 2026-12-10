// Only the project's synthetic texture enters this renderer. No DOM/screen capture.
export const vertex = `#version 300 es
in vec2 a; void main(){gl_Position=vec4(a,0.,1.);}`;
export const fragment = `#version 300 es
precision highp float;
uniform sampler2D background;
uniform vec2 resolution;
uniform vec4 boxes[24];
uniform float radii[24];
uniform int count;
uniform float strength, transparency, shine, quality;
uniform vec2 light;
out vec4 color;
float sdf(vec2 p, vec2 h, float r){vec2 q=abs(p)-h+r;return min(max(q.x,q.y),0.)+length(max(q,0.))-r;}
vec3 sampleBG(vec2 p){return texture(background,clamp(p/vec2(414.,896.),vec2(0.001),vec2(.999))).rgb;}
vec3 softBG(vec2 p,float radius){
 return textureLod(background,clamp(p/vec2(414.,896.),vec2(.001),vec2(.999)),log2(max(1.,radius*2.))).rgb;
}
void main(){
 vec2 p=vec2(gl_FragCoord.x/resolution.x*414.,(1.-gl_FragCoord.y/resolution.y)*896.);
 vec3 bg=sampleBG(p);vec3 c=bg;
 for(int i=0;i<24;i++){
  if(i>=count)break;
  vec4 b=boxes[i];vec2 h=b.zw*.5;vec2 q=p-b.xy-h;float r=radii[i];
  float d=sdf(q,h,r);
  if(d>0. && d<15.){c*=1.-.13*exp(-d/5.);}
  if(d<=0.){
   vec2 n=normalize(vec2(sdf(q+vec2(.25,0),h,r)-sdf(q-vec2(.25,0),h,r),sdf(q+vec2(0,.25),h,r)-sdf(q-vec2(0,.25),h,r))+vec2(.0001));
   // Adapted from Liquid (Gl)ass by dylv, CC BY-NC 4.0. See docs/LiquidAss.md.
   float depth=max(0.,-d);
   float bezel=min(15.5,min(h.x,h.y));
   float t=clamp(depth/bezel,0.,1.);
   float profile=1.-sqrt(t*(2.-t));
   vec2 offset=-n*profile*bezel*1.8*strength;
   vec2 uv=p+offset;
   vec3 glass=softBG(uv,0.);
   if(quality>1.5 && dot(offset,offset)>.0001){
     // Seven weighted samples across the spectrum. Two source pixels per point.
     vec2 split=-n*profile*8.*strength;
     vec3 sum=vec3(0.);
     for(int k=-3;k<=3;k++){
       float f=float(k)/3.;
       vec3 weights=vec3(max(f,0.),1.-abs(f),max(-f,0.));
       sum+=softBG(uv+split*f,0.)*weights;
     }
     glass=sum*vec3(.5,1./3.,.5);
   }
   c=mix(vec3(.12,.10,.15),glass,transparency);
   c=mix(c,vec3(1.),.102);
   // LiquidCC uses pointer-directed light plus a weaker opposite edge.
   vec2 L=normalize(light-(b.xy+h)+vec2(.0001));
   float facing=dot(n,L);
   float lightArc=clamp((max(facing,-.78*facing)-.15)/.85,0.,1.);
   float width=clamp(bezel*.24,.5,1.25);
   float ring=clamp(depth*2.+.5,0.,1.)*clamp((width-depth)*2.+.5,0.,1.);
   float glow=ring*(1.-clamp(depth/width,0.,1.))*lightArc;
   glow/=1.+(1.-glow)*1.35;
   float lum=dot(c,vec3(.2126,.7152,.0722));
   float spec=min(.22,glow*mix(.32,1.,lum));
   float rim=(1.-smoothstep(.2,.82,abs(depth-.54)))*(.12+.65*lightArc*lightArc);
   c=mix(c,vec3(1.),clamp(shine*(spec+rim),0.,1.));

  }
 }
 // A small dither avoids visible banding in the artificial gradient.
 c+=(fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453)-.5)/255.;
 color=vec4(c,1.);
}`;
export function syntheticBackground(mode){
 const c=document.createElement('canvas');c.width=828;c.height=1792;const x=c.getContext('2d');x.scale(2,2);
 if(mode==='spectrum'){
  // Original synthetic home screen, with broad colour boundaries visible through the lenses.
  const layer=document.createElement('canvas');layer.width=c.width;layer.height=c.height;
  const t=layer.getContext('2d');t.scale(2,2);
  t.fillStyle='#280314';t.fillRect(0,0,414,896);
  function ribbon(col,start,curve){
   t.fillStyle=col;t.beginPath();t.moveTo(-20,start);t.bezierCurveTo(...curve);
   t.lineTo(440,920);t.lineTo(-20,920);t.fill();
  }
  ribbon('#b00b16',255,[200,140,270,240,440,-20]);
  ribbon('#984807',465,[120,470,235,174,440,224]);
  ribbon('#932065',492,[154,440,346,595,440,352]);
  ribbon('#43258a',575,[144,567,232,830,440,444]);
  ribbon('#006077',810,[202,731,279,614,440,533]);
  const glow=t.createRadialGradient(253,520,8,253,520,206);
  glow.addColorStop(0,'#ef21bf77');glow.addColorStop(1,'#be099000');t.fillStyle=glow;t.fillRect(0,0,414,896);
  function tile(a,b,w,h,glyph){
   t.fillStyle='#e7eaff22';t.beginPath();t.roundRect(a,b,w,h,20);t.fill();
   t.fillStyle='#fff5ed50';t.font='bold 34px sans-serif';t.textAlign='center';t.fillText(glyph,a+w/2,b+h*.65);
  }
  tile(20,88,174,78,'▸  ▪  ▪');tile(214,88,79,78,'≈');tile(311,88,80,78,'◷');
  for(let i=0;i<4;i++){tile(21+i*98,185,76,76,['✦','◎','◈','◉'][i]);tile(21+i*98,290,76,76,['◌','⌁','✧','◧'][i]);}
  tile(22,479,173,170,'◯');tile(214,479,173,170,'✦');
  tile(14,778,386,94,'');for(let i=0;i<4;i++)tile(26+i*94,790,72,70,['✆','◉','♫','●'][i]);
  x.filter='blur(8px)';x.drawImage(layer,-4,-4,422,904);x.filter='none';return c;
 }
 const g=x.createLinearGradient(0,0,414,896);
 if(mode==='light'){g.addColorStop(0,'#e6e9dc');g.addColorStop(.5,'#abc8c0');g.addColorStop(1,'#e4d7b8');}
 else {g.addColorStop(0,'#202e39');g.addColorStop(.45,'#324d53');g.addColorStop(1,'#203c3b');}
 x.fillStyle=g;x.fillRect(0,0,414,896);
 if(mode==='grid'){
  x.strokeStyle='#c1e0cf';x.lineWidth=1;
  for(let i=0;i<900;i+=24){x.beginPath();x.moveTo(0,i);x.lineTo(414,i);x.stroke();}
  for(let i=0;i<420;i+=24){x.beginPath();x.moveTo(i,0);x.lineTo(i,896);x.stroke();}
  x.fillStyle='#fe966b';x.fillRect(85,0,8,896);x.fillStyle='#95bbff';x.fillRect(0,420,414,8);
 }else{
  const blobs=mode==='light'?[[60,230,240,'#d7e5a9'],[360,430,200,'#8badc5'],[100,680,200,'#d4b69c']]:[[34,200,215,'#3b8569'],[390,330,220,'#2c567c'],[255,640,220,'#8c7762'],[100,790,190,'#295d56']];
  for(const [a,b,r,col] of blobs){const g=x.createRadialGradient(a,b,0,a,b,r);g.addColorStop(0,col);g.addColorStop(1,col+'00');x.fillStyle=g;x.fillRect(0,0,414,896);}
  // Clean oblique bands make the edge refraction inspectable without using a wallpaper.
  x.save();x.filter='blur(12px)';x.strokeStyle=mode==='light'?'#fafff875':'#a9d8b632';x.lineWidth=23;
  x.beginPath();x.moveTo(-80,510);x.bezierCurveTo(100,300,220,650,510,200);x.stroke();x.restore();
 }
 return c;
}
export class GlassRenderer{
 constructor(canvas,rects){
  this.canvas=canvas;this.rects=rects;this.gl=canvas.getContext('webgl2',{alpha:false,antialias:false,preserveDrawingBuffer:false});
  if(!this.gl)throw Error('WebGL2 недоступен');const g=this.gl;
  function compile(type,src){const s=g.createShader(type);g.shaderSource(s,src);g.compileShader(s);if(!g.getShaderParameter(s,g.COMPILE_STATUS))throw Error(g.getShaderInfoLog(s));return s;}
  this.program=g.createProgram();g.attachShader(this.program,compile(g.VERTEX_SHADER,vertex));g.attachShader(this.program,compile(g.FRAGMENT_SHADER,fragment));g.linkProgram(this.program);
  if(!g.getProgramParameter(this.program,g.LINK_STATUS))throw Error(g.getProgramInfoLog(this.program));
  g.useProgram(this.program);const b=g.createBuffer();g.bindBuffer(g.ARRAY_BUFFER,b);g.bufferData(g.ARRAY_BUFFER,new Float32Array([-1,-1,1,-1,-1,1,1,1]),g.STATIC_DRAW);const a=g.getAttribLocation(this.program,'a');g.enableVertexAttribArray(a);g.vertexAttribPointer(a,2,g.FLOAT,false,0,0);
  this.texture=g.createTexture();g.bindTexture(g.TEXTURE_2D,this.texture);g.texParameteri(g.TEXTURE_2D,g.TEXTURE_MIN_FILTER,g.LINEAR_MIPMAP_LINEAR);g.texParameteri(g.TEXTURE_2D,g.TEXTURE_MAG_FILTER,g.LINEAR);g.texParameteri(g.TEXTURE_2D,g.TEXTURE_WRAP_S,g.CLAMP_TO_EDGE);g.texParameteri(g.TEXTURE_2D,g.TEXTURE_WRAP_T,g.CLAMP_TO_EDGE);
  this.u=name=>g.getUniformLocation(this.program,name);
  canvas.addEventListener('webglcontextlost',e=>{e.preventDefault();this.lost=true;this.onLost?.();});
  canvas.addEventListener('webglcontextrestored',()=>location.reload());
 }
 background(mode){const g=this.gl;g.bindTexture(g.TEXTURE_2D,this.texture);g.texImage2D(g.TEXTURE_2D,0,g.RGBA,g.RGBA,g.UNSIGNED_BYTE,syntheticBackground(mode));g.generateMipmap(g.TEXTURE_2D);}
 draw(state){
  if(this.lost)return;const g=this.gl;
  const scale=state.profile==='eco'?1:Math.min(devicePixelRatio,2);
  const w=Math.round(414*scale),h=Math.round(896*scale);if(this.canvas.width!==w||this.canvas.height!==h){this.canvas.width=w;this.canvas.height=h;}
  g.viewport(0,0,w,h);g.useProgram(this.program);
  g.uniform2f(this.u('resolution'),w,h);
  const rects=new Float32Array(24*4),radii=new Float32Array(24);
  this.rects.forEach((b,i)=>{rects.set(b.slice(0,4),i*4);radii[i]=b[4];});
  g.uniform4fv(this.u('boxes[0]'),rects);g.uniform1fv(this.u('radii[0]'),radii);
  g.uniform1i(this.u('count'),state.mode==='liquid'&&state.texture?this.rects.length:0);
  g.uniform1f(this.u('strength'),state.texture&&state.profile!=='eco'?state.lens/100:0);
  g.uniform1f(this.u('transparency'),state.opacity/100);
  g.uniform1f(this.u('shine'),state.shine/100);
  g.uniform1f(this.u('quality'),state.profile==='ultra'?2:state.profile==='eco'?0:1);
  g.uniform2f(this.u('light'),...state.light);g.drawArrays(g.TRIANGLE_STRIP,0,4);
 }
}

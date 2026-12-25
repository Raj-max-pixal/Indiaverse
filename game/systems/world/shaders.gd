class_name Shaders
## Shader sources. They run on both the laptop (Compatibility) and the Forward+ renderer.
## Light of all street lamps and open shops together: one small picture of the streets round the player, painted by World._paint_lamps.
const LAMP := "global uniform sampler2D lamp_map; global uniform vec4 lamp_at;
vec3 pool(vec2 p){ vec2 u=(p-lamp_at.xy)/lamp_at.z; vec2 e=smoothstep(vec2(0.0),vec2(0.06),u)*smoothstep(vec2(1.0),vec2(0.94),u); return textureLod(lamp_map,u,0.0).rgb*e.x*e.y*1.8; }
"
const COMMON := LAMP + "global uniform float night; global uniform float dry; global uniform float rain; uniform highp sampler2D hmap : filter_nearest, repeat_disable; uniform highp vec3 place; uniform sampler2D occ : filter_linear_mipmap, repeat_disable, hint_default_black; // place: R, grid, N; occ: near a wall, share of street
vec2 near(vec2 p){ vec2 u=(p+place.x)/(2.0*place.x); return (u.x<0.0||u.y<0.0||u.x>1.0||u.y>1.0)?vec2(0.0):texture(occ,u).rg; }
float hgt(vec2 p){ highp vec2 q=clamp((p+place.x)/place.y,vec2(0.0),vec2(place.z-1.001)); ivec2 i=ivec2(q); vec2 f=q-vec2(i); return mix(mix(texelFetch(hmap,i,0).r,texelFetch(hmap,i+ivec2(1,0),0).r,f.x),mix(texelFetch(hmap,i+ivec2(0,1),0).r,texelFetch(hmap,i+ivec2(1,1),0).r,f.x),f.y); }
vec3 gnorm(vec2 p){ return normalize(vec3(hgt(p-vec2(4.0,0.0))-hgt(p+vec2(4.0,0.0)),8.0,hgt(p-vec2(0.0,4.0))-hgt(p+vec2(0.0,4.0)))); }
"
## Ground: one photo layer per land class, borders broken up with noise, large-scale colour variation, wet sand near the sea.
const GROUND := "shader_type spatial; render_mode diffuse_burley; " + COMMON + "
uniform sampler2DArray alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray nrm : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D land : filter_nearest, repeat_disable; uniform sampler2D noise : filter_linear_mipmap, repeat_enable; uniform sampler2D mask : filter_nearest, repeat_disable;
uniform bool is_far=false; uniform float chunks=20.0; uniform int outer=0; uniform bool sea=false; uniform vec3 tint[10]; uniform float tile[10];
varying highp vec3 w; varying vec3 gn;
void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; gn=NORMAL; TANGENT=normalize(vec3(NORMAL.y,-NORMAL.x,0.0)); BINORMAL=normalize(cross(NORMAL,TANGENT)); }
void fragment(){
 float d=length(CAMERA_POSITION_WORLD-w); vec2 uv01=(w.xz+place.x)/(2.0*place.x); bool inside=uv01.x>0.0&&uv01.y>0.0&&uv01.x<1.0&&uv01.y<1.0;
 if(is_far&&inside&&texture(mask,uv01*(2.0*place.x)/(chunks*100.0)).r>0.5) discard;
 vec2 n1=texture(noise,w.xz*0.021).rg-0.5; vec2 n2=texture(noise,w.xz*0.17).rg-0.5; vec4 big=texture(noise,w.xz*0.0037);
 int c=outer; bool street=false; if(inside){ highp vec2 q=clamp((w.xz+place.x)/place.y+0.5+(n1*1.7+n2*0.9),vec2(0.0),vec2(place.z-1.0)); int v=int(texelFetch(land,ivec2(q),0).r*255.0+0.5); c=v%16; if(is_far){ v=int(texelFetch(land,ivec2((w.xz+place.x)/place.y+0.5),0).r*255.0+0.5); street=v>15; } }
 float slope=1.0-gn.y; if(slope+n2.x*0.10>0.30&&c!=3) c=6;
 float t=tile[c]; vec3 uv=vec3(w.xz*t,float(c)); vec3 a=texture(alb,uv).rgb; float far=smoothstep(14.0,90.0,d); a=mix(a,texture(alb,vec3(w.xz*t*0.23,float(c))).rgb,0.18+0.52*far); { float mk=1.0-smoothstep(3.0,16.0,d); if(mk>0.0) a*=mix(1.0,0.55+0.9*texture(noise,w.xz*1.9).g,mk*0.55); }
 a*=tint[c]*(0.80+0.45*big.r); if(c==1||c==2||c==9||c==4) a=mix(a,a*vec3(1.25,1.02,0.60),smoothstep(0.52,0.75,big.g)*0.75);
 float rg=0.95; vec3 nm=texture(nrm,uv).xyz;
 if(c==0){ float gm=smoothstep(0.44,0.60,big.g*0.62+(n1.x+0.5)*0.38+n2.y*0.16); a=mix(vec3(dot(a,vec3(0.33))),a,0.66)*0.94; vec3 g=texture(alb,vec3(w.xz*tile[1],1.0)).rgb*tint[1]*vec3(1.12,0.98,0.72); a=mix(a,g*(0.75+0.5*n2.y+0.25),gm*0.82); }      // weeds take over open plots
 if(c==3){ float hh=(gn.y<0.985)?w.y/max(0.25,sqrt(1.0-gn.y*gn.y))*1.0:w.x*0.7+w.z*0.7; float r=abs(fract(hh/1.35+n2.x*0.18)-0.5)*2.0; float gap=smoothstep(0.80,0.97,r)*(1.0-0.55*smoothstep(60.0,220.0,d)); a=mix(a*vec3(0.92,1.06,0.75),vec3(0.055,0.050,0.025),gap*0.85); a*=0.85+0.3*n2.y+0.25*big.b; }
 if(c==4){ float r=abs(fract((w.x*0.2+w.z)*0.55)-0.5)*2.0; a*=1.0-0.25*smoothstep(0.7,1.0,r)*(1.0-far); }
 if(c!=3&&c!=7){ vec2 oc=near(w.xz+n2*0.8); float bare=smoothstep(0.02,0.30,oc.g)*(0.75+0.5*n2.y); a=mix(a,mix(vec3(0.40,0.33,0.255),vec3(0.31,0.29,0.265),step(0.5,big.r))*(0.62+0.75*dot(a,vec3(0.6))),clamp(bare,0.0,1.0)*0.75*(1.0-far*0.4)); a=mix(a,vec3(dot(a,vec3(0.33)))*vec3(1.06,1.0,0.92),smoothstep(0.03,0.35,oc.r)*0.45); a*=1.0-0.36*smoothstep(0.02,0.62,near(w.xz).r); }
 if(street) a=vec3(0.115,0.115,0.118)*(0.85+0.3*big.r);
 if(sea&&w.y<0.0){ vec2 q1=texture(noise,w.xz*0.11+vec2(TIME*0.021,TIME*0.013)).rg; vec2 q2=texture(noise,w.xz*0.13-vec2(TIME*0.017,TIME*0.023)).gr; float ca=pow(1.0-min(1.0,abs(q1.x-q2.x)*5.0),6.0); a*=1.0+1.5*ca*smoothstep(0.0,-0.5,w.y)*smoothstep(-5.0,-1.0,w.y)*(1.0-night); a*=exp(w.y*vec3(0.42,0.10,0.08)); }
 if(sea){ float wet=smoothstep(1.35,0.25,w.y+n1.x*0.5); a*=mix(1.0,0.52,wet); rg=mix(rg,0.28,wet); }
 { float gr=clamp((a.g-max(a.r,a.b))*14.0+0.15,0.0,1.0); a=mix(a,vec3(dot(a,vec3(0.36,0.58,0.06)))*vec3(1.42,1.14,0.60),dry*0.72*gr); }
 if(w.y>0.0||!sea){ a*=mix(1.0,0.62,rain); rg=mix(rg,0.55,rain); } float ao=1.0; ALBEDO=a; ROUGHNESS=rg; SPECULAR=0.35; NORMAL_MAP=nm; NORMAL_MAP_DEPTH=0.95*(1.0-far*0.8); if(night>0.02) EMISSION=a*pool(w.xz)*night;
}"
## Streets, footpaths and trails lie on the terrain; normals come from the height map.
const ROAD := "shader_type spatial; render_mode diffuse_burley; " + COMMON + "
uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D nrm : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D noise : filter_linear_mipmap, repeat_enable; uniform vec3 tint : source_color=vec3(1.0); uniform float scale=0.25; uniform float lift=0.04; uniform float patchy=1.0; uniform float slab=0.0; uniform float rough=0.86;
varying highp vec3 w;
void vertex(){ VERTEX.y+=lift; w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; NORMAL=gnorm(w.xz); TANGENT=normalize(vec3(NORMAL.y,-NORMAL.x,0.0)); BINORMAL=normalize(cross(NORMAL,TANGENT)); }
void fragment(){ float d=length(CAMERA_POSITION_WORLD-w); vec3 a=texture(alb,w.xz*scale).rgb; vec4 n=texture(noise,w.xz*0.031); vec4 m=texture(noise,w.xz*0.0061+0.3); float far=smoothstep(12.0,80.0,d); a=mix(a,texture(alb,w.zx*scale*0.21).rgb,0.14+0.45*far)*tint; a*=0.78+0.44*m.r; { float mk=1.0-smoothstep(3.0,18.0,d); if(mk>0.0){ float g1=dot(texture(alb,w.zx*scale*3.7).rgb,vec3(0.333)); a*=mix(1.0,clamp(0.45+g1*1.6,0.6,1.45),mk*0.55); } }
 float p=smoothstep(0.60,0.64,n.g)*patchy; a=mix(a,a*0.62,p*0.7); a=mix(a,vec3(0.36,0.29,0.21)*(0.7+0.6*n.r),smoothstep(0.58,0.80,n.b*0.6+m.b*0.5)*0.42*patchy); float rg=rough-0.18*p;
 vec2 oc=near(w.xz); if(slab==0.0&&patchy>0.9){ vec2 k2=texture(noise,w.xz*0.21).rg; float ed=1.0-smoothstep(0.42,0.84,oc.g+(k2.x-0.5)*0.42+(n.r-0.5)*0.30); a=mix(a,vec3(0.40,0.325,0.245)*(0.62+0.55*k2.y),ed*0.86); rg=mix(rg,0.96,ed); a=mix(a,a*vec3(0.70,0.70,0.72),smoothstep(0.97,1.0,oc.g)*(1.0-smoothstep(0.40,0.62,texture(noise,w.xz*0.013+0.7).g))*0.35);
  float nearby=1.0-smoothstep(18.0,55.0,d); vec2 k3=texture(noise,w.xz*0.052+0.4).rg; float seal=(1.0-smoothstep(0.0015,0.0045,abs(k3.x-0.5)))*smoothstep(0.50,0.56,k3.y)*nearby; a=mix(a,a*0.45,seal*0.7); float oil=smoothstep(0.70,0.80,texture(noise,w.xz*0.34+0.15).r)*nearby*(1.0-ed); a*=1.0-0.30*oil; rg-=0.10*smoothstep(0.9,1.0,oc.g); }
 if(slab>0.0){ vec2 st=texture(noise,w.xz*0.13+0.2).rg; a*=1.0-0.42*smoothstep(0.50,0.78,st.r); a=mix(a,vec3(0.36,0.30,0.235)*(0.6+0.6*st.g),0.30+0.35*smoothstep(0.45,0.75,st.g)); }
 a*=1.0-0.34*smoothstep(0.03,0.62,oc.r);
 if(slab>0.0){ vec2 q=w.xz*slab; vec2 g=abs(fract(q)-0.5); float e=smoothstep(0.47,0.495,max(g.x,g.y))*(1.0-smoothstep(10.0,34.0,d)); a*=1.0-0.28*e; a*=0.88+0.24*fract(sin(dot(floor(q),vec2(12.9,78.2)))*437.5); }
 float pud=0.0; if(rain>0.01){ vec2 r1=texture(noise,w.xz*0.047+0.6).rg; pud=rain*smoothstep(0.50-0.06*rain,0.57,r1.x*0.7+m.g*0.3); a*=mix(1.0,mix(0.50,0.90,night),rain); a=mix(a,a*0.55,pud); rg=mix(rg,0.30,rain); rg=mix(rg,mix(0.035,0.13,night),pud); }
 ALBEDO=a; ROUGHNESS=rg; SPECULAR=mix(0.42,0.62,rain); vec3 nn=texture(nrm,w.xz*scale).xyz; if(pud>0.0){ vec2 rp=texture(noise,w.xz*0.9+vec2(TIME*0.9,-TIME*0.7)).rg-texture(noise,w.xz*0.9-vec2(TIME*0.8,TIME*0.6)).rg; vec2 rg_=vec2(0.0); if(far<0.5) for(int i=0;i<2;i++){ vec2 q=w.xz*(i==0?2.3:3.9)+float(i)*0.37; vec2 c=floor(q); float hh=fract(sin(dot(c,vec2(12.9898,78.233))+float(i)*3.1)*43758.5453); float t=fract(TIME*(1.0+0.6*hh)+hh*7.0); vec2 f=q-c-0.5-(hh-0.5)*0.4; float r=length(f); rg_+=f/max(r,0.02)*sin((r-t*0.48)*46.0)*smoothstep(0.13,0.0,abs(r-t*0.48))*(1.0-t); } nn=mix(nn,vec3(0.5+rp*0.05+rg_*0.38*(1.0-smoothstep(0.1,0.5,far)),1.0),pud); }      // rings of the drops in the puddles
 if(night>0.02) EMISSION=a*pool(w.xz)*night*(1.0+0.8*rain); NORMAL_MAP=nn; NORMAL_MAP_DEPTH=0.9*(1.0-far*0.7)*mix(1.0,0.6,rain); }"
## Building walls. UV = metres along the wall and up from its foot; UV2 = wall length + 1000*style, wall height; COLOR = paint + seed.
## Windows, doors and shutters are drawn with real recess depth, so one quad per wall looks modelled.
const WALL := "shader_type spatial; render_mode diffuse_burley; " + LAMP + "global uniform float night; uniform sampler2D plaster : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D pnrm : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D stone : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D noise : filter_linear_mipmap, repeat_enable; uniform sampler2D mask : filter_nearest, repeat_disable; uniform bool is_far=false; uniform float half_size=1000.0; uniform float chunks=20.0; uniform bool stripes=false;
varying flat vec4 pc; varying flat vec2 dim; varying flat float style; varying flat float row; varying highp vec3 w; varying vec3 vt;
float h1(vec2 p){ p=fract(p*vec2(0.1031,0.1171)); p+=dot(p,p.yx+33.33); return fract((p.x+p.y)*p.x*17.13); }
void vertex(){ pc=COLOR; style=floor(UV2.x/1000.0); dim=vec2(UV2.x-style*1000.0,UV2.y); row=style>6.5?1.0:0.0; if(style>7.5) style=4.0; else if(style>6.5) style=0.0;      // 7, 8: a row of shops, seen from far
 if(is_far){ vec2 c=(CUSTOM0.xy+half_size)/(chunks*100.0); if(texelFetch(mask,ivec2(c*chunks),0).r>0.5) VERTEX=vec3(0.0,-500.0,0.0); }
 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; vec3 N=NORMAL; vec3 T=abs(N.y)>0.9?vec3(1.0,0.0,0.0):normalize(cross(vec3(0.0,1.0,0.0),N)); vec3 v=CAMERA_POSITION_WORLD-w; vt=vec3(dot(v,T),v.y,dot(v,N)); TANGENT=T; BINORMAL=cross(N,T); }
void fragment(){
 vec2 p=UV; float px=max(fwidth(p.x),fwidth(p.y)); vec4 gr=texture(noise,vec2(p.x*0.09+pc.a*7.0,p.y*0.035+pc.a*3.0)); vec4 bl=texture(noise,w.xz*0.02+w.y*0.031+pc.a); 
 bool st=style>4.5&&style<6.5; vec3 paint=pc.rgb; { float lu=dot(paint,vec3(0.30,0.55,0.15)); float hk=h1(vec2(pc.a*37.0,pc.a*11.0+3.0)); paint=mix(vec3(lu),paint,0.74); if(!st&&hk>0.52) paint=mix(paint,mix(vec3(0.60,0.555,0.47),vec3(0.60,0.59,0.56),fract(hk*17.0)),0.66); paint=mix(paint,paint*1.12+0.03,smoothstep(0.35,0.75,gr.b)*0.6); } vec2 tuv=vec2(p.x,-p.y)*(st?0.33:0.42); vec3 tx=st?texture(stone,tuv).rgb*1.7:texture(plaster,tuv).rgb*1.22; { float mk=1.0-smoothstep(3.0,16.0,length(vt)); if(mk>0.0) tx*=mix(1.0,0.62+0.76*texture(noise,tuv*3.1).g,mk*0.45); } vec3 a=paint*tx; float rg=0.93; float sp=0.3; vec3 em=vec3(0.0); vec3 nm=texture(pnrm,tuv).xyz; float nd=0.75; float ao=1.0;
 float drip=smoothstep(0.50,0.82,gr.r)*smoothstep(0.0,2.5,p.y); float top=smoothstep(2.6,0.0,dim.y-p.y); a*=1.0-0.42*drip*(0.35+0.65*top); a=mix(a,vec3(0.17,0.165,0.14),top*smoothstep(0.44,0.75,gr.g)*0.60); a=mix(a,vec3(0.33,0.27,0.20)*(0.6+tx.r*0.5),smoothstep(1.3,0.0,p.y+gr.b*0.8-0.4)*0.55); a*=0.86+0.28*bl.r;
 if(!is_far){ float bare=smoothstep(0.70,0.74,bl.b*0.55+gr.b*0.5)*step(0.35,pc.a); a=mix(a,vec3(0.40,0.37,0.33)*tx.r,bare*0.7); }
 float fh=3.2; float fl=floor(p.y/fh); float fy=p.y-fl*fh; bool body=p.y>0.0&&p.y<dim.y-0.86&&dim.x>1.9&&style<4.5&&style!=2.0; if(style==5.0&&stripes&&p.y<5.2){ float sw=1.0-smoothstep(5.0,5.2,p.y); a=mix(a,mix(vec3(0.50,0.045,0.03),vec3(0.80,0.77,0.70),step(0.5,fract(p.x/1.3)))*tx*0.62*(1.0-0.35*drip),sw); }
 if(style!=6.0){ float band=step(fy,0.14)*step(0.5,fl)*step(p.y,dim.y); band=max(band,step(dim.y-0.10,p.y)); a=mix(a,mix(paint,vec3(0.93,0.91,0.86),0.65)*tx*(0.9-0.2*drip),band); }
 if(body){
  float bays=max(1.0,floor(dim.x/3.1)); float bw=dim.x/bays; float b=floor(p.x/bw); vec2 q=vec2(p.x-(b+0.5)*bw,fy); float r=h1(vec2(b+pc.a*91.0,fl+pc.a*57.0)); float r2=h1(vec2(b*3.1+pc.a*13.0,fl*7.7+pc.a*29.0)); bool shop=style==2.5; 
  float ww=min(style==4.0?1.75:1.3,bw-0.9); float y0=0.95; float y1=2.35; bool door=fl<0.5&&b==floor(bays*0.5); if(door){ ww=min(1.05,bw-0.6); y0=0.0; y1=2.15; } bool blank=r2<0.10&&!door; 
  if(!blank&&ww>0.4){
   vec2 hs=vec2(ww*0.5,(y1-y0)*0.5); vec2 c=vec2(q.x,q.y-(y0+y1)*0.5); vec2 e=hs-abs(c); float ins=min(e.x,e.y); float aa=max(px,0.004);
   float frame=smoothstep(-0.085-aa,-0.085+aa,ins)*(1.0-smoothstep(-aa,aa,ins)); vec3 trim=mix(paint,vec3(0.95),0.72); a=mix(a,trim*tx*0.95,frame*(1.0-smoothstep(0.10,0.35,px)));
   if(c.y<-hs.y&&c.y>-hs.y-0.9&&abs(c.x)<hs.x+0.1) a*=1.0-0.30*smoothstep(0.35,0.7,gr.r)*(1.0+(c.y+hs.y)/0.9);
   float inw=smoothstep(-aa,aa,ins);
   if(inw>0.0){
    vec2 s=c-vt.xy/max(vt.z,0.05)*0.17*(1.0-smoothstep(0.06,0.25,px)); vec2 e2=hs-abs(s); float in2=min(e2.x,e2.y); vec3 g; float gr2=0.14; float gs=0.6; vec3 ge=vec3(0.0); float flat_=1.0;
    if(in2<0.0){ g=paint*tx*(s.y>hs.y?0.33:(s.y<-hs.y?0.95:0.55)); gr2=0.95; gs=0.2; }
    else {
     vec3 wood=door?mix(vec3(0.26,0.13,0.06),vec3(0.10,0.26,0.30),step(0.6,r)):(r2<0.45?vec3(0.20,0.11,0.06):(r2<0.75?vec3(0.82,0.82,0.78):vec3(0.09,0.24,0.22))); float shut=step(0.70,r)*(door?0.0:1.0);
     float mul=min(abs(s.x),in2); if(ww>1.5) mul=min(mul,min(abs(s.x-ww*0.25),abs(s.x+ww*0.25))); float fr=1.0-smoothstep(0.032-aa,0.032+aa,mul); if(!door) fr=max(fr,1.0-smoothstep(0.02-aa,0.02+aa,abs(s.y-hs.y*0.45)));
     if(door||shut>0.5){ float pl=door?abs(fract(s.x/0.26)-0.5):abs(fract(s.y/0.075)-0.5); g=wood*(0.72+0.5*smoothstep(0.02,0.16,pl))*(0.75+0.5*gr.g); gr2=0.7; gs=0.3; g=mix(g,wood*0.45,fr*0.6); }
     else { float curtain=step(0.42,fract(r*7.3)); vec3 cc=mix(vec3(0.55,0.44,0.32),mix(vec3(0.30,0.42,0.48),vec3(0.62,0.30,0.22),fract(r*13.7)),step(0.5,fract(r*3.9))); float fold=0.8+0.2*sin(s.x*52.0+sin(s.x*9.0)*2.0); vec3 room=vec3(0.045,0.042,0.045)+0.05*smoothstep(-hs.y,hs.y,s.y); float open_=smoothstep(0.10,0.16,abs(s.x)-hs.x*(0.15+0.7*fract(r*5.1))+0.13); g=mix(room,cc*0.36*fold,curtain*open_); float bars=1.0-smoothstep(0.007-aa*0.4,0.012+aa*0.6,abs(fract(s.y/0.15)-0.5)*0.15); g=mix(g,vec3(0.13),bars*0.75*(1.0-smoothstep(0.012,0.04,px))); g=mix(g,wood*(0.85+0.3*gr.g),fr); gr2=mix(0.10,0.6,max(fr,curtain*open_*0.35)); 
      float lit=step(0.52,r2)*night; ge=mix(vec3(1.0,0.66,0.32),vec3(0.80,0.92,1.0),step(0.86,r2))*lit*(0.75+0.95*curtain*fold)*(1.0-fr)*(0.75+0.25*s.y); }
     g*=0.45+0.55*smoothstep(-0.01,0.20,in2)*smoothstep(-0.05,0.55,hs.y-s.y);
    }
    a=mix(a,g,inw); rg=mix(rg,gr2,inw); sp=mix(sp,gs,inw); em=ge*inw; nd*=1.0-inw;
   } } }
 if(style==2.0){ float rr=sin(p.x*60.0)*0.5+0.5; a=mix(vec3(0.42,0.44,0.45),paint*0.8,0.45)*(0.7+0.4*rr*(1.0-smoothstep(0.02,0.06,px)))*(0.75+0.4*gr.r); a=mix(a,vec3(0.30,0.14,0.07),smoothstep(0.55,0.8,gr.g)*0.6); rg=0.55; nd=0.0; }
 a*=1.0-0.40*smoothstep(0.55,0.0,p.y)*step(-0.2,p.y); a*=1.0-0.22*smoothstep(0.9,0.0,dim.y-p.y)*float(style<4.5);
 if(row>0.5&&p.y<3.95){ float n=max(1.0,floor(dim.x/4.6+0.5)); float sw=dim.x/n; float b=floor(p.x/sw); vec2 q=vec2(p.x-(b+0.5)*sw,p.y); float r=h1(vec2(b+pc.a*61.0,pc.a*23.0)); float in_=step(abs(q.x),sw*0.5-0.2); nd=0.0; em=vec3(0.0); rg=0.7;
  vec3 bc=mix(mix(vec3(0.45,0.02,0.03),vec3(0.02,0.16,0.08),step(0.3,r)),mix(vec3(0.70,0.42,0.02),vec3(0.03,0.09,0.36),step(0.78,r)),step(0.55,r)); if(q.y>2.95){ float tx2=step(abs(q.y-3.45),0.16)*step(abs(q.x),sw*0.36)*(0.55+0.45*step(0.4,fract(q.x*2.3+r))); a=mix(a,mix(bc,vec3(0.85,0.78,0.55),tx2),in_); em=a*night*0.5*in_; }
  else if(q.y>0.2){ vec2 g=floor(vec2(q.x/0.31+40.0,q.y/0.45)); float r3=h1(g+vec2(b*7.0+pc.a*50.0,3.0)); vec3 gc=mix(0.5+0.5*cos(6.283*(r3*0.35+r+vec3(0.0,0.33,0.67))),vec3(0.62,0.56,0.46),0.45); float sh=step(0.16,fract(q.y/0.45))*(0.55+0.6*fract(r3*7.0)); a=mix(a,mix(vec3(0.07,0.06,0.05),gc*0.55,sh),in_); em=a*in_*(0.25+1.6*night); if(q.y>2.45) { a=mix(a,mix(bc*0.9+0.05,vec3(0.78,0.75,0.68),step(0.5,fract(q.x/1.3))),in_); em*=0.2; } } }
 if(night>0.02) em+=a*pool(w.xz)*night*mix(1.0,0.10,smoothstep(3.0,9.5,p.y));
 ALBEDO=a; ROUGHNESS=rg; SPECULAR=sp; EMISSION=em; NORMAL_MAP=nm; NORMAL_MAP_DEPTH=nd*(1.0-smoothstep(0.03,0.12,px)); }"
## Flat roofs: stained concrete in world space. COLOR = tint; also used for tiled roofs through 'mode'.
const ROOF := "shader_type spatial; render_mode diffuse_burley, cull_disabled; uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D nrm : filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2D noise : filter_linear_mipmap, repeat_enable; uniform sampler2D mask : filter_nearest, repeat_disable; uniform bool is_far=false; uniform float half_size=1000.0; uniform float chunks=20.0; uniform float scale=0.3; varying highp vec3 w; varying vec3 c;
void vertex(){ c=COLOR.rgb; if(is_far){ vec2 q=(CUSTOM0.xy+half_size)/(chunks*100.0); if(texelFetch(mask,ivec2(q*chunks),0).r>0.5) VERTEX=vec3(0.0,-500.0,0.0); } w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; }
void fragment(){ vec3 a=texture(alb,UV*scale).rgb*c; vec4 n=texture(noise,w.xz*0.045); a*=0.72+0.5*n.r; a=mix(a,a*vec3(0.42,0.40,0.36),smoothstep(0.52,0.78,n.g)*0.65); ALBEDO=a; ROUGHNESS=0.92; SPECULAR=0.25; NORMAL_MAP=texture(nrm,UV*scale).xyz; NORMAL_MAP_DEPTH=0.9; if(!FRONT_FACING) ALBEDO*=0.35; }"
## Lakes, rivers and canals. Colour follows the real depth of the ground below.
const WATER := "shader_type spatial; render_mode specular_schlick_ggx, diffuse_burley; " + COMMON + "uniform sampler2D noise : filter_linear_mipmap, repeat_enable; uniform bool ocean=true; uniform vec3 deep : source_color=vec3(0.010,0.085,0.125); uniform vec3 shallow : source_color=vec3(0.10,0.36,0.34); varying highp vec3 w; varying float dep;
float wv(vec2 p){ return sin(p.x*0.23+p.y*0.11+TIME*0.9)*0.5+sin(p.y*0.19-p.x*0.13+TIME*0.75)*0.45+sin((p.x+p.y)*0.41+TIME*1.6)*0.16; }
void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; bool in_=max(abs(w.x),abs(w.z))<place.x; dep=in_?max(0.0,w.y-hgt(w.xz)):7.0; if(ocean) VERTEX.y+=wv(w.xz)*0.22*smoothstep(0.2,3.0,dep); }
void fragment(){ highp vec2 p=w.xz; float d=length(CAMERA_POSITION_WORLD-w); float k=1.0/(1.0+d*0.012); float s=ocean?1.0:0.35;
 vec2 a=texture(noise,p*0.031+vec2(TIME*0.010,TIME*0.007)).rg-0.5; vec2 b=texture(noise,p*0.13-vec2(TIME*0.021,TIME*0.013)).gr-0.5; vec2 c=texture(noise,p*0.0071+TIME*0.002).rb-0.5; vec3 n=normalize(vec3((a*0.20+b*0.34*k+texture(noise,p*0.47+vec2(TIME*0.05,-TIME*0.04)).rg*0.30*k*k-0.15*k*k+c*0.05)*s,1.0)).xzy; NORMAL=normalize((VIEW_MATRIX*vec4(n,0.0)).xyz);
 bool in_=max(abs(p.x),abs(p.y))<place.x; float dp=in_?max(0.0,w.y-hgt(p)):7.0; if(!ocean) dp+=0.6; vec3 col=mix(shallow,deep,1.0-exp(-dp*(ocean?0.62:0.9))); float foam=0.0;
 if(ocean){ float br=sin(dp*3.4+TIME*0.85+(a.x+c.x)*7.0); foam=smoothstep(0.72,1.0,br)*smoothstep(2.4,0.15,dp)*smoothstep(-0.14,0.2,b.x+a.y+0.10); foam=max(foam,smoothstep(0.32,0.04,dp+a.x*0.3)*smoothstep(-0.2,0.2,b.y+0.1)); foam=max(foam,smoothstep(0.52,0.62,a.x+b.y*0.6)*0.25*step(3.0,dp)); }
 ALBEDO=mix(col,vec3(0.90,0.94,0.94),clamp(foam,0.0,1.0)*0.9); ROUGHNESS=mix(0.09+0.10*(1.0-k),0.75,clamp(foam,0.0,1.0)); SPECULAR=0.45; }"
## Waves: the same formula as systems/world/sea.gd. Breakers follow the real distance to the shore, so they bend round every cape.
const WAVES := "global uniform highp float sea_t; global uniform float sea_big; uniform highp sampler2D shore : filter_linear, repeat_disable;
vec2 fld(highp vec2 p){ return texture(shore,(clamp((p+place.x)/(2.0*place.x),0.0,1.0)*383.0+0.5)/384.0).rg; }
float swl(highp vec2 p, vec2 f){ return (0.03+0.34*f.y*smoothstep(0.0,70.0,f.x)*(1.0+0.7*sea_big))*(0.5*sin(p.x*0.105+p.y*0.062+sea_t*1.05)+0.32*sin(p.y*0.131-p.x*0.083+sea_t*1.22)+0.18*sin((p.x-p.y)*0.27+sea_t*1.9)); }
vec3 brk(highp vec2 p, vec2 f){ highp float q=(f.x+6.6*sea_t)/62.0+0.28*sin(p.x*0.013-p.y*0.009); highp float n=floor(q); float x=(q-n-0.5)*62.0; float w=x<0.0?mix(3.6,8.0,smoothstep(70.0,160.0,f.x)):10.0;
 return vec3((0.85+1.9*sea_big)*smoothstep(250.0,110.0,f.x)*smoothstep(8.0,40.0,f.x)*f.y*(0.72+0.28*sin(n*2.4))*(0.66+0.34*sin(p.x*0.019+p.y*0.023+n*1.7))*exp(-(x/w)*(x/w)),x,w); }
"
## The sea. Clear over the sand, deep blue further out; light glows through the crests and foam trails behind the breakers.
const SEA := "shader_type spatial; render_mode specular_schlick_ggx, diffuse_burley, depth_draw_always, shadows_disabled, cull_disabled; " + COMMON + WAVES + "uniform sampler2D noise : filter_linear_mipmap, repeat_enable; uniform bool horizon=false; uniform vec4 hull[6]; uniform vec2 hull_s[6]; uniform vec3 deep : source_color=vec3(0.0,0.16,0.29); uniform vec3 shallow : source_color=vec3(0.03,0.40,0.42);
varying highp vec3 w; varying vec2 dir; varying float hh;
void vertex(){ w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; vec2 f=fld(w.xz); dir=vec2(fld(w.xz+vec2(9.0,0.0)).x-fld(w.xz-vec2(9.0,0.0)).x,fld(w.xz+vec2(0.0,9.0)).x-fld(w.xz-vec2(0.0,9.0)).x)/18.0; hh=0.0;
 if(!horizon&&max(abs(w.x),abs(w.z))<place.x+300.0){ float near=1.0-smoothstep(260.0,520.0,length(VERTEX.xz)); vec3 b=brk(w.xz,f); hh=b.x*near+swl(w.xz,f)*near; VERTEX.y+=hh; float lip=b.x*smoothstep(1.0,2.6,b.x)*exp(-b.y*b.y/9.0); VERTEX.xz-=dir*lip*0.85; } }
void fragment(){ highp vec2 p=w.xz; float d=length(CAMERA_POSITION_WORLD-vec3(p.x,hh,p.y)); if(horizon&&max(abs(w.x-NODE_POSITION_WORLD.x),abs(w.z-NODE_POSITION_WORLD.z))<1180.0) discard;
 if(!horizon&&d<140.0) for(int i=0;i<6;i++){ vec2 q=p-hull[i].xy; float lz=dot(q,hull[i].zw)/hull_s[i].y; float lx=abs(dot(q,vec2(hull[i].w,-hull[i].z)))/hull_s[i].x; if(lz>-0.93&&lz<0.95&&lx<0.90*(1.0-pow(max(lz,0.0),3.0))) discard; }
 vec2 f=fld(p); bool in_=max(abs(p.x),abs(p.y))<place.x; if(horizon) f=vec2(400.0,1.0); vec3 b=brk(p,f); float k=1.0/(1.0+d*0.010); float sl=-2.0*b.y/(b.z*b.z)*b.x;
 float A=0.34*f.y*smoothstep(0.0,70.0,f.x)*(1.0+0.7*sea_big); vec2 g=dir*sl*1.0; float c1=cos(p.x*0.105+p.y*0.062+sea_t*1.05)*0.5; float c2=cos(p.y*0.131-p.x*0.083+sea_t*1.22)*0.32; float c3=cos((p.x-p.y)*0.27+sea_t*1.9)*0.18; g+=A*(c1*vec2(0.105,0.062)+c2*vec2(-0.083,0.131)+c3*vec2(0.27,-0.27));
 vec4 n0=texture(noise,p*0.0071+sea_t*0.002); vec2 n1=texture(noise,p*0.031+vec2(sea_t*0.010,sea_t*0.007)).rg-0.5; vec2 n2=texture(noise,p*0.13-vec2(sea_t*0.021,sea_t*0.013)).gr-0.5; vec2 n3=texture(noise,p*0.47+vec2(sea_t*0.05,-sea_t*0.04)).rg-0.5; g+=n1*0.24+n2*0.36*k+n3*0.30*k*k+(n0.rb-0.5)*0.07;
 vec3 n=normalize(vec3(-g.x,1.0,-g.y)); NORMAL=normalize((VIEW_MATRIX*vec4(n,0.0)).xyz); if(!FRONT_FACING) NORMAL=-NORMAL;
 float dp=in_&&!horizon?max(0.0,hh-hgt(p)):7.0; float body=1.0-exp(-dp*0.55); vec3 col=mix(shallow,deep,1.0-exp(-dp*0.42)); vec3 ey=normalize(CAMERA_POSITION_WORLD-vec3(p.x,hh,p.y));
 float thin=smoothstep(0.35,1.9,b.x)*smoothstep(3.0,-2.5,b.y)*smoothstep(-9.0,-2.0,b.y); col=mix(col,vec3(0.04,0.42,0.40),thin*0.75); col+=vec3(0.0,0.030,0.034)*clamp(hh,0.0,1.5)*(1.0-night);
 float lace=texture(noise,p*0.21+dir*sea_t*0.05).g*0.55+texture(noise,p*0.63).b*0.45+(n0.g-0.5)*0.30+n1.x*0.22; float bk=smoothstep(105.0,62.0,f.x)*smoothstep(0.30,0.85,b.x+0.25*(n1.x+n2.y)); float foam=bk*smoothstep(-6.0,-2.0,b.y)*smoothstep(2.5,-0.5,b.y)*smoothstep(0.26,0.46,lace+0.38*smoothstep(-4.5,-1.0,b.y));
 float tr=smoothstep(95.0,55.0,f.x)*smoothstep(6.0,22.0,f.x)*f.y*smoothstep(0.0,2.0,b.y)*smoothstep(27.0,2.0,b.y); foam=max(foam,tr*0.85*smoothstep(0.50-0.12*tr,0.66,lace)); foam=max(foam,smoothstep(1.7,2.6,b.x)*exp(-b.y*b.y*0.9)*smoothstep(0.36,0.52,lace));
 float ed=sin(dp*3.4+sea_t*0.85+(n1.x+n0.r)*7.0); foam=max(foam,0.8*smoothstep(0.70,1.0,ed)*smoothstep(1.7,0.10,dp)*smoothstep(0.38,0.58,lace)); foam=max(foam,smoothstep(0.26,0.02,dp+n1.x*0.3)*smoothstep(0.34,0.56,lace)); foam=max(foam,smoothstep(0.52,0.64,n1.x+n2.y*0.6+0.12*f.y)*0.25*step(3.0,dp)); float fz=mix(0.5,texture(noise,p*1.9+n1*0.6).r*0.6+texture(noise,p*4.3).g*0.4,1.0-smoothstep(25.0,120.0,d)); foam=mix(foam,0.55*smoothstep(15.0,3.0,f.x)+0.10*tr,smoothstep(220.0,560.0,d)); foam=clamp(foam,0.0,1.0); foam=clamp(foam*1.25-(1.0-foam)*smoothstep(0.62,0.38,fz)*1.1,0.0,1.0);
 float fr=0.02+0.98*pow(1.0-clamp(dot(ey,n),0.0,1.0),5.0); ALBEDO=mix(col,vec3(0.90,0.94,0.95)*(0.62+0.55*fz),foam*0.95); ROUGHNESS=mix(0.07+0.16*(1.0-k),0.85,foam); SPECULAR=mix(0.42,0.20,smoothstep(30.0,500.0,d)); //A
 if(!FRONT_FACING){ float win=smoothstep(0.55,0.85,abs(ey.y)+n1.x*0.35+n2.y*0.2); ALBEDO=mix(vec3(0.02,0.24,0.28),vec3(0.35,0.75,0.78),max(win,foam*0.6)); EMISSION=ALBEDO*mix(0.55,0.04,night); ROUGHNESS=0.5; SPECULAR=0.0; }
}"
## Leaf cards: soft normals, wind, light shining through.
const LEAF := "shader_type spatial; render_mode cull_disabled, depth_prepass_alpha, diffuse_burley; uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic; global uniform float dry; uniform float sway=0.05; uniform vec3 tint : source_color=vec3(1.0); uniform float cut=0.42; uniform sampler2D mask : filter_nearest, repeat_disable; uniform bool is_far=false; uniform float half_size=1000.0; uniform float chunks=20.0; varying vec3 c; varying float rnd;
void vertex(){ vec3 w=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz; float a=sin(TIME*1.3+w.x*0.6+w.z*0.8)+0.5*sin(TIME*3.1+w.y*2.0+w.x); VERTEX.xz+=a*sway*smoothstep(0.3,9.0,VERTEX.y); if(is_far){ vec2 q=(MODEL_MATRIX[3].xz+half_size)/(chunks*100.0); if(texelFetch(mask,ivec2(q*chunks),0).r>0.5) VERTEX=vec3(0.0,-500.0,0.0); } c=COLOR.rgb; rnd=fract(sin(dot(MODEL_MATRIX[3].xz,vec2(12.99,78.23)))*43758.5); }
void fragment(){ vec4 t=texture(tex,UV); vec3 a=t.rgb*c*tint; a=mix(a,a*vec3(1.30,1.10,0.62),rnd*0.40); float lg=dot(a,vec3(0.30,0.59,0.11)); a=mix(vec3(lg),a,0.80)*vec3(1.0,0.93,0.92); a=mix(a,vec3(dot(a,vec3(0.40,0.55,0.05)))*vec3(1.35,1.12,0.55),dry*(0.18+0.30*rnd)); ALBEDO=a; ALPHA=t.a; ALPHA_SCISSOR_THRESHOLD=cut; ROUGHNESS=0.72; SPECULAR=0.22; if(!FRONT_FACING) NORMAL=-NORMAL; BACKLIGHT=a*0.22; }"
## Sky: photographed clouds by day and evening, stars and a moon at night, and the sun disc where the light comes from.
const SKY := "shader_type sky; uniform sampler2D day_tex : source_color, filter_linear_mipmap, repeat_enable; uniform sampler2D eve_tex : source_color, filter_linear_mipmap, repeat_enable; uniform float day=1.0; uniform float warm=0.0; uniform vec3 sun_dir=vec3(0.0,1.0,0.0); uniform vec3 horizon : source_color=vec3(0.75,0.82,0.86); uniform float haze=0.5; uniform float gloom=0.0; uniform float ru=0.0; uniform float eu=0.0;
float h(vec3 p){ p=fract(p*0.3183+0.1); p*=17.0; return fract(p.x*p.y*p.z*(p.x+p.y+p.z)); }
void sky(){ vec3 d=EYEDIR; float el=asin(clamp(d.y,-1.0,1.0)); float u=atan(d.x,-d.z)/TAU; float v=clamp(1.0-max(el,0.003)/(PI*0.5),0.0,0.997);
 vec3 a=textureLod(day_tex,vec2(u+ru,v),0.0).rgb; vec3 e=textureLod(eve_tex,vec2(u+eu,v),0.0).rgb; a=mix(vec3(dot(a,vec3(0.3,0.55,0.15))),a,0.72)*1.45; vec3 c=mix(a,e*1.1,warm); float hz=exp(-max(d.y,0.0)*7.5); c=mix(c,horizon,hz*haze); c=mix(c,horizon*(0.80+0.35*dot(c,vec3(0.33)))*mix(1.0,0.85,max(d.y,0.0)),gloom*0.92); c*=mix(0.02,1.0,day);
 vec3 n=mix(vec3(0.013,0.022,0.058),vec3(0.135,0.115,0.130),hz); if(!AT_CUBEMAP_PASS&&day<0.9&&d.y>0.0){ vec3 q=d*150.0; vec3 g=floor(q); float r=h(g); float br=h(g+3.0); float s=step(0.985,r)*(1.0-smoothstep(0.05,0.05+0.13*br*br+0.03,length(fract(q)-0.5)))*smoothstep(0.02,0.30,d.y); float mw=exp(-pow(dot(d,normalize(vec3(0.62,0.35,-0.70)))*3.4,2.0)); float cl=textureLod(eve_tex,vec2(u*2.0,v),2.0).r; n+=s*mix(vec3(0.70,0.80,1.0),vec3(1.0,0.86,0.68),h(g+7.0))*(0.7+2.4*br*br)+vec3(0.045,0.048,0.075)*mw*(0.5+cl)*smoothstep(0.05,0.5,d.y); } vec3 md=normalize(vec3(-0.4,0.62,0.55)); float m=dot(d,md); n+=smoothstep(0.99955,0.9997,m)*vec3(0.95,0.94,0.86)+pow(max(m,0.0),260.0)*0.10; c+=mix(n,vec3(0.115,0.105,0.120)+0.10*hz*vec3(1.0,0.80,0.62),gloom)*(1.0-day);
 float sd=dot(d,sun_dir); c+=mix(vec3(1.0,0.95,0.85),vec3(1.0,0.55,0.25),warm)*(smoothstep(0.99985,0.99996,sd)*9.0+pow(max(sd,0.0),900.0)*0.55+pow(max(sd,0.0),24.0)*0.10)*smoothstep(-0.06,0.02,sun_dir.y)*(1.0-gloom); if(d.y<0.0) c=mix(c,horizon*(AT_CUBEMAP_PASS?mix(0.05,0.62,day):mix(0.05,1.0,day)),AT_CUBEMAP_PASS?smoothstep(0.0,-0.08,d.y):1.0); COLOR=c; }"

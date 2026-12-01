pico-8 cartridge // http://www.pico-8.com
version 42
__lua__
-- oldskool twelve
-- 12 classic demoscene effects
-- per-scanline "beam racing"
-- tricks are faked with tline()
-- right/left: next/prev effect
-- z/o: toggle cpu meter

autotest=false

idt={[0]=0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15}
dk={[0]=0,0,1,1,2,1,13,6,2,4,9,3,13,1,8,9}
shades={}
for k=0,4 do
 local s={}
 for c=0,15 do
  local v=c
  for i=1,k do v=dk[v] end
  s[c]=v
 end
 shades[k]=s
end
shadow={}
for c=1,15 do shadow[c]=1 end

-- tline wraps the map lookup
-- every w x h tiles
function mask(w,h)
 poke(0x5f38,w) poke(0x5f39,h)
end

ramps={
 {1,2,8,14,7,14,8,2,1},
 {1,13,12,6,7,6,12,13,1},
 {1,3,11,10,7,10,11,3,1},
 {2,4,9,10,7,10,9,4,2},
 {1,2,13,14,15,7,15,14,13},
}

-- classic copper bars, depth
-- sorted so they weave
function bars(t,n,y0,y1)
 local b={}
 local h=(y1-y0-9)/2
 for i=1,n do
  local a=t*.23+i/n
  add(b,{y=y0+4+h+sin(a)*h,z=cos(a),
   r=ramps[(i-1)%#ramps+1]})
 end
 for i=2,#b do
  local j=i
  while j>1 and b[j-1].z<b[j].z do
   b[j],b[j-1]=b[j-1],b[j]
   j-=1
  end
 end
 for e in all(b) do
  local yy=flr(e.y)-4
  for k=1,9 do
   rectfill(0,yy,127,yy,e.r[k])
   yy+=1
  end
 end
end

-- draw 18 chars of m (2x font)
-- at screen row `row`, scrolled
-- to pixel pos; per-row colour
function strip(m,pos,row,grad)
 local px=flr(pos)
 local i=px\8
 local s="\^w\^t"..sub(m,i+1,i+18)
 local ox=-(px%8)
 for r=0,11 do
  clip(0,row+r,128,1)
  print(s,ox,row,grad[r+1])
 end
 clip()
end

-->8
-- 0 title (intro build)
fx_title={name="",
draw=function(t)
 cls()
 for i=0,5 do
  local y=64+sin(t*.2+i/6)*40
  line(0,y,127,y,({1,2,13,1,2,13})[i+1])
 end
 local s="\^w\^toldskool twelve"
 print(s,5,44,0) print(s,4,43,7)
 print("twelve classic demo effects",10,62,12)
 if (t%1<.6) print("pico-8 / tline() edition",16,72,6)
end}

-->8
-- 1 sine scroller
msg="            *** oldskool twelve ***   twelve classic demoscene effects in one pico-8 cart ... sine scrollers, raster bars, starfields, vectors, plasma, rotozoomers, bobs, wobblers, tunnels, twisters, fire and voxels ... every scanline trick is faked with tline() ... greetings to every coder, musician and pixel artist who ever raced the beam ...            "
sgrad={8,8,9,9,10,10,7,7,10,9,9,8}
sx=0
ys={}

fx_scroll={name="sine scroller",
init=function() sx=0 end,
draw=function(t)
 -- render visible text strip
 -- then copy it into the
 -- sprite sheet (rows 0-15)
 cls()
 strip(msg,sx,0,sgrad)
 memcpy(0,0x6000,1024)
 sx+=2
 if (sx>=#msg*8) sx=0

 cls()
 pal(shades[2])
 bars(t,6,0,127)
 pal(idt)
 for x=0,127 do
  ys[x]=56+sin(x/180+t*.37)*10
   +sin(x/61-t*.61)*3
 end
 -- one vertical tline per
 -- screen column = per-pixel
 -- sine scroller
 pal(shadow)
 for x=0,127 do
  local y=ys[x]
  tline(x+2,y+3,x+2,y+18,x/8,0,0,.125)
 end
 pal(idt)
 for x=0,127 do
  local y=ys[x]
  tline(x,y,x,y+15,x/8,0,0,.125)
 end
end}

-->8
-- 2 raster bars + kefrens
kef={1,13,12,6,7,6,12,13}

fx_raster={name="raster bars + kefrens",
draw=function(t)
 cls()
 bars(t,7,2,58)
 -- kefrens bars: one line
 -- buffer (sheet row 0) is
 -- never cleared, a bar is
 -- added and the buffer is
 -- copied to each scanline
 memset(0,0,64)
 for y=62,127 do
  local x=60+sin(y/97+t*.35)*38
   +sin(y/41-t*.6)*14
  for k=0,7 do sset(x+k,0,kef[k+1]) end
  memcpy(0x6000+y*64,0,64)
 end
end}

-->8
-- 3 starfield
stars={}

fx_stars={name="3d starfield",
init=function()
 stars={}
 for i=1,220 do
  add(stars,{x=rnd(2)-1,y=rnd(2)-1,z=rnd(1)+.05})
 end
end,
draw=function(t)
 cls()
 local sp=.022+.014*sin(t*.1)
 local a=t*.03
 local ca,sa=cos(a),sin(a)
 for s in all(stars) do
  s.z-=sp
  if s.z<=.03 then
   s.x=rnd(2)-1 s.y=rnd(2)-1
   s.z=1 s.px=nil
  end
  local rx=s.x*ca-s.y*sa
  local ry=s.x*sa+s.y*ca
  local px=64+rx/s.z*64
  local py=64+ry/s.z*64
  local z=s.z
  local c=z>.7 and 1 or z>.45 and 5
   or z>.25 and 13 or z>.12 and 6 or 7
  if s.px then
   line(s.px,s.py,px,py,c)
  else
   pset(px,py,c)
  end
  s.px,s.py=px,py
 end
end}

-->8
-- 4 textured vector cube
cv={{-1,-1,-1},{1,-1,-1},{1,1,-1},
 {-1,1,-1},{-1,-1,1},{1,-1,1},
 {1,1,1},{-1,1,1}}
cf={{1,2,3,4},{6,5,8,7},{5,1,4,8},
 {2,6,7,3},{5,6,2,1},{4,3,7,8}}
uvs={{0,0},{8,0},{8,8},{0,8}}

-- affine texture mapped
-- triangle: one tline per
-- scanline. p={x,y,u,v}
function textri(a,b,c)
 if (a[2]>b[2]) a,b=b,a
 if (b[2]>c[2]) b,c=c,b
 if (a[2]>b[2]) a,b=b,a
 local y0,y1,y2=a[2],b[2],c[2]
 for y=max(ceil(y0),0),min(ceil(y2)-1,127) do
  local f=(y-y0)/(y2-y0)
  local xa=a[1]+(c[1]-a[1])*f
  local ua=a[3]+(c[3]-a[3])*f
  local va=a[4]+(c[4]-a[4])*f
  local p,q
  if y<y1 then
   p,q=a,b f=(y-y0)/(y1-y0)
  else
   p,q=b,c f=(y-y1)/(y2-y1)
  end
  local xb=p[1]+(q[1]-p[1])*f
  local ub=p[3]+(q[3]-p[3])*f
  local vb=p[4]+(q[4]-p[4])*f
  if xa>xb then
   xa,xb=xb,xa ua,ub=ub,ua va,vb=vb,va
  end
  local w=xb-xa
  if w>0 then
   local du,dv=(ub-ua)/w,(vb-va)/w
   local x0,x1=ceil(xa),ceil(xb)-1
   if x1>=x0 then
    local pre=x0-xa
    tline(x0,y,x1,y,ua+du*pre,va+dv*pre,du,dv)
   end
  end
 end
end

fx_cube={name="texture mapped vector",
init=function()
 cls(1)
 for j=0,7 do
  for i=0,7 do
   if ((i+j)%2==0) rectfill(i*8,j*8,i*8+7,j*8+7,13)
  end
 end
 circfill(32,32,20,2)
 circfill(32,32,17,8)
 circfill(32,32,12,9)
 print("\^w\^tp8",25,27,7)
 rect(0,0,63,63,7)
 rect(1,1,62,62,12)
 memcpy(0,0x6000,0x1000)
 mask(8,8)
 -- make every face wind so
 -- its normal points outward
 for f in all(cf) do
  local a,b,c=cv[f[1]],cv[f[2]],cv[f[3]]
  local ux,uy,uz=b[1]-a[1],b[2]-a[2],b[3]-a[3]
  local wx,wy,wz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  local nx,ny,nz=uy*wz-uz*wy,uz*wx-ux*wz,ux*wy-uy*wx
  local mx,my,mz=0,0,0
  for k=1,4 do
   local v=cv[f[k]]
   mx+=v[1] my+=v[2] mz+=v[3]
  end
  if nx*mx+ny*my+nz*mz<0 then
   f[1],f[2],f[3],f[4]=f[4],f[3],f[2],f[1]
  end
 end
end,
draw=function(t)
 cls()
 -- sky gradient
 for y=0,63 do
  rectfill(0,y,127,y,y<30 and 0 or y<44 and 1 or y<54 and 2 or 13)
 end
 -- mode-7 style floor: one
 -- tline per scanline with
 -- distance-scaled steps
 local fu,fv=sin(t*.05)*40,t*60
 for y=64,127 do
  local z=2048/(y-58)
  local du=z/64
  pal(shades[y<74 and 3 or y<86 and 2 or y<100 and 1 or 0])
  tline(0,y,127,y,(fu-64*du)/8,(fv+z)/8,du/8,0)
 end
 pal(idt)
 -- rotate + project cube
 local ca,sa=cos(t*.13),sin(t*.13)
 local cb,sb=cos(t*.17),sin(t*.17)
 local cc,sc=cos(t*.07),sin(t*.07)
 local zc=4.6+sin(t*.2)*.8
 local r={}
 for i=1,8 do
  local x,y,z=cv[i][1],cv[i][2],cv[i][3]
  y,z=y*ca-z*sa,y*sa+z*ca
  x,z=x*cb+z*sb,-x*sb+z*cb
  x,y=x*cc-y*sc,x*sc+y*cc
  z+=zc
  r[i]={x,y,z,64+x*96/z,50+y*96/z}
 end
 for f in all(cf) do
  local a,b,c=r[f[1]],r[f[2]],r[f[3]]
  local ux,uy,uz=b[1]-a[1],b[2]-a[2],b[3]-a[3]
  local wx,wy,wz=c[1]-a[1],c[2]-a[2],c[3]-a[3]
  local nx,ny,nz=uy*wz-uz*wy,uz*wx-ux*wz,ux*wy-uy*wx
  local mx,my,mz=0,0,0
  for k=1,4 do
   local v=r[f[k]]
   mx+=v[1]/4 my+=v[2]/4 mz+=v[3]/4
  end
  local d=nx*mx+ny*my+nz*mz
  if d<0 then
   local l=-d/(sqrt(nx*nx+ny*ny+nz*nz)
    *sqrt(mx*mx+my*my+mz*mz))
   pal(shades[l>.8 and 0 or l>.55 and 1 or 2])
   local p={}
   for k=1,4 do
    local v=r[f[k]]
    p[k]={v[4],v[5],uvs[k][1],uvs[k][2]}
   end
   textri(p[1],p[2],p[3])
   textri(p[1],p[3],p[4])
  end
 end
 pal(idt)
end}

-->8
-- 5 plasma
pramp={[0]=129,1,140,12,6,7,135,10,
 9,137,8,136,2,130,128,0}

fx_plasma={name="plasma",cc=5,
init=function()
 -- bake a tileable sum-of-
 -- sines field into the sheet
 local s1,s2,s3,s4={},{},{},{}
 for i=0,127 do
  s1[i]=sin(i/64)
  s2[i]=sin(i*3/128)
  s3[i]=cos(i/64)
  s4[i]=sin(i/128)
 end
 for y=0,127 do
  for x=0,127 do
   local v=s1[x]+s2[y]+s3[(x+y)&127]
    +s4[(x-y)&127]+s2[(x*2+y)&127]
   sset(x,y,flr((v+5)*3.2)%16)
  end
 end
 pal(pramp,1)
end,
draw=function(t)
 -- palette cycling + a per-
 -- scanline horizontal offset
 palt(0,false)
 local o=flr(t*14)
 local c={}
 for i=0,15 do c[i]=(i+o)%16 end
 pal(c)
 local du=.8+.3*sin(t*.11)
 for y=0,127 do
  local u=t*9+sin(y/128+t*.21)*18
   +sin(y/41-t*.33)*5
  local v=y*.85+t*5+sin(t*.07)*20
  tline(0,y,127,y,u/8,v/8,du/8,0)
 end
end}

-->8
-- 6 rotozoomer
fx_roto={name="rotozoomer",
init=function()
 cls(1)
 for j=0,3 do
  for i=0,3 do
   if ((i+j)%2==0) rectfill(i*32,j*32,i*32+31,j*32+31,2)
  end
 end
 for i=7,0,-1 do circ(64,64,i*8+4,8+i%8) end
 print("\^w\^tpico-8",40,52,7)
 print("\^w\^ttline",44,66,10)
 memcpy(0,0x6000,0x2000)
end,
draw=function(t)
 -- one affine tline per row:
 -- rotate+scale the step
 palt(0,false)
 local a=t*.07
 local z=1.1+sin(t*.09)*.8
 local du,dv=cos(a)*z,sin(a)*z
 local cu,cv=64+t*20,64+t*8
 for y=0,127 do
  local yy=y-64
  local u=cu-64*du-yy*dv+sin(y/40+t)*3
  local v=cv-64*dv+yy*du
  tline(0,y,127,y,u/8,v/8,du/8,dv/8)
 end
end}

-->8
-- 7 bobs
bobset={{},{[2]=1,[8]=12,[14]=6},
 {[2]=3,[8]=11,[14]=10}}

fx_bobs={name="sine bobs",
init=function()
 cls()
 circfill(7,7,7,2)
 circfill(7,6,6,8)
 circfill(6,5,4,14)
 circfill(5,4,1,7)
 memcpy(0,0x6000,1024)
end,
draw=function(t)
 cls()
 for y=0,127 do
  if ((y+flr(t*16))%16<2) line(0,y,127,y,1)
 end
 local n=48
 local b={}
 for i=0,n-1 do
  local a=i/n
  add(b,{sin(a*2+t*.11)*40+sin(a*3-t*.07)*12,
   cos(a*3+t*.13)*34,
   sin(a*2+t*.17),i%3+1})
 end
 for i=2,n do
  local j=i
  while j>1 and b[j-1][3]>b[j][3] do
   b[j],b[j-1]=b[j-1],b[j]
   j-=1
  end
 end
 for e in all(b) do
  local s=10+e[3]*5
  pal(idt) pal(bobset[e[4]])
  sspr(0,0,16,16,64+e[1]-s/2,60+e[2]-s/2,s,s)
 end
 pal(idt)
end}

-->8
-- 8 logo wobbler
lg1={7,7,10,10,10,10,9,9,9,9,
 8,8,8,8,2,2,8,9,10,7}
lg2={7,7,6,6,6,12,12,12,12,12,
 13,13,13,13,1,1,13,12,6,7}
wpal={[7]=12,[10]=12,[9]=12,[8]=13,
 [2]=13,[6]=13,[12]=13,[13]=1,[1]=0}

fx_wobble={name="logo wobbler",
init=function()
 cls()
 print("oldskool",0,0,7)
 print("pico-8",0,8,7)
 memcpy(0x1c00,0x6000,1024)
 cls()
 -- chunky 4x logo, one colour
 -- per row via clip()
 pal(7,1)
 sspr(0,112,32,5,3,5,124,20)
 sspr(0,120,24,5,19,29,96,20)
 for r=0,19 do
  clip(0,2+r,128,1)
  pal(7,lg1[r+1])
  sspr(0,112,32,5,0,2,124,20)
  clip(0,26+r,128,1)
  pal(7,lg2[r+1])
  sspr(0,120,24,5,16,26,96,20)
 end
 clip() pal(idt)
 memcpy(0,0x6000,50*64)
end,
draw=function(t)
 cls()
 clip(0,0,128,72)
 bars(t,5,0,71)
 clip()
 rectfill(0,72,127,127,1)
 -- per-scanline x offset =
 -- the classic logo distort
 local amp=6+sin(t*.07)*6
 for y=0,49 do
  local o=sin(y/50+t*.4)*amp
   +sin(y/9-t*.9)*amp*.3
  tline(o,y+12,o+127,y+12,0,y/8,.125,0)
 end
 -- reflection: read rows
 -- upside down with ripples
 pal(wpal)
 for y=0,55 do
  local sy=49-y*.9+sin(y/6+t*1.7)*1.2
  if sy>=0 then
   local o=sin(y/7+t*1.3)*(1+y/12)
   tline(o,72+y,o+127,72+y,0,sy/8,.125,0)
  end
 end
 pal(idt)
end}

-->8
-- 9 tunnel
tex,tun_u,tun_v,tun_f={},{},{},{}
tramp={[0]=0,0,1,1,2,13,12,7}

fx_tunnel={name="tunnel",
init=function()
 for y=0,63 do
  for x=0,63 do
   local v=((x\8+y\8)%2==0) and 6 or 4
   if (x%8==0 or y%8==0) v=7
   tex[y*64+x]=v
  end
 end
 -- angle/depth lookup tables
 for y=0,63 do
  for x=0,63 do
   local dx,dy=x-31.5,y-31.5
   local d=sqrt(dx*dx+dy*dy)
   local i=y*64+x
   tun_u[i]=flr(atan2(dx,dy)*128)&63
   tun_v[i]=flr(320/d)
   tun_f[i]=max(0,flr(7-d/3.2))
  end
 end
end,
draw=function(t)
 palt(0,false)
 local tu,tv=flr(t*12),flr(t*48)
 local tx,uu,vv,ff,rp=tex,tun_u,tun_v,tun_f,tramp
 -- 64x64 render straight into
 -- sprite sheet, then 2x sspr
 for y=0,63 do
  local r=y*64
  for x=0,62,2 do
   local i=r+x
   local c1=rp[max(0,tx[((vv[i]+tv)&63)*64+((uu[i]+tu)&63)]-ff[i])]
   i+=1
   local c2=rp[max(0,tx[((vv[i]+tv)&63)*64+((uu[i]+tu)&63)]-ff[i])]
   poke(r+x\2,c1|(c2<<4))
  end
 end
 sspr(0,0,64,64,0,0,128,128)
end}

-->8
-- 10 twister
tw={{8,2,14},{12,1,6},{11,3,10},{9,4,15}}

fx_twist={name="twister",
init=function()
 cls()
 for f=0,3 do
  local c,x=tw[f+1],f*16
  rectfill(x,0,x+15,127,c[1])
  for y=0,127,16 do rectfill(x,y,x+15,y+3,c[2]) end
  line(x,0,x,127,c[2])
  line(x+15,0,x+15,127,c[2])
  line(x+3,0,x+3,127,c[3])
 end
 memcpy(0,0x6000,0x2000)
end,
draw=function(t)
 cls()
 pal(shades[3])
 bars(t,4,0,127)
 pal(idt)
 local xs={}
 -- per scanline: rotate a
 -- square, draw the faces
 -- that face us with tline
 for y=0,127 do
  local a=t*.13+sin(y/256+t*.09)*.45
  local cx=64+sin(y/170+t*.21)*16
  for f=0,3 do xs[f]=cx+sin(a+f/4)*26 end
  for f=0,3 do
   local x1,x2=xs[f],xs[(f+1)%4]
   local w=x2-x1
   if w>.5 then
    pal(shades[w>30 and 0 or w>20 and 1
     or w>9 and 2 or 3])
    tline(x1,y,x2,y,f*2,(y+t*30)/8,2/w,0)
   end
  end
 end
 pal(idt)
end}

-->8
-- 11 fire
fw,fh=64,50
fbuf,fmask={},{}

fx_fire={name="fire",cc=15,
init=function()
 for i=0,fw*(fh+2) do fbuf[i]=0 end
 cls()
 print("\^w\^tfire!",0,0,7)
 fmask={}
 for y=0,11 do
  for x=0,47 do
   if (pget(x,y)==7) add(fmask,(y+22)*fw+x+12)
  end
 end
 pal({[0]=0,128,130,136,136,8,8,137,
  137,9,9,10,10,135,7,7},1)
end,
draw=function(t)
 local f=fbuf
 local b=fh*fw
 for x=0,fw-1 do
  local v=rnd()<.55 and 15 or 2
  f[b+x]=v f[b+fw+x]=v
 end
 if t%4<2.5 then
  for i in all(fmask) do f[i]=12+rnd(3) end
 end
 -- each cell = average of the
 -- cells below it, decayed
 for y=0,fh-1 do
  local r=y*fw
  for x=1,fw-2 do
   local i=r+x+fw
   f[r+x]=(f[i-1]+f[i]+f[i+1]+f[i+fw])*.238
  end
 end
 for y=0,fh-1 do
  local r=y*fw
  for x=0,fw-1,2 do
   poke(r+x\2,flr(f[r+x])|(flr(f[r+x+1])<<4))
  end
 end
 cls()
 sspr(0,0,fw,fh,0,128-fh*2,128,fh*2)
end}

-->8
-- 12 voxel landscape
hm,cm,cmf,yb={},{},{},{}
fog={[0]=0,1,2,1,2,1,13,6,2,4,9,3,13,5,8,13}
skyc={1,1,1,2,2,2,13,13,14,14,15}

fx_voxel={name="voxel landscape",
init=function()
 for y=0,63 do
  for x=0,63 do
   local h=12+8*sin(x/64+.25*sin(y/64))
    +6*cos(y/32+x/64)+3*sin((3*x+y)/64)
    +2*cos((x-2*y)*3/64)
   hm[y*64+x]=max(h,8)
  end
 end
 for y=0,63 do
  for x=0,63 do
   local i=y*64+x
   local h=hm[i]
   local s=h-hm[y*64+(x+1)%64]
   local b=h<=8 and {12,12,12}
    or h<10.5 and {15,15,9}
    or h<17 and {11,11,3}
    or h<23 and {3,3,1}
    or h<27 and {6,5,5} or {7,7,6}
   local c=s>.8 and b[1] or s<-.8 and b[3] or b[2]
   cm[i]=c cmf[i]=fog[c]
  end
 end
 vx,vy,vh=0,0,30
end,
draw=function(t)
 for y=0,65 do
  rectfill(0,y,127,y,skyc[y\6+1])
 end
 local a=t*.025
 local sa,ca=sin(a),cos(a)
 vx+=ca*.5 vy+=sa*.5
 local gh=hm[(flr(vy)&63)*64+(flr(vx)&63)]
 vh+=(gh+14-vh)*.1
 for i=0,63 do yb[i]=128 end
 -- front-to-back ray march
 -- with a y-buffer per column
 local z,dz=1.5,.5
 while z<56 do
  local lx=vx+ca*z+sa*z
  local ly=vy+sa*z-ca*z
  local dx,dy=-sa*z/32,ca*z/32
  local iz=60/z
  local far=z>38
  for i=0,63 do
   local k=(flr(ly)&63)*64+(flr(lx)&63)
   local hs=(vh-hm[k])*iz+44
   local yy=yb[i]
   if hs<yy then
    rectfill(i*2,hs,i*2+1,yy-1,far and cmf[k] or cm[k])
    yb[i]=hs
   end
   lx+=dx ly+=dy
  end
  z+=dz dz+=.07
 end
end}

-->8
-- 13 credits

-- *** add your names here ***
-- type them in lowercase: in
-- the pico-8 font lowercase
-- shows as normal capitals
thanks={
 "produt1ve",
 "oathorse",
 "angry0wl",
 "sync#cruncher",
 "chax",
 "a$$"
}
shouts={
 "LSD",
 "flt",
 "revision",
 "pouet",
 "n1h1l1st1c",
 "originals",
 "new originals",
}

cg1={7,7,7,7,7,6,6,6,6,6,13,13}
cg2={12,12,12,12,12,12,12,13,13,13,13,13}

function joinlist(t)
 local s=""
 for i=1,#t do
  s..=t[i]
  if (i<#t) s..="  *  "
 end
 return "                  "..s.."                  "
end

fx_credits={name="",
init=function()
 tmsg=joinlist(thanks)
 smsg=joinlist(shouts)
 cx1,cx2=0,0
end,
draw=function(t)
 cls()
 strip(tmsg,cx1,0,cg1)
 strip(smsg,cx2,16,cg2)
 memcpy(0,0x6000,2048)
 cx1+=1 cx2+=1
 if (cx1>=#tmsg*8) cx1=0
 if (cx2>=#smsg*8) cx2=0
 cls()
 -- calm background
 for y=0,127,8 do
  local yy=(y+t*6)%128
  line(0,yy,127,yy,1)
 end
 for i=1,40 do
  pset((i*37+t*(4+i%3*3))%128,(i*53)%128,
   i%4==0 and 13 or 5)
 end
 print("thanks to",46,14,6)
 print("shout outs",44,72,6)
 -- two gentle sine scrollers
 for pass=0,1 do
  if (pass==0) pal(shadow)
  for x=0,127 do
   local y1=28+sin(x/220+t*.2)*4
   local y2=86+sin(x/220-t*.17)*4
   tline(x+1-pass,y1+1-pass,x+1-pass,y1+12-pass,x/8,0,0,.125)
   tline(x+1-pass,y2+1-pass,x+1-pass,y2+12-pass,x/8,2,0,.125)
  end
  pal(idt)
 end
 print("oldskool twelve - pico-8",16,116,5)
end}
-->8
-- main + music sync
-- song: pattern 0 = intro
-- then 3 patterns per effect:
--  a=drop b=groove c=transition
-- pattern 37 = credits loop
fxs={[0]=fx_title,
 fx_scroll,fx_raster,fx_stars,
 fx_cube,fx_plasma,fx_roto,fx_bobs,
 fx_wobble,fx_tunnel,fx_twist,
 fx_fire,fx_voxel,fx_credits}
pat_len=111.6 -- frames per pattern
cur,fr=-1,0
lastp,pf=-2,0
showcpu=false
maxcpu=0
base={}
tlog="oldskool_test.txt"
fdump={}

-- fades: one step whiter or
-- darker per level (0-5)
lt={[0]=5,13,14,11,9,6,7,7,14,10,7,7,6,6,15,7}
ltx={[0]=133,1,2,3,4,5,6,7,8,9,11,3,12,13,14,15}
dkx={[0]=0,0,1,1,2,1,5,9,2,4,3,3,1,1,2,4}

function fadec(c,k,blk)
 if (k>=5) return blk and 0 or 7
 for i=1,k do
  if blk then
   c=c>=128 and dkx[c-128] or dk[c]
  else
   c=c>=128 and ltx[c-128] or lt[c]
  end
 end
 return c
end

function fxfor(p)
 if (p<=0) return 0
 if (p>=37) return 13
 return (p-1)\3+1
end

function patfor(n)
 if (n<=0) return 0
 if (n>=13) return 37
 return 1+(n-1)*3
end

-- transition index playing in
-- pattern p (nil = not one)
function trof(p)
 if (p==0) return 0
 if (p>=1 and p<=36 and (p-1)%3==2) return (p-1)\3+1
end

function step()
 local s=stat(50)
 if (s==nil or s<0) s=flr(pf*32/pat_len)
 return s
end

-->8
-- sfx note rewriting
-- a note is 16 bits: pitch 0-5
-- wave 6-8, vol 9-11, fx 12-14
-- a pristine copy of all sfx
-- lives at 0x8000; it's put back
-- on every pattern change, then
-- the transition script edits
-- the notes it wants changed
sfxbak=0x8000

function na(n,i) return 0x3200+n*68+i*2 end
function nrd(n,i)
 local v=peek2(na(n,i))
 return {v&63,(v>>6)&7,(v>>9)&7,(v>>12)&7}
end
function nwr(n,i,t)
 poke2(na(n,i),flr(mid(0,t[1],63))
  |(t[2]<<6)|(flr(mid(0,t[3],7))<<9)|(t[4]<<12))
end
function tmap(ids,a,b,f)
 for n in all(ids) do
  for i=a,b do
   local t=nrd(n,i) f(t,i) nwr(n,i,t)
  end
 end
end
function lerp(a,b,i,i0,i1)
 return a+(b-a)*(i-i0)/max(1,i1-i0)
end
-- silence
function tcut(ids,a,b)
 tmap(ids,a,b,function(t) t[3]=0 end)
end
-- volume ramp (multiplier)
function tvol(ids,a,b,v0,v1)
 tmap(ids,a,b,function(t,i)
  t[3]=flr(t[3]*lerp(v0,v1,i,a,b)+.5)
 end)
end
-- pitch ramp (semitones)
function tpit(ids,a,b,d0,d1)
 tmap(ids,a,b,function(t,i)
  if (t[3]>0) t[1]+=flr(lerp(d0,d1,i,a,b)+.5)
 end)
end
-- beat repeat: loop a slice,
-- +dp semitones per repeat
function trep(ids,src,len,a,b,dp)
 for n in all(ids) do
  local sl={}
  for k=0,len-1 do sl[k]=nrd(n,src+k) end
  for i=a,b do
   local o=sl[(i-a)%len]
   local t={o[1],o[2],o[3],o[4]}
   if (t[3]>0) t[1]+=(i-a)\len*(dp or 0)
   nwr(n,i,t)
  end
 end
end
-- tape stop: half speed
function tslow(ids,a,b)
 for n in all(ids) do
  local o={}
  for i=a,b do o[i]=nrd(n,i) end
  for i=a,b do nwr(n,i,o[a+(i-a)\2]) end
 end
end
-- trance gate: keep `on` of
-- every `per` steps
function tgate(ids,a,b,on,per)
 tmap(ids,a,b,function(t,i)
  if ((i-a)%per>=on) t[3]=0
 end)
end
-- write a note, volume ramp
function tnote(ids,a,b,p,w,v0,v1,fx)
 tmap(ids,a,b,function(t,i)
  t[1],t[2],t[4]=p,w,fx or 0
  t[3]=flr(lerp(v0,v1,i,a,b)+.5)
 end)
end

-- sfx ids (see build_music.py)
function kk(e) return e<=3 and 0 or min(3,(e-1)\3) end
function pb(e) return 5+2*min(5,(e-1)\2) end
function bs(e) return 15+e end
function ld(e) return 27+e end
roll=53

-->8
-- transitions, one per effect
-- w: fade via white (else black)
-- fs/fe: fade start/end step
-- filt: 1 open / -1 close the
--  low-pass across the pattern
-- hold: steps of full blackout
tr={
-- 0 intro: in from silence
[0]={w=false,fs=22,fe=28,fx=function()
 tvol({60},0,15,0,1) tcut({60},28,31)
end},
-- 1 glide down + fade away
{w=true,fs=12,fe=32,filt=-1,fx=function()
 tvol({bs(1)},12,31,1,0)
 tvol({ld(1),60},16,31,1,.3)
end},
-- 2 drop out, swell back in
-- from silence, short gap
{w=false,fs=20,fe=28,fx=function()
 local i={bs(2),ld(2)}
 tcut(i,1,11) tvol(i,12,27,0,1)
 tcut({0},1,15)
 tcut({0,bs(2),ld(2)},28,31)
end},
-- 3 beat-repeat stutter that
-- gets faster: 4,2,1 steps
{w=true,fs=24,fe=32,fx=function()
 local i={kk(3),pb(3),bs(3),ld(3)}
 trep(i,16,4,16,23) trep(i,24,2,24,27)
 trep({pb(3),bs(3),ld(3)},28,1,28,31)
 tnote({kk(3)},28,31,36,0,5,7,3)
end},
-- 4 breakdown: drums out, snare
-- roll + riser, filter opens
{w=false,fs=20,fe=28,filt=1,fx=function()
 tvol({bs(4)},0,15,.5,.5)
 tcut({bs(4),ld(4)},28,31)
end},
-- 5 tape stop
{w=true,fs=16,fe=31,fx=function()
 local i={kk(5),pb(5),bs(5),ld(5)}
 tslow(i,16,31)
 tpit(i,16,31,0,-18)
 tvol(i,22,31,1,0)
end},
-- 6 kick roll + long riser,
-- hats speed up, filter opens
{w=false,fs=22,fe=30,filt=1,fx=function()
 tnote({pb(6)},16,29,56,6,1,3,5)
 tcut({bs(6),pb(6)},30,31)
end},
-- 7 trance gate + downlifter
{w=true,fs=20,fe=28,fx=function()
 local i={bs(7),ld(7)}
 tgate(i,8,15,1,2) tgate(i,16,27,1,4)
 tcut({kk(7)},24,31) tcut(i,28,31)
end},
-- 8 fake drop: total silence
-- mid-bar, then roll + kicks
{w=false,fs=22,fe=30,hold={12,19},fx=function()
 local i={kk(8),pb(8),bs(8),ld(8)}
 tcut(i,12,19)
 tnote({pb(8)},20,27,29,6,2,5,0)
 tnote({kk(8)},28,31,36,0,6,7,3)
 tcut({ld(8)},28,31)
end},
-- 9 lead stutter rising in
-- pitch + bass climb
{w=true,fs=20,fe=28,fx=function()
 trep({ld(9)},16,4,16,31,2)
 tpit({bs(9)},16,27,0,11)
 tcut({kk(9),bs(9),ld(9)},28,31)
end},
-- 10 cut to silence, everything
-- swells back in
{w=false,fs=20,fe=28,fx=function()
 local i={bs(10),ld(10),roll}
 tcut(i,1,7) tvol(i,8,27,0,1)
 tcut({bs(10),ld(10)},28,31)
end},
-- 11 the big one: kick roll,
-- snare roll to 16ths at full
-- volume, bass climbs an octave
{w=true,fs=18,fe=28,filt=1,fx=function()
 tpit({bs(11)},16,27,0,12)
 tvol({roll},16,27,1.2,1.4)
 trep({roll},24,1,24,27)
 tcut({bs(11)},28,31)
end},
-- 12 sweep out to silence
{w=false,fs=8,fe=31,filt=-1,fx=function()
 local i={pb(12),bs(12),ld(12)}
 tvol(i,8,31,1,0)
 tpit({bs(12),ld(12)},16,31,0,-12)
end},
}

function start(n)
 if (autotest and cur>=0) printh("cpu "..cur.." "..maxcpu,tlog)
 cur,fr,maxcpu=n,0,0
 pal() palt() clip() camera() fillp()
 mask(16,16)
 cls()
 local f=fxs[n]
 if (f.init) f.init()
 cls()
 -- remember the effect's own
 -- screen palette to fade from
 for i=0,15 do base[i]=peek(0x5f10+i) end
end

function _init()
 -- let tline draw tile 0
 poke(0x5f36,0x8)
 -- identity map: map tiles
 -- 0-15 x 0-15 show the whole
 -- sprite sheet, so tline can
 -- treat it as one 128x128
 -- texture
 for j=0,15 do
  for i=0,15 do mset(i,j,j*16+i) end
 end
 if autotest then printh("start",tlog,true) extcmd("audio_rec") end
 memcpy(sfxbak,0x3200,0x1100)
 tr[0].fx()
 music(0)
end

function _update()
 local p=stat(54)
 if p!=lastp then
  lastp,pf=p,0
  -- new pattern: restore sfx,
  -- then apply its transition
  memcpy(0x3200,sfxbak,0x1100)
  local t=trof(p)
  if (t) tr[t].fx()
 else
  pf+=1
 end
 local n=fxfor(p)
 if n!=cur then start(n) else fr+=1 end
 sweep()
 if btnp(1) then music(patfor(cur+1))
 elseif btnp(0) then music(patfor(cur-1)) end
 if (btnp(4)) showcpu=not showcpu
end

-- filter sweeps: poke the low-
-- pass ("dampen", 0-2) level of
-- the playing segment's sfx in
-- time with the beat. sfx byte
-- 64 = flags + dampen*72
function setdamp(id,l)
 local a=0x3200+id*68+64
 poke(a,peek(a)%72+l*72)
end

function sweep()
 local p=stat(54)
 if (p<0 or p>=37) return
 local s=step()
 local b=s\4 -- beat 0-7
 local open=2-min(2,b\3)
 local t=trof(p)
 if t then
  local d=tr[t]
  if d.filt and t>0 then
   local l=d.filt>0 and open or 2-open
   setdamp(bs(t),l) setdamp(ld(t),max(1,l))
  end
  return
 end
 local e=(p-1)\3+1
 -- early segments never open
 -- fully: keeps them mellow
 local lo=e<=2 and 1 or 0
 if (p-1)%3==0 then
  -- drop: lead filter opens
  setdamp(ld(e),max(1,open))
  setdamp(bs(e),max(lo,1))
 else
  -- groove: wah lfo on bass,
  -- twice as fast later on
  local q=(e>=9 and s\2 or b)%4
  setdamp(bs(e),max(lo,({0,1,2,1})[q+1]))
  setdamp(ld(e),max(1,lo))
 end
end

-- fade level 0-5, and whether
-- it goes to black (or white)
function fadestate()
 local p=stat(54)
 if (p<0) return 5,true
 local s=step()
 if (p==0 and pf<15) return 5-pf/3,true
 local t=trof(p)
 if t then
  local d=tr[t]
  if (d.hold and s>=d.hold[1] and s<=d.hold[2]) return 5,not d.w
  if (s>=d.fs) return min(5,(s-d.fs)*5/(d.fe-d.fs)),not d.w
  return 0,false
 end
 -- just after a drop: fade in
 -- from the last transition's
 -- colour
 if pf<12 and (p>=37 or (p-1)%3==0) then
  local prev=p>=37 and 12 or (p-1)\3
  return 5-pf*5/12,not tr[prev].w
 end
 return 0,false
end

function caption(f)
 local s=cur.."/12 "..f.name
 rectfill(0,121,#s*4+2,127,0)
 print(s,2,122,f.cc or 7)
end

function _draw()
 local f=fxs[cur]
 f.draw(fr/30)
 pal(idt) palt() clip() camera() fillp()
 if (cur>=1 and cur<=12) caption(f)
 local c=stat(1)
 if showcpu then
  rectfill(100,0,127,6,0)
  print(sub(tostr(c),1,5),102,1,f.cc or 7)
 end
 local w,blk=fadestate()
 local k=flr(w)
 for i=0,15 do pal(i,fadec(base[i],k,blk),1) end
 if (autotest) test_hook(f,c,k,blk)
end

function dump(name)
 printh("fx "..name,tlog)
 local p="pal"
 for i=0,15 do p..=" "..peek(0x5f10+i) end
 printh(p,tlog)
 local hx="0123456789abcdef"
 for y=0,127 do
  local s=""
  for x=0,127 do
   local v=pget(x,y)+1
   s..=sub(hx,v,v)
  end
  printh(s,tlog)
 end
end

function test_hook(f,c,k,blk)
 if (fr>=5) maxcpu=max(maxcpu,c)
 local p,s=stat(54),stat(50)
 if (pf==0) printh("pat "..p.." step "..s.." fx "..cur.." time "..time(),tlog)
 if (p>=1 and p<=36 and (p-1)%3==1 and pf==30) dump(cur.." "..f.name)
 if (p==0 and pf==40) dump("title")
 for q in all({{9,26},{24,15},{12,24}}) do
  if p==q[1] and s==q[2] and not fdump[p] then
   fdump[p]=true
   dump("fade p"..p.." k="..k..(blk and " black" or " white"))
  end
 end
 if p==37 and pf==90 then
  dump("credits") extcmd("audio_end") printh("done",tlog)
 end
end
__label__
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
22222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222
88888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888
eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee
77777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777
eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee
88888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888888
22222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222222
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00007777777700007770000000000007777777700000000000777777770000777700007777000000077777777000000007777777700007770000000000000000
11117777777711117771111111111117777777711111111111777777771111777711117777111111177777777111111117777777711117771111111111111111
222aaaaaaaa2222aaa222222222222aaaaaaaa22222222222aaaaaaaa2222aaaa2222aaaa2222222aaaaaaaa22222222aaaaaaaa2222aaa22222222222222222
dddaaaaaaaa111daaa111dddddddddaaaaaaaa111ddddddddaaaaaaaa111daaaa111daaaa111ddddaaaaaaaa111dddddaaaaaaaa111daaa111dddddddddddddd
aaaeee1aaaa111eaaa111eeeeeeeeeaaaa1111aaaaeeeeaaaeee11111111eaaaa111eaaaa111eaaaeee1aaaa111eaaaaeee1aaaa111eaaa111eeeeeeeeeeeeee
aaafff1aaaa111faaa111fffffffffaaaa1111aaaaffffaaafff11111111faaaa111faaaa111faaafff1aaaa111faaaafff1aaaa111faaa111ffffffffffffff
99997771999911179991117777777779999111199997777999777111111117999911179999111799977719999111799997771999911179991117777777777777
999111f9999111f999111fffffffff9999111f9999111f999111fffffffff9999111f9999111f999111f9999111f9999111f9999111f999111ffffffffffffff
999111e9999111e999111eeeeeeeee9999111e9999111e99999999999eeee99999999eee1111e999111e9999111e9999111e9999111e999111eeeeeeeeeeeeee
999111d9999111d999111ddddddddd9999111d9999111d99999999999dddd99999999ddd1111d999111d9999111d9999111d9999111d999111dddddddddddddd
88811108888111088811100000000088881110888811108888888888800008888888800011110888111088881110888811108888111088811100000000000000
88811108888111088811100000000088881110888811108888888888811108888888811100000888111088881110888811108888111088811100000000000000
88811108888111088811100000000088881110888811100001111888811108888111188880000888111088881110888811108888111088811100000000000000
88811118888111188811111111111188881111888811111111111888811118888111188881111888111188881111888811118888111188811111111111111111
222111d2222111d222111ddddddddd2222111d2222111dddd11112222111d222211112222dddd222111d2222111d2222111d2222111d222111dddddddddddddd
222111c2222111c222111ccccccccc2222111c2222111cccccccc2222111c2222111c2222111c222111c2222111c2222111c2222111c222111cccccccccccccc
88888886661111688888888888666688888888888811168888888666111168888111688881116888888866611116888888886661111688888888888666666666
99999997771111799999999999777799999999999911179999999777111179999111799991117999999977711117999999997771111799999999999777777777
aaaaaaa66611116aaaaaaaaaaa6666aaaaaaaaaaaa1116aaaaaaa66611116aaaa1116aaaa1116aaaaaaa66611116aaaaaaaa66611116aaaaaaaaaaa666666666
7777777111ccccc77777777777111c777777777777111c7777777111ccccc7777111c7777111c7777777111ccccc77777777111ccccc77777777777111cccccc
dd11111111dddddddd11111111111dddd111111111111dddd1111111dddddddd1111dddd1111dddd1111111dddddddd11111111dddddddd11111111111dddddd
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
00111111110000000011111111111000011111111111100001111111000000001111000011110000111111100000000111111110000000011111111111000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000077777777777700007777777777770000000077777777000000007777777700000000000000000000777777777777000000000000000000000
00000000000000077777777777700007777777777770000000077777777000000007777777700000000000000000000777777777777000000000000000000000
00000000000000066666666666600006666666666660000000066666666000000006666666600000000000000000000666666666666000000000000000000000
00000000000000066666666666611106666666666661110000066666666111000006666666611100000000000000000666666666666111000000000000000000
00000000000000066661111666611100001666611111110666600011111111066660001666611100000000000000000666611116666111000000000000000000
000000000000000cccc1111cccc11100001cccc11111110cccc000111111110cccc0001cccc11100000000000000000cccc1111cccc111000000000000000000
000000000000000cccc1111cccc11100001cccc11111110cccc000111111110cccc0001cccc11100000000000000000cccc1111cccc111000000000000000000
0000000000000000cccc1110cccc11100000cccc11100000cccc111000000000cccc1110cccc11100000000000000000cccc1110cccc11100000000000000000
0000000000000000cccccccccccc11100000cccc11100000cccc111000000000cccc1110cccc1110cccccccccccc0000cccccccccccc11100000000000000000
0000000000000000cccccccccccc11100000cccc11100000cccc111000000000cccc1110cccc1110cccccccccccc0000cccccccccccc11100000000000000000
0000000000000000dddddddddddd11100000dddd11100000dddd111000000000dddd1110dddd1110dddddddddddd0000dddddddddddd11100000000000000000
0000000000000000dddddddddddd11100000dddd11100000dddd111000000000dddd1110dddd1110dddddddddddd1110dddddddddddd11100000000000000000
0000000000000000dddd1111111111100000dddd11100000dddd111000000000dddd1110dddd11100001111111111110dddd1111dddd11100000000000000000
0000000000000000dddd1111111111100000dddd11100000dddd111000000000dddd1110dddd11100001111111111110dddd1111dddd11100000000000000000
22222222222222221111111111111112222211111112222211111112222222221111111211111112222111111111111211111111111111122222222222222222
44444444444444441111111444444444444411111114444411111114444444441111111411111114444444444444444411111114111111144444444444444444
9999999999999999dddd111999999999dddddddddddd99999991dddddddd9999dddddddd999111199999999999999999dddddddddddd11199999999999999999
aaaaaaaaaaaaaaaacccc111aaaaaaaaaccccccccccccaaaaaaa1ccccccccaaaaccccccccaaa1111aaaaaaaaaaaaaaaaacccccccccccc111aaaaaaaaaaaaaaaaa
77777777777777776666111777777777666666666666777777716666666677776666666677711117777777777777777766666666666611177777777777777777
aaaaaaaaaaaaaaaa7777111aaaaaaaaa777777777777111aaaaa77777777111a77777777111aaaaaaaaaaaaaaaaaaaaa777777777777111aaaaaaaaaaaaaaaaa
99999999999999999991111999999999999111111111111999999991111111199991111111199999999999999999999999911111111111199999999999999999
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
33333333333333333331111333333333333111111111111333333331111111133331111111133333333333333333333333311111111111133333333333333333
bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
77777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777777
aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa
bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb
33333333333333333333333333333333333333333333333333333333333333333333333333333333333333333333333333333333333333333333333333333333
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
11111111111111111000011111111111100000000000011111111000000001111000000001111111111111111111111110000000000001111111111111111111
11111111111111111100001111111111110000000000001111111100000000111100000000111111111111111111111111000000000000111111111111111111
11111111111111111110000111111111111000000000000111111110000000011110000000011111111111111111111111100000000000011111111111111111
11111111111111111111000011111111111100000000000011111111000000001111000000001111111111111111111111110000000000001111111111111111
11111111111111111cccc000111111111cccccccccccc00011111cccccccc0001cccccccc000111111111111111111111cccccccccccc0001111111111111111
1111111111111111dddd000111111111dddddddddddd11111110dddddddd1111dddddddd111000011111111111111111dddddddddddd00011111111111111111
11111111111111000000011111111111110000000111110000000111111111000000010000000111111111111111110000000100000001111111111111111111
11111111111111000000000000000111110000000111110000000111111111000000010000000111100000000000010000000000000001111111111111111111
11111111111111000000000000000111110000000111110000000111111111000000010000000111100000000000010000000000000001111111111111111111
11111111111111110000000000000001111100000001111100000001111111110000000100000001111000000000000100000000000000011111111111111111
11111111111111111000000000000000111110000000111110000000111111111000000010000000111100000000000010000000000000001111111111111111
11111111111111111111100000000000111111111000111111111000111111111111100011111000111100000000000011111000011110001111111111111111
11111111111111111111111111110001111111110001111111110001111111111111000111110001111111111111111111111111111100011111111111111111
11111111111111dddddddddddd00011111dddd00011111dddd000111111111dddd0001dddd0001dddddddddddd1111dddddddddddd0001111111111111111111
1111111111111dddddddddddd00011111dddd00011111dddd000111111111dddd0001dddd0001dddddddddddd1111dddddddddddd00011111111111111111111
11111111111111dddddddddddd00011111dddd00011111dddd000111111111dddd0001dddd0001dddddddddddd1111dddddddddddd0001111111111111111111
1111111111111111dddddddddddd00011111dddd00011111dddd000111111111dddd0001dddd0001dddddddddddd1111dddddddddddd00011111111111111111
111111111111111111dddd0000dddd00011110dddd00000001dddd111000000001dddd1110dddd00011111111111111111dddd0000dddd000111111111111111
111111111111111111dddd0000dddd00011110dddd00000001dddd111000000001dddd1110dddd00011111111111111111dddd0000dddd000111111111111111
1111111111111111dddddddddddd0001dddddddddddd00011111dddddddd00011111dddddddd00011111111111111111dddddddddddd00011111111111111111
11111111111111dddd0000dddd00011110dddd00000001dddd111000000001dddd1110dddd00011111111111111111dddd0000dddd0001111111111111111111
1111111111111dddd0000dddd00011110dddd00000001dddd111000000001dddd1110dddd00011111111111111111dddd0000dddd00011111111111111111111
11111111111111dddddddddddd0001dddddddddddd00011111dddddddd00011111dddddddd00011111111111111111dddddddddddd0001111111111111111111
1111111111111111cccccccccccc1111cccccccccccc11111111cccccccc11111111cccccccc11111111111111111111cccccccccccc11111111111111111111
11111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111111
11111000000001111111100000000000111100000000000011110000000111111110000111100001111000000011111111000000001111111100000000000111
11100000000111111110000000000011110000000000001111000000011111111000011110000111100000001111111100000000111111110000000000011111
00000000111111110000000000011110000000000001111000000011111111000011110000111100000001111111100000000111111110000000000011111111
00000001111111100000000000111100000000000011110000000111111110000111100001111000000011111111000000001111111100000000000111111111
00000000111111110000000000011110000000000001111000000011111111000011110000111100000001111111100000000111111110000000000011111111
cccccccc11100001ccccccccccc1111cccccccccccc0001ccccccc11100001cccc0001cccc0001ccccccc11100001cccccccc11100001ccccccccccc11111111
111cccccccc11100001ccccccccccc1111cccccccccccc0001ccccccc11100001cccc0001cccc0001ccccccc11100001cccccccc11100001ccccccccccc11111
111cccccccc11100001ccccccccccc1111cccccccccccc0001ccccccc11100001cccc0001cccc0001ccccccc11100001cccccccc11100001ccccccccccc11111
cccccccc11100001ccccccccccc1111cccccccccccc0001ccccccc11100001cccc0001cccc0001ccccccc11100001cccccccc11100001ccccccccccc11111111
ddddd11100001ddddddddddd1111dddddddddddd0001ddddddd11100001dddd0001dddd0001ddddddd11100001dddddddd11100001ddddddddddd11111111111
0001dddd0001ddd000111111111dddd0001dddd00011110000dddd0001dddd0000dddd1111ddd0001dddd0001dddd0001dddd0001ddd00011111111111111111
d0001dddd0001ddd000111111111dddd0001dddd00011110000dddd0001dddd0000dddd1111ddd0001dddd0001dddd0001dddd0001ddd0001111111111111111
dddd0001dddd0001ddd000111111111dddd0001dddd0001ddddddddddd0001dddddddd00011111ddd0001dddd0001dddd0001dddd0001ddd0001111111111111
111dddd0001dddd0001ddd000111111111dddd0001dddd0001ddddddddddd0001dddddddd00011111ddd0001dddd0001dddd0001dddd0001ddd0001111111111
111dddd0001dddd0001ddd000111111111dddd0001dddd0001ddddddddddd0001dddddddd00011111ddd0001dddd0001dddd0001dddd0001ddd0001111111111
dddd0001dddd0001ddd000111111111dddd0001dddd0001ddddddddddd0001dddddddd00011111ddd0001dddd0001dddd0001dddd0001ddd0001111111111111
c0001cccc0001ccc000111111111cccc0001cccc0001ccccccccccc1111cccccccc11100001ccc0001cccc0001cccc0001cccc0001ccc0001111111111111111
001cccc0001ccc000111111111cccc0001cccc0001ccc000111111111cccc0001cccc0001ccc0001cccc0001cccc0001cccc0001ccc000111111111111111111
c1110cccc0001ccc000111111111cccc0000cccc1111ccc111000000001cccc0001cccc0001ccc1110cccc0001cccc1110cccc0001ccc0001111111111111111
1cccc1110cccc0001ccc000111111111cccc0000cccc1111ccc111000000001cccc0001cccc0001ccc1110cccc0001cccc1110cccc0001ccc000111111111111
1111cccc1110cccc0001ccc000111111111cccc0000cccc1111ccc111000000001cccc0001cccc0001ccc1110cccc0001cccc1110cccc0001ccc000111111111
1111cccc1110cccc0001ccc000111111111cccc0000cccc1111ccc111000000001cccc0001cccc0001ccc1110cccc0001cccc1110cccc0001ccc000111111111
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
00000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__sfx__
000e00002404300000000000000024043000000000000000240430000000000000002404300000000000000024043000000000000000240430000000000000002404300000000000000024043000000000000000
000e00002405300000000000000024053000000000000000240530000000000000002405300000000000000024053000000000000000240530000000000000002405300000000000000024053000000000000000
000e00002406300000000000000024063000000000000000240630000000000000002406300000240530000024063000000000000000240630000000000000002406300000000000000024063000002405300000
000e00002406300000000000000024063000000000000000240630000000000000002406300000240530000024063000000000000000240630000000000000002406300000000002404324063000002405300000
780e00000000000000386150000000000000003861500000000000000038615000000000000000386150000000000000003861500000000000000038615000000000000000386150000000000000003861500000
780e00000000000000386150000000000000003861500000000000000038615000000000000000386150000000000000003861500000000000000038615000000000000000386150000000000000003861500000
780e00002c6302c6202c6102c61524625000003861500000000000000038615000002462500000386150000000000000003861500000246250000038615000000000000000386150000024625000003861500000
780e00000000000000386150000024625000003861500000000000000038615000002462500000386150000000000000003861500000246250000038615000000000000000386150000024625000003861500000
780e00002c6302c6202c6102c6151f6401b6301963000000000003c615386253c6151f6401b6301963000000000003c615386253c6151f6401b6301963000000000003c615386253c6151f6401b6301963000000
780e0000000003c615386253c6151f6401b6301963000000000003c615386253c6151f6401b6301963000000000003c615386253c6151f6401b6301963000000000003c615386253c6151f6401b6301963000000
780e00002c6402c6302c6202c6151f6401b6301963000000000003c615386253c6151f6401b6301963000000000003c615386253c6151f6401b6301963000000000003c615386253c6151f6401b6301963000000
780e0000000003c615386253c6151f6401b6301963000000000003c615386253c6151f6401b6301963000000000003c615386253c6151f6401b6301963000000000003c615386253c6151f6401b6301963000000
780e00002c6402c6302c6202c6151f6501b6401964000000000003c61538625300231f6501b6401964000000000003c615386253c6151f6501b6401964000000000003c61538625300231f6501b6401964000000
780e0000000003c615386253c6151f6501b6401964000000000003c61538625300231f6501b6401964000000000003c615386253c6151f6501b6401964000000000003c61538625300231f6501b6401964000000
780e00002c6502c6402c6302c6251f6501b6401964000000000003c61538625300231f6501b6401964018623000003c615386253c6151f6501b6401964000000000003c61538625300231f6501b6401964000000
780e0000000003c615386253c6151f6501b6401964000000000003c61538625300231f6501b6401964018623000003c615386253c6151f6501b6401964000000000003c61538625300231f6501b6401964000000
c00e00001c0201c0201c0201c0201c0201c0201c0201c0201c0201c0201c0201c0201c0201c0201c0201c02018020180201802018020180201802018020180201802018020180201802018020180201802018020
c00e000000000000001c0300000000000000001c0300000000000000001c0300000000000000001c0300000000000000001a0300000000000000001a0300000000000000001a0300000000000000001a03000000
480e000000000000001c1401c13000000000001c1401c130000000000018140181300000000000181401813000000000001f1401f13000000000001f1401f13000000000001a1401a13000000000001a1401a130
480e0000000001c2401c2401c230000001c2401c2401c230000001c2401c2401c230000001c2401c2401c230000001a2401a2401a230000001a2401a2401a230000001a2401a2401a230000001a2401a2401a230
480e0000000001c240282401c230000001c240282401c230000001c240282401c230000001c240282401c230000001f2402b2401f230000001f2402b2401f230000001a240262401a230000001a240262401a230
500e00000000018350243501f3510000018350243501f3510000018350243501f3510000018350243501f351000001a3502635021351000001a3502635021351000001a3502635021351000001a3502635021351
500e000000000282302325123230000001f2502823123230000002b230262302b2510000023250232301f25000000262501e2301e251212301a2301e2501a230000001823018250242300000018251242501c250
500e000000000282511c2301c23000000282501c2301c25000000282301c2312323000000232301c2301c23028230212502823028251000002d2502825021250000002b2302623026250000002b2502325126250
500e0000000001f3311c3311f330000001f330233501f33100000243501f3301833100000243511c3311835000000263311f3512b350000002b3512b331233500000026350263311a35000000213301e3501e331
500e00000000021250242502d2312d2502823028230212502b231262312b2501f2312b250262302b2311f2510000023231282311f250000001c2301f2311c250262301a2501e23026250000001a2502123026230
500e000000000282311f2501c250000001c250232511c2511c250232511f2501c251000001f2511c2302825100000242301f23024231000001c23018250242511e2501a2302623026230000001e2312625021231
500e0000282301c230232502823100000282502823128251000001f2311f2512325000000232512b25026251000002d2512425021231000002d2512d2302d2500000026230212501a25121230262501e2501a230
c00e00002f0202f0202f0202f0202f0202f0202f0202f0202f0202f0102f0102f0100000000000000000000034020340203402034020340203402034020340203402034010340103401000000000000000000000
c00e0000280302802000000280102f0302f020000002f0102b0302b020000002b0102f0302f020000002f01032030320200000032010390303902000000390103603036020000003601039030390200000039010
780e000034530345102f5302f510285302851028530285103c5303c5103c5303c5103c5303c5103753037510375303751032530325102b5302b5102b5302b5103e5303e5103e5303e5103e5303e5103953039510
600e00002833500000000002833500000000002f335000002b33500000000002833500000000002f3350000032335000000000032335000000000039335000003633500000000003233500000000003933500000
600e000000000000002b4350000000000000002b43534425000000000028435000000000000000284353442500000000002f4350000000000000003243537425000000000039435000000000000000394353e425
480e00003043034430374300000037430344303043000000374303c43037430000003043034430374300000039430364303243000000394303e43039430000003243036430394300000039430364303243000000
500e00002844000000000003444000000000002f4402b4410000000000324400000032440000002f440000003244000000000003e440000000000039440364410000000000374400000037440000003444000000
500e000028740000003474028740000000000034740000002874000000347402f7400000000000287400000030740000003c7403074000000000003c740000002f740000003b7403b74000000000003774000000
480e0000283402b3202d3202f3402f3200000000000343203634034340000003f34034340303203f3403f321000002f3402b3402b3413734130321000002b3203234000000323213e3213e3403f3203f3203e340
500e00002d44034420304203944034420304202d440344202f42037440324202f4202b440324202f420374402f4202b420284402f4202b420344402f4202b4203244039420364203e44039420364203244039420
680e00003414000000000003414000000000002f14000000281202b1202f1202b120281202b1202f1202b1203c14000000000003c14000000000003714000000371203b1203e1203b120371203b1203e1203b120
680e0000281402f12034120281202f14034120281202f1223f140371203e1203f120371403e1203f1203712234140391202d12034120391402d12034120391223e1403f1203f1203e1203f1403f1203e1203f122
300e00001c0011c0011d0011e0011f00120001210012201123011240112401125011260112701128021290212a0212b0212c0212c0212d0212e0312f031300313103132031330313404100000000000000000000
300e00003403133021320213102130021300212f0212e0212d0212d0212c0212b0112a011290112901128011270112601126011250112401123001220012200121001200011f0011f0011e0011d0011c0011c001
300e000000000000000000000000000000000000000000002e6002e6002e6002e6002e6002e6102e6102e6102e6102e6102e6202e6202e6202e6202e6202e6302e6302e6302e6302e64000000000000000000000
001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
180e000010611116111261114611156111661118611196111a6111c6211d6211e62120621216212262124621256212662128631296312a6312c6312d6312e6313063131631326313464100000000000000000000
001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
180e00001461115611166111761118611196111a6111b6111c6211d6211f6212062121621226212362124631256312663127631286312a6312b6312c6412d6412e6412f641306413164132641346510000000000
180e000032641306312f6312e6312c6312b6312a63129631276312663125621246212262121621206211f6211d6211c6211b6211a611186111761116611156111361112611116111061100000000000000000000
001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
180e00001c1021d1021e1021f10220102211022310224112251122611227112291122a1122b1122c1222d1222e1223012231122321223312234132361323713238132391323a1323c14200000000000000000000
180e00000c621287100e6212a710116212b710146212c710176212e7201a6312f7201d6313072020631327202363133720266413473029641367302c641377302f64138730326413a74000000000000000000000
300e00003464132631316312f6312e6312d6312b6312a631296212762126621256212362122621216211f6211e6111c6111b6111a611186111761116611146111360112601106010f6010e6010c6010b6010a601
600e00001a610000001a610000001b620000001c620000001c620000001d620000001e630000001e630000001f6301f6402064020640206402164021640216402265022650226502365000000000000000000000
000e00002405300000000000000024053000000000000000240530000000000000002405300000000000000024053000002405300000240530000024053000002406324063240632406324063240630000000000
001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
c01800001c0201c0201c0201c0201c0201c0201c0201c02018020180201802018020180201802018020180201f0201f0201f0201f0201f0201f0201f0201f0201a0201a0201a0201a0201a0201a0201a0201a020
78180000345203452237520375223b5203b5223752037522305203052234520345223752037522345203452237520375223b5203b5223e5203e5223b5203b5223252032522365203652239520395223652036522
301800003f0253f0150000000000000003b0253b015000000000000000000003e0253e01500000000000000039025390150000000000000003b0253b015000000000000000000003702537015000000000000000
c0180000146111461115611166111761118611196111a6111b6111c6111d6111e6111f611206112161122611146111461115611166111761118611196111a6111b6111c6111d6111e6111f611206112161122611
c00e000028520285222b5202b5222f5202f5222b5202b52228520285222b5202b5222f5202f5222b5202b52230520305223452034522375203752234520345223052030522345203452237520375223452034522
c00e000028520285222b5202b5222f5202f5222b5202b52228520285222b5202b5222f5202f5222b5202b52232520325223652036522395203952236520365223252032522365203652239520395223652036522
001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
001000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000000
__music__
00 283c4040
00 3c40101c
00 3c40101c
00 293c101c
00 003d111d
00 003d111d
00 2a00111d
00 0006121e
00 0007121e
00 0007121e
00 0106131f
00 0107131f
00 2c35131f
00 01081420
00 01091420
00 01091420
00 01081521
00 01091521
00 362e1509
00 020a1622
00 020b1622
00 022f1622
00 020a1723
00 020b1723
00 020b1723
00 020c1824
00 020d1824
00 02351824
00 030c1925
00 030d1925
00 32351925
00 030e1a26
00 030f1a26
00 36351a33
00 030e1b27
00 030f1b27
00 340f1b27
03 38393a3b


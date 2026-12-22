"""Run from game/ after godot --headless -s ../release-tools/riverbend/layout.gd.
Rasterize the navigation survey at half-metre resolution. Requires Pillow and NumPy.
"""
from PIL import Image,ImageDraw,ImageFilter
import numpy as np, random, math, json
rng=random.Random(520)
np_rng=np.random.default_rng(520)
roads,links,river,belt,rail,bridge,lots,trees,towers=json.load(open('/tmp/riverbend.json'))
S=4096
K=S/2000
def xy(x,z):return round((x+1000)*K),round((z+1000)*K)
def col(c):return '#'+c
def rect(x,z,w,h,c):
 d.rectangle((xy(x-w/2,z-h/2),xy(x+w/2,z+h/2)),col(c))
def oval(x,z,w,h,c):
 d.ellipse((xy(x-w/2,z-h/2),xy(x+w/2,z+h/2)),col(c))
def poly(points,c):d.polygon([xy(*p) for p in points],col(c))
def path(r,w,c):
 d.line([xy(*p) for p in r],col(c),max(1,round(K*w)),joint='curve')
def along(r,spacing,offset=0):
 remain=0
 for (x,y),(u,v) in zip(r,r[1:]):
  length=math.hypot(u-x,v-y)
  if not length:continue
  a,b=(u-x)/length,(v-y)/length
  while remain<length:
   yield x+a*remain-b*offset,y+b*remain+a*offset,a,b
   remain+=spacing
  remain-=length
def stripe(r,offset,width,c):
 path([(x,y) for x,y,a,b in along(r,2,offset)],width,c)
def noise(n):
 arr=np_rng.normal(128,30,(n,n)).clip(0,255).astype('uint8')
 return (np.asarray(Image.fromarray(arr).resize((S,S),Image.Resampling.BICUBIC),dtype='float32')-128)/30
v=noise(8)*9+noise(32)*7+noise(90)*5+noise(287)*3
base=np.stack([115+v*1.45,122+v,77+v*.82],axis=2)
img=Image.fromarray(base.clip(0,255).astype('uint8'))
del v,base
d=ImageDraw.Draw(img)
# Orchards and rectangular fields broken by dirt tracks.
for sx,sz in [(596,-975),(395,616),(713,636),(-983,828)]:
 for j in range(3):
  for i in range(3):
   x,z=sx+i*126,sz+j*91
   c=rng.choice(['897e50','9b8657','6c7944','626e3d','a69a65'])
   poly([(x,z),(x+119,z+6),(x+110,z+89),(x-10,z+84)],c)
   for m in range(2,118,4):path([(x+m,z+5),(x+m-9,z+82)],.5,'797444')
   path([(x-14,z-2),(x+122,z+4)],2,'baa782')
# Limestone outcrops and successive quarry benches.
for x,z,r in [(-790,-829,193),(-952,-666,110),(853,410,112),(-234,525,48)]:
 for j in range(10):
  size=r*(1-j*.095)
  outline=[]
  for i in range(70):
   a=i*math.tau/70
   rad=size*(1+.09*math.sin(a*5)+.046*math.cos(a*7)+rng.uniform(-.04,.04))
   outline.append((x+math.cos(a)*rad,z+math.sin(a)*rad*.85))
  c=['877a68','b39d83','93816a','bfa98a','867969','aa9987','847565','9e8f79','7c7467','68675c'][j]
  if x==-234:c=['9a966c','516c54','3c594a','354e45'][min(j,3)]
  poly(outline,c)
for x,z,w,h in [(-80,-80,640,640),(512,-586,510,258),(-671,381,201,115),(718,-65,236,160)]:
 rect(x,z,w,h,'938f81')
for x,z,w,h,depth,t in lots:
 if not t:
  rect(x,z,w+9,depth+10,rng.choice(['85905c','788752','88865d','777e50','8b925f']))
  side=rng.choice([-1,1])
  rect(x,z+side*11,3.6,15,'b6af9e')
  rect(x,z-side*10,21,.6,'505538')
  rect(x-10,z,.5,20,'54583b')
 else:
  rect(x,z,w+18,depth+20,'b2ada0')
  rect(x,z,w+14,depth+16,'73726c')
  for i in range(-int(w/2),int(w/2),3):
   rect(x+i,z+depth/2+4,.39,5,'cec9b3')
   if rng.random()<.55:rect(x+i+1.5,z+depth/2+4,1.8,3.9,rng.choice(['48484b','bdbbb4','634c43','697680']))
for x,z,h in towers:
 rect(x,z,54,54,'b8b5a8')
 for i in range(-24,25,6):
  rect(x+i,z,.38,52,'938d80')
  rect(x,z+i,52,.38,'938d80')
 for a in (-1,1):
  for b in (-1,1):rect(x+a*20,z+b*19,7,10,'707649')
for x,z in [(-840,0),(840,0)]:
 rect(x,z,106,81,'938f7f')
 for i in range(-49,50,8):
  rect(x+i,z,.38,78,'807b6e')
  rect(x+i,z-29,.6,6,'ded4b5')
rect(-120,-120,72,152,'748650')
for x in [-148,-92]:rect(x,-120,3,139,'c5b99c')
for a in range(14):
 oval(-120,-120,45-a,92-a,'b2a587' if a<5 else '82915c')
# Service roads, uneven shoulders and sidewalks.
for i,r in enumerate(roads+links):
 (x,y),(u,v)=r[0],r[-1]
 main=i>=len(roads) or (x==u and x%240==0) or (y==v and y%240==0)
 w=10.5 if main else 7
 path(r,w+5.5,'a7a28f')
 path(r,w+2,'77766c')
 path(r,w+.85,'c4beac')
 path(r,w,'646562' if main else '797871')
 for side in [-1,1]:
  stripe(r,side*(w*.5-.55),.28,'bbb8a8')
  stripe(r,side*w*.23,1.45,'5d605d' if main else '71736d')
 if main:
  for a,b,dx,dy in along(r,10):path([(a,b),(a+dx*4,b+dy*4)],.37,'ded2a9')
for x,z in [(-560,80),(0,400),(240,-400),(480,240),(-480,0)]:
 for rad,c in [(36,'b0ac9d'),(32,'676765'),(18,'c8c1af'),(16,'768151')]:oval(x,z,rad,rad,c)
# Floodplain, gravel and shoals follow the same bends as the simulation.
for width,c in [(95,'697447'),(85,'ab9e7a'),(76,'687963'),(71,'3d6259'),(58,'2d4946'),(44,'2b4441')]:
 path(river,width,c)
 for a,b,dx,dy in along(river,2):
  k=rng.choice([-1,1])*(width*.46+rng.uniform(-2,1))
  oval(a-dy*k,b+dx*k,rng.uniform(1,9),rng.uniform(2,9),c)
for r,width in [(bridge,14),(belt,23)]:
 path(r,width+5,'9d998c')
 path(r,width+2,'555857')
 path(r,width,'70716c')
 for side in [-1,1]:
  stripe(r,(width/2-.8)*side,.42,'ebe6cd')
  if width>20:
   stripe(r,side*1.5,.42,'c7af75')
   for x,z,dx,dz in along(r,12,side*6):path([(x,z),(x+dx*5,z+dz*5)],.42,'d6d6c9')
 stripe(r,0,2 if width>20 else .5,'8a825e')
path(rail,16,'817569')
for offset in [-3,3]:
 for x,z,a,b in along(rail,1.6,offset):path([(x-b*1.85,z+a*1.85),(x+b*1.85,z-a*1.85)],.7,'514a41')
 for q in [-1,1]:stripe(rail,offset+q,.4,'aaa79d')
for x,z in [(698,-590),(388,-686)]:
 rect(x,z,166,106,'878379')
 for i in range(-75,80,6):rect(x+i,z,.32,100,'74736a')
# Base turnarounds, warehouse service aprons and parking.
for side in [-1,1]:
 for dz in [-1,1]:
  path([(840*side,80*dz),(920*side,80*dz),(945*side,53*dz),(945*side,0)],8,'73746e')
  for x in range(848,876,5):rect(x*side,dz*31,.5,8,'dbd6c1')
  for i in range(7):rect(side*(818+i*8),dz*38,7.8,3,'65645a')
for x,z in [(388,-628),(530,-691),(795,-93)]:
 rect(x,z,108,22,'817f72')
 for i in range(11):rect(x+i*9-46,z,.47,21,'c2b8a8')
for x,z in trees:oval(x,z,6,6,'485233')
# Soft contact shading remains visible without dynamic shadows.
shade=Image.new('L',img.size,0)
sd=ImageDraw.Draw(shade)
for x,z,w,h,depth,t in lots+[[x,z,22,h,22,1] for x,z,h in towers]:
 sd.rectangle([xy(x-w*.51-1,z-depth*.51-1),xy(x+w*.51+1,z+depth*.51+1)],106)
for x,z in trees:sd.ellipse([xy(x-4,z-3),xy(x+4,z+3)],94)
a=np.asarray(img,dtype='float32')
a*=1-np.asarray(shade.filter(ImageFilter.GaussianBlur(5)),dtype='float32')[:,:,None]/255
grain=noise(27)*4+noise(140)*4+noise(430)*4+noise(1300)*5+noise(S)*7
# Softer water than asphalt and exposed rock.
water=(a[:,:,2]>a[:,:,0]+7)
grain[water]*=.34
a+=grain[:,:,None]
img=Image.fromarray(a.clip(0,255).astype('uint8'))
img.save('riverbend.jpg',quality=87,subsampling=2)
d=ImageDraw.Draw(img)
for x,z,w,h,depth,t in lots+[[x,z,22,h,22,1] for x,z,h in towers]:
 rect(x+2,z+2,w+3,depth+3,'474c46')
 rect(x,z,w,depth,rng.choice(['8d7f73','b0aea5','aca399','c4c0b5']) if t else rng.choice(['825a49','72675b','c2baaf','636466']))
for x in [669,725]:
 for z in [-615,-565]:
  oval(x,z,44,44,'c1bdae')
  oval(x,z,39,39,'264851')
  path([(x-19,z+8),(x+19,z-8)],2,'97998b')
for j in range(4):oval(342+j*26,-686,22,22,'e7dece')
for i in range(5):oval(508+i*10,-691,7,7,'c8c8bc')
for x in [778,787,796,805]:
 for j in range(7):rect(x,-138+j*14,4,12,'ac633c' if j%2 else '596b7b')
oval(-616,568,116,154,'a6a297')
oval(-616,568,100,142,'925841')
oval(-616,568,80,122,'64863e')
for i in range(11):rect(-616,518+i*10,42,.87,'c9c9ac')
for x,z in trees:oval(x,z,9,9,rng.choice(['314830','435939','506539','293f2e']))
img.resize((1200,1200),Image.Resampling.LANCZOS).save('riverbend-chart.jpg',quality=91)

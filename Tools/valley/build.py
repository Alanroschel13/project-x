"""Author the Freixo island. Run with Python 3, NumPy, SciPy and Pillow.
World +Z is north. Ground, navigation, meshes and the atlas share the same plan.
"""
from pathlib import Path
from math import sin,cos,pi,atan2,hypot,sqrt
import numpy as np
from scipy.ndimage import gaussian_filter, distance_transform_edt, zoom
from scipy.interpolate import PchipInterpolator
from PIL import Image, ImageDraw
import struct,random,uuid
from collections import defaultdict
from functools import lru_cache

OUT=Path(__file__).resolve().parents[2]/'Unity/Assets/Resources'
rng=random.Random(2718)
U=rng.uniform
pick=rng.choice
sites=[
(0,0,'Freixo','No poço da praça, alguém gravou os nomes dos desaparecidos. O seu foi riscado com a ponta de uma lâmina.'),
(-99,9,'Bosque Rubro','Sob o freixo vermelho, você encontra uma fita do sino. O nó é o mesmo que sua mãe usava.'),
(-78,79,'Lago dos Espelhos','No reflexo do lago, a vila ainda está de pé. O sino toca oito vezes, uma por cada ponto da ilha.'),
(3,110,'Coroa de Gelo','A bússola no alto da torre não aponta para o norte. A agulha segue as vibrações do selo.'),
(94,73,'Arcos de Oren','As colunas trazem a marca do martelo de Oren. A sentinela guarda uma passagem antiga. Enfrentá-la é opcional.'),
(104,-16,'Moinhos de Âmbar','Os moleiros esconderam famílias inteiras nos celeiros. Entre os sacos de trigo há uma lista de barcos.'),
(23,-109,'Porto da Lua','Uma barqueira viu quatro velas negras. Uma quinta embarcação seguiu as outras, com crianças de Freixo a bordo.'),
(-73,-79,'Jardim das Lucernas','As lanternas acendem quando você passa. No pedestal, uma inscrição pede que se devolvam ao sino os nomes roubados.')]
def river(z): return 45+9*np.sin(z/19)+4*np.sin(z/9+.7)
bridges=[(int(round(river(z))),z) for z in (-66,0,68)]
A,B,C,D,E,F,G,H=[p[:2] for p in sites]
def cross(i):
    x,z=bridges[i]
    return [(x-12,z),(x,z),(x+12,z)]
routes=[
 [A,(-20,4),(-37,17),(-64,10),(-80,2),B],
 [B,(-115,28),(-102,50),(-100,65),C],
 [C,(-60,95),(-35,98),(-21,111),D],
 [C,(-77,58),(-69,34),(-49,24),(-37,17)],
 [A,(4,20),(-9,38),(-10,68),(1,89),D],
 [D,(19,95),(25,71),*cross(2),(74,75),E],
 [(-10,68),(5,60),(25,71)],
 [E,(106,55),(119,33),(106,12),F],
 [A,(19,-4),*cross(1),(80,-8),F],
 [(75,75),(82,42),(73,17),(80,-8)],
 [F,(93,-40),(82,-65),*cross(0)[::-1],(24,-85),G],
 [A,(2,-19),(18,-38),cross(0)[0]],
 [G,(-8,-106),(-25,-93),(-49,-95),H],
 [H,(-89,-57),(-83,-38),(-103,-15),B],
 [H,(-45,-60),(-38,-36),(-13,-16),A],
 [(-83,-38),(-62,-27),(-38,-36)], [(-45,-60),(-16,-61),cross(0)[0]]]
def curve(points):
    v=np.array(points)
    d=np.r_[0,np.cumsum(np.linalg.norm(np.diff(v,axis=0),axis=1))]
    return PchipInterpolator(d,v)(np.linspace(0,d[-1],int(d[-1]*6)))
paths=[curve(r) for r in routes]
n=641
X,Z=np.meshgrid(np.linspace(-160,160,n),np.linspace(-160,160,n))
def clamp(x):return np.clip(x,0,1)
def smooth(x):
    t=clamp(x)
    return t*t*(3-2*t)
def disk(x,z,r):return np.hypot(X-x,Z-z)-r
def noise(k):return zoom(np.random.default_rng(234+k).normal(0,1,(k,k)),n/k)
coast=138-np.hypot(X,Z)+6*np.sin(X/13+Z/21)+4*np.cos(Z/10-X/14)+noise(17)*3
lake=np.hypot((X+44)*.93,(Z-61)*1.22)-24+noise(23)*1.5
bank=np.abs(X-river(Z))-5.1-.7*np.sin(Z/4)
shore=np.minimum(np.minimum(coast,bank),lake)
alt=1.3+smooth(shore/21)*(1.6+.94*noise(16)+.29*noise(39))
alt+=smooth((Z-40)/75)*smooth(shore/36)*(17+4*noise(14))
alt+=smooth((-X-45)/83)*smooth(shore/24)*(3.4+noise(13))
alt=np.maximum(1.15,alt)
for x,z,_,_ in sites:
    h=alt[320+z*2,320+x*2]
    r=15 if (x,z)==A else 13 if (x,z)==E else 7
    alt=h+(alt-h)*smooth(disk(x,z,r)/10)
for x,z in bridges:
    alt=1.15+(alt-1.15)*smooth(disk(x,z,11)/13)
# Gentle ramps to the banks, then the riverbed below sea level.
alt=np.where(shore<0,np.maximum(-3,shore*.48),alt*smooth(shore/3.5))
deck=np.zeros_like(alt,dtype=bool)
for x,z in bridges:deck|=(abs(X-x)<=11)&(abs(Z-z)<=1.5)
road=Image.new('L',(n,n))
for line in paths:ImageDraw.Draw(road).line([tuple(q*2+320) for q in line],fill=255,width=1)
trail=distance_transform_edt(np.asarray(road)==0)*.5
for x,z,_,_ in sites:trail=np.minimum(trail,disk(x,z,4.7 if not x else 2.8))
free=(shore>1.45)|deck
arena_y=alt[320+2*E[1],320+2*E[0]]
alt=arena_y+(alt-arena_y)*smooth(disk(*E,11.5)/1.5)
nav=np.where(deck,1.22,alt).astype('<f4')
def idx(x):return max(0,min(n-1,round(320+float(x)*2)))
def ground(x,z):return float(nav[idx(z),idx(x)])
def block(x,z,w,d=None):
    d=d or w
    sl=np.s_[idx(z-d):idx(z+d)+1,idx(x-w):idx(x+w)+1]
    free[sl]=False

# Each sector is a single indexed draw with baked lighting and vertex pigments.
groups=defaultdict(lambda:[[],[]])
batch=None
def at(x,z,kind=0):
    global batch
    batch=groups[(kind,int(x//24),int(z//24))]
@lru_cache(None)
def colour(c):return tuple(bytes.fromhex(c))
def vert(p,c,k=1):
    batch[0].append((*p,*(max(0,min(255,round(v*k))) for v in colour(c)),255))
def face(pts,c,k=1):
    off=len(batch[0])
    for v in pts:vert(v,c,k)
    for j in range(2,len(pts)):batch[1].extend([off,off+j-1,off+j])
def box(x,y,z,w,h,d,c,angle=0):
    a,b=cos(angle),sin(angle)
    p=[(x+a*u-b*v,y,z+b*u+a*v) for u,v in [(-w/2,-d/2),(w/2,-d/2),(w/2,d/2),(-w/2,d/2)]]
    q=[(i,j+h,k) for i,j,k in p]
    for i,k in enumerate([.92,.77,.67,.84]):face([p[i-1],p[i],q[i],q[i-1]],c,k)
    face(q,c,1.08);face(p,c,.58)
def rings(x,y,z,rows,c,count=8,wobble=0):
    start=len(batch[0])
    for j,row in enumerate(rows):
        h,w,d,k,dx,dz=(*row,0,0)[:6]
        for i in range(count):
            a=i*2*pi/count
            r=1+U(-wobble,wobble)
            vert((x+dx+r*w*cos(a),y+h,z+dz+r*d*sin(a)),c,k*(.95+.11*cos(a+2.45)+U(-wobble*.35,wobble*.35)))
            if j:
                l=start+j*count+i;t=start+j*count+(i+1)%count
                batch[1].extend((l-count,l,t,t,t-count,l-count))
def rock(x,y,z,w,h,d,c):
    rings(x,y,z,[(0,w*.8,d*.85,.66),(.44*h,w,d,.89),(.88*h,w*.64,d*.71,1.08), (h,0,0,1.14)],c,7,.2)
def post(x,y,z,r,h,c):
    rings(x,y,z,[(0,r,r,.83),(h,r,r,1),(h,0,0,1.2)],c)
def occlude(x,z,r):
    shadows.append((x,z,r))
shadows=[]
woods=[]
houses=[]
wood='80513d';dark='4f3540'; gold='ffcf67'; ivory='ffe5af'
def house(x,z,w=6,d=5,roof='b44735',turn=1):
    at(x,z)
    h=ground(x,z); wall=pick(['f6d496','ffdfae','f4e6c9'])
    houses.append((x,z,roof))
    block(x,z,w/2+.42,d/2+.46);occlude(x,z,w*.83)
    box(x,h-1,z,w+.27,1.52,d+.2,'8f8382')
    box(x,h+.5,z,w,3,d,wall)
    for s in (-1,1):
        f=z+s*d*.5
        face([(x-w/2,h+3.5,f),(x,h+5.8,f),(x+w/2,h+3.5,f)],wall,.86)
        for dx in [-w/2,-.87,.87,w/2]:
            box(x+dx,h+.37,f,.2,3.26,.22,wood)
        for y in [.62,2.85,3.47]:box(x,h+y,f,w+.47,.16,.27,dark)
        for dx in [-w*.31,w*.31]:
            box(x+dx,h+1.28,f,1.1,1.29,.13,dark)
            box(x+dx,h+1.39,f, .92,1.07,.15,'ffd475')
            box(x+dx,h+1.3,f,.085,1.2,.18,wood)
            box(x+dx,h+1.91,f,1.04,.07,.2,wood)
            box(x+dx,h+1.13,f,1.3,.22,.49,wood)
            rock(x+dx,h+1.32,f+.21*s,.58,.29,.26,'679d51')
        box(x,h+.1,f,1.6,2.5,.26,'59373b')
        box(x,h+.12,f,1.25,2.22,.31,wood)
        box(x,h+3.93,f,.88,.72,.16,dark)
        box(x,h+4.03,f,.68,.51,.19,'ffda82')
        # Layered overhanging shingles
        for j in range(8):
            def roofpoint(t,r):
                return (x+s*(w*.5+.62)*t,h+5.91-3.13*t+.41*t*t,z+(d/2+.69)*r)
            face([roofpoint(j/8,-1),roofpoint(j/8,1),roofpoint((j+1)/8,1),roofpoint((j+1)/8,-1)],roof, (.9 if s>0 else 1.08)*(1-.05*(j%2)))
            xx,yy,_=roofpoint((j+1)/8,0)
            box(xx,yy-.04,z,.09,.08,d+1.4,roof)
        box(x+s*(w/2+.6),h+3.04,z,.2,.23,d+1.52,wood)
    box(x,h+5.85,z,.3,.24,d+1.68,dark)
    box(x+w*.25,h+4.2,z+d*.23,.83,1.94,.79,'988077')
    box(x+w*.25,h+6.14,z+d*.23,1,.22,.95,dark)
    box(x,h+2.6,z+turn*(d/2+.51),2.4,.14,1.4,roof)
    for dx in [-1,1]:
        post(x+dx,h-.34,z+turn*(d/2+1),.072,3,wood)
    box(x,h-.28,z+turn*(d/2+.64),2.16,.42,1.28,'bca88e')
for x,z,c in [(-8,10,'b74936'),(10,14,'366a78'),(15,7,'bd5138'),(12,-12,'a73f32'),(-5,-17,'43898b'),(-15,-6,'bb5340'),(94,-25,'b5513e'),(115,-21,'c27539'),(14,-102,'347a90'),(32,-100,'37657e'),(-88,87,'426677')]:
    house(x,z,roof=c,turn=-1 if z>0 else 1)
def tree(x,z,h,c,kind=0):
    at(x,z,1)
    y=ground(x,z)
    woods.append((x,z,h,c))
    block(x,z,h*.044+.24)
    occlude(x,z,h*.52)
    r=h*.05
    rings(x,y,z,[(-.5,r*1.6,r*1.6,.6),(.25*h,r*.91,r*.91,.95),(.79*h,r*.47,r*.47,.75,.42,.23)],'714439',7,.14)
    for j in range(3 if h<11 else 8):
        a=j*2.4
        xx,zz=h*.23*cos(a),h*.23*sin(a)
        if kind:
            w=h*(.28-.05*j)
            rings(x,y+h*(.24+.22*j),z,[(0,w,w,.65),(.074*h,w*.92,w*.92,.9),(.48*h,0,0,1.2)],c,9,.12)
        else:
            rings(x,y+.36*h,z,[(0,r*.56,r*.56,.84),(.26*h,r*.26,r*.26,.8,xx,zz)],wood,5)
            w=h*(.29 if j<2 else .34)
            rings(x+xx*.81,y+h*(.44+.075*j),z+zz*.81,[(0,.12*w,.12*w,.58),(.12*h,w,w,.86),(.29*h,.85*w,.84*w,1.12),(.38*h,.07*w,.07*w,1.22)],c,8,.19)
tree(-100,17,15,'ef6374')
tree(-82,-78,11,'ffa556')
for x,z in [(-13,5),(11,2),(-17,14),(18,-15),(6,-17),(-12,-19)]:tree(x,z,U(6,9),pick(['99b856','548b50','e7927d']))
# Shallow ford crossings with railings, projecting lantern posts, individual planks
for x,z in bridges:
    for s in [-1,1]:block(x,z+2*s,10.5,.21)
    at(x,z)
    box(x,.81,z,22,.31,4.25,dark)
    for j in range(44):box(x-10.75+.5*j,1.1,z,.483,.12,4.12,pick(['ce955e','e3b478','c88f62']))
    for s in [-1,1]:
        box(x,2.04,z+2*s,22,.14,.17,wood)
        for i in range(-10,11,2):
            box(x+i,-.5,z+2*s,.26,2.82,.27,wood)
            box(x+i,2.31,z+2*s,.31,.1,.31,gold)
            if abs(i)==10:
                box(x+i,2.44,z+2*s,.4,.53,.4,ivory)
                box(x+i,2.97,z+2*s,.57,.12,.57,dark)

# Silhouettes for navigation from the ground
stone='afa8a1'
def foundation(x,z,r):
    at(x,z);block(x,z,r);occlude(x,z,r*1.6)
    return ground(x,z)
y=foundation(-3,5,1.55)
post(-3,y,5,1.4,.83,stone)
post(-3,y+.83,5,1.19,.02,'5abec4')
for s in [-1,1]:post(-3+s,y,5,.12,2.8,wood)
box(-3,y+2.6,5,3.2,.26,2.1,'3a7584')
for x,z,style in [(5,119,0),(37,-111,1),(109,-7,2),(106,-35,2),(-86,70,3)]:
    y=foundation(x,z,3.1)
    h=[15,12,9,7][style]
    post(x,y-2,z,3,3,stone)
    rings(x,y,z,[(1,2.85,2.85,.7),(h,1.75,1.75,1)],ivory,12)
    for k in range(3,h,3):
        post(x,y+k,z,3.05-k/h,.64 if style==1 else .23,'d54735' if style==1 else wood)
        for i in range(6):
            a=i*pi/3;r=2.88-k/h
            box(x+r*cos(a),y+k+.6,z+r*sin(a),.25,1.24,.65,'433b4b',a)
    post(x,y+h,z,2.4,.45,dark)
    post(x,y+h+.45,z,1.7,1.45,gold)
    rings(x,y+h,z,[(1.9,2.65,2.65,.75),(2.4,2.2,2.2,.87),(5,0,0,1.23)],'38728c' if style in (0,3) else 'bf4031',12)
    post(x,y+h+4.7,z,.09,2,gold)
    face([(x,y+h+6.6,z),(x+2.6,y+h+6,z),(x,y+h+5.6,z)],'e56340')
    if style==2:
        for i in range(4):
            a=.45+pi/2*i
            def tip(u,v):return (x+cos(a)*u-sin(a)*v,y+7+sin(a)*u+cos(a)*v,z-3.2)
            face([tip(1,0),tip(6,0),tip(6,1.3),tip(1,.47)],ivory)
            face([tip(0,-.18),tip(6,-.18),tip(6,0),tip(0,0)],wood)
        rock(x,y+6.5,z-3.2,.6,1,.6,wood)
for x,z in [(94,87),(94,59),(80,79),(108,73),(-73,-72),(-73,-86)]:
    garden=x<0
    c='ce4739' if garden else 'cabda5'
    for s in (-1,1):
        u=x+3*s;y=foundation(u,z,1)
        box(u,y-1,z,1.8,1.6,1.8,stone)
        post(u,y+.6,z,.49 if garden else .79,5,c)
        box(u,y+5,z,1.98,.63,1.8,c)
        box(u,y+4.7,z,1.66,.23,1.68,gold)
    box(x,y+5.6,z,10,.75,1.87,dark if garden else c)
    box(x,y+6.35,z,10.4,.26,2.1,gold)
    if garden:box(x,y+4.4,z,8,.25,.36,c)
for x in (-81,-68):
    for z in range(-91,-67,4):
        y=foundation(x,z,.52)
        post(x,y,z,.16,1.9,dark)
        post(x,y+1.9,z,.37,.72,'ffac50')
        post(x,y+2.62,z,.53,.2,dark)
# Boats with striped triangular sails
for x,z in [(13,-139),(29,-146),(-47,62),(-33,59)]:
    at(x,z)
    rings(x,-.28,z,[(0,2,.8,.5),(1.1,4,1.55,1),(1.1,0,0,.81)],wood,12)
    post(x,.75,z,.09,7,dark)
    for s in [-1,1]:
        for j in range(5):
            def sail(t,v):return (x+s*(.12+t*v*3),7.6-6*t,z-.63*sin(pi*t))
            face([sail(j/5,0),sail(j/5,1),sail((j+1)/5,1),sail((j+1)/5,0)],ivory if j%2 else 'db613b')
for i,(x,z,*_) in enumerate(sites):
    if i in (0,2,4,6):continue
    x-=4;z-=4
    y=foundation(x,z,.6)
    post(x,y,z,.54,1.1,stone);post(x,y+1.1,z,.59,.15,gold)
    rings(x,y,z,[(1.25,0,0,.62),(1.83,.36,.36,1),(2.5,0,0,1.3)],'47ecf1',5)
for j in range(2450):
    x,z=U(-145,145),U(-143,143)
    p=idx(z),idx(x)
    if not free[p] or trail[p]<3.5 or shore[p]<4 or any(hypot(x-a,z-b)<r+1 for a,b,r in shadows[-120:]):continue
    if any(hypot(x-a,z-b)<(20 if a==0 else 16 if a==94 else 9) for a,b,*_ in sites):continue
    if rng.random()<.21:
        w=U(.55,1.9)
        y=foundation(x,z,w)
        rock(x,y-.52,z,w,w*1.6,w,'a2a1a3' if z<89 else 'dde8ec')
    else:
        c=pick(['369070','698f46','91ba48','457e47','9bbb52'])
        if x<-64 and -25<z<52:c=pick(['c64931','f88935','db4648'])
        if x<-46 and z<-41:c=pick(['e77495','ef9eaa','ba72ab'])
        if z>80:c=pick(['40756c','51928c','bbdcdf'])
        tree(x,z,U(4,10),c,z>80 or abs(x)<27 and z>36)
for j in range(15500):
    x,z=U(-140,140),U(-140,140);p=idx(z),idx(x)
    if not free[p] or trail[p]<2 or z>90:continue
    at(x,z,4);y=ground(x,z)-.09
    c=pick(['9cce50','81bc4c','559a49'] if x<80 else ['ebb744','fcd56a'])
    for i in range(4):
        u=x+U(-.38,.38);v=z+U(-.38,.38)
        h=U(.25,.63)
        face([(u-.075,y,v),(u+.11,y,v+.08),(u+U(-.27,.27),y+h,v)],c)
    if j%3==0:rock(x,y+.36,z,.11,.15,.11,pick(['fff3dc','ffe453','f293bc','a7affe']))

# Ground paint and relief
rgb=np.zeros((n,n,3))+[130,182,75]
def wash(mask,col):
    global rgb
    rgb+=(np.array(col)-rgb)*clamp(mask)[:,:,None]
grain=noise(185)
wash(noise(31)*.46+.38,[70,143,80])
wash(smooth((-X-50)/35)*smooth((51-abs(Z-12))/25),[206,130,56])
wash(smooth((-Z-32)/41)*smooth((-X-22)/25),[166,146,172])
wash(smooth((X-60)/25)*smooth((39-Z)/40)*(.8+.18*np.sin(X*3)),[241,187,73])
wash(smooth((Z-76+noise(21)*4)/21),[221,241,247])
wash(smooth((6-shore)/4),[244,211,145])
wash(smooth((2.21-trail+grain*.23)/1.1),[219,184,125])
rgb*= (1+.038*grain+.041*noise(52))[:,:,None]
ao=np.zeros_like(alt)
for x,z,r in shadows:
    sl=np.s_[idx(z-r*2):idx(z+r*2)+1,idx(x-r*2):idx(x+r*2)+1]
    ao[sl]+=np.maximum(0,1-((X[sl]-x-r*.16)**2+(Z[sl]-z-r*.24)**2)/r**2)
rgb*=(1-.36*clamp(ao))[:,:,None]
def picture(a):return Image.fromarray(a[::-1].clip(0,255).astype('uint8'))
tex=picture(rgb).resize((2048,2048),Image.Resampling.BICUBIC)
brush=ImageDraw.Draw(tex,'RGBA')
for i in range(85000):
    u,v=rng.randrange(2048),rng.randrange(2048)
    if trail[idx(160-v/6.4),idx(u/6.4-160)]<1.45:
        brush.ellipse((u,v,u+U(1,4),v+U(1,3)),pick([(95,61,41,47),(255,246,208,88)]))
    else:brush.line((u,v,u+2,v-2),pick([(68,77,33,40),(255,245,174,64)]))
tex.save(OUT/'ValleyGround.png')
dz,dx=np.gradient(alt)
light=np.clip(.91+.48*dx-.31*dz,.59,1.14)
for j in range(10):
    for i in range(10):
        batch=groups[2,i,j]
        for b in range(33):
            for a in range(33):
                u,v=i*32+a,j*32+b
                l=int(min(255,light[2*v,2*u]*249))
                batch[0].append((u-160,alt[2*v,2*u],v-160,l,l,l,255))
                if a*b:
                    k=a+b*33
                    batch[1].extend((k-34,k-1,k,k,k-33,k-34))
at(0,0,3)
face([(-240,0,-240),(-240,0,240),(240,0,240),(240,0,-240)],'259db3')
# Half-grid samples coincide with vertices and edge midpoints of the terrain triangles.
nav[::2,1::2]=(alt[::2,:-1:2]+alt[::2,2::2])/2
nav[1::2,::2]=(alt[:-1:2,::2]+alt[2::2,::2])/2
nav[1::2,1::2]=(alt[:-1:2,:-1:2]+alt[2::2,2::2])/2
nav[deck]=1.22
from scipy.ndimage import label
regions,_=label(free)
for path in paths:
    assert all(free[idx(z),idx(x)] for x,z in path), "Obstructed trail"
assert all(regions[idx(z),idx(x)]==regions[320,320]!=0 for x,z,*_ in sites)
print(len(woods),'trees',len(groups),'chunks',free.sum()/4,'square metres',max(len(g[0]) for g in groups.values()))
with (OUT/'Valley.bytes').open('wb') as f:
    def put(fmt,*a):f.write(struct.pack('<'+fmt,*a))
    put('ii',641,len(sites))
    for x,z,title,story in sites:
        put('ff',x,z)
        for s in [title,story]:
            data=s.encode();put('i',len(data));f.write(data)
    f.write(nav.tobytes());f.write(free.tobytes());put('i',len(groups))
    for (kind,i,j),(vs,ids) in groups.items():
        assert len(vs)<65535
        put('iii',kind,len(vs),len(ids))
        for v in vs:put('fffBBBB',*v)
        f.write(np.array(ids,dtype='<u2').tobytes())

# Illustrated chart. Ink follows the same shore and trails as the meshes.
chart=rgb*(light+.1)[:,:,None]*.8+[38,34,22]
depth=smooth(-shore/26)
sea=np.array([87,197,196]) + depth[:,:,None]*[-56,-96,-59]
sea+=np.cos(shore[:,:,None]*1.12)*4+noise(41)[:,:,None]*4
chart=np.where((shore<0)[:,:,None],sea,chart)
chart[abs(shore)<.74]=[255,241,191]
atlas=picture(chart).resize((1600,1600),Image.Resampling.BICUBIC)
pen=ImageDraw.Draw(atlas)
def pt(x,z):return round(800+5*x),round(800-5*z)
for line in paths:
    pts=[pt(*p) for p in line]
    pen.line(pts,'#976640',11)
    pen.line(pts,'#ffe4a9',7)
for x,z in bridges:
    a,b=pt(x,z)
    pen.rectangle((a-55,b-11,a+55,b+11),'#a25a30','#542c26',3)
    for j in range(-50,55,10):pen.line((a+j,b-8,a+j,b+8),'#ebb871',5)
for x,z,h,c in sorted(woods,key=lambda t:-t[1]):
    a,b=pt(x,z)
    if trail[idx(z),idx(x)]<4:continue
    k=int(h*1.12)
    pen.line((a,b,a,b-k),'#52352a',4)
    if z>78:
        pen.polygon([(a-k,b-4),(a,b-3*k),(a+k,b-4)],'#'+c,'#335450',2)
    else:
        pen.ellipse((a-k,b-2*k-4,a+k,b-4),'#'+c,'#425332',2)
        pen.arc((a-k+3,b-2*k-1,a+k-3,b-7),185,265,'#ffe798',2)
for x,z,c in houses:
    a,b=pt(x,z)
    pen.rectangle((a-13,b-17,a+13,b),'#ffe6a7','#693829',3)
    pen.polygon([(a-20,b-14),(a,b-36),(a+20,b-14)],'#'+c,'#692f25',3)
    pen.rectangle((a-4,b-10,a+4,b),'#623927')
for j in range(520):
    x,z=U(-159,159),U(-158,158)
    if shore[idx(z),idx(x)]<-3:
        a,b=pt(x,z)
        pen.line((a-9,b,a,b-2,a+12,b),'#8dd5cc',2)
for a,b in [pt(16,-141),pt(-44,62),pt(124,102),pt(-128,-114)]:
    pen.polygon([(a-24,b),(a+24,b),(a+13,b+11),(a-14,b+11)],'#874537','#5a302b',2)
    pen.polygon([(a-1,b-43),(a-1,b-4),(a-21,b-4)],'#ffedbe','#684636',2)
    pen.polygon([(a+3,b-33),(a+3,b-5),(a+19,b-5)],'#e97947','#684636',2)
a,b=155,155
for r in [70,79]:pen.ellipse((a-r,b-r,a+r,b+r),outline='#ffdf96',width=3)
for i in range(8):
    t=i*pi/4
    def polar(u,v):return (a+cos(t)*u-sin(t)*v,b+sin(t)*u+cos(t)*v)
    for sign,c in [(-1,'#ffefac'),(1,'#be793a')]:
        pen.polygon([polar(0,0),polar(20,14*sign),polar(55 if i%2 else 94,0)],c,'#76462c',2)
pen.line((144,52,144,26,166,52,166,26),'#fff0bc',5)
atlas.save(OUT/'Atlas.png')
for name,template in [('Valley.bytes','m_tank.bytes'),('ValleyGround.png','Stone.png'),('Atlas.png','Stone.png'),('Landscape.shader','Meadow.shader'),('../Scripts/Explorer.cs','../Scripts/Stance.cs')]:
    meta=OUT/(name+'.meta')
    if not meta.exists():
        lines=(OUT/(template+'.meta')).read_text().splitlines()
        lines[1]='guid: '+uuid.uuid5(uuid.NAMESPACE_URL,'project-x/'+name).hex
        meta.write_text('\n'.join(lines)+'\n')

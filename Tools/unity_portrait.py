"""Curved character surfaces in rig space. Coordinates are in metres, facing -Z."""
import numpy as np
import math
from functools import lru_cache

@lru_cache(None)
def rgb(hexcode):
    return np.array([int(hexcode[k:k+2],16)/255 for k in (0,2,4)])


class Mesh:
    def __init__(self):
        self.data=([],[],[],[],[])
    def grid(self,g,color,uv=None,flip=False,gloss=.1):
        g=np.asarray(g)
        r,c,_=g.shape
        v,n,cs,st,ids=self.data
        off=len(v)
        normal=np.cross(np.gradient(g,axis=0),np.gradient(g,axis=1))
        if flip: normal=-normal
        normal/=np.maximum(1e-10,np.linalg.norm(normal,axis=-1,keepdims=True))
        v.extend(g.reshape(-1,3))
        n.extend(normal.reshape(-1,3))
        colors=rgb(color) if isinstance(color,str) else np.asarray(color)
        cs.extend((*a,1) for a in np.broadcast_to(colors,g.shape).reshape(-1,3))
        st.extend([(-gloss,0)]*(r*c) if uv is None else np.asarray(uv).reshape(-1,2))
        a=np.arange(r*c).reshape(r,c)[:-1,:-1].ravel()+off
        ids.extend((int(i),) for i in np.stack((a,a+c,a+1,a+1,a+c,a+c+1),1).flat)

    def loft(self,rows,color,count=24,**kw):
        a=np.linspace(0,math.tau,count+1)
        self.grid([np.stack([x+w*np.sin(a),0*a+y,z-d*np.cos(a)],1)
                   for y,w,d,x,z in rows],color,**kw)

    def lock(self,points,width,depth,tint,axis=(0,0,1),tip=.4,steps=14):
        # Quadratic profile across each cubic spline. Sweep a flattened closed strand.
        t=np.linspace(0,1,steps)[:,None]
        centers=np.column_stack(((1-t)**3,3*(1-t)**2*t,3*(1-t)*t*t,t**3))@np.asarray(points)
        tangent=np.gradient(centers,axis=0)
        tangent/=np.maximum(1e-7,np.linalg.norm(tangent,axis=1,keepdims=True))
        side=np.cross(tangent,axis)
        side/=np.maximum(1e-7,np.linalg.norm(side,axis=1,keepdims=True))
        out=np.cross(side,tangent)
        u=np.linspace(0,math.tau,11)[None,:,None]
        b=t[:,:,None]
        radius=.006+np.power(np.sin(np.pi*b),.71)*(1.21-.62*b)
        shape=np.cos(u)*side[:,None,:]*width+np.sin(u)*out[:,None,:]*depth
        col=rgb(tint)*(.67+.27*np.sin(np.pi*b)+.10*np.cos(2*u)+.14*np.exp(-((b-tip)/.048)**2))
        self.grid(centers[:,None,:]+radius*shape,np.minimum(1,col),gloss=.33)

def portrait(female,tail=False):
    m=Mesh()
    palette=['714644','583638','8b5550','59353b'] if female else ['f3ecff','cecce9','fffaff','d5cbe2']
    if tail:
        for i in range(12):
            a=i*math.tau/12
            x,z=math.sin(a),math.cos(a)
            m.lock([(x*.016,-.029,z*.018),(x*.123+.048,.175,.25+z*.103),
                    (x*.116-.265,-.75,.16+z*.115),(x*.17+.014,-.59-.19*z,.342+.12*z)],
                   .057,.037,palette[i%4],steps=22)
        return m.data
    # Recessed temples, rounded cheeks, narrow chin and projected nose.
    rows=[(0,.007,.012,-.088),(.013,.035,.04,-.069),(.042,.071,.078,-.041),
          (.068,.094,.101,-.024),(.083,.104,.112,-.016),(.096,.111,.118,-.009),
          (.116,.115,.12,-.004),(.144,.119,.125,0),(.19,.119,.123,.004),
          (.24,.098,.103,.003),(.277,.045,.06,.002),(.282,.001,.002,0)]
    grid=[]; uv=[]
    for y,w,d,z in rows:
        ring=[]; coords=[]
        for a in np.linspace(0,2*math.pi,49):
            x=w*math.sin(a)
            front=max(0,math.cos(a))
            zz=z-d*math.cos(a)-front*(.017*math.exp(-(x/.016)**2-((y-.082)/.021)**2)+.021*(x/.12)**2)
            ring.append((x,y,zz))
            # Face artwork is at a different yaw on each side of Moradores.
            u=(1288 if female else 428)+x*(743 if female else 786)
            v=(380 if female else 341)-y*(725 if female else 775)+x*(51 if female else -33)
            # Keep the illustrated valley behind the left jaw outside the face UVs.
            if female:
                edge=max(0,1-y/.117)
                u+=edge*3+max(0,-x)*330*edge
                v-=max(0,-x)*245*edge+edge*6
            coords.append((u/1672,v/941))
        grid.append(ring); uv.append(coords)
    m.grid(grid,'ffc79e',uv=uv)
    for s in (-1,1):
        def ear(y,w,d):return y,w,d,s*.116,-.002
        m.loft([ear(.059,.003,.002),ear(.085,.018,.014),ear(.122,.019,.017),ear(.131,.002,.002)],'edab85',12)
        m.loft([ear(.001,.001,.001),ear(.034,.011,.01),ear(.063,.003,.002)],'ffd276',8,gloss=.9)
    # Cap is hidden by locks except at the part.
    m.loft([(.084,.08,.069,0,.066),(.181,.137,.128,0,.023),(.262,.114,.104,0,.02),
            (.312,.06,.065,0,.02),(.322,.001,.001,0,.02)],palette[1])
    for i,a in enumerate(np.linspace(-1.84,1.84,17)):
        x,z=math.sin(a),math.cos(a)
        m.lock([(.02,.31,.016),(x*.194,.34,z*.19),(x*.15,.134,z*.174),
                (x*(.155 if female else .126),.012+.033*math.sin(i*5),z*.117+.032)],
               .051,.032,palette[i%4],(x,0,z))
    for side in (-1,1):
        # Temple strands curve outward and taper to fine points.
        for j in range(5):
            z=-.085+.045*j
            m.lock([(.013,.31,.016),(side*.143,.339,z),(side*.117,.116+.017*j,z),
                    (side*(.198-.008*j),.11+.03*j,z+.06)],.041,.027,palette[j%4],(side,0,-.66))
        m.lock([(side*.081,.245,-.082),(side*.16,.14,-.053),
                (side*.086,.014,-.113),(side*.151,-.078 if female else .042,-.078)],.021,.015,palette[1])
        for j in range(4):
            x=.016+side*.008*j
            m.lock([(x,.255,-.046),(x+side*.043,.393,-.162+j*.018),
                    (side*(.088+.022*j),.155+.026*j,-.144),
                    (side*(.132+.023*j),.104+.045*j,-.059+j*.012)],
                   .037,.02,palette[(j+2)%4])
    m.lock([(.017,.258,-.077),(.021,.32,-.158),(-.022,.172,-.167),
            (-.064 if female else .009,.129,-.143)],.029,.015,palette[0])
    m.lock([(.04,.26,-.076),(.089,.299,-.14),(.035,.182,-.159),(.057,.159,-.14)],.018,.012,palette[2])
    if female:
        m.loft([(.21,.04,.025,0,.14),(.285,.079,.074,0,.13),(.331,.046,.045,0,.14)],'e3aa44',20,gloss=.86)
    else:
        m.lock([(.033,.276,.018),(.084,.43,.005),(-.037,.366,-.045),(-.079,.348,-.032)],.016,.012,palette[2])
    return m.data

# Landmarks on the two 1150 x 647 concept sheets. Each row describes the
# horizontal centre and usable half-width of the painted cloth, from hip to neck.
GARMENTS={
    'tank':[(159,27),(151,32),(149,29),(146,25),(145,24),(144,25),(144,24),(145,21),(152,17)],
    'warrior':[(587,32),(588,30),(588,28),(586,27),(583,25),(582,26),(581,28),(580,28),(576,20)],
    'archer':[(367,29),(366,31),(365,27),(368,24),(369,24),(371,23),(371,23),(368,22),(364,16)],
    'mage':[(994,32),(994,30),(995,26),(994,24),(993,22),(993,24),(992,27),(990,26),(991,17)],
    'support':[(786,28),(787,27),(786,27),(786,25),(786,25),(785,25),(784,24),(784,22),(781,18)]
}
FEMALE={
    'tank':[148,148,149,149,146,144,144,145,153],
    'warrior':[574,575,576,575,575,575,574,572,570],
    'archer':[369,370,371,373,374,375,374,370,365],
    'mage':[1000,999,998,997,996,998,999,998,991],
    'support':[791,791,791,789,789,791,791,788,783]
}


def tunic(female,role,trim,stone):
    m=Mesh()
    # A continuous shoulder-to-hip garment, round at the waist and wider over the rib cage.
    profiles=[(-.135,.208,.146,0,264),(-.055,.192,.141,.001,246),
              (.014,.181,.136,0,229),(.082,.166,.12,0,215),(.165,.173,.121,-.001,197),
              (.261,.195,.132,-.013,181),(.35,.215,.144,-.019,165),
              (.433,.216,.114,-.004,154),(.49,.114,.088,0,144)]
    grid=[]; tex=[]
    for j,(y,w,d,offset,row) in enumerate(profiles):
        cx,half=GARMENTS[role][j]
        if female:
            w*=.94 if j<2 else .84
            d*=.91
            cx=FEMALE[role][j]
            half*=.86
        points=[]; uvs=[]
        for a in np.linspace(0,math.tau,49):
            x=math.sin(a)
            z=-math.cos(a)
            points.append((w*x,y,d*z+offset))
            center=cx-half*x
            v=row+min(0,z)*max(0,j-6)*(-1.4)
            # Use the unbroken lower fabric across the back, with its own mantle.
            if z>0: v=max(185,v)
            if female: v=max(177 if role in ('archer','support','mage') else 163,v)
            uvs.append((1+center/1150,v/647))
        grid.append(points); tex.append(uvs)
    m.grid(grid,'ffffff',tex)
    m.loft([(.43,.09,.077,0,0),(.518,.06,.061,0,0),(.66,.059,.057,0,-.012),
            (.694,.072,.064,0,-.014)],'ffc69c',24)
    # Tailored yoke replaces the sky and skin around each painted neckline.
    cloth={'warrior':'452f39','archer':'23513c','support':'ffecc9',
           'mage':'332950','tank':'e5e4f8'}[role]
    def yoke(t,q,bias=0):
        front=max(0,math.cos(q))
        edge=.411-.11*front**5 if not female else .384-.097*front**5
        width=.219*(1-t)+.078*t+.03*math.sin(math.pi*t)
        z=(.162-.078*t+.013*math.sin(math.pi*t))*math.cos(q)
        return ((width+bias)*math.sin(q),edge*(1-t)+.496*t,-z-.013-bias)
    for low,high,c in [(0,.04,trim),(.04,1,cloth)]:
        m.grid([[yoke(t,a) for a in np.linspace(0,math.tau,49)]
                 for t in np.linspace(low,high,9)],c,gloss=.15)
    for s in (-1,1):
        for q in [.25,.36]:
            m.grid([[yoke(t,s*(q+delta+.45*t),.003) for delta in [0,.045]]
                     for t in np.linspace(0,1,9)],trim,gloss=.8)
    for z,r,c in [(-.167,.033,trim),(-.178,.021,stone)]:
        m.loft([(.37-1.7*r,.001,.001,0,z),(.37,r,.013,0,z),(.37+r,.001,.001,0,z)],c,4,gloss=.8)
    # Upright collar opening at the throat.
    for s in [-1,1]:
        for lo,hi,col in [(0,.93,{'warrior':'a53235','mage':'302344','archer':'195043',
                                   'support':'f9e8d6','tank':'31477c'}[role]),(.93,1,trim)]:
            m.grid([[(s*(.092+.015*t)*math.sin(a),.448+t*(.101-.032*math.cos(a)),
                      -(.098+.006*t)*math.cos(a)) for a in np.linspace(.27,math.pi,20)]
                    for t in [lo,hi]],col,flip=s<0)
    # Offset leather belt with narrow metal piping.
    a=np.linspace(0,math.tau,49)
    for lo,hi,col in [(-.025,.024,'43313d'),(-.027,-.021,trim),(.021,.026,trim)]:
        m.grid([[(.192*math.sin(q),t+.042*math.sin(q),-.147*math.cos(q)) for q in a]
                for t in [lo,hi]],col)
    for sign in [-1,1]:
        for z,r,c in [(.15,.049,trim),(.164,.03,'2c2734'),(.175,.022,stone)]:
            m.loft([(-r,.001,.001,0,z*sign),(0,r,.013,0,z*sign),(r,.001,.001,0,z*sign)],c,4,gloss=.8)
    return m.data


def sleeve(female,role,s,base,lining,trim):
    m=Mesh()
    bare=role in ('archer','warrior')
    arm=.89 if female else 1
    m.loft([(y,w*arm,w*arm,0,0) for y,w in [(-.393,.045),(-.333,.065),(-.259,.063),
           (-.16,.079),(-.046,.082),(.018,.072),(.068,.033),(.074,.002)]],
           'f4b48b' if bare else base)
    if role=='archer':
        m.loft([(-.185,.074,.074,0,0),(-.147,.083,.083,0,0)],'51383f')
        m.loft([(-.154,.084,.084,0,0),(-.145,.084,.084,0,0)],trim)
        return m.data
    # Rounded pauldrons with fluted edges, scaled by class.
    radius={'tank':.14,'warrior':.126,'support':.095,'mage':.11}[role]*arm
    for i in range(2 if role in ('tank','warrior') else 1):
        r=radius*(1-i*.16)
        def shell(t,a):
            p=.055+1.62*t
            return (s*.008+r*math.sin(p)*math.sin(a),
                    .007-.072*i+r*.72*math.cos(p)-t*(.065+.024*math.cos(a*2)),
                    r*math.sin(p)*math.cos(a))
        plate={'tank':'c2cde8','warrior':'524d60','support':'fff0d0','mage':'4b397f'}[role]
        for lo,hi,c in [(0,.81,plate),(.81,.88,trim),(.88,1,lining)]:
            m.grid([[shell(t,a) for a in np.linspace(0,math.tau,25)]
                   for t in np.linspace(lo,hi,8)],c,gloss=.72)
    return m.data


def glove(female,s,role,base,lining,trim):
    m=Mesh()
    glove_color='3f2930' if role in ('warrior','archer') else '302a41'
    cuff=role in ('mage','support')
    radius=.92 if female else 1
    m.loft([(y,w*radius,w*radius,0,0) for y,w in
            [(-.293,.042),(-.244,.048),(-.186,.058),(-.105,.071),(-.039,.07),(.033,.059)]],
           glove_color if not cuff else lining)
    if cuff:
        m.loft([(-.259,.116,.116,0,0),(-.22,.096,.096,0,0),(-.11,.078,.078,0,0),(-.052,.07,.07,0,0)],base)
    for y,w in [(-.256,.117 if cuff else .049),(-.105,.081 if cuff else .072)]:
        m.loft([(y,w,w,0,0),(y+.013,w,w,0,0)],trim,16,gloss=.74)
    m.loft([(-.367,.026,.034,.02*s,0),(-.339,.039,.051,.019*s,0),
            (-.294,.039,.047,.012*s,0),(-.266,.037,.037,0,0)],glove_color,16)
    for k in range(4):
        z=.037-k*.024
        y=-.34+.004*abs(k-1)
        m.lock([(.041*s,y+.026,z),(.035*s,y-.044,z),(-.042*s,y-.037,z),(-.036*s,y+.033,z)],
               .013,.016,'684949' if role=='archer' else '51465c',steps=9)
    m.lock([(.021*s,-.275,-.026),(.01*s,-.282,-.06),(-.055*s,-.303,-.049),(-.04*s,-.339,-.009)],
           .021,.019,glove_color,axis=(1,0,0),steps=10)
    return m.data


def boot(female,role,base,trim):
    m=Mesh()
    boot_color={'tank':'8c96b2','archer':'53343c','warrior':'30283a','support':'f6e6cd','mage':'332841'}[role]
    width=.9 if female else 1
    m.loft([(y,r*width,r,0,z) for y,r,z in
            [(-.456,.061,-.01),(-.383,.055,.0),(-.32,.061,.007),
             (-.218,.081,.01),(-.15,.087,.009),(-.055,.077,0),(.033,.077,.0)]],boot_color)
    # Ankle, instep and a tapered toe on one last, with a separate stacked sole.
    m.loft([(-.513,.078*width,.147,0,-.078),(-.476,.082*width,.153,0,-.081),
            (-.45,.075*width,.125,0,-.057),(-.402,.062*width,.074,0,-.012),(-.369,.052*width,.052,0,0)],boot_color)
    m.loft([(-.532,.077*width,.143,0,-.078),(-.507,.08*width,.151,0,-.078)],'282034')
    for y,w in [(-.382,.068),(-.117,.09),(-.058,.085)]:
        m.loft([(y,w*width,w,0,0),(y+.011,w*width,w,0,0)],trim,16,gloss=.7)
    for r,c in [(1,trim),(.85,base)]:
        z=-.079-.013*(1-r)*5
        m.loft([(-.024-.126*r,.001,.002,0,z),(-.024,.082*r,.031,0,z),
                (-.024+.097*r,.002,.001,0,z)],c,4,gloss=.63)
    return m.data

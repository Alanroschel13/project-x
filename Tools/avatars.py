"""Build the two playable bodies and their class outfits. Run with Python + numpy."""
from pathlib import Path
import math, json, struct
import numpy as np

OUT = Path(__file__).resolve().parents[1] / 'Content' / 'Avatars'
OUT.mkdir(exist_ok=True)
gold='e6b865'
silver='dae6ff'
ink='232236'
leather='543538'
skin='ffbe91'
white='fff3da'
jobs=[
 ('tank','284272','e4ecff','51e9ff'),
 ('warrior','303044','c94242','ff5834'),
 ('archer','21604c','efe7bd','a9ef5a'),
 ('support','fff0d4','249e9e','55fff0'),
 ('mage','302951','7952b4','bb80ff')]

def joint(name,parent=None,x=0,y=0,z=0):
    global group
    group=[]
    nodes[name]=(parent,[x,y,z],group)

def surface(grid,color,uv=None):
    grid=np.asarray(grid)
    n,m,_=grid.shape
    a=np.arange(n*m).reshape(n,m)[:-1,:-1].flatten()
    ids=np.stack([a,a+m,a+1,a+1,a+m,a+m+1],1).reshape(-1,3)
    points=grid.reshape(-1,3)
    tri=points[ids]
    normal=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0])
    normals=np.zeros_like(points,dtype=float)
    for k in range(3): np.add.at(normals,ids[:,k],normal)
    if np.allclose(grid[:,0],grid[:,-1]):
        normals[::m]+=normals[m-1::m]
        normals[m-1::m]=normals[::m]
    normals/=np.maximum(1e-9,np.linalg.norm(normals,axis=1)[:,None])
    c=np.array(list(bytes.fromhex(color)))/255
    colors=np.tile(np.r_[c,1.],(len(points),1))
    group.append((points,normals,colors,np.zeros((len(points),2)) if uv is None else uv.reshape(-1,2),ids))

def loft(rows,c,n=12,start=0,end=math.tau,face=False):
    # y, radius x, radius z, optional x/z offsets; from bottom to top
    a=np.linspace(start,end,n+1)
    grid=[]
    for row in rows:
        y,w,d,x,z=(*row,0,0)[:5]
        grid.append(np.stack([x+w*np.sin(a),0*a+y,z-d*np.cos(a)],1))
    g=np.array(grid)
    uv=None
    if face:
        u,v=(1278,292) if female else (419,243)
        uv=np.stack([(u+g[:,:,0]*760)/1672,(v+(.127-g[:,:,1])*760)/941],2)
    surface(g,c,uv)

def orb(x,y,z,w,h,d,c,n=10):
    loft([(y+h*math.sin(t),w*math.cos(t),d*math.cos(t),x,z)
          for t in np.linspace(-math.pi/2,math.pi/2,8)],c,n)

def line(a,b,r,c,r2=None,n=7):
    a,b=np.array(a),np.array(b)
    v=b-a
    v=v/np.linalg.norm(v)
    x=np.cross(v,[0,0,1] if abs(v[2])<.95 else [1,0,0])
    x/=np.linalg.norm(x)
    t=np.linspace(0,math.tau,n+1)[:,None]
    ring=x*np.cos(t)+np.cross(v,x)*np.sin(t)
    surface([a+ring*r,b+ring*(r if r2 is None else r2)],c)

def gem(x,y,z,w,h,d,c):
    loft([(y-h,0,0,x,z),(y,w,d,x,z),(y+h,0,0,x,z)],c,4)

def strand(points,c):
    loft([(y,r,r*.81,x,z) for x,y,z,r in points],c,8)

def head():
    joint('head','body',0,.627,-.027)
    loft([(0,.02,.035,0,-.05),(.036,.083,.084,0,-.025),(.11,.124,.128),
          (.17,.131,.133),(.226,.122,.12),(.28,.081,.076),(.292,.01,.01)],skin,32,face=True)
    for s in [-1,1]:
        orb(.12*s,.098,0,.026,.043,.021,skin)
        gem(.137*s,.054,-.009,.011,.027,.012,gold)
    palette=['432936','633f40','754643','4d2e35'] if female else ['bfbad5','e7def2','fff6fc','d1cbe8']
    orb(0,.196,.042,.151,.148,.142,palette[0],20)
    for i in range(19):
        a=math.tau*i/19
        x,z=math.sin(a),-math.cos(a)
        front=z<-.45
        end=.181+.045*math.sin(i*4) if front else .053+.047*math.cos(i*4)
        strand([(x*.156-.035,end,z*.159+.015,.001),
                (x*.131,end+.058,z*.144+.012,.043),
                (x*.105,.285,z*.116+.015,.066),
                (x*.045,.339,z*.052+.024,.039),(.059,.378,.038,.001)],palette[i%4])
        if not female and not front:
            strand([(x*.213,.114+.035*math.cos(i*4),z*.20+.04,.001),
                    (x*.163,.17,z*.149+.03,.05),(x*.087,.277,z*.104+.023,.04),
                    (x*.06,.305,z*.07,.001)],palette[(i+2)%4])
    if not female:
        for i in range(9):
            a=math.tau*i/9
            x,z=math.sin(a),math.cos(a)
            strand([(x*.111,.221,z*.11,.033),(x*.126,.287,z*.112,.056),
                    (x*.153+.053,.341+.042*math.sin(i*7),z*.141,.001)],palette[i%4])
    if female:
        orb(0,.318,.152,.085,.068,.067,gold)
        joint('tail','head',0,.315,.16)
        for i in range(7):
            x=(i-3)*.024
            strand([(x*1.7-.091,-.69+.03*abs(i-3),.27,.001),(x*1.42-.069,-.57,.22,.037),
                    (x*1.4,-.39,.18,.055),(x*1.25+.02,-.19,.145,.06),
                    (x,.01,.093,.061),(x*.57,.071,.044,.036),(0,.034,0,.005)],palette[i%4])

def outfit():
    joint('root')
    joint('body','root',0,1.08)
    w=.164 if female else .19
    loft([(-.14,.195,.138),(-.04,.174,.123),(.12,w*.83,.108),
          (.31,w*1.06,.143,0,-.018),(.41,w*1.17,.131),(.5,.105,.082)],base,20)
    loft([(.45,.061,.062),(.66,.058,.059)],skin)
    loft([(.44,.132,.116),(.54,.125,.113),(.602,.15,.136)],accent)
    loft([(.59,.149,.136),(.605,.152,.14)],gold)
    for s in [-1,1]:
        for z in [-1,1]:
            line((s*.202,.435,z*.073),(0,.25,z*.16),.014,gold)
            line((s*.14,.435,z*.117),(0,.272,z*.166),.036,accent)
        for j in range(3):
            line((s*.153,.08+j*.046,-.049),(0,.045+j*.046,-.119),.007,gold)
    for z in [-1,1]:
        gem(0,.275,z*.163,.06,.085,.023,gold)
        gem(0,.275,z*.181,.037,.054,.018,jewel)
    loft([(-.035,.19,.135),(.04,.184,.131)],leather)
    for y in [-.037,.036]: loft([(y,.192,.137),(y+.008,.192,.137)],gold)
    gem(0,0,-.14,.061,.049,.021,gold)
    gem(0,0,-.16,.031,.03,.012,jewel)
    # Split tabard and raised hem in front of the legs
    hem=[-.58,-.28,-.22,-.68,-.53][job]
    for s in [-1,1]:
        x=.089*s
        line((x,.008,-.14),(x*1.59,hem,-.261),.059,base,.103,5)
        line((x,.008,-.201),(x*1.59,hem,-.364),.009,gold,.014)
        gem(x*1.56,hem+.033,-.36,.028,.055,.016,gold)
    joint('cloth','body',0,-.02,.015)
    length=[.62,.69,.44,.8,.84][job]
    for s in [-1,1]:
        a,b=(.53,3.12) if s==1 else (3.16,math.tau-.53)
        def panel(t,u,c,off):
            loft([(-length,.354+off,.258+off,0,.115),(-length*.55,.29+off,.202+off,0,.057),
                  (-.145,.232+off,.161+off),(.012,.184+off,.133+off)],c,12,t,u)
        panel(a,b,base,0)
        panel(a+.16,b-.16,accent,.008)
        for t in [a,b-.04]: panel(t,t+.04,gold,.013)
        x=.16*s
        line((x,-length*.53,.246),(0,-length*.89,.377),.014,gold)
        line((x,-length*.53,.246),(0,-length*.32,.238),.012,gold)
    gem(0,-length*.61,.33,.046,.085,.018,jewel)
    if job==2:
        line((-.14,-.07,.155),(.215,.51,.195),.068,leather)
        for i in range(3):
            x=.205+.037*i
            line((x-.07,.475,.19),(x,.635,.21),.008,gold)
            gem(x,.61,.21,.018,.055,.012,white)

def limbs():
    for side,s in [('l',-1),('r',1)]:
        joint('leg_'+side,'root',s*.102,1.025)
        loft([(-.52,.072,.072),(-.31,.094,.092),(-.1,.107,.108),(.06,.097,.104)],ink)
        joint('knee_'+side,'leg_'+side,0,-.495)
        boot=silver if job==0 else leather if job==2 else base
        loft([(-.49,.071,.091),(-.375,.063,.068),(-.2,.092,.095),(-.06,.085,.084),(.045,.082,.083)],boot)
        for y,r in [(-.42,.075),(-.12,.095),(-.055,.091)]:
            loft([(y,r,r),(y+.018,r,r)],gold)
        gem(0,-.035,-.078,.075,.125,.042,silver if job in (0,1) else accent)
        orb(0,-.457,-.057,.083,.072,.159,boot)
        orb(0,-.501,-.056,.084,.029,.162,ink)
        joint('arm_'+side,'body',s*(.223 if female else .253),.413)
        loft([(-.343,.06,.065),(-.21,.075,.077),(-.084,.086,.084),(.035,.067,.071)],skin if job==2 else base)
        r=[.154,.126,.092,.1,.108][job]
        loft([(-.134,r,r),(-.037,r*.96,r),( .044,r*.72,r*.76),(.09,.018,.024)],silver if job<2 else accent)
        loft([(-.14,r,r),(-.121,r*1.025,r*1.025)],gold)
        orb(-s*.037,0,0,.095,.089,.085,base)
        gem(0,-.083,-r,.026,.044,.009,jewel)
        joint('elbow_'+side,'arm_'+side,0,-.337)
        loft([(-.302,.052,.052),(-.15,.074,.074),(-.044,.081,.082),(.04,.056,.063)],leather if job in (1,2) else accent)
        if job>=3:
            loft([(-.246,.134,.142),(-.068,.079,.086)],base)
            loft([(-.25,.136,.144),(-.224,.13,.14)],gold)
        for y,r in [(-.279,.061),(-.084,.084)]:
            loft([(y,r,r),(y+.018,r,r)],gold)
        orb(0,-.32,0,.058,.084,.065,skin if job in (2,3) else ink)
        orb(-s*.042,-.316,-.038,.027,.042,.031,skin if job in (2,3) else leather)

def equipment():
    joint('weapon','elbow_l' if job>=3 else 'elbow_r',0,-.321,0)
    if job==0:
        line((0,-.86,0),(0,.88,0),.023,ink)
        gem(0,.91,0,.068,.194,.038,silver)
        gem(0,.866,-.03,.035,.08,.012,jewel)
        joint('offhand','elbow_l',0,-.32,-.088)
        for z,r,c in [(0,1,gold),(-.035,.91,base),(-.069,.68,silver)]:
            loft([(-.55*r,0,0,0,z),(.055*r,.36*r,.085,0,z),(.394*r,.282*r,.057,0,z),(.494*r,.001,.001,0,z)],c,8)
        gem(0,.021,-.17,.122,.18,.048,jewel)
    if job==1:
        line((0,-.17,0),(0,.143,0),.026,leather)
        loft([(.1,.053,.021),(.224,.091,.029),(.988,.055,.018),(1.2,0,0)],silver,4)
        for s in [-1,1]:
            line((0,.14,0),(s*.193,.073,0),.047,gold,.009)
            gem(0,.524,s*.023,.024,.328,.012,base)
        gem(0,.15,0,.067,.098,.053,jewel)
    if job==2:
        line((0,-.42,0),(0,.42,0),.009,leather)
        gem(0,.42,0,.036,.073,.016,silver)
        joint('offhand','elbow_l',0,-.32,0)
        for s in [-1,1]:
            line((0,0,0),(0,s*.36,.056),.029,leather,.04)
            line((0,s*.36,.056),(0,s*.65,.196),.041,gold,.009)
            line((0,s*.65,.196),(0,0,.196),.004,white)
            gem(0,s*.35,.024,.04,.135,.032,base)
    if job==3:
        for x,y in [(0,1),(0,-1),(-1,0),(1,0)]:
            gem(x*.118,.314+y*.118,0,.073 if x else .049,.047 if x else .085,.028,gold)
            gem(x*.118,.314+y*.118,0,.047 if x else .029,.026 if x else .057,.04,jewel)
        orb(0,.314,0,.045,.045,.045,jewel)
    if job==4:
        line((0,-.86,0),(0,.712,0),.023,base)
        gem(0,.805,0,.095,.204,.075,jewel)
        for s in [-1,1]:
            def point(t):
                return (.229*math.cos(t),.81+.177*math.sin(t),s*.134*math.cos(t))
            for i in range(24):
                line(point(i*math.pi/12),point((i+1)*math.pi/12),.014,gold)
        for y in [-.82,.5,.632]:
            gem(0,y,0,.044,.087,.044,gold)

def export(name):
    blob=bytearray()
    views,acc,meshes,tree=[],[],[],[]
    idx={}
    def store(data,kind):
        start=len(blob)
        blob.extend(data.tobytes())
        views.append(dict(buffer=0,byteOffset=start,byteLength=data.nbytes))
        a=dict(bufferView=len(views)-1,componentType=5125 if kind=='SCALAR' else 5126,
               count=len(data),type=kind)
        if kind=='VEC3': a.update(min=data.min(axis=0).tolist(),max=data.max(axis=0).tolist())
        acc.append(a)
        return len(acc)-1
    for key,(parent,pos,parts) in nodes.items():
        if parent: tree[idx[parent]].setdefault('children',[]).append(len(tree))
        idx[key]=len(tree)
        tree.append(dict(name=key,translation=pos))
        if not parts: continue
        attrs={}
        for j,(attr,kind) in enumerate(zip(['POSITION','NORMAL','COLOR_0','TEXCOORD_0'],['VEC3','VEC3','VEC4','VEC2'])):
            attrs[attr]=store(np.concatenate([p[j] for p in parts]).astype('<f4'),kind)
        offsets=np.cumsum([0]+[len(p[0]) for p in parts])
        ids=np.concatenate([p[4]+offset for p,offset in zip(parts,offsets)]).flatten()
        tree[-1]['children']=[len(tree)]
        tree.append(dict(name='mesh_'+key,mesh=len(meshes)))
        meshes.append(dict(primitives=[dict(attributes=attrs,indices=store(ids.astype('<u4'),'SCALAR'))]))
    doc=dict(asset=dict(version='2.0'),scenes=[dict(nodes=[0])],scene=0,nodes=tree,meshes=meshes,
             buffers=[dict(byteLength=len(blob))],bufferViews=views,accessors=acc)
    raw=json.dumps(doc,separators=(',',':')).encode()
    raw+=b' '*(-len(raw)%4)
    (OUT/(name+'.glb')).write_bytes(struct.pack('<4sIIII',b'glTF',2,28+len(raw)+len(blob),len(raw),0x4e4f534a)+raw+struct.pack('<II',len(blob),0x004e4942)+blob)

for female in [False, True]:
    for job,(name,base,accent,jewel) in enumerate(jobs):
        nodes={}
        outfit()
        head()
        limbs()
        equipment()
        export(('f_' if female else 'm_')+name)

"""Unity costume geometry, in the source rig's local coordinates (metres)."""
import math
import numpy as np

# enamel, lining, trim, jewel
styles = {
    'tank': ('e1ecff','284582','ffcf73','54eaff'),
    'warrior': ('29283d','bd2840','ffbf74','ff6f36'),
    'archer': ('155942','fff1cf','f6bb51','adf765'),
    'support': ('fff4db','148787','efb95f','67fafa'),
    'mage': ('28234e','6945a6','dadfff','dc84ff')
}


def tailor(model,part,pos,norm,col,uv,ids):
    sex,role=model.split('_')
    base,lining,trim,stone=styles[role]
    heavy=role in ('warrior','tank')
    if part=='head':
        # A little more room for expressions at a phone's viewing distance.
        pos=[(x*1.17,y*1.13-.014,z*1.15) for x,y,z in pos]
    if part=='tail':
        pos=[(x*1.14+.05*math.sin(7*y),y+.045,z+.016) for x,y,z in pos]
    if part=='body':
        pos=[(x*.9,y-.044,z*.92) if y>.49 and abs(z)>.068 and y<.62 else (x,y,z)
             for x,y,z in pos]
    verts=list(pos)
    normals=list(norm)
    colors=list(col)
    coords=list(uv)
    triangles=list(ids)

    def sheet(grid,colour,gloss=.15):
        g=np.array(grid,float)
        rows,cols,_=g.shape
        nr=np.cross(np.gradient(g,axis=0),np.gradient(g,axis=1))
        nr/=np.maximum(.00001,np.linalg.norm(nr,axis=2,keepdims=True))
        start=len(verts)
        for i in range(rows):
            for j in range(cols):
                verts.append(g[i,j])
                normals.append(nr[i,j])
                rgb=np.array(list(bytes.fromhex(colour)))/255
                colors.append((*rgb,1))
                coords.append((-gloss,0))
                if i and j:
                    k=start+i*cols+j
                    triangles.extend((v,) for v in (k-cols-1,k-1,k-cols,k-cols,k-1,k))

    def dart(a,b,width,depth,colour):
        a,b=np.array(a),np.array(b)
        v=b-a
        x=np.cross(v,[0,0,1])
        x/=max(.001,np.linalg.norm(x))
        z=np.cross(x,v)
        z/=max(.001,np.linalg.norm(z))
        sheet([[a+v*t+r*(width*x*math.cos(q)+depth*z*math.sin(q))
                for q in np.linspace(0,math.tau,5)]
               for t,r in ((0,.015),(.38,1),(1,.01))],colour,.87)

    if part=='cloth':
        # Two silk panels with an open front, scalloped hem, folds and inlaid motifs.
        # Keep the quiver behind the archer's shoulder.
        triangles=[triangles[i+k] for i in range(0,len(ids),3)
                   if role=='archer' and max(pos[ids[i+j][0]][1] for j in range(3))>.03
                   for k in range(3)]
        length=dict(tank=.77,warrior=.76,archer=.54,support=.84,mage=.9)[role]
        for s in [-1,1]:
            def point(t,u,layer):
                a=.63+2.49*u
                pleat=.013*math.sin(u*math.pi*9)*t
                radius=.19+.16*t+pleat+layer
                z=.14+.11*t+pleat+layer
                y=.024-t*length*(.72+.28*u+.095*math.cos(4*math.pi*u))
                return (s*radius*math.sin(a), y,.15*t*t-z*math.cos(a))
            def panel(ts,us,layer,color):
                sheet([[point(t,u,layer) for u in (us if s<0 else us[::-1])] for t in ts],color)
            samples=np.linspace(0,1,33)
            panel(np.linspace(0,1,11),samples,0,lining)
            panel(np.linspace(0,.95,11),np.linspace(.09,.93,29),.006,base)
            for t in [.87,.959]:
                panel([t,t+.013],samples,.013,trim)
            for u in [.08,.92]:
                panel(np.linspace(0,.97,11),[u,u+.014],.013,trim)
            for u in [.25,.62,.81]:
                for d in [-1,1]:
                    sheet([[point(.49+.34*t,u+d*.082*math.sin(math.pi*t)+w,.017)
                            for w in [0,.011]] for t in np.linspace(0,1,12)],trim,.7)
                dart(point(.77,u,.019),point(.55,u,.019),.024,.014,trim)
                dart(point(.71,u,.035),point(.62,u,.035),.015,.011,stone)
    elif part=='body':
        # Replace the thick cylindrical front tabs with tapered cloth.
        triangles=[ids[i+k] for i in range(0,len(ids),3)
                   if min(pos[ids[i+j][0]][1] for j in range(3))>-.17 for k in range(3)]
        hem=dict(tank=.68,warrior=.4,archer=.25,support=.62,mage=.58)[role]
        for s in [-1,1]:
            def flap(t,u):
                return (s*(.009+.043*t+u*(.15+.042*t)),.003-t*(hem-.19*u),
                        -.151-.11*t+.053*u*u)
            sheet([[flap(t,u) for u in np.linspace(0,1,7)] for t in np.linspace(0,1,9)],base)
            for u in [.05,.87]:
                sheet([[(x,y,z-.006) for x,y,z in [flap(t,u),flap(t,u+.05)]]
                       for t in np.linspace(0,1,9)],trim,.7)
            for z in [-1,1]:
                for k in range(3):
                    dart((.009*s,.27-k*.04,z*.174),(.18*s,.415-k*.045,z*.104),.018,.012,trim if k!=1 else lining)
                dart((0,.27,z*.174),(.135*s,.52,z*.093),.043,.025,base)
                dart((0,.27,z*.197),(.119*s,.478,z*.12),.009,.009,trim)
            # hip-mounted ribbons
            for k in range(2):
                sheet([[(s*(.175+t*.13+w),-.56*t+.016*k,.038+.24*t*t+k*.09)
                        for w in [0,.037*(1-t*t)+.002]] for t in np.linspace(0,1,10)],lining)
    elif part.startswith('arm_'):
        s=1 if part.endswith('r') else -1
        radius={'tank':.154,'warrior':.126,'archer':.092,'support':.10,'mage':.108}[role]
        for i in range(2 if heavy else 1):
            def scale(t,a):
                r=radius*(1.18-.13*i+.12*t)
                return (s*(r*math.sin(a)+.021),.061-.066*i-t*(.116-.043*math.sin(a)),r*math.cos(a))
            for t0,t1,c in [(0,.9,base if i!=1 else lining),(.9,1,trim)]:
                sheet([[scale(t,a) for a in np.linspace(-.42,3.56,16)] for t in [t0,t1]],c,.68)
        dart((s*.04,-.046,0),(s*(radius+.086),.109,0),.04,.047,trim)
    elif part.startswith('knee_'):
        for s in [-1,1]:
            dart((0,-.338,-.077),(s*.078,-.074,-.071),.018,.016,trim)
            dart((s*.078,-.172,.062),(0,-.31,.067),.013,.012,trim)
    elif part=='head':
        # Keep the illustrated eyes exposed. Add locks framing the cheeks and temples.
        for s in [-1,1]:
            hair=['674043','412634','8f5341'] if sex=='f' else ['e1dcf8','b8afd2','fff8ef']
            for j in range(7):
                a=.34+j*.21
                x,z=s*math.cos(a),math.sin(a)
                end=.018+.063*math.sin(j*3.9)
                sheet([[(x*r+s*.047*math.sin(t)*w,z0+.032*w,z*r+.032+.042*math.cos(t)*w)
                        for t in np.linspace(0,math.tau,10)]
                       for z0,r,w in [(end,.2,.02),(.165,.173,1),(.251,.157,1.33),(.354,.098,.98),(.4,.045,.08)]],hair[j%3],.44)
            for k in range(3):
                dart((s*(.099+k*.018),.232,-.094+k*.042),
                     (s*(.12+k*.021),.008+.022*k,-.091+k*.047),.032,.027,hair[k])
            dart((s*.141,.074,-.019),(s*.144,.006,-.023),.012,.013,stone)
    return verts,normals,colors,coords,triangles

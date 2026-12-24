"""Unity costume geometry, in the source rig's local coordinates (metres)."""
import math
import numpy as np
from unity_portrait import portrait, tunic, sleeve, glove, boot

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
    if part in ('head','tail'):
        return portrait(sex=='f',part=='tail')
    if part.startswith('arm_'):
        return sleeve(sex=='f',role,1 if part.endswith('r') else -1,base,lining,trim)
    if part.startswith('elbow_'):
        return glove(sex=='f',1 if part.endswith('r') else -1,role,base,lining,trim)
    if part.startswith('knee_'):
        verts,normals,colors,coords,triangles=boot(sex=='f',role,base,trim)
    elif part=='body':
        verts,normals,colors,coords,triangles=tunic(sex=='f',role,trim,stone)
    else:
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
        # A separate, draped shoulder mantle. No face or collar artwork on the back.
        def cape(t,u,h=0):
            width=(.215 if sex=='m' else .182)+.01*t
            return (u*width,.486-.395*t+.12*t*abs(u),
                    .084+.094*math.sin(t*2.3)+.01*math.cos(12*u)*t-.058*u*u+h)
        def mantle(t0,t1,color,layer):
            sheet([[cape(t,u,layer) for u in np.linspace(-1,1,31)]
                   for t in np.linspace(t0,t1,12)],color)
        mantle(0,1,base,0)
        mantle(.77,.95,lining,.005)
        mantle(.94,.965,trim,.008)
        for side in [-1,1]:
            for i in range(3):
                dart(cape(.68-.105*i,0,.013),cape(.29-.082*i,side*(.77-i*.14),.015),
                     .016,.013,trim)
        dart(cape(.77,0,.022),cape(.13,0,.02),.046,.038,trim)
        dart(cape(.66,0,.058),cape(.31,0,.049),.028,.023,stone)
        hem=dict(tank=.68,warrior=.4,archer=.25,support=.62,mage=.58)[role]
        for s in [-1,1]:
            def flap(t,u):
                return (s*(.009+.043*t+u*(.15+.042*t)),.003-t*(hem-.19*u),
                        -.151-.11*t+.053*u*u)
            sheet([[flap(t,u) for u in np.linspace(0,1,7)] for t in np.linspace(0,1,9)],base)
            for u in [.05,.87]:
                sheet([[(x,y,z-.006) for x,y,z in [flap(t,u),flap(t,u+.05)]]
                       for t in np.linspace(0,1,9)],trim,.7)
            # hip-mounted ribbons
            for k in range(2):
                sheet([[(s*(.175+t*.13+w),-.56*t+.016*k,.038+.24*t*t+k*.09)
                        for w in [0,.037*(1-t*t)+.002]] for t in np.linspace(0,1,10)],lining)
    elif part.startswith('knee_'):
        for s in [-1,1]:
            dart((0,-.338,-.077),(s*.078,-.074,-.071),.018,.016,trim)
            dart((s*.078,-.172,.062),(0,-.31,.067),.013,.012,trim)
    return verts,normals,colors,coords,triangles

"""Pack only the rigid, tightly packed GLBs from avatars.py, without a plugin."""
from pathlib import Path
import json, shutil, struct
from unity_tailor import tailor

root = Path(__file__).resolve().parents[1]
out = root / 'Unity/Assets/Resources'
out.mkdir(parents=True, exist_ok=True)
shutil.copyfile(root/'Content/Prologue/moradores.png', out/'Moradores.png')

def convert(path):
    raw = path.read_bytes()
    size, = struct.unpack_from('<I', raw, 12)
    doc = json.loads(raw[20:20+size])
    data = raw[28+size:]
    def array(index, fmt):
        a = doc['accessors'][index]
        v = doc['bufferViews'][a['bufferView']]
        assert a['componentType'] == (5125 if fmt=='I' else 5126)
        start = v['byteOffset']
        values = list(struct.iter_unpack('<'+fmt, data[start:start+v['byteLength']]))
        assert len(values)==a['count']
        return values
    nodes = doc['nodes']
    joints = [n for n in nodes if 'mesh' not in n]
    buf = bytearray(struct.pack('<i', len(joints)))
    parents = {child:i for i,n in enumerate(joints) for child in n['children']}
    for i,n in enumerate(joints):
        name = n['name'].encode('ascii')
        x,y,z = n['translation']
        if n['name'] in ('arm_l','arm_r'):
            x*=.89
        if n['name']=='head':
            y=.589
        parent = parents.get(nodes.index(n),-1)
        assert -1 <= parent < i and (parent>=0 or i==0)
        buf += bytes([len(name)]) + name + struct.pack('<i3f',parent,x,y,-z)
        meshes = [nodes[k]['mesh'] for k in n['children'] if 'mesh' in nodes[k]]
        if not meshes:
            buf += struct.pack('<ii',0,0)
            continue
        p = doc['meshes'][meshes[0]]['primitives'][0]
        a = p['attributes']
        pos,normal,color,uv = [array(a[key],fmt) for key,fmt in
            [('POSITION','fff'),('NORMAL','fff'),('COLOR_0','ffff'),('TEXCOORD_0','ff')]]
        ids = array(p['indices'],'I')
        pos,normal,color,uv,ids = tailor(path.stem,n['name'],pos,normal,color,uv,ids)
        assert max(ids)[0]<len(pos)<65535 and len(ids)%3==0
        buf += struct.pack('<ii',len(pos),len(ids))
        for (x,y,z),(nx,ny,nz),c,(u,v) in zip(pos,normal,color,uv,strict=True):
            buf += struct.pack('<12f',x,y,-z,nx,ny,-nz,*c,u,1-v)
        for index, in ids:
            buf += struct.pack('<H',index)
    (out/(path.stem+'.bytes')).write_bytes(buf)

for path in sorted((root/'Content/Avatars').glob('*.glb')):
    convert(path)

# Transcode the existing WebP frames for Unity's built-in texture importer.
import subprocess
import uuid
for key in ('freixo','veyr','generais','ruinas','selo'):
    target=out/(key+'.png')
    source=root/'Content/Prologue'
    if (source/target.name).exists():
        shutil.copyfile(source/target.name,target)
    else:
        subprocess.run(['ffmpeg','-loglevel','error','-y','-i',str(source/(key+'.webp')),
                        '-frames:v','1',str(target)],check=True)
    meta=Path(str(target)+'.meta')
    if not meta.exists():
        settings=(out/'Moradores.png.meta').read_text().splitlines()
        settings[1]='guid: '+uuid.uuid5(uuid.NAMESPACE_URL,'project-x/freixo/Assets/Resources/'+target.name).hex
        meta.write_text('\n'.join(settings)+'\n')

for key in ('Stone','Tiles'):
    target=out/(key+'.png')
    shutil.copyfile(root/'Content/StageArt'/target.name,target)
    meta=Path(str(target)+'.meta')
    if not meta.exists():
        settings=(out/'Moradores.png.meta').read_text().splitlines()
        settings[1]='guid: '+uuid.uuid5(uuid.NAMESPACE_URL,'project-x/freixo/Assets/Resources/'+target.name).hex
        meta.write_text('\n'.join(settings)+'\n')

for key in ('homem','mulher'):
    target=out/(key+'.png')
    shutil.copyfile(root/'Docs/ArtDirection/Concepts'/target.name,target)
    meta=Path(str(target)+'.meta')
    if not meta.exists():
        settings=(out/'Moradores.png.meta').read_text().splitlines()
        settings[1]='guid: '+uuid.uuid5(uuid.NAMESPACE_URL,'project-x/freixo/Assets/Resources/'+target.name).hex
        meta.write_text('\n'.join(settings)+'\n')

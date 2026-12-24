using UnityEngine;
using System.Collections.Generic;

namespace Freixo
{
    public sealed class Grove : MonoBehaviour
    {
        // Bound by FreixoBuild. No default primitive material or optional colliders in the player.
        [SerializeField] Mesh cube, sphere, cylinder, capsule;
        [SerializeField] Material village;
        public bool HasAssets => cube && sphere && cylinder && capsule && village && village.shader;
#if UNITY_EDITOR
        public void Bind(Mesh box,Mesh ball,Mesh trunk,Mesh body,Material material)
        {
            cube=box;
            sphere=ball;
            cylinder=trunk;
            capsule=body;
            village=material;
        }
#endif
        Mesh Shape(PrimitiveType type)
        {
            switch(type)
            {
                case PrimitiveType.Cube: return cube;
                case PrimitiveType.Sphere: return sphere;
                case PrimitiveType.Cylinder: return cylinder;
                case PrimitiveType.Capsule: return capsule;
                default: throw new System.ArgumentOutOfRangeException(nameof(type));
            }
        }
        readonly Dictionary<int,Material> palette=new Dictionary<int,Material>();
        public Transform Piece(PrimitiveType type,Vector3 pos,Vector3 size,int color,Transform parent=null,bool solid=false)
        {
            var go=new GameObject(type.ToString());
            go.AddComponent<MeshFilter>().sharedMesh=Shape(type);
            go.transform.SetParent(parent?parent:transform,false);
            go.transform.localPosition=pos;
            go.transform.localScale=size;
            if(solid) go.AddComponent<BoxCollider>();
            if(!palette.TryGetValue(color,out var mat))
            {
                mat=new Material(village);
                mat.color=new Color32((byte)(color>>16),(byte)(color>>8),(byte)color,255);
                mat.enableInstancing=true;
                if(color==0xd2b88a || color==0xac533d)
                {
                    bool road=color==0xd2b88a;
                    mat.SetTexture("_BaseMap",Resources.Load<Texture2D>(road?"Stone":"Tiles"));
                    mat.SetTextureScale("_BaseMap",road?new Vector2(1.6f,14):new Vector2(3,1.3f));
                    mat.color=road?new Color(1.22f,1.23f,1.21f):new Color(.85f,.96f,.93f);
                }
                palette.Add(color,mat);
            }
            go.AddComponent<MeshRenderer>().sharedMaterial=mat;
            return go.transform;
        }
        Mesh meadow;
        Material leaves;
        void OnDestroy()
        {
            if(meadow)Destroy(meadow);
            if(leaves)Destroy(leaves);
            foreach(var mat in palette.Values) Destroy(mat);
        }
        // Both verges share a single mesh and material, with wind in the vertex shader.
        void Verges()
        {
            var rng=new System.Random(712);
            var v=new List<Vector3>();
            var c=new List<Color32>();
            var indices=new List<int>();
            var green=new Color32(47,104,73,255);
            var tips=new[]{new Color32(180,203,90,255),new Color32(113,175,80,255),new Color32(155,202,111,255)};
            var flowers=new[]{new Color32(255,232,159,255),new Color32(255,179,167,255),new Color32(212,189,255,255)};
            for(int i=0;i<3200;i++)
            {
                float z=(float)rng.NextDouble()*38-19;
                float x=2.36f+.18f*Mathf.Sin(z*2.3f)+(float)rng.NextDouble()*2.55f;
                if(Mathf.Abs(Mathf.Repeat(z+5.5f,11)-5.5f)<.92f) continue;
                var p=new Vector3(i%2==0?x:-x,-.012f,z);
                float h=.09f+.22f*(float)rng.NextDouble();
                var tip=tips[rng.Next(3)];
                for(int k=0;k<3;k++)
                {
                    float a=k*2.1f+i;
                    var d=new Vector3(Mathf.Sin(a),0,Mathf.Cos(a));
                    int n=v.Count;
                    v.Add(p-d*.047f);v.Add(p+d*.047f);v.Add(p+Vector3.up*h+d*.13f);
                    c.Add(green);c.Add(green);c.Add(tip);
                    indices.Add(n);indices.Add(n+1);indices.Add(n+2);
                }
                if(i%8!=0)continue;
                var petal=flowers[rng.Next(3)];
                p+=Vector3.up*(h+.018f);
                for(int k=0;k<5;k++)
                {
                    float a=k*1.256637f;
                    var d=new Vector3(Mathf.Cos(a),.45f,Mathf.Sin(a));
                    var tangent=new Vector3(-d.z,0,d.x)*.028f;
                    int n=v.Count;
                    v.Add(p);v.Add(p+d*.07f-tangent);v.Add(p+d*.07f+tangent);
                    c.Add(new Color32(255,163,61,255));c.Add(petal);c.Add(petal);
                    indices.Add(n);indices.Add(n+1);indices.Add(n+2);
                }
            }
            meadow=new Mesh();
            meadow.SetVertices(v);meadow.SetColors(c);meadow.SetTriangles(indices,0);
            var grass=new GameObject("Margens do caminho");
            grass.AddComponent<MeshFilter>().sharedMesh=meadow;
            leaves=new Material(Resources.Load<Shader>("Meadow"));
            grass.AddComponent<MeshRenderer>().sharedMaterial=leaves;
        }
        Transform helm,blade;
        public void Telegraph(float remaining,float stagger)
        {
            float lift=remaining>0?1-remaining/.8f:0;
            helm.localPosition=Vector3.up*(.046f*Mathf.Sin(Time.time*3)+stagger*.1f);
            helm.localRotation=Quaternion.Euler(-stagger*23,20*lift,0);
            blade.localRotation=Quaternion.Euler(15+lift*107,-12,19);
        }
        public Transform Sentinel()
        {
            var e=new GameObject("Sentinela do cerco").transform;
            helm=new GameObject("Armadura").transform;
            helm.SetParent(e,false);
            const PrimitiveType box=PrimitiveType.Cube;
            Piece(PrimitiveType.Capsule,Vector3.up*1.14f,new Vector3(.88f,.70f,.85f),0x302745,helm);
            Piece(box,new Vector3(0,1.04f,.43f),new Vector3(.24f,.24f,.07f),0xf37c48,helm).Rotate(0,0,45);
            Piece(box,new Vector3(0,1.72f,.27f),new Vector3(.73f,.12f,.55f),0xae7848,helm);
            blade=new GameObject("Cutelo").transform;
            blade.SetParent(helm,false);
            blade.localPosition=new Vector3(.7f,.78f,.4f);
            Piece(box,new Vector3(0,0,.59f),new Vector3(.14f,.28f,1.38f),0x493953,blade);
            Piece(box,new Vector3(0,-.14f,.68f),new Vector3(.13f,.044f,1.21f),0xff9452,blade);
            Piece(PrimitiveType.Cube,new Vector3(0,1.55f,.47f),new Vector3(.56f,.09f,.1f),0xff5930,helm);
            for(int s=-1;s<=1;s+=2)
            {
                Piece(box,new Vector3(.63f*s,1.37f,0),new Vector3(.64f,.28f,.69f),0x392742,helm).Rotate(0,0,s*20);
                Piece(box,new Vector3(.63f*s,1.27f,0),new Vector3(.69f,.05f,.7f),0xe6a362,helm).Rotate(0,0,s*20);
                Piece(box,new Vector3(.21f*s,.47f,0),new Vector3(.31f,.68f,.45f),0x392742,helm).Rotate(0,0,s*10);
                Piece(PrimitiveType.Cube,new Vector3(.65f*s,1,0),new Vector3(.43f,.68f,.5f),0x614268,helm).Rotate(0,0,s*14);
                Piece(PrimitiveType.Cube,new Vector3(.32f*s,1.96f,0),new Vector3(.14f,.56f,.2f),0xc58e49,helm).Rotate(0,0,-s*23);
            }
            return e;
        }
        // Hide only scenery on the sight line. Never disable a collider or move
        // the orthographic camera through a roof (moving it closer cannot zoom).
        sealed class Obstacle
        {
            readonly Renderer[] faces;
            readonly Bounds bounds;
            bool hidden;

            public Obstacle(Transform group)
            {
                faces=group.GetComponentsInChildren<Renderer>();
                var box=faces[0].bounds;
                for(int i=1;i<faces.Length;i++)box.Encapsulate(faces[i].bounds);
                box.Expand(.26f);
                bounds=box;
            }
            public void SetHidden(bool value)
            {
                if(hidden==value)return;
                hidden=value;
                foreach(var face in faces)face.forceRenderingOff=hidden;
            }
            public bool Blocks(Sight sight)
            {
                return sight.length>0 && bounds.IntersectRay(sight.ray,out float hit) && hit<sight.length;
            }
        }
        struct Sight
        {
            public Ray ray;
            public float length;
            public Sight(Camera camera,Vector3 target)
            {
                var point=camera.WorldToViewportPoint(target);
                ray=camera.ViewportPointToRay(point);
                length=point.z>0 && point.x>=0 && point.x<=1 && point.y>=0 && point.y<=1
                    ? Vector3.Distance(ray.origin,target):0;
            }
        }
        readonly List<Obstacle> obstacles=new List<Obstacle>();
        public void RestoreVisibility()
        {
            foreach(var item in obstacles)item.SetHidden(false);
        }
        public void Reveal(Camera camera,Vector3 player,Vector3 enemy,bool combat)
        {
            var head=new Sight(camera,player+Vector3.up*1.85f);
            var body=new Sight(camera,player+Vector3.up);
            var feet=new Sight(camera,player+Vector3.up*.12f);
            var foe=combat?new Sight(camera,enemy+Vector3.up*1.3f):default(Sight);
            foreach(var item in obstacles)
                item.SetHidden(item.Blocks(head)||item.Blocks(body)||item.Blocks(feet)||item.Blocks(foe));
        }
        void Canopy(Transform t) => obstacles.Add(new Obstacle(t));
        public void Plant()
        {
            const PrimitiveType box=PrimitiveType.Cube;
            Piece(box,Vector3.down*.16f,new Vector3(100,.3f,100),0x81b360);
            Piece(box,new Vector3(0,-.05f,0),new Vector3(5,.1f,46),0xd2b88a);
            Verges();
            var rng=new System.Random(37);
            for(int s=-1;s<=1;s+=2)
            {
                for(int i=-1;i<=1;i++)
                {
                    var h=new GameObject("Casa").transform;
                    h.position=new Vector3((7+.35f*Mathf.Abs(i))*s,0,i*11);
                    h.Rotate(0,-s*90+i*5,0);
                    Piece(box,new Vector3(0,.25f,2),new Vector3(6,.5f,.25f),0x87766a,h);
                    Piece(box,new Vector3(0,2.65f,2.12f),new Vector3(6.4f,.2f,.23f),0x614438,h);
                    Piece(box,new Vector3(0,2.29f,2.45f),new Vector3(2,.14f,1.25f),0x70412d,h).Rotate(14,0,0);
                    Piece(box,new Vector3(1.8f,4.33f,-.55f),new Vector3(.66f,2,.64f),0x8d7564,h);
                    Piece(box,new Vector3(1.8f,5.31f,-.55f),new Vector3(.82f,.19f,.8f),0x55473d,h);
                    Piece(box,Vector3.up*1.6f,new Vector3(6,3.2f,4),0xffe0ae,h,true);
                    Piece(box,new Vector3(0,1,2.04f),new Vector3(1.25f,2,.16f),0x70412d,h);
                    for(int d=-1;d<=1;d+=2)
                    {
                        Piece(box,new Vector3(0,3.85f,d*1.24f),new Vector3(6.8f,.28f,3.1f),i==0?0x397681:0xac533d,h,true).Rotate(d*30,0,0);
                        Piece(box,new Vector3(d*.75f,1.15f,2.16f),new Vector3(.17f,2.3f,.19f),0x654937,h);
                        Piece(box,new Vector3(d*2,1.65f,2.13f),new Vector3(1.25f,.09f,.11f),0x70412d,h);
                        Piece(box,new Vector3(d*2,1.65f,2.13f),new Vector3(.09f,1.22f,.11f),0x70412d,h);
                        Piece(box,new Vector3(d*2,1.07f,2.19f),new Vector3(1.35f,.13f,.33f),0x70412d,h);
                        Piece(box,new Vector3(d*2,1.65f,2.05f),new Vector3(1,1,.15f),0xffb94e,h);
                        Piece(box,new Vector3(d*2.9f,1.6f,2.05f),new Vector3(.22f,3.2f,.2f),0x694632,h);
                    }
                    Piece(box,Vector3.up*3.52f,new Vector3(5.96f,1.84f,1.84f),0x86583e,h).Rotate(45,0,0);
                    obstacles.Add(new Obstacle(h));
                }
                for(int i=-1;i<=1;i+=2)
                {
                    var pos=new Vector3(6.6f*s,0,5.5f*i);
                    Piece(PrimitiveType.Cylinder,pos+Vector3.up*2.42f,new Vector3(.72f,2.5f,.72f),0x624637);
                    for(int j=0;j<7;j++)
                    {
                        float a=j*2.4f;
                        var center=pos+new Vector3(2*Mathf.Sin(a),4.5f+j*.42f,1.6f*Mathf.Cos(a));
                        Canopy(Piece(PrimitiveType.Sphere,center,new Vector3(5.4f,3.4f,4.5f),j<3?0x357554:j<5?0x68a759:0x9ac55d));
                    }
                }
                for(int i=0;i<32;i++)
                {
                    var p=new Vector3(s*(11+rng.Next(16)),0,rng.Next(-25,26));
                    if(i<10) p=new Vector3(rng.Next(-11,12),0,s*(19+rng.Next(6)));
                    float height=3+rng.Next(4);
                    Piece(PrimitiveType.Cylinder,p+Vector3.up*height/2,new Vector3(.7f,height/2,.7f),0x714836);
                    Canopy(Piece(PrimitiveType.Sphere,p+Vector3.up*height,new Vector3(5,4,5),i%2==0?0x317f64:0x61a54f));
                }
            }
        }
    }
}

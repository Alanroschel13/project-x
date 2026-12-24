using System.IO;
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
                palette.Add(color,mat);
            }
            go.AddComponent<MeshRenderer>().sharedMaterial=mat;
            return go.transform;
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
        public struct Site
        {
            public Vector3 position;
            public string name, story;
        }
        public Site[] Sites {get; private set;}
        public Texture2D Chart {get; private set;}
        const int Width=641;
        readonly float[] elevation=new float[Width*Width];
        byte[] walk;
        readonly Material[] layers=new Material[5];
        readonly List<Mesh> sectors=new List<Mesh>();
        static string ReadText(BinaryReader reader) =>
            System.Text.Encoding.UTF8.GetString(reader.ReadBytes(reader.ReadInt32()));

        public void Plant()
        {
            var shader=Resources.Load<Shader>("Landscape");
            Chart=Resources.Load<Texture2D>("Atlas");
            var ground=Resources.Load<Texture2D>("ValleyGround");
            var world=Resources.Load<TextAsset>("Valley");
            if(!shader || !shader.isSupported || !world || !ground || !Chart)
                throw new InvalidDataException("Recursos da ilha incompletos");
            for(int i=0;i<layers.Length;i++)
            {
                layers[i]=new Material(shader);
                layers[i].SetFloat("_Kind",i);
                layers[i].SetTexture("_Ground",ground);
            }
            using(var r=new BinaryReader(new MemoryStream(world.bytes)))
            {
                if(r.ReadInt32()!=Width)throw new InvalidDataException("Escala da ilha");
                Sites=new Site[r.ReadInt32()];
                for(int i=0;i<Sites.Length;i++)
                    Sites[i]=new Site{position=new Vector3(r.ReadSingle(),0,r.ReadSingle()),name=ReadText(r),story=ReadText(r)};
                System.Buffer.BlockCopy(r.ReadBytes(elevation.Length*4),0,elevation,0,elevation.Length*4);
                walk=r.ReadBytes(elevation.Length);
                for(int i=0;i<Sites.Length;i++)Sites[i].position.y=Height(Sites[i].position);
                int count=r.ReadInt32();
                for(int i=0;i<count;i++)ReadSector(r);
            }
            Resources.UnloadAsset(world);
        }
        void ReadSector(BinaryReader r)
        {
            int kind=r.ReadInt32(),n=r.ReadInt32(),length=r.ReadInt32();
            var positions=new Vector3[n];
            var colors=new Color32[n];
            var triangles=new int[length];
            for(int i=0;i<n;i++)
            {
                positions[i]=new Vector3(r.ReadSingle(),r.ReadSingle(),r.ReadSingle());
                colors[i]=new Color32(r.ReadByte(),r.ReadByte(),r.ReadByte(),r.ReadByte());
            }
            for(int i=0;i<length;i++)triangles[i]=r.ReadUInt16();
            var mesh=new Mesh{vertices=positions,colors32=colors,triangles=triangles};
            mesh.UploadMeshData(true);
            sectors.Add(mesh);
            var obj=new GameObject("Ilha "+kind);
            obj.transform.SetParent(transform,false);
            obj.AddComponent<MeshFilter>().sharedMesh=mesh;
            var renderer=obj.AddComponent<MeshRenderer>();
            renderer.sharedMaterial=layers[kind];
            renderer.shadowCastingMode=UnityEngine.Rendering.ShadowCastingMode.Off;
            renderer.receiveShadows=false;
        }
        float Height(Vector3 p)
        {
            float u=p.x*2+320,v=p.z*2+320;
            int x=(int)u,z=(int)v,i=z*Width+x;
            return Mathf.Lerp(Mathf.Lerp(elevation[i],elevation[i+1],u-x),
                Mathf.Lerp(elevation[i+Width],elevation[i+Width+1],u-x),v-z);
        }
        bool Can(float x,float z)
        {
            int a=Mathf.RoundToInt(x*2)+320,b=Mathf.RoundToInt(z*2)+320;
            return a>0 && a<Width-1 && b>0 && b<Width-1 && walk[a+Width*b]!=0;
        }
        public Vector3 Step(Vector3 p,Vector3 delta)
        {
            int steps=Mathf.Max(1,Mathf.CeilToInt(delta.magnitude/.18f));
            delta/=steps;
            for(int i=0;i<steps;i++)
            {
                if(Can(p.x+delta.x,p.z))p.x+=delta.x;
                if(Can(p.x,p.z+delta.z))p.z+=delta.z;
            }
            p.y=Height(p);
            return p;
        }
        public void RestoreVisibility()
        {
            Shader.SetGlobalVector("_Explorer",Vector4.zero);
            Shader.SetGlobalVector("_Opponent",Vector4.zero);
        }
        public void Reveal(Vector3 player,Vector3 enemy,bool combat)
        {
            Shader.SetGlobalVector("_Explorer",new Vector4(player.x,player.y+1,player.z,1));
            Shader.SetGlobalVector("_Opponent",new Vector4(enemy.x,enemy.y+1,enemy.z,combat?1:0));
        }
        void OnDestroy()
        {
            RestoreVisibility();
            foreach(var mesh in sectors)Destroy(mesh);
            foreach(var mat in layers)if(mat)Destroy(mat);
            foreach(var mat in palette.Values)Destroy(mat);
        }
    }
}

using System.Collections.Generic;
using System.IO;
using UnityEngine;

namespace Freixo
{
    public sealed class Avatar : MonoBehaviour
    {
        readonly Dictionary<string,Transform> parts=new Dictionary<string,Transform>();
        readonly List<Mesh> meshes=new List<Mesh>();
        static readonly string[] Files={"tank","warrior","archer","support","mage"};
        static Vector3 Read(BinaryReader r) => new Vector3(r.ReadSingle(),r.ReadSingle(),r.ReadSingle());
        float phase, stride;
        int job;
        public void Load(bool woman,int role,Material paint)
        {
            job=role;
            paint.SetTexture("_Wardrobe",Resources.Load<Texture2D>(woman?"mulher":"homem"));
            var asset=Resources.Load<TextAsset>((woman?"f_":"m_")+Files[job]);
            using(var r=new BinaryReader(new MemoryStream(asset.bytes)))
            {
                var joints=new Transform[r.ReadInt32()];
                for(int i=0;i<joints.Length;i++)
                {
                    var t=joints[i]=new GameObject(r.ReadString()).transform;
                    parts.Add(t.name,t);
                    int parent=r.ReadInt32();
                    t.SetParent(parent<0?transform:joints[parent],false);
                    t.localPosition=Read(r);
                    int count=r.ReadInt32(), size=r.ReadInt32();
                    if(count==0) continue;
                    var v=new Vector3[count];
                    var n=new Vector3[count];
                    var c=new Color[count];
                    var uv=new Vector2[count];
                    var ids=new int[size];
                    for(int k=0;k<count;k++)
                    {
                        v[k]=Read(r);
                        n[k]=Read(r);
                        c[k]=new Color(r.ReadSingle(),r.ReadSingle(),r.ReadSingle(),r.ReadSingle());
                        uv[k]=new Vector2(r.ReadSingle(),r.ReadSingle());
                    }
                    for(int k=0;k<size;k++) ids[k]=r.ReadUInt16();
                    var m=new Mesh {vertices=v,normals=n,colors=c,uv=uv,triangles=ids};
                    meshes.Add(m);
                    t.gameObject.AddComponent<MeshFilter>().sharedMesh=m;
                    t.gameObject.AddComponent<MeshRenderer>().sharedMaterial=paint;
                }
            }
        }
        void OnDestroy() { foreach(var m in meshes) Destroy(m); }
        int move, chain;
        float follow, previousYaw;
        bool initialized;
        public void AnimateStrike(int action,int combo)
        {
            move=action;
            chain=combo;
        }
        void Align(string name,Quaternion rotation)
        {
            var item=parts[name];
            item.rotation=transform.rotation*rotation;
        }
        public void Pose(float speed,float swing,float dodge=0)
        {
            float dt=Time.deltaTime;
            float turn=initialized?Mathf.DeltaAngle(previousYaw,transform.eulerAngles.y):0;
            initialized=true;
            previousYaw=transform.eulerAngles.y;
            follow=Mathf.Lerp(follow,Mathf.Clamp(turn*2,-23,23),1-Mathf.Exp(-10*dt));
            phase+=dt*speed*3.1f;
            stride=Mathf.MoveTowards(stride,Mathf.Clamp01(speed/4),dt*6);
            float wave=Mathf.Sin(phase)*stride;
            float t=1-swing;
            float wind=Mathf.Sin(Mathf.PI*Mathf.Clamp01(t/.38f));
            float hit=Mathf.Sin(Mathf.PI*Mathf.Clamp01((t-.19f)/.81f));
            float breath=Mathf.Sin(Time.time*2.65f);
            float sign=chain==1?-1:1;
            float twist=job==1?sign*(wind*36-hit*61):job==2?-34*hit:job==0?-21*hit:28*hit;
            if(move>=2) twist=0;
            float duck=Mathf.Sin(dodge*Mathf.PI);
            float weight=(1-stride)*.017f;
            parts["body"].localPosition=new Vector3(weight,1.08f+.008f*breath-.034f*wave*wave-.07f*wind-.22f*duck,.065f*hit);
            parts["body"].localRotation=Quaternion.Euler(stride*11+duck*34+hit*8,9*wave+twist-8*(1-stride),wave*3-follow*.35f);
            parts["head"].localRotation=Quaternion.Euler(-stride*7-3*breath,-wave*6-twist*.7f+6,-2*wave);
            parts["cloth"].localRotation=Quaternion.Euler(12*stride+breath*3+7*wave*wave,-twist*.57f-follow,4*wave);
            if(parts.TryGetValue("tail",out var tail))
                tail.localRotation=Quaternion.Euler(12*stride+3*breath+6*wave,follow,9*wave+follow);
            foreach(int side in Sides)
            {
                string s=side==1?"r":"l";
                float a=wave*side;
                float knee=Mathf.Max(0,-Mathf.Cos(phase)*side)*stride*64;
                parts["leg_"+s].localRotation=Quaternion.Euler(a*38-knee*.33f-side*(4+hit*23)*(1-stride)-duck*32,side*9,side*(4+duck*9));
                parts["knee_"+s].localRotation=Quaternion.Euler(knee+duck*64+wind*11,0,0);
                bool right=side>0;
                float lift=0,bend=0,spread=0;
                if(job==0){ lift=right?hit*70:wind*45; bend=right?32*wind:21; }
                if(job==1){ lift=right?wind*66+hit*77:-hit*32; spread=right?wind*45-hit*14:hit*25; }
                if(job==2){ lift=right?hit*31:hit*76; bend=right?hit*87:0; spread=right?hit*58:0; }
                if(job>=3){ lift=(right?74:51)*hit+wind*24; spread=hit*(job==3?42:24); }
                if(move>=2){lift=hit*(move==2?118:63);spread=hit*27;}
                parts["arm_"+s].localRotation=Quaternion.Euler(a*31-9-lift+breath*2,0,side*(10+spread+duck*25));
                parts["elbow_"+s].localRotation=Quaternion.Euler(-21-30*stride-bend+lift*.16f,0,0);
            }
            switch(job)
            {
                case 0:
                    Align("weapon",Quaternion.Euler(8+82*hit-22*wind,0,-9));
                    Align("offhand",Quaternion.Euler(-10,-19,4));
                    break;
                case 1:
                    Align("weapon",Quaternion.Euler(124-97*wind-39*hit-31*stride,sign*(62*wind-54*hit),-23+12*wave));
                    break;
                case 2:
                    Align("offhand",Quaternion.Euler(7+stride*28,55*(1-hit),17*(1-hit)));
                    Align("weapon",Quaternion.Euler(82,32*(1-hit),0));
                    break;
                case 3:
                    Align("weapon",Quaternion.Euler(0,Time.time*40,breath*9));
                    break;
                default:
                    Align("weapon",Quaternion.Euler(5+hit*53-28*wind-30*stride,0,17));
                    break;
            }
        }
        static readonly int[] Sides={1,-1};
    }
}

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
        public void Pose(float speed,float swing)
        {
            phase+=Time.deltaTime*speed*4.1f;
            stride=Mathf.MoveTowards(stride,Mathf.Clamp01(speed/4),Time.deltaTime*7);
            float wave=Mathf.Sin(phase)*stride;
            float hit=Mathf.Sin(swing*Mathf.PI);
            float breath=Mathf.Sin(Time.time*2.8f);
            parts["body"].localPosition=Vector3.up*(1.08f+.009f*breath+.035f*Mathf.Abs(wave));
            parts["body"].localRotation=Quaternion.Euler(stride*9,10*wave+hit*48,0);
            parts["head"].localRotation=Quaternion.Euler(-stride*6,-wave*8,0);
            parts["cloth"].localRotation=Quaternion.Euler(18*stride+breath*3,0,0);
            if(parts.TryGetValue("tail",out var tail)) tail.localRotation=Quaternion.Euler(15*stride+5*breath,0,12*wave);
            foreach(int side in Sides)
            {
                string s=side==1?"r":"l";
                float a=wave*side;
                parts["leg_"+s].localRotation=Quaternion.Euler(a*36,0,side*5);
                parts["knee_"+s].localRotation=Quaternion.Euler(Mathf.Max(0,-Mathf.Cos(phase)*side)*stride*55,0,0);
                bool forward=side==1 || job>=2;
                parts["arm_"+s].localRotation=Quaternion.Euler(a*24-10-(forward?hit*76:0),0,side*13);
                parts["elbow_"+s].localRotation=Quaternion.Euler(-24-24*stride,0,0);
            }
            parts["weapon"].localRotation=Quaternion.Euler(job==2?68:hit*55,0,job==1?-36:0);
        }
        static readonly int[] Sides={1,-1};
    }
}

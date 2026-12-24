using System.Collections.Generic;
using System.IO;
using UnityEngine;

namespace Freixo
{
    public sealed class Avatar : MonoBehaviour
    {
        readonly Dictionary<string,Transform> parts=new Dictionary<string,Transform>();
        readonly Dictionary<string,Vector3> rest=new Dictionary<string,Vector3>();
        readonly List<Mesh> meshes=new List<Mesh>();
        readonly Stance stance=new Stance();
        static readonly string[] Files={"tank","warrior","archer","support","mage"};
        static Vector3 Read(BinaryReader r) => new Vector3(r.ReadSingle(),r.ReadSingle(),r.ReadSingle());
        float previousYaw;
        bool initialized;

        // Formato gerado por Tools/heroes/build.py. Cor: R espessura do contorno, G sombreado, A brilho.
        public void Load(bool woman,int role,Material paint)
        {
            stance.Job=role;
            string file=(woman?"f_":"m_")+Files[role];
            paint.mainTexture=Resources.Load<Texture2D>("h_"+file);
            var asset=Resources.Load<TextAsset>(file);
            using(var r=new BinaryReader(new MemoryStream(asset.bytes)))
            {
                var joints=new Transform[r.ReadInt32()];
                for(int i=0;i<joints.Length;i++)
                {
                    var t=joints[i]=new GameObject(r.ReadString()).transform;
                    parts.Add(t.name,t);
                    int parent=r.ReadInt32();
                    t.SetParent(parent<0?transform:joints[parent],false);
                    t.localPosition=rest[t.name]=Read(r);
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
            stance.OpenRight=Opening(rest["knee_r"]);
            stance.OpenLeft=Opening(rest["knee_l"]);
        }
        static float Opening(Vector3 knee) => Mathf.Atan2(knee.x,-knee.y)*Mathf.Rad2Deg;
        void OnDestroy() { foreach(var m in meshes) Destroy(m); }

        public void AnimateStrike(int action,int combo)
        {
            stance.Move=action;
            stance.Chain=combo;
        }

        public void Pose(float speed,float swing,float dodge=0)
        {
            float dt=Time.deltaTime;
            float turn=initialized?Mathf.DeltaAngle(previousYaw,transform.eulerAngles.y):0;
            initialized=true;
            previousYaw=transform.eulerAngles.y;
            stance.Turn=Mathf.Lerp(stance.Turn,Mathf.Clamp(turn*2,-20,20),1-Mathf.Exp(-10*dt));
            stance.Phase=Mathf.Repeat(stance.Phase+dt*speed*3.1f,2*Mathf.PI);
            stance.Stride=Mathf.MoveTowards(stance.Stride,Mathf.Clamp01(speed/4),dt*6);
            stance.Swing=swing;
            stance.Dodge=dodge;
            stance.Time=Time.time;
            stance.Solve();
            foreach(var pose in stance.Joints)
            {
                if(!parts.TryGetValue(pose.Key,out var part)) continue;
                var j=pose.Value;
                part.localPosition=rest[pose.Key]+new Vector3(j.Px,j.Py,j.Pz);
                part.localRotation=Quaternion.Euler(j.X,j.Y,j.Z);
            }
        }
    }
}

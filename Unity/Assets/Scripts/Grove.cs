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
                palette.Add(color,mat);
            }
            go.AddComponent<MeshRenderer>().sharedMaterial=mat;
            return go.transform;
        }
        void OnDestroy(){foreach(var mat in palette.Values) Destroy(mat);}
        public Transform Sentinel()
        {
            var e=new GameObject("Sentinela do cerco").transform;
            Piece(PrimitiveType.Capsule,Vector3.up*1.2f,new Vector3(1, .72f,1),0x302745,e);
            Piece(PrimitiveType.Cube,new Vector3(0,1.55f,.47f),new Vector3(.56f,.09f,.1f),0xff5930,e);
            for(int s=-1;s<=1;s+=2)
            {
                Piece(PrimitiveType.Cube,new Vector3(.65f*s,1,0),new Vector3(.43f,.68f,.5f),0x614268,e).Rotate(0,0,s*14);
                Piece(PrimitiveType.Cube,new Vector3(.32f*s,1.96f,0),new Vector3(.14f,.56f,.2f),0xc58e49,e).Rotate(0,0,-s*23);
            }
            return e;
        }
        public void Plant()
        {
            const PrimitiveType box=PrimitiveType.Cube;
            Piece(box,Vector3.down*.16f,new Vector3(100,.3f,100),0x81b360);
            Piece(box,new Vector3(0,-.05f,0),new Vector3(5,.1f,46),0xd2b88a);
            var rng=new System.Random(37);
            for(int s=-1;s<=1;s+=2)
            {
                for(int i=-1;i<=1;i++)
                {
                    var h=new GameObject("Casa").transform;
                    h.position=new Vector3(7*s,0,i*11);
                    h.Rotate(0,-s*90,0);
                    Piece(box,Vector3.up*1.6f,new Vector3(6,3.2f,4),0xffe0ae,h,true);
                    Piece(box,new Vector3(0,1,2.04f),new Vector3(1.25f,2,.16f),0x70412d,h);
                    for(int d=-1;d<=1;d+=2)
                    {
                        Piece(box,new Vector3(0,3.85f,d*1.24f),new Vector3(6.8f,.28f,3.1f),i==0?0x397681:0xac533d,h,true).Rotate(d*30,0,0);
                        Piece(box,new Vector3(d*2,1.65f,2.05f),new Vector3(1,1,.15f),0xffb94e,h);
                        Piece(box,new Vector3(d*2.9f,1.6f,2.05f),new Vector3(.22f,3.2f,.2f),0x694632,h);
                    }
                    Piece(box,Vector3.up*3.52f,new Vector3(5.96f,1.84f,1.84f),0x86583e,h).Rotate(45,0,0);
                }
                for(int i=0;i<32;i++)
                {
                    var p=new Vector3(s*(11+rng.Next(16)),0,rng.Next(-25,26));
                    if(i<10) p=new Vector3(rng.Next(-11,12),0,s*(19+rng.Next(6)));
                    float height=3+rng.Next(4);
                    Piece(PrimitiveType.Cylinder,p+Vector3.up*height/2,new Vector3(.7f,height/2,.7f),0x714836);
                    Piece(PrimitiveType.Sphere,p+Vector3.up*height,new Vector3(5,4,5),i%2==0?0x317f64:0x61a54f);
                }
            }
        }
    }
}

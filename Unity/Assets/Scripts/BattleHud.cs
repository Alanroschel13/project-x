using UnityEngine;

namespace Freixo
{
    // The same logical coordinates drive the hit tests and the drawing on all screens.
    sealed class BattleHud
    {
        static readonly Color Ink=new Color32(13,24,44,227);
        static readonly Color Gold=new Color32(255,217,144,255);
        static readonly Color Aqua=new Color32(96,243,217,255);
        static readonly Color[] hues={new Color32(177,84,31,255),new Color32(27,115,183,255),
            new Color32(103,62,163,255),new Color32(28,137,113,255),new Color32(65,101,134,255)};
        static readonly Vector2[] Centers={new Vector2(1147,574),new Vector2(972,563),
            new Vector2(1158,409),new Vector2(1006,422),new Vector2(862,628)};
        static readonly int[] Radii={78,59,58,52,49};
        static readonly string[] Labels={"Ataque","","Ruptura","Guarda","Esquiva"};
        readonly Texture2D disc;
        readonly Texture2D[] icons=new Texture2D[5];
        readonly GUIStyle style=new GUIStyle {alignment=TextAnchor.MiddleCenter,fontStyle=FontStyle.Bold};
        static float Segment(Vector2 p,Vector2 a,Vector2 b)
        {
            Vector2 v=b-a;
            return (p-a-v*Mathf.Clamp01(Vector2.Dot(p-a,v)/v.sqrMagnitude)).magnitude;
        }
        // Signed strokes for sword, rising slashes, nova, shield and dash.
        static bool Mark(int i,Vector2 p)
        {
            float x=p.x,y=p.y;
            if(i==0)
            {
                var q=new Vector2(.707f*(x-y),.707f*(x+y));
                return Mathf.Abs(q.x)<.14f && q.y>-.41f && q.y<.91f-Mathf.Abs(q.x)*2 ||
                    Mathf.Abs(q.x)<.43f && Mathf.Abs(q.y+.4f)<.065f ||
                    Mathf.Abs(q.x)<.07f && q.y<-.37f && q.y>-.84f;
            }
            if(i==1) return Mathf.Abs(y)<.75f && Mathf.Abs(x-y*.56f)<.64f &&
                Mathf.Abs(Mathf.Repeat(x-y*.56f+.2f,.4f)-.2f)<.09f*(1-y*y);
            if(i==2) return Mathf.Abs(p.magnitude-.58f)<.038f ||
                Mathf.Abs(x*y)<.074f && Mathf.Abs(x)+Mathf.Abs(y)<.93f;
            if(i==3) return Mathf.Abs(x)<.61f && y<.78f-Mathf.Abs(x)*.36f && y>-.86f+x*x*1.36f &&
                (Mathf.Abs(x)>.47f || y>.62f-Mathf.Abs(x)*.36f || y<-.68f+x*x*1.36f || Mathf.Abs(x)<.085f || Mathf.Abs(y-.14f)<.085f);
            for(int k=0;k<2;k++)
                if(Segment(new Vector2(x,Mathf.Abs(y)),new Vector2(.03f+k*.58f,0),new Vector2(-.56f+k*.58f,.56f))<.113f)return true;
            return false;
        }
        static Texture2D Stamp(int index)
        {
            const int n=128;
            var tex=new Texture2D(n,n,TextureFormat.RGBA32,true){wrapMode=TextureWrapMode.Clamp};
            var pixels=new Color32[n*n];
            for(int j=0;j<n*n;j++)
            {
                var p=new Vector2((j%n-63.5f)/64,(j/n-63.5f)/64);
                pixels[j]=new Color(1,1,1,index<0?Mathf.Clamp01((.99f-p.magnitude)*55):Mark(index,p)?1:0);
            }
            tex.SetPixels32(pixels);
            tex.Apply(true,true);
            return tex;
        }
        public BattleHud()
        {
            disc=Stamp(-1);
            for(int i=0;i<icons.Length;i++) icons[i]=Stamp(i);
        }
        public void Dispose()
        {
            Object.Destroy(disc);
            foreach(var icon in icons) Object.Destroy(icon);
        }
        static void Fill(Rect rect,Color c,Texture texture=null)
        {
            var old=GUI.color;
            GUI.color=c;
            GUI.DrawTexture(rect,texture?texture:Texture2D.whiteTexture);
            GUI.color=old;
        }
        void Circle(Vector2 p,float r,Color c,Texture2D shape=null)
        {
            Fill(new Rect(p.x-r,p.y-r,r*2,r*2),c,shape?shape:disc);
        }
        public void Text(Vector2 pos,string label,int size,Color tint)
        {
            var rect=new Rect(pos.x-190,pos.y-size,380,size*2);
            style.fontSize=size;
            style.normal.textColor=Ink;
            GUI.Label(new Rect(rect.x+1,rect.y+2,rect.width,rect.height),label,style);
            style.normal.textColor=tint;
            GUI.Label(rect,label,style);
        }
        public static int Hit(Vector2 p)
        {
            for(int i=0;i<Centers.Length;i++) if((Centers[i]-p).sqrMagnitude<=Radii[i]*Radii[i]) return i;
            return -1;
        }
        public bool Choice(Rect rect,string label,bool selected=false,int size=22)
        {
            bool pressed=GUI.Button(rect,GUIContent.none,GUIStyle.none);
            Fill(rect,selected?new Color32(24,99,116,246):new Color32(22,39,63,238));
            Fill(new Rect(rect.x,rect.y,selected?6:2,rect.height),selected?Gold:new Color32(81,123,146,255));
            Fill(new Rect(rect.x,rect.yMax-1,rect.width,1),selected?Gold:new Color32(60,90,115,255));
            Text(rect.center,label,size,selected?Gold:Color.white);
            return pressed;
        }
        public void Selection(string seal)
        {
            Fill(new Rect(701,0,579,720),Ink);
            Fill(new Rect(701,0,2,720),Gold);
            Text(new Vector2(990,55),"F R E I X O     /     "+seal.ToUpperInvariant(),16,Gold);
            Text(new Vector2(990,105),"Escolha seu caminho",34,Color.white);
        }
        static readonly string[] ViewNames={"2D","2,5D","3D"};
        static Rect CameraRect(int i)=>new Rect(830+i*88,25,82,56);
        public static int CameraHit(Vector2 point)
        {
            for(int i=0;i<ViewNames.Length;i++) if(CameraRect(i).Contains(point)) return i;
            return -1;
        }
        public int CameraBar(int selected)
        {
            int pressed=-1;
            for(int i=0;i<ViewNames.Length;i++)
                if(Choice(CameraRect(i),ViewNames[i],i==selected,19))pressed=i;
            return pressed;
        }
        public void Status(Duel d,float distance)
        {
            Fill(new Rect(32,25,370,81),Ink);
            Fill(new Rect(32,25,4,81),Gold);
            Text(new Vector2(133,48),Duel.Names[d.Job]+"  ·  Nv. "+d.Level,21,Gold);
            Text(new Vector2(323,49),d.Hp+" / "+d.MaxHp,18,Color.white);
            Fill(new Rect(51,68,332,12),new Color(.25f,.32f,.39f));
            Fill(new Rect(51,68,332f*d.Hp/d.MaxHp,12),Aqua);
            Fill(new Rect(51,87,3.32f*d.Fury,5),Gold);
            if(d.Enemy<=0)return;
            Fill(new Rect(465,25,350,54),Ink);
            Fill(new Rect(465,74,350f*d.Enemy/120,5),new Color(1,.36f,.29f));
            Text(new Vector2(640,49),d.Windup>0?"ESQUIVE AGORA":$"Sentinela do cerco    {distance:F1} m",20,d.Windup>0?Gold:Color.white);
        }
        public void Pad(Duel d,Vector2 origin,Vector2 axis,bool held,bool fighting)
        {
            Circle(origin,91,new Color(.04f,.09f,.18f,.43f));
            Circle(origin,76,new Color(.79f,.9f,1,.15f));
            Circle(origin+new Vector2(axis.x,-axis.y)*60,35,new Color(1,.93f,.77f,.88f));
            if(!fighting)return;
            for(int i=0;i<5;i++)
            {
                Vector2 c=Centers[i];
                float r=Radii[i];
                float wait=i==0?d.RecoveryLeft:i==1?d.SkillLeft:i==3?d.WardLeft:i==4?d.RollLeft:0;
                bool locked=wait>0 || i==2 && d.Fury<100;
                Circle(c,r+3,Ink);
                Circle(c,r,i==0 && held?Aqua:locked?Color.gray:Gold);
                Circle(c,r-3,Ink);
                Circle(c,r-7,locked?new Color(.16f,.21f,.29f):hues[i]);
                var center=c+Vector2.up*(r*.15f);
                Circle(center,r*.56f,locked?Color.gray:Color.white,icons[i]);
                if(wait>.15f) Text(center,wait.ToString("0.0"),23,Color.white);
                Text(c+Vector2.up*(r*.50f),i==1?Duel.Skills[d.Job]:i==2&&locked?d.Fury+"%":Labels[i],i==0?21:16,Color.white);
            }
        }
    }
}

using System;
using System.Collections.Generic;

namespace Freixo
{
    // Movimento dos heróis, sem depender do editor: Checks.cs e o visualizador usam o mesmo código.
    // Os modelos são montados na pose da ilustração, que é a pose neutra (rotação zero).
    // Euler em graus na ordem da Unity. X positivo leva a ponta de um membro para trás,
    // Z positivo a leva para a direita do herói. Os três últimos valores deslocam a junta em metros.
    public sealed class Stance
    {
        public struct Joint { public float X,Y,Z,Px,Py,Pz; }
        public readonly Dictionary<string,Joint> Joints=new Dictionary<string,Joint>();
        public float Phase, Stride, Swing, Dodge, Turn, Time;
        public float OpenRight, OpenLeft;   // abertura das pernas no desenho, em graus
        public int Job, Move, Chain;

        static float Sin(float v) => (float)Math.Sin(v);
        static float Clamp(float v) => v<0?0:v>1?1:v;
        static float Pulse(float v) => v<=0||v>=1?0:Sin((float)Math.PI*v);
        void Set(string name,float x,float y=0,float z=0,float px=0,float py=0,float pz=0)
            => Joints[name]=new Joint{X=x,Y=y,Z=z,Px=px,Py=py,Pz=pz};

        public void Solve()
        {
            float t=1-Swing, wind=Pulse(t/.42f), hit=Pulse((t-.2f)/.8f), draw=Math.Max(wind,hit);
            float breath=Sin(Time*2.4f), wave=Sin(Phase)*Stride, duck=Pulse(Dodge);
            float side=Chain==1?-1:1;
            bool cast=Move>=2;

            float lean=7*Stride+24*duck+6*hit, twist=0, hips=0;
            float armR=20*wave*(Job==0?.35f:Job==1?.6f:1)+breath, armL=-20*wave*(Job==3||Job==4?.3f:Job==0?.35f:Job==2?.5f:1)+breath;
            float armRy=0, armRz=1.5f*breath, armLz=-1.5f*breath;
            float bendR=-16*Stride*(Job==0?.3f:1), bendL=-16*Stride*(Job==1?1:.25f);
            float held=0, rise=0;     // arma principal
            float bowZ=0;                         // mão esquerda do escudo e do arco

            if(cast)
            {
                float lift=hit*(Move==2?100:58);
                armR-=lift; armL-=lift*(Job==0?.55f:.9f);
                armRz+=14*hit; armLz-=14*hit;
                lean-=10*hit;
            }
            else if(Job==0)
            {
                twist=16*wind-30*hit; armR-=-18*wind+48*hit; bendR+=20*hit; armL-=16*wind; held=84*hit;
            }
            else if(Job==1)
            {
                twist=side*(26*wind-44*hit); armR-=118*wind+44*hit; bendR-=26*wind;
                armRz+=side*(22*wind-34*hit); held=-14*hit; armL+=22*hit;
            }
            else if(Job==2)
            {
                // O arco foi desenhado apontando para o lado: o tronco gira e a cabeça fica no alvo.
                twist=62*draw; hips=24*draw; lean*=1-draw;
                armLz-=52*draw; bowZ=50*draw;
                armR-=64*draw; armRy=-58*draw; bendR-=74*draw;
            }
            else if(Job==3)
            {
                twist=12*wind-10*hit; armL-=34*hit; armR-=62*hit; armRz+=16*hit; bendR-=18*wind; rise=.16f*hit;
            }
            else
            {
                twist=-16*wind+22*hit; armL-=40*hit; armR-=54*hit; armRz+=20*hit; held=34*hit-14*wind;
            }

            float bob=.006f*breath-.03f*wave*wave-.24f*duck-.03f*wind;
            Set("body",lean,twist+6*wave,2*wave-Turn*.3f,0,bob,.05f*hit);
            Set("head",-lean*.75f-1.5f*breath,-twist*.85f-5*wave,-wave);

            float[] legs=new float[2];
            for(int i=0;i<2;i++)
            {
                int s=i==0?1:-1;
                float a=wave*s, open=i==0?OpenRight:OpenLeft;
                float knee=Math.Max(0,-(float)Math.Cos(Phase)*s)*Stride*56;
                float leg=a*31-knee*.32f-44*duck-s*8*hit*(1-Stride);
                legs[i]=leg;
                string n=i==0?"r":"l";
                Set("leg_"+n,leg,hips,-open*.8f*Stride,0,-.24f*duck);
                Set("knee_"+n,knee+84*duck+(i==0?0:6*hit),0,0);
            }
            // O tecido acompanha as pernas: abas à frente, cauda atrás.
            float drift=2.2f*breath;
            Set("flap_r",Math.Min(0,legs[0])*.85f-lean*.6f+drift,0,2*Stride);
            Set("flap_l",Math.Min(0,legs[1])*.85f-lean*.6f+drift,0,-2*Stride);
            Set("flap_c",Math.Min(0,Math.Min(legs[0],legs[1]))*.8f-lean*.6f+drift);
            Set("cloth",Math.Max(0,Math.Max(legs[0],legs[1]))*.6f+9*Stride+drift-lean*.3f,-twist*.5f,2*wave-Turn*.5f);
            Set("tail",10*Stride+3*breath+4*wave,Turn,5*wave+Turn*.6f);

            Set("arm_r",armR,armRy,armRz); Set("elbow_r",bendR);
            Set("arm_l",armL,0,armLz); Set("elbow_l",bendL);
            switch(Job)
            {
                case 0:
                    Set("weapon",held-(armR+bendR+lean),0,0,0,.24f*duck);
                    Set("offhand",-(armL+bendL)*.7f);
                    break;
                case 1:
                    Set("weapon",held+30*Stride*(1-draw)+56*duck);
                    break;
                case 2:
                    Set("weapon",0);
                    Set("offhand",-(armL+bendL)*.8f,0,bowZ);
                    break;
                case 3:
                    Set("weapon",-(armL+bendL+lean),26*Sin(Time*1.3f),0,0,rise+.022f*breath,0);
                    break;
                default:
                    Set("weapon",held-(armL+bendL+lean),0,0,0,.24f*duck);
                    break;
            }
        }
    }
}

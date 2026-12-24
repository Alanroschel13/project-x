using System;

namespace Freixo
{
    // Distances in metres, cooldowns in seconds. No Unity dependencies.
    public sealed class Duel
    {
        public static readonly string[] Names = {"Tank","Warrior","Archer","Support","Magician"};
        public static readonly string[] Skills = {"Impacto","Corte","Rajada","Amparo","Pulso"};
        static readonly int[] Health = {145,100,85,95,80};
        static readonly int[] Damage = {11,12,18,14,22};
        static readonly float[] Recovery = {.39f,.25f,.6f,.65f,.82f};
        static readonly float[] Reach = {1.76f,1.76f,7.10f,5.20f,5.65f};
        static readonly float[] Special = {2.15f,2.8f,7.1f,1.8f,5.65f};
        public readonly int Job;
        public readonly Seal Affinity;
        public int Level {get; private set;}
        public int Dark {get; private set;}
        public int Light {get; private set;}
        public int Points => Level - 1 - Dark - Light;
        public int MaxHp => Health[Job] + 5*(Level-1);
        public int Hp {get; private set;}
        public int Enemy {get; private set;}
        public int Fury {get; private set;}
        public float Guard {get; private set;}
        public float RecoveryLeft {get; private set;}
        public float SkillLeft {get; private set;}
        public float Windup {get; private set;}
        float rest, comboTime;
        int combo;
        public int Combo => combo;
        public float RollLeft {get; private set;}
        public float RollTime {get; private set;}
        public bool Dodge()
        {
            if(RollLeft>0 || Hp<=0 || Enemy<=0) return false;
            RollTime=.32f;
            RollLeft=2.4f;
            RecoveryLeft=.32f;
            return true;
        }

        public Duel(int job, int level=1, int dark=0, int light=0, Seal affinity=Seal.Neutral)
        {
            if(job<0 || job>=Names.Length) throw new ArgumentOutOfRangeException();
            Job=job;
            Affinity=affinity;
            Level=Math.Max(1,Math.Min(10,level));
            Dark=Math.Max(0,Math.Min(Math.Min(5,Level-1),dark));
            Light=Math.Max(0,Math.Min(Math.Min(5,Points),light));
            Restart();
        }
        public void Restart()
        {
            Enemy=120;
            Hp=MaxHp;
            Fury=combo=0;
            RollLeft=RollTime=WardLeft=rest=Windup=Guard=RecoveryLeft=SkillLeft=comboTime=0;
        }
        public bool Learn(bool shadow)
        {
            if(Points<=0 || (shadow?Dark:Light)>=5) return false;
            if(shadow) Dark++; else Light++;
            return true;
        }
        public void Refund() { Dark=Light=0; }
        void Heal(int amount) { Hp=Math.Min(MaxHp,Hp+amount); }
        void HurtEnemy(int amount)
        {
            Enemy=Math.Max(0,Enemy-amount);
            if(Enemy==0 && Level<10) Level++;
        }
        public bool Attack(int move,float distance)
        {
            if(Hp==0 || Enemy==0 || RecoveryLeft>0 || move<0 || move>2) return false;
            int power=Level-1;
            if(move==0)
            {
                if(distance>Reach[Job]) return false;
                combo=comboTime>0?(combo+1)%3:0;
                comboTime=1.6f;
                if(combo==2 && Light>=1) Heal(4);
                power+=Damage[Job]+(combo==2 && Dark>=1?6:0);
                Fury=Math.Min(100,Fury+20);
                RecoveryLeft=Recovery[Job];
            }
            else if(move==1)
            {
                if(SkillLeft>0 || (Job!=3 && distance>Special[Job])) return false;
                if(Job==0) { Windup=0; rest=1.5f; Guard=1; }
                if(Job==3) { Heal(25); Guard=2; }
                if(Light>=3) Guard=Math.Max(Guard,1);
                if(Dark>=3) Fury=Math.Min(100,Fury+8);
                power=distance>Special[Job]?0:power+Damage[Job]*2;
                SkillLeft=4;
                RecoveryLeft=.36f;
            }
            else
            {
                if(Fury<100 || distance>(Dark==5?3f:2f)) return false;
                Fury=0;
                power+=55+(Dark==5?18:0)+(Affinity==Seal.Shadow?12:0);
                if(Affinity==Seal.Light) Guard=Math.Max(Guard,1);
                if(Light==5) { Heal(25); Guard=2; }
                RecoveryLeft=.5f;
            }
            HurtEnemy(power);
            return true;
        }
        public float WardLeft {get; private set;}
        public bool Ward(float distance)
        {
            if(WardLeft>0 || Hp==0 || Enemy==0) return false;
            WardLeft=8;
            Guard=Light>=2?2:1;
            Heal(Light>=4?35:15);
            if(distance<=2) HurtEnemy((Dark>=2?15:0)+(Dark>=4?20:0));
            return true;
        }
        public void Tick(float dt,float distance)
        {
            if(Hp==0 || Enemy==0) return;
            RollTime=Math.Max(0,RollTime-dt);
            RollLeft=Math.Max(0,RollLeft-dt);
            RecoveryLeft=Math.Max(0,RecoveryLeft-dt);
            SkillLeft=Math.Max(0,SkillLeft-dt);
            WardLeft=Math.Max(0,WardLeft-dt);
            Guard=Math.Max(0,Guard-dt);
            comboTime-=dt;
            rest-=dt;
            if(Windup>0)
            {
                Windup=Math.Max(0,Windup-dt);
                if(Windup==0)
                {
                    if(distance<=2 && Guard<=0 && RollTime<=0) Hp=Math.Max(0,Hp-16);
                    rest=1.2f;
                }
            }
            else if(rest<=0 && distance<=1.65f) Windup=.8f;
        }
    }
}

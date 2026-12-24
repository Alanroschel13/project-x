using System;
using System.IO;
using System.Collections.Generic;
using Freixo;

class Checks
{
    static void Check(bool ok) { if(!ok) throw new Exception("Falha na verificação"); }
    static void Main()
    {
        Check(Opening.Art.Length==Opening.Lines.Length);
        foreach(string key in Opening.Art)
            Check(File.Exists("Assets/Resources/"+key+".png"));
        foreach(var choice in new[]{Seal.Neutral,Seal.Light,Seal.Shadow})
        {
            var story=new Opening((int)choice);
            story.Skip();
            Check(story.Done && story.Choice==choice);
            story=new Opening(0);
            for(int i=0;i<6;i++) story.Advance();
            Check(story.Deciding && !story.Done);
            story.Decide(choice);
            if(choice==Seal.Neutral) {Check(story.Deciding); story.Skip();}
            else story.Advance();
            Check(story.Done && story.Choice==choice);
            for(int job=0;job<5;job++)
            {
                var test=new Duel(job,affinity:story.Choice);
                for(int i=0;i<5;i++){ Check(test.Attack(0,1)); test.Tick(1,4); }
                Check(test.Attack(2,1));
                Check(test.Guard==(choice==Seal.Light?1:0));
                if(job==0) Check(test.Enemy==(choice==Seal.Shadow?0:10));
            }
            var combined=new Duel(0,6,5,0,choice);
            for(int i=0;i<5;i++){Check(combined.Attack(0,1));combined.Tick(1,4);}
            Check(combined.Attack(2,2.8f) && combined.Enemy==0);
            Check(combined.Guard==(choice==Seal.Light?1:0));
        }
        Console.WriteLine("PASS prologue, skip, choice, 15 affinity/class combinations and mixed talents");
        var files=Directory.GetFiles("Assets/Resources","*.bytes");
        Check(files.Length==10);
        foreach(var f in files)
        using(var r=new BinaryReader(File.OpenRead(f)))
        {
            int count=r.ReadInt32();
            var names=new HashSet<string>();
            for(int i=0;i<count;i++)
            {
                Check(names.Add(r.ReadString()));
                int p=r.ReadInt32();
                Check(i==0?p==-1:p>=0 && p<i);
                r.ReadBytes(12);
                int n=r.ReadInt32(), k=r.ReadInt32();
                Check(r.ReadBytes(48*n).Length==48*n && k%3==0);
                for(int j=0;j<k;j++) Check(r.ReadUInt16()<n);
            }
            foreach(var key in "body head cloth leg_l leg_r knee_l knee_r arm_l arm_r elbow_l elbow_r weapon".Split(' ')) Check(names.Contains(key));
            Check(r.BaseStream.Position==r.BaseStream.Length);
        }
        for(int job=0;job<5;job++)
        {
            var d=new Duel(job);
            Check(!d.Attack(0,8) && d.Attack(0,1) && !d.Attack(0,1));
            d.Tick(1,3);
            Check(d.Attack(1,1));
            d.Tick(1,3);
            Check(!d.Attack(1,1));
            while(d.Enemy>0) {Check(d.Attack(0,1)); d.Tick(1,3);}
            Check(d.Level==2 && d.Points==1 && !d.Attack(0,1) && d.Learn(true) && !d.Learn(false));
            d.Refund();
            Check(d.Points==1);
            d.Restart();
            d.Tick(.1f,1);
            Check(d.Windup>0);
            d.Tick(.65f,1);
            Check(d.Dodge() && !d.Dodge() && !d.Attack(0,1));
            d.Tick(.2f,1);
            Check(d.Hp==d.MaxHp && d.RollTime>0);
            d.Restart();
            Check(d.RollLeft==0);
            d.Tick(.1f,1);
            d.Tick(1,3);
            Check(d.Hp==d.MaxHp);
            d.Tick(2,1);
            d.Tick(1,1);
            Check(d.Hp==d.MaxHp-16);
            Check(d.Ward(1) && !d.Ward(1));
        }
        foreach(bool shadow in new[]{true,false})
        {
            var d=new Duel(1,6);
            for(int i=0;i<5;i++) Check(d.Learn(shadow));
            for(int i=0;i<5;i++){Check(d.Attack(0,1));d.Tick(.4f,4);}
            Check(d.Fury==100 && !d.Attack(2,4));
            Check(d.Attack(2,shadow?2.9f:1.9f) && d.Enemy==0 && d.Fury==0);
            Check(shadow || d.Guard==2);
        }
        Check(new Duel(0,99,20,20).Points==0);
        Console.WriteLine("PASS 10 rigs, 5 classes, range, cooldown, kill, dodge, healing, talents and ultimate");
    }
}

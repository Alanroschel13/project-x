using System;
using System.IO;
using System.Collections.Generic;
using Freixo;

class Checks
{
    static void Check(bool ok) { if(!ok) throw new Exception("Falha na verificação"); }
    static void CheckIsland()
    {
        const int n=641;
        using(var r=new BinaryReader(File.OpenRead("Assets/Resources/Valley.bytes")))
        {
            Check(r.ReadInt32()==n && r.ReadInt32()==8);
            var points=new HashSet<int>();
            for(int i=0;i<8;i++)
            {
                int x=320+(int)(2*r.ReadSingle()),z=320+(int)(2*r.ReadSingle());
                Check(points.Add(z*n+x));
                for(int j=0;j<2;j++)Check(r.ReadBytes(r.ReadInt32()).Length>0);
            }
            var height=new float[n*n];
            Buffer.BlockCopy(r.ReadBytes(n*n*4),0,height,0,n*n*4);
            var walk=r.ReadBytes(n*n);
            var queue=new Queue<int>();
            int start=320*n+320, reached=0;
            Check(points.Contains(start) && walk[start]==1);
            queue.Enqueue(start);
            walk[start]=0;
            int[] offsets={1,-1,n,-n};
            while(queue.Count>0)
            {
                int p=queue.Dequeue();
                points.Remove(p);
                reached++;
                Check(p%n>0 && p%n<n-1 && p>=n && p<n*(n-1) && height[p]>0);
                foreach(int offset in offsets)
                {
                    int next=p+offset;
                    if(walk[next]==0)continue;
                    walk[next]=0;
                    queue.Enqueue(next);
                }
            }
            Check(points.Count==0 && reached>180000);
            int chunks=r.ReadInt32();
            for(int i=0;i<chunks;i++)
            {
                int kind=r.ReadInt32(),vertices=r.ReadInt32(),indices=r.ReadInt32();
                Check(kind>=0 && kind<5 && vertices>0 && vertices<65535 && indices>0 && indices%3==0);
                r.BaseStream.Position+=16*vertices;
                for(int j=0;j<indices;j++)Check(r.ReadUInt16()<vertices);
            }
            Check(chunks>0 && r.BaseStream.Position==r.BaseStream.Length);
            Console.WriteLine("Ilha: 8 destinos, "+reached/4.0+" m² conectados, "+chunks+" setores");
        }
    }
    static void Main()
    {
        CheckIsland();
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
        Check(File.Exists("Assets/Resources/Moradores.png"));
        var files=Array.FindAll(Directory.GetFiles("Assets/Resources","*.bytes"), f=>Path.GetFileName(f)!="Valley.bytes");
        Check(files.Length==10);
        foreach(var f in files)
        using(var r=new BinaryReader(File.OpenRead(f)))
        {
            Check(File.Exists("Assets/Resources/h_"+Path.GetFileNameWithoutExtension(f)+".png"));
            int triangles=0;
            int count=r.ReadInt32();
            var names=new HashSet<string>();
            for(int i=0;i<count;i++)
            {
                string part=r.ReadString();
                Check(names.Add(part));
                int p=r.ReadInt32();
                // As pernas não giram com o tronco: junto com ele, são as únicas raízes.
                Check(part=="body" || part=="leg_r" || part=="leg_l" ? p==-1 : p>=0 && p<i);
                r.ReadBytes(12);
                int n=r.ReadInt32(), k=r.ReadInt32();
                Check(k%3==0 && n>=0 && n<65536);
                for(int j=0;j<n;j++)
                {
                    for(int axis=0;axis<10;axis++)
                    {
                        float value=r.ReadSingle();
                        Check(!float.IsNaN(value) && !float.IsInfinity(value));
                        if(axis<3) Check(Math.Abs(value)<2.5f);
                        if(axis>5) Check(value>=0 && value<=1);
                    }
                    float u=r.ReadSingle(),v=r.ReadSingle();
                    Check(u>=0 && u<=1 && v>=0 && v<=1);
                }
                triangles+=k/3;
                for(int j=0;j<k;j++) Check(r.ReadUInt16()<n);
            }
            foreach(var key in "body head cloth leg_l leg_r knee_l knee_r arm_l arm_r elbow_l elbow_r weapon".Split(' ')) Check(names.Contains(key));
            Check(r.BaseStream.Position==r.BaseStream.Length);
            Check(triangles>20000 && triangles<50000);
        }
        // Parado, o herói fica na pose da ilustração. Em movimento, nenhuma articulação salta ou se perde.
        for(int job=0;job<5;job++)
        {
            var pose=new Stance{Job=job,OpenRight=6,OpenLeft=-6};
            pose.Solve();
            foreach(var j in pose.Joints.Values)
                Check(j.X==0 && j.Y==0 && j.Z==0 && j.Px==0 && j.Py==0 && j.Pz==0);
            foreach(int move in new[]{0,1,2,3})
            foreach(int chain in new[]{0,1})
            {
                var last=new Dictionary<string,Stance.Joint>();
                for(int i=0;i<=240;i++)
                {
                    float f=i/240f;
                    pose.Move=move; pose.Chain=chain; pose.Swing=1-f; pose.Stride=f; pose.Phase=f*6.2831853f; pose.Dodge=f; pose.Time=f;
                    pose.Solve();
                    foreach(var p in pose.Joints)
                    {
                        var j=p.Value;
                        foreach(float v in new[]{j.X,j.Y,j.Z,j.Px,j.Py,j.Pz}) Check(!float.IsNaN(v) && Math.Abs(v)<240);
                        if(last.TryGetValue(p.Key,out var o))
                            Check(Math.Abs(j.X-o.X)<6 && Math.Abs(j.Y-o.Y)<6 && Math.Abs(j.Z-o.Z)<6 && Math.Abs(j.Py-o.Py)<.03f);
                        last[p.Key]=j;
                    }
                }
            }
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

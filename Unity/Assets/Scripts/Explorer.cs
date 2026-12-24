using UnityEngine;

namespace Freixo
{
    public sealed partial class FreixoGame
    {
        const int Arena=4;
        int visited, selected, destination=-1, nearest;
        bool fighting, atlas;
        float messageUntil;
        bool Known(int i)=> (visited & (1<<i))!=0;
        float Range(int i)=> Vector3.Distance(avatar.transform.position,grove.Sites[i].position);
        int Found
        {
            get
            {
                int count=0;
                for(int i=0;i<grove.Sites.Length;i++)if(Known(i))count++;
                return count;
            }
        }
        void Arrive(int i,bool challenge=false)
        {
            playing=true;
            tree=atlas=false;
            fighting=challenge;
            nearest=i;
            duel.Restart();
            var center=grove.Sites[i].position;
            avatar.transform.SetPositionAndRotation(center,Quaternion.identity);
            enemy.position=center+Vector3.forward*5;
            enemy.gameObject.SetActive(challenge);
            warning.gameObject.SetActive(false);
            shield.gameObject.SetActive(false);
            arc.gameObject.SetActive(false);
            swing=impact=damageTime=0;
            view.ResetRotation();
            ClearInput();
            Discover();
        }
        void LeaveChallenge()
        {
            var here=avatar.transform.position;
            Arrive(Arena);
            avatar.transform.position=here;
        }
        void Discover()
        {
            for(int i=0;i<grove.Sites.Length;i++)
                if(Range(i)<Range(nearest))nearest=i;
            if(Range(nearest)>7)return;
            if(destination==nearest)destination=-1;
            if(Known(nearest))return;
            visited|=1<<nearest;
            PlayerPrefs.SetInt(SealKey+".atlas",visited);
            PlayerPrefs.Save();
            messageUntil=Time.time+4;
        }
        void ToggleChart()
        {
            atlas=!atlas;
            selected=destination>=0?destination:nearest;
            ClearInput();
        }
        bool ExplorationHud()
        {
            if(hud.Choice(new Rect(20,25,196,57),"Mapa   "+Found+" / "+grove.Sites.Length,true))
            {
                ToggleChart();
                return true;
            }
            var sites=grove.Sites;
            string caption=Range(nearest)<16?sites[nearest].name:"Trilhas da ilha";
            if(destination>=0)
            {
                var dir=sites[destination].position-avatar.transform.position;
                float angle=Mathf.DeltaAngle(view.Heading,Mathf.Atan2(dir.x,dir.z)*Mathf.Rad2Deg);
                string[] bearings={"Frente","Frente dir.","Direita","Atrás dir.","Atrás","Atrás esq.","Esquerda","Frente esq."};
                caption=sites[destination].name+"   /   "+Mathf.CeilToInt(dir.magnitude)+" m   /   "+bearings[(Mathf.RoundToInt(angle/45)+8)%8];
            }
            GUI.Box(new Rect(230,28,560,47),caption);
            if(Time.time<messageUntil)
                GUI.Box(new Rect(345,110,590,54),"Descoberta  ·  "+sites[nearest].name+"  ·  "+Found+"/8");
            if(Range(Arena)<=7 && hud.Choice(new Rect(882,591,363,72),"Desafiar a sentinela",true))
            {
                Arrive(Arena,true);
                return true;
            }
            return false;
        }
        static Vector2 Pin(Vector3 p)=>new Vector2(360+p.x*2.125f,360-p.z*2.125f);
        void DrawChart()
        {
            var sites=grove.Sites;
            var original=GUI.color;
            GUI.color=new Color32(10,26,41,255);
            GUI.DrawTexture(new Rect(0,0,1280,720),Texture2D.whiteTexture);
            GUI.color=original;
            GUI.DrawTexture(new Rect(20,20,680,680),grove.Chart);
            hud.Text(new Vector2(932,50),"ILHA DE FREIXO   /   "+Found+" de 8",26,new Color32(255,212,128,255));
            if(hud.Choice(new Rect(1131,22,130,55),"Voltar",false,20)){ToggleChart();return;}
            for(int i=0;i<sites.Length;i++)
            {
                var pin=Pin(sites[i].position);
                string number=(i+1).ToString();
                bool click=hud.Choice(new Rect(pin.x-24,pin.y-47,48,46),number,i==selected);
                var row=new Rect(726+266*(i%2),97+64*(i/2),257,55);
                if(hud.Choice(row,number+"   "+sites[i].name,i==selected,18) || click)selected=i;
            }
            var player=Pin(avatar.transform.position);
            GUI.color=new Color32(255,232,112,255);
            GUI.DrawTexture(new Rect(player.x-7,player.y-7,14,14),Texture2D.whiteTexture);
            GUI.color=original;
            var info=sites[selected];
            hud.Text(new Vector2(989,380),info.name+"   /   "+Mathf.RoundToInt(Range(selected))+" m",24,Color.white);
            string text=Known(selected)?info.story:"Local ainda inexplorado. Aproxime-se a pé para revelar a memória e liberar a viagem rápida.";
            var style=new GUIStyle(GUI.skin.label){fontSize=21,alignment=TextAnchor.MiddleCenter,wordWrap=true};
            GUI.Label(new Rect(742,405,490,112),text,style);
            if(hud.Choice(new Rect(730,532,515,66),Known(selected)?"Viajar para cá":destination==selected?"Remover marcação":"Marcar destino",true))
            {
                if(Known(selected)){destination=-1;Arrive(selected);}
                else {destination=destination==selected?-1:selected;ToggleChart();}
                return;
            }
            hud.Text(new Vector2(854,650),"Amarelo   /   você",18,new Color32(255,232,112,255));
            if(hud.Choice(new Rect(974,622,271,55),"Trocar personagem",false,19))Preview();
        }
    }
}

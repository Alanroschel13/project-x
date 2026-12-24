using UnityEngine;

namespace Freixo
{
    public sealed class FreixoGame : MonoBehaviour
    {
        string failure;
        string stage;
        Duel duel;
        Opening opening;
        Texture2D illustration;
        string SealKey => woman?"Freixo.f.seal":"Freixo.m.seal";
        Grove grove;
        Avatar avatar;
        Transform enemy, warning, arc, shield;
        Material paint;
        Camera cam;
        CharacterController motor;
        int job=1, stick=-1, drag=-1;
        bool woman, playing, tree;
        float yaw, swing;
        Vector2 origin, axis;
        string Key => "Freixo."+job+".";
        float Distance => Vector3.Distance(avatar.transform.position, enemy.position);
        bool Ended => duel.Enemy==0 || duel.Hp==0;
        void Start()
        {
            Application.targetFrameRate=60;
        }
        void PrepareWorld()
        {
            stage="câmera";
            cam=Camera.main;
            if(!cam) throw new System.InvalidOperationException("Câmera principal ausente");
            stage="vila";
            if(!TryGetComponent<Grove>(out grove) || !grove.HasAssets)
                throw new System.InvalidOperationException("Recursos da vila ausentes");
            grove.Plant();
            stage="sentinela";
            enemy=grove.Sentinel();
            enemy.gameObject.SetActive(false);
            stage="efeitos";
            warning=Ring(0xde3725,2);
            shield=Ring(0x77e5ff,.72f);
            arc=Ring(0xffbf45,1);
            arc.GetComponent<LineRenderer>().loop=false;
            stage="material do personagem";
            var shader=Resources.Load<Shader>("Paint");
            if(!shader || !shader.isSupported) throw new System.InvalidOperationException("Shader Paint indisponível");
            paint=new Material(shader);
            paint.mainTexture=Resources.Load<Texture2D>("Moradores");
        }
        void OnDestroy(){if(paint) Destroy(paint);}
        Transform Ring(int color,float radius)
        {
            var t=new GameObject("Efeito").transform;
            var line=t.gameObject.AddComponent<LineRenderer>();
            line.sharedMaterial=Resources.Load<Material>("Glow");
            line.useWorldSpace=false;
            line.loop=true;
            line.widthMultiplier=.075f;
            line.positionCount=49;
            line.startColor=line.endColor=new Color32((byte)(color>>16),(byte)(color>>8),(byte)color,255);
            for(int i=0;i<49;i++)
            {
                float a=i*2*Mathf.PI/49;
                line.SetPosition(i,new Vector3(Mathf.Cos(a),0,Mathf.Sin(a))*radius);
            }
            t.gameObject.SetActive(false);
            return t;
        }
        void Preview()
        {
            try
            {
                if(!paint) PrepareWorld();
                stage="personagem "+Duel.Names[job];
                LoadAvatar();
            }
            catch(System.Exception error)
            {
                failure="Falha ao carregar "+stage+" — "+error.GetType().Name+" · "+error.Message;
                Debug.LogException(error,this);
            }
        }
        void LoadAvatar()
        {
            if(avatar) Destroy(avatar.gameObject);
            avatar=new GameObject("Morador").AddComponent<Avatar>();
            avatar.Load(woman,job,paint);
            avatar.transform.SetPositionAndRotation(Vector3.zero,Quaternion.Euler(0,165,0));
            motor=avatar.gameObject.AddComponent<CharacterController>();
            motor.center=Vector3.up;
            motor.height=2;
            motor.radius=.36f;
            motor.enabled=false;
            cam.transform.position=new Vector3(0,1.28f,-3.1f);
            cam.transform.LookAt(new Vector3(1,.98f,0));
            duel=new Duel(job,PlayerPrefs.GetInt(Key+"N",1),PlayerPrefs.GetInt(Key+"T"),PlayerPrefs.GetInt(Key+"L"),opening==null?Seal.Neutral:opening.Choice);
            warning.gameObject.SetActive(false);
            enemy.gameObject.SetActive(false);
            shield.gameObject.SetActive(false);
            arc.gameObject.SetActive(false);
            playing=tree=false;
        }
        void Save()
        {
            PlayerPrefs.SetInt(Key+"N",duel.Level);
            PlayerPrefs.SetInt(Key+"T",duel.Dark);
            PlayerPrefs.SetInt(Key+"L",duel.Light);
            PlayerPrefs.Save();
        }
        void Begin()
        {
            duel.Restart();
            motor.enabled=false;
            avatar.transform.SetPositionAndRotation(Vector3.back*6,Quaternion.identity);
            motor.enabled=true;
            enemy.position=Vector3.forward*6;
            enemy.gameObject.SetActive(true);
            playing=true;
            tree=false;
            swing=yaw=0;
            ClearInput();
        }
        void ClearInput(){axis=Vector2.zero; stick=drag=-1;}
        void OnApplicationFocus(bool focused){if(!focused) ClearInput();}
        void ReadInput()
        {
            if(Input.touchCount==0) ClearInput();
            for(int i=0;i<Input.touchCount;i++)
            {
                var t=Input.GetTouch(i);
                int id=t.fingerId;
                if(t.phase==TouchPhase.Began && t.position.y<Screen.height*.84f)
                {
                    float scale=Mathf.Min(Screen.width/1280f,Screen.height/720f);
                    var point=new Vector2(640+(t.position.x-Screen.width*.5f)/scale,360-(t.position.y-Screen.height*.5f)/scale);
                    if(new Rect(808,496,198,66).Contains(point)) Strike(3);
                    else if(new Rect(1020,496,215,66).Contains(point)) Strike(2);
                    else if(new Rect(808,580,198,66).Contains(point)) Strike(1);
                    else if(new Rect(1020,580,215,66).Contains(point)) Strike(0);
                    else if(t.position.x<Screen.width*.45f && stick<0){stick=id; origin=t.position;}
                    else if(t.position.y>Screen.height*.36f && drag<0) drag=id;
                }
                if(id==stick) axis=Vector2.ClampMagnitude((t.position-origin)/(Screen.height*.13f),1);
                if(id==drag) yaw+=t.deltaPosition.x*180/Screen.width;
                if(t.phase==TouchPhase.Ended || t.phase==TouchPhase.Canceled)
                {
                    if(id==stick){stick=-1; axis=Vector2.zero;}
                    if(id==drag) drag=-1;
                }
            }
            if(!Application.isMobilePlatform && Input.GetMouseButton(1)) yaw+=Input.GetAxisRaw("Mouse X")*3;
            if(Input.GetKey(KeyCode.Space)) Strike(0);
            if(Input.GetKeyDown(KeyCode.E)) Strike(1);
            if(Input.GetKeyDown(KeyCode.R)) Strike(2);
            if(Input.GetKeyDown(KeyCode.Q)) Strike(3);
        }
        void Strike(int action)
        {
            if(Ended || tree) return;
            if(action==3) { if(!duel.Ward(Distance)) return; }
            else if(!duel.Attack(action,Distance)) return;
            swing=1;
            var hero=avatar.transform;
            hero.LookAt(enemy.position);
            var line=arc.GetComponent<LineRenderer>();
            bool ranged=job>=2 && action<2;
            line.startColor=line.endColor=action==3?Color.cyan:action==2?new Color(1,.4f,1):new Color(1,.8f,.2f);
            for(int i=0;i<49;i++)
            {
                float a=(i-24)*.056f;
                line.SetPosition(i,ranged?Vector3.forward*(Distance*i/48):new Vector3(Mathf.Sin(a)*1.7f,i*.012f,Mathf.Cos(a)*1.7f));
            }
            arc.SetPositionAndRotation(hero.position+Vector3.up*.96f,hero.rotation);
            if(Ended) Finish();
        }
        void Finish()
        {
            Save();
            warning.gameObject.SetActive(false);
            if(duel.Enemy==0) enemy.gameObject.SetActive(false);
        }
        void Update()
        {
            if(failure!=null || duel==null || opening==null || !opening.Done) return;
            if(!playing){avatar.Pose(0,0);return;}
            if(tree) return;
            float dt=Time.deltaTime;
            swing=Mathf.Max(0,swing-dt*3.8f);
            arc.gameObject.SetActive(swing>0);
            arc.GetComponent<LineRenderer>().widthMultiplier=swing*.18f;
            if(Ended){avatar.Pose(0,swing);return;}
            ReadInput();
            if(Ended) return;
            var hero=avatar.transform;
            var orbit=Quaternion.Euler(0,yaw,0);
            var dir=orbit*Vector3.ClampMagnitude(new Vector3(axis.x+Input.GetAxisRaw("Horizontal"),0,axis.y+Input.GetAxisRaw("Vertical")),1);
            var old=hero.position;
            var next=old+dir*dt*4.7f;
            next.x=Mathf.Clamp(next.x,-3.5f,3.5f);
            next.z=Mathf.Clamp(next.z,-16,16);
            if((next-enemy.position).sqrMagnitude>.75f || (next-enemy.position).magnitude>Distance) motor.Move(next-old);
            if(dir.sqrMagnitude>.01f && swing<.4f) hero.rotation=Quaternion.Slerp(hero.rotation,Quaternion.LookRotation(dir),dt*14);
            avatar.Pose((old-hero.position).magnitude/Mathf.Max(dt,.001f),swing);
            if(Distance>1.45f && Distance<10 && duel.Windup<=0)
                enemy.position=Vector3.MoveTowards(enemy.position,hero.position,dt*2.25f);
            enemy.LookAt(hero);
            duel.Tick(dt,Distance);
            if(Ended){Finish();return;}
            warning.position=enemy.position+Vector3.up*.055f;
            warning.gameObject.SetActive(duel.Windup>0);
            shield.position=hero.position+Vector3.up*.25f;
            shield.gameObject.SetActive(duel.Guard>0);
        }
        void LateUpdate()
        {
            if(!playing || failure!=null)return;
            Vector3 focus=avatar.transform.position+Vector3.up*1.25f;
            var offset=Quaternion.Euler(0,yaw,0)*new Vector3(.56f,1.75f,-4.6f);
            if(Physics.SphereCast(focus,.15f,offset.normalized,out var wall,offset.magnitude))
                offset=offset.normalized*Mathf.Max(.55f,wall.distance-.12f);
            cam.transform.position=focus+offset;
            cam.transform.LookAt(focus);
        }
        static bool Button(float x,float y,float w,string label) => GUI.Button(new Rect(x,y,w,66),label);
        static string Ready(string name,float seconds)
        {
            return seconds>0 ? name+"  "+Mathf.CeilToInt(seconds)+"s" : name;
        }
        void SceneArt(string key)
        {
            if(!illustration || illustration.name!=key) illustration=Resources.Load<Texture2D>(key);
            var matrix=GUI.matrix;
            GUI.matrix=Matrix4x4.identity;
            GUI.DrawTexture(new Rect(0,0,Screen.width,Screen.height),Texture2D.blackTexture);
            GUI.matrix=matrix;
            GUI.DrawTexture(new Rect(0,0,1280,720),illustration,ScaleMode.ScaleAndCrop);
            var color=GUI.color;
            GUI.color=new Color(.025f,.045f,.10f,.94f);
            GUI.DrawTexture(new Rect(0,482,1280,238),Texture2D.whiteTexture);
            GUI.color=color;
        }
        void Story()
        {
            if(opening==null)
            {
                SceneArt("Moradores");
                GUI.Box(new Rect(60,505,1160,62),"FREIXO    /    Quem vai atender ao chamado do sino?");
                bool man=Button(115,595,460,"Homem");
                bool female=Button(705,595,460,"Mulher");
                if(man || female)
                {
                    woman=female;
                    opening=new Opening(PlayerPrefs.GetInt(SealKey));
                }
                return;
            }
            SceneArt(Opening.Art[opening.Frame]);
            var text=new GUIStyle(GUI.skin.label){fontSize=27,alignment=TextAnchor.MiddleCenter,wordWrap=true};
            GUI.Label(new Rect(72,488,1136,100),Opening.Lines[opening.Frame],text);
            if(Button(1030,30,205,"Pular")) opening.Skip();
            else if(opening.Deciding)
            {
                if(Button(60,606,565,"Trevas   ·   Ruptura causa +12 de dano")) opening.Decide(Seal.Shadow);
                else if(Button(655,606,565,"Luz   ·   Ruptura protege por 1 s")) opening.Decide(Seal.Light);
            }
            else if(Button(815,606,395,opening.Frame==Opening.Art.Length-1?"Escolher classe":"Continuar")) opening.Advance();
            if(!opening.Done) return;
            PlayerPrefs.SetInt(SealKey,(int)opening.Choice);
            PlayerPrefs.Save();
            illustration=null;
            Preview();
        }
        void OnGUI()
        {
            float scale=Mathf.Min(Screen.width/1280f,Screen.height/720f);
            GUI.matrix=Matrix4x4.TRS(new Vector3((Screen.width-1280*scale)/2,(Screen.height-720*scale)/2,0),Quaternion.identity,Vector3.one*scale);
            GUI.skin.button.fontSize=GUI.skin.box.fontSize=24;
            if(failure!=null)
            {
                var panel=new GUIStyle(GUI.skin.box){wordWrap=true,alignment=TextAnchor.MiddleCenter};
                GUI.Box(new Rect(90,190,1100,225),failure,panel);
                if(Button(425,445,430,"Reiniciar"))
                    UnityEngine.SceneManagement.SceneManager.LoadScene(0);
                return;
            }
            if(!playing)
            {
                if(opening==null || !opening.Done){Story(); return;}
                string seal=opening.Choice==Seal.Shadow?"Trevas":opening.Choice==Seal.Light?"Luz":"Neutro";
                GUI.Box(new Rect(670,30,565,664),"Escolha seu caminho    /    Selo · "+seal);
                if(Button(700,90,245,"Trocar morador")){opening=null;return;}
                if(Button(960,90,245,"Rever prólogo")){opening=new Opening((int)opening.Choice);return;}
                for(int i=0;i<5;i++)
                    if(Button(700,175+76*i,505,(i==job?"◆  ":"")+Duel.Names[i]+"   ·   "+Duel.Skills[i])){job=i; Preview();}
                if(Button(700,595,505,"Entrar na vila"))Begin();
                return;
            }
            GUI.Box(new Rect(25,18,560,58),$"Nv. {duel.Level}    PV {duel.Hp}/{duel.MaxHp}    Fúria {duel.Fury}");
            GUI.Box(new Rect(606,18,365,58),$"Sentinela   {duel.Enemy} PV    {Distance:F1} m");
            if(tree)
            {
                GUI.Box(new Rect(200,92,880,610),"Evolução do selo    ·    "+duel.Points+" pontos");
                for(int i=0;i<5;i++)
                {
                    if(Button(240,154+76*i,385,(i<duel.Dark?"✓ ":"")+Dark[i]) && i==duel.Dark && duel.Learn(true)) Save();
                    if(Button(655,154+76*i,385,(i<duel.Light?"✓ ":"")+Light[i]) && i==duel.Light && duel.Learn(false)) Save();
                }
                if(Button(240,575,385,"Redistribuir")){duel.Refund();Save();}
                if(Button(655,575,385,"Voltar")) tree=false;
                return;
            }
            if((Ended || Distance>=10) && Button(994,12,260,"Evolução · "+duel.Points)){tree=true;ClearInput();return;}
            if(Ended)
            {
                GUI.Box(new Rect(400,210,480,295),duel.Enemy==0?"Freixo resistiu":"Você caiu");
                if(Button(430,295,420,"Novo confronto")) Begin();
                if(Button(430,385,420,"Trocar personagem")) Preview();
                return;
            }
            GUI.Box(new Rect(35,595,345,72),stick<0?"Arraste para andar":"Em movimento");
            if(Button(808,496,198,Ready("Guarda + cura",duel.WardLeft)) && !Application.isMobilePlatform) Strike(3);
            if(Button(1020,496,215,duel.Fury==100?"Ruptura pronta":"Ruptura "+duel.Fury+"%") && !Application.isMobilePlatform) Strike(2);
            if(Button(808,580,198,Ready(Duel.Skills[job],duel.SkillLeft)) && !Application.isMobilePlatform) Strike(1);
            if(Button(1020,580,215,"Atacar") && !Application.isMobilePlatform) Strike(0);
        }
        static readonly string[] Dark={"Trevas · 3º golpe +6","Espinhos · 15 dano","Voragem · +8 Fúria","Sifão · 20 dano","Eclipse · +18 dano"};
        static readonly string[] Light={"Luz · 3º golpe +4 PV","Bastião · +1 s","Aurora · proteção","Renovar · +20 PV","Alvorada · +25 PV"};
    }
}

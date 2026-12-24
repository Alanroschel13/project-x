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
        Transform enemy, warning, arc, shield, pointer;
        Material paint;
        Camera cam;
        CharacterController motor;
        int job=1, stick=-1, drag=-1;
        bool woman, playing, tree, closeUp;
        float portraitZoom;
        readonly FieldCamera view=new FieldCamera();
        int pinchA=-1,pinchB=-1;
        float swing, impact, damageTime, swingRate;
        Vector3 rollDirection;
        int attackFinger=-1, damage;
        BattleHud hud;
        static float Scale => Mathf.Min(Screen.width/1280f,Screen.height/720f);
        static Vector2 Logical(Vector2 p) => new Vector2(640+(p.x-Screen.width*.5f)/Scale,360-(p.y-Screen.height*.5f)/Scale);
        Vector2 origin, axis;
        string Key => "Freixo."+job+".";
        float Distance => Vector3.Distance(avatar.transform.position, enemy.position);
        bool Ended => duel.Enemy==0 || duel.Hp==0;
        void Start()
        {
            Application.targetFrameRate=60;
            hud=new BattleHud();
            view.Select(PlayerPrefs.GetInt(FieldCamera.Preference,(int)FieldCamera.View.Free));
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
            pointer=Ring(0xffdf85,1);
            var arrow=pointer.GetComponent<LineRenderer>();
            arrow.loop=false;
            arrow.positionCount=3;
            arrow.SetPosition(0,new Vector3(-.24f,0,.5f));
            arrow.SetPosition(1,new Vector3(0,0,.79f));
            arrow.SetPosition(2,new Vector3(.24f,0,.5f));
            arc=Ring(0xffbf45,1);
            arc.GetComponent<LineRenderer>().loop=false;
            stage="material do personagem";
            var shader=Resources.Load<Shader>("Hero");
            if(!shader || !shader.isSupported) throw new System.InvalidOperationException("Shader Hero indisponível");
            paint=new Material(shader);
        }
        void OnDestroy(){hud?.Dispose();if(paint) Destroy(paint);}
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
            float angle=avatar && !playing?avatar.transform.eulerAngles.y:165;
            if(avatar) Destroy(avatar.gameObject);
            avatar=new GameObject("Morador").AddComponent<Avatar>();
            avatar.Load(woman,job,paint);
            avatar.transform.SetPositionAndRotation(Vector3.zero,Quaternion.Euler(0,angle,0));
            motor=avatar.gameObject.AddComponent<CharacterController>();
            motor.center=Vector3.up;
            motor.height=2;
            motor.radius=.36f;
            motor.enabled=false;
            pointer.gameObject.SetActive(false);
            grove.RestoreVisibility();
            cam.orthographic=false;
            FramePortrait();
            duel=new Duel(job,PlayerPrefs.GetInt(Key+"N",1),PlayerPrefs.GetInt(Key+"T"),PlayerPrefs.GetInt(Key+"L"),opening==null?Seal.Neutral:opening.Choice);
            warning.gameObject.SetActive(false);
            enemy.gameObject.SetActive(false);
            shield.gameObject.SetActive(false);
            arc.gameObject.SetActive(false);
            playing=tree=false;
        }
        void FramePortrait()
        {
            float distance=Mathf.Lerp(2.86f,.98f,portraitZoom);
            cam.transform.position=new Vector3(0,Mathf.Lerp(1.23f,1.8f,portraitZoom),-distance);
            cam.transform.LookAt(new Vector3(distance*.34f,Mathf.Lerp(1.03f,1.69f,portraitZoom),0));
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
            swing=impact=damageTime=0;
            view.ResetRotation();
            arc.gameObject.SetActive(false);
            shield.gameObject.SetActive(false);
            ClearInput();
        }
        void ClearInput(){axis=Vector2.zero; stick=drag=attackFinger=pinchA=pinchB=-1;}
        void OnApplicationFocus(bool focused){if(!focused) ClearInput();}
        bool ZoomGesture()
        {
            if(Input.touchCount!=2 || attackFinger>=0 || stick>=0) return false;
            var a=Input.GetTouch(0);
            var b=Input.GetTouch(1);
            if(pinchA!=a.fingerId || pinchB!=b.fingerId)
            {
                // Start in the viewport, never on the stick, skill buttons or menu.
                if(a.position.x<Screen.width*.45f || b.position.x<Screen.width*.45f ||
                    Logical(a.position).y<110 || Logical(b.position).y<110 ||
                    BattleHud.Hit(Logical(a.position))>=0 || BattleHud.Hit(Logical(b.position))>=0) return false;
                pinchA=a.fingerId;
                pinchB=b.fingerId;
                drag=-1;
                return true;
            }
            float previous=Vector2.Distance(a.position-a.deltaPosition,b.position-b.deltaPosition);
            float delta=Vector2.Distance(a.position,b.position)-previous;
            view.Zoom(-6*delta/Screen.height);
            return true;
        }
        void SwitchCamera(int index)
        {
            if(index==(int)view.Mode)return;
            view.Select(index);
            drag=pinchA=pinchB=-1;
            PlayerPrefs.SetInt(FieldCamera.Preference,(int)view.Mode);
            PlayerPrefs.Save();
        }
        void ReadInput()
        {
            if(Input.GetKeyDown(KeyCode.C)) SwitchCamera(((int)view.Mode+1)%3);
            // Read mode touches independently of IMGUI's single simulated mouse.
            // A second thumb can switch the view while the other holds the stick.
            for(int i=0;i<Input.touchCount;i++)
            {
                var touch=Input.GetTouch(i);
                if(touch.phase!=TouchPhase.Began)continue;
                int mode=BattleHud.CameraHit(Logical(touch.position));
                if(mode>=0)SwitchCamera(mode);
            }
            if(ZoomGesture())return;
            pinchA=pinchB=-1;
            if(!Application.isMobilePlatform)
                view.Zoom(-Input.mouseScrollDelta.y*.34f);
            if(Input.touchCount==0) ClearInput();
            for(int i=0;i<Input.touchCount;i++)
            {
                var t=Input.GetTouch(i);
                int id=t.fingerId;
                if(t.phase==TouchPhase.Began && Logical(t.position).y>=110)
                {
                    int button=BattleHud.Hit(Logical(t.position));
                    if(button==0) attackFinger=id;
                    else if(button==4) Dodge();
                    else if(button>0) Strike(button);
                    else if(t.position.x<Screen.width*.45f && stick<0){stick=id; origin=t.position;}
                    else if(t.position.y>Screen.height*.36f && drag<0) drag=id;
                }
                if(id==stick) axis=Vector2.ClampMagnitude((t.position-origin)/(Screen.height*.13f),1);
                if(id==drag)
                {
                    view.Orbit(t.deltaPosition.x*180/Screen.width,t.deltaPosition.y*80/Screen.height);
                }
                if(t.phase==TouchPhase.Ended || t.phase==TouchPhase.Canceled)
                {
                    if(id==stick){stick=-1; axis=Vector2.zero;}
                    if(id==drag) drag=-1;
                    if(id==attackFinger) attackFinger=-1;
                }
            }
            if(!Application.isMobilePlatform && Input.GetMouseButton(1)) view.Orbit(Input.GetAxisRaw("Mouse X")*3,Input.GetAxisRaw("Mouse Y")*3);
            if(!Application.isMobilePlatform)
            {
                int button=BattleHud.Hit(Logical(Input.mousePosition));
                if(Input.GetMouseButtonDown(0))
                {
                    if(button==4) Dodge();
                    else if(button>0) Strike(button);
                }
                if(button==0 && Input.GetMouseButton(0)) Strike(0);
            }
            if(Input.GetKeyDown(KeyCode.LeftShift)) Dodge();
            if(attackFinger>=0 || Input.GetKey(KeyCode.Space)) Strike(0);
            if(Input.GetKeyDown(KeyCode.E)) Strike(1);
            if(Input.GetKeyDown(KeyCode.R)) Strike(2);
            if(Input.GetKeyDown(KeyCode.Q)) Strike(3);
        }
        Vector3 Direction()
        {
            Vector2 v=axis;
            if(!Application.isMobilePlatform) v+=new Vector2(Input.GetAxisRaw("Horizontal"),Input.GetAxisRaw("Vertical"));
            return view.Move(v);
        }
        void Dodge()
        {
            if(!duel.Dodge())return;
            var v=Direction();
            rollDirection=v.sqrMagnitude>.01f?v.normalized:(avatar.transform.position-enemy.position).normalized;
            swing=0;
        }
        void Strike(int action)
        {
            if(Ended || tree || duel.RollTime>0) return;
            int before=duel.Enemy;
            if(action==3) { if(!duel.Ward(Distance)) return; }
            else if(!duel.Attack(action,Distance)) return;
            swing=1;
            swingRate=1/Mathf.Clamp(duel.RecoveryLeft,.24f,.54f);
            avatar.AnimateStrike(action,duel.Combo);
            damage=before-duel.Enemy;
            if(damage>0){impact=1; damageTime=.56f;}
            var hero=avatar.transform;
            hero.LookAt(enemy.position);
            var line=arc.GetComponent<LineRenderer>();
            bool ranged=job>=2 && action<2;
            Color color=action==3?Color.cyan:action==2?(duel.Dark>duel.Light?new Color(.8f,.32f,1):new Color(1,.84f,.46f)):
                job==4?new Color(.67f,.48f,1):job==2?new Color(.5f,1,.48f):job==1?new Color(1,.43f,.17f):Color.cyan;
            line.startColor=color;
            line.endColor=Color.white;
            line.loop=action>=2;
            for(int i=0;i<49;i++)
            {
                float f=i/48f;
                float a=action>=2?i*2*Mathf.PI/49:(i-24)*.064f;
                float radius=action==2 && duel.Dark==5?3:action>=2?2:1.68f;
                float height=action>=2?-.65f:(f-.5f)*(duel.Combo==1?-1:1);
                line.SetPosition(i,ranged?new Vector3(0,Mathf.Sin(f*Mathf.PI)*.23f,Distance*f):
                    new Vector3(Mathf.Sin(a)*radius,height,Mathf.Cos(a)*radius));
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
            if(!playing)
            {
                if(Input.touchCount==1 && Input.GetTouch(0).position.x<Screen.width*.53f)
                    avatar.transform.Rotate(0,-Input.GetTouch(0).deltaPosition.x*.37f,0);
                if(!Application.isMobilePlatform && Input.GetMouseButton(1))
                    avatar.transform.Rotate(0,-Input.GetAxisRaw("Mouse X")*4,0);
                portraitZoom=Mathf.MoveTowards(portraitZoom,closeUp?1:0,Time.deltaTime*3);
                FramePortrait();
                avatar.Pose(0,0);
                return;
            }
            if(tree) return;
            float dt=Time.deltaTime;
            swing=Mathf.Max(0,swing-dt*swingRate);
            impact=Mathf.Max(0,impact-dt*4.8f);
            damageTime=Mathf.Max(0,damageTime-dt);
            enemy.localScale=new Vector3(1+impact*.085f,1-impact*.12f,1+impact*.085f);

            arc.gameObject.SetActive(swing>0);
            arc.GetComponent<LineRenderer>().widthMultiplier=swing*.18f;
            if(Ended){avatar.Pose(0,swing);return;}
            ReadInput();
            if(Ended) return;
            var hero=avatar.transform;
            var dir=Direction();
            bool rolling=duel.RollTime>0;
            if(rolling) dir=rollDirection;
            var old=hero.position;
            float step=rolling?Mathf.Min(dt,duel.RollTime)*8.6f:dt*4.7f;
            var next=old+dir*step;
            next.x=Mathf.Clamp(next.x,-4.45f,4.45f);
            next.z=Mathf.Clamp(next.z,-16,16);
            if((next-enemy.position).sqrMagnitude>.75f || (next-enemy.position).magnitude>Distance) motor.Move(next-old);
            if(!rolling && dir.sqrMagnitude>.01f && swing<.35f) hero.rotation=Quaternion.Slerp(hero.rotation,Quaternion.LookRotation(dir),dt*14);
            avatar.Pose((old-hero.position).magnitude/Mathf.Max(dt,.001f),swing,duel.RollTime/.32f);
            if(Distance>1.45f && Distance<10 && duel.Windup<=0)
                enemy.position=Vector3.MoveTowards(enemy.position,hero.position,dt*2.25f);
            enemy.LookAt(hero);
            duel.Tick(dt,Distance);
            grove.Telegraph(duel.Windup,impact);
            if(Ended){Finish();return;}
            warning.GetComponent<LineRenderer>().widthMultiplier=.05f+.22f*(1-duel.Windup/.8f);
            warning.position=enemy.position+Vector3.up*.055f;
            warning.gameObject.SetActive(duel.Windup>0);
            shield.position=hero.position+Vector3.up*.25f;
            shield.gameObject.SetActive(duel.Guard>0);
        }
        void LateUpdate()
        {
            if(!playing || failure!=null)return;
            var player=avatar.transform.position;
            view.Frame(cam,player,enemy.position,!Ended,impact);
            grove.Reveal(cam,player,enemy.position,!Ended && Distance<8);
            bool map=view.Mode==FieldCamera.View.Top && !Ended;
            if(pointer.gameObject.activeSelf!=map)pointer.gameObject.SetActive(map);
            if(map)pointer.SetPositionAndRotation(player+Vector3.up*.07f,avatar.transform.rotation);
        }
        static bool Button(float x,float y,float w,string label) => GUI.Button(new Rect(x,y,w,66),label);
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
                hud.Selection(seal);
                if(hud.Choice(new Rect(750,155,232,49),"Trocar morador",false,18)){opening=null;return;}
                if(hud.Choice(new Rect(996,155,232,49),"Rever prólogo",false,18)){opening=new Opening((int)opening.Choice);return;}
                for(int i=0;i<5;i++)
                    if(hud.Choice(new Rect(750,230+68*i,478,57),Duel.Names[i]+"    /    "+Duel.Skills[i],i==job) && job!=i){job=i; Preview();}
                hud.Text(new Vector2(218,665),"Arraste para girar",19,Color.white);
                if(hud.Choice(new Rect(406,637,222,55),closeUp?"Corpo inteiro":"Aproximar",closeUp,19)) closeUp=!closeUp;
                if(hud.Choice(new Rect(750,610,478,69),"Entrar na vila",true,25))Begin();
                return;
            }
            hud.Status(duel,Distance);
            if(damageTime>0 && !tree && !Ended)
            {
                var point=cam.WorldToScreenPoint(enemy.position+Vector3.up*2.25f);
                if(point.z>0)hud.Text(Logical(point)+Vector2.up*(damageTime*95-56),damage.ToString(),34,new Color(1,.85f,.39f));
            }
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
            if(!Ended)
            {
                int choice=hud.CameraBar((int)view.Mode);
                if(choice>=0 && !Application.isMobilePlatform) SwitchCamera(choice);
            }
            if((Ended || Distance>=10) && hud.Choice(new Rect(1100,25,160,56),"Evolução · "+duel.Points,true,17)){tree=true;ClearInput();return;}
            if(Ended)
            {
                GUI.Box(new Rect(400,210,480,295),duel.Enemy==0?"Freixo resistiu":"Você caiu");
                if(Button(430,295,420,"Novo confronto")) Begin();
                if(Button(430,385,420,"Trocar personagem")) Preview();
                return;
            }
            hud.Pad(duel,stick<0?new Vector2(166,553):Logical(origin),axis,attackFinger>=0);
        }
        static readonly string[] Dark={"Trevas · 3º golpe +6","Espinhos · 15 dano","Voragem · +8 Fúria","Sifão · 20 dano","Eclipse · +18 dano"};
        static readonly string[] Light={"Luz · 3º golpe +4 PV","Bastião · +1 s","Aurora · proteção","Renovar · +20 PV","Alvorada · +25 PV"};
    }
}

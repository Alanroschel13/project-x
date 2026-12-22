#include "AetherMode.h"
#include "Engine/Canvas.h"
#include "Engine/Texture2D.h"
#include "ImageUtils.h"
#include "Misc/Paths.h"
#include "InputCoreTypes.h"
IMPLEMENT_PRIMARY_GAME_MODULE(FDefaultGameModuleImpl, Aether, "Aether");

AAetherMode::AAetherMode()
{
    DefaultPawnClass = nullptr;
    PlayerControllerClass = AAetherController::StaticClass();
    HUDClass = AAetherHUD::StaticClass();
}

void AAetherController::PlayerTick(float DeltaTime)
{
    Super::PlayerTick(DeltaTime);
    int32 W,H;
    GetViewportSize(W,H);
    const float Scale=FMath::Min(W/800.f,H/360.f);
    if (Scale<=0) return;
    float DX=float(IsInputKeyDown(EKeys::D))-IsInputKeyDown(EKeys::A);
    float DY=float(IsInputKeyDown(EKeys::S))-IsInputKeyDown(EKeys::W);
    bool Attack=IsInputKeyDown(EKeys::SpaceBar);
    bool Dodge=IsInputKeyDown(EKeys::LeftShift);
    for (int i=0;i<4;++i)
    {
        float U=0,V=0;
        bool Down=false;
        GetInputTouchState(static_cast<ETouchIndex::Type>(i),U,V,Down);
        if (!Down) continue;
        U=(U-W*0.5f)/Scale+400;
        V=(V-H*0.5f)/Scale+180;
        if (U>=10 && U<=170 && V>=230 && V<=355)
        {
            DX=(U-90)/45;
            DY=(V-292)/45;
            if (DX*DX+DY*DY<0.04f) DX=DY=0;
        }
        if (V>=275 && V<=350)
        {
            Dodge |= U>=555 && U<655;
            Attack |= U>=665 && U<785;
        }
    }
    Stage.Tick(DeltaTime,DX,DY,Attack,Dodge);
}

void AAetherHUD::BeginPlay()
{
    Super::BeginPlay();
    auto LoadArt=[](const TCHAR* File){
        const FString Path=FPaths::Combine(FPaths::ProjectContentDir(),TEXT("StageArt"),File);
        UTexture2D* Result=FImageUtils::ImportFileAsTexture2D(Path);
        if (!Result) UE_LOG(LogTemp,Warning,TEXT("Arte indisponivel: %s"),*Path);
        return Result;
    };
    WarriorArt=LoadArt(TEXT("Warrior.png"));
    EnemyArt=LoadArt(TEXT("Enemies.png"));
    BossArt=LoadArt(TEXT("Boss.png"));
    BridgeArt=LoadArt(TEXT("Bridge.png"));
}

void AAetherHUD::DrawHUD()
{
    Super::DrawHUD();
    const auto* PC=Cast<AAetherController>(PlayerOwner);
    if (!Canvas || !PC) return;
    const auto& Level=PC->Stage;
    const auto& Fight=Level.fight;
    const float S=FMath::Min(Canvas->SizeX/800.f,Canvas->SizeY/360.f);
    if (S<=0) return;
    const float X=(Canvas->SizeX-800*S)/2,Y=(Canvas->SizeY-360*S)/2;
    const FLinearColor Blue(0.1f,0.75f,0.8f), Red(0.95f,0.22f,0.12f), Ink(0.035f,0.07f,0.12f);
    auto Box=[&](float L,float T,float W,float H,FLinearColor C){
        DrawRect(C,X+L*S,Y+T*S,W*S,H*S);
    };
    auto Label=[&](float L,float T,const FString& Text){
        DrawText(Text,FLinearColor::White,X+L*S,Y+T*S,nullptr,1.3f*S);
    };
    auto Ring=[&](float U,float V,float Radius,FLinearColor Color){
        for (int i=0;i<32;++i)
        {
            const float A=i*PI/16,B=(i+1)*PI/16;
            DrawLine(X+(U+Radius*FMath::Cos(A))*S,Y+(V+Radius*FMath::Sin(A))*S,
                     X+(U+Radius*FMath::Cos(B))*S,Y+(V+Radius*FMath::Sin(B))*S,Color,2*S);
        }
    };
    const TCHAR* Names[]={TEXT("ABRIGO"),TEXT("CARANGUEJO DE BRONZE"),TEXT("LANCEIRO OCO"),
        TEXT("MARIPOSA DE SAL"),TEXT("MESTRE DAS CORRENTES"),TEXT("SINEIRO")};
    const int Wave=Level.wave;
    Box(0,0,800,360,Ink);
    if (BridgeArt)
        DrawTexture(BridgeArt,X,Y,800*S,360*S,0,0.14f,1,0.66f);
    Box(0,0,800,60,FLinearColor(0.01f,0.025f,0.05f,0.9f));
    Label(20,15,TEXT("GUERREIRO"));
    Label(344,15,Wave==0?TEXT("ABRIGO"):Wave==1?TEXT("MARGEM"):Wave<5?TEXT("PONTE"):TEXT("PATIO"));
    Box(20,42,Fight.health*2.7f,8,Blue);
    if (Wave)
    {
        Label(510,15,Names[Wave]);
        if (Fight.Enraged()) Label(750,15,TEXT("II"));
        Box(510,42,270.f*Fight.boss/Level.Life[Wave],8,Red);
    }
    if (!Level.Waiting())
    {
        if (Fight.strike<=0.55f) Ring(Fight.enemy,Fight.enemyY,95,Red);
        // Anchor each pose at its feet. Reverse U when facing the other side.
        auto Pose=[&](UTexture2D* Art,float Px,float Py,float Size,float PivotX,float PivotY,
                      bool Flip,FLinearColor Tint,float U,float V,float Span)
        {
            if (!Art) { Box(Px-10,Py-25,20,25,Tint); return; }
            const float Left=Px-Size*(Flip?1-PivotX:PivotX);
            DrawTexture(Art,X+Left*S,Y+(Py-PivotY*Size)*S,Size*S,Size*S,
                        Flip?U+Span:U,V,Flip?-Span:Span,Span,Tint);
        };
        auto Hero=[&](){
            Pose(WarriorArt,Fight.x,Fight.y,84,0.36f,0.93f,Fight.x>Fight.enemy,
                 Fight.dodge>0.9f?Blue:FLinearColor::White,0,0,1);
        };
        auto Foe=[&](){
            const bool Flip=Fight.enemy<Fight.x;
            if (Wave==5)
                Pose(BossArt,Fight.enemy,Fight.enemyY,112,0.45f,0.97f,Flip,
                     Fight.Enraged()?FLinearColor(1,0.6f,0.45f):FLinearColor::White,0,0,1);
            else
            {
                constexpr float Sizes[]={0,76,91,72,104};
                constexpr float Origins[]={0,0,627,0,598};
                constexpr float Feet[]={0,0.86f,0.89f,0.98f,0.90f};
                Pose(EnemyArt,Fight.enemy,Fight.enemyY,Sizes[Wave],0.5f,Feet[Wave],Flip,
                     FLinearColor::White,Origins[Wave]/1254.f,Wave>2?0.5f:0.f,0.5f);
            }
        };
        if (Fight.y>Fight.enemyY) { Foe(); Hero(); }
        else { Hero(); Foe(); }
        if (Fight.delay>0.15f) Ring(Fight.x,Fight.y,110,Blue);
        Box(10,230,160,125,FLinearColor(0,0,0,0.35f));
        Ring(90,292,45,Blue);
        Label(60,282,TEXT("MOVER"));
        Box(555,275,100,75,Fight.dodge>0?Ink:Blue);
        Label(565,303,TEXT("ESQUIVA"));
    }
    else
    {
        Box(115,130,570,62,Ink);
        Label(170,150,Level.Won()?TEXT("Vitoria! Uma voz sob a ponte chama seu nome."):
              Level.Lost()?TEXT("Derrota. Volte ao abrigo."):Wave?TEXT("Caminho livre. Recupere ate 20 PV e avance."):
              TEXT("A Ponte dos Nomes   /   Silencie o Sineiro."));
    }
    Box(665,275,120,75,Red);
    Label(681,303,Level.Waiting()?(Level.Lost()||Level.Won()?TEXT("VOLTAR"):TEXT("AVANCAR")):TEXT("ATACAR"));
}

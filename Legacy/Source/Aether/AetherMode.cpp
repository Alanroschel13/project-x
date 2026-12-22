#include "AetherMode.h"
#include "AetherSave.h"
#include "Kismet/GameplayStatics.h"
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

static FString ProfileName(int32 Number)
{
    return FString::Printf(TEXT("Aether_Warrior_%d"),Number);
}

void AAetherController::BeginPlay()
{
    Super::BeginPlay();
    if (IsLocalController()) OpenSlot(1);
}

void AAetherController::OpenSlot(int32 Number)
{
    if (Dirty) return;
    const FString Name=ProfileName(Number);
    Aether::Profile Data;
    if (UGameplayStatics::DoesSaveGameExist(Name,0))
    {
        auto* Saved=Cast<UAetherSave>(UGameplayStatics::LoadGameFromSlot(Name,0));
        if (!Saved || !Data.Restore(Saved->Format,Saved->Points,Saved->Blade,Saved->Coat))
        {
            SlotNumber=Number;
            SaveError=true;
            return;
        }
    }
    SlotNumber=Number;
    Stage.Camp(Data);
    SaveError=false;
}

void AAetherController::Persist()
{
    auto* Data=Cast<UAetherSave>(UGameplayStatics::CreateSaveGameObject(UAetherSave::StaticClass()));
    Dirty=true;
    if (Data)
    {
        Data->Format=1;
        Data->Points=Stage.profile.xp;
        Data->Blade=Stage.profile.weapon;
        Data->Coat=Stage.profile.armor;
        Dirty=!UGameplayStatics::SaveGameToSlot(Data,ProfileName(SlotNumber),0);
    }
    SaveError=Dirty;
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
    const FKey Actions[]={EKeys::One,EKeys::Two,EKeys::Three,EKeys::Four};
    int Choice=-1;
    for (int i=0;i<4;++i) if (IsInputKeyDown(Actions[i])) Choice=i;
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
            if (U>=180 && U<548) Choice=int((U-180)/92);
            Dodge |= U>=555 && U<655;
            Attack |= U>=665 && U<785;
        }
    }
    const int Selected=HeldAction?-1:Choice;
    HeldAction=Choice>=0;
    if (Stage.wave==0 && Selected>=0)
    {
        if (Selected==0)
        {
            if (Dirty) Persist();
            else OpenSlot(SlotNumber%3+1);
        }
        else if (!SaveError && Selected<=2)
        {
            auto Data=Stage.profile;
            int& Item=Selected==1?Data.weapon:Data.armor;
            Item=(Item+1)%Data.Available();
            Stage.Camp(Data);
            Persist();
        }

        return;
    }
    if (SaveError && !Dirty && Stage.wave==0) return;
    const bool Active=!Stage.Waiting();
    Stage.Tick(DeltaTime,DX,DY,Attack,Dodge,Selected);
    if (Active && Stage.Waiting() && Stage.fight.boss==0) Persist();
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
    Box(20,42,270.f*Fight.health/Fight.maxHP,8,Blue);
    Box(20,52,2.7f*Fight.rage,4,FLinearColor(1,0.55f,0.08f));
    Label(155,15,FString::Printf(TEXT("Nv.%d  %d XP"),Level.profile.Rank(),Level.profile.xp));
    if (PC->SaveError) Label(245,72,TEXT("Erro ao salvar ou abrir perfil"));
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
        if (Fight.guard>0) Ring(Fight.x,Fight.y,36,Blue);
        const TCHAR* Skills[]={TEXT("CORTE"),TEXT("GUARDA"),TEXT("CURA"),TEXT("RUPTURA")};
        for (int i=0;i<4;++i)
        {
            const float L=180+92*i;
            const bool Ready=Fight.cooldown[i]<=0 && Fight.rage>=Fight.Cost[i];
            Box(L,275,89,75,Ready?FLinearColor(0.1f,0.35f,0.35f):Ink);
            Label(L+6,285,Skills[i]);
            Label(L+6,313,Fight.cooldown[i]>0?FString::Printf(TEXT("%.1fs"),Fight.cooldown[i]):
                  FString::Printf(TEXT("%d F"),Fight.Cost[i]));
        }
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
    if (!Wave)
    {
        for (int i=0;i<3;++i) Box(180+92*i,275,89,75,Ink);
        Label(186,300,FString::Printf(TEXT("SLOT %d"),PC->SlotNumber));
        Label(276,300,FString::Printf(TEXT("ARMA %d"),Level.profile.weapon+1));
        Label(368,300,FString::Printf(TEXT("TRAJE %d"),Level.profile.armor+1));
    }
    Box(665,275,120,75,Red);
    Label(681,303,Level.Waiting()?(Level.Lost()||Level.Won()?TEXT("VOLTAR"):TEXT("AVANCAR")):TEXT("ATACAR"));
}

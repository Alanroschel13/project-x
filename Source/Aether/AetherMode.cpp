#include "AetherMode.h"
#include "Engine/Canvas.h"
#include "Engine/World.h"
#include "GameFramework/PlayerController.h"
#include "InputCoreTypes.h"
IMPLEMENT_PRIMARY_GAME_MODULE(FDefaultGameModuleImpl, Aether, "Aether");

AAetherMode::AAetherMode()
{
    DefaultPawnClass = nullptr;
    HUDClass = AAetherHUD::StaticClass();
}

void AAetherHUD::DrawHUD()
{
    Super::DrawHUD();
    if (!Canvas || !PlayerOwner) return;
    const float S = FMath::Min(Canvas->SizeX / 800.f, Canvas->SizeY / 360.f);
    if (S <= 0) return;
    const float X = (Canvas->SizeX - 800*S)/2, Y = (Canvas->SizeY - 360*S)/2;
    bool Keys[] = {PlayerOwner->IsInputKeyDown(EKeys::A), PlayerOwner->IsInputKeyDown(EKeys::D),
                   PlayerOwner->IsInputKeyDown(EKeys::LeftShift), PlayerOwner->IsInputKeyDown(EKeys::SpaceBar)};
    for (int i=0; i<4; ++i)
    {
        float U,V;
        bool Down;
        PlayerOwner->GetInputTouchState(static_cast<ETouchIndex::Type>(i),U,V,Down);
        if (!Down) continue;
        U=(U-X)/S; V=(V-Y)/S;
        const int Slot = int(U/100);
        if (V>=275 && V<=355 && U>=0 && U<800 && (Slot<2 || Slot>=6))
            Keys[Slot<2 ? Slot : Slot-4]=true;
    }
    if (Duel.Finished())
    {
        if (Keys[3] && !Held) Duel = {};
    }
    else Duel.Step(FMath::Min(GetWorld()->GetDeltaSeconds(),0.05f),float(Keys[1])-Keys[0],Keys[3],Keys[2]);
    Held=Keys[3];
    const FLinearColor Blue(0.1f,0.75f,0.8f), Red(0.95f,0.22f,0.12f);
    auto Box = [&](float L,float T,float W,float H,FLinearColor C){
        DrawRect(C,X+L*S,Y+T*S,W*S,H*S);
    };
    auto Label = [&](float L,float T,const FString& Text){
        DrawText(Text,FLinearColor::White,X+L*S,Y+T*S,nullptr,1.4f*S);
    };
    Box(0,0,800,360,FLinearColor(0.025f,0.04f,0.08f));
    Label(20,15,TEXT("GUERREIRO"));
    Label(510,15,Duel.Enraged()?TEXT("SINEIRO  /  II"):TEXT("SINEIRO  /  I"));
    Box(20,42,Duel.health*2.7f,8,Blue);
    Box(510,42,Duel.boss*1.8f,8,Red);
    Box(0,226,800,2,Blue);
    if (Duel.strike<=0.55f && !Duel.Finished()) Box(Duel.enemy-95,215,190,10,Red);
    Box(Duel.enemy-21,149,42,76,Red);
    Box(Duel.x-14,174,28,51,Duel.dodge>0.9f ? FLinearColor::White : Blue);
    if (Duel.delay>0.15f) Box(Duel.x+(Duel.enemy>Duel.x?0:-110),194,110,5,FLinearColor::White);
    if (Duel.Finished()) Label(250,90,Duel.boss==0?TEXT("VITORIA  /  ATACAR para repetir"):TEXT("DERROTA  /  ATACAR para repetir"));
    const TCHAR* Labels[]={TEXT("<"),TEXT(">"),TEXT("ESQUIVA"),TEXT("ATACAR")};
    for (int i=0;i<4;++i)
    {
        const float L=(i<2?i:i+4)*100.f;
        Box(L+3,275,94,80,Keys[i]?Blue:FLinearColor(0.1f,0.16f,0.24f));
        Label(L+10,303,Labels[i]);
    }
}

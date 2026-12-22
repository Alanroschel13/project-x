#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/HUD.h"
#include "Duel.h"
#include "AetherMode.generated.h"

UCLASS()
class AAetherMode : public AGameModeBase
{
    GENERATED_BODY()
public:
    AAetherMode();
};

UCLASS()
class AAetherHUD : public AHUD
{
    GENERATED_BODY()
    Aether::Duel Duel;
    bool Held = false;
public:
    virtual void DrawHUD() override;
};

#pragma once
#include "CoreMinimal.h"
#include "GameFramework/GameModeBase.h"
#include "GameFramework/PlayerController.h"
#include "GameFramework/HUD.h"
#include "Stage.h"
#include "AetherMode.generated.h"

UCLASS()
class AAetherMode : public AGameModeBase
{
    GENERATED_BODY()
public:
    AAetherMode();
};

UCLASS()
class AAetherController : public APlayerController
{
    GENERATED_BODY()
public:
    Aether::Stage Stage;
    virtual void PlayerTick(float DeltaTime) override;
};

UCLASS()
class AAetherHUD : public AHUD
{
    GENERATED_BODY()
public:
    virtual void DrawHUD() override;
};

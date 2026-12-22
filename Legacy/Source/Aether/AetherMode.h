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
    int32 SlotNumber=1;
    bool SaveError=false;
    virtual void BeginPlay() override;
private:
    bool HeldAction=false;
    bool Dirty=false;
    void OpenSlot(int32 Number);
    void Persist();
public:
    virtual void PlayerTick(float DeltaTime) override;
};

UCLASS()
class AAetherHUD : public AHUD
{
    GENERATED_BODY()
public:
    virtual void BeginPlay() override;
    UPROPERTY(Transient)
    TObjectPtr<UTexture2D> WarriorArt;
    UPROPERTY(Transient)
    TObjectPtr<UTexture2D> EnemyArt;
    UPROPERTY(Transient)
    TObjectPtr<UTexture2D> BossArt;
    UPROPERTY(Transient)
    TObjectPtr<UTexture2D> BridgeArt;
    virtual void DrawHUD() override;
};

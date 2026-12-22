#pragma once
#include "CoreMinimal.h"
#include "GameFramework/SaveGame.h"
#include "AetherSave.generated.h"

UCLASS()
class UAetherSave : public USaveGame
{
    GENERATED_BODY()
public:
    UPROPERTY(SaveGame)
    int32 Format = 0;
    UPROPERTY(SaveGame)
    int32 Points = 0;
    UPROPERTY(SaveGame)
    int32 Blade = 0;
    UPROPERTY(SaveGame)
    int32 Coat = 0;
};

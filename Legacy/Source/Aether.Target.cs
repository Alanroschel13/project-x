using UnrealBuildTool;
public class AetherTarget : TargetRules
{
    public AetherTarget(TargetInfo target) : base(target)
    {
        Type = TargetType.Game;
        DefaultBuildSettings = BuildSettingsVersion.V5;
        ExtraModuleNames.Add("Aether");
    }
}

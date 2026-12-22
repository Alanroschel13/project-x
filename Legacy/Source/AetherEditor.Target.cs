using UnrealBuildTool;
public class AetherEditorTarget : TargetRules
{
    public AetherEditorTarget(TargetInfo target) : base(target)
    {
        Type = TargetType.Editor;
        DefaultBuildSettings = BuildSettingsVersion.V5;
        ExtraModuleNames.Add("Aether");
    }
}

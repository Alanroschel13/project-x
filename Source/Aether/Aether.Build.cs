using UnrealBuildTool;
public class Aether : ModuleRules
{
    public Aether(ReadOnlyTargetRules target) : base(target)
    {
        PCHUsage = PCHUsageMode.UseExplicitOrSharedPCHs;
        PublicDependencyModuleNames.AddRange(new[] {"Core","CoreUObject","Engine","InputCore","Paper2D"});
    }
}

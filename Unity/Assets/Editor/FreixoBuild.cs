using System;
using System.IO;
using UnityEditor;
using UnityEditor.Build;
using UnityEditor.Build.Reporting;
using UnityEditor.SceneManagement;
using UnityEngine;
using UnityEngine.Rendering;
using UnityEngine.Rendering.Universal;

public static class FreixoBuild
{
    const string ScenePath="Assets/Freixo.unity";
    static void MaterialAsset(string name,string shader)
    {
        string path="Assets/Resources/"+name+".mat";
        if(AssetDatabase.LoadAssetAtPath<Material>(path)) return;
        var source=Shader.Find(shader);
        if(!source) throw new BuildFailedException(shader);
        var mat=new Material(source);
        if(mat.HasProperty("_Smoothness")) mat.SetFloat("_Smoothness",.09f);
        AssetDatabase.CreateAsset(mat,path);
    }

    [MenuItem("Freixo/Preparar vila")]
    public static void Prepare()
    {
        if(!Application.isBatchMode && !EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
        const string path="Assets/FreixoURP.asset";
        var pipeline=AssetDatabase.LoadAssetAtPath<UniversalRenderPipelineAsset>(path);
        if(!pipeline)
        {
            var renderer=ScriptableObject.CreateInstance<UniversalRendererData>();
            AssetDatabase.CreateAsset(renderer,"Assets/FreixoRenderer.asset");
            pipeline=UniversalRenderPipelineAsset.Create(renderer);
            pipeline.msaaSampleCount=2;
            pipeline.shadowDistance=24;
            AssetDatabase.CreateAsset(pipeline,path);
        }
        GraphicsSettings.defaultRenderPipeline=pipeline;
        QualitySettings.renderPipeline=pipeline;
        PlayerSettings.colorSpace=ColorSpace.Gamma;
        PlayerSettings.defaultInterfaceOrientation=UIOrientation.LandscapeLeft;
        PlayerSettings.SetApplicationIdentifier(NamedBuildTarget.Android,"com.projectaether.freixo.unitytest");
        PlayerSettings.SetScriptingBackend(NamedBuildTarget.Android,ScriptingImplementation.IL2CPP);
        PlayerSettings.Android.targetArchitectures=AndroidArchitecture.ARM64;
        MaterialAsset("Village","Universal Render Pipeline/Lit");
        MaterialAsset("Glow","Freixo/Paint");
        if(!File.Exists(ScenePath))
        {
            var scene=EditorSceneManager.NewScene(NewSceneSetup.EmptyScene,NewSceneMode.Single);
            var camera=new GameObject("Camera").AddComponent<Camera>();
            camera.tag="MainCamera";
            camera.nearClipPlane=.08f;
            camera.farClipPlane=100;
            camera.fieldOfView=49;
            camera.clearFlags=CameraClearFlags.SolidColor;
            camera.backgroundColor=new Color32(136,211,246,255);
            camera.GetUniversalAdditionalCameraData();
            var sun=new GameObject("Sol").AddComponent<Light>();
            sun.type=LightType.Directional;
            sun.transform.rotation=Quaternion.Euler(48,-35,0);
            sun.shadows=LightShadows.Hard;
            RenderSettings.ambientMode=AmbientMode.Flat;
            RenderSettings.ambientLight=new Color(.59f,.63f,.7f);
            RenderSettings.fog=true;
            RenderSettings.fogColor=camera.backgroundColor;
            RenderSettings.fogMode=FogMode.Linear;
            RenderSettings.fogStartDistance=12;
            RenderSettings.fogEndDistance=42;
            new GameObject("Freixo").AddComponent<Freixo.FreixoGame>();
            if(!EditorSceneManager.SaveScene(scene,ScenePath)) throw new BuildFailedException(ScenePath);
        }
        else EditorSceneManager.OpenScene(ScenePath);
        EditorBuildSettings.scenes=new[]{new EditorBuildSettingsScene(ScenePath,true)};
        AssetDatabase.SaveAssets();
    }

    public static void Android()
    {
        if(EditorUserBuildSettings.activeBuildTarget!=BuildTarget.Android)
            throw new BuildFailedException("Requer -buildTarget Android");
        Prepare();
        Directory.CreateDirectory("Builds");
        EditorUserBuildSettings.buildAppBundle=false;
        EditorUserBuildSettings.androidBuildSubtarget=MobileTextureSubtarget.ASTC;
        var report=BuildPipeline.BuildPlayer(new[]{ScenePath},"Builds/Freixo.apk",BuildTarget.Android,BuildOptions.Development);
        if(report.summary.result!=BuildResult.Succeeded) throw new BuildFailedException(report.summary.result.ToString());
    }
}

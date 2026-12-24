using System;
using System.IO;
using System.IO.Compression;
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
        ValidateContent();
        Configure();
    }
    static Mesh Shape(PrimitiveType type)
    {
        var primitive=GameObject.CreatePrimitive(type);
        try
        {
            var mesh=primitive.GetComponent<MeshFilter>().sharedMesh;
            if(!mesh || !EditorUtility.IsPersistent(mesh))
                throw new BuildFailedException("Malha ausente: "+type);
            return mesh;
        }
        finally { UnityEngine.Object.DestroyImmediate(primitive); }
    }

    static void Configure()
    {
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

        }
        else EditorSceneManager.OpenScene(ScenePath);
        var game=UnityEngine.Object.FindFirstObjectByType<Freixo.FreixoGame>();
        if(!game || !Camera.main) throw new BuildFailedException("Cena sem controlador ou câmera principal");
        if(!game.TryGetComponent<Freixo.Grove>(out var grove)) grove=game.gameObject.AddComponent<Freixo.Grove>();
        grove.Bind(Shape(PrimitiveType.Cube),Shape(PrimitiveType.Sphere),
                   Shape(PrimitiveType.Cylinder),Shape(PrimitiveType.Capsule),
                   AssetDatabase.LoadAssetAtPath<Material>("Assets/Resources/Village.mat"));
        EditorUtility.SetDirty(grove);
        if(!EditorSceneManager.SaveScene(game.gameObject.scene,ScenePath)) throw new BuildFailedException(ScenePath);
        EditorSceneManager.OpenScene(ScenePath);
        var saved=UnityEngine.Object.FindFirstObjectByType<Freixo.FreixoGame>();
        if(!saved || !saved.TryGetComponent<Freixo.Grove>(out var scenery) || !scenery.HasAssets)
            throw new BuildFailedException("Referências da vila perdidas ao salvar Freixo");
        ValidateViews(Camera.main);
        EditorBuildSettings.scenes=new[]{new EditorBuildSettingsScene(ScenePath,true)};
        AssetDatabase.SaveAssets();
    }

    // Run on the build runner using Unity's own projection and quaternion math.
    static void ValidateViews(Camera source)
    {
        var test=new GameObject("Camera check",typeof(Camera));
        try
        {
            var camera=test.GetComponent<Camera>();
            camera.enabled=false;
            camera.fieldOfView=source.fieldOfView;
            var rig=new Freixo.FieldCamera();
            var hero=new Vector3(1,0,-5);
            foreach(float aspect in new[]{16f/9,20f/9,4f/3})
            {
                camera.aspect=aspect;
                foreach(int mode in new[]{0,1,2})
                {
                    rig.Select(mode);
                    rig.ResetRotation();
                    rig.Orbit(39,-8);
                    foreach(float zoom in new[]{-100f,100f})
                    {
                        rig.Zoom(zoom);
                        rig.Frame(camera,hero,hero+Vector3.forward*2,true,0);
                        if(camera.orthographic!=(mode!=2))
                            throw new BuildFailedException("Projeção incorreta");
                        foreach(float height in new[]{0f,2.1f})
                        {
                            var screen=camera.WorldToViewportPoint(hero+Vector3.up*height);
                            if(!(screen.z>0 && screen.x>.04f && screen.x<.96f && screen.y>.04f && screen.y<.96f))
                                throw new BuildFailedException($"Herói fora do quadro: modo {mode} em {aspect}, {screen}");
                        }
                        foreach(var axis in new[]{Vector2.up,Vector2.right,new Vector2(.3f,.4f)})
                        {
                            var motion=rig.Move(axis);
                            var local=camera.transform.InverseTransformDirection(motion);
                            var projected=new Vector2(local.x,local.y).normalized;
                            if(Mathf.Abs(motion.magnitude-axis.magnitude)>.001f ||
                                (camera.orthographic && Vector2.Dot(projected,axis.normalized)<.999f))
                                throw new BuildFailedException("Direção ou velocidade da câmera incorreta");
                        }
                    }
                }
            }
            Debug.Log("PASS Freixo 2D / 2,5D / 3D");
        }
        finally { UnityEngine.Object.DestroyImmediate(test); }
    }

    static void ValidateContent()
    {
        string[] roles={"tank","warrior","archer","support","mage"};
        foreach(string prefix in new[]{"m_","f_"})
            foreach(string role in roles)
                if(!Resources.Load<TextAsset>(prefix+role) || !Resources.Load<Texture2D>("h_"+prefix+role))
                    throw new BuildFailedException("Modelo ou pintura ausente: "+prefix+role);
        foreach(string art in Freixo.Opening.Art)
            if(!Resources.Load<Texture2D>(art)) throw new BuildFailedException("Cena ausente: "+art);
        if(!Resources.Load<Texture2D>("Moradores")) throw new BuildFailedException("Retrato ausente: Moradores");
        if(!Resources.Load<TextAsset>("Valley") || !Resources.Load<Texture2D>("Atlas") || !Resources.Load<Texture2D>("ValleyGround"))
            throw new BuildFailedException("Recursos da ilha ausentes");
        foreach(string name in new[]{"Paint","Hero","Landscape"})
        {
            var shader=Resources.Load<Shader>(name);
            if(!shader || ShaderUtil.ShaderHasError(shader)) throw new BuildFailedException("Verifique o shader "+name);
        }
    }

    [MenuItem("Freixo/Gerar APK de teste")]
    public static void Android()
    {
        if(EditorUserBuildSettings.activeBuildTarget!=BuildTarget.Android)
            throw new BuildFailedException("Requer -buildTarget Android");
        if(!Application.isBatchMode && !EditorSceneManager.SaveCurrentModifiedScenesIfUserWantsTo()) return;
        ValidateContent();
        Configure();
        Directory.CreateDirectory("Builds");
        EditorUserBuildSettings.buildAppBundle=false;
        EditorUserBuildSettings.androidBuildSubtarget=MobileTextureSubtarget.ASTC;
        var report=BuildPipeline.BuildPlayer(new[]{ScenePath},"Builds/Freixo.apk",BuildTarget.Android,BuildOptions.Development);
        if(report.summary.result!=BuildResult.Succeeded) throw new BuildFailedException(report.summary.result.ToString());
        using(var file=File.OpenRead(report.summary.outputPath))
        using(var apk=new ZipArchive(file,ZipArchiveMode.Read))
        {
            foreach(string name in new[]{"AndroidManifest.xml","lib/arm64-v8a/libunity.so","lib/arm64-v8a/libil2cpp.so"})
                if(apk.GetEntry(name)==null) throw new BuildFailedException("APK incompleto: "+name);
        }
        Debug.Log("Freixo ARM64: "+report.summary.outputPath);
    }
}

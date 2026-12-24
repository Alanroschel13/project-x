// Heróis pintados: a ilustração é a textura, com luz em degraus e contorno a traço.
// Cor do vértice: R espessura do contorno, G quanto a luz atua, A brilho próprio.
Shader "Freixo/Hero" {
Properties { _MainTex("Ilustração",2D)="white" {}
_Outline("Contorno em metros",Float)=.0034 }
SubShader {
 Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" }
 HLSLINCLUDE
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
 TEXTURE2D(_MainTex); SAMPLER(sampler_MainTex);
 float _Outline;
 struct Input { float3 p:POSITION; float3 n:NORMAL; float4 c:COLOR; float2 uv:TEXCOORD0; };
 ENDHLSL
 Pass {
 Name "Hero"
 Tags { "LightMode"="UniversalForward" }
 Cull Back
 HLSLPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 struct Output { float4 p:SV_POSITION; float2 uv:TEXCOORD0; float3 n:TEXCOORD1; float3 eye:TEXCOORD2; float2 k:TEXCOORD3; };
 Output vert(Input v) {
    Output o;
    float3 world=TransformObjectToWorld(v.p);
    o.p=TransformWorldToHClip(world);
    o.n=TransformObjectToWorldNormal(v.n);
    o.eye=GetWorldSpaceViewDir(world);
    o.uv=v.uv;
    o.k=v.c.ga;
    return o;
 }
 half4 frag(Output i):SV_Target {
    float3 n=normalize(i.n);
    float3 art=SAMPLE_TEXTURE2D(_MainTex,sampler_MainTex,i.uv).rgb;
    float sun=dot(n,normalize(float3(-.35,.75,-.55)));
    float3 tone=lerp(float3(.74,.73,.86),float3(1,1,1),smoothstep(-.32,-.16,sun));
    tone=lerp(tone,float3(1.06,1.04,1),smoothstep(.72,.86,sun));
    tone=lerp(float3(1,1,1),tone,i.k.x);
    float rim=i.k.x*pow(saturate(1-dot(n,normalize(i.eye))),3.5)*smoothstep(-.2,.6,sun);
    float3 color=art*tone+rim*float3(.16,.17,.22);
    return half4(lerp(color,art*1.12,i.k.y),1);
 }
 ENDHLSL
 }
 Pass {
 Name "Outline"
 Tags { "LightMode"="SRPDefaultUnlit" }
 Cull Front
 HLSLPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 struct Output { float4 p:SV_POSITION; float2 uv:TEXCOORD0; };
 Output vert(Input v) {
    Output o;
    o.p=TransformObjectToHClip(v.p+v.n*(_Outline*v.c.r));
    o.uv=v.uv;
    return o;
 }
 half4 frag(Output i):SV_Target {
    float3 art=SAMPLE_TEXTURE2D(_MainTex,sampler_MainTex,i.uv).rgb;
    return half4(art*lerp(float3(.2,.16,.2),float3(.5,.45,.52),art),1);
 }
 ENDHLSL
 }
 UsePass "Universal Render Pipeline/Lit/ShadowCaster"
}
}

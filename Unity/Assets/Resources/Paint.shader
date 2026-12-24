Shader "Freixo/Paint" {
Properties { _MainTex("Rosto",2D)="white" {} }
SubShader {
 Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" }
 Pass {
 Cull Off
 HLSLPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
 TEXTURE2D(_MainTex); SAMPLER(sampler_MainTex);
 struct Input { float3 p:POSITION; float3 n:NORMAL; float4 c:COLOR; float2 uv:TEXCOORD0; };
 struct Output { float4 p:SV_POSITION; float3 n:TEXCOORD0; float3 c:COLOR; float2 uv:TEXCOORD1; float3 eye:TEXCOORD2; float mask:TEXCOORD3; };
 Output vert(Input v) {
    Output o;
    o.p=TransformObjectToHClip(v.p);
    o.n=TransformObjectToWorldNormal(v.n);
    o.eye=GetWorldSpaceViewDir(TransformObjectToWorld(v.p));
    o.c=v.c.rgb;
    o.uv=v.uv;
    o.mask=v.uv.x>.01 && v.p.y<.23 ? smoothstep(.043,.095,v.p.z):0;
    return o;
 }
 half4 frag(Output i):SV_Target {
    float3 n=normalize(i.n);
    float sun=dot(n,normalize(float3(-.5,.85,-.33)));
    float3 col=lerp(i.c,SAMPLE_TEXTURE2D(_MainTex,sampler_MainTex,i.uv).rgb,i.mask);
    float rim=pow(saturate(1-abs(dot(n,normalize(i.eye)))),3);
    return half4(col*(.59+.24*smoothstep(-.24,-.13,sun)+.18*saturate(sun))+rim*.09,1);
 }
 ENDHLSL
 }
}
}

Shader "Freixo/Paint" {
Properties { _MainTex("Rosto",2D)="white" {}
_Wardrobe("Traje",2D)="white" {} }
SubShader {
 Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" }
 Pass {
 Cull Off
 HLSLPROGRAM
 #pragma vertex vert
 #pragma fragment frag
 #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
 TEXTURE2D(_MainTex); SAMPLER(sampler_MainTex);
 TEXTURE2D(_Wardrobe); SAMPLER(sampler_Wardrobe);
 struct Input { float3 p:POSITION; float3 n:NORMAL; float4 c:COLOR; float2 uv:TEXCOORD0; };
 struct Output { float4 p:SV_POSITION; float3 n:TEXCOORD0; float3 c:COLOR; float2 uv:TEXCOORD1; float3 eye:TEXCOORD2; float mask:TEXCOORD3; float gloss:TEXCOORD4; };
 Output vert(Input v) {
    Output o;
    // Negative U is untextured trim, [0,1] is the face, 1+U is the costume.
    o.p=TransformObjectToHClip(v.p);
    o.n=TransformObjectToWorldNormal(v.n);
    o.eye=GetWorldSpaceViewDir(TransformObjectToWorld(v.p));
    o.c=v.c.rgb;
    o.gloss=max(-v.uv.x,step(.86,v.c.r)*step(.65,v.c.g)*.44);
    o.uv=v.uv;
    o.mask=v.uv.x>.01 && v.uv.x<1 && v.p.y<.23 ? smoothstep(.045,.088,v.p.z):0;
    return o;
 }
 half4 frag(Output i):SV_Target {
    float3 n=normalize(i.n);
    float sun=dot(n,normalize(float3(-.5,.85,-.33)));
    float3 col=lerp(i.c,SAMPLE_TEXTURE2D(_MainTex,sampler_MainTex,i.uv).rgb,i.mask);
    float fabric=step(1.0,i.uv.x);
    float3 dye=SAMPLE_TEXTURE2D(_Wardrobe,sampler_Wardrobe,i.uv-float2(1,0)).rgb;
    col=lerp(col,dye,fabric);
    float rim=pow(saturate(1-abs(dot(n,normalize(i.eye)))),3);
    float3 shadow=lerp(float3(.54,.57,.73),float3(.87,.86,.93),smoothstep(-.17,-.10,sun));
    float3 tone=lerp(shadow,float3(1.06,1.025,.97),smoothstep(.40,.49,sun));
    float3 h=normalize(normalize(i.eye)+normalize(float3(-.42,.82,.38)));
    float glint=smoothstep(.91,.95,dot(n,h))*i.gloss;
    float3 color=col*lerp(tone,float3(1.03,.99,1),i.mask);
    color=lerp(color,col*lerp(tone,float3(1,1,1),.42),fabric);
    color+=glint*(1-i.mask)*(1-fabric)*float3(.3,.24,.19)+rim*float3(.13,.15,.21);
    color*=1-.33*smoothstep(.72,.97,rim);
    return half4(color,1);
 }
 ENDHLSL
 }
 UsePass "Universal Render Pipeline/Lit/ShadowCaster"
}
}

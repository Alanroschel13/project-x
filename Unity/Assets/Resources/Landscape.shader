Shader "Freixo/Landscape"
{
 Properties { _Ground("Ground",2D)="white" {} _Kind("Layer",Float)=0 }
 SubShader
 {
  Tags { "RenderPipeline"="UniversalPipeline" "RenderType"="Opaque" }
  Pass
  {
   Cull Off
   HLSLPROGRAM
   #pragma vertex vert
   #pragma fragment frag
   #include "Packages/com.unity.render-pipelines.universal/ShaderLibrary/Core.hlsl"
   TEXTURE2D(_Ground);
   SAMPLER(sampler_Ground);
   CBUFFER_START(UnityPerMaterial)
    float _Kind;
   CBUFFER_END
   float4 _Explorer, _Opponent;
   struct A {float3 pos:POSITION; half4 color:COLOR;};
   struct V {float4 pos:SV_POSITION; half3 color:COLOR; float3 world:TEXCOORD0;};
   V vert(A a)
   {
       V o;
       float3 p=TransformObjectToWorld(a.pos);
       if(_Kind==4) p.x+=.06*sin(p.z*1.6+p.x+_Time.y*2.1);
       o.pos=TransformWorldToHClip(p);
       o.world=p;
       o.color=a.color.rgb;
       #ifndef UNITY_COLORSPACE_GAMMA
       o.color*=o.color;
       #endif
       return o;
   }
   void reveal(float3 p,float4 actor)
   {
       if(actor.w<.5) return;
       float3 delta=p-actor.xyz;
       float3 ray=GetWorldSpaceNormalizeViewDir(actor.xyz);
       float t=dot(delta,ray);
       if(t>.36 && length(delta-t*ray)<1.38) discard;
   }
   half4 frag(V i):SV_Target
   {
       float3 p=i.world;
       half3 c=i.color;
       if(_Kind<2){
          reveal(p,_Explorer);
          reveal(p,_Opponent);
       }
       if(_Kind==2){
          c*=SAMPLE_TEXTURE2D(_Ground,sampler_Ground,p.xz/320+.5).rgb;
          float2 d=p.xz-_Explorer.xz;
          c*=1-.46*_Explorer.w*saturate(1-dot(d,d)*1.55);
       }
       if(_Kind==3){
          float wave=sin(p.z*6+sin(p.x*3)+_Time.y*1.7)+cos(p.x*2-p.z*8+_Time.y);
          c+=half3(.4,.48,.43)*smoothstep(1.62,2,wave);
       }
       half3 sky=half3(.533,.827,.965);
       #ifndef UNITY_COLORSPACE_GAMMA
       sky*=sky;
       #endif
       return half4(lerp(c,sky,smoothstep(29,92,distance(p,_WorldSpaceCameraPos))),1);
   }
   ENDHLSL
  }
 }
}

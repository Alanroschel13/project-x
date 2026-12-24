Shader "Freixo/Meadow"
{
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
   struct A {float3 pos:POSITION; float4 color:COLOR;};
   struct V {float4 clip:SV_POSITION; half3 color:COLOR;};
   V vert(A a)
   {
       V o;
       float3 p=TransformObjectToWorld(a.pos);
       p.x+=.15*a.pos.y*sin(p.z*1.6+p.x+_Time.y*2.1);
       o.clip=TransformWorldToHClip(p);
       o.color=a.color.rgb;
       return o;
   }
   half4 frag(V i):SV_Target {return half4(i.color,1);}
   ENDHLSL
  }
 }
}

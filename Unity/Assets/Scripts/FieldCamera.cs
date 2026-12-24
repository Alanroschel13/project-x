using UnityEngine;

namespace Freixo
{
    // Camera only. The combat plane, ranges, meshes and colliders stay in world space.
    public sealed class FieldCamera
    {
        public enum View { Top, Isometric, Free }
        public const string Preference="Freixo.Camera.Mode";
        public View Mode { get; private set; }=View.Free;
        const float IsoPitch=35.26439f;
        float yaw, pitch=18;
        readonly float[] scale={5.7f,4.25f,4.54f};
        static readonly float[] Min={2.7f,2.5f,3.25f};
        static readonly float[] Max={8,6.5f,7.5f};
        public float Scale => scale[(int)Mode];
        public float Heading => Mode==View.Free?yaw:Mode==View.Isometric?45:0;

        public void Select(int index)
        {
            Mode=index>=0 && index<scale.Length?(View)index:View.Free;
        }
        public void Zoom(float delta)
        {
            int i=(int)Mode;
            scale[i]=Mathf.Clamp(scale[i]+delta,Min[i],Max[i]);
        }
        public void Orbit(float dx,float dy)
        {
            if(Mode!=View.Free)return;
            yaw=Mathf.Repeat(yaw+dx,360);
            pitch=Mathf.Clamp(pitch-dy,8,52);
        }
        public void ResetRotation(){yaw=0;pitch=18;}

        public Vector3 Move(Vector2 input)
        {
            // Undo foreshortening on the diagonal map without accelerating the character.
            float amount=Mathf.Min(1,input.magnitude);
            if(Mode==View.Isometric) input.y/=Mathf.Sin(IsoPitch*Mathf.Deg2Rad);
            return Quaternion.Euler(0,Heading,0)*new Vector3(input.x,0,input.y).normalized*amount;
        }

        public void Frame(Camera cam,Vector3 player,Vector3 target,bool active,float impact)
        {
            cam.orthographic=Mode!=View.Free;
            Vector3 focus;
            Quaternion rotation;
            float distance;
            if(cam.orthographic)
            {
                bool top=Mode==View.Top;
                rotation=Quaternion.Euler(top?90:IsoPitch,Heading,0);
                // Two parallel projections: map north stays up, isometric axes stay diagonal.
                // Do not use LookAt with a vertical ray (its up vector would be undefined).
                distance=11;
                cam.orthographicSize=Scale;
                focus=player+Vector3.up*(top?0:1);
                if(active)
                {
                    var offset=target-player;
                    float weight=1-Mathf.SmoothStep(0,1,Mathf.InverseLerp(7.5f,11,offset.magnitude));
                    focus+=Vector3.ClampMagnitude(offset*.5f,Scale*.38f)*weight;
                }
            }
            else
            {
                float battle=active?1-Mathf.SmoothStep(0,1,Mathf.InverseLerp(2,7,(player-target).magnitude)):0;
                rotation=Quaternion.Euler(pitch+8*battle,yaw,0);
                focus=player+Vector3.up*1.06f+Quaternion.Euler(0,yaw,0)*new Vector3(.29f,0,.24f);
                distance=Scale+.95f*battle-.12f*impact;
            }
            cam.transform.SetPositionAndRotation(focus-rotation*Vector3.forward*distance,rotation);
        }
    }
}

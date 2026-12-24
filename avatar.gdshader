shader_type spatial;
render_mode unshaded, cull_disabled;
uniform sampler2D portrait : source_color, filter_linear_mipmap;
varying vec3 local;
varying vec3 world_normal;
void vertex() {
	local = VERTEX;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
}
void fragment() {
	vec3 n = normalize(world_normal);
	float sun = dot(n, normalize(vec3(-0.5,0.85,0.33)));
	vec3 base = COLOR.rgb;
	if (UV.x > 0.01 && local.z < -0.043 && local.y < 0.23) {
		float mask = smoothstep(0.043,0.095,-local.z);
		base = mix(base,texture(portrait,UV).rgb,mask);
	}
	float rim = pow(1.0-abs(dot(normalize(NORMAL),VIEW)),3.0);
	ALBEDO = base * (0.59+0.24*smoothstep(-0.24,-0.13,sun)+0.18*max(sun,0.0)) + rim*vec3(0.085,0.088,0.11);
}

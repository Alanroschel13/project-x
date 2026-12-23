shader_type spatial;
render_mode specular_disabled;
varying vec3 world_position;

// Two scales of paint variation keep adjacent modular pieces from looking flat.
float paint_noise(vec3 p) {
	vec3 cell = floor(p);
	vec3 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float k = dot(cell, vec3(1.0,57.0,113.0));
	vec4 a = fract(sin(k + vec4(0.,1.,57.,58.)) * 43758.5453);
	vec4 b = fract(sin(k + vec4(113.,114.,170.,171.)) * 43758.5453);
	vec4 n = mix(a,b,f.z);
	return mix(mix(n.x,n.y,f.x),mix(n.z,n.w,f.x),f.y);
}

void vertex() {
	world_position=(MODEL_MATRIX * vec4(VERTEX,1.0)).xyz;
}

void fragment() {
	float pigment=paint_noise(world_position * 2.8);
	float grain=paint_noise(world_position * vec3(31.,14.,29.));
	ALBEDO=COLOR.rgb * mix(.70,1.12,pigment*.73+grain*.27);
	ROUGHNESS=.94;
}

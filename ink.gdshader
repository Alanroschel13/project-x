shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
uniform float width = 0.009;
uniform vec4 tone : source_color = vec4(0.055, 0.04, 0.05, 1.0);

// Contorno a tinta: a malha invertida cresce pela normal.
void vertex() {
	vec4 view = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	vec3 way = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	view.xyz += way * width * clamp(-view.z / 5.0, 0.7, 2.0);
	POSITION = PROJECTION_MATRIX * view;
}
void fragment() {
	ALBEDO = tone.rgb;
}

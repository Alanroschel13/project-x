shader_type spatial;
render_mode unshaded, shadows_disabled, depth_draw_never;
uniform sampler2D art : source_color, filter_linear_mipmap;
varying vec3 side;

void vertex() {
	side = normalize(MODELVIEW_NORMAL_MATRIX * vec3(1.0, 0.0, 0.0));
}

// Aparece só de perfil, onde os olhos da vista frontal somem.
void fragment() {
	ALBEDO = texture(art, UV).rgb * 0.72;
	ALPHA = COLOR.a * smoothstep(0.76, 0.9, abs(dot(side, VIEW)));
}

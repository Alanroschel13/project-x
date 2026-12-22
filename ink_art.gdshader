shader_type spatial;
render_mode specular_disabled, ambient_light_disabled, cull_disabled;
uniform sampler2D art : source_color, filter_linear_mipmap;
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);

// A luz já está pintada na arte; a cena só acrescenta um volume suave.
void fragment() {
	ALBEDO = texture(art, UV).rgb;
	EMISSION = mix(ALBEDO, flash.rgb, flash.a) * 0.70;
	ROUGHNESS = 1.0;
}
void light() {
	DIFFUSE_LIGHT += LIGHT_COLOR * smoothstep(-0.6, 1.0, dot(NORMAL, LIGHT)) * 0.06;
}

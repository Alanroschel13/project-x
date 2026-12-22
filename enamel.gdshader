shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform vec4 pigment : source_color = vec4(1.0);

void fragment() {
	float edge = abs(dot(NORMAL, VIEW));
	ALBEDO = pigment.rgb * mix(0.075, 1.0, smoothstep(0.22, 0.36, edge));
	EMISSION = pigment.rgb * 0.075;
	ROUGHNESS = 0.94;
}
void light() {
	float intensity = dot(NORMAL, LIGHT);
	float band = smoothstep(0.04, 0.14, intensity);
	float gleam = smoothstep(0.77, 0.83, intensity);
	DIFFUSE_LIGHT += ALBEDO * LIGHT_COLOR * ATTENUATION * (0.14 + band * 0.35 + gleam * 0.18 + max(0.0, intensity) * 0.35) / PI;
}

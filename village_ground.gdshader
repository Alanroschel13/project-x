shader_type spatial;
render_mode specular_disabled;
uniform sampler2D paving : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
varying vec2 world_xz;

void vertex() {
	world_xz = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = world_xz;
	float verge = 0.34 * sin(p.y * .54) + .14 * sin(p.y * 2.1);
	float path_center = 0.63 * sin(p.y * .16);
	float plaza = 1.0 - smoothstep(5.0, 5.9, length((p - vec2(0.0, .65)) * vec2(1., .81)) + verge);
	float road = 1.0 - smoothstep(2.7, 3.9, abs(p.x - path_center) + verge);
	float paving_weight = max(road, plaza) * (1.0 - smoothstep(27.0, 33.0, abs(p.y)));
	vec3 stone = texture(paving, p * .31).rgb;
	float moss = .5 + .5 * sin(p.x * 1.14 + sin(p.y * .64)) * sin(p.y * .88 - p.x * .27);
	vec3 grass = mix(vec3(.095, .125, .071), vec3(.24, .26, .12), moss);
	float grit = sin(p.x * 32. + p.y * 5.) * sin(p.y * 39. - p.x * 7.) * .022;
	vec3 gravel = stone * mix(vec3(.63, .68, .69), vec3(.83, .80, .73), moss);
	ALBEDO = mix(grass + grit, gravel, paving_weight);
	ROUGHNESS = .97;
}

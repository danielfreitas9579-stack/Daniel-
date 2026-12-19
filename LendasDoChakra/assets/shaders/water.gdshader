shader_type spatial;
render_mode specular_disabled, cull_disabled;
uniform vec4 deep : source_color = vec4(0.06, 0.2, 0.42, 1.0);
uniform vec4 shallow : source_color = vec4(0.2, 0.5, 0.75, 1.0);
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += sin(wpos.x * 0.8 + TIME * 1.5) * 0.04 + cos(wpos.z * 0.7 + TIME) * 0.04;
}
void fragment() {
	float w = sin(wpos.x * 2.0 + TIME * 2.0) * cos(wpos.z * 2.3 - TIME * 1.6);
	ALBEDO = mix(deep.rgb, shallow.rgb, 0.5 + 0.5 * w);
	EMISSION = vec3(0.05, 0.12, 0.22) * (0.6 + 0.4 * w);
	ROUGHNESS = 0.2;
}

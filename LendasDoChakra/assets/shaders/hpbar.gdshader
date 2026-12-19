// Barra de vida flutuante (sempre virada para a câmera).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_test_disabled;
uniform float fill : hint_range(0.0, 1.0) = 1.0;
uniform vec4 color : source_color = vec4(1.0, 0.3, 0.4, 1.0);
void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
}
void fragment() {
	vec2 uv = UV;
	float border = step(uv.x, 0.02) + step(0.98, uv.x) + step(uv.y, 0.1) + step(0.9, uv.y);
	vec3 c = uv.x < fill ? color.rgb : vec3(0.08, 0.06, 0.14);
	ALBEDO = mix(c, vec3(0.02), clamp(border, 0.0, 1.0));
}

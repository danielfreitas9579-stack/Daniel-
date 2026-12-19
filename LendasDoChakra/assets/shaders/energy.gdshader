// Energia/chakra: brilho aditivo com bordas suaves e pulsação.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 color : source_color = vec4(0.35, 0.7, 1.0, 1.0);
uniform float intensity = 1.5;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
void fragment() {
	float edge = pow(clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.5);
	float pulse = 0.85 + 0.15 * sin(TIME * 12.0);
	ALBEDO = color.rgb * intensity * pulse * edge * fade;
}

// Energia das técnicas: borda colorida forte e centro translúcido (parece uma casca de chakra).
// Mistura com transparência, então aparece de dia sem virar névoa branca quando a câmera entra no efeito.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color = vec4(0.35, 0.7, 1.0, 1.0);
uniform float intensity = 2.5;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
uniform float solid : hint_range(0.0, 1.0) = 0.0;   // 1 = núcleo sólido (ex.: centro da esfera)
void fragment() {
	float f = abs(dot(NORMAL, VIEW));
	float rim = 1.0 - f;
	float pulse = 0.9 + 0.1 * sin(TIME * 14.0);
	ALBEDO = mix(color.rgb * 1.15, vec3(1.0), 0.15 + 0.45 * f);
	float a_shell = clamp(0.08 + rim * rim * 1.3, 0.0, 1.0);
	ALPHA = clamp(mix(a_shell, 0.95, solid) * fade * pulse, 0.0, 1.0);
}

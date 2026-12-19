// Círculo de aviso de ataque (telegrafa golpes de área) e ondas de choque.
// Mistura com transparência (não soma luz) para aparecer bem em cenários claros.
shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 color : source_color = vec4(1.0, 0.25, 0.2, 1.0);
uniform float fill : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	float ring = smoothstep(0.78, 0.92, r) * (1.0 - smoothstep(0.96, 1.0, r));
	float glow = smoothstep(0.5, 0.92, r) * (1.0 - step(1.0, r)) * 0.25;
	float inner = step(r, fill) * 0.35 * (1.0 - r * 0.5);
	ALBEDO = mix(color.rgb, vec3(1.0), ring * 0.35);
	ALPHA = clamp((ring + glow + inner) * fade, 0.0, 1.0);
}

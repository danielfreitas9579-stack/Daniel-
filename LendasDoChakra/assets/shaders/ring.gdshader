// Círculo de aviso de ataque (telegrafa golpes de área) e ondas de choque.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 color : source_color = vec4(1.0, 0.25, 0.2, 1.0);
uniform float fill : hint_range(0.0, 1.0) = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;
void fragment() {
	vec2 c = UV * 2.0 - 1.0;
	float r = length(c);
	float ring = smoothstep(0.86, 0.95, r) * (1.0 - smoothstep(0.97, 1.0, r));
	float inner = step(r, fill) * 0.35 * (1.0 - r * 0.5);
	ALBEDO = color.rgb * (ring * 1.4 + inner) * fade;
}

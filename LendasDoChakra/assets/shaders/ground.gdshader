// Chão com variação de cor procedural (grama/pedra) e luz em 2 tons.
shader_type spatial;
render_mode specular_disabled;
uniform vec4 color_a : source_color = vec4(0.22, 0.36, 0.28, 1.0);
uniform vec4 color_b : source_color = vec4(0.18, 0.30, 0.25, 1.0);
uniform vec4 shade_color : source_color = vec4(0.45, 0.45, 0.65, 1.0);
uniform float scale = 0.18;
varying vec3 wpos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = noise(wpos.xz * scale) * 0.6 + noise(wpos.xz * scale * 4.0) * 0.4;
	ALBEDO = mix(color_a.rgb, color_b.rgb, smoothstep(0.35, 0.65, n));
	ROUGHNESS = 1.0;
}
void light() {
	float lit = smoothstep(-0.02, 0.06, dot(NORMAL, LIGHT)) * ATTENUATION;
	DIFFUSE_LIGHT += mix(shade_color.rgb, vec3(1.0), lit) * LIGHT_COLOR / PI;
}

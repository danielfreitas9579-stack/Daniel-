// Linhas de velocidade estilo anime (radiais, do centro para as bordas). Leve: só matemática por pixel.
shader_type canvas_item;

uniform vec4 line_color : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float strength = 0.0;      // 0 = invisível
uniform float density = 90.0;      // quantidade de linhas
uniform float inner = 0.28;        // raio livre no centro
uniform float aspect = 1.777;

float hash(float n) { return fract(sin(n) * 43758.5453); }

void fragment() {
	vec2 p = UV - 0.5;
	p.x *= aspect;
	float r = length(p);
	float a = atan(p.y, p.x) / 6.28318 + 0.5;
	float id = floor(a * density);
	float rnd = hash(id + floor(TIME * 18.0) * 7.13);
	float w = fract(a * density);
	float thin = smoothstep(0.5 - 0.22 * rnd, 0.5, w) * (1.0 - smoothstep(0.5, 0.5 + 0.22 * rnd, w));
	float start = inner + 0.25 * hash(id * 3.1 + floor(TIME * 18.0));
	float fade = smoothstep(start, start + 0.25, r);
	float on = step(0.45, rnd);
	COLOR = vec4(line_color.rgb, thin * fade * on * strength * line_color.a);
}

// Contorno escuro estilo desenho (casca invertida).
shader_type spatial;
render_mode unshaded, cull_front;
uniform vec4 color : source_color = vec4(0.05, 0.04, 0.1, 1.0);
uniform float thickness = 0.012;
void vertex() {
	VERTEX += NORMAL * thickness;
}
void fragment() {
	ALBEDO = color.rgb;
}

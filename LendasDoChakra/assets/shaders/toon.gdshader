// Sombreamento "anime" (cel shading): luz em 2 tons + brilho de contorno.
shader_type spatial;
render_mode cull_back, specular_disabled;

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 shade_color : source_color = vec4(0.42, 0.40, 0.62, 1.0);
uniform vec4 rim_color : source_color = vec4(0.55, 0.75, 1.0, 1.0);
uniform float rim_amount : hint_range(0.0, 1.0) = 0.25;
uniform vec4 emission : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;   // pisca branco ao levar dano
uniform float alpha : hint_range(0.0, 1.0) = 1.0;

void fragment() {
	ALBEDO = mix(albedo.rgb, vec3(1.0), flash);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	EMISSION = emission.rgb + rim_color.rgb * rim * rim_amount + vec3(flash * 0.6);
	ROUGHNESS = 1.0;
}

void light() {
	float ndl = dot(NORMAL, LIGHT);
	float lit = smoothstep(-0.02, 0.06, ndl) * ATTENUATION;
	vec3 tone = mix(shade_color.rgb, vec3(1.0), lit);
	DIFFUSE_LIGHT += tone * LIGHT_COLOR / PI;
}

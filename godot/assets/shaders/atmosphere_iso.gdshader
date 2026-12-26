shader_type canvas_item;

uniform vec4 ambient_tint : source_color = vec4(1.0, 0.98, 0.94, 0.0);
uniform float vignette_strength : hint_range(0.0, 0.65) = 0.16;
uniform float warmth : hint_range(-0.2, 0.3) = 0.04;

void fragment() {
	vec2 centered = UV - vec2(0.5);
	float dist = length(centered) * 1.414;
	float vig = smoothstep(0.55, 1.15, dist) * vignette_strength;
	vec3 tint_rgb = ambient_tint.rgb + vec3(warmth, warmth * 0.5, -warmth * 0.3);
	float alpha = clamp(ambient_tint.a + vig, 0.0, 0.78);
	vec3 final_col = mix(tint_rgb, vec3(0.04, 0.06, 0.12), vig * 0.85);
	COLOR = vec4(final_col, alpha);
}

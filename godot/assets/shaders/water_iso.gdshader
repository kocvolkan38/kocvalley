shader_type canvas_item;

uniform float time_scale : hint_range(0.1, 4.0) = 1.15;
uniform vec4 shallow_color : source_color = vec4(0.24, 0.58, 0.78, 1.0);
uniform vec4 deep_color : source_color = vec4(0.14, 0.40, 0.62, 1.0);
uniform vec4 foam_color : source_color = vec4(0.76, 0.92, 0.98, 0.85);

void fragment() {
	vec2 uv = floor(UV * 48.0) / 48.0;
	float t = TIME * time_scale;
	float w1 = sin(uv.x * 16.0 + uv.y * 8.0 + t * 2.1);
	float w2 = cos(uv.x * 11.0 - uv.y * 14.0 - t * 1.6);
	float wave = (w1 + w2) * 0.5;
	vec4 col = mix(deep_color, shallow_color, smoothstep(-0.6, 0.6, wave));
	float sparkle = step(0.86, sin(uv.x * 34.0 + t * 2.8) * cos(uv.y * 28.0 - t * 2.2));
	col = mix(col, foam_color, sparkle * 0.55);
	COLOR = col * COLOR;
}

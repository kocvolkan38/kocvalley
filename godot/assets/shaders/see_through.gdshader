shader_type canvas_item;
// Oyuncunun önündeki bina, ağaç ve eşya onun çevresinde açılır. Kenar yumuşak geçer; geçiş piksel ızgarasına oturur.
uniform vec2 centre = vec2(0.0);
uniform float amount = 0.0;
uniform float inner = 26.0;
uniform float outer = 64.0;
varying vec2 wp;

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy; }

void fragment() {
	vec2 p = floor(wp / 2.0) * 2.0 + 1.0;
	float k = smoothstep(inner, outer, length(p - centre));
	COLOR.a *= mix(1.0, mix(0.12, 1.0, k), amount);
}

shader_type canvas_item;
// Suya düşen görüntü. Ters çizilen her görsel satır satır kayar, akıntıyla kopar ve kıyıdan uzaklaştıkça silinir.
// Kaymalar tam sanat pikseliyle olur (1 doku pikseli = 2 dünya pikseli), görüntü bulanmaz.
// COLOR.g: 1 dik duran eşya (ayağı v = 1), 0 üstten görünen araç (silinme yok).

uniform float strength = 2.4;      // kayma, sanat pikseli
uniform float speed = 1.0;
uniform float gaps = 1.0;          // akıntının görüntüyü ne kadar kopardığı
uniform vec4 water : source_color = vec4(0.17, 0.48, 0.64, 0.42);
varying vec2 wp;
varying vec4 tone;

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	tone = COLOR;
}

void fragment() {
	float t = TIME * speed;
	float row = floor(wp.y / 2.0);
	float far = mix(0.35, 1.0 - UV.y, step(0.5, tone.g));
	float wave = sin(row * 0.62 - t * 2.3) + 0.6 * sin(row * 1.37 + t * 1.6 + floor(wp.x / 24.0) * 0.7) + 0.35 * sin(row * 0.21 + t * 0.9);
	vec2 uv = UV + vec2(floor(wave * strength * (0.35 + far) + 0.5) * TEXTURE_PIXEL_SIZE.x, 0.0);
	vec4 c = texture(TEXTURE, uv);
	c.a *= step(0.0, uv.x) * step(uv.x, 1.0);
	float band = sin(row * 0.93 - t * 1.9 + sin(floor(wp.x / 6.0) * 0.55 + t * 0.6) * 1.4);
	float torn = step(mix(1.10, 0.50, far * gaps), band);
	c.a *= mix(0.95, 0.62, far) * (1.0 - 0.62 * torn);
	COLOR = vec4(mix(c.rgb, water.rgb, water.a), c.a * tone.a);
}

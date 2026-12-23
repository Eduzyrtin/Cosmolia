shader_type canvas_item;
render_mode unshaded;
// Llama del boceto: tres lenguas concéntricas (naranja difusa, dorada y
// corazón blanco). UV.y = 0 en la tobera.
uniform float nivel = 1.0;
uniform int forma = 0;   // 0 fuego, 1 plasma, 2 soplete (Naves.LLAMAS)

float lengua(vec2 p, float ancho, float largo, float borde) {
	float t = p.y / largo;
	float w = ancho * (1.0 - t);
	return smoothstep(w + borde, w - borde, abs(p.x)) * step(0.0, p.y) * smoothstep(1.0, 0.72, t);
}

void fragment() {
	vec2 p = vec2((UV.x - 0.5) * 60.0, UV.y * 130.0);
	float parp = 1.0 + 0.09 * sin(TIME * 43.0) + 0.06 * sin(TIME * 71.0 + 2.1);
	p.x += sin(TIME * 31.0 + p.y * 0.12) * p.y * 0.012;
	float L = parp * nivel;
	float a = lengua(p, 7.6, 92.0 * L, 3.4) * 0.85;
	float b = lengua(p, 4.6, 62.0 * L, 1.2);
	float c = lengua(p, 2.5, 36.0 * L, 0.8);
	vec3 col = vec3(1.0, 0.616, 0.239);
	col = mix(col, vec3(1.0, 0.788, 0.494), b);
	col = mix(col, vec3(1.0, 0.969, 0.886), c);
	float op = max(a, max(b, c));
	if (forma == 1) {
		// rombos de choque dentro de una funda tenue
		float t = p.y / (118.0 * L);
		float w = 6.4 * (1.0 - 0.45 * t) * smoothstep(1.0, 0.75, t);
		float funda = smoothstep(w + 2.5, w - 1.5, abs(p.x)) * step(0.0, p.y) * smoothstep(1.0, 0.55, t);
		float rombo = 1.0 - abs(fract(p.y / 17.0 - 0.5) * 2.0 - 1.0);
		float nudo = smoothstep(w * rombo * 0.95 + 0.7, w * rombo * 0.95 - 0.9, abs(p.x)) * step(0.0, p.y) * smoothstep(0.92, 0.35, t);
		op = max(funda * 0.42, nudo * 0.95);
		col = mix(vec3(1.0, 0.70, 0.34), vec3(1.0, 0.975, 0.90), nudo);
	} else if (forma == 2) {
		// fino y larguísimo, casi blanco
		float larga = lengua(p, 3.4, 128.0 * L, 1.6);
		float halo = lengua(p, 7.0, 122.0 * L, 6.0);
		op = max(larga, halo * 0.34);
		col = mix(vec3(1.0, 0.66, 0.28), vec3(1.0, 0.96, 0.86), larga);
	}
	COLOR = vec4(col, op * smoothstep(0.02, 0.25, nivel));
}

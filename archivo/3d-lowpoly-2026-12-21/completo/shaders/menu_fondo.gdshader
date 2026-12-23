shader_type canvas_item;
// Fondo del MENÚ (FASE 3 bis): pintado por GPU, sin texturas
// repetidas ni sprites sueltos. Degradado cálido, nebulosas FBM,
// cúmulos bajos de nubes, campo de estrellas con parpadeo y una
// franja de tierra oscura abajo. Un solo rectángulo a pantalla
// completa; se adapta a cualquier formato.
uniform vec3 arriba : source_color = vec3(0.016, 0.010, 0.006);
uniform vec3 medio : source_color = vec3(0.085, 0.047, 0.019);
uniform vec3 horizonte : source_color = vec3(0.42, 0.23, 0.075);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float s = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		s += a * vnoise(p);
		p *= 2.1;
		a *= 0.5;
	}
	return s;
}

void fragment() {
	vec2 uv = UV;
	// degradado vertical con resplandor de horizonte contenido
	vec3 col = mix(arriba, medio, smoothstep(0.0, 0.55, uv.y));
	col = mix(col, horizonte, smoothstep(0.55, 1.0, uv.y) * 0.85);
	float g = exp(-pow((uv.y - 0.84) / 0.12, 2.0));
	col += vec3(1.0, 0.6, 0.22) * 0.35 * g;
	// nebulosas altas: manchas FBM tenues, marrones y doradas
	float n1 = fbm(uv * vec2(2.4, 1.6) + vec2(TIME * 0.004, 0.0));
	float n2 = fbm(uv * vec2(3.2, 2.0) + vec2(5.2, 1.3) - TIME * 0.003);
	col += vec3(0.30, 0.16, 0.05) * smoothstep(0.5, 0.8, n1)
		* exp(-length((uv - vec2(0.32, 0.30)) * vec2(1.0, 1.4)) * 1.2) * 0.5;
	col += vec3(0.82, 0.52, 0.20) * smoothstep(0.52, 0.85, n2)
		* exp(-length((uv - vec2(0.72, 0.42)) * vec2(1.0, 1.4)) * 1.2) * 0.35;
	// cúmulos bajos: FBM umbralizado en el tercio inferior, con copa
	// crema según el ruido local (como los bocetos, sin ser discos)
	float nc = fbm(uv * vec2(3.4, 2.2) + vec2(TIME * 0.006, 4.1));
	float nube = smoothstep(0.52, 0.72, nc)
		* exp(-pow((uv.y - 0.74) / 0.14, 2.0));
	vec3 copa = mix(vec3(0.16, 0.09, 0.035), vec3(1.0, 0.85, 0.55),
		smoothstep(0.55, 0.78, nc));
	col = mix(col, copa, nube * 0.85);
	// estrellas: retícula por celda, un punto brillante por celda
	// según el hash, con parpadeo lento y tono cálido
	vec2 celda = floor(uv * vec2(320.0, 180.0));
	float h = hash(celda);
	if (h > 0.965) {
		vec2 p = fract(uv * vec2(320.0, 180.0)) - 0.5;
		float estrella = exp(-dot(p, p) * 40.0);
		float tw = 0.75 + 0.25 * sin(TIME * 1.4 + h * 40.0);
		col += mix(vec3(1.0, 0.95, 0.85), vec3(1.0, 0.78, 0.45),
			fract(h * 7.13)) * estrella * tw * 0.9;
	}
	// franja de tierra oscura abajo, con borde irregular por ruido
	float borde = 0.90 + (vnoise(uv * vec2(6.0, 1.0)) - 0.5) * 0.03;
	col = mix(col, vec3(0.02, 0.013, 0.008),
		smoothstep(borde, borde + 0.02, uv.y));
	// viñeta propia del fondo (además de la de Pelicula)
	vec2 p = uv * 2.0 - 1.0;
	col *= 1.0 - smoothstep(0.7, 1.35, length(p)) * 0.35;
	COLOR = vec4(col, 1.0);
}

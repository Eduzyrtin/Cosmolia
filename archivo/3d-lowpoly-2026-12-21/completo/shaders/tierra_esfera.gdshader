shader_type canvas_item;
// V2 superficie (20-dic): la esfera de la Tierra dibujada ANALÍTICAMENTE
// en el fragment: círculo perfecto a cualquier resolución/zoom (sin
// textura que escalar = sin pixelación en el móvil). Desde el suelo solo
// se ve el anillo d ∈ [0.915, 1.0]: ahí la superficie es CASI SILUETA
// (como el boceto-09), con manchas de ruido apenas perceptibles; desde
// órbita se ve el disco cálido con mares y vegetación marcados. El borde
// cálido de atmósfera queda en una franja de ~6-10 px donde el disco
// toca el espacio. El borde se antialiasa con fwidth(d) (~1 px, exacto).
uniform vec2 tam = vec2(512.0);
uniform vec3 c_claro = vec3(1.0, 0.878, 0.667);
uniform vec3 c_medio = vec3(0.82, 0.52, 0.31);
uniform vec3 c_oscuro = vec3(0.27, 0.14, 0.03);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * tam;
	float r = tam.x * 0.5;
	float d = length(p) / r;
	float aa = fwidth(d) * 1.2 + 0.0001;
	float a = 1.0 - smoothstep(1.0 - aa, 1.0 + aa, d);
	// dos campos de ruido independientes: mares (m) y vegetación (v),
	// con offsets distintos para que no se solapen en los mismos sitios
	vec2 q = p / r;
	float m = vnoise(q * 2.2) * 0.55 + vnoise(q * 5.0 + 7.3) * 0.3
		+ vnoise(q * 11.0 + 3.1) * 0.15;
	float v = vnoise(q * 3.1 + 11.7) * 0.55 + vnoise(q * 7.6 + 5.1) * 0.3
		+ vnoise(q * 15.0 + 1.7) * 0.15;
	// degradado: centro cálido (vista orbital) → silueta ya desde d=0.93,
	// que es el borde interior del anillo visible desde el suelo
	vec3 col = mix(c_claro, c_medio, smoothstep(0.0, 0.45, d));
	col = mix(col, c_oscuro * 0.8, smoothstep(0.5, 0.93, d));
	// terminador suave: la luz viene de arriba-izquierda
	float term = smoothstep(0.25, -0.55, q.x + q.y * 0.6);
	col = mix(col, col * 0.55, term * 0.25);
	// las manchas se atenúan hacia el limbo: en el anillo visible desde
	// el suelo la superficie se lee como silueta, no como mapa
	float atenuo = 1.0 - smoothstep(0.9, 0.998, d) * 0.75;
	// mares: manchas oscuras marcadas (umbral bajo y peso alto)
	float mar = smoothstep(0.52, 0.66, m);
	col = mix(col, c_oscuro * 0.6, mar * 0.7 * atenuo);
	// vegetación: manchas cálidas suaves, contrapunto de los mares
	vec3 c_veg = mix(c_medio, c_claro, 0.35);
	float veg = smoothstep(0.55, 0.72, v);
	col = mix(col, c_veg, veg * 0.4 * atenuo);
	// limbo cálido: halo naranja muy fino + línea brillante en el borde
	// exacto (~6 px a R=3840): donde la atmósfera toca el espacio
	vec3 c_limbo = vec3(1.0, 0.62, 0.28);
	col = mix(col, c_limbo, smoothstep(0.995, 1.0, d) * 0.25);
	col = mix(col, c_limbo, smoothstep(0.9985, 1.0, d) * 0.85);
	COLOR = vec4(col, a);
}
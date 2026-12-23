shader_type sky;
// Cielo 3D (Ruta B): degradado casi negro → ámbar de horizonte, con
// FBM tenue en la paleta cálida (sombra → medio → lit) como textura de
// espacio: nebulosas y polvo muy sutiles, nunca lo bastante como para
// tapar las estrellas. El ámbar es atmósfera (se apaga con `alt`); la
// nebulosa es espacio y NO se apaga con la altitud.
uniform vec3 top_color : source_color = vec3(0.004, 0.003, 0.002);
uniform vec3 medio_color : source_color = vec3(0.018, 0.010, 0.005);
uniform vec3 horizonte_color : source_color = vec3(0.427, 0.235, 0.074);
uniform float glow_pos = -0.08;
uniform float glow_ancho = 0.12;
uniform float glow_fuerza = 1.15;
uniform float alt = 0.0;  // 0 en el suelo, 1 en órbita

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
	for (int i = 0; i < 3; i++) {
		s += a * vnoise(p);
		p *= 2.1;
		a *= 0.5;
	}
	return s;
}

void sky() {
	vec3 dir = EYEDIR;
	float y = dir.y;
	float atmo = 1.0 - smoothstep(0.0375, 0.1875, alt);
	// degradado: negro arriba, ámbar solo bajo el horizonte
	vec3 col = mix(top_color, medio_color, smoothstep(-0.15, 0.5, y));
	col = mix(horizonte_color, col, smoothstep(-0.35, -0.05, y) * atmo + (1.0 - atmo));
	// resplandor dorado difuso justo bajo el horizonte
	float g = exp(-pow((y - glow_pos) / glow_ancho, 2.0));
	col += vec3(1.0, 0.6, 0.22) * glow_fuerza * g * atmo;
	// textura de espacio: FBM en proyección estéreo del hemisferio
	// superior, colores de la paleta (marrón oscuro → dorado apagado),
	// intensidad baja y máscara que lo apaga bajo el horizonte
	vec2 p = dir.xz / (1.0 + max(0.0, y)) * 1.4 + vec2(3.7, 1.3);
	float f = fbm(p);
	float mascara = smoothstep(-0.1, 0.25, y) * (1.0 - smoothstep(0.8, 1.0, y));
	vec3 nebu = mix(vec3(0.27, 0.14, 0.03), vec3(0.82, 0.52, 0.31), f);
	col += nebu * smoothstep(0.55, 0.85, f) * mascara * 0.28;
	// polvo fino de alta frecuencia, casi invisible a simple vista
	float f2 = vnoise(p * 3.1 + 7.3);
	col += vec3(0.45, 0.28, 0.12) * smoothstep(0.6, 0.9, f2) * mascara * 0.05;
	// en órbita el cielo entero se oscurece, como en el shader 2D
	float k = pow(alt, 0.35);
	col = mix(col, col * vec3(0.35, 0.33, 0.32) + top_color * 0.5, k);
	COLOR = col;
}

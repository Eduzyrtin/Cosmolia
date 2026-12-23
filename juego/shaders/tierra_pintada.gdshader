shader_type canvas_item;
render_mode unshaded;
// La Tierra: un disco redondo y liso. De cerca es la silueta negra del
// campo con su franja de agua (boceto 08); al alejarse se enciende hasta
// ser el planeta crema del boceto 11.
uniform float R = 3840.0;
uniform float lejos = 0.0;   // 0 en el suelo, 1 planeta visto de lejos
uniform int suelo = 0;       // lo que hay bajo la superficie: Paisaje
uniform float dia = 0.0;
uniform float nieve = 0.0;
uniform float seco = 0.0;
varying vec2 v_p;

const vec3 SILUETA = vec3(0.0392, 0.0196, 0.0118);

float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }

// destellos alargados sobre el agua: trazos por filas, largo y brillo al azar
vec3 agua(float arco, float prof) {
	vec3 col = vec3(0.047, 0.024, 0.010);
	float fila = floor(prof / 5.0);
	float en_fila = fract(prof / 5.0);
	for (int k = 0; k < 2; k++) {
		float s = fila * 3.7 + float(k) * 91.0;
		float paso = 150.0 + 190.0 * h1(s);
		float x = arco + h1(s + 1.0) * 500.0 + TIME * (h1(s + 2.0) - 0.5) * 7.0;
		float c = floor(x / paso);
		float azar = h1(c * 1.37 + s);
		if (azar > 0.45) { continue; }
		float largo = mix(8.0, 105.0, h1(c + s * 2.1));
		float u = fract(x / paso) * paso;
		float trazo = smoothstep(0.0, 2.0, u) * smoothstep(largo, largo - 2.0, u)
			* smoothstep(0.28, 0.42, en_fila) * smoothstep(0.80, 0.66, en_fila);
		float tit = 0.6 + 0.4 * sin(TIME * (0.5 + h1(c)) + c * 2.0);
		vec3 tono = mix(vec3(0.851, 0.580, 0.220), vec3(1.0, 0.93, 0.80), step(0.36, azar));
		col = mix(col, tono, trazo * tit * (0.08 + 0.34 * h1(c * 3.1 + s)));
	}
	return col;
}

vec2 h2(vec2 p) { return fract(sin(vec2(dot(p, vec2(127.1, 311.7)), dot(p, vec2(269.5, 183.3)))) * 43758.5453); }

// distancia al borde más cercano entre celdas: grietas, hilos y coladas
float bordes(vec2 p) {
	vec2 n = floor(p); vec2 f = fract(p);
	float a = 9.0; float b = 9.0;
	for (int j = -1; j <= 1; j++) { for (int i = -1; i <= 1; i++) {
		vec2 g = vec2(float(i), float(j));
		vec2 r = g + h2(n + g) - f;
		float d = dot(r, r);
		if (d < a) { b = a; a = d; } else if (d < b) { b = d; }
	} }
	return sqrt(b) - sqrt(a);
}

vec3 bajo_tierra(float arco, float prof) {
	const vec3 LUZ = vec3(1.0, 0.86, 0.58);
	const vec3 MED = vec3(0.70, 0.40, 0.13);
	vec3 col = vec3(0.047, 0.024, 0.010);
	if (suelo == 1) {          // hielo: grietas quietas y claras
		float b = bordes(vec2(arco * 0.010, prof * 0.024));
		col = mix(vec3(0.105, 0.060, 0.028), col, smoothstep(0.0, 0.7, b));
		col = mix(col, vec3(1.0, 0.94, 0.82), 0.42 * smoothstep(0.055, 0.0, b));
	} else if (suelo == 2) {   // hilos vivos, con pulsos que corren
		float b = bordes(vec2(arco * 0.016 + 0.4 * sin(prof * 0.03), prof * 0.020));
		float pulso = pow(0.5 + 0.5 * sin(arco * 0.021 - TIME * 0.9 + prof * 0.03), 3.0);
		col = mix(col, mix(MED, LUZ, pulso), smoothstep(0.09, 0.0, b) * (0.22 + 0.62 * pulso));
	} else if (suelo == 3) {   // lava
		vec2 q = vec2(arco * 0.012 + TIME * 0.012, prof * 0.026 + 0.3 * sin(arco * 0.01 + TIME * 0.2));
		float b = bordes(q);
		float late = 0.75 + 0.25 * sin(TIME * 0.8 + arco * 0.013);
		col = mix(col, MED, smoothstep(0.34, 0.0, b) * 0.62 * late);
		col = mix(col, LUZ, smoothstep(0.12, 0.0, b) * late);
	} else if (suelo == 4) {   // capas de arena
		float y = prof + 9.0 * sin(arco * 0.006) + 4.0 * sin(arco * 0.019 + 1.0);
		float n = floor(y / 17.0);
		col = mix(col, mix(vec3(0.150, 0.078, 0.030), MED, h1(n) * 0.55), 0.35 + 0.5 * h1(n + 7.0));
		col = mix(col, LUZ, 0.28 * smoothstep(0.86, 1.0, fract(y / 17.0)) * step(0.45, h1(n + 3.0)));
	} else {                   // rejilla con luces que la recorren
		vec2 q = vec2(arco / 46.0, prof / 24.0);
		q.x += 0.5 * mod(floor(q.y), 2.0);
		vec2 f = fract(q); vec2 n = floor(q);
		float raya = max(smoothstep(0.045, 0.0, min(f.x, 1.0 - f.x)), smoothstep(0.08, 0.0, min(f.y, 1.0 - f.y)));
		float va = pow(0.5 + 0.5 * sin(n.x * 0.7 + n.y * 2.3 - TIME * 0.9), 8.0);
		col = mix(col, vec3(0.12, 0.062, 0.024), step(0.55, h1(n.x * 3.1 + n.y * 17.0)));
		col = mix(col, mix(MED, LUZ, va), raya * (0.20 + 0.60 * va));
	}
	return col;
}

void vertex() { v_p = (UV * 2.0 - 1.0) * R * 1.01; }

void fragment() {
	float d = length(v_p);
	float px = fwidth(d);
	float prof = R - d;
	// de cerca
	float arco = atan(v_p.x, -v_p.y) * R;
	vec3 cerca = SILUETA;
	cerca = mix(cerca, vec3(0.078, 0.036, 0.016), smoothstep(14.0, 70.0, prof));
	cerca = mix(cerca, cerca * 0.8 + vec3(0.150, 0.082, 0.030), dia);
	cerca = mix(cerca, vec3(0.93, 0.86, 0.74), nieve * smoothstep(7.5, 4.5, prof + 1.5 * sin(arco * 0.21) + sin(arco * 0.083)) * mix(0.62, 0.95, dia));
	float orilla = smoothstep(92.0, 100.0, prof);
	if (orilla > 0.0 && lejos < 0.99) {
		vec3 w = suelo == 0 ? agua(arco, prof) : bajo_tierra(arco, prof);
		w = mix(w, w * 1.1 + vec3(0.23, 0.135, 0.055), dia);
		cerca = mix(cerca, mix(w, vec3(0.020, 0.012, 0.008), smoothstep(230.0, 620.0, prof)), orilla);
	}
	// de lejos: tono plano, luz arriba a la izquierda y dos manchas suaves
	vec2 u = v_p / R;
	vec3 lj = vec3(0.957, 0.851, 0.659);
	lj = mix(lj, vec3(0.851, 0.725, 0.541), 0.60 * (1.0 - smoothstep(0.205, 0.215 + px / R, length(u - vec2(0.30, 0.26)))));
	lj = mix(lj, vec3(0.851, 0.725, 0.541), 0.38 * (1.0 - smoothstep(0.110, 0.118 + px / R, length(u - vec2(-0.12, 0.52)))));
	lj = mix(lj, vec3(0.851, 0.725, 0.541), 0.30 * (1.0 - smoothstep(0.080, 0.088 + px / R, length(u - vec2(0.55, -0.30)))));
	lj = mix(lj, vec3(1.0, 0.969, 0.886), 0.85 * (1.0 - smoothstep(0.335, 0.345 + px / R, length(u - vec2(-0.26, -0.20)))));
	if (suelo == 1) {        // los demás planetas, cada uno con lo suyo
		lj = mix(lj, vec3(0.62, 0.42, 0.22), 0.55 * smoothstep(0.07, 0.0, bordes(u * 3.2 + 4.0)));
	} else if (suelo == 2) {
		lj = mix(lj, vec3(0.55, 0.33, 0.15), 0.60 * smoothstep(0.30, 0.55, bordes(u * 4.0 + 9.0)));
	} else if (suelo == 3) {
		lj = mix(vec3(0.42, 0.21, 0.08), vec3(1.0, 0.82, 0.50), smoothstep(0.16, 0.02, bordes(u * 3.6 + 2.0)));
	} else if (suelo == 4) {
		lj = mix(lj, vec3(0.70, 0.47, 0.24), 0.55 * smoothstep(-0.2, 0.6, sin(u.y * 17.0 + 1.2 * sin(u.x * 3.0))));
	} else if (suelo == 5) {
		vec2 q = fract(u * 4.0);
		lj = mix(lj, vec3(0.45, 0.27, 0.12), 0.55 * max(smoothstep(0.07, 0.02, min(q.x, 1.0 - q.x)), smoothstep(0.07, 0.02, min(q.y, 1.0 - q.y))));
	}
	// a medio camino pasa por el ámbar, no por el gris
	lj *= mix(vec3(1.0), vec3(1.0, 0.74, 0.44), 1.0 - lejos * lejos);
	vec3 col = mix(cerca, lj, lejos);
	COLOR = vec4(col, 1.0 - smoothstep(R - px * 0.5, R + px * 0.5, d));
}

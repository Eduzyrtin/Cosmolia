shader_type canvas_item;
render_mode unshaded;
// Cielo de los bocetos 09 y 11: negro cálido que se enciende hacia el
// horizonte. Todo se mide como altura sobre los discos dibujados, así el
// horizonte se curva con el planeta y gira con el mundo. En píxeles de diseño.
uniform vec2 tam = vec2(1280.0, 720.0);
uniform vec3 tierra = vec3(640.0, 4500.0, 3840.0);  // centro y radio dibujados
uniform float escala = 1.0;      // 1 = la Tierra a tamaño real
uniform float aire = 1.0;        // 1 en el suelo, 0 en el espacio
uniform vec3 lunas[4];           // centro y radio dibujados; radio 0 = no hay
uniform float cerca[4];          // 1 a punto de alunizar en ella

uniform float dia = 0.0;         // en la Tierra: la hora que es de verdad
uniform float alba = 0.0;
uniform vec3 sol = vec3(0.0);    // dónde está y su radio; 0 = no se ve
uniform int velo = 0;            // lo que hay en el aire de los demás: Paisaje

const vec3 C0 = vec3(0.0196, 0.0118, 0.0078);
const vec3 C1 = vec3(0.0784, 0.0392, 0.0196);
const vec3 C2 = vec3(0.1686, 0.0863, 0.0314);
const vec3 C3 = vec3(0.2275, 0.1137, 0.0392);
const vec3 CREMA = vec3(1.0, 0.878, 0.667);
const vec3 AMBAR = vec3(0.851, 0.580, 0.220);

// Lo propio de cada aire, según la altura (m) y el ángulo sobre el horizonte.
vec3 aires(vec3 col, float hw, float a) {
	float x = a * 3840.0;
	if (velo == 1) {          // auroras
		for (int i = 0; i < 2; i++) {
			float k = float(i);
			float suelo = 205.0 + 95.0 * k + 34.0 * sin(x * 0.0050 + TIME * 0.13 + k * 2.0) + 15.0 * sin(x * 0.0131 - TIME * 0.21 + k);
			float v = hw - suelo;
			float rayos = 0.62 + 0.38 * sin(x * 0.083 + 2.4 * sin(x * 0.017 + TIME * 0.35) + k * 3.0);
			float hay = smoothstep(-0.55, 0.45, sin(x * 0.0021 + TIME * 0.07 + k * 2.4));
			col += vec3(0.66, 0.44, 0.17) * smoothstep(-9.0, 5.0, v) * exp(-max(v, 0.0) / (95.0 + 55.0 * k)) * rayos * hay * (0.62 - 0.22 * k);
		}
	} else if (velo == 2) {   // franjas de polvo
		float y = hw + 16.0 * sin(x * 0.0032 + TIME * 0.05) + 7.0 * sin(x * 0.0094 - TIME * 0.08);
		float s = 0.5 + 0.5 * sin(y * 0.052 + 1.7 * sin(y * 0.0135));
		col += vec3(0.42, 0.245, 0.095) * s * s * s * smoothstep(520.0, 60.0, hw) * 0.62;
	} else if (velo == 3) {   // resplandor de los volcanes, que late
		float late = 0.72 + 0.28 * sin(TIME * 0.7 + sin(x * 0.004) * 2.0);
		col += vec3(0.80, 0.42, 0.12) * exp(-max(hw, 0.0) / 105.0) * 0.62 * late;
		col += vec3(0.42, 0.20, 0.06) * exp(-max(hw, 0.0) / 330.0) * 0.30;
	} else if (velo == 4) {   // líneas de fuerza
		float y = hw - 150.0 * (0.5 + 0.5 * sin(x * 0.0066 + 0.5));
		float raya = 1.0 - smoothstep(0.6, 1.9, abs(fract(y / 58.0) - 0.5) * 58.0);
		float corre = 0.35 + 0.65 * pow(0.5 + 0.5 * sin(x * 0.012 - TIME * 0.7 + floor(y / 58.0) * 1.9), 3.0);
		col += vec3(0.80, 0.54, 0.22) * raya * corre * smoothstep(640.0, 120.0, hw) * smoothstep(20.0, 90.0, hw) * 0.55;
	} else if (velo == 5) {   // bruma baja que respira
		float techo = 120.0 + 34.0 * sin(x * 0.0044 + TIME * 0.16) + 15.0 * sin(x * 0.0123 - TIME * 0.24);
		col += vec3(0.62, 0.40, 0.17) * exp(-max(hw, 0.0) / techo) * 0.52;
	} else if (velo == 6) {   // haces de luz
		float s = pow(0.5 + 0.5 * sin(x * 0.0125 + sin(TIME * 0.11) * 0.8), 5.0) + 0.6 * pow(0.5 + 0.5 * sin(x * 0.0071 - TIME * 0.06), 7.0);
		col += vec3(0.80, 0.56, 0.28) * s * exp(-max(hw, 0.0) / 270.0) * 0.40;
		col += vec3(0.55, 0.33, 0.13) * exp(-max(hw, 0.0) / 120.0) * 0.40;
	} else if (velo == 7) {   // un púlsar que barre el cielo, como un faro
		vec2 q = vec2(x - 330.0, hw - 300.0);
		float r = length(q);
		float gira = abs(sin(atan(q.y, q.x) - TIME * 0.40));
		float haz = exp(-gira * gira * 260.0) * exp(-r / 620.0) * smoothstep(4.0, 40.0, r);
		col += vec3(0.86, 0.62, 0.32) * haz * 0.62;
		col += vec3(1.0, 0.92, 0.74) * exp(-r * r / 60.0);
		col += vec3(0.70, 0.46, 0.20) * exp(-r / 34.0) * (0.45 + 0.35 * sin(TIME * 1.257));
	}
	return col;
}

void fragment() {
	vec2 p = UV * tam;
	vec2 d = p - tierra.xy;
	float h = length(d) - tierra.z;
	float t = clamp(1.0 - h / 690.0, 0.0, 1.0);
	vec3 g = t < 0.45 ? mix(C0, C1, t / 0.45)
		: (t < 0.78 ? mix(C1, C2, (t - 0.45) / 0.33) : mix(C2, C3, (t - 0.78) / 0.22));
	if (dia + alba > 0.0) {
		vec3 claro = mix(vec3(0.200, 0.112, 0.050), vec3(0.800, 0.575, 0.330), pow(t, 1.7));
		g = mix(g, claro, dia);
		g = mix(g, vec3(0.905, 0.505, 0.215), alba * pow(t, 2.6) * 0.72);
	}
	vec3 col = mix(C0, g, aire);
	if (sol.z > 0.0) {
		float ds = length(p - sol.xy);
		col = mix(col, vec3(1.0, 0.95, 0.82), aire * (1.0 - smoothstep(sol.z - 1.0, sol.z + 1.0, ds)));
		col += vec3(0.62, 0.42, 0.20) * exp(-max(ds - sol.z, 0.0) / (sol.z * 2.6)) * aire * 0.55 * step(sol.z, ds);
	}
	// resplandor ámbar detrás del mar de nubes; se estrecha con el planeta
	float hw = h / max(escala, 0.02);
	float a = atan(d.x, -d.y);
	float onda = 0.82 + 0.18 * sin(a * 23.0 + 1.3) * sin(a * 9.0 + 0.4);
	float capa = smoothstep(262.0, 130.0, hw) * smoothstep(-60.0, 60.0, hw);
	col = mix(col, AMBAR, capa * 0.20 * onda * smoothstep(0.05, 0.4, escala));
	if (velo > 0) { col = aires(col, hw, a) * 1.0 * aire + col * (1.0 - aire); }
	// lejos: halo redondo alrededor del disco
	float lejos = 1.0 - smoothstep(0.10, 0.6, escala);
	float ht = clamp(1.0 - max(h, 0.0) / (52.0 + tierra.z * 0.22), 0.0, 1.0);
	col = mix(col, CREMA, ht * ht * 0.36 * lejos);
	// las lunas: halo crema de lejos, franja de polvo ámbar a ras del suelo
	for (int i = 0; i < 4; i++) {
		if (lunas[i].z <= 0.0) { continue; }
		float hl = length(p - lunas[i].xy) - lunas[i].z;
		float hk = clamp(1.0 - max(hl, 0.0) / 58.0, 0.0, 1.0);
		col = mix(col, CREMA, hk * hk * 0.40 * (1.0 - 0.75 * cerca[i]));
		col = mix(col, AMBAR, smoothstep(135.0, 40.0, hl) * 0.17 * cerca[i]);
	}
	COLOR = vec4(col, 1.0);
}

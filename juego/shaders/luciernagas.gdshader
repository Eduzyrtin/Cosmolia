shader_type canvas_item;
render_mode unshaded;
// Lo que flota entre las matas, siempre alrededor de la nave. modo (Paisaje):
// 0 luciérnagas, 1 cae como la nieve, 2 sube como las chispas, 3 corre con el
// viento, 4 hojas o pétalos.
// INSTANCE_CUSTOM = (sitio 0..1, altura 0..1, radio, fase)
uniform float R = 3840.0;
uniform float arco = 0.0;     // dónde está la nave, en metros de horizonte
uniform float susto = 0.0;    // con el motor cerca se apagan
uniform int modo = 0;
uniform float dia = 0.0;      // de día no se ven las luciérnagas
varying flat float v_luz;
varying flat float v_r;
varying flat vec2 v_forma;    // cuánto se estira

void vertex() {
	float f = INSTANCE_CUSTOM.w * 6.283;
	float x = INSTANCE_CUSTOM.x * 1500.0 + sin(TIME * 0.31 + f) * 22.0 + sin(TIME * 0.83 + f * 3.0) * 6.0;
	float y = 5.0 + INSTANCE_CUSTOM.y * 72.0 + sin(TIME * 0.47 + f * 2.0) * 7.0;
	float gira = 0.0;
	v_forma = vec2(1.0);
	v_r = INSTANCE_CUSTOM.z;
	float azar = fract(INSTANCE_CUSTOM.w * 7.31);
	float alto = 430.0;
	if (modo == 1) {
		v_r *= 1.5;
		y = mod(azar * alto - TIME * (13.0 + 12.0 * INSTANCE_CUSTOM.y), alto);
	} else if (modo == 2) {
		alto = 300.0;
		y = mod(azar * alto + TIME * (12.0 + 26.0 * INSTANCE_CUSTOM.y), alto);
	} else if (modo == 3) {
		x += TIME * (45.0 + 80.0 * INSTANCE_CUSTOM.y);
		y = 3.0 + azar * azar * 260.0 + 6.0 * sin(TIME * 0.8 + f);
		v_forma = vec2(3.6, 0.6);
	} else if (modo == 4) {
		y = mod(azar * alto - TIME * (10.0 + 9.0 * INSTANCE_CUSTOM.y), alto);
		x += sin(TIME * 0.9 + f) * 26.0;
		gira = sin(TIME * 0.9 + f + 1.2) * 1.1 + f;
		v_forma = vec2(1.9, 0.75 * (0.35 + 0.65 * abs(cos(TIME * 1.3 + f * 2.0))));
	}
	x = mod(x - arco + 750.0, 1500.0) - 750.0 + arco;
	float a = x / R;
	vec2 q = VERTEX * v_r * 5.0 * max(v_forma.x, 1.0);
	float g = a + gira;
	q = vec2(q.x * cos(g) - q.y * sin(g), q.x * sin(g) + q.y * cos(g));
	VERTEX = vec2(sin(a), -cos(a)) * (R + y) + q;
	// encendidas un rato y apagadas otro
	v_luz = smoothstep(0.1, 0.8, sin(TIME * (0.7 + 0.5 * INSTANCE_CUSTOM.w) + f * 5.0)) * (1.0 - susto) * (1.0 - 0.8 * dia);
	if (modo != 0) {
		float borde = smoothstep(0.0, 14.0, y) * smoothstep(alto, alto * 0.6, y);
		float tit = modo == 2 ? 0.55 + 0.45 * sin(TIME * 5.0 + f * 9.0) : 0.85;
		v_luz = borde * tit * (modo == 3 ? 0.55 : 0.9) * (1.0 - 0.5 * susto);
	}
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * 5.0 * max(v_forma.x, 1.0) / v_forma;
	float d = length(p);
	COLOR.a = max(1.0 - smoothstep(0.75, 1.15, d), 0.30 * exp(-d * d * 0.35)) * v_luz;
}

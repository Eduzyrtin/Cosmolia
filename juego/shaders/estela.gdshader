shader_type canvas_item;
render_mode unshaded;
// Estela de polvo dorado: cada mota nace en la tobera, se frena y se
// queda flotando en el mundo. INSTANCE_CUSTOM = (nacimiento mod 32 s,
// vx/64, vy/64, azar); un nacimiento negativo es una mota apagada.
#include "res://shaders/estrella.gdshaderinc"
uniform float ahora = 0.0;
uniform float vida = 9.0;
uniform int forma = 0;   // 0 polvo, 1 estrellas, 2 burbujas, 3 chispas (Naves.ESTELAS)
varying flat float v_nucleo;
varying flat float v_ext;
varying flat float v_halo;
varying flat float v_op;
varying flat float v_giro;

void vertex() {
	float azar = INSTANCE_CUSTOM.w;
	float edad = mod(ahora - INSTANCE_CUSTOM.x + 32.0, 32.0);
	float dur = vida * (0.45 + 0.55 * fract(azar * 13.7));
	if (forma == 3) { dur *= 0.30; }
	bool viva = INSTANCE_CUSTOM.x >= 0.0 && edad < dur;
	vec2 v = INSTANCE_CUSTOM.yz * 64.0;
	float freno = forma == 3 ? 0.9 : 1.6;
	vec2 des = v * (1.0 - exp(-edad * freno)) / freno;
	des += vec2(sin(edad * 0.7 + azar * 40.0), cos(edad * 0.6 + azar * 70.0)) * edad * (forma == 2 ? 3.0 : 0.9);
	v_nucleo = 0.55 + pow(fract(azar * 57.3), 2.4) * 2.5;
	v_halo = step(0.88, fract(azar * 91.7));
	v_giro = azar * 30.0 + edad * (fract(azar * 17.0) - 0.5) * 1.5;
	v_ext = extension(v_nucleo, v_halo);
	if (forma == 1) { v_ext = 1.5 + v_nucleo * 3.2; }
	if (forma == 2) { v_ext = (1.2 + v_nucleo * 2.0) * (0.6 + 0.4 * smoothstep(0.0, 2.0, edad)) + 1.0; }
	vec2 q = VERTEX * v_ext;
	if (forma == 3) {
		// se estira en el sentido en que vuela
		vec2 eje = normalize(v + vec2(0.001, 0.0));
		float largo = 1.0 + length(v) * exp(-edad * freno) * 0.09;
		q = eje * VERTEX.x * v_ext * largo + vec2(-eje.y, eje.x) * VERTEX.y * v_ext;
	}
	VERTEX = viva ? q + des : vec2(0.0);
	float k = edad / dur;
	v_op = smoothstep(0.0, 0.03, k) * (1.0 - smoothstep(0.55, 1.0, k))
		* (0.72 + 0.28 * sin(TIME * (2.0 + 5.0 * fract(azar * 7.7)) + azar * 50.0));
}

void fragment() {
	vec4 c;
	if (forma == 1) {
		// cuatro puntas: |x|^½ + |y|^½ = 1
		vec2 p = UV * 2.0 - 1.0;
		p = vec2(p.x * cos(v_giro) - p.y * sin(v_giro), p.x * sin(v_giro) + p.y * cos(v_giro));
		float d = pow(sqrt(abs(p.x)) + sqrt(abs(p.y)), 2.0);
		c = vec4(COLOR.rgb, COLOR.a * (1.0 - smoothstep(0.75, 1.0, d)));
	} else if (forma == 2) {
		float d = length(UV * 2.0 - 1.0) * v_ext;
		float r = v_ext - 1.0;
		float px = max(fwidth(d), 0.001);
		float borde = 1.0 - smoothstep(0.35, 0.35 + px * 1.5, abs(d - r + 0.5));
		float brillo = 1.0 - smoothstep(0.16, 0.22, length(UV - vec2(0.34, 0.32)));
		float dentro = 1.0 - smoothstep(r - px, r + px, d);
		c = vec4(COLOR.rgb, COLOR.a * max(borde * 0.85, max(dentro * 0.10, brillo * 0.7 * step(2.5, r))));
	} else {
		c = chispa(UV, COLOR, v_nucleo, v_ext, v_halo);
	}
	COLOR = vec4(c.rgb, c.a * v_op);
}

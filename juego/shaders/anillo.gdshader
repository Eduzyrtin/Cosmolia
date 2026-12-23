shader_type canvas_item;
render_mode unshaded;
// Anillo de polvo y rocas alrededor de un planeta, visto desde arriba. El
// cuadro llega un poco más allá del borde de fuera (1.06 veces).
uniform float dentro = 0.6;    // borde de dentro, en partes del de fuera
uniform float giro = 0.0;
uniform float fuerza = 0.5;

float h1(float n) { return fract(sin(n * 127.1) * 43758.5453); }

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * 1.06;
	float r = length(p);
	float k = (r - dentro) / max(1.0 - dentro, 0.001);
	float banda = smoothstep(-0.06, 0.10, k) * (1.0 - smoothstep(0.90, 1.05, k));
	// surcos finos y uno ancho sin nada, y grumos que giran con las rocas
	float surcos = 0.55 + 0.25 * sin(k * 19.0) + 0.20 * sin(k * 43.0 + 1.0);
	surcos *= 1.0 - 0.85 * (1.0 - smoothstep(0.02, 0.05, abs(k - 0.62)));
	float a = atan(p.y, p.x) - giro;
	surcos *= 0.82 + 0.18 * sin(a * 9.0 + k * 8.0) * sin(a * 4.0 + 1.0);
	COLOR = vec4(mix(vec3(0.851, 0.580, 0.220), vec3(1.0, 0.878, 0.667), surcos), banda * surcos * fuerza);
}

shader_type canvas_item;
render_mode unshaded;
// La noche: lo tapa casi todo menos lo que alumbran el foco de la nave, su
// llama y las luces del suelo. Cerca del suelo aprieta más que en el cielo. En
// píxeles de diseño.
uniform vec2 tam = vec2(1280.0, 720.0);
uniform float fuerza = 1.0;      // 1 junto al suelo, 0 en el espacio
uniform vec3 astro;              // el que se tiene debajo: centro y radio
uniform vec2 nave;
uniform float llama = 0.0;
uniform vec3 luces[16];          // sitio y alcance; 0 = no hay

const vec3 NEGRO = vec3(0.008, 0.005, 0.004);
const vec3 CALIDO = vec3(1.0, 0.84, 0.55);

void fragment() {
	vec2 p = UV * tam;
	float h = length(p - astro.xy) - astro.z;
	float tapa = mix(0.955, 0.30, smoothstep(10.0, 300.0, h));
	// el foco sale de la cola: la nave se dibuja siempre derecha
	vec2 d = p - nave - vec2(0.0, 22.0);
	float r = length(d);
	float cono = smoothstep(0.44, 0.20, abs(atan(d.x, max(d.y, 0.001)))) * step(0.0, d.y) * smoothstep(470.0, 60.0, r);
	float luz = cono;
	luz = max(luz, 0.85 * smoothstep(74.0, 26.0, length(p - nave)));
	luz = max(luz, llama * 0.9 * smoothstep(210.0, 30.0, length(p - nave - vec2(0.0, 70.0))));
	for (int i = 0; i < 16; i++) {
		if (luces[i].z > 0.0) {
			luz = max(luz, 0.92 * smoothstep(luces[i].z, luces[i].z * 0.2, length(p - luces[i].xy)));
		}
	}
	float a = tapa * (1.0 - luz) * fuerza;
	float haz = cono * 0.085 * fuerza * smoothstep(-4.0, 3.0, h);
	float junto = a + haz * (1.0 - a);
	COLOR = vec4(mix(NEGRO, CALIDO, haz * (1.0 - a) / max(junto, 0.0001)), junto);
}

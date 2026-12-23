shader_type canvas_item;
render_mode unshaded;
// Agujero negro visto desde arriba: el disco de gas que se arremolina, el
// aro de luz y dentro nada. El cuadro cubre 7 radios a cada lado.
uniform float semilla = 0.0;

float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	// 24 columnas: el ángulo da la vuelta sin costura
	float a = azar(vec2(mod(i.x, 24.0), i.y));
	float b = azar(vec2(mod(i.x + 1.0, 24.0), i.y));
	float c = azar(vec2(mod(i.x, 24.0), i.y + 1.0));
	float d = azar(vec2(mod(i.x + 1.0, 24.0), i.y + 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * 7.0;
	float r = length(p);
	float px = fwidth(r) * 1.2;
	float a = atan(p.y, p.x) / 6.2831853 + 0.5;
	// lo de dentro gira más deprisa: el dibujo se retuerce en espiral
	float x = fract(a + log(max(r, 0.2)) * 0.42 - TIME * 0.035) * 24.0;
	float n = ruido(vec2(x, r * 1.6 + TIME * 0.12)) * 0.6 + ruido(vec2(x * 2.0, r * 4.0 + TIME * 0.3)) * 0.4;
	float disco = smoothstep(1.25, 1.7, r) * (1.0 - smoothstep(2.2, 6.6, r));
	float op = disco * smoothstep(0.30, 0.75, n) * 0.95;
	vec3 col = mix(vec3(0.72, 0.36, 0.10), vec3(1.0, 0.93, 0.78), smoothstep(4.2, 1.5, r) * (0.5 + 0.5 * n));
	float aro = 1.0 - smoothstep(0.03, 0.05 + px, abs(r - 1.16));
	float halo = exp(-max(r - 1.16, 0.0) * 1.7) * 0.55 * step(1.0, r);
	col = mix(col, vec3(1.0, 0.96, 0.86), max(aro, halo));
	op = max(op, max(aro, halo));
	float nada = 1.0 - smoothstep(1.0 - px, 1.0 + px, r);
	COLOR = vec4(mix(col, vec3(0.004, 0.002, 0.001), nada), max(op, nada));
}

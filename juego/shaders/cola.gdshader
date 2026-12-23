shader_type canvas_item;
render_mode unshaded;
// Cola de un cometa: sale del núcleo (UV.x = 0) y se abre y se deshace.
float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x), mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	float x = UV.x;
	float y = (UV.y * 2.0 - 1.0) + 0.10 * x * sin(x * 7.0 - TIME * 0.9);
	float ancho = mix(0.16, 0.90, sqrt(x));
	float perfil = exp(-pow(y / ancho, 2.0) * 3.2);
	float hebras = 0.45 + 0.75 * ruido(vec2(x * 5.0 - TIME * 0.55, y / ancho * 5.0));
	float eje = exp(-pow(y / (0.05 + 0.10 * x), 2.0)) * 0.6;
	float op = (perfil * hebras + eje) * pow(1.0 - x, 1.5) * 0.62;
	COLOR = vec4(mix(vec3(0.95, 0.66, 0.30), vec3(1.0, 0.95, 0.84), clamp(eje + perfil * (1.0 - x) * 0.7, 0.0, 1.0)), op);
}

shader_type canvas_item;
render_mode unshaded;
// Planetas de adorno, muy lejos: apagados y con su lado de sombra, para que
// no se confundan con los astros en que se aterriza. Colores planos, como
// los del boceto. UV cubre 2.5 radios a cada lado, que es lo que pide el aro.
#include "res://shaders/estrella.gdshaderinc"
uniform vec3 claro = vec3(0.851, 0.580, 0.220);
uniform vec3 oscuro = vec3(0.427, 0.235, 0.075);
uniform float bandas = 0.0;      // franjas (0 = manchas)
uniform float aro = 0.0;         // 1 = con anillo
uniform float ladeo = 0.3;
uniform vec2 luz = vec2(-0.7, -0.5);
uniform float semilla = 0.0;
uniform vec2 centro = vec2(640.0, 4500.0);
uniform float radio = 3840.0;
uniform float zoom = 1.0;
uniform float aire = 1.0;
varying float v_visible;

float azar(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7)) + semilla) * 43758.5453); }

float ruido(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(azar(i), azar(i + vec2(1.0, 0.0)), f.x),
		mix(azar(i + vec2(0.0, 1.0)), azar(i + vec2(1.0, 1.0)), f.x), f.y);
}

void vertex() {
	vec2 q = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_visible = bruma((distance(q, centro) - radio) / zoom, aire);
}

void fragment() {
	vec2 p = (UV * 2.0 - 1.0) * 2.5;
	float px = max(fwidth(p.x), 0.0005) * 1.2;
	float d = length(p);
	float c = cos(ladeo);
	float s = sin(ladeo);
	vec2 q = vec2(p.x * c + p.y * s, -p.x * s + p.y * c);  // con el eje de pie
	float disco = 1.0 - smoothstep(1.0 - px, 1.0 + px, d);
	float z = sqrt(max(1.0 - d * d, 0.0));
	float lon = atan(q.x, z + 0.0001) * 1.6 + TIME * 0.05;
	float t = bandas > 0.0
		? 0.5 + 0.5 * sin(asin(clamp(q.y, -1.0, 1.0)) * bandas + 1.4 * ruido(vec2(lon * 1.5, q.y * 5.0)))
		: ruido(vec2(lon, q.y * 1.6) * 2.4);
	vec3 col = mix(oscuro, claro, smoothstep(0.38, 0.52, t) * 0.65 + 0.15);
	// tres escalones de luz, de borde suave
	float l = dot(vec3(p, z), normalize(vec3(luz, 0.42)));
	col *= 0.16 + 0.44 * smoothstep(-0.10, 0.12, l) + 0.40 * smoothstep(0.42, 0.58, l);
	float a = disco;
	if (aro > 0.5) {
		float r = length(vec2(q.x, q.y / 0.24));
		float en = smoothstep(1.35, 1.40, r) * (1.0 - smoothstep(2.28, 2.36, r))
			* (1.0 - 0.8 * smoothstep(0.03, 0.01, abs(r - 1.88)));
		float tramo = 0.45 + 0.30 * sin(r * 21.0) + 0.2 * sin(r * 47.0);
		float delante = step(0.0, q.y);
		float sombra = 1.0 - 0.75 * step(q.x * luz.x, 0.0) * step(abs(q.y / 0.24), 1.0);
		float op = en * tramo * max(delante, 1.0 - disco);
		col = mix(col, claro * 1.05 * sombra, op);
		a = max(a, op * 0.75);
	}
	COLOR = vec4(col, a * v_visible);
}

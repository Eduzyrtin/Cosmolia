shader_type canvas_item;
// V6: grano de película cálido y sutil, por píxel y animado a 24 fps
// de «fotograma». Añade un velo crema o apaga un punto según el hash:
// no usa texturas ni pasa por la escena, un solo rectángulo shader.
uniform float fuerza = 0.034;  // amplitud máxima del grano (sutil)
uniform vec3 color_claro : source_color = vec3(1.0, 0.88, 0.62);
uniform vec3 color_oscuro : source_color = vec3(0.0, 0.0, 0.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

void fragment() {
	vec2 celda = floor(UV / SCREEN_PIXEL_SIZE);
	float fotograma = floor(TIME * 24.0);
	float n = hash(celda + vec2(fotograma * 7.13, fotograma * 3.71));
	if (n > 0.5) {
		COLOR = vec4(color_claro, (n - 0.5) * 2.0 * fuerza);
	} else {
		COLOR = vec4(color_oscuro, (0.5 - n) * 2.0 * fuerza);
	}
}

shader_type canvas_item;
// V6: viñeta cálida de pantalla. Oscurece suavemente las esquinas con
// un marrón casi negro; el centro queda intacto. Un solo rectángulo
// shader a pantalla completa: coste mínimo, sin tocar la escena.
uniform float radio = 0.52;    // donde empieza a oscurecer (0..1)
uniform float fuerza = 0.55;   // oscuridad máxima en las esquinas
uniform vec3 color_tinte : source_color = vec3(0.012, 0.005, 0.0);

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	// corrige el aspecto para que la viñeta sea circular en cualquier
	// formato (16:9, móvil vertical...)
	p.x *= SCREEN_PIXEL_SIZE.y / SCREEN_PIXEL_SIZE.x;
	float d = length(p) * 0.7071;  // 1.0 en las esquinas
	float a = smoothstep(radio, 1.05, d) * fuerza;
	COLOR = vec4(color_tinte, a);
}

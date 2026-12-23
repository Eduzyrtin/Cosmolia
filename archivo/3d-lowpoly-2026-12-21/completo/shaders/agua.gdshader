shader_type canvas_item;
// FASE 4: suelo casi negro con una franja de agua: líneas horizontales finas
// (1 px de alto en pantalla) de oro y alfa bajo que parpadean despacio y
// forman guiones que se desplazan lentamente.
uniform float alto_px : hint_range(1.0, 4000.0) = 800.0;
uniform float alfa_reflejo : hint_range(0.0, 1.0) = 0.22;
uniform vec3 oro = vec3(1.0, 0.72, 0.32);

float hash(float n) {
	return fract(sin(n * 12.9898) * 43758.5453);
}

void fragment() {
	float y = UV.y * alto_px;  // px-mundo desde el horizonte
	vec3 col = vec3(0.027, 0.020, 0.016);  // #070504 casi negro
	float fila = floor(y);
	float h1 = hash(fila + 1.0);
	// franja de agua entre y=26 y y=150: una línea de 1 px por fila con
	// parpadeo y guiones propios
	if (y > 26.0 && y < 150.0) {
		float parp = 0.5 + 0.5 * sin(TIME * (1.2 + 2.6 * h1) + h1 * 6.2831);
		float pres = step(0.42, h1);  // ~58% de las filas llevan línea
		float guion = step(0.35, fract(UV.x * 90.0 + h1 * 7.0
			+ TIME * (0.02 + 0.05 * h1)));
		float borde = smoothstep(26.0, 42.0, y) * smoothstep(150.0, 128.0, y);
		float alfa = alfa_reflejo * parp * pres * guion * borde;
		col += oro * alfa;
	}
	COLOR = vec4(col, 1.0);
}
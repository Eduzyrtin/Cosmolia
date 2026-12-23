shader_type canvas_item;
// Campo de estrellas de la FASE 1 para MultiMeshInstance2D: cada instancia
// lleva su dato propio en INSTANCE_CUSTOM (x: semilla, y: tamaño, z: destello
// en cruz, w: brillo — puede pasar de 1 para que el bloom las haga brillar).
// Parpadeo lento con sin(TIME + semilla); núcleo y brazos suaves, sin píxel.
varying vec4 v_c;
uniform float subida = 0.0;  // 0 en el suelo, 1 alto: más estrellas visibles
uniform float dorada = 0.0;  // 1 en la vía láctea: tinte dorado; 0 en el campo

void vertex() {
	// COLOR del vertex lleva el color por instancia del MultiMesh
	v_c = COLOR;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d2 = dot(p, p);
	// núcleo tenso: halo gaussiano + corazón caliente muy pequeño
	float core = exp(-d2 * 6.0) + exp(-d2 * 22.0) * 0.9;
	float flare = 0.0;
	if (v_c.z > 0.5) {
		// destello en cruz: dos brazos con caída exponencial
		flare = exp(-abs(p.x) * 7.0) * exp(-abs(p.y) * 1.1)
			+ exp(-abs(p.y) * 7.0) * exp(-abs(p.x) * 1.1);
	}
	float tw = 0.84 + 0.16 * sin(TIME * 1.1 + v_c.x * 6.28318);
	// al subir, el cielo se oscurece y las estrellas se ven más y más brillo
	float b = v_c.w * tw * mix(0.75, 1.65, subida);
	// la suavidad va en el alfa (bordes transparentes, sin cuadro negro);
	// el brillo >1 vive en el RGB para que el bloom lo recoja
	float a = clamp((core + flare * 0.8) * b, 0.0, 1.0);
	// V4: colores cálidos/crema con variación por semilla; la vía láctea
	// (dorada=1) se tiñe de dorado saturado para no confundirse con el
	// fondo oscuro, y el campo queda crema-ámbar
	vec3 crema = vec3(1.0, 0.93, 0.82);
	vec3 calido = vec3(1.0, 0.82, 0.52);
	vec3 dorado = vec3(1.0, 0.70, 0.28);
	float varc = fract(v_c.x * 7.13);
	vec3 col = mix(crema, calido, varc * (1.0 - dorada));
	col = mix(col, dorado, dorada * (0.45 + 0.4 * varc));
	// campo (no vía): un 14 % de estrellas azul-blancas, de tinte frío
	// contra el fondo cálido — dan contraste y realismo al cielo
	vec3 azul = vec3(0.72, 0.85, 1.0);
	col = mix(col, azul, step(0.86, varc) * (1.0 - dorada));
	COLOR = vec4(col * b, a);
}
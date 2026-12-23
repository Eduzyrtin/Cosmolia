shader_type spatial;
// Estrella 3D (Ruta B): puerto del shader 2D para MultiMeshInstance3D.
// Billboard manual en el vértice (los quads con textura se perdían a
// z=-8000: el núcleo gaussiano procedural se ve a cualquier distancia).
// Los datos por instancia viajan en COLOR (use_colors): x semilla,
// y tamaño en unidades de mundo, z destello en cruz, w brillo (>1).
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;

varying vec4 v_c;
uniform float subida = 0.0;  // 0 en el suelo, 1 alto: más brillo
uniform float dorada = 0.0;  // 1 en la vía láctea: tinte dorado

void vertex() {
	v_c = COLOR;
	vec3 origin = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	// ejes de la cámara en mundo: filas de la parte de rotación de
	// VIEW_MATRIX (mundo → vista); la inversa rotada da derecha/arriba
	vec3 right = vec3(VIEW_MATRIX[0][0], VIEW_MATRIX[1][0], VIEW_MATRIX[2][0]);
	vec3 up = vec3(VIEW_MATRIX[0][1], VIEW_MATRIX[1][1], VIEW_MATRIX[2][1]);
	VERTEX = origin + (right * VERTEX.x + up * VERTEX.y) * v_c.y;
}

void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float d2 = dot(p, p);
	float core = exp(-d2 * 6.0) + exp(-d2 * 22.0) * 0.9;
	float flare = 0.0;
	if (v_c.z > 0.5) {
		flare = exp(-abs(p.x) * 7.0) * exp(-abs(p.y) * 1.1)
			+ exp(-abs(p.y) * 7.0) * exp(-abs(p.x) * 1.1);
	}
	float tw = 0.84 + 0.16 * sin(TIME * 1.1 + v_c.x * 6.28318);
	float b = v_c.w * tw * mix(0.75, 1.65, subida);
	float a = clamp((core + flare * 0.8) * b, 0.0, 1.0);
	vec3 crema = vec3(1.0, 0.93, 0.82);
	vec3 calido = vec3(1.0, 0.82, 0.52);
	vec3 dorado = vec3(1.0, 0.70, 0.28);
	float varc = fract(v_c.x * 7.13);
	vec3 col = mix(crema, calido, varc * (1.0 - dorada));
	col = mix(col, dorado, dorada * (0.45 + 0.4 * varc));
	vec3 azul = vec3(0.72, 0.85, 1.0);
	col = mix(col, azul, step(0.86, varc) * (1.0 - dorada));
	ALBEDO = col * b;
	ALPHA = a;
}

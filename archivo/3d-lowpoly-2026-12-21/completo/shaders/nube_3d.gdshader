shader_type spatial;
// Nube volumétrica (Fase 3): puffs de icosaedro low-poly con
// normales planas, luz cuantizada en 3 bandas por faceta,
// degradado vertical (base oscura → copa crema) y halo cálido
// leve en el limbo. OPAQUA: el volumen lo dan las esferas
// solapadas hundidas en la superficie, no el alfa. El color por
// instancia (rampa base → dorado → blanco) llega por COLOR.
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back;

uniform vec3 sun_dir = vec3(0.55, 0.75, 0.45);

varying vec4 v_color;
varying vec3 v_normal_w;
varying float v_h;  // altura local en [-1, 1]

void vertex() {
	v_color = COLOR;
	v_normal_w = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_h = clamp(VERTEX.y, -1.0, 1.0);
}

void fragment() {
	float diff = clamp(dot(normalize(v_normal_w), normalize(sun_dir)), 0.0, 1.0);
	// bandas por faceta (las normales son planas: cada cara cae
	// entera en una banda, como en la Tierra)
	float luz = mix(0.48, 0.82, smoothstep(0.22, 0.36, diff));
	luz = mix(luz, 1.06, smoothstep(0.62, 0.78, diff));
	// degradado vertical: sombra en la base, luz en la copa
	float vertical = 0.72 + 0.42 * smoothstep(-0.7, 0.8, v_h);
	vec3 col = v_color.rgb * luz * vertical;
	// halo cálido leve en el limbo iluminado
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.6);
	col += vec3(1.0, 0.78, 0.45) * rim * 0.25 * (0.3 + 0.7 * diff);
	ALBEDO = col;
}

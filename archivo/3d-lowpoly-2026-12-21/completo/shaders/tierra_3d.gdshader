shader_type spatial;
// Tierra low-poly (Fase 1): la geometría ya trae relieve real y
// color por vértice (scripts/tierra_malla.gd). Este shader solo
// ilumina: luz cuantizada en 3 bandas por cara (las normales son
// planas, así que cada faceta cae entera en una banda), brillo
// especular cálido solo sobre el océano (COLOR.a = factor mar) y
// limbo de atmósfera. Sin ruido en el fragmento: nada de bandas
// ni mármol, el volumen lo dan las facetas.
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back;

uniform vec3 sun_dir = vec3(0.55, 0.75, 0.45);  // hacia el sol

varying vec4 v_color;    // color de superficie (a = factor mar)
varying vec3 v_normal_w; // normal plana de la cara
varying vec3 v_world;

void vertex() {
	v_color = COLOR;
	v_normal_w = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(v_normal_w);
	vec3 sun = normalize(sun_dir);
	vec3 view_w = normalize(CAMERA_POSITION_WORLD - v_world);
	float diff = clamp(dot(n, sun), 0.0, 1.0);
	// bandas con transición estrecha pero no nítida: faceta, no papel
	float luz = mix(0.62, 0.88, smoothstep(0.20, 0.34, diff));
	luz = mix(luz, 1.10, smoothstep(0.62, 0.78, diff));
	vec3 col = v_color.rgb * luz;
	col = mix(col, col * vec3(1.06, 0.99, 0.88), smoothstep(0.62, 0.85, diff) * 0.5);
	// especular del océano: gloss de juguete
	vec3 refl = reflect(-sun, n);
	float spec = pow(max(dot(refl, view_w), 0.0), 42.0);
	col += vec3(1.0, 0.8, 0.45) * spec * 0.5 * v_color.a;
	// limbo: oscurece hacia el borde y anillo de atmósfera suave
	float limbo = 1.0 - abs(dot(NORMAL, VIEW));
	col *= 1.0 - 0.30 * smoothstep(0.55, 1.0, limbo);
	col += vec3(1.0, 0.62, 0.28) * smoothstep(0.88, 1.0, limbo) * 0.55 * (0.3 + 0.7 * diff);
	ALBEDO = col;
}

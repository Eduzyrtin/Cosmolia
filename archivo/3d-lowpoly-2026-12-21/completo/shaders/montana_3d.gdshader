shader_type spatial;
// Montaña de juguete (relieve_3d.gd): cono facetado de 7 lados
// con luz suave en 2 pasos y nieve por altura local (v_h en
// [-1, 1] sobre la malla de altura 80). El color base por
// instancia (roca) llega
// por COLOR. Sin facetas duras: redondeado, como escultura.
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back;

uniform vec3 sun_dir = vec3(0.55, 0.75, 0.45);
uniform vec3 c_nieve : source_color = vec3(1.0, 0.968, 0.886);

varying vec3 v_normal_w;
varying float v_h;

void vertex() {
	v_normal_w = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_h = clamp(VERTEX.y / 40.0, -1.0, 1.0);  // cono de altura 80
}

void fragment() {
	float diff = clamp(dot(v_normal_w, normalize(sun_dir)), 0.0, 1.0);
	float luz = 0.48 + 0.55 * smoothstep(0.05, 0.7, diff);
	vec3 col = COLOR.rgb * luz;
	// sombra suave en la base (se hunde en la esfera)
	col *= 0.85 + 0.15 * smoothstep(-1.0, -0.2, v_h);
	// nieve: de la parte alta, con borde suave
	col = mix(col, c_nieve * (0.75 + 0.35 * smoothstep(0.3, 0.8, diff)),
		smoothstep(0.45, 0.68, v_h) * 0.95);
	ALBEDO = col;
}

shader_type spatial;
// Luna low-poly: la geometría ya trae cráteres reales y color por
// vértice en grises (scripts/luna_malla.gd). Este shader solo
// ilumina: luz posterizada en 3 bandas por cara (normales planas)
// y un limbo grisáceo fino. Sin ruido en el fragmento.
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back;

uniform vec3 sun_dir = vec3(0.55, 0.75, 0.45);  // hacia el sol

varying vec4 v_color;
varying vec3 v_normal_w;
varying vec3 v_world;

void vertex() {
	v_color = COLOR;
	v_normal_w = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 n = normalize(v_normal_w);
	vec3 sun = normalize(sun_dir);
	float diff = clamp(dot(n, sun), 0.0, 1.0);
	float luz = mix(0.30, 0.62, smoothstep(0.20, 0.36, diff));
	luz = mix(luz, 1.05, smoothstep(0.62, 0.78, diff));
	vec3 col = v_color.rgb * luz;
	// limbo: oscurece hacia el borde, con filo claro en el lado iluminado
	float limbo = 1.0 - abs(dot(NORMAL, VIEW));
	col *= 1.0 - 0.35 * smoothstep(0.55, 1.0, limbo);
	col += vec3(0.85) * smoothstep(0.92, 1.0, limbo) * 0.35 * diff;
	ALBEDO = col;
}

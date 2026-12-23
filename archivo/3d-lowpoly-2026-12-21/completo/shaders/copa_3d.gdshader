shader_type spatial;
// Copa de árbol «peluda» (relieve_3d.gd): esfera agrupada con luz
// suave y borde de fresnel cálido que la separa de la tierra. El
// color por instancia (lit/calido) llega por COLOR.
render_mode unshaded, blend_mix, depth_draw_opaque, cull_back;

uniform vec3 sun_dir = vec3(0.55, 0.75, 0.45);

varying vec3 v_normal_w;

void vertex() {
	v_normal_w = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float diff = clamp(dot(v_normal_w, normalize(sun_dir)), 0.0, 1.0);
	float luz = 0.62 + 0.42 * smoothstep(0.05, 0.75, diff);
	vec3 col = COLOR.rgb * luz;
	// halo cálido en el borde: el árbol se lee como una bola de
	// pelusa iluminada, no como una esfera lisa
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 2.2);
	col += vec3(1.0, 0.82, 0.5) * rim * 0.45 * (0.35 + 0.65 * diff);
	ALBEDO = col;
}

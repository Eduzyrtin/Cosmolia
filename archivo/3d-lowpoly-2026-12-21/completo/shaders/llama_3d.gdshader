shader_type spatial;
// Llama 3D (Ruta B): cono aditivo con degradado blanco → dorado →
// rojo por la altura local (v_t 0 en la tobera, 1 en la punta) y
// parpadeo por uniforme. Sin textura; se escala y se alimenta desde
// cohete.gd igual que la llama 2D.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform float flicker = 1.0;
uniform float nivel = 1.0;

varying float v_t;

void vertex() {
	v_t = clamp((36.0 - VERTEX.y) / 72.0, 0.0, 1.0);
}

void fragment() {
	vec3 col = mix(vec3(1.0, 0.97, 0.9), vec3(1.0, 0.72, 0.25),
		smoothstep(0.05, 0.55, v_t));
	col = mix(col, vec3(0.92, 0.28, 0.05),
		smoothstep(0.55, 1.0, v_t) * 0.6);
	float a = pow(1.0 - v_t, 1.35) * flicker * nivel;
	ALBEDO = col * a;
	ALPHA = 1.0;
}

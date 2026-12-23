shader_type canvas_item;
// Cielo profundo: degradado vertical casi negro arriba → ámbar solo
// en el horizonte, con resplandor dorado difuso justo encima de las
// nubes. SIN manchas FBM ni polvo: el cielo es fondo oscuro y puro
// para que las estrellas (MultiMesh en fondo.gd) manden. El ámbar es
// atmósfera: se apaga con la altitud. Todo en GPU, sin texturas.
uniform vec3 top_color : source_color = vec3(0.004, 0.003, 0.002);
uniform vec3 medio_color : source_color = vec3(0.018, 0.010, 0.005);
uniform vec3 horizonte_color : source_color = vec3(0.427, 0.235, 0.074);
uniform float glow_pos = 0.84;
uniform float glow_ancho = 0.16;
uniform float glow_fuerza = 1.15;
uniform float alt = 0.0;  // 0 en el suelo, 1 en órbita: oscurece el horizonte

void fragment() {
	// El degradado va en SCREEN_UV.y (pantalla), no en UV del rect: así el
	// rect del cielo puede llevar margen sin alterar el aspecto (FASE 7).
	float t = SCREEN_UV.y;
	// el ámbar del horizonte es atmósfera: se apaga con la atmósfera
	// (alt en unidades de H_META: 0.0375 ≈ 300 m, 0.1875 ≈ 1500 m =
	// ALT_ATM_VISUAL), si no el fondo de pantalla tiñe de naranja el
	// vacío con el suelo fuera de cuadro
	float atmo = 1.0 - smoothstep(0.0375, 0.1875, alt);
	// degradado vertical: fondo arriba, horizonte abajo
	vec3 col = mix(mix(top_color, medio_color, smoothstep(0.0, 0.6, t)),
		horizonte_color, smoothstep(0.6, 1.0, t) * atmo);
	// resplandor dorado difuso (banda gaussiana sobre las nubes)
	float g = exp(-pow((t - glow_pos) / glow_ancho, 2.0));
	col += vec3(1.0, 0.6, 0.22) * glow_fuerza * g * atmo;
	// en órbita el horizonte se apaga y el cielo entero se oscurece; con
	// H_META duplicado (8000 m) la curva va más suave (exponente 0.35) para
	// que el ámbar de pantalla se apague ya a unos cientos de metros, no
	// que tiña de naranja el vacío a 700 m
	float k = pow(alt, 0.35);
	col = mix(col, col * vec3(0.35, 0.33, 0.32) + top_color * 0.5, k);
	COLOR = vec4(col, 1.0);
}

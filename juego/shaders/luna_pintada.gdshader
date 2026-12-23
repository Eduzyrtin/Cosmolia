shader_type canvas_item;
render_mode unshaded;
// La Luna: disco redondo crema con cráteres planos (boceto 09). El borde
// dibujado ES la superficie de contacto. De cerca el interior se apaga
// hacia el polvo gris cálido del boceto 11 y el limbo queda encendido.
uniform float R = 512.0;
uniform float cerca = 0.0;
uniform vec3 tono = vec3(1.0, 0.937, 0.784);
uniform float bandas = 0.0;  // 1 = franjas de planeta grande
uniform vec3 crateres[16];   // (x, y, radio) en unidades de R
varying vec2 v_p;

void vertex() { v_p = (UV * 2.0 - 1.0) * R * 1.02; }

void fragment() {
	float d = length(v_p);
	float px = fwidth(d);
	vec2 u = v_p / R;
	float e = px / R;
	vec3 mancha = tono * vec3(0.851, 0.774, 0.690);
	vec3 col = tono * 0.95;
	float franja = 0.5 + 0.5 * sin(u.y * 15.0 + u.x * 2.0 + 0.7 * sin(u.x * 5.0 + u.y * 9.0));
	col = mix(col, mancha, bandas * smoothstep(0.42, 0.58, franja) * 0.55);
	for (int i = 0; i < 16; i++) {
		vec3 k = crateres[i];
		float q = length(u - k.xy);
		float dentro = 1.0 - smoothstep(k.z - e, k.z + e, q);
		col = mix(col, mancha, dentro * 0.62);
		float fondo = 1.0 - smoothstep(k.z * 0.72 - e, k.z * 0.72 + e, length(u - k.xy - vec2(k.z * 0.14)));
		col = mix(col, mancha * 0.88, fondo * 0.45 * cerca);
	}
	float prof = (R - d);
	vec3 polvo = col * vec3(0.30, 0.245, 0.185);
	col = mix(col, polvo, cerca * smoothstep(3.0, 130.0, prof) * 0.66);
	COLOR = vec4(col, 1.0 - smoothstep(R - px * 0.5, R + px * 0.5, d));
}

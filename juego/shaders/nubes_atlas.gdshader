shader_type canvas_item;
render_mode unshaded;
// Masas de nube pintadas (atlas 4x4). INSTANCE_CUSTOM = (celda, espejo
// ±1, fase, opacidad)
uniform float opacidad = 1.0;
uniform vec2 llama = vec2(0.0);    // el motor, en píxeles de pantalla
uniform float alcance = 1.0;
uniform float fuego = 0.0;         // 0 apagado
uniform float dia = 0.0;           // de día, más claras
varying flat vec2 v_celda;
varying flat float v_op;
varying flat float v_esp;
varying vec2 v_p;

void vertex() {
	float c = floor(INSTANCE_CUSTOM.x + 0.5);
	v_celda = vec2(mod(c, 4.0), floor(c / 4.0));
	v_op = INSTANCE_CUSTOM.w * opacidad;
	v_esp = INSTANCE_CUSTOM.y;
	VERTEX.y += sin(TIME * 0.35 + INSTANCE_CUSTOM.z * 6.283) * 0.012;
	VERTEX.x += sin(TIME * 0.05 + INSTANCE_CUSTOM.z * 17.0) * 0.10;  // van y vienen
	v_p = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 uv = UV;
	if (v_esp < 0.0) { uv.x = 1.0 - uv.x; }
	vec4 t = texture(TEXTURE, (v_celda + clamp(uv, 0.004, 0.996)) / 4.0);
	// (COLOR ya viene multiplicado por la textura entera: no sirve aquí)
	float luz = fuego * exp(-dot(v_p - llama, v_p - llama) / (alcance * alcance));
	t.rgb = mix(t.rgb, mix(t.rgb, vec3(1.0, 0.91, 0.76), 0.34) * 1.04, dia);
	vec3 col = 1.0 - (1.0 - t.rgb) * (1.0 - vec3(0.52, 0.27, 0.09) * luz);
	COLOR = vec4(col, t.a * v_op);
}

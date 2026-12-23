shader_type canvas_item;
render_mode unshaded;
// Una galaxia que gira despacio sobre sí misma: sus puntos dan vueltas en un
// disco visto de lado (aplastado) sin deformarse.
// INSTANCE_CUSTOM = (distancia al centro en px, ángulo, radio del punto, fase)
#include "res://shaders/estrella.gdshaderinc"
uniform float vuelta = 0.03;     // rad/s
uniform float aplasta = 0.28;
uniform vec2 centro = vec2(640.0, 4500.0);
uniform float radio = 3840.0;
uniform float zoom = 1.0;
uniform float aire = 1.0;

varying flat float v_nucleo;
varying flat float v_ext;
varying float v_visible;

void vertex() {
	float a = INSTANCE_CUSTOM.y + TIME * vuelta;
	v_nucleo = INSTANCE_CUSTOM.z;
	v_ext = extension(v_nucleo, 0.0);
	VERTEX = VERTEX * v_ext + vec2(cos(a), sin(a) * aplasta) * INSTANCE_CUSTOM.x;
	vec2 q = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_visible = bruma((distance(q, centro) - radio) / zoom, aire)
		* (0.80 + 0.20 * sin(TIME * (0.5 + INSTANCE_CUSTOM.w) + INSTANCE_CUSTOM.w * 40.0));
}

void fragment() {
	COLOR = chispa(UV, COLOR, v_nucleo, v_ext, 0.0);
	COLOR.a *= v_visible;
}

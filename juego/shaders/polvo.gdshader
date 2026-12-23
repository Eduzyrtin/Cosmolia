shader_type canvas_item;
render_mode unshaded;
// Polvo de estrellas: un solo dibujo para miles de puntos.
// INSTANCE_CUSTOM = (radio del núcleo en px, con halo 0/1, fase, titileo)
#include "res://shaders/estrella.gdshaderinc"
uniform vec2 centro = vec2(640.0, 4500.0);
uniform float radio = 3840.0;
uniform float zoom = 1.0;
uniform float aire = 1.0;

varying flat float v_nucleo;
varying flat float v_ext;
varying flat float v_halo;
varying float v_visible;
varying flat float v_titileo;

void vertex() {
	v_nucleo = INSTANCE_CUSTOM.x;
	v_halo = INSTANCE_CUSTOM.y;
	v_ext = extension(v_nucleo, v_halo);
	VERTEX *= v_ext;
	float w = INSTANCE_CUSTOM.w;
	v_titileo = 1.0 - w * (0.5 + 0.5 * sin(TIME * (0.6 + 1.7 * fract(INSTANCE_CUSTOM.z * 7.3)) + INSTANCE_CUSTOM.z * 6.283));
	vec2 q = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
	v_visible = bruma((distance(q, centro) - radio) / zoom, aire);
}

void fragment() {
	COLOR = chispa(UV, COLOR, v_nucleo, v_ext, v_halo);
	COLOR.a *= v_titileo * v_visible;
}

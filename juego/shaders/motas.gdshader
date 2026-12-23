shader_type canvas_item;
render_mode unshaded;
// Motas cercanas: dan sensación de velocidad. Se envuelven solas en un
// mosaico mayor que la pantalla y se estiran con la marcha.
// INSTANCE_CUSTOM = (x 0..1, y 0..1, radio, factor de paralaje)
uniform vec2 recorrido = vec2(0.0);
uniform vec2 mosaico = vec2(2400.0);
uniform vec2 estira = vec2(0.0);   // vector de velocidad en px de estela
uniform float fuerza = 1.0;
varying flat float v_a;

void vertex() {
	float f = INSTANCE_CUSTOM.w;
	vec2 b = mod(INSTANCE_CUSTOM.xy * mosaico - recorrido * f, mosaico) - mosaico * 0.5;
	float r = INSTANCE_CUSTOM.z + 1.0;
	float largo = length(estira) * f;
	vec2 eje = largo > 0.01 ? normalize(estira) : vec2(1.0, 0.0);
	vec2 nor = vec2(-eje.y, eje.x);
	vec2 q = VERTEX;
	VERTEX = b + eje * q.x * (r + largo) + nor * q.y * r;
	v_a = 1.0 / (1.0 + largo * 0.10);
}

void fragment() {
	float d = length(UV * 2.0 - 1.0);
	COLOR.a *= (1.0 - smoothstep(0.35, 1.0, d)) * v_a * fuerza;
}

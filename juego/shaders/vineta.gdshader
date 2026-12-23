shader_type canvas_item;
render_mode unshaded;
// Viñeta de los bocetos: óvalo centrado algo por encima de la mitad que solo
// oscurece las esquinas y el borde inferior.
uniform float desde = 0.60;
uniform float fuerza = 0.58;
uniform vec3 color = vec3(0.0);

void fragment() {
	float d = length(UV - vec2(0.5, 0.42)) / 0.85;
	COLOR = vec4(color, clamp((d - desde) / (1.0 - desde), 0.0, 1.0) * fuerza);
}

shader_type canvas_item;
render_mode unshaded;
// Repinta lo que ya hay en pantalla con otra gama: cada color pasa a ser el de
// su misma luz en una escala de cinco. El texto va aparte (UiEstilo.tema).
uniform sampler2D pantalla : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec3 c0; uniform vec3 c1; uniform vec3 c2; uniform vec3 c3; uniform vec3 c4;

void fragment() {
	float y = dot(texture(pantalla, SCREEN_UV).rgb, vec3(0.35, 0.50, 0.15));
	vec3 c = mix(c0, c1, clamp(y / 0.157, 0.0, 1.0));
	c = mix(c, c2, clamp((y - 0.157) / 0.255, 0.0, 1.0));
	c = mix(c, c3, clamp((y - 0.412) / 0.294, 0.0, 1.0));
	c = mix(c, c4, clamp((y - 0.706) / 0.255, 0.0, 1.0));
	COLOR = vec4(c, 1.0);
}

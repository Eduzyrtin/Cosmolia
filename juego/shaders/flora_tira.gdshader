shader_type canvas_item;
render_mode unshaded;
// Siluetas del campo, en una tira que rodea el planeta o en una mata suelta;
// el viento mece más la punta (UV.y = 0) que la base.
uniform float opacidad = 1.0;
uniform float viento = 0.0016;
// solo en la Tierra: luz del día, nieve en lo que mira hacia arriba y otoño
uniform float dia = 0.0;
uniform float nieve = 0.0;
uniform float seco = 0.0;
uniform float claro = 0.0;       // en los destinos, contra el cielo negro
uniform float grano = 0.0052;    // lo que mide un píxel de la textura, a lo alto

void fragment() {
	float alto = 1.0 - UV.y;
	float ola = sin(TIME * 0.9 + UV.x * 31.0) + 0.5 * sin(TIME * 1.7 + UV.x * 73.0);
	vec4 t = texture(TEXTURE, vec2(UV.x + ola * viento * alto * alto, UV.y));
	vec3 c = t.rgb;
	c = mix(c, c * 0.8 + vec3(0.150, 0.082, 0.030), dia);
	c = mix(c, c * 1.1 + vec3(0.330, 0.205, 0.100), claro);
	// hojas doradas en lo alto de cada planta
	float mancha = 0.5 + 0.5 * sin(UV.x * 911.0) * sin(UV.x * 377.0 + UV.y * 40.0);
	c = mix(c, vec3(0.62, 0.30, 0.09), seco * smoothstep(0.80, 0.35, UV.y) * smoothstep(0.25, 0.8, mancha) * 0.62);
	if (nieve > 0.0) {
		float encima = texture(TEXTURE, vec2(UV.x + ola * viento * alto * alto, UV.y - grano * 5.0)).a;
		float capa = t.a * (1.0 - encima);
		c = mix(c, vec3(0.93, 0.86, 0.74), nieve * smoothstep(0.15, 0.75, capa) * mix(0.62, 0.95, dia));
	}
	COLOR = vec4(c, t.a * opacidad);
}

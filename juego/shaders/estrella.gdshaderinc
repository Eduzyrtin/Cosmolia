// Lo que comparten el polvo de estrellas, las galaxias y la estela: un punto
// redondo y nítido, algunos con doble halo (chispa grande del boceto).

// Hasta dónde hay que pintar para que quepa el halo.
float extension(float nucleo, float halo) {
	return halo > 0.5 ? nucleo * 3.6 + 1.0 : nucleo + 1.0;
}

vec4 chispa(vec2 uv, vec4 color, float nucleo, float ext, float halo) {
	float d = length(uv * 2.0 - 1.0) * ext;
	float px = max(fwidth(d), 0.001) * 0.75;
	float n = 1.0 - smoothstep(nucleo - px, nucleo + px, d);
	float medio = halo * (1.0 - smoothstep(nucleo * 1.7 - px, nucleo * 1.7 + px, d));
	float fuera = halo * (1.0 - smoothstep(nucleo * 3.4 - px, nucleo * 3.4 + px, d));
	return vec4(mix(color.rgb, vec3(1.0, 0.965, 0.878), medio * 0.45),
		max(n * color.a, max(medio * 0.34, fuera * 0.13)));
}

// Cerca del horizonte la bruma apaga lo que hay detrás. `h` = píxeles de
// diseño sobre el disco de la Tierra.
float bruma(float h, float aire) {
	return 1.0 - aire * (1.0 - smoothstep(150.0, 420.0, h));
}

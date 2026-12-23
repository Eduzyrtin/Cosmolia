shader_type canvas_item;
// FASE 4: balanceo del viento sobre las siluetas de vegetación. El factor
// por altura (-VERTEX.y / alto) deja la base fija y desplaza la punta;
// dos sinusoides lenta y rápida forman una racha que viaja por la fila.
uniform float alto : hint_range(1.0, 2000.0) = 300.0;
uniform float amp : hint_range(0.0, 60.0) = 5.0;
uniform float vel : hint_range(0.1, 6.0) = 1.0;
uniform float fade = 1.0;  // 1 = silueta plena; al subir, 0

void vertex() {
	float f = clamp(-VERTEX.y / alto, 0.0, 1.0);
	f *= f;  // base fija, punta máxima
	float racha = 0.55 + 0.45 * sin(TIME * 0.31 + VERTEX.x * 0.0016);
	float sway = sin(TIME * vel + VERTEX.x * 0.013 + VERTEX.y * 0.004);
	sway += 0.4 * sin(TIME * vel * 0.41 + VERTEX.x * 0.005 + 1.7);
	VERTEX.x += sway * amp * racha * f;
	COLOR.a *= fade;
}
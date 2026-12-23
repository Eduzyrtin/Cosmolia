class_name Estilos
extends RefCounted
## Las gamas de color con que se repinta el juego. El mundo se pinta siempre
## en dorados; shaders/gama.gdshader cambia cada color por el de su misma luz
## en una escala de cinco, de oscuro a claro, y el texto toma la misma escala.
## De serie cada destino trae la suya (Nivel.LISTA); aquí están las que se
## pueden fijar para todos. El peligro va siempre en un color que contraste.

const LISTA: Array[Dictionary] = [
	{"nombre": "EL DE CADA DESTINO"},
	{"nombre": "ORO", "gama": []},
	{"nombre": "NOCHE AZUL", "gama": ["#02040a", "#0a1730", "#1f4a7a", "#5fa8d8", "#eaf8ff"]},
	{"nombre": "AURORA", "gama": ["#020806", "#07251f", "#137a5c", "#7be0a4", "#f3ffe6"]},
	{"nombre": "MARTE", "gama": ["#0a0202", "#35100b", "#a33a1c", "#f08a4a", "#ffeeda"]},
	{"nombre": "VIOLETA", "gama": ["#05020a", "#1f0f3a", "#6a3aa0", "#e58ac8", "#fff0f6"]},
	{"nombre": "PLATA", "gama": ["#050506", "#1b1c20", "#5b5d66", "#b4b6bd", "#ffffff"]},
	{"nombre": "TINTA", "gama": ["#f3e8d2", "#dccba8", "#a98e66", "#5d4630", "#1c120a"]},
]

## Cinco colores de oscuro a claro (al revés en TINTA), o nada para el dorado.
static func gama(destino := -1) -> Array:
	if Ajustes.estilo > 0:
		return LISTA[Ajustes.estilo]["gama"]
	var cual := Nivel.n if destino < 0 else destino
	if cual == 0 and Paisaje.propio():
		cual = Ajustes.mio["color"]
	return Nivel.LISTA[cual].get("gama", [])

static func aplicar() -> void:
	UiEstilo.tema(gama())

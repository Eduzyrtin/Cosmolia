class_name Naves
extends RefCounted
## Lo que se elige en el hangar. La llama y la estela son solo dibujo; la nave,
## además, cambia cómo se vuela (FisicaCohete.equipar), aunque todas ocupan la
## misma silueta (FisicaCohete.CASCO). Ninguna es mejor en todo: lo que se gana
## por un lado se paga por otro.
## Las texturas las pinta tools/generar_texturas.gd.
##
## empuje = aceleración del motor (m/s²); motor = segundos que dura el depósito
## lleno; giro, aire y aguante = veces lo de la clásica. ojo = sitio y radio de la
## ventanilla, en metros, por donde se asoma Pasajero.
const LISTA: Array[Dictionary] = [
	{"nombre": "CLÁSICA", "tex": preload("res://assets/tex/cohete.png"), "ojo": Vector3(0, -8.4, 5.1),
		"empuje": 30.0, "motor": 55.0, "giro": 1.0, "aire": 1.0, "aguante": 1.0,
		"texto": "equilibrada: sirve para todo"},
	{"nombre": "SONDA", "tex": preload("res://assets/tex/nave_sonda.png"), "ojo": Vector3(0, -21.2, 3.35),
		"empuje": 37.0, "motor": 43.0, "giro": 1.2, "aire": 1.0, "aguante": 0.9,
		"texto": "ligera: acelera y gira más, con poco depósito y casco fino"},
	{"nombre": "TRES ETAPAS", "tex": preload("res://assets/tex/nave_etapas.png"), "ojo": Vector3(0, -14.2, 2.4),
		"empuje": 25.0, "motor": 80.0, "giro": 0.7, "aire": 1.3, "aguante": 1.0,
		"texto": "mucho más depósito, pero lenta al frenar y al girar"},
	{"nombre": "LÁPIZ", "tex": preload("res://assets/tex/nave_lapiz.png"), "ojo": Vector3(0, -3.0, 3.6),
		"empuje": 32.0, "motor": 54.0, "giro": 1.35, "aire": 0.3, "aguante": 0.85,
		"texto": "gira como ninguna y corta el aire, pero se rompe con poco"},
	{"nombre": "FAROLILLO", "tex": preload("res://assets/tex/nave_farol.png"), "ojo": Vector3(0, -2.0, 4.6),
		"empuje": 26.0, "motor": 56.0, "giro": 0.8, "aire": 1.6, "aguante": 1.25,
		"texto": "pesada y dura: perdona los golpes, no las prisas"},
]
const LLAMAS: Array[String] = ["FUEGO", "PLASMA", "SOPLETE"]        # llama_pintada.gdshader
const ESTELAS: Array[String] = ["POLVO", "ESTRELLAS", "BURBUJAS", "CHISPAS"]  # estela.gdshader

## Los números de una nave para enseñarlos: [rótulo, de 1 a 5].
static func ficha(cual: int) -> Array[Array]:
	var n := LISTA[cual]
	return [
		["MOTOR", _nivel(n["empuje"], 23.0, 37.0)],
		["DEPÓSITO", _nivel(n["motor"], 40.0, 80.0)],
		["GIRO", _nivel(n["giro"], 0.6, 1.35)],
		["AGUANTE", _nivel(n["aguante"], 0.8, 1.25)],
	]

static func _nivel(v: float, menos: float, mas: float) -> int:
	return clampi(roundi(remap(v, menos, mas, 1.0, 5.0)), 1, 5)

class_name Paisaje
extends RefCounted
## Cómo es el planeta del que se sale para ir a cada destino: lo que crece en
## él, sus nubes, su cielo y lo que vuela. Es solo dibujo: pesan y miden todos
## lo mismo. Para ir a la Luna se sale de la Tierra, que además cambia con la
## hora y la estación (Momento).
##
## tex = tiras y matas de assets/tex (tools/generar_floras.gd); viento = lo que
## se mecen; suelo = el dibujo bajo la superficie (tierra_pintada.gdshader);
## cielo = lo que hay en su aire (cielo_pintado.gdshader); motas = lo que flota
## alrededor de la nave (luciernagas.gdshader); vuela = Pajaros.clase; nubes =
## [torres, opacidad de las torres, del mar de nubes, ancho, alto].
##
## Quien quiera puede salir hacia la Luna de un planeta suyo (Ajustes.planeta):
## se compone con trozos de estos, de los mundos que ya ha pisado.

const TIERRA := "TIERRA"

enum {LUCIERNAGAS, CAE, SUBE, CORRE, HOJAS}               # motas
enum {AGUA, GRIETAS, HILOS, LAVA, ESTRATOS, REJILLA}      # suelo
enum {NADA, AURORA, FRANJAS, FUEGO, LINEAS, BRUMA, RAYOS, PULSAR} # cielo

## En el orden de Nivel.LISTA.
const LISTA: Array[Dictionary] = [
	{"nombre": TIERRA, "tex": "flora", "viento": 1.0, "suelo": AGUA, "cielo": NADA, "motas": LUCIERNAGAS, "vuela": "pajaros",
		"nubes": [62, 1.0, 1.0, 1.0, 1.0]},
	{"nombre": "FRIGGA", "tex": "hielo", "viento": 0.0, "suelo": GRIETAS, "cielo": AURORA, "motas": CAE, "vuela": "",
		"nubes": [0, 0.0, 0.55, 2.0, 0.55]},
	{"nombre": "MYCENA", "tex": "setas", "viento": 0.5, "suelo": HILOS, "cielo": BRUMA, "motas": SUBE, "vuela": "medusas",
		"nubes": [22, 0.7, 1.0, 1.0, 0.8]},
	{"nombre": "IGNAR", "tex": "volcan", "viento": 0.0, "suelo": LAVA, "cielo": FUEGO, "motas": SUBE, "vuela": "",
		"nubes": [90, 0.75, 0.35, 0.8, 1.35]},
	{"nombre": "AERIS", "tex": "globos", "viento": 2.2, "suelo": AGUA, "cielo": BRUMA, "motas": LUCIERNAGAS, "vuela": "mantas",
		"nubes": [130, 1.0, 1.0, 1.15, 1.0]},
	{"nombre": "SAHREN", "tex": "arcos", "viento": 0.0, "suelo": ESTRATOS, "cielo": FRANJAS, "motas": CORRE, "vuela": "pajaros",
		"nubes": [0, 0.0, 0.30, 2.4, 0.45]},
	{"nombre": "TYPHON", "tex": "velas", "viento": 2.6, "suelo": ESTRATOS, "cielo": FRANJAS, "motas": CORRE, "vuela": "mantas",
		"nubes": [40, 0.8, 0.9, 2.5, 0.6]},
	{"nombre": "MAGNYS", "tex": "prismas", "viento": 0.0, "suelo": REJILLA, "cielo": LINEAS, "motas": SUBE, "vuela": "cubos",
		"nubes": [16, 0.6, 0.35, 1.0, 0.8]},
	{"nombre": "HYDRAX", "tex": "zarcillos", "viento": 1.6, "suelo": HILOS, "cielo": BRUMA, "motas": LUCIERNAGAS, "vuela": "medusas",
		"nubes": [30, 0.8, 0.8, 1.0, 1.0]},
	{"nombre": "KRONAX", "tex": "obeliscos", "viento": 0.0, "suelo": REJILLA, "cielo": LINEAS, "motas": CORRE, "vuela": "luces",
		"nubes": [0, 0.0, 0.45, 2.8, 0.40]},
	{"nombre": "EDENYA", "tex": "jardin", "viento": 1.4, "suelo": AGUA, "cielo": RAYOS, "motas": HOJAS, "vuela": "mariposas",
		"nubes": [40, 0.9, 0.9, 1.1, 0.9]},
	{"nombre": "NOCTRIS", "tex": "ondas", "viento": 0.0, "suelo": ESTRATOS, "cielo": PULSAR, "motas": SUBE, "vuela": "luces",
		"nubes": [0, 0.0, 0.40, 2.6, 0.45]},
]

const FLORAS: Array[String] = ["PRADERA", "HIELO", "SETAS", "LAVA", "GLOBOS", "ARCOS", "VELAS", "PRISMAS", "ZARCILLOS", "OBELISCOS", "JARDÍN", "ONDAS"]
const CIELOS: Array[String] = ["LIMPIO", "AURORA", "FRANJAS", "BRASAS", "LÍNEAS", "BRUMA", "RAYOS", "PÚLSAR"]
const FAUNA := {"": "NADA", "pajaros": "PÁJAROS", "medusas": "MEDUSAS", "mantas": "MANTAS", "cubos": "CUBOS", "luces": "LUCES", "mariposas": "MARIPOSAS"}
## Para los nombres: una de cada.
const PRINCIPIOS: Array[String] = ["AR", "BEL", "CYR", "DRA", "EL", "FEN", "HAL", "ISK", "LUM", "MIR", "ORV", "TAL", "UM", "VES", "XEN", "ZAR"]
const FINALES: Array[String] = ["ADIA", "ENOR", "IS", "OVAR", "UNE", "ETH", "ANDRA", "IUM", "OS", "ARA-3", "IX", "ORAL"]

## ¿Se sale ahora de uno propio?
static func propio() -> bool:
	return Ajustes.planeta and Nivel.n == 0 and not Viaje.activo and not Tutorial.activo

static func nombre_mio() -> String:
	var n: int = Ajustes.mio["nombre"]
	return PRINCIPIOS[n % PRINCIPIOS.size()] + FINALES[(n / PRINCIPIOS.size() + n % PRINCIPIOS.size() * 5) % FINALES.size()]

## Entre cuántos se elige cada cosa.
static func cuantos(que: String) -> int:
	match que:
		"nombre": return PRINCIPIOS.size() * FINALES.size()
		"cielo": return CIELOS.size()
		"vuela": return FAUNA.size()
	return LISTA.size()

## Hace falta haber estado en un mundo que lo tenga; lo de la Tierra, siempre.
static func se_tiene(que: String, cual: int) -> bool:
	if que == "nombre" or Ajustes.abierto:
		return true
	for i in LISTA.size():
		if i > 0 and Records.estrellas(Nivel.LISTA[i]["nombre"]) == 0:
			continue
		match que:
			"cielo":
				if LISTA[i]["cielo"] == cual:
					return true
			"vuela":
				if LISTA[i]["vuela"] == FAUNA.keys()[cual]:
					return true
			_:
				if i == cual:
					return true
	return false

## Pasa al siguiente de los que se tienen.
static func otro(que: String) -> void:
	for i in cuantos(que):
		Ajustes.mio[que] = (Ajustes.mio[que] + (7 if que == "nombre" else 1)) % cuantos(que)
		if se_tiene(que, Ajustes.mio[que]):
			return

## Lo que hay que mirar para saber si el que está pintado sigue valiendo.
static func huella() -> String:
	return "mío %d %d %d" % [Ajustes.mio["flora"], Ajustes.mio["cielo"], Ajustes.mio["vuela"]] if propio() else str(cual())

## El que toca ahora. El viaje largo y las prácticas salen de la Tierra.
static func cual() -> int:
	return 0 if Viaje.activo or Tutorial.activo else Nivel.n

static func datos() -> Dictionary:
	if not propio():
		return LISTA[cual()]
	var d := LISTA[Ajustes.mio["flora"]].duplicate()
	d["nombre"] = nombre_mio()
	d["cielo"] = Ajustes.mio["cielo"]
	d["vuela"] = FAUNA.keys()[Ajustes.mio["vuela"]]
	return d

static func en_la_tierra() -> bool:
	return cual() == 0 and not propio()

## Un texto que nombra el planeta de salida: `suyo`, para la Tierra, o `otro`,
## con un hueco para el nombre de los demás.
static func texto(suyo: String, otro: String) -> String:
	return Idioma.t(suyo) if en_la_tierra() else Idioma.t(otro).replace("%s", str(datos()["nombre"]))

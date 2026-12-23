class_name Hallazgo
extends RefCounted
## Cosas raras que a veces flotan cerca del camino. No chocan ni puntúan: pasar
## cerca las apunta en el cuaderno (Records), y ya está. Hay una por vuelo como
## mucho. Sale de la semilla del sorteo con su propia tirada, para no cambiar
## la de Nivel. Las pinta hallazgo_dibujo.gd.

const LISTA: Array[Dictionary] = [
	{"clave": "nave", "nombre": "NAVE ABANDONADA", "texto": "la cena sigue en la mesa"},
	{"clave": "sonda", "nombre": "SONDA ANTIGUA", "texto": "aún manda saludos a casa"},
	{"clave": "ballena", "nombre": "BALLENA DE POLVO", "texto": "canta tan grave que nadie la oye"},
	{"clave": "tetera", "nombre": "LA TETERA", "texto": "había quien decía que no existía"},
	{"clave": "medusas", "nombre": "MEDUSAS DE LUZ", "texto": "siguen a las naves por curiosidad"},
	{"clave": "botella", "nombre": "MENSAJE EN UNA BOTELLA", "texto": "dice: ¿hay alguien ahí?"},
	{"clave": "faro", "nombre": "EL FARO", "texto": "nadie recuerda quién lo encendió"},
	{"clave": "puerta", "nombre": "LA PUERTA", "texto": "está cerrada. Por este lado"},
]
const ACERCA := 430.0        # m a los que cuenta como visto
const SALE := 0.5            # en qué parte de los vuelos hay algo
const SALE_YA := 0.25        # y con el cuaderno completo

var clave := ""
var fase := 0.0
var visto := false           # ya se ha pasado cerca en este vuelo
var _pos := Vector2.ZERO
var _vel := Vector2.ZERO

func centro(t: float) -> Vector2:
	return _pos + _vel * t

static func cuantos() -> int:
	var n := 0
	for h in LISTA:
		n += int(Records.hallazgo(h["clave"]))
	return n

static func nombre(cual: String) -> String:
	for h in LISTA:
		if h["clave"] == cual:
			return Idioma.t(h["nombre"])
	return ""

## El de este vuelo, o nada. `siempre` = que salga seguro.
static func sortear(semilla: int, siempre := false) -> Hallazgo:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash([semilla, "hallazgo"])
	var faltan := LISTA.filter(func(h: Dictionary) -> bool: return not Records.hallazgo(h["clave"]))
	if rnd.randf() > (SALE if not faltan.is_empty() else SALE_YA) and not siempre:
		return null
	# casi siempre, algo que aún no se ha visto
	var de: Array = faltan if not faltan.is_empty() and rnd.randf() < 0.8 else LISTA
	var h := Hallazgo.new()
	h.clave = de[rnd.randi() % de.size()]["clave"]
	h.fase = rnd.randf() * TAU
	h._vel = Vector2.from_angle(rnd.randf() * TAU) * 6.0
	var sale := Vector2(0, -FisicaCohete.R_JUEGO_T) if Viaje.salida.is_empty() else Viaje.origen.centro(0.0)
	var meta := Nivel.destino()
	for intento in 60:
		var va := meta.centro(0.0) - sale
		var p := sale + va * rnd.randf_range(0.30, 0.62)
		p += va.normalized().orthogonal() * rnd.randf_range(450.0, 1300.0) * (1.0 if rnd.randf() < 0.5 else -1.0)
		if p.length() < FisicaCohete.R_JUEGO_T + 4000.0:
			continue
		var libre := true
		for a in Nivel.astros.slice(1):
			libre = libre and a.centro(0.0).distance_to(p) > a.campo + 300.0
		if libre:
			h._pos = p
			return h
	return null

## ¿Se acaba de pasar cerca?
func mirar(f: FisicaCohete) -> bool:
	if visto or f.en_plataforma or centro(f.t).distance_to(f.pos) > ACERCA:
		return false
	visto = true
	return true

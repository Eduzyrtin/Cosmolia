class_name Reto
extends RefCounted
## El reto del día: un destino, una misión y una condición que salen de la
## fecha, con el mismo sitio, zonas y obstáculos en todos los aparatos. Se
## juega siempre en dificultad normal y aunque el destino esté cerrado.

const CONDICIONES: Array[Dictionary] = [
	{"clave": "", "nombre": "SIN CONDICIONES", "texto": "como un viaje cualquiera"},
	{"clave": "deposito", "nombre": "DEPÓSITO CORTO", "texto": "solo se llena al 85 %"},
	{"clave": "pistas", "nombre": "A OJO", "texto": "sin línea ni avisos"},
	{"clave": "inverso", "nombre": "SIN MARCHA ATRÁS", "texto": "el empuje inverso no funciona"},
	{"clave": "lluvia", "nombre": "LLUVIA DE ROCAS", "texto": "40 asteroides más por el camino"},
]
const MESES: Array[String] = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio",
	"agosto", "septiembre", "octubre", "noviembre", "diciembre"]
const DEPOSITO := 0.85
const LLUVIA := 40

static var actual := {}      # el que se está jugando, o vacío
static var _destino_suyo := 0

## Días desde 1970 de una fecha; sin fecha, la de hoy en este aparato.
static func dia(fecha := {}) -> int:
	var f: Dictionary = Time.get_date_dict_from_system() if fecha.is_empty() else fecha
	return int(Time.get_unix_time_from_datetime_dict({"year": f["year"], "month": f["month"],
		"day": f["day"], "hour": 12, "minute": 0, "second": 0}) / 86400)

static func de(cual: int) -> Dictionary:
	var rnd := RandomNumberGenerator.new()
	# salen todos, barajados, antes de repetir ninguno
	var orden := Nivel.del_mapa()
	var total := orden.size()
	rnd.seed = 5000 + cual / total
	for i in range(total - 1, 0, -1):
		var j := rnd.randi_range(0, i)
		var x: int = orden[i]
		orden[i] = orden[j]
		orden[j] = x
	rnd.seed = 77000 + cual
	var destino: int = orden[cual % total]
	var encargos: Array = Nivel.LISTA[destino]["encargos"]
	var encargo: String = encargos[rnd.randi() % encargos.size()]
	var condicion := rnd.randi() % CONDICIONES.size()
	if encargo == Encargo.SATELITE and CONDICIONES[condicion]["clave"] == "deposito":
		condicion = 0  # ponerse en órbita ya gasta casi todo
	return {"dia": cual, "destino": destino, "encargo": encargo, "condicion": condicion, "semilla": 990000 + cual}

static func clave(cual: int) -> String:
	return "RETO %s" % Time.get_date_string_from_unix_time(cual * 86400)

static func fecha(cual: int) -> String:
	var f := Time.get_date_dict_from_unix_time(cual * 86400)
	return Idioma.t("{dia} de {mes}").format({"dia": f["day"], "mes": Idioma.t(MESES[int(f["month"]) - 1])})

static func tiene(que: String) -> bool:
	return not actual.is_empty() and CONDICIONES[actual["condicion"]]["clave"] == que

static func empezar() -> void:
	acabar()
	actual = de(dia())
	_destino_suyo = Nivel.n
	Nivel.n = actual["destino"]
	Ajustes.prestar(false, Ajustes.NINGUNA if tiene("pistas") else -1)

## Al volver al menú: cada cosa a como la tenía el jugador.
static func acabar() -> void:
	if actual.is_empty():
		return
	actual = {}
	Nivel.n = _destino_suyo
	Ajustes.devolver()

static func reto_hoy() -> bool:
	return Records.reto_hecho(dia())

## Días seguidos con el reto cumplido, hasta hoy o hasta ayer.
static func racha() -> int:
	var d := dia()
	if not Records.reto_hecho(d):
		d -= 1
	var n := 0
	while Records.reto_hecho(d - n):
		n += 1
	return n

## Para presumir: texto que se copia y se pega donde se quiera.
static func resultado(f: FisicaCohete) -> String:
	return "%s\n%s · %s · %s\n%s %s" % [Idioma.t("COSMOLIA · reto del %s") % fecha(actual["dia"]),
		Nivel.nombre(actual["destino"]).capitalize(), Encargo.nombre(actual["encargo"]).to_lower(),
		Idioma.t(CONDICIONES[actual["condicion"]]["nombre"]).to_lower(), "★".repeat(f.nota) + "☆".repeat(3 - f.nota),
		Idioma.t("%d puntos en %d s") % [f.puntos, roundi(f.t)]]

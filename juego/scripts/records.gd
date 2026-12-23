class_name Records
extends RefCounted
## La mejor partida de cada destino, aparte para fácil y normal: puntos,
## estrellas y el alunizaje más rápido. Cada dato es el mejor por su cuenta.
## También, qué misiones y qué retos del día se han cumplido, los logros, con
## qué naves se ha llegado, el viaje más largo, el cuaderno de hallazgos, y las
## banderas y lo demás que queda en cada mundo.

const VETERANO := 1000  # llegadas
static var fichero := "user://records.cfg"  # las pruebas usan otro

static var _c: ConfigFile
static var _leido := ""

static func _abrir() -> ConfigFile:
	if _c == null or _leido != fichero:
		_leido = fichero
		_c = ConfigFile.new()
		_c.load(fichero)
	return _c

## Con qué nombre se guarda lo de un destino en la dificultad de ahora.
static func clave(destino: String) -> String:
	return "%s %s" % [destino, "fácil" if Ajustes.facil else "normal"]

## {puntos, estrellas, segundos}, o vacío si no se ha ganado nunca.
static func de(destino: String) -> Dictionary:
	var s := clave(destino)
	if not _abrir().has_section(s):
		return {}
	return {"puntos": int(_c.get_value(s, "puntos", 0)), "estrellas": int(_c.get_value(s, "estrellas", 0)),
		"segundos": float(_c.get_value(s, "segundos", 0.0))}

## Apunta una partida ganada. Devuelve si mejora los puntos.
static func apuntar(destino: String, puntos: int, estrellas: int, segundos: float) -> bool:
	var antes := de(destino)
	var s := clave(destino)
	var mejor: bool = antes.is_empty() or puntos > antes["puntos"]
	_c.set_value(s, "puntos", puntos if mejor else antes["puntos"])
	_c.set_value(s, "estrellas", estrellas if antes.is_empty() else maxi(estrellas, antes["estrellas"]))
	_c.set_value(s, "segundos", segundos if antes.is_empty() else minf(segundos, antes["segundos"]))
	_c.save(fichero)
	return mejor

## Las estrellas de un destino, en la dificultad en que se tengan más.
static func estrellas(destino: String) -> int:
	return maxi(int(_abrir().get_value(destino + " fácil", "estrellas", 0)),
		int(_abrir().get_value(destino + " normal", "estrellas", 0)))

static func encargo_hecho(destino: String, que: String) -> bool:
	return bool(_abrir().get_value("MISIONES", "%s %s" % [destino, que], false))

static func apuntar_encargo(destino: String, que: String) -> void:
	_abrir().set_value("MISIONES", "%s %s" % [destino, que], true)
	_c.save(fichero)

static func reto_hecho(dia: int) -> bool:
	return bool(_abrir().get_value("RETOS", str(dia), false))

static func retos_hechos() -> int:
	return _abrir().get_section_keys("RETOS").size() if _abrir().has_section("RETOS") else 0

static func apuntar_reto(dia: int) -> void:
	_abrir().set_value("RETOS", str(dia), true)
	_c.save(fichero)

## {mundos, puntos} del mejor viaje largo en la dificultad de ahora, o vacío.
static func viaje() -> Dictionary:
	var s := clave(Viaje.CLAVE)
	if not _abrir().has_section(s):
		return {}
	return {"mundos": int(_c.get_value(s, "mundos", 0)), "puntos": int(_c.get_value(s, "puntos", 0))}

## Manda lo lejos que se llega; a igualdad, los puntos.
static func apuntar_viaje(mundos: int, puntos: int) -> bool:
	var antes := viaje()
	if not antes.is_empty() and (mundos < antes["mundos"] or (mundos == antes["mundos"] and puntos <= antes["puntos"])):
		return false
	_c.set_value(clave(Viaje.CLAVE), "mundos", mundos)
	_c.set_value(clave(Viaje.CLAVE), "puntos", puntos)
	_c.save(fichero)
	return true

static func logro(cual: String) -> bool:
	return bool(_abrir().get_value("LOGROS", cual, false))

static func apuntar_logro(cual: String) -> void:
	_abrir().set_value("LOGROS", cual, true)
	_c.save(fichero)

## Apunta que se ha llegado con una nave y dice con cuántas distintas se lleva.
static func apuntar_nave(cual: String) -> int:
	if not bool(_abrir().get_value("NAVES", cual, false)):
		_c.set_value("NAVES", cual, true)
		_c.save(fichero)
	return _c.get_section_keys("NAVES").size()

static func hallazgo(cual: String) -> bool:
	return bool(_abrir().get_value("CUADERNO", cual, false))

## Devuelve si es la primera vez.
static func apuntar_hallazgo(cual: String) -> bool:
	if hallazgo(cual):
		return false
	_c.set_value("CUADERNO", cual, true)
	_c.save(fichero)
	return true

## Las que se han clavado en un mundo: [[desvío (rad), dibujo, color]…].
static func banderas(mundo: String) -> Array:
	return _abrir().get_value("BANDERAS", mundo, [])

static func apuntar_banderas(mundo: String, lista: Array) -> void:
	_abrir().set_value("BANDERAS", mundo, lista)
	_c.save(fichero)

## Lo demás que ha ido quedando en un mundo (Recuerdos).
static func recuerdos(mundo: String) -> Array:
	return _abrir().get_value("RECUERDOS", mundo, [])

static func apuntar_recuerdos(mundo: String, lista: Array) -> void:
	_abrir().set_value("RECUERDOS", mundo, lista)
	_c.save(fichero)

## Los mundos en los que se ha posado de noche.
static func noche(destino: String) -> bool:
	return bool(_abrir().get_value("NOCHES", destino, false))

static func apuntar_noche(destino: String) -> void:
	_abrir().set_value("NOCHES", destino, true)
	_c.save(fichero)

## Las veces que se ha llegado a algún sitio, para ir enseñando el menú poco a
## poco (Progreso.se_ve). Quien ya jugaba antes de que se contaran lo ve todo.
static func llegadas() -> int:
	return int(_abrir().get_value("MENÚ", "llegadas", VETERANO if Progreso.estrellas() > 0 else 0))

static func apuntar_llegada() -> int:
	var n := mini(llegadas() + 1, VETERANO)
	_c.set_value("MENÚ", "llegadas", n)
	_c.save(fichero)
	return n

## Lo del menú en lo que ya se ha entrado alguna vez.
static func visto(que: String) -> bool:
	return bool(_abrir().get_value("MENÚ", que, false))

static func apuntar_visto(que: String) -> void:
	if not visto(que):
		_c.set_value("MENÚ", que, true)
		_c.save(fichero)

## Cuántas frases de las historias se habían leído ya en el cuaderno.
static func leidas() -> int:
	return int(_abrir().get_value("MENÚ", "leidas", 0))

static func apuntar_leidas(n: int) -> void:
	if n != leidas():
		_c.set_value("MENÚ", "leidas", n)
		_c.save(fichero)

## Cuántas clases de misión distintas se han cumplido alguna vez.
static func clases_de_encargo() -> int:
	var clases := {}
	if _abrir().has_section("MISIONES"):
		for k in _c.get_section_keys("MISIONES"):
			clases[k.get_slice(" ", k.get_slice_count(" ") - 1)] = true
	return clases.size()

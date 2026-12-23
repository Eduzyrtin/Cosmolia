class_name Diario
extends RefCounted
## El diario de vuelo: qué pasó en los últimos vuelos (a dónde, cuánto duró y
## cómo acabó), para saber dónde cuesta demasiado y dónde demasiado poco. Se
## queda en el aparato: solo sale si quien juega lo copia y lo manda. No lleva
## nombres ni nada que diga de quién es.
##
## El informe que se copia es para quien hace el juego, y va siempre en español.

const TOPE := 200          # vuelos que se guardan; los más viejos se olvidan
const MINIMO := 3.0        # s de vuelo: con menos, dejarlo no cuenta

static var fichero := "user://diario.dat"  # las pruebas usan otro

static var _v: Array = []
static var _leido := ""

static func vuelos() -> Array:
	if _leido != fichero:
		_leido = fichero
		_v = []
		var c := FileAccess.open(fichero, FileAccess.READ) if FileAccess.file_exists(fichero) else null
		var x: Variant = c.get_var() if c != null else null
		if x is Array:
			_v = x.filter(func(d: Variant) -> bool: return d is Dictionary and d.has_all(["mundo", "modo", "fin", "t"]))
	return _v

static func apuntar(vuelo: Dictionary) -> void:
	vuelos().append(vuelo)
	while _v.size() > TOPE:
		_v.pop_front()
	var c := FileAccess.open(fichero, FileAccess.WRITE)
	if c != null:
		c.store_var(_v)

static func borrar() -> void:
	_v = []
	_leido = fichero
	if FileAccess.file_exists(fichero):
		DirAccess.remove_absolute(fichero)

## Un vuelo que acaba. `fin` vacío = se dejó a medias.
static func de(f: FisicaCohete, modo: String, pistas: int) -> Dictionary:
	return {"dia": Time.get_date_string_from_system(), "mundo": Nivel.n, "modo": modo, "facil": Ajustes.facil, "pistas": pistas,
		"nave": Ajustes.nave, "mision": f.encargo.tipo if f.encargo != null else "", "cumplida": f.encargo != null and f.encargo.estado == Encargo.CUMPLIDO,
		"fin": f.fin if f.fin != "" else "dejado", "por": f.motivo_fin if f.fin != "aterrizado" else "", "vuelta": f.vuelta,
		"t": snappedf(f.t, 0.1), "golpe": roundi(f.golpe), "queda": floori(100.0 * f.combustible / FisicaCohete.M_COMB_INI),
		"alto": roundi(f.altura()), "junto": f.astro().nombre, "nota": f.nota}

static func modo() -> String:
	if Tutorial.activo:
		return "prácticas"
	if Viaje.activo:
		return "viaje largo %d" % (Viaje.etapa + 1)
	if not Reto.actual.is_empty():
		return "reto"
	if not Postal.actual.is_empty():
		return "postal"
	return "paseo" if Ajustes.paseando() else ("noche" if Nivel.de_noche() else "")

## Cuántos acabaron de cada manera.
static func cuenta(lista := vuelos()) -> Dictionary:
	var c := {"aterrizado": 0, "chocado": 0, "perdido": 0, "tragado": 0, "dejado": 0}
	for v: Dictionary in lista:
		c[v["fin"]] = c.get(v["fin"], 0) + 1
	return c

## Los de un mundo, sin las prácticas, el viaje largo ni los paseos.
static func en(mundo: int) -> Array:
	return vuelos().filter(func(v: Dictionary) -> bool:
		return v["mundo"] == mundo and not v.get("vuelta", false) and (v["modo"] in ["", "reto", "postal", "noche"]))

## Cuántos vuelos seguidos, hasta el último, han acabado mal en un mundo. Los que
## se dejan a medias ni suman ni restan.
static func seguidos(mundo: int) -> int:
	var n := 0
	var suyos := en(mundo)
	for i in range(suyos.size() - 1, -1, -1):
		match suyos[i]["fin"]:
			"aterrizado": break
			"dejado": pass
			_: n += 1
	return n

static func informe() -> String:
	var l := PackedStringArray()
	var todos := vuelos()
	var vp := DisplayServer.window_get_size()
	l.append("COSMOLIA · diario de %d vuelos · hasta el %s" % [todos.size(), Time.get_date_string_from_system()])
	l.append("%s, pantalla %dx%d, %s · %s" % [OS.get_name(), vp.x, vp.y, "táctil" if DisplayServer.is_touchscreen_available() else "teclado", Fluidez.resumen()])
	l.append("estrellas %d · dificultad %s · pistas %s · nave %s" % [Progreso.estrellas(), "fácil" if Ajustes.facil else "normal",
		Ajustes.PISTAS[Ajustes.pistas].to_lower(), str(Naves.LISTA[Ajustes.nave]["nombre"]).to_lower()])
	for i in Nivel.LISTA.size():
		var suyos := en(i)
		if suyos.is_empty():
			continue
		var c := cuenta(suyos)
		var linea := "%s: %d vuelos, llega %d, choca %d" % [Nivel.LISTA[i]["nombre"], suyos.size(), c["aterrizado"], c["chocado"]]
		for que: Array in [["perdido", "a la deriva"], ["tragado", "tragado"], ["dejado", "a medias"]]:
			if c[que[0]] > 0:
				linea += ", %s %d" % [que[1], c[que[0]]]
		var bien := suyos.filter(func(v: Dictionary) -> bool: return v["fin"] == "aterrizado")
		if not bien.is_empty():
			linea += " · al llegar: %d s, toca a %d m/s, queda %d %%, %s estrellas" % [roundi(_medio(bien, "t")), roundi(_medio(bien, "golpe")),
				roundi(_medio(bien, "queda")), String.num(_medio(bien, "nota"), 1)]
		var antes := 0
		while antes < suyos.size() and suyos[antes]["fin"] != "aterrizado":
			antes += 1
		linea += " · primera llegada: %s" % ("al intento %d" % (antes + 1) if antes < suyos.size() else "aún no")
		l.append(linea)
	for m: String in ["prácticas", "viaje largo", "paseo"]:
		var suyos := todos.filter(func(v: Dictionary) -> bool: return str(v["modo"]).begins_with(m))
		if not suyos.is_empty():
			var c := cuenta(suyos)
			l.append("%s: %d vuelos, llega %d, choca %d, a medias %d" % [m, suyos.size(), c["aterrizado"], c["chocado"], c["dejado"]])
	l.append("últimos, del más nuevo al más viejo:")
	for i in mini(todos.size(), 40):
		var v: Dictionary = todos[-1 - i]
		l.append(_renglon(v))
	return "\n".join(l)

static func _renglon(v: Dictionary) -> String:
	var t := PackedStringArray([str(v.get("dia", "")).right(5), Nivel.LISTA[clampi(v["mundo"], 0, Nivel.LISTA.size() - 1)]["nombre"]])
	if v["modo"] != "":
		t.append(v["modo"])
	t.append("%s%s" % ["fácil" if v.get("facil", false) else "normal", "/%d" % v.get("pistas", 1)])
	if v.get("mision", "") != "":
		t.append("%s%s" % [v["mision"], " ✓" if v.get("cumplida", false) else ""])
	if v.get("vuelta", false):
		t.append("vuelta")
	t.append("%s a los %d s" % [v["fin"], roundi(v["t"])])
	if v["fin"] == "aterrizado":
		t.append("toca a %d, queda %d %%, %d★" % [v.get("golpe", 0), v.get("queda", 0), v.get("nota", 0)])
	else:
		t.append("a %d m de %s, queda %d %%" % [v.get("alto", 0), v.get("junto", ""), v.get("queda", 0)])
		if v.get("por", "") != "":
			t.append(str(v["por"]).replace("\n", " "))
	return " · ".join(t)

static func _medio(lista: Array, que: String) -> float:
	var s := 0.0
	for v: Dictionary in lista:
		s += float(v.get(que, 0))
	return s / maxf(lista.size(), 1.0)

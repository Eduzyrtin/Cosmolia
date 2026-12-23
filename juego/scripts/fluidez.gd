class_name Fluidez
extends RefCounted
## Mide cómo va el juego y, si el aparato no puede con todo, quita adornos:
## primero el grano de película y parte del polvo de estrellas, luego más
## estrellas y la viñeta, y al final casi todo lo que solo adorna. No pregunta
## nada ni toca nada que haga falta para volar.
##
## Se mira por tandas de fotogramas. Dos tandas malas seguidas bajan un escalón;
## si ni en el último se nota nada, es que el freno es otro (el ahorro de
## batería, por ejemplo): se devuelve todo y no se insiste. En una partida nunca
## se vuelve a subir, para no andar a tirones; otro día se prueba con uno más.

const TANDA := 120         # fotogramas
const ESPERA := 2.5        # s al cambiar de pantalla sin mirar: se está cargando
const HOLGURA := 1.25      # veces lo que debe durar un fotograma
const MEJORA := 0.90       # y lo que tiene que bajar para que sirva de algo
const ESCALONES := 3
const SIN_INSISTIR := 7.0 * 86400.0  # s sin volver a probar si quitar cosas no sirvió

## Lo que queda de cada cosa en cada escalón.
const ESTRELLAS: Array[float] = [1.0, 0.55, 0.30, 0.15]
const MOTAS: Array[float] = [1.0, 0.7, 0.4, 0.2]

static var fichero := "user://fluidez.cfg"
static var fija := -1      # las pruebas y las capturas ponen aquí un escalón
static var nivel := 0
static var cambios := 0    # sube con cada cambio: quien dibuja mira si es otro
static var _leido := false
static var _ant := 0
static var _cuadro := -1
static var _calla := 0.0   # s que faltan para mirar otra vez
static var _tanda := PackedFloat32Array()
static var _malas := 0
static var _antes := 0.0   # lo que tardaba con todo puesto
static var _dejado := false
static var _inutil := 0.0  # cuándo se vio que no servía
static var _ultima := 0.0  # s por fotograma en la última tanda

static func cargar() -> void:
	_leido = true
	var c := ConfigFile.new()
	if c.load(fichero) == OK:
		nivel = clampi(int(c.get_value("fluidez", "nivel", 0)), 0, ESCALONES)
		if nivel > 0 and str(c.get_value("fluidez", "dia", "")) != Time.get_date_string_from_system():
			nivel -= 1
			_guardar()
		_inutil = float(c.get_value("fluidez", "inutil", 0.0))
		_dejado = Time.get_unix_time_from_system() - _inutil < SIN_INSISTIR

static func _guardar() -> void:
	var c := ConfigFile.new()
	c.set_value("fluidez", "nivel", nivel)
	c.set_value("fluidez", "dia", Time.get_date_string_from_system())
	c.set_value("fluidez", "inutil", _inutil)
	c.save(fichero)

static func escalon() -> int:
	if fija >= 0:
		return fija
	if not _leido:
		cargar()
	return nivel

static func estrellas() -> float:
	return ESTRELLAS[escalon()]

static func motas() -> float:
	return MOTAS[escalon()]

static func grano() -> bool:
	return escalon() < 1

static func vineta() -> bool:
	return escalon() < 2

## Se llama al montar una pantalla: los primeros fotogramas no cuentan.
static func empezar() -> void:
	_calla = ESPERA
	_ant = 0
	_tanda.clear()
	_malas = 0

## Lo que dura un fotograma cuando va bien. A más de 60 por segundo, con 60 basta.
static func debe() -> float:
	var hz := DisplayServer.screen_get_refresh_rate()
	return 1.0 / (clampf(hz, 30.0, 60.0) if hz > 0.0 else 60.0)

## Una vez por fotograma, con el reloj de verdad.
static func mirar() -> void:
	if fija >= 0 or _dejado or DisplayServer.get_name() == "headless":
		return
	if _cuadro == Engine.get_process_frames():
		return  # con dos mundos en pantalla, una sola vez
	_cuadro = Engine.get_process_frames()
	var ahora := Time.get_ticks_usec()
	var dt := (ahora - _ant) * 0.000001
	var primero := _ant == 0
	_ant = ahora
	if primero:
		return
	if dt > 0.5 or not DisplayServer.window_is_focused():  # estaba tapado o en pausa
		_tanda.clear()
		return
	contar(dt, debe())

## La cuenta, sin relojes, para poder probarla.
static func contar(dt: float, meta: float) -> void:
	if _dejado:
		return
	if _calla > 0.0:
		_calla -= dt
		return
	_tanda.append(dt)
	if _tanda.size() < TANDA:
		return
	# sin la décima parte peor: un tirón suelto no es ir mal
	_tanda.sort()
	var suma := 0.0
	var n := TANDA * 9 / 10
	for i in n:
		suma += _tanda[i]
	_ultima = suma / n
	_tanda.clear()
	if _ultima <= meta * HOLGURA:
		_malas = 0
		return
	_malas += 1
	if _malas < 2:
		return
	_malas = 0
	if _antes == 0.0:
		_antes = _ultima
	if escalon() < ESCALONES:
		_poner(nivel + 1)
	elif _ultima > _antes * MEJORA:
		_dejado = true
		_inutil = Time.get_unix_time_from_system()
		_poner(0)

static func _poner(cual: int) -> void:
	nivel = cual
	cambios += 1
	_calla = 0.5
	_guardar()

static func resumen() -> String:
	return "adornos %d de %d%s%s" % [ESCALONES - escalon(), ESCALONES, "" if _ultima == 0.0 else ", %d fotogramas por segundo" % roundi(1.0 / _ultima),
		" (quitar adornos no ayuda)" if _dejado else ""]

## Para las pruebas: como recién instalado.
static func olvidar() -> void:
	nivel = 0
	_leido = true
	_dejado = false
	_inutil = 0.0
	_antes = 0.0
	_ultima = 0.0
	_calla = 0.0
	_malas = 0
	_tanda.clear()

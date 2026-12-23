class_name Mando
extends RefCounted
## Los mandos de consola: qué se está pulsando en cada uno, cómo se llaman sus
## botones y su vibración. Entrada los suma al teclado y a los dedos; en el juego
## para dos, cada uno mira el suyo.
##
## Empujar es el gatillo derecho (o el botón de abajo); frenar, el izquierdo (o
## el de la izquierda); girar, la palanca o la cruceta; el avance rápido, el botón
## de encima del gatillo derecho, y la pausa, Start. En los menús valen los de
## siempre en Godot: cruceta o palanca, el botón de abajo y el de la derecha.

const MUERTA := 0.35        # lo que se mueve la palanca sin que cuente
const GATILLO := 0.30

static var usando := false  # lo último que se ha tocado es un mando
static var cual := 0        # y cuál
static var _vistos: Array[int] = []
static var _fuerte := 0     # hasta cuándo dura la última sacudida (ms)

static func todos() -> Array[int]:
	var l := Input.get_connected_joypads()
	for d in _vistos:
		if not d in l:
			l.append(d)
	return l

## Llega algo de un mando.
static func tocar(d: int) -> void:
	usando = true
	cual = d
	if not d in _vistos:
		_vistos.append(d)

static func quitar(d: int) -> void:
	_vistos.erase(d)
	if d == cual:
		usando = false

static func empuja(d: int) -> bool:
	return Input.get_joy_axis(d, JOY_AXIS_TRIGGER_RIGHT) > GATILLO or Input.is_joy_button_pressed(d, JOY_BUTTON_A)

static func frena(d: int) -> bool:
	return Input.get_joy_axis(d, JOY_AXIS_TRIGGER_LEFT) > GATILLO or Input.is_joy_button_pressed(d, JOY_BUTTON_X)

## -1, 0 o 1.
static func gira(d: int) -> float:
	var x := Input.get_joy_axis(d, JOY_AXIS_LEFT_X)
	var a := int(x > MUERTA or Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_RIGHT))
	return a - int(x < -MUERTA or Input.is_joy_button_pressed(d, JOY_BUTTON_DPAD_LEFT))

## Cómo se llama un botón en ese mando: "empuja", "frena" o "avanza".
static func boton(que: String, nombre := "") -> String:
	if nombre == "" and usando:
		nombre = Input.get_joy_name(cual)
	nombre = nombre.to_lower()
	var fila := {"empuja": "RT", "frena": "LT", "avanza": "RB"}
	for s: String in ["playstation", "ps3", "ps4", "ps5", "dualshock", "dualsense", "sony"]:
		if nombre.contains(s):
			fila = {"empuja": "R2", "frena": "L2", "avanza": "R1"}
	for s: String in ["nintendo", "switch", "joy-con"]:
		if nombre.contains(s):
			fila = {"empuja": "ZR", "frena": "ZL", "avanza": "R"}
	return fila[que]

static func controles() -> String:
	return "%s: %s  ·  %s: %s\n%s  ·  %s: %s\n%s" % [boton("empuja"), Idioma.t("empuje"), boton("frena"), Idioma.t("empuje inverso"),
		Idioma.t("palanca o cruceta: girar"), boton("avanza"), Idioma.t("avance rápido"), Idioma.t("Start: pausa")]

## Una sacudida, de 0 a 1.
static func temblar(d: int, fuerza: float, ms: int) -> void:
	Input.start_joy_vibration(d, clampf(fuerza * 0.7, 0.0, 1.0), clampf(fuerza, 0.0, 1.0), ms * 0.001)
	_fuerte = Time.get_ticks_msec() + ms

## El motor encendido, muy flojo, mientras no haya nada más fuerte.
static func ronronear(d: int, si: bool) -> void:
	if si and Time.get_ticks_msec() > _fuerte:
		Input.start_joy_vibration(d, 0.16, 0.0, 0.12)

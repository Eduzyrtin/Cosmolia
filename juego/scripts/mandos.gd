class_name Mandos
extends CanvasLayer
## Mandos táctiles: girar a la izquierda, empujes a la derecha, por encima de
## la fila de combustible. Siguen cada dedo por separado: los botones de Godot
## solo atienden al primero, y aquí hay que empujar y girar a la vez. Se puede
## deslizar el dedo de un mando a otro. Para jugar con una mano (Ajustes.mano) van
## los cuatro juntos en cruz, y entre dos se pisan los dos.

const SIGNOS: Array[String] = ["◀", "▶", "▼", "▲"]
const RATON := -1  # «dedo» del ratón, para portátiles táctiles

var _lienzo: Control
var _centros := PackedVector2Array()
var _radio := 0.0
var _dedos := {}   # dedo -> mandos que pisa
var _pide: Array[int] = []   # los que el tutorial pide que se toquen: laten
var _latido := 0.0
var _abierto := true
var recibe := Callable()     # en el juego para dos, a quién se le cuenta qué se pisa

func _init() -> void:
	layer = Hud.CAPA
	_lienzo = Control.new()
	_lienzo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.draw.connect(_pintar)
	_lienzo.resized.connect(_colocar)
	add_child(_lienzo)

func _colocar() -> void:
	var vp := _lienzo.size
	var u := minf(vp.x, vp.y) / 720.0
	_radio = 59.0 * u
	var y := vp.y - 100.0 * u - _radio
	var x1 := 26.0 * u + _radio
	var x2 := x1 + 2.0 * _radio + 18.0 * u
	_centros = PackedVector2Array([Vector2(x1, y), Vector2(x2, y),
		Vector2(vp.x - x2, y), Vector2(vp.x - x1, y)])
	if Ajustes.mano > 0:
		_radio *= 0.94
		var paso := _radio * 1.22
		var c := Vector2(26.0 * u + paso + _radio, vp.y - 92.0 * u - paso - _radio)
		if Ajustes.mano == 1:
			c.x = vp.x - c.x
		_centros = PackedVector2Array([c - Vector2(paso, 0), c + Vector2(paso, 0), c + Vector2(0, paso), c - Vector2(0, paso)])
	_dedos.clear()
	_aplicar()

## Señala unos mandos, por su sitio en SIGNOS.
func senalar(cuales: Array[int]) -> void:
	if cuales != _pide:
		_pide = cuales
		_lienzo.queue_redraw()

## Con un menú delante no se ven ni se tocan: caerían debajo de sus opciones.
func mostrar(si: bool) -> void:
	_abierto = si
	visible = si and not Mando.usando
	_dedos.clear()
	_aplicar()

func _process(dt: float) -> void:
	if visible == Mando.usando and _abierto and not recibe.is_valid():
		visible = not Mando.usando  # con un mando de consola estorban
		_dedos.clear()
		_aplicar()
	if not _pide.is_empty():
		_latido = fmod(_latido + dt * 7.0, TAU)
		_lienzo.queue_redraw()

func centro(mando: int) -> Vector2:
	return _centros[mando]

func _input(ev: InputEvent) -> void:
	if _abierto and ev is InputEventScreenTouch and Mando.usando:
		Mando.usando = false
		visible = true
	if not visible:
		return
	if ev is InputEventScreenTouch:
		_mover(ev.index, ev.position, ev.pressed)
	elif ev is InputEventScreenDrag:
		_mover(ev.index, ev.position, true)
	elif ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT \
			and ev.device != InputEvent.DEVICE_ID_EMULATION:
		_mover(RATON, ev.position, ev.pressed)

func _mover(dedo: int, p: Vector2, abajo: bool) -> void:
	_dedos.erase(dedo)
	if abajo:
		var pisa: Array[int] = []
		for i in _centros.size():
			if p.distance_to(_centros[i]) < _radio * 1.12 and (pisa.is_empty() or Ajustes.mano > 0):
				pisa.append(i)
		if 0 in pisa and 1 in pisa:  # en el mismo centro de la cruz
			pisa.clear()
		if not pisa.is_empty():
			_dedos[dedo] = pisa
	_aplicar()

func _pisados() -> Array[int]:
	var todos: Array[int] = []
	for p: Array[int] in _dedos.values():
		todos.append_array(p)
	return todos

func _aplicar() -> void:
	var pisados := _pisados()
	_lienzo.queue_redraw()
	if recibe.is_valid():
		recibe.call(pisados)
		return
	Entrada.set_izq(0 in pisados)
	Entrada.set_der(1 in pisados)
	Entrada.set_abajo(2 in pisados)
	Entrada.set_empuje(3 in pisados)

func _pintar() -> void:
	var pisados := _pisados()
	for i in _centros.size():
		var si := i in pisados
		var c := _centros[i]
		_lienzo.draw_circle(c, _radio, Color(UiEstilo.DATO, 0.26) if si else Color(UiEstilo.SOMBRA, 0.38), true, -1.0, true)
		_lienzo.draw_circle(c, _radio, Color(UiEstilo.DATO, 0.95 if si else 0.42), false, _radio * 0.035, true)
		if i in _pide and not si:
			var k := 0.5 + 0.5 * sin(_latido)
			_lienzo.draw_circle(c, _radio, Color(UiEstilo.DATO, 0.12 + 0.16 * k), true, -1.0, true)
			_lienzo.draw_circle(c, _radio * (1.06 + 0.08 * k), Color(UiEstilo.TEXTO, 0.55 + 0.45 * k), false, _radio * 0.06, true)
		var fu := UiEstilo.fuente(400)
		var px := int(_radio * 0.72)
		var tam := fu.get_string_size(SIGNOS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px)
		_lienzo.draw_string(fu, c + Vector2(-tam.x * 0.5, (fu.get_ascent(px) - fu.get_descent(px)) * 0.5),
			SIGNOS[i], HORIZONTAL_ALIGNMENT_LEFT, -1, px, UiEstilo.TEXTO if si else UiEstilo.DATO)

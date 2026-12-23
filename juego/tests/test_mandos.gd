extends SceneTree
## Mandos táctiles con varios dedos: empujar y girar a la vez, soltar uno sin
## soltar el otro y deslizar de un mando a otro.
## Uso: godot --headless --path . --script tests/test_mandos.gd

var _fallos := 0
var _m: Node
var _e: Node

func _initialize() -> void:
	TranslationServer.set_locale("es")  # los textos se miran en español
	Idioma.aplicar()
	_probar()

func _check(cond: bool, nombre: String) -> void:
	print("OK   " if cond else "FALLO ", nombre)
	if not cond:
		_fallos += 1

func _dedo(i: int, mando: int, abajo: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = i
	ev.position = root.get_final_transform() * _m.centro(mando)
	ev.pressed = abajo
	Input.parse_input_event(ev)
	await process_frame
	await process_frame

## Los cuatro en cruz, para un solo pulgar.
func _una_mano() -> void:
	for mano: int in [1, 2]:
		Ajustes.mano = mano
		_m._colocar()
		await process_frame
		var vp: Vector2 = root.get_visible_rect().size
		var todos := true
		var separados := true
		for i in 4:
			var c: Vector2 = _m.centro(i)
			todos = todos and (c.x > vp.x * 0.5) == (mano == 1) and Rect2(Vector2.ZERO, vp).has_point(c)
			for j in i:
				separados = separados and c.distance_to(_m.centro(j)) > _m._radio * 1.5
		_check(todos and separados, "con una mano, los cuatro a la %s y sin pisarse" % ["derecha", "izquierda"][mano - 1])
		await _en(0, (_m.centro(3) + _m.centro(1)) * 0.5, true)
		_check(_e.empuje and _e.der and not _e.izq and not _e.abajo, "entre ▲ y ▶, los dos")
		await _en(0, Vector2.ZERO, false)
		await _dedo(0, 3, true)
		_check(_e.empuje and not _e.der and not _e.izq, "y en ▲, solo ▲")
		await _dedo(0, 3, false)
	Ajustes.mano = 0
	_m._colocar()

func _en(i: int, p: Vector2, abajo: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.index = i
	ev.position = root.get_final_transform() * p
	ev.pressed = abajo
	Input.parse_input_event(ev)
	await process_frame
	await process_frame

func _probar() -> void:
	await process_frame
	_e = root.get_node("Entrada")
	_m = load("res://scripts/mandos.gd").new()
	root.add_child(_m)
	await process_frame
	await _dedo(0, 3, true)
	_check(_e.empuje and not _e.izq and not _e.der, "un dedo en ▲ empuja")
	await _dedo(1, 1, true)
	_check(_e.empuje and _e.der, "con el segundo dedo en ▶ empuja y gira a la vez")
	var ev := InputEventScreenDrag.new()
	ev.index = 1
	ev.position = root.get_final_transform() * _m.centro(0)
	Input.parse_input_event(ev)
	await process_frame
	await process_frame
	_check(_e.empuje and _e.izq and not _e.der, "deslizar de ▶ a ◀ cambia el giro sin soltar el empuje")
	await _dedo(0, 3, false)
	_check(not _e.empuje and _e.izq, "soltar ▲ no suelta el giro")
	await _dedo(1, 0, false)
	_check(not _e.empuje and not _e.izq and not _e.der and not _e.abajo, "sin dedos, todo suelto")
	await _dedo(0, 3, true)
	_m.mostrar(false)
	await process_frame
	_check(not _e.empuje, "al abrir un menú se suelta lo pisado")
	await _dedo(0, 3, false)
	await _dedo(0, 3, true)
	_check(not _e.empuje, "y detrás de él los mandos no se tocan")
	await _dedo(0, 3, false)
	_m.mostrar(true)
	await _dedo(0, 3, true)
	_check(_e.empuje, "al cerrarlo vuelven")
	await _dedo(0, 3, false)
	await _una_mano()
	print("--- %s ---" % ("SIN FALLOS" if _fallos == 0 else "%d FALLOS" % _fallos))
	quit(1 if _fallos > 0 else 0)

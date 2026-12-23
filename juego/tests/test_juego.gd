extends SceneTree
## Prueba end-to-end headless: carga la misión, pulsa W con el teclado
## simulado y comprueba que el cohete despega y el HUD responde.
## Uso: godot --headless --path . --script tests/test_juego.gd

var _mision: Node
var _entrada: Node
var _t := 0.0
var _hecho := false
var _fin := false
var _pausa_etapa := 0  # 0 sin probar, 1 Esc pulsado, 2 reanudado
var _pausa_fallos := 0
var _pausa_t := 0.0

func _initialize() -> void:
	TranslationServer.set_locale("es")  # los textos se miran en español
	Idioma.aplicar()
	_mision = load("res://scenes/mision.tscn").instantiate()
	root.add_child(_mision)

func _tecla(codigo: int, pulsada: bool) -> void:
	var ev := InputEventKey.new()
	ev.physical_keycode = codigo
	ev.pressed = pulsada
	Input.parse_input_event(ev)

func _process(delta: float) -> bool:
	_t += delta
	# el autoload Entrada aparece en root después del _initialize del script
	# de entrada; se busca perezosamente hasta encontrarlo
	if _entrada == null:
		_entrada = root.get_node_or_null("/root/Entrada")
	if not _hecho and _t > 0.5 and _t < 3.0:
		_tecla(KEY_W, true)
	if not _hecho and _t > 3.0 and _t < 3.1:
		_tecla(KEY_W, false)
	if not _hecho and _t > 4.5:
		_hecho = true
		# simula pulsar los botones táctiles de Android (el bug eran:
		# el teclado los pisaba cada frame y en el móvil no valían)
		_entrada.set_izq(true)
		_entrada.set_empuje(true)
	if not _fin and _t > 4.8:
		_fin = true
		var f = _mision.get("_cohete").fisica
		# el autoload Entrada no es identificable en el script de entrada
		# (--script); se busca como nodo en tiempo de ejecución
		var ok_despegue: bool = f.h > 0.0
		var ok_vivo: bool = f.fin == ""
		var ok_tactil: bool = _entrada.izq and _entrada.empuje
		print("OK   " if ok_despegue else "FALLO ", "el cohete despega con W (h=%.1f m)" % f.h)
		print("OK   " if ok_vivo else "FALLO ", "la misión sigue en juego tras el despegue")
		print("OK   " if ok_tactil else "FALLO ", "el estado táctil sobrevive al frame (bug Android)")
		var fallos := 0 if (ok_despegue and ok_vivo and ok_tactil) else 1
		_pausa_etapa = 1
		_pausa_t = _t
		_pausa_fallos = fallos
		# pausa y reanudación con Esc: se comprueba en los frames
		# siguientes, cuando mision._process ya ha consumido el flanco
		_tecla(KEY_ESCAPE, true)
		_tecla(KEY_ESCAPE, false)
	if _pausa_etapa == 1 and _t > _pausa_t + 0.3:
		# la física debe estar detenida (el árbol pausado de verdad)
		var h_pausa: float = _mision.get("_cohete").fisica.h
		_pausa_etapa = 2
		_pausa_t = _t
		_pausa_fallos += 0 if paused else 1
		print("OK   " if paused else "FALLO ", "Esc pausa el árbol (h=%.1f m)" % h_pausa)
		_tecla(KEY_ESCAPE, true)
		_tecla(KEY_ESCAPE, false)
	elif _pausa_etapa == 2 and _t > _pausa_t + 0.3:
		_pausa_fallos += 0 if not paused else 1
		print("OK   " if not paused else "FALLO ", "Esc de nuevo reanuda")
		if _pausa_fallos == 0:
			print("SIN FALLOS (juego)")
		else:
			print("CON FALLOS (juego)")
		quit(_pausa_fallos)
	return false
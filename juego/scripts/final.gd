class_name Final
extends CanvasLayer
## El final del mapa: al posarse en el último mundo van saliendo los de
## antes, uno a uno, y las cuentas del viaje entero. Un toque lo adelanta todo;
## otro, o la opción, sigue hasta el resultado de siempre.

signal acabado

const VELO := 1.6          # s que tarda en oscurecerse
const PRIMERO := 3.4       # cuándo sale el primer mundo
const CADA := 0.42         # y cada cuánto los demás
const ULTIMO := PRIMERO + CADA * 10.0 + 0.5
const CUENTAS := ULTIMO + 1.8
const GRACIAS := CUENTAS + 2.0
const TODO := GRACIAS + 1.4
const NOTAS: Array[float] = [0.0, 2.0, 4.0, 7.0, 9.0, 12.0, 14.0, 16.0, 19.0, 21.0, 24.0]  # semitonos

var _t := 0.0
var _lienzo := Control.new()
var _sonados := 0
var _seguir: Button
var abajo := 0.0           # hasta dónde llega el texto (px)
var _aprieta := 1.0        # menos de 1 si no cabe todo encima de la opción
var _todos: bool = Progreso.mapa_entero()  # puede haber venido con todo abierto
var _mapa := Nivel.del_mapa()

func _init() -> void:
	layer = 6
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	_lienzo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lienzo.draw.connect(_pintar)
	_lienzo.gui_input.connect(func(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.pressed:
			adelantar())
	add_child(_lienzo)
	get_tree().root.size_changed.connect(_quitar_boton)

func _process(dt: float) -> void:
	_t += dt
	while _sonados < _mapa.size() + 1 and _t >= PRIMERO + CADA * _sonados + (0.5 if _sonados == _mapa.size() else 0.0):
		if _sonados < _mapa.size():
			Sonido.tocar("estrella", 0.5, pow(2.0, (NOTAS[_sonados] - 9.0) / 12.0))
		else:
			Sonido.tocar("estrella", 0.9, 2.0)
			Sonido.tocar("estrella", 0.7, 1.0)
		_sonados += 1
	if _t >= TODO and _seguir == null:
		_poner_boton()
	_lienzo.queue_redraw()

func _unhandled_input(e: InputEvent) -> void:
	if (e is InputEventKey or (e is InputEventJoypadButton and e.button_index != JOY_BUTTON_B)) and e.is_pressed() and not e.is_echo() and _seguir == null and _t > 0.8:
		get_viewport().set_input_as_handled()
		adelantar()

func adelantar() -> void:
	if _t < TODO:
		_sonados = _mapa.size() + 1
		_t = TODO
	else:
		cerrar()

func cerrar() -> void:
	if not is_queued_for_deletion():
		acabado.emit()
		queue_free()

func _poner_boton() -> void:
	var vp := _lienzo.get_viewport_rect().size
	var u := UiEstilo.escala(vp)
	_seguir = UiEstilo.opcion(Idioma.t("CONTINUAR"), 20.0 * u)
	_seguir.pressed.connect(Sonido.tocar.bind("toque"))
	_seguir.pressed.connect(cerrar)
	add_child(_seguir)
	_seguir.size = _seguir.get_combined_minimum_size()
	_seguir.position = Vector2((vp.x - _seguir.size.x) * 0.5, vp.y - _seguir.size.y - 26.0 * u)
	_seguir.grab_focus()

func _quitar_boton() -> void:
	_aprieta = 1.0
	if _seguir != null:
		_seguir.queue_free()
		_seguir = null

func _sale(cuando: float, dura := 0.9) -> float:
	return smoothstep(cuando, cuando + dura, _t)

## Un texto centrado, partido si no cabe. Devuelve dónde iría el siguiente.
func _texto(texto: String, y: float, tam: float, color: Color, a: float, peso := 300) -> float:
	var vp := _lienzo.size
	var fu := UiEstilo.fuente(peso)
	for linea in UiEstilo.partir(texto, tam, vp.x * 0.92).split("\n"):
		var ancho := fu.get_string_size(linea, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam)).x
		if a > 0.0:
			_lienzo.draw_string(fu, Vector2((vp.x - ancho) * 0.5, y), linea, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam), Color(color, color.a * a))
		y += tam * 1.5
	return y

func _pintar() -> void:
	var vp := _lienzo.size
	var libre := vp.y - 96.0 * UiEstilo.escala(vp)  # lo de abajo es de la opción
	var u := UiEstilo.escala(vp) * _aprieta
	var apaisado := vp.x > vp.y
	_lienzo.draw_rect(Rect2(Vector2.ZERO, vp), Color(UiEstilo.SOMBRA, 0.80 * _sale(0.2, VELO)))
	var y := _texto(Idioma.t("EL FINAL DEL MAPA"), vp.y * 0.15 * _aprieta, 40.0 * u, UiEstilo.TEXTO, _sale(1.0), 200)
	y = _texto(Idioma.t("Has pisado todos los mundos que tenían nombre.") if _todos else Idioma.t("Más allá de aquí no hay nada dibujado."), y - 6.0 * u, 17.0 * u, UiEstilo.DATO, _sale(2.0))
	# los del mapa, y debajo el último
	var columnas := _mapa.size() if apaisado else ceili(_mapa.size() / 2.0)
	var lado := minf(92.0 * u, vp.x * 0.94 / columnas * _aprieta)
	for i in _mapa.size():
		var a := _sale(PRIMERO + CADA * i, 0.35)
		if a <= 0.0:
			continue
		var p := Vector2(vp.x * 0.5 + (i % columnas - columnas * 0.5) * lado, y + lado * (i / columnas))
		var crece := lado * (0.6 + 0.4 * a)
		Discos.pintar(_lienzo, _mapa[i], crece, p + Vector2.ONE * (lado - crece) * 0.5)
	y += lado * ceilf(_mapa.size() / float(columnas)) + 8.0 * u
	var grande := minf(190.0 * u, vp.y * 0.24 * _aprieta)
	var k := _sale(ULTIMO, 1.2)
	if k > 0.0:
		var c := Vector2(vp.x * 0.5, y + grande * 0.5)
		for i in 12:  # rayos
			var v := Vector2.from_angle(TAU * i / 12.0 + _t * 0.06)
			_lienzo.draw_line(c + v * grande * 0.44, c + v * grande * (0.44 + 0.16 * k), Color(UiEstilo.DATO, 0.45 * k), 1.6 * u, true)
		Discos.pintar(_lienzo, Nivel.SECRETO, grande * (0.5 + 0.5 * k), c - Vector2.ONE * grande * (0.25 + 0.25 * k))
	y += grande + 40.0 * u
	y = _texto("  ·  ".join([Idioma.t("estrellas: %d") % Progreso.estrellas(), Idioma.t("logros: %d") % Logros.cuantos(),
		Idioma.t("cosas raras: %d") % Hallazgo.cuantos()]), y, 17.0 * u, UiEstilo.DATO, _sale(CUENTAS))
	abajo = _texto(Idioma.t("Gracias por volar. El cielo sigue ahí."), y + 8.0 * u, 21.0 * u, UiEstilo.TEXTO, _sale(GRACIAS))
	if abajo > libre and _aprieta > 0.5:  # se ve al empezar, cuando aún no hay nada pintado
		_aprieta *= maxf(libre / abajo, 0.8) - 0.01

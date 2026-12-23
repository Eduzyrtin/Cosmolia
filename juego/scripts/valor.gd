class_name Valor
extends Button
## Una opción que cambia algo: el rótulo pequeño y, debajo, lo que hay puesto.
## En una lista (`fila`), uno a cada lado del renglón. El texto llega entero,
## «SONIDO: SÍ», y se queda también como nombre para quien no la ve.

var dibujo := Callable()   # algo a la izquierda del valor: dibujo(boton, centro)
var aprieta := 1.0         # cuánto ha habido que encoger lo que no cabía
var _rotulo := ""
var _valor := ""
var _tam := 0.0
var _fila := false

func _init(entero: String, tam: float, ancho: float, fila := false) -> void:
	_tam = tam
	_fila = fila
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	custom_minimum_size = Vector2(ancho, tam * (2.1 if fila else 3.0))
	for estado: String in ["normal", "hover", "pressed", "focus"]:
		var raya := StyleBoxFlat.new()
		raya.bg_color = Color.TRANSPARENT
		raya.border_color = Color(UiEstilo.DATO, 0.8 if estado != "normal" else (0.16 if fila else 0.0))
		raya.border_width_bottom = maxi(1, int(tam * 0.06))
		add_theme_stylebox_override(estado, raya)
	for aviso: Signal in [mouse_entered, mouse_exited, focus_entered, focus_exited]:
		aviso.connect(queue_redraw)
	poner(entero)

func poner(entero: String) -> void:
	accessibility_name = entero
	var corte := entero.find(":")
	_rotulo = entero.left(corte).replace(" ", " ").strip_edges()
	_valor = entero.substr(corte + 1).replace(" ", " ").strip_edges()
	queue_redraw()

## Escribe en un renglón de `cabe` píxeles, más pequeño si no cabe.
func _escribe(texto: String, p: Vector2, cabe: float, tam: float, lado: float, color: Color, peso: int) -> void:
	var fu := UiEstilo.fuente(peso)
	var w := fu.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam)).x
	if w > cabe:
		tam *= cabe / w
		aprieta = minf(aprieta, cabe / w)
		w = fu.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam)).x
	draw_string(fu, p + Vector2((cabe - w) * lado, tam * 0.36), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, int(tam), color)

func _draw() -> void:
	aprieta = 1.0
	var mira := has_focus() or is_hovered()
	var fuerte := UiEstilo.TEXTO if mira else UiEstilo.DATO
	var borde := _tam * 0.35
	var ancho := size.x - borde * 2.0
	if _fila:
		# el rótulo coge lo que pida, y el valor lo que quede
		var pide := UiEstilo.fuente(400).get_string_size(_rotulo, HORIZONTAL_ALIGNMENT_LEFT, -1, int(_tam)).x
		var suyo := minf(pide, ancho * 0.72)
		_escribe(_rotulo, Vector2(borde, size.y * 0.5), suyo, _tam, 0.0, UiEstilo.TEXTO if mira else UiEstilo.TENUE, 400)
		_escribe(_valor, Vector2(borde + suyo + _tam, size.y * 0.5), ancho - suyo - _tam, _tam, 1.0, fuerte, 500)
		return
	_escribe(_rotulo, Vector2(borde, _tam * 0.80), ancho, _tam * 0.76, 0.5, UiEstilo.TENUE, 400)
	if not dibujo.is_valid():
		_escribe(_valor, Vector2(borde, _tam * 2.0), ancho, _tam, 0.5, fuerte, 500)
		return
	# el dibujo y el valor, juntos en el centro
	var hueco := _tam * 2.5
	var w := minf(UiEstilo.fuente(500).get_string_size(_valor, HORIZONTAL_ALIGNMENT_LEFT, -1, int(_tam)).x, ancho - hueco)
	var x := borde + (ancho - hueco - w) * 0.5
	dibujo.call(self, Vector2(x + _tam * 1.1, _tam * 2.0))
	_escribe(_valor, Vector2(x + hueco, _tam * 2.0), w, _tam, 0.0, fuerte, 500)

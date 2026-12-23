class_name Radar
extends Control
## Radar nuevo (estilo panel de misión): marco de cristal cuadrado con
## esquinas marcadas, anillo fino, marcas cardinales, aguja hacia la
## Luna y distancia real bajo el anillo. La lógica no cambia: la aguja
## apunta a donde SE VE la Luna en pantalla y la distancia es la real
## 2D (horizontal + vertical) desde la nave.

const ANILLO := UiEstilo.BORDE
const AGUJA := UiEstilo.TEXTO
const PUNTO := UiEstilo.ACENTO
const PUNTO_OK := UiEstilo.OK

var _angulo := 0.0   # aguja desde la vertical (+ = destino a la derecha)
var _dist_km := 0.0
var _dentro := false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aplicar_tamano()

func _aplicar_tamano() -> void:
	var u := UiEstilo.escala(get_viewport_rect().size)
	var lado: float = 168.0 * u
	offset_left = -lado * 0.5
	offset_right = lado * 0.5
	offset_top = 16.0 * u
	offset_bottom = offset_top + lado
	queue_redraw()

func update(f: FisicaCohete, luna_offset := Vector2.INF) -> void:
	# tipos explícitos: inferir con := sobre estáticos de otras clases
	# sale Variant (el analizador no los tiene aún en ese paso)
	var cm: Vector2 = FisicaCohete.centro_luna()
	var dx: float = cm.x - f.pos.x
	# distancia vertical REAL (con signo, mundo 2D: y hacia abajo).
	# El radar nunca miente: usa la misma geometría que la regla de contacto.
	var dh: float = f.pos.y - cm.y
	if is_finite(luna_offset.x) and is_finite(luna_offset.y):
		# la aguja apunta a donde SE VE la Luna en pantalla (el mundo
		# gira en torno a la nave). atan2(ox, -oy) mide desde la vertical
		# de pantalla hacia arriba, con + hacia la derecha.
		_angulo = atan2(luna_offset.x, -luna_offset.y)
	else:
		# el suelo de 250 m en el denominador hace legible el ángulo al empezar
		_angulo = clampf(atan2(dx, maxf(dh, 250.0)), -1.35, 1.35)
	# distancia REAL 2D AL BORDE de la Luna (horizontal + vertical):
	# al centro menos el radio lunar (512 m), con suelo 0 al tocarla
	_dist_km = maxf(sqrt(dx * dx + dh * dh) - FisicaCohete.R_JUEGO_L, 0.0) / 1000.0
	_dentro = sqrt(dx * dx + dh * dh) <= FisicaCohete.R_JUEGO_L + FisicaCohete.MITAD_NAVE
	_aplicar_tamano()
	queue_redraw()

func _draw() -> void:
	var u := UiEstilo.escala(get_viewport_rect().size)
	var rect := Rect2(Vector2.ZERO, size)
	# fondo cristalino del marco
	draw_rect(rect, UiEstilo.FONDO)
	draw_rect(rect, UiEstilo.BORDE_TENUE, false, 1.0)
	UiEstilo.esquinas(self, rect, u)
	var c := rect.get_center()
	var r: float = minf(size.x, size.y) * 0.30
	draw_arc(c, r, 0.0, TAU, 64, ANILLO, 1.5)
	# marcas cardinales tenues
	for i in range(4):
		var d := Vector2.RIGHT.rotated(float(i) * PI / 2.0)
		draw_line(c + d * (r - 4.0 * u), c + d * r, ANILLO, 1.0)
	# aguja hacia la luna + punto en la punta
	var dir := Vector2.UP.rotated(_angulo)
	draw_line(c, c + dir * (r - 6.0 * u), AGUJA, 2.0 * u)
	draw_circle(c + dir * (r - 6.0 * u), 3.5 * u, PUNTO if not _dentro else PUNTO_OK)
	# distancia con coma decimal, centrada bajo el anillo
	var texto := "LUNA %s km" % Hud._coma(_dist_km, 1)
	var fnt := UiEstilo.fuente(400.0)
	var ancho: float = 130.0 * u
	draw_string(fnt, Vector2(size.x * 0.5 - ancho * 0.5, c.y + r + 24.0 * u),
		texto, HORIZONTAL_ALIGNMENT_CENTER, ancho, int(15.0 * u), AGUJA)

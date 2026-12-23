extends Node2D
## Minimapa nuevo (estilo panel de misión): marco de cristal con
## esquinas marcadas, título «MAPA» y ventana FIJA al mundo 2D real
## (el plano orbital centrado en la Tierra). La Tierra se dibuja
## como círculo completo (centro del plano) y la Luna como disco
## esquemático: a escala real serían ~1 px y no se vería. La nave
## es una flecha; si se sale de la ventana, el punto se pega al
## borde del panel y aparece «A LA DERIVA». El tamaño del panel
## escala con el viewport (UiEstilo.escala), la ventana no.

const MARGEN := 3000.0        # margen de ventana más allá de cada cuerpo (m)
const TIERRA_C := Color(0.82, 0.52, 0.31, 0.9)
const LUNA_C := Color(1.0, 0.95, 0.85, 1.0)
const NAVE_C := Color(1.0, 0.95, 0.85, 1.0)
const LINEA := Color(1.0, 0.878, 0.667, 0.35)
const AVISO := UiEstilo.OK

var _f: FisicaCohete = null
var _ancho := 210.0
var _alto := 150.0

func update(f: FisicaCohete) -> void:
	_f = f
	var vs := get_viewport_rect().size
	var u := UiEstilo.escala(vs)
	# ventana proporcional al viewport: 22 % del ancho, relación 5:7
	_ancho = clampf(vs.x * 0.22, 180.0, 300.0)
	_alto = _ancho * 0.72
	# esquina inferior derecha; en vertical se sube para no tapar el T/W.
	# Con pantalla táctil los pads ocupan la esquina hasta -266*u: el
	# panel va por encima de ellos, no solapado
	var suelo := 278.0 * u if DisplayServer.is_touchscreen_available() \
		else (56.0 * u if vs.y > vs.x else 12.0 * u)
	var y := vs.y - _alto - suelo
	position = Vector2(vs.x - _ancho - 12.0 * u, y)
	queue_redraw()

func _draw() -> void:
	if _f == null:
		return
	var f := _f
	var u := UiEstilo.escala(get_viewport_rect().size)
	var rect := Rect2(Vector2.ZERO, Vector2(_ancho, _alto))
	# fondo cristalino + marco
	draw_rect(rect, UiEstilo.FONDO)
	draw_rect(rect, UiEstilo.BORDE_TENUE, false, 1.0)
	UiEstilo.esquinas(self, rect, u)
	# Ventana fija al mundo 2D: y ∈ [Y_ARR, Y_ABAJO], x ∈ [-mitad, mitad].
	# Misma escala en los dos ejes (sin distorsión): el círculo de la Tierra
	# es un círculo también en el panel.
	var y_arr := FisicaCohete.centro_luna().y - MARGEN   # sobre la Luna
	var y_aba := FisicaCohete.R_JUEGO_T + MARGEN         # bajo la Tierra
	var s: float = (_alto - 4.0) / (y_aba - y_arr)
	var mitad: float = _ancho / (2.0 * s)
	var r_tierra: float = _ancho * 0.11  # radio esquemático, proporcional
	var r_luna: float = _ancho * 0.032
	var px := func(wx: float) -> float:
		return _ancho / 2.0 + wx * s
	var py := func(wy: float) -> float:
		return 2.0 + (wy - y_arr) * s
	# Tierra: círculo completo (centro del plano = origen de la física)
	var cen_t := Vector2(px.call(0.0), py.call(0.0))
	draw_circle(cen_t, r_tierra, TIERRA_C * Color(1, 1, 1, 0.45))
	draw_arc(cen_t, r_tierra, 0.0, TAU, 48, TIERRA_C, 1.5)
	# Luna: círculo de radio fijo (esquema, no a escala); la posición
	# se pega al panel si el mundo la deja fuera de la ventana
	var cen_l := Vector2(
		clamp(px.call(FisicaCohete.centro_luna().x), r_luna + 2.0, _ancho - r_luna - 2.0),
		clamp(py.call(FisicaCohete.centro_luna().y), r_luna + 12.0, _alto - r_luna - 2.0))
	draw_circle(cen_l, r_luna, LUNA_C * Color(1, 1, 1, 0.35))
	draw_arc(cen_l, r_luna, 0.0, TAU, 32, LUNA_C, 1.5)
	# nave: flecha pegada al borde si se sale de la ventana
	var nave := Vector2(clamp(px.call(f.pos.x), 3.0, _ancho - 3.0),
		clamp(py.call(f.pos.y), 3.0, _alto - 3.0))
	var fuera := f.pos.x < -mitad or f.pos.x > mitad \
		or f.pos.y < y_arr or f.pos.y > y_aba
	draw_line(nave, cen_l, LINEA, 1.0)
	var dir := Vector2.UP.rotated(f.angulo)
	var flecha := PackedVector2Array([
		nave + dir * 7.0 * u,
		nave + dir.rotated(2.6) * 5.0 * u,
		nave + dir.rotated(-2.6) * 5.0 * u,
	])
	draw_polygon(flecha, PackedColorArray([NAVE_C]))
	# título y etiquetas
	var fnt := UiEstilo.fuente(400.0)
	draw_string(fnt, Vector2(8.0 * u, 14.0 * u), "MAPA",
		HORIZONTAL_ALIGNMENT_LEFT, 60.0, int(10.0 * u), UiEstilo.DIM)
	draw_string(fnt, Vector2(clamp(cen_t.x + r_tierra + 4.0 * u, 4.0 * u,
			_ancho - 72.0 * u), cen_t.y + 4.0 * u),
		"TIERRA", HORIZONTAL_ALIGNMENT_LEFT, 80.0, int(11.0 * u), TIERRA_C)
	draw_string(fnt, Vector2(clamp(cen_l.x - 40.0 * u, 2.0, _ancho - 82.0 * u),
		clamp(cen_l.y - r_luna - 14.0 * u, 2.0, _alto - 12.0 * u)),
		"LUNA", HORIZONTAL_ALIGNMENT_CENTER, 80.0, int(11.0 * u), LUNA_C)
	if fuera:
		draw_string(fnt, Vector2(8.0 * u, 30.0 * u), "A LA DERIVA",
			HORIZONTAL_ALIGNMENT_LEFT, 120.0, int(12.0 * u), AVISO)

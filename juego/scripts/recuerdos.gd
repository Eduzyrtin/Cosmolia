class_name Recuerdos
extends RefCounted
## Lo que va quedando en cada mundo además de las banderas: el cráter de donde
## se chocó y la carga que se entregó, con lo que se va levantando a su
## alrededor. Solo dibujo. El sitio se guarda como el de las banderas, contado
## desde el punto que mira a la Tierra.

const CRATER := "crater"
const CARGA := "carga"
const CABEN := 8         # de cada clase, por mundo
const JUNTO := 45.0      # m a los que uno nuevo sustituye al que había

## [[ángulo (rad), clase, tamaño]…]
static func en(a: Astro) -> Array:
	var norte := (-a.centro(0.0)).angle()
	return Records.recuerdos(a.nombre).map(func(r: Array) -> Array: return [wrapf(norte + r[0], -PI, PI), r[1], r[2]])

static func dejar(a: Astro, desde: Vector2, clase: String, tam: float) -> void:
	var donde := angle_difference((-a.centro(0.0)).angle(), desde.angle())
	var todos := Records.recuerdos(a.nombre)
	var suyos := todos.filter(func(r: Array) -> bool:
		return r[1] == clase and absf(angle_difference(r[0], donde)) * a.radio > JUNTO)
	suyos.append([donde, clase, tam])
	Records.apuntar_recuerdos(a.nombre, todos.filter(func(r: Array) -> bool: return r[1] != clase) + suyos.slice(-CABEN))

## Un hoyo en el suelo con el borde levantado y un alerón clavado. `l` ya está de
## pie en el sitio: -y es hacia arriba. `osc` y `luz` = los tonos del suelo.
static func pintar_crater(l: CanvasItem, r: float, osc: Color, luz: Color) -> void:
	var hoyo := PackedVector2Array()
	for i in 17:
		var k := i / 8.0 - 1.0
		hoyo.append(Vector2(k * r, r * 0.42 * (1.0 - k * k) + 0.6))
	hoyo.append_array([Vector2(r, -0.8), Vector2(-r, -0.8)])
	l.draw_colored_polygon(hoyo, osc)
	for s: float in [-1.0, 1.0]:
		l.draw_colored_polygon(PackedVector2Array([Vector2(s * r * 0.80, 1.5), Vector2(s * r * 1.02, -r * 0.20), Vector2(s * r * 1.22, -r * 0.13), Vector2(s * r * 1.75, 1.5)]), luz)
		for i in 3:  # lo que saltó
			l.draw_line(Vector2(s * r * (1.9 + 0.55 * i), 1.0), Vector2(s * r * (2.2 + 0.6 * i), 1.6), Color(osc, 0.7), 1.4, true)
	l.draw_set_transform_matrix(_mueve(l, Vector2(r * 0.25, r * 0.22), 0.5))
	l.draw_colored_polygon(PackedVector2Array([Vector2(-2.4, 3), Vector2(-1.2, -13), Vector2(5.5, -5), Vector2(4.5, 3)]), Color("#c07c2e"))
	l.draw_line(Vector2(-1.2, -13), Vector2(5.5, -5), Color("#ffe0aa"), 0.9, true)

static var _base := Transform2D.IDENTITY

## Fija desde dónde se mide lo que se pinta torcido.
static func de_pie(l: CanvasItem, t: Transform2D) -> void:
	_base = t
	l.draw_set_transform_matrix(t)

static func _mueve(_l: CanvasItem, p: Vector2, giro: float) -> Transform2D:
	return _base * Transform2D(giro, p)

## La primera entrega son unas cajas; con la segunda hay una tienda y, desde la
## tercera, una caseta con la luz dada.
static func pintar_carga(l: CanvasItem, orden: int, reloj: float) -> void:
	var osc := Color("#3a2412")
	var madera := Color("#c98f4a")
	var luz := Color("#ffe9b8")
	for c: Vector2 in [Vector2(-11, 0), Vector2(0, 0), Vector2(-6, -9)]:
		l.draw_rect(Rect2(c.x, c.y - 9.0, 9.4, 9.0), osc)
		l.draw_rect(Rect2(c.x + 0.8, c.y - 8.2, 7.8, 7.4), madera)
		l.draw_line(Vector2(c.x + 0.8, c.y - 4.5), Vector2(c.x + 8.6, c.y - 4.5), osc, 1.1, true)
	if orden == 1:
		l.draw_colored_polygon(PackedVector2Array([Vector2(16, 0), Vector2(29, -19), Vector2(42, 0)]), Color("#e2bd80"))
		l.draw_colored_polygon(PackedVector2Array([Vector2(25, 0), Vector2(29, -19), Vector2(33, 0)]), osc)
		l.draw_line(Vector2(29, -19), Vector2(29, -23), osc, 1.2, true)
	elif orden >= 2:
		l.draw_rect(Rect2(16, -17, 27, 17), Color("#8f6536"))
		l.draw_colored_polygon(PackedVector2Array([Vector2(13, -17), Vector2(29.5, -27), Vector2(46, -17)]), osc)
		l.draw_rect(Rect2(19, -11, 6, 11), osc)
		l.draw_circle(Vector2(35, -9), 7.0, Color(luz, 0.16), true, -1.0, true)
		l.draw_rect(Rect2(31, -12.5, 7.5, 7), luz)
		l.draw_line(Vector2(34.7, -12.5), Vector2(34.7, -5.5), osc, 0.9)
		for i in 3:  # humo
			var k := fposmod(reloj * 0.22 + i / 3.0, 1.0)
			l.draw_circle(Vector2(40.0 + 5.0 * k + 1.5 * sin(reloj + i), -28.0 - 20.0 * k), 1.6 + 2.6 * k, Color(luz, 0.30 * (1.0 - k)), true, -1.0, true)
		l.draw_rect(Rect2(38.5, -28, 3, 7), osc)

## Las pisadas de quien plantó una bandera, desde la nave hasta ella, y donde
## se apoyó la nave. `hasta` = metros andados.
static func pintar_huellas(l: CanvasItem, radio: float, ang: float, color: Color, hasta := 47.0) -> void:
	var x := 17.0
	var pie := 0
	while x < hasta:
		var b := ang + x / radio
		l.draw_set_transform(Vector2.from_angle(b) * (radio - 2.0 - 1.7 * (pie % 2)), b + PI / 2.0, Vector2(1.0, 0.55))
		l.draw_circle(Vector2.ZERO, 1.25, color, true, -1.0, true)
		x += 3.4
		pie += 1
	for s: float in [-1.0, 0.0, 1.0]:
		var b := ang + 14.0 * s / radio
		l.draw_set_transform(Vector2.from_angle(b) * (radio - 2.2), b + PI / 2.0, Vector2(1.0, 0.30))
		l.draw_circle(Vector2.ZERO, 3.4 if s != 0.0 else 9.0, Color(color, color.a * (1.0 if s != 0.0 else 0.45)), true, -1.0, true)

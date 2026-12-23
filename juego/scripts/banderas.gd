class_name Banderas
extends RefCounted
## La bandera de quien juega, que se elige en el hangar, y las que ha ido
## dejando en cada mundo. El sitio se guarda contado desde el punto que mira a
## la Tierra, porque los mundos cambian de lugar en cada vuelo.

const DIBUJOS: Array[String] = ["SOL", "LUNA", "ESTRELLA", "PLANETA", "COHETE", "CORAZÓN", "OLAS", "AJEDREZ"]
const COLORES: Array[Dictionary] = [
	{"nombre": "NARANJA", "tela": "#e8872e", "dibujo": "#fff3dc"}, {"nombre": "ROJA", "tela": "#c93a35", "dibujo": "#ffe9b8"},
	{"nombre": "AZUL", "tela": "#2f6fc4", "dibujo": "#f4fbff"}, {"nombre": "VERDE", "tela": "#2f9a62", "dibujo": "#f6ffe6"},
	{"nombre": "MORADA", "tela": "#7a48b8", "dibujo": "#ffe6f7"}, {"nombre": "BLANCA", "tela": "#f4efe2", "dibujo": "#2b2f3a"},
	{"nombre": "NEGRA", "tela": "#23262e", "dibujo": "#ffd27a"},
]
const CABEN := 12        # por mundo: después se van quitando las más antiguas
const JUNTO := 70.0      # m a los que una nueva sustituye a la que había

## [[ángulo (rad), dibujo, color]…], de la más antigua a la más nueva.
static func en(a: Astro) -> Array:
	var norte := (-a.centro(0.0)).angle()
	return Records.banderas(a.nombre).map(func(b: Array) -> Array: return [wrapf(norte + b[0], -PI, PI), b[1], b[2]])

static func clavar(a: Astro, desde: Vector2) -> void:
	var donde := angle_difference((-a.centro(0.0)).angle(), desde.angle())
	var lista := Records.banderas(a.nombre).filter(func(b: Array) -> bool:
		return absf(angle_difference(b[0], donde)) * a.radio > JUNTO)
	lista.append([donde, Ajustes.bandera, Ajustes.tela])
	Records.apuntar_banderas(a.nombre, lista.slice(-CABEN))

## Una tela que ondea, desde lo alto del mástil (`p`) hacia la derecha.
static func pintar(c: CanvasItem, p: Vector2, tam: Vector2, reloj: float, dibujo: int, color: int, abre := 1.0) -> void:
	if tam.x * abre < 1.0:
		return
	var tela := Color(String(COLORES[color]["tela"]))
	var arriba := PackedVector2Array()
	var onda := func(k: float) -> float: return sin(k * 7.0 - reloj * 4.0) * tam.y * 0.10 * k
	for i in 11:
		var k := i / 10.0
		arriba.append(p + Vector2(tam.x * abre * k, onda.call(k)))
	for i in 10:  # a tiras, con la luz de cada pliegue
		var luz := 1.0 + 0.16 * cos((i + 0.5) * 0.7 - reloj * 4.0)
		var baja := Vector2(0, tam.y)
		c.draw_colored_polygon(PackedVector2Array([arriba[i], arriba[i + 1], arriba[i + 1] + baja, arriba[i] + baja]),
			Color(tela.r * luz, tela.g * luz, tela.b * luz))
	if abre > 0.6:
		var centro := p + Vector2(tam.x * abre * 0.5, tam.y * 0.5 + onda.call(0.5))
		_dibujo(c, dibujo, centro, tam.y * 0.36, Color(String(COLORES[color]["dibujo"])), tela, tam, abre)

static func _dibujo(c: CanvasItem, cual: int, p: Vector2, r: float, k: Color, tela: Color, tam: Vector2, abre: float) -> void:
	match DIBUJOS[cual]:
		"SOL":
			c.draw_circle(p, r * 0.55, k, true, -1.0, true)
			for i in 8:
				var u := Vector2.from_angle(TAU * i / 8.0)
				c.draw_line(p + u * r * 0.72, p + u * r * 1.05, k, r * 0.20, true)
		"LUNA":
			c.draw_circle(p, r * 0.9, k, true, -1.0, true)
			c.draw_circle(p + Vector2(0.42, -0.14) * r, r * 0.74, tela, true, -1.0, true)
		"ESTRELLA":
			var pts := PackedVector2Array()
			for i in 10:
				pts.append(p + Vector2.from_angle(TAU * i / 10.0 - PI / 2.0) * r * (1.05 if i % 2 == 0 else 0.44))
			c.draw_colored_polygon(pts, k)
		"PLANETA":
			c.draw_circle(p, r * 0.58, k, true, -1.0, true)
			var aro := PackedVector2Array()
			for i in 25:
				aro.append(p + (Vector2.from_angle(TAU * i / 24.0) * Vector2(1.2, 0.34) * r).rotated(-0.4))
			c.draw_polyline(aro, k, r * 0.16, true)
		"COHETE":
			c.draw_colored_polygon(PackedVector2Array([p + Vector2(0, -1.05) * r, p + Vector2(0.38, -0.3) * r, p + Vector2(0.34, 0.55) * r,
				p + Vector2(-0.34, 0.55) * r, p + Vector2(-0.38, -0.3) * r]), k)
			for s: float in [-1.0, 1.0]:
				c.draw_colored_polygon(PackedVector2Array([p + Vector2(0.3 * s, 0.1) * r, p + Vector2(0.75 * s, 0.95) * r, p + Vector2(0.3 * s, 0.6) * r]), k)
			c.draw_circle(p + Vector2(0, -0.22) * r, r * 0.17, tela, true, -1.0, true)
		"CORAZÓN":
			var pts := PackedVector2Array()
			for i in 28:
				var a := TAU * i / 28.0
				pts.append(p + Vector2(16.0 * pow(sin(a), 3.0), -(13.0 * cos(a) - 5.0 * cos(2.0 * a) - 2.0 * cos(3.0 * a) - cos(4.0 * a))) * r / 16.0)
			c.draw_colored_polygon(pts, k)
		"OLAS":
			for i in 3:
				var pts := PackedVector2Array()
				for j in 17:
					pts.append(p + Vector2((j / 8.0 - 1.0) * tam.x * abre * 0.34, (i - 1) * r * 0.62 + sin(j * 0.9) * r * 0.16))
				c.draw_polyline(pts, k, r * 0.20, true)
		"AJEDREZ":
			var l := r * 0.62
			for i in 5:
				for j in 3:
					if (i + j) % 2 == 0:
						c.draw_rect(Rect2(p + Vector2((i - 2.5) * l, (j - 1.5) * l), Vector2.ONE * l), k)

class_name HallazgoDibujo
extends Node2D
## Las cosas raras de Hallazgo, tal como se ven volando (con la misma lente que
## los obstáculos) y en el cuaderno.

const R := 78.0        # m: su tamaño
const MINIMO := 15.0   # px, para que de lejos se vea que hay algo
## Oscuro, medio, claro y luz.
const DORADO: Array[Color] = [Color("#3a2412"), Color("#8f6536"), Color("#d99a50"), Color("#fff0d2")]

var _h: Hallazgo
var _reloj := 0.0
var _giro := 0.0
var _r := 0.0
var px := Vector2.ZERO  # dónde está dibujado y si se ve, para el HUD
var se_ve := false

func _init(h: Hallazgo) -> void:
	_h = h

func _process(dt: float) -> void:
	_reloj += dt

func actualizar(pos: Vector2, t: float, angulo: float, medio: Vector2, nave: Vector2) -> void:
	var hacia := (_h.centro(t) - pos).rotated(-angulo)
	se_ve = hacia.length() < Escala.VER
	visible = se_ve
	if not se_ve:
		return
	var v := Escala.obstaculo(hacia, R, medio, nave)
	px = nave + Vector2(v.x, v.y)
	position = px
	_r = maxf(v.z, MINIMO)
	_giro = -angulo
	modulate.a = 1.0 - smoothstep(Escala.VER * 0.82, Escala.VER, hacia.length())
	queue_redraw()

func radio() -> float:
	return _r

func _draw() -> void:
	draw_texture_rect(preload("res://assets/tex/suave.png"), Rect2(Vector2.ONE * -_r * 2.1, Vector2.ONE * _r * 4.2), false, Color(DORADO[2], 0.22))
	pintar(self, _h.clave, Vector2.ZERO, _r, _reloj + _h.fase, DORADO, _giro)

## En un cuadro de -1 a 1 alrededor de `p`; `k` = los cuatro colores.
static func pintar(c: CanvasItem, clave: String, p: Vector2, r: float, reloj: float, k: Array[Color], giro := 0.0) -> void:
	c.draw_set_transform(p, giro + 0.10 * sin(reloj * 0.5), Vector2.ONE * r)
	match clave:
		"nave": _nave(c, reloj, k)
		"sonda": _sonda(c, reloj, k)
		"ballena": _ballena(c, reloj, k)
		"tetera": _tetera(c, reloj, k)
		"medusas": _medusas(c, reloj, k)
		"botella": _botella(c, reloj, k)
		"faro": _faro(c, reloj, k)
		"puerta": _puerta(c, reloj, k)
	c.draw_set_transform(Vector2.ZERO)

static func _pol(c: CanvasItem, pts: Array, color: Color) -> void:
	c.draw_colored_polygon(PackedVector2Array(pts), color)

static func _bola(c: CanvasItem, p: Vector2, r: float, color: Color) -> void:
	c.draw_circle(p, r, color, true, -1.0, true)

static func _raya(c: CanvasItem, a: Vector2, b: Vector2, color: Color, g: float) -> void:
	c.draw_line(a, b, color, g, true)

static func _ovalo(p: Vector2, rx: float, ry: float, de := 0.0, a := TAU) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in 33:
		pts.append(p + Vector2.from_angle(lerpf(de, a, i / 32.0)) * Vector2(rx, ry))
	return pts

## Un carguero viejo, de lado, abierto por un costado; queda una luz dada.
static func _nave(c: CanvasItem, t: float, k: Array[Color]) -> void:
	_pol(c, [Vector2(-0.78, -0.16), Vector2(-1.0, -0.52), Vector2(-0.62, -0.30)], k[1])
	_pol(c, [Vector2(-0.78, 0.22), Vector2(-1.0, 0.56), Vector2(-0.62, 0.34)], k[1])
	_pol(c, [Vector2(-0.80, -0.26), Vector2(0.42, -0.34), Vector2(0.80, -0.14), Vector2(0.96, 0.06), Vector2(0.78, 0.24), Vector2(0.38, 0.36), Vector2(-0.80, 0.32)], k[2])
	_pol(c, [Vector2(-0.80, 0.08), Vector2(0.96, 0.06), Vector2(0.78, 0.24), Vector2(0.38, 0.36), Vector2(-0.80, 0.32)], k[1])
	_pol(c, [Vector2(-0.96, -0.18), Vector2(-0.80, -0.22), Vector2(-0.80, 0.28), Vector2(-0.96, 0.24)], k[0])
	# el boquete, con las cuadernas a la vista
	_pol(c, [Vector2(-0.20, -0.30), Vector2(-0.02, -0.16), Vector2(0.10, -0.32), Vector2(0.22, -0.06), Vector2(0.10, 0.18), Vector2(-0.10, 0.10), Vector2(-0.28, 0.16), Vector2(-0.32, -0.08)], k[0])
	for x: float in [-0.18, -0.02, 0.12]:
		_raya(c, Vector2(x, -0.20), Vector2(x, 0.10), k[1], 0.03)
	for i in 3:
		_bola(c, Vector2(-0.64 + 0.14 * i, -0.06), 0.045, k[0])
	_bola(c, Vector2(0.62, -0.02), 0.13, k[0])
	_bola(c, Vector2(0.62, -0.02), 0.08, Color(k[3], 0.55 + 0.45 * sin(t * 5.0) * sin(t * 1.7)))
	for i in 3:  # chapas sueltas
		var p := Vector2(0.02 + 0.30 * i, -0.62 - 0.10 * sin(t * 0.6 + i))
		var u := Vector2.from_angle(t * 0.3 + i) * (0.10 - 0.02 * i)
		_pol(c, [p - u, p + u.orthogonal() * 0.6, p + u, p - u.orthogonal() * 0.6], k[2])

## Antena de plato, disco dorado y dos brazos.
static func _sonda(c: CanvasItem, t: float, k: Array[Color]) -> void:
	_raya(c, Vector2(0.05, 0.10), Vector2(0.96, 0.52), k[2], 0.035)
	_raya(c, Vector2(-0.05, 0.10), Vector2(-0.86, 0.40), k[2], 0.035)
	for i in 5:
		var p := Vector2(0.05, 0.10).lerp(Vector2(0.96, 0.52), (i + 1) / 5.0)
		_raya(c, p, p + Vector2(-0.10, -0.10), k[1], 0.025)
	_pol(c, [Vector2(-0.98, 0.30), Vector2(-0.80, 0.26), Vector2(-0.74, 0.52), Vector2(-0.92, 0.58)], k[1])
	_raya(c, Vector2(0.0, 0.2), Vector2(-0.30, 0.92), k[1], 0.02)
	_raya(c, Vector2(0.0, 0.2), Vector2(0.18, 0.96), k[1], 0.02)
	_pol(c, [Vector2(-0.24, 0.0), Vector2(0.24, 0.0), Vector2(0.28, 0.24), Vector2(-0.28, 0.24)], k[1])
	_bola(c, Vector2(0.02, 0.13), 0.10, k[3])
	_bola(c, Vector2(0.02, 0.13), 0.035, k[1])
	c.draw_colored_polygon(_ovalo(Vector2(0, -0.10), 0.56, 0.30, PI, TAU).duplicate(), k[1])
	c.draw_colored_polygon(_ovalo(Vector2(0, -0.12), 0.56, 0.17), k[2])
	c.draw_colored_polygon(_ovalo(Vector2(0, -0.12), 0.40, 0.11), k[3])
	for s: float in [-0.34, 0.34]:
		_raya(c, Vector2(s, -0.12), Vector2(0, -0.58), k[2], 0.022)
	_bola(c, Vector2(0, -0.60), 0.05, k[3])
	for i in 3:  # el saludo
		var f := fposmod(t * 0.35 + i / 3.0, 1.0)
		c.draw_arc(Vector2(0, -0.60), 0.08 + 0.38 * f, -PI * 0.78, -PI * 0.22, 16, Color(k[3], 0.8 * (1.0 - f)), 0.025, true)

static func _ballena(c: CanvasItem, t: float, k: Array[Color]) -> void:
	# el lomo y la tripa, que ondulan hacia la cola
	var arriba := PackedVector2Array()
	var abajo := PackedVector2Array()
	for i in 25:
		var x := i / 24.0
		var y := 0.13 * sin(t * 1.4 - x * 3.4) * x - 0.10 * x
		var gordo := 0.36 * pow(sin(PI * pow(x, 0.62)), 0.75) * (1.0 - 0.35 * x) + 0.035 * x
		arriba.append(Vector2(0.86 - 1.60 * x, y - gordo * 0.85))
		abajo.append(Vector2(0.86 - 1.60 * x, y + gordo))
	var cuerpo := arriba.duplicate()
	for i in range(23, 0, -1):
		cuerpo.append(abajo[i])
	c.draw_colored_polygon(cuerpo, k[1])
	var tripa := PackedVector2Array()
	for i in 17:
		tripa.append(arriba[i].lerp(abajo[i], 0.62))
	for i in range(15, 0, -1):
		tripa.append(abajo[i])
	c.draw_colored_polygon(tripa, k[2])
	for i in 5:  # los pliegues
		var pts := PackedVector2Array()
		for j in range(2 + i, 11):
			pts.append(arriba[j].lerp(abajo[j], 0.70 + 0.065 * i))
		c.draw_polyline(pts, k[1], 0.014, true)
	var cola := (arriba[24] + abajo[24]) * 0.5
	var bate := 0.16 * sin(t * 1.4 - 3.6)
	for s: float in [-1.0, 1.0]:
		_pol(c, [cola + Vector2(0.06, 0), cola + Vector2(-0.14, -0.20 * s + bate), cola + Vector2(-0.30, -0.34 * s + bate), cola + Vector2(-0.16, -0.04 * s + bate * 0.6)], k[1])
	_pol(c, [Vector2(0.28, 0.14), Vector2(0.10, 0.20), Vector2(-0.16, 0.52 + 0.08 * sin(t)), Vector2(0.02, 0.44 + 0.06 * sin(t))], k[1])
	_bola(c, Vector2(0.60, 0.03), 0.032, k[0])
	_bola(c, Vector2(0.607, 0.022), 0.012, k[3])
	for i in 34:  # el polvo de que está hecha
		var x := fposmod(i * 0.381 - t * 0.02, 1.0)
		var j := int(x * 24.0)
		var p := arriba[j].lerp(abajo[j], fposmod(i * 0.618, 1.0) * 1.3 - 0.15)
		_bola(c, p, 0.010 + 0.012 * fposmod(i * 0.27, 1.0), Color(k[3], 0.35 + 0.5 * absf(sin(t + i))))

static func _tetera(c: CanvasItem, t: float, k: Array[Color]) -> void:
	c.draw_arc(Vector2(-0.52, 0.08), 0.27, PI * 0.45, PI * 1.62, 24, k[1], 0.085, true)
	_pol(c, [Vector2(0.36, 0.26), Vector2(0.40, 0.02), Vector2(0.66, -0.12), Vector2(0.76, -0.34), Vector2(0.94, -0.30), Vector2(0.80, 0.04), Vector2(0.52, 0.32)], k[1])
	c.draw_colored_polygon(_ovalo(Vector2(0, 0.14), 0.54, 0.42), k[2])
	c.draw_colored_polygon(_ovalo(Vector2(-0.14, 0.04), 0.30, 0.24), k[3])
	c.draw_colored_polygon(_ovalo(Vector2(0, 0.54), 0.30, 0.06), k[1])
	c.draw_colored_polygon(_ovalo(Vector2(0, -0.24), 0.32, 0.08), k[1])
	c.draw_colored_polygon(_ovalo(Vector2(0, -0.27), 0.28, 0.13, PI, TAU), k[2])
	_bola(c, Vector2(0, -0.44), 0.065, k[1])
	for i in 5:  # una cenefa de estrellas
		_bola(c, Vector2(-0.36 + 0.18 * i, 0.27 + 0.05 * sin(PI * i / 4.0)), 0.030, k[1])
	for s in 2:
		var pts := PackedVector2Array()
		for i in 12:
			var y := i / 11.0
			pts.append(Vector2(0.88 + 0.08 * s + 0.07 * sin(y * 7.0 - t * 2.0 + s), -0.40 - 0.46 * y))
		c.draw_polyline(pts, Color(k[3], 0.55), 0.03, true)

static func _medusas(c: CanvasItem, t: float, k: Array[Color]) -> void:
	for m: Vector3 in [Vector3(-0.42, -0.30, 0.40), Vector3(0.44, -0.10, 0.30), Vector3(-0.08, 0.36, 0.23)]:
		var late := sin(t * 1.8 + m.x * 5.0)
		var p := Vector2(m.x, m.y + 0.05 * late)
		var rx := m.z * (1.0 - 0.10 * late)
		var ry := m.z * (0.82 + 0.10 * late)
		for i in 6:
			var pts := PackedVector2Array()
			var x := (i / 5.0 * 2.0 - 1.0) * rx * 0.78
			for j in 9:
				pts.append(p + Vector2(x * (1.0 - 0.03 * j) + sin(t * 2.0 + j * 0.8 + i) * 0.035 * j / 4.0, j * m.z * (0.16 + 0.03 * (i % 2))))
			c.draw_polyline(pts, Color(k[2], 0.75), 0.022, true)
		_bola(c, p + Vector2(0, -ry * 0.3), rx * 1.25, Color(k[2], 0.13))
		c.draw_colored_polygon(_ovalo(p, rx, ry, PI, TAU), Color(k[2], 0.92))
		c.draw_colored_polygon(_ovalo(p + Vector2(0, -0.01), rx * 0.70, ry * 0.70, PI, TAU), Color(k[3], 0.85))
		for i in 4:
			_bola(c, p + Vector2((i - 1.5) * rx * 0.48, 0.0), rx * 0.24, Color(k[2], 0.92))

static func _botella(c: CanvasItem, t: float, k: Array[Color]) -> void:
	var g := 0.65 + 0.12 * sin(t * 0.4)
	var u := func(x: float, y: float) -> Vector2: return Vector2(x, y).rotated(g)
	var vidrio := [u.call(-0.30, 0.72), u.call(-0.30, -0.18), u.call(-0.11, -0.44), u.call(-0.11, -0.80), u.call(0.11, -0.80), u.call(0.11, -0.44), u.call(0.30, -0.18), u.call(0.30, 0.72)]
	_pol(c, vidrio, Color(k[1], 0.62))
	_pol(c, [u.call(-0.17, 0.56), u.call(-0.17, -0.12), u.call(0.17, -0.12), u.call(0.17, 0.56)], k[3])
	for i in 4:
		_raya(c, u.call(-0.10, 0.02 + 0.13 * i), u.call(0.10 - 0.06 * (i % 2), 0.02 + 0.13 * i), k[1], 0.03)
	_pol(c, [u.call(-0.09, -0.74), u.call(-0.10, -0.94), u.call(0.10, -0.94), u.call(0.09, -0.74)], k[2])
	vidrio.append(vidrio[0])
	c.draw_polyline(PackedVector2Array(vidrio), k[2], 0.045, true)
	_raya(c, u.call(-0.22, 0.58), u.call(-0.22, -0.10), Color(k[3], 0.75), 0.035)

## En un peñasco, con el haz que da la vuelta.
static func _faro(c: CanvasItem, t: float, k: Array[Color]) -> void:
	var gira := t * 0.9
	var x := cos(gira)
	for s: float in [-1.0, 1.0]:
		var punta := Vector2(x * s, -0.62)
		if absf(x) > 0.05:
			_pol(c, [Vector2(0, -0.66), Vector2(punta.x, punta.y - 0.20), Vector2(punta.x, punta.y + 0.20), Vector2(0, -0.58)], Color(k[3], 0.32))
	_pol(c, [Vector2(-0.66, 0.52), Vector2(-0.30, 0.40), Vector2(0.34, 0.42), Vector2(0.68, 0.56), Vector2(0.36, 0.84), Vector2(0.04, 0.98), Vector2(-0.38, 0.82)], k[1])
	_pol(c, [Vector2(-0.66, 0.52), Vector2(-0.30, 0.40), Vector2(0.34, 0.42), Vector2(0.68, 0.56), Vector2(0.10, 0.62)], k[2])
	_pol(c, [Vector2(-0.20, 0.50), Vector2(-0.13, -0.50), Vector2(0.13, -0.50), Vector2(0.20, 0.50)], k[3])
	for i in 2:
		var y := 0.26 - 0.42 * i
		_pol(c, [Vector2(-0.185 + 0.03 * i, y + 0.10), Vector2(-0.17 + 0.03 * i, y - 0.10), Vector2(0.17 - 0.03 * i, y - 0.10), Vector2(0.185 - 0.03 * i, y + 0.10)], k[1])
	_raya(c, Vector2(-0.20, -0.50), Vector2(0.20, -0.50), k[0], 0.06)
	_pol(c, [Vector2(-0.10, -0.52), Vector2(-0.10, -0.74), Vector2(0.10, -0.74), Vector2(0.10, -0.52)], k[0])
	_bola(c, Vector2(0, -0.63), 0.075 + 0.05 * absf(sin(gira)), k[3])
	_pol(c, [Vector2(-0.15, -0.74), Vector2(0, -0.94), Vector2(0.15, -0.74)], k[1])

static func _puerta(c: CanvasItem, t: float, k: Array[Color]) -> void:
	var late := 0.75 + 0.25 * sin(t * 1.3)
	for i in 3:  # la luz que se cuela
		var m := 0.05 + 0.07 * i
		c.draw_rect(Rect2(-0.40 - m, -0.86 - m, 0.80 + 2.0 * m, 1.52 + 2.0 * m), Color(k[3], 0.16 * late))
	c.draw_rect(Rect2(-0.42, -0.88, 0.84, 1.56), k[1])
	c.draw_rect(Rect2(-0.32, -0.78, 0.64, 1.46), Color(k[3], late))
	c.draw_rect(Rect2(-0.295, -0.755, 0.59, 1.40), k[2])
	for q: Rect2 in [Rect2(-0.21, -0.66, 0.42, 0.50), Rect2(-0.21, 0.02, 0.42, 0.50)]:
		c.draw_rect(q, k[1])
		c.draw_rect(q.grow(-0.05), k[2])
	_bola(c, Vector2(0.21, -0.07), 0.045, k[3])
	_pol(c, [Vector2(-0.30, 0.68), Vector2(0.30, 0.68), Vector2(0.62, 0.98), Vector2(-0.62, 0.98)], Color(k[3], 0.22 * late))
	for i in 3:  # peldaños que flotan
		var y := 0.76 + 0.10 * i + 0.015 * sin(t + i)
		_raya(c, Vector2(-0.26 - 0.10 * i, y), Vector2(0.26 + 0.10 * i, y), k[1], 0.05)

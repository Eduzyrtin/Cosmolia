class_name Fiesta
extends Node2D
## Los días señalados, con algo de adorno en el cielo: Navidad, Nochevieja, las
## Perseidas y las Gemínidas, y el día del primer satélite, del primer viaje de
## alguien al espacio y del primer alunizaje. Solo se mira: quien no juegue ese
## día no se pierde nada que cuente.

const DIAS: Array[Dictionary] = [  # de mes y día a mes y día
	{"clave": "navidad", "de": 1220, "a": 1230, "texto": "Navidad: hay una estrella más en el cielo"},
	{"clave": "nochevieja", "de": 1231, "a": 1231, "texto": "Nochevieja: alguien tira cohetes ahí arriba"},
	{"clave": "nochevieja", "de": 101, "a": 101, "texto": "Año nuevo: alguien tira cohetes ahí arriba"},
	{"clave": "navidad", "de": 102, "a": 106, "texto": "Navidad: hay una estrella más en el cielo"},
	{"clave": "vostok", "de": 412, "a": 412, "texto": "12 de abril: el primer viaje de alguien al espacio, en 1961"},
	{"clave": "aguila", "de": 720, "a": 720, "texto": "20 de julio: tal día como hoy se pisó la Luna, en 1969"},
	{"clave": "perseidas", "de": 811, "a": 814, "texto": "Noches de Perseidas: mira arriba"},
	{"clave": "sputnik", "de": 1004, "a": 1004, "texto": "4 de octubre: el primer satélite, en 1957"},
	{"clave": "perseidas", "de": 1212, "a": 1215, "texto": "Noches de Gemínidas: mira arriba"},
]

var _clave := ""
var _medio := Vector2.ZERO
var _t := 0.0
var _rnd := RandomNumberGenerator.new()
var _cohetes: Array[Dictionary] = []
var _falta := 1.0

## La de hoy, o {}.
static func hoy() -> Dictionary:
	var f := Momento.fecha()
	for d in DIAS:
		if f >= d["de"] and f <= d["a"]:
			return d
	return {}

static func clave() -> String:
	return hoy().get("clave", "")

func _init(medio: Vector2) -> void:
	_medio = medio
	_clave = clave()
	_rnd.randomize()
	set_process(_clave != "" and _clave != "perseidas")  # de las fugaces se encarga Fugaces

func _process(dt: float) -> void:
	_t += dt
	if _clave == "nochevieja":
		_falta -= dt
		if _falta <= 0.0:
			_falta = _rnd.randf_range(1.2, 3.4)
			_cohetes.append({"p": Vector2(_rnd.randf_range(-0.85, 0.85) * _medio.x, _rnd.randf_range(-0.80, -0.10) * _medio.y),
				"t": 0.0, "r": _rnd.randf_range(40.0, 85.0), "giro": _rnd.randf() * TAU, "n": _rnd.randi_range(14, 22)})
		for i in range(_cohetes.size() - 1, -1, -1):
			_cohetes[i]["t"] += dt
			if _cohetes[i]["t"] > 2.2:
				_cohetes.remove_at(i)
	queue_redraw()

## Por dónde va lo que cruza el cielo de lado a lado, cada `cada` segundos.
func _cruza(tarda: float, cada: float, alto: float) -> Vector2:
	var k := fposmod(_t + cada * 0.12, cada) / tarda
	return Vector2(lerpf(-1.15, 1.15, k) * _medio.x, alto * _medio.y - 26.0 * sin(clampf(k, 0.0, 1.0) * PI)) if k < 1.0 else Vector2.INF

func _draw() -> void:
	match _clave:
		"navidad":
			_estrella(Vector2((-0.60 if Nivel.n % 2 == 0 else 0.60) * _medio.x, -0.52 * _medio.y))
			var p := _cruza(26.0, 48.0, -0.72)
			if p.is_finite():
				_trineo(p)
		"nochevieja":
			for c in _cohetes:
				_petardo(c)
		"aguila":
			_aguila(Vector2((-0.56 if Nivel.n % 2 == 0 else 0.56) * _medio.x + 26.0 * sin(_t * 0.11), (-0.46 + 0.05 * sin(_t * 0.17)) * _medio.y))
		"sputnik":
			var p := _cruza(34.0, 40.0, -0.50)
			if p.is_finite():
				_sputnik(p)
		"vostok":
			var p := _cruza(38.0, 44.0, -0.50)
			if p.is_finite():
				_vostok(p)

func _luz(p: Vector2, r: float, a: float) -> void:
	draw_texture_rect(preload("res://assets/tex/suave.png"), Rect2(p - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, Color(Mallas.CREMA, a))

func _estrella(p: Vector2) -> void:
	var late := 1.0 + (0.0 if Ajustes.calma else 0.10 * sin(_t * 1.7))
	_luz(p, 74.0 * late, 0.42)
	for i in 4:
		var u := Vector2.from_angle(i * PI / 2.0)
		var largo := (46.0 if i != 1 else 92.0) * late
		draw_colored_polygon(PackedVector2Array([p + u.orthogonal() * 2.6, p + u * largo, p - u.orthogonal() * 2.6]), Color(Mallas.CREMA, 0.9))
		var v := Vector2.from_angle(i * PI / 2.0 + PI / 4.0)
		draw_colored_polygon(PackedVector2Array([p + v.orthogonal() * 2.2, p + v * 20.0 * late, p - v.orthogonal() * 2.2]), Color(Mallas.CREMA, 0.75))
	draw_circle(p, 5.2, Color("#fffaf0"), true, -1.0, true)

## Muy pequeño y muy lejos, con sus renos.
func _trineo(p: Vector2) -> void:
	var k := Color("#ffd890")
	var bota := sin(_t * 2.4) * 2.0
	p.y += bota
	for i in 22:  # el rastro
		draw_circle(p + Vector2(-20.0 - i * 6.5, 4.0 + 5.0 * sin(i * 1.7 + _t * 2.0)), 1.6 * (1.0 - i / 24.0), Color(Mallas.CREMA, 0.75 * (1.0 - i / 22.0)), true, -1.0, true)
	draw_polyline(PackedVector2Array([p + Vector2(-14, 7), p + Vector2(10, 7), p + Vector2(15, 3)]), k, 1.6, true)
	draw_colored_polygon(PackedVector2Array([p + Vector2(-13, -7), p + Vector2(-9, 3), p + Vector2(8, 3), p + Vector2(10, -3), p + Vector2(-3, -2)]), k)
	draw_circle(p + Vector2(-6, -7), 4.6, k, true, -1.0, true)   # el saco
	draw_circle(p + Vector2(3, -7), 3.0, k, true, -1.0, true)    # y quien lo lleva
	for i in 3:
		var q := p + Vector2(28.0 + i * 17.0, -1.0 - 2.4 * i + 1.5 * sin(_t * 5.0 + i))
		draw_line(p + Vector2(9, -1), q, Color(k, 0.5), 0.8, true)
		draw_line(q + Vector2(-5, 0), q + Vector2(4, 0), k, 4.2, true)
		draw_line(q + Vector2(4, -1), q + Vector2(7, -5), k, 2.2, true)
		draw_line(q + Vector2(7, -5), q + Vector2(5, -10), k, 1.0, true)
		draw_line(q + Vector2(7, -5), q + Vector2(9, -10), k, 1.0, true)
		for x: float in [-4.0, 3.0]:
			draw_line(q + Vector2(x, 1), q + Vector2(x + 3.0 * sin(_t * 9.0 + x + i), 7), k, 1.1, true)

func _petardo(c: Dictionary) -> void:
	var t: float = c["t"]
	var k := 1.0 - exp(-t * 2.6)
	var a := (1.0 - smoothstep(0.7, 2.2, t)) * (0.55 if Ajustes.calma else 1.0)
	var p: Vector2 = c["p"]
	if not Ajustes.calma:
		_luz(p, float(c["r"]) * 1.3, 0.35 * (1.0 - smoothstep(0.0, 0.5, t)))
	for i in int(c["n"]):
		var u := Vector2.from_angle(float(c["giro"]) + TAU * i / float(c["n"]))
		var r := float(c["r"]) * k * (1.0 if i % 2 == 0 else 0.66)
		var q := p + u * r + Vector2(0, 16.0 * t * t)
		draw_line(p + u * r * 0.72 + Vector2(0, 11.0 * t * t), q, Color("#ffbe63", a * 0.55), 1.3, true)
		draw_circle(q, 1.9, Color(Mallas.CREMA, a), true, -1.0, true)

## El módulo que bajó a la Luna.
func _aguila(p: Vector2) -> void:
	var osc := Color("#8f521b")
	var luz := Color("#ffe0aa")
	_luz(p, 60.0, 0.20)
	draw_set_transform(p, 0.06 * sin(_t * 0.4), Vector2.ONE * 1.15)
	for s: float in [-1.0, 1.0]:
		draw_line(Vector2(9.0 * s, 4), Vector2(20.0 * s, 19), luz, 1.5, true)
		draw_line(Vector2(9.0 * s, 10), Vector2(20.0 * s, 19), luz, 1.0, true)
		draw_line(Vector2(16.0 * s, 19), Vector2(24.0 * s, 19), luz, 2.0, true)
	draw_colored_polygon(PackedVector2Array([Vector2(-4, 11), Vector2(4, 11), Vector2(7, 18), Vector2(-7, 18)]), osc)
	draw_rect(Rect2(-13, 1, 26, 10), Color("#d99438"))
	draw_colored_polygon(PackedVector2Array([Vector2(-10, 1), Vector2(-12, -7), Vector2(-7, -14), Vector2(6, -14), Vector2(11, -7), Vector2(10, 1)]), luz)
	draw_colored_polygon(PackedVector2Array([Vector2(-7, -8), Vector2(-2, -10), Vector2(-3, -5)]), osc)
	draw_colored_polygon(PackedVector2Array([Vector2(7, -8), Vector2(2, -10), Vector2(3, -5)]), osc)
	draw_line(Vector2(4, -14), Vector2(7, -21), luz, 1.0, true)
	draw_arc(Vector2(8, -23), 3.4, 0.4, 0.4 + PI, 12, luz, 1.4, true)
	draw_set_transform(Vector2.ZERO)

func _sputnik(p: Vector2) -> void:
	var luz := Color("#ffe0aa")
	_luz(p, 34.0, 0.30)
	for i in 4:
		var u := Vector2.from_angle(PI + (i - 1.5) * 0.26)
		draw_line(p + u * 5.0, p + u * (44.0 - 5.0 * absf(i - 1.5)), Color(luz, 0.9), 1.2, true)
	draw_circle(p, 8.0, luz, true, -1.0, true)
	draw_circle(p + Vector2(2.4, -2.6), 2.6, Color("#fffaf0"), true, -1.0, true)
	var pita := fposmod(_t, 0.9) / 0.9   # bip, bip
	draw_arc(p, 12.0 + 26.0 * pita, 0.0, TAU, 40, Color(luz, 0.45 * (1.0 - pita)), 1.2, true)

func _vostok(p: Vector2) -> void:
	var luz := Color("#ffe0aa")
	_luz(p, 40.0, 0.24)
	draw_set_transform(p, -0.12)
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -8), Vector2(-17, -11), Vector2(-25, -6), Vector2(-25, 6), Vector2(-17, 11), Vector2(-8, 8)]), Color("#d99438"))
	draw_line(Vector2(-25, 0), Vector2(-31, 0), Color("#8f521b"), 7.0, true)
	draw_circle(Vector2.ZERO, 11.0, luz, true, -1.0, true)
	draw_circle(Vector2(3, -1), 3.6, Color("#8f521b"), true, -1.0, true)
	draw_circle(Vector2(3.8, -1.8), 1.7, Color("#fffaf0"), true, -1.0, true)
	for s: float in [-1.0, 1.0]:
		draw_line(Vector2(-14, 10.0 * s), Vector2(-30, 25.0 * s), Color(luz, 0.8), 1.0, true)
	draw_set_transform(Vector2.ZERO)

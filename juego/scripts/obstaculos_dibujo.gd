class_name ObstaculosDibujo
extends Node2D
## Asteroides y satélites, vistos con la lente de Escala.obstaculo(): se ven
## venir desde lejos y de cerca miden lo que ocupan. Los que van a dar contra
## la nave llevan un aro que late. Las rocas de un anillo, de lejos, se ven en
## su sitio sobre el anillo dibujado, y al acercarse pasan a la lente.

const FORMAS := 6
const LADOS := 18
const LUZ := Vector2(-0.55, -0.83)  # de dónde viene, en pantalla

var amenaza: Cuerpo      # el que va a dar, si hay alguno
var suelto: Cuerpo       # el satélite de la misión, ya en órbita
var aro: Node2D          # su marca: aparte, para que no la repinte la gama
var _suave: Texture2D = preload("res://assets/tex/suave.png")
var _formas: Array[PackedVector2Array] = []
var _vistos: Array[Array] = []   # [cuerpo, (x, y, radio), opacidad]
var _t := 0.0
var _reloj := 0.0

func _init() -> void:
	aro = Node2D.new()
	aro.z_as_relative = false
	aro.z_index = Mundo.Z_GAMA + 1
	aro.draw.connect(_pintar_aro)
	add_child(aro)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 23
	for i in FORMAS:
		var pts := PackedVector2Array()
		var f1 := rnd.randf() * TAU
		var f2 := rnd.randf() * TAU
		for k in LADOS:
			var a := TAU * k / LADOS
			var r := 1.0 + 0.09 * sin(a * 2.0 + f1) + 0.06 * sin(a * 3.0 + f2) + rnd.randf_range(-0.05, 0.05)
			pts.append(Vector2.from_angle(a) * r)
		_formas.append(pts)

func _process(dt: float) -> void:
	_reloj += dt

func actualizar(pos: Vector2, t: float, angulo: float, medio: Vector2, nave: Vector2, mundo: Mundo) -> void:
	_vistos.clear()
	_t = t
	for o in Nivel.obstaculos:
		var hacia := o.centro(t) - pos
		if o.padre != null:
			_roca_de_anillo(o, hacia, pos, angulo, medio, nave, mundo)
			continue
		if hacia.length_squared() > Escala.VER * Escala.VER:
			continue
		var v := Escala.obstaculo(hacia.rotated(-angulo), o.radio, medio, nave)
		var op := 1.0 - smoothstep(Escala.VER - 500.0, Escala.VER, hacia.length())
		_vistos.append([o, Vector3(v.x + nave.x, v.y + nave.y, v.z), op])
	if suelto != null:
		_roca_de_anillo(suelto, suelto.centro(t) - pos, pos, angulo, medio, nave, mundo)
	queue_redraw()
	aro.queue_redraw()

func _roca_de_anillo(o: Cuerpo, hacia: Vector2, pos: Vector2, angulo: float, medio: Vector2,
		nave: Vector2, mundo: Mundo) -> void:
	var astro := o.padre as Astro
	var escala := mundo.escala_de(astro)
	if escala * o.radio < 0.6:
		return
	var lejos := smoothstep(500.0, 1300.0, hacia.length())
	var v := Escala.obstaculo(hacia.rotated(-angulo), o.radio, medio, nave) + Vector3(nave.x, nave.y, 0.0)
	if lejos > 0.0:
		var q := mundo.sobre_anillo(astro, pos + hacia - astro.centro(_t))
		v = v.lerp(Vector3(q.x, q.y, maxf(o.radio * escala, 1.5)), lejos)
	_vistos.append([o, v, 1.0])

func _draw() -> void:
	for v: Array in _vistos:
		var o: Cuerpo = v[0]
		var s: Vector3 = v[1]
		var c := Vector2(s.x, s.y)
		if o.tipo == Cuerpo.SATELITE:
			_satelite(o, c, s.z, v[2])
		else:
			_asteroide(o, c, s.z, v[2])
	draw_set_transform(Vector2.ZERO)

func _pintar_aro() -> void:
	for v: Array in _vistos:
		if v[0] == amenaza:
			var s: Vector3 = v[1]
			var late := 0.65 + 0.35 * sin(_reloj * 10.0)
			aro.draw_arc(Vector2(s.x, s.y), maxf(s.z * 1.25, 9.0) + 5.0, 0.0, TAU, 40,
				Color(UiEstilo.PELIGRO, late), 2.4, true)

func _asteroide(o: Cuerpo, c: Vector2, r: float, op: float) -> void:
	var giro := o.semilla * TAU + _t * (o.semilla - 0.5) * 0.9
	var forma := _formas[int(o.semilla * 97.0) % FORMAS]
	draw_set_transform(Vector2.ZERO)
	draw_texture_rect(_suave, Rect2(c - Vector2.ONE * r * 2.4, Vector2.ONE * r * 4.8), false, Color(Mallas.CREMA, 0.10 * op))
	# borde encendido por el lado de la luz y cuerpo oscuro algo corrido
	draw_set_transform(c, giro, Vector2.ONE * maxf(r, 2.6))
	draw_colored_polygon(forma, Color(Color("#e9c48b"), op))
	if r < 4.0:
		return
	draw_set_transform(c - LUZ * r * 0.13, giro, Vector2.ONE * r * 0.87)
	draw_colored_polygon(forma, Color(Color("#8a5a2c"), op))
	draw_set_transform(c - LUZ * r * 0.30, giro, Vector2.ONE * r * 0.68)
	draw_colored_polygon(forma, Color(Color("#5a3516"), op))
	for k in 3:
		var a := o.semilla * 40.0 + k * 2.3
		var p := (Vector2.from_angle(a) * (0.28 + 0.16 * k)).rotated(giro) * r
		draw_set_transform(c + p, 0.0, Vector2.ONE * r * (0.20 - 0.04 * k))
		draw_circle(Vector2.ZERO, 1.0, Color(Color("#3a1d0a"), 0.75 * op))
		draw_circle(-LUZ * 0.35, 0.72, Color(Color("#a86423"), 0.55 * op))

func _satelite(o: Cuerpo, c: Vector2, r: float, op: float) -> void:
	draw_set_transform(c, o.semilla * TAU + _t * 0.25, Vector2.ONE * maxf(r, 4.0) / 24.0)
	var claro := Color(Color("#ffe0aa"), op)
	var medio := Color(Color("#a86423"), op)
	var osc := Color(Color("#452408"), op)
	draw_line(Vector2(-24, 0), Vector2(24, 0), claro, 1.6, true)
	for s: float in [-1.0, 1.0]:
		var x := 15.5 * s
		draw_rect(Rect2(x - 8.5, -8, 17, 16), osc)
		draw_rect(Rect2(x - 8.5, -8, 17, 16), claro, false, 1.3)
		for k in 2:
			draw_line(Vector2(x - 8.5 + 5.67 * (k + 1), -8), Vector2(x - 8.5 + 5.67 * (k + 1), 8), medio, 1.0)
		draw_line(Vector2(x - 8.5, 0), Vector2(x + 8.5, 0), medio, 1.0)
	draw_rect(Rect2(-5.5, -8.5, 11, 17), claro)
	draw_rect(Rect2(-5.5, 1, 11, 4), medio)
	draw_line(Vector2(0, -8), Vector2(0, -17), claro, 1.4, true)
	draw_arc(Vector2(0, -22), 6.0, 0.25 * PI, 0.75 * PI, 12, claro, 2.0, true)
	if fmod(_reloj + o.semilla * 3.0, 1.4) < 0.18:
		draw_circle(Vector2(0, 11), 6.0, Color(UiEstilo.PELIGRO, 0.35 * op))
		draw_circle(Vector2(0, 11), 2.4, Color(UiEstilo.PELIGRO, op))

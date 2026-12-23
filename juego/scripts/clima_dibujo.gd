class_name ClimaDibujo
extends Node2D
## Lo que se ve de Clima: rachas de viento junto al suelo, el chorro de una
## tormenta solar que cruza la pantalla y las estrellas de una lluvia, con la
## misma lente que los obstáculos (Escala.obstaculo).

const N_RACHAS := 30
const N_CHORRO := 70
const T_CAZADA := 0.45     # segundos que tarda una estrella en llegar a la nave
const R_ESTRELLA := 17.0   # m

var _clima: Clima
var _suave: Texture2D = preload("res://assets/tex/suave.png")
var _sitios := PackedVector3Array()   # (x, y, brío) de 0 a 1
var _reloj := 0.0
var _pos := Vector2.ZERO
var _t := 0.0
var _ang := 0.0
var _alto := 0.0
var _medio := Vector2(640, 360)
var _nave := Vector2.ZERO
var _fuerza := 0.0         # de la tormenta: entra y sale poco a poco

func _init(clima: Clima) -> void:
	_clima = clima
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 41
	for i in N_CHORRO:
		_sitios.append(Vector3(rnd.randf(), rnd.randf(), rnd.randf()))

func _process(dt: float) -> void:
	_reloj += dt
	_fuerza = move_toward(_fuerza, 1.0 if _clima.a_ciegas(_t) else 0.0, dt * 1.5)

func actualizar(pos: Vector2, t: float, angulo: float, alto: float, medio: Vector2, nave: Vector2) -> void:
	_pos = pos
	_t = t
	_ang = angulo
	_alto = alto
	_medio = medio
	_nave = nave
	queue_redraw()

func _draw() -> void:
	var sopla := _clima.kmh(_alto, _t)
	if absf(sopla) > 3.0:
		_rachas(sopla)
	if _fuerza > 0.0:
		_tormenta()
	for e in _clima.estrellas:
		_estrella(e)

## Van en la dirección del horizonte y se quedan atrás al subir.
func _rachas(kmh: float) -> void:
	var lado := _pos.angle() + PI / 2.0 - _ang
	var r := _medio.length()
	draw_set_transform(Vector2.ZERO, lado)
	for i in N_RACHAS:
		var s := _sitios[i]
		var x := fposmod(s.x + signf(kmh) * _reloj * (0.16 + 0.22 * s.z) * (0.4 + absf(kmh) / 60.0), 1.0)
		var y := fposmod(s.y + _alto * 0.0009 * (0.6 + 0.8 * s.z), 1.0)
		var a := 0.75 * minf(absf(kmh) / 40.0, 1.0) * sin(x * PI) * (0.35 + 0.65 * s.z)
		var largo := (80.0 + 150.0 * s.z) * signf(kmh)
		var p := Vector2((x * 2.0 - 1.0) * r, (y * 2.0 - 1.0) * r)
		var pts := PackedVector2Array()
		var tonos := PackedColorArray()
		for k in 7:
			var q := k / 6.0
			pts.append(p + Vector2(q * largo, sin(q * 5.0 + s.x * 9.0 + _reloj) * 3.5))
			tonos.append(Color(Mallas.CREMA, a * q))
		draw_polyline_colors(pts, tonos, 1.6 + 1.6 * s.z, true)
	draw_set_transform(Vector2.ZERO)

## Partículas que cruzan deprisa y un resplandor que late por donde vienen.
func _tormenta() -> void:
	var r := _medio.length()
	var hacia := Vector2.from_angle(0.45 + _clima.tormenta - _ang)
	var late := 0.75 + 0.25 * sin(_reloj * 7.0) * sin(_reloj * 2.3)
	var foco := -hacia * r * 0.95
	var tam := Vector2.ONE * r * 2.6
	draw_texture_rect(_suave, Rect2(foco - tam * 0.5, tam), false, Color(1.0, 0.86, 0.6, 0.50 * _fuerza * late))
	draw_set_transform(Vector2.ZERO, hacia.angle())
	for s in _sitios:
		var x := fposmod(s.x + _reloj * (0.9 + 1.1 * s.z), 1.0)
		var p := Vector2((x * 2.0 - 1.0) * r, (s.y * 2.0 - 1.0) * r + sin(_reloj * 3.0 + s.x * 20.0) * 10.0)
		var a := _fuerza * (0.25 + 0.6 * s.z) * sin(x * PI)
		draw_line(p, p - Vector2(40.0 + 130.0 * s.z, 0), Color(1.0, 0.92, 0.74, a * 0.45), 1.0 + 1.6 * s.z, true)
		draw_circle(p, 1.4 + 1.6 * s.z, Color(1.0, 0.96, 0.86, a), true, -1.0, true)
	draw_set_transform(Vector2.ZERO)

func _estrella(e: Clima.Estrella) -> void:
	var hacia := e.pos - _pos
	var op := 1.0 - smoothstep(Escala.VER - 500.0, Escala.VER, hacia.length())
	if op <= 0.0:
		return
	var v := Escala.obstaculo(hacia.rotated(-_ang), R_ESTRELLA, _medio, _nave)
	var c := Vector2(v.x, v.y) + _nave
	var r := maxf(v.z, 6.0) * (1.0 + 0.10 * sin(_reloj * 6.0 + e.fase))
	if e.cazada >= 0.0:
		var k := (_t - e.cazada) / T_CAZADA
		if k >= 1.0:
			return
		c = c.lerp(_nave, k * k)
		r *= 1.0 - 0.6 * k
		draw_texture_rect(_suave, Rect2(_nave - Vector2.ONE * 90.0 * k, Vector2.ONE * 180.0 * k), false,
			Color(Mallas.CREMA, 0.55 * (1.0 - k)))
	else:
		# la cola, hacia de donde viene
		var atras := (-e.vel).normalized().rotated(-_ang)
		var ancho := atras.orthogonal() * r * 0.34
		draw_polygon(PackedVector2Array([c + ancho, c + atras * r * 6.0, c - ancho]),
			PackedColorArray([Color(1.0, 0.92, 0.72, 0.55 * op), Color(1.0, 0.92, 0.72, 0.0), Color(1.0, 0.92, 0.72, 0.55 * op)]))
	draw_texture_rect(_suave, Rect2(c - Vector2.ONE * r * 3.2, Vector2.ONE * r * 6.4), false, Color(Mallas.CREMA, 0.50 * op))
	var pts := PackedVector2Array()
	for k in 10:
		pts.append(c + Vector2.from_angle(TAU * k / 10.0 - PI / 2.0 + _reloj * 0.8 + e.fase) * r * (1.0 if k % 2 == 0 else 0.45))
	draw_colored_polygon(pts, Color(1.0, 0.97, 0.88, op))

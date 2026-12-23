class_name Pajaros
extends Node2D
## Lo que vuela por el horizonte cerca de la nave: bandadas de pájaros en la
## Tierra y otras criaturas en los demás planetas (Paisaje). Con el motor
## encendido se espantan: van deprisa y suben. En metros desde el centro.

const R := FisicaCohete.R_JUEGO_T
const ANCHO := 2000.0   # al salir por un lado vuelven por el otro
const COLOR := Color("#140a04")
const LUZ := Color("#ffdf9e")
const MEDIO := Color("#c07c2e")
## [grupos, mínimo y máximo de cada uno, velocidad, tamaño, altura mínima y máxima]
const CLASES := {
	"": [0, 0, 0, 0.0, 0.0, 0.0, 0.0],
	"pajaros": [4, 4, 8, 14.0, 5.3, 62.0, 210.0],
	"mantas": [4, 1, 3, 8.0, 17.0, 90.0, 300.0],
	"medusas": [6, 2, 4, 3.0, 11.0, 70.0, 260.0],
	"cubos": [6, 2, 4, 2.4, 8.0, 80.0, 280.0],
	"luces": [4, 4, 7, 24.0, 3.0, 80.0, 260.0],
	"mariposas": [7, 2, 5, 5.0, 5.0, 40.0, 170.0],
}

var arco := 0.0         # dónde está la nave, en metros de horizonte
var susto := 0.0        # 0 en calma, 1 con el motor al lado
var clase := "pajaros"
var _t := 0.0
var _sube := 0.0
var _aves: Array[Array] = []   # [x, altura, fase, velocidad, tamaño]

func _init(que := "pajaros") -> void:
	clase = que
	var k: Array = CLASES[que]
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 31
	for b in int(k[0]):
		var x: float = ANCHO * (b + 0.3) / k[0]
		var alto := rnd.randf_range(k[5], k[6])
		var v: float = rnd.randf_range(0.78, 1.22) * k[3] * (1.0 if b % 2 == 0 else -1.0)
		for i in rnd.randi_range(k[1], k[2]):
			var tam: float = k[4] * rnd.randf_range(0.80, 1.20)
			if que == "pajaros" or que == "luces":
				# en uve, con algo de desorden
				var u := ceilf(i * 0.5) * (1.0 if i % 2 == 0 else -1.0)
				_aves.append([x - absf(u) * 15.0 * signf(v) + rnd.randf_range(-4, 4), alto + u * 8.0 + rnd.randf_range(-3, 3), rnd.randf() * TAU, v, tam])
			else:
				_aves.append([x + rnd.randfn(0.0, 90.0), alto + rnd.randfn(0.0, 34.0), rnd.randf() * TAU, v * rnd.randf_range(0.8, 1.2), tam])

func _process(dt: float) -> void:
	if not visible or _aves.is_empty():
		return
	_t += dt
	_sube = lerpf(_sube, susto, 1.0 - exp(-dt * 1.2))
	for a in _aves:
		a[0] = fposmod(a[0] + a[3] * (1.0 + 3.0 * _sube) * dt, ANCHO)
		a[2] += dt * (7.0 + 13.0 * _sube)
	queue_redraw()

func _draw() -> void:
	for a in _aves:
		var x := fposmod(a[0] - arco + ANCHO * 0.5, ANCHO) - ANCHO * 0.5
		var borde := 1.0 - smoothstep(ANCHO * 0.42, ANCHO * 0.5, absf(x))
		var ang := (x + arco) / R
		var alto: float = a[1] + _sube * 130.0 + sin(_t * 0.6 + a[2] * 0.02) * 5.0
		draw_set_transform(Vector2(sin(ang), -cos(ang)) * (R + alto), ang, Vector2(signf(a[3]), 1.0) * a[4])
		match clase:
			"mantas": _manta(a, borde)
			"medusas": _medusa(a, borde)
			"cubos": _cubo(a, borde)
			"luces": _luz(a, borde)
			"mariposas": _mariposa(a, borde)
			_: _pajaro(a, borde)

func _pajaro(a: Array, op: float) -> void:
	# planea entre tanda y tanda de aleteo
	var bate := sin(a[2]) * lerpf(smoothstep(-0.3, 0.5, sin(_t * 0.9 + a[4] * 9.0)), 1.0, _sube)
	var punta := -0.55 - 0.75 * bate
	var c := Color(COLOR, 0.92 * op)
	draw_polyline(PackedVector2Array([Vector2(-1.7, punta + 0.25), Vector2(-0.8, -0.45 - 0.35 * bate), Vector2.ZERO,
		Vector2(0.8, -0.45 - 0.35 * bate), Vector2(1.7, punta + 0.25)]), c, 0.30, true)
	draw_line(Vector2(-0.5, 0.1), Vector2(0.65, -0.02), c, 0.42, true)

## Una raya que planea, con la panza clara y una cola larga.
func _manta(a: Array, op: float) -> void:
	var bate := sin(a[2] * 0.16)
	var cola := PackedVector2Array()
	for i in 9:
		cola.append(Vector2(-0.7 - i * 0.24, 0.10 * sin(a[2] * 0.25 - i * 0.7) * i * 0.25))
	draw_polyline(cola, Color(COLOR, op), 0.05, true)
	var ala := -0.55 * bate
	draw_colored_polygon(PackedVector2Array([Vector2(1.0, 0.0), Vector2(0.1, -0.10), Vector2(-0.8, 0.02), Vector2(-0.1, 0.17)]), Color(COLOR, op))
	# el ala, en dos triángulos: al cruzar el cuerpo se queda sin grosor
	var tono := PackedColorArray([Color(COLOR, op), Color(COLOR, op), Color(COLOR, op)])
	var codo := Vector2(0.12, ala - 0.08)
	draw_primitive(PackedVector2Array([Vector2(0.62, -0.02), codo, Vector2(-0.42, 0.0)]), tono, PackedVector2Array())
	draw_primitive(PackedVector2Array([codo, Vector2(-0.38, ala * 1.7 - 0.10), Vector2(-0.42, 0.0)]), tono, PackedVector2Array())
	draw_colored_polygon(PackedVector2Array([Vector2(0.9, 0.03), Vector2(-0.1, 0.17), Vector2(-0.6, 0.05)]), Color(MEDIO, 0.75 * op))
	draw_circle(Vector2(0.72, -0.01), 0.05, Color(LUZ, op))

func _medusa(a: Array, op: float) -> void:
	var late := 0.5 + 0.5 * sin(a[2] * 0.22)
	var ancho := 0.62 + 0.14 * late
	draw_circle(Vector2(0, -0.1), 1.15, Color(MEDIO, 0.12 * op))
	for i in 5:
		var hilo := PackedVector2Array()
		for j in 7:
			hilo.append(Vector2((i - 2) * ancho * 0.36 + 0.10 * sin(a[2] * 0.2 + j * 0.9 + i), j * 0.22))
		draw_polyline(hilo, Color(MEDIO, 0.60 * op), 0.05, true)
	var casco := PackedVector2Array()
	for i in 13:
		var g := PI + PI * i / 12.0
		casco.append(Vector2(cos(g) * ancho, sin(g) * (0.78 - 0.12 * late)))
	for i in range(1, 6):
		casco.append(Vector2(lerpf(ancho, -ancho, i / 6.0), 0.09 if i % 2 == 1 else -0.02))
	draw_colored_polygon(casco, Color(Color("#8f521b").lerp(LUZ, 0.25 + 0.30 * late), 0.88 * op))
	draw_polyline(casco.slice(1, 7), Color(LUZ, 0.9 * op), 0.07, true)

func _cubo(a: Array, op: float) -> void:
	var g: float = a[2] * 0.05
	var v: Array[Vector2] = []
	for i in 6:
		v.append(Vector2.from_angle(g + TAU * i / 6.0) * 0.85)
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO, v[0], v[1], v[2]]), Color(COLOR, op))
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO, v[2], v[3], v[4]]), Color(Color("#452408"), op))
	draw_colored_polygon(PackedVector2Array([Vector2.ZERO, v[4], v[5], v[0]]), Color(MEDIO, op))
	for e: int in [0, 2, 4]:
		draw_line(Vector2.ZERO, v[e], Color(LUZ, 0.7 * op), 0.07, true)

func _luz(a: Array, op: float) -> void:
	draw_line(Vector2(-5.0, 0), Vector2.ZERO, Color(LUZ, 0.25 * op), 0.35, true)
	draw_circle(Vector2.ZERO, 1.5, Color(LUZ, 0.20 * op), true, -1.0, true)
	draw_circle(Vector2.ZERO, 0.55, Color(LUZ, op), true, -1.0, true)

func _mariposa(a: Array, op: float) -> void:
	var abre := 0.25 + 0.75 * absf(sin(a[2] * 0.7))
	for s: float in [-1.0, 1.0]:
		var ala := PackedVector2Array([Vector2.ZERO, Vector2(s * 0.95 * abre, -0.85), Vector2(s * 1.10 * abre, -0.25), Vector2(s * 0.45 * abre, 0.05), Vector2(s * 0.75 * abre, 0.55), Vector2(s * 0.30 * abre, 0.65)])
		draw_colored_polygon(ala, Color(MEDIO if s < 0.0 else Color("#eeb055"), op))
		draw_circle(Vector2(s * 0.70 * abre, -0.45), 0.14, Color(LUZ, op))
	draw_line(Vector2(0, -0.35), Vector2(0, 0.5), Color(COLOR, op), 0.14, true)

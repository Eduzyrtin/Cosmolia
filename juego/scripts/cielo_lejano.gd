class_name CieloLejano
extends Node2D
## El fondo lejano de los bocetos: campo de estrellas, bandas de polvo
## dorado, galaxias que giran, cúmulos, nebulosas, agujero negro, púlsar,
## planetas de adorno y estrellas fugaces. Cada destino tiene su propio cielo.
##
## Va en capas a distinta distancia: al viajar, las cercanas corren más.
## Coordenadas en píxeles de diseño desde el centro de la pantalla.

const ALCANCE := 1750.0   # radio cubierto: media diagonal + desplazamiento
const N_CAMPO := 6000
const HONDO := 0.55       # lo que corre cada capa respecto a la del medio
const PLANETAS := 1.45
const DELANTE := 2.1
const N_DELANTE := 420

var _suave: Texture2D = preload("res://assets/tex/suave.png")
var _rnd := RandomNumberGenerator.new()
var _buf := PackedFloat32Array()
var _nebulosas: Array = []    # [centro, radios, color, giro]
var _medio: Vector2
var _capas: Array[Node2D] = []
var _factores := PackedFloat32Array()
var _brumosos: Array[ShaderMaterial] = []  # los que apaga la bruma del horizonte
var _polvo: ShaderMaterial
var _campos: Array[MultiMeshInstance2D] = []  # estrellas repartidas por igual: se puede quitar una parte

func _init(medio: Vector2) -> void:
	_medio = medio
	_polvo = Mallas.material("polvo")
	_brumosos.append(_polvo)
	_rnd.seed = 11 + Nivel.n * 101
	var hondo := _capa(HONDO)
	for i in N_CAMPO:
		_estrella(ALCANCE, 1.5, 0.03)
	_campos.append(_soltar_polvo(hondo))
	var capa := _capa(1.0)
	_componer(capa)
	var fondo := Node2D.new()
	fondo.draw.connect(_pintar_nebulosas.bind(fondo))
	hondo.add_child(fondo)
	hondo.move_child(fondo, 0)
	_soltar_polvo(capa)
	var objetos := Node2D.new()
	objetos.draw.connect(_pintar_objetos.bind(objetos))
	capa.add_child(objetos)
	capa.add_child(Fugaces.new())
	if Fiesta.clave() != "":
		capa.add_child(Fiesta.new(medio))
	_poner_planetas(_capa(PLANETAS))
	var delante := _capa(DELANTE)
	for i in N_DELANTE:
		_estrella(ALCANCE * 1.35, 2.2, 0.16)
	_campos.append(_soltar_polvo(delante))
	aligerar()

## `viaje` = lo que se ha desplazado el cielo; `tierra` y `radio`, el disco de
## la Tierra en píxeles de pantalla.
func colocar(viaje: Vector2, tierra: Vector2, radio: float, zoom: float, aire: float) -> void:
	for i in _capas.size():
		_capas[i].position = viaje * _factores[i]
	for m in _brumosos:
		m.set_shader_parameter("centro", tierra)
		m.set_shader_parameter("radio", radio)
		m.set_shader_parameter("zoom", zoom)
		m.set_shader_parameter("aire", aire)

## Deja a la vista solo una parte de las estrellas de campo; las bandas, las
## galaxias y lo demás de la composición se quedan.
func aligerar() -> void:
	for m: MultiMeshInstance2D in _campos:
		m.multimesh.visible_instance_count = int(m.multimesh.instance_count * Fluidez.estrellas())

func _capa(factor: float) -> Node2D:
	var n := Node2D.new()
	add_child(n)
	_capas.append(n)
	_factores.append(factor)
	return n

func _soltar_polvo(capa: Node2D) -> MultiMeshInstance2D:
	var m := Mallas.multi(_buf, _polvo)
	capa.add_child(m)
	_buf = PackedFloat32Array()
	return m

## Punto de la composición del boceto (0..1 de pantalla) -> coordenadas.
func _en(fx: float, fy: float) -> Vector2:
	return Vector2(fx * 2.0 - 1.0, fy * 2.0 - 1.0) * _medio

func _punto(p: Vector2, r: float, c: Color, op: float, halo := false) -> void:
	Mallas.apuntar(_buf, Transform2D(0.0, p), Color(c, op),
		Color(r, 1.0 if halo else 0.0, _rnd.randf(), 0.45 if _rnd.randf() < 0.3 else 0.12))

func _estrella(alcance: float, tam: float, halos: float) -> void:
	_punto(Vector2.from_angle(_rnd.randf() * TAU) * sqrt(_rnd.randf()) * alcance,
		0.4 + pow(_rnd.randf(), 3.0) * tam, Mallas.chispa(_rnd), 0.25 + 0.6 * _rnd.randf(), _rnd.randf() < halos)

func _componer(capa: Node2D) -> void:
	var ancho := _medio.x * 2.0
	var giro := 0.0
	if Nivel.n == 0:
		# lo que se ve al despegar, como en el boceto 09
		_galaxia(capa, _en(0.30, 0.10), 260.0, 420, -12.0)
		_banda(_en(0.05, 0.0), _en(0.62, 0.42), 460, minf(ancho, 1280.0) * 0.065)
		_cumulo(_en(0.45, 0.06), 22.0, 70)
		_nebulosa(_en(0.72, 0.20), Vector2(150, 55), Color("#d99438"), 0.24)
		_nebulosa(_en(0.33, 0.10), Vector2(210, 62), Color("#ffe0aa"), 0.15, -12.0)
	else:
		# y en los demás, lo mismo barajado
		giro = _rnd.randf() * TAU
		var lado := 1.0 if _rnd.randf() < 0.5 else -1.0
		var g := _en(0.5 + lado * _rnd.randf_range(0.12, 0.34), _rnd.randf_range(0.10, 0.26))
		var grados := _rnd.randf_range(-35.0, 35.0)
		_galaxia(capa, g, _rnd.randf_range(200, 330), 460, grados)
		_nebulosa(g, Vector2(210, 62), Color("#ffe0aa"), 0.15, grados)
		_banda(_en(0.5 + lado * 0.45, 0.0), _en(0.5 - lado * _rnd.randf_range(0.1, 0.4), _rnd.randf_range(0.35, 0.5)),
			520, minf(ancho, 1280.0) * _rnd.randf_range(0.05, 0.08))
		_cumulo(_en(0.5 - lado * _rnd.randf_range(0.05, 0.35), _rnd.randf_range(0.05, 0.2)), 22.0, 70)
		_nebulosa(_en(0.5 - lado * _rnd.randf_range(0.15, 0.35), _rnd.randf_range(0.15, 0.35)),
			Vector2(170, 65), Color("#d99438"), 0.24, _rnd.randf_range(-30, 30))
	# y más allá, para cuando el mundo gira
	_banda(_en(0.62, 0.42), Vector2(1250, 520).rotated(giro), 620, 80.0)
	_banda(_en(0.05, 0.0), Vector2(-900, -1150).rotated(giro), 460, 80.0)
	_banda(Vector2(-1250, 150).rotated(giro), Vector2(-150, 1150).rotated(giro), 620, 90.0)
	_banda(Vector2(350, -1350).rotated(giro), Vector2(1350, -420).rotated(giro), 520, 75.0)
	for g: Array in [[Vector2(940, -760), 250.0, 420, 18.0], [Vector2(-930, 420), 230.0, 400, 34.0],
			[Vector2(420, 980), 260.0, 420, -20.0], [Vector2(-320, -1080), 170.0, 300, 24.0],
			[Vector2(1080, 260), 120.0, 220, 40.0]]:
		_galaxia(capa, (g[0] as Vector2).rotated(giro), g[1], g[2], g[3] + rad_to_deg(giro))
	for c: Vector2 in [Vector2(-900, -520), Vector2(760, 420), Vector2(-420, 760),
			Vector2(240, -900), Vector2(1200, -120), Vector2(-1150, 820)]:
		_cumulo(c.rotated(giro), _rnd.randf_range(18, 26), 60)
	for m: Array in [[Vector2(900, -720), Vector2(230, 80), "#ffe0aa", 0.13, 18.0],
			[Vector2(-900, 430), Vector2(220, 80), "#ffe0aa", 0.13, 34.0],
			[Vector2(430, 960), Vector2(230, 80), "#ffe0aa", 0.13, -20.0],
			[Vector2(620, 560), Vector2(220, 90), "#d99438", 0.20, 0.0],
			[Vector2(-760, -760), Vector2(240, 90), "#d99438", 0.20, 0.0],
			[Vector2(160, -820), Vector2(180, 75), "#a4524a", 0.20, 0.0],
			[Vector2(-560, 900), Vector2(190, 75), "#a4524a", 0.20, 0.0],
			[Vector2(1180, 60), Vector2(170, 70), "#a4524a", 0.18, 0.0]]:
		_nebulosa((m[0] as Vector2).rotated(giro), m[1], Color(String(m[2])), m[3], m[4] + rad_to_deg(giro))

func _banda(a: Vector2, b: Vector2, n: int, ancho: float) -> void:
	var d := b - a
	var nor := d.orthogonal().normalized()
	var cumulos: Array[Vector2] = []
	for i in 9:
		cumulos.append(Vector2(_rnd.randf(), _rnd.randfn(0.0, 0.26)))
	for i in n:
		var t := pow(_rnd.randf(), 0.9)
		var cerca := cumulos[0]
		for c in cumulos:
			if absf(c.x - t) < absf(cerca.x - t):
				cerca = c
		var fuera := _rnd.randfn(0.0, 1.0) * 0.45 + cerca.y * (0.9 - 0.5 * _rnd.randf())
		var p := a + d * t + nor * fuera * ancho
		if _rnd.randf() < 0.06:
			p += Vector2(_rnd.randfn(0.0, ancho * 1.7), _rnd.randfn(0.0, ancho * 1.7))
		_punto(p, 0.45 + pow(_rnd.randf(), 2.6) * 2.3, Mallas.chispa(_rnd),
			0.5 + 0.5 * _rnd.randf(), _rnd.randf() < 0.10)

## Núcleo denso y dos brazos; gira como un disco visto de lado.
func _galaxia(capa: Node2D, c: Vector2, radio: float, n: int, grados: float) -> void:
	var buf := PackedFloat32Array()
	for i in n:
		var p := Vector2.from_angle(_rnd.randf() * TAU) * absf(_rnd.randfn(0.0, radio * 0.24))
		var tam := 0.5 + _rnd.randf() * 1.4
		var tinte := Mallas.CHISPAS[_rnd.randi() % 2]
		if i > n * 0.22:
			var t := pow(_rnd.randf(), 0.85)
			p = Vector2.from_angle((i % 2) * PI + t * 3.8) * radio * 1.5 * (0.10 + 0.95 * t) \
				+ Vector2(_rnd.randfn(0.0, radio * 0.07), _rnd.randfn(0.0, radio * 0.07))
			tam = 0.4 + pow(_rnd.randf(), 2.4) * 1.8
			tinte = Mallas.chispa(_rnd)
		Mallas.apuntar(buf, Transform2D.IDENTITY, Color(tinte, 0.4 + 0.6 * _rnd.randf()),
			Color(p.length(), p.angle(), tam, _rnd.randf()))
	var m := Mallas.material("galaxia")
	m.set_shader_parameter("vuelta", 0.030 * (1.0 if _rnd.randf() < 0.5 else -1.0))
	_brumosos.append(m)
	var nodo := Mallas.multi(buf, m)
	nodo.position = c
	nodo.rotation = deg_to_rad(grados)
	capa.add_child(nodo)

func _cumulo(c: Vector2, r: float, n: int) -> void:
	for i in n:
		_punto(c + Vector2(_rnd.randfn(0.0, r * 0.5), _rnd.randfn(0.0, r * 0.5)),
			0.4 + _rnd.randf() * 1.2, Mallas.chispa(_rnd), 0.5 + 0.5 * _rnd.randf())
	_nebulosa(c, Vector2(r, r) * 1.7, Mallas.CREMA, 0.10)

func _nebulosa(c: Vector2, radios: Vector2, color: Color, op: float, grados := 0.0) -> void:
	_nebulosas.append([c, radios, Color(color, op), deg_to_rad(grados)])

func _pintar_nebulosas(l: Node2D) -> void:
	for n: Array in _nebulosas:
		var r: Vector2 = n[1] * 1.35  # la mancha suave se apaga antes del borde
		l.draw_set_transform(n[0], n[3])
		l.draw_texture_rect(_suave, Rect2(-r, r * 2.0), false, n[2])
	l.draw_set_transform(Vector2.ZERO)

## Planetas de adorno: uno a la vista al despegar, con una luna dándole
## vueltas, y el resto repartidos por donde el cielo irá pasando.
func _poner_planetas(capa: Node2D) -> void:
	var lado := -1.0 if Nivel.n % 2 == 1 else 1.0
	var sitios: Array[Vector3] = [Vector3(lado * _medio.x * _rnd.randf_range(0.52, 0.70),
		-_medio.y * _rnd.randf_range(0.16, 0.34), _rnd.randf_range(34, 46))]
	var a := _rnd.randf() * TAU
	for i in 6:
		a += TAU / 6.0 * _rnd.randf_range(0.75, 1.2)
		var p := Vector2.from_angle(a) * _rnd.randf_range(720, 1500)
		sitios.append(Vector3(p.x, p.y, _rnd.randf_range(18, 40) if i % 3 != 0 else _rnd.randf_range(80, 130)))
	for i in sitios.size():
		var s := sitios[i]
		var p := _planeta(capa, Vector2(s.x, s.y), s.z, i % 2 == 0)
		if i % 2 == 0:
			var vueltas := Orbita.new()
			vueltas.radio = s.z * _rnd.randf_range(2.6, 3.2)
			vueltas.ladeo = _rnd.randf_range(-0.5, 0.5)
			vueltas.fase = _rnd.randf() * TAU
			p.add_child(vueltas)
			_planeta(vueltas, Vector2.ZERO, maxf(s.z * 0.13, 3.5), false, true)

func _planeta(capa: Node2D, p: Vector2, r: float, rayado: bool, luna := false) -> Node2D:
	const TONOS: Array[Array] = [["#d99438", "#6d3c13"], ["#c98a5a", "#5a2a1a"], ["#a4524a", "#3f1714"],
		["#e2bd80", "#8f521b"], ["#b09a78", "#4a3826"]]
	var m := Mallas.material("planeta_fondo")
	var t: Array = TONOS[_rnd.randi() % TONOS.size()] if not luna else TONOS[4]
	var claro := Color(String(t[0]))
	var osc := Color(String(t[1]))
	m.set_shader_parameter("claro", Vector3(claro.r, claro.g, claro.b) * 0.78)
	m.set_shader_parameter("oscuro", Vector3(osc.r, osc.g, osc.b) * 0.78)
	m.set_shader_parameter("bandas", _rnd.randf_range(9.0, 17.0) if rayado else 0.0)
	m.set_shader_parameter("aro", 1.0 if rayado and _rnd.randf() < 0.65 else 0.0)
	m.set_shader_parameter("ladeo", _rnd.randf_range(-0.55, 0.55))
	m.set_shader_parameter("semilla", _rnd.randf() * 10.0)
	_brumosos.append(m)
	var nodo := Node2D.new()
	nodo.position = p
	var malla := Mallas.pieza(Mallas.cuadro(), m)
	malla.scale = Vector2.ONE * r * 2.5
	nodo.add_child(malla)
	capa.add_child(nodo)
	return nodo

## Una luna de adorno alrededor de su planeta: pasa por delante y por detrás.
class Orbita extends Node2D:
	var radio := 80.0
	var ladeo := 0.0
	var fase := 0.0
	func _process(dt: float) -> void:
		fase += dt * 0.12
		position = (Vector2(cos(fase), sin(fase) * 0.26) * radio).rotated(ladeo)
		show_behind_parent = sin(fase) < 0.0

static func _arco(rx: float, ry: float, desde: float, hasta: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 65:
		var a := lerpf(desde, hasta, i / 64.0)
		out.append(Vector2(cos(a) * rx, sin(a) * ry))
	return out

func _halo(l: Node2D, r: float, op: float, color := Mallas.CREMA) -> void:
	l.draw_texture_rect(_suave, Rect2(-r, -r, r * 2.0, r * 2.0), false, Color(color, op))

func _pintar_objetos(l: Node2D) -> void:
	_agujero_negro(l, _en(0.30, 0.52), 7.0)
	_agujero_negro(l, Vector2(700, 900), 9.0)
	_pulsar(l, Vector2(-620, -560), 3.0)
	_pulsar(l, Vector2(980, 620), 3.0)
	l.draw_set_transform(Vector2.ZERO)

func _agujero_negro(l: Node2D, c: Vector2, r: float) -> void:
	l.draw_set_transform(c, deg_to_rad(-14.0))
	_halo(l, r * 3.4, 0.16)
	var anillo := _arco(r * 2.6, r * 0.8, 0.0, TAU)
	l.draw_polyline(anillo, Color("#ffdf9e", 0.16), 4.5, true)
	l.draw_polyline(anillo, Color("#fff7e2", 0.8), 1.2, true)
	l.draw_circle(Vector2.ZERO, r * 0.85, Color("#020101"), true, -1.0, true)

func _pulsar(l: Node2D, c: Vector2, r: float) -> void:
	l.draw_set_transform(c, deg_to_rad(12.0))
	for s: float in [-1.0, 1.0]:
		l.draw_colored_polygon(PackedVector2Array([Vector2.ZERO, Vector2(-r * 0.5, s * r * 7.0),
			Vector2(r * 0.5, s * r * 7.0)]), Color("#ffdf9e", 0.10))
	_halo(l, r * 3.4, 0.5)
	l.draw_arc(Vector2.ZERO, r * 2.2, 0.0, TAU, 32, Color("#ffcf7d", 0.35), 0.8, true)
	l.draw_arc(Vector2.ZERO, r * 3.6, 0.0, TAU, 40, Color("#ffcf7d", 0.2), 0.7, true)
	l.draw_circle(Vector2.ZERO, r, Color("#fff7e2"), true, -1.0, true)

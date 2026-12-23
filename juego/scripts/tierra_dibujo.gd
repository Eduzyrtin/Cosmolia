class_name TierraDibujo
extends Node2D
## El planeta de salida pintado: disco redondo, bancos de nubes, bruma del
## horizonte, lo que crece en él, lo que vuela y lo que flota. Cómo es cada uno
## lo dice Paisaje; la Tierra cambia además con la hora y la estación (Momento).
## Todo en metros desde su centro; mundo.gd le da el tamaño y el sitio. La
## plataforma de lanzamiento está en lo alto (-y).

const R := FisicaCohete.R_JUEGO_T

var _disco: ShaderMaterial
var _tiras: Array[ShaderMaterial] = []
var _nubes: ShaderMaterial
var _bruma: MeshInstance2D
var _suelo: Node2D      # plataforma y matas altas: solo se ven de cerca
var _matas: Array[Sprite2D] = []
var _mata_mat: ShaderMaterial
var _luciernagas: ShaderMaterial
var _pajaros: Pajaros
var _rafaga := 0.0      # lo que el motor agita el campo (0..1)
var cual := 0           # el de Paisaje.LISTA que está pintado; -1, uno propio
var huella := ""          # y cuál es exactamente (Paisaje.huella)
var _mece := 1.0        # lo que el viento mueve lo que crece
var _dia := 0.0         # en la Tierra: lo de día que es
var _estacion := Momento.VERANO

func _init() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 12
	cual = -1 if Paisaje.propio() else Paisaje.cual()
	huella = Paisaje.huella()
	var p := Paisaje.datos()
	var tex: String = "res://assets/tex/%s_" % p["tex"]
	_mece = p["viento"]
	if cual == 0:
		_dia = Momento.dia()
		_estacion = Momento.estacion()
	_nubes = Mallas.material("nubes_atlas")
	_nubes.set_shader_parameter("dia", _dia)
	var nubes := Mallas.multi(_repartir_nubes(rnd, p["nubes"]), _nubes, preload("res://assets/tex/nubes_atlas.png"))
	nubes.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(nubes)
	_bruma = Mallas.pieza(Mallas.corona(R, PackedVector3Array([Vector3(-4, 0, 0.20),
		Vector3(30, 0, 0.40), Vector3(62, 0, 0.44), Vector3(92, 0, 0.27),
		Vector3(122, 0, 0.09), Vector3(160, 0, 0.0)]), 1.0, 720, Mallas.CREMA, 0.30))
	add_child(_bruma)
	_tira(load(tex + "lejos.png"), 180.0)
	_disco = Mallas.material("tierra_pintada")
	_disco.set_shader_parameter("R", R)
	_disco.set_shader_parameter("suelo", p["suelo"])
	_tenir(_disco)
	var disco := Mallas.pieza(Mallas.cuadro(), _disco)
	disco.scale = Vector2.ONE * R * 1.01
	add_child(disco)
	_tira(load(tex + "cerca.png"), 176.0)
	_suelo = Node2D.new()
	_suelo.draw.connect(_pintar_plataforma)
	add_child(_suelo)
	_mata_mat = Mallas.material("flora_tira")
	_mata_mat.set_shader_parameter("viento", 0.004 * _mece)
	_tenir(_mata_mat)
	_mata_mat.set_shader_parameter("grano", 1.0 / 720.0)
	for m in 2:
		var s := Sprite2D.new()
		s.texture = load(tex + "alta.png")
		s.region_enabled = true
		s.region_rect = Rect2(m * 512, 0, 512, 720)
		s.offset = Vector2(0, -352)  # la base de los tallos, en el origen
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.material = _mata_mat
		_suelo.add_child(s)
		_matas.append(s)
	_luciernagas = Mallas.material("luciernagas")
	_luciernagas.set_shader_parameter("R", R)
	var motas: int = p["motas"]
	if cual == 0:
		motas = [Paisaje.CAE, Paisaje.LUCIERNAGAS, Paisaje.LUCIERNAGAS, Paisaje.HOJAS][_estacion]
	_luciernagas.set_shader_parameter("modo", motas)
	_luciernagas.set_shader_parameter("dia", _dia)
	var buf := PackedFloat32Array()
	for i in 90 if motas == Paisaje.LUCIERNAGAS else (130 if motas == Paisaje.HOJAS else 240):
		Mallas.apuntar(buf, Transform2D.IDENTITY, Color(Mallas.CHISPAS[rnd.randi() % 3], 1.0),
			Color(rnd.randf(), pow(rnd.randf(), 1.6), rnd.randf_range(1.0, 2.0), rnd.randf()))
	_suelo.add_child(Mallas.multi(buf, _luciernagas))
	_pajaros = Pajaros.new(p["vuela"])
	add_child(_pajaros)

## La luz del día y, en invierno, la nieve.
func _tenir(m: ShaderMaterial) -> void:
	m.set_shader_parameter("dia", _dia)
	m.set_shader_parameter("nieve", 1.0 if cual == 0 and _estacion == Momento.INVIERNO else 0.0)
	m.set_shader_parameter("seco", 1.0 if cual == 0 and _estacion == Momento.OTONO else 0.0)

## Siluetas del campo: una corona con la textura repetida doce veces.
## `linea` = fila de la textura que cae justo sobre la superficie.
func _tira(tex: Texture2D, linea: float) -> void:
	var k := TAU * R / (12.0 * 2048.0)
	var niveles := PackedVector3Array([Vector3((linea - 191.0) * k, 191.0 / 192.0, 1),
		Vector3((linea - 1.0) * k, 1.0 / 192.0, 1)])
	var mat := Mallas.material("flora_tira")
	var m := Mallas.pieza(Mallas.corona(R, niveles, 12.0, 720), mat, tex)
	m.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	m.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_tenir(mat)
	mat.set_shader_parameter("viento", 0.0016 * _mece)
	_tiras.append(mat)
	add_child(m)

func _nube(buf: PackedFloat32Array, rnd: RandomNumberGenerator, x: float, alto: float,
		radio: float, celda: int, op := 1.0, estira := Vector2.ONE) -> void:
	var a := x / R
	var k := radio / 110.0  # las masas del atlas tienen 110 px de radio
	var t := Transform2D(a, Vector2(256, 160) * estira * k, 0.0, Vector2(0, -(R + alto)).rotated(a))
	Mallas.apuntar(buf, t, Color.WHITE, Color(celda, -1.0 if rnd.randf() < 0.5 else 1.0,
		rnd.randf(), op))

func _repartir_nubes(rnd: RandomNumberGenerator, como: Array) -> PackedFloat32Array:
	var torres: int = como[0]
	var estira := Vector2(como[3], como[4])
	var buf := PackedFloat32Array()
	var vuelta := TAU * R
	# torres altas (boceto 08), sin tapar la vertical de despegue
	for i in torres:
		var x := (i + rnd.randf_range(0.1, 0.9)) / torres * vuelta
		var lado := minf(x, vuelta - x)
		if lado > 700.0:
			_nube(buf, rnd, x, rnd.randf_range(330, 900), rnd.randf_range(46, 125), 8 + rnd.randi() % 4, como[1], estira)
	for n: Vector3 in [Vector3(-255, 760, 100), Vector3(270, 720, 92), Vector3(-150, 1010, 74),
			Vector3(330, 960, 128), Vector3(-520, 940, 120), Vector3(610, 700, 70)]:
		if torres > 0:
			_nube(buf, rnd, n.x, n.y, n.z, 8 + rnd.randi() % 4, como[1], estira)
	# mar de nubes del horizonte (boceto 09): grupos con claros entre medias
	for capa in 2:
		var x := 0.0
		while x < vuelta:
			var grupo := rnd.randi_range(3, 7) if capa == 0 else rnd.randi_range(1, 4)
			for i in grupo:
				var arco := sin(PI * (i + 0.5) / grupo)
				var alto := (104.0 if capa == 0 else 150.0) + arco * 11.0 + rnd.randfn(0.0, 12.0)
				var r := (72.0 if capa == 0 else 44.0) * rnd.randf_range(0.50, 1.02) * (0.55 + 0.45 * arco)
				_nube(buf, rnd, x, alto, r, rnd.randi() % 8, como[2], estira)
				x += r * estira.x * rnd.randf_range(1.5, 2.3)
			x += rnd.randf_range(60, 260) if capa == 0 else rnd.randf_range(260, 900)
	return buf

func _pintar_plataforma() -> void:
	var y := -R
	_suelo.draw_colored_polygon(PackedVector2Array([Vector2(-84, y + 15), Vector2(-56, y + 0.5),
		Vector2(56, y + 0.5), Vector2(84, y + 15)]), Color("#2b1a0d"))
	_suelo.draw_line(Vector2(-56, y + 1), Vector2(56, y + 1), Color("#6d3c13"), 1.6, true)
	for i in 9:
		var p := Vector2(-76 + i * 19, y + (8.5 if i == 0 or i == 8 else 3.5))
		_suelo.draw_circle(p, 6.0, Color("#ffcf7d", 0.17), true, -1.0, true)
		_suelo.draw_circle(p, 2.1, Color("#ffdf9e", 0.95), true, -1.0, true)

## La llama enciende las nubes que tiene cerca. `llama` en píxeles de pantalla.
func alumbrar(llama: Vector2, zoom: float, fuerza: float) -> void:
	_nubes.set_shader_parameter("llama", llama)
	_nubes.set_shader_parameter("alcance", 210.0 * zoom)
	_nubes.set_shader_parameter("fuego", fuerza)

## Lo que vive alrededor de la nave: la sigue por el horizonte. `motor` = lo
## que atruena cerca del suelo: espanta a los pájaros y agita el campo.
func vivir(ang: float, motor: float) -> void:
	_rafaga = lerpf(_rafaga, motor, 0.04)
	_luciernagas.set_shader_parameter("arco", ang * R)
	_luciernagas.set_shader_parameter("susto", _rafaga)
	_mata_mat.set_shader_parameter("viento", (0.004 + 0.010 * _rafaga) * _mece)
	for t in _tiras:
		t.set_shader_parameter("viento", (0.0016 + 0.004 * _rafaga) * _mece)
	_pajaros.arco = ang * R
	_pajaros.susto = _rafaga

## Las matas altas enmarcan la pantalla: su sitio depende del ancho.
func encuadrar(medio: Vector2) -> void:
	var apaisado := medio.x > medio.y
	_poner_mata(0, -medio.x + (34.0 if apaisado else 26.0), 0.66 if apaisado else 0.92)
	_poner_mata(1, medio.x - (30.0 if apaisado else 6.0), 0.44 if apaisado else 0.52)

func _poner_mata(i: int, x: float, tam: float) -> void:
	var a := x / R
	_matas[i].position = Vector2(0, -(R - 6.0)).rotated(a)
	_matas[i].rotation = a
	_matas[i].scale = Vector2.ONE * tam

func ver(radio: float) -> void:
	var s := radio / R
	scale = Vector2.ONE * s
	var lejos := 1.0 - smoothstep(0.10, 0.55, s)
	_disco.set_shader_parameter("lejos", lejos)
	_nubes.set_shader_parameter("opacidad", smoothstep(0.018, 0.09, s))
	_bruma.modulate.a = 1.0 - 0.55 * lejos
	for t in _tiras:
		t.set_shader_parameter("opacidad", 1.0 - lejos)
	_suelo.modulate.a = smoothstep(0.35, 0.75, s)
	_suelo.visible = s > 0.35
	_pajaros.modulate.a = _suelo.modulate.a
	_pajaros.visible = _suelo.visible

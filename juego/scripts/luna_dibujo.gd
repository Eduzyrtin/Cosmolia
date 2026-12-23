class_name LunaDibujo
extends Node2D
## Una luna pintada: disco redondo con cráteres planos, zonas de aterrizaje
## con su fila de luces y, asomando por detrás del borde, colinas, rocas,
## masas de polvo (boceto 11) y una base. En metros desde su centro; el borde
## del disco es la superficie de contacto y todo lo que sobresale es paisaje
## del fondo: no choca con nada.

const T_BANDERA := 2.0      # segundos que tarda en quedar plantada
const X_BANDERA := 60.0     # m a un lado de la nave en que se planta
const MASTIL := 40.0
const TELA := Vector2(28, 18)

var _astro: Astro
var _disco: ShaderMaterial
var _polvo: ShaderMaterial
var _luces: Node2D
var _paisaje: Node2D
var _vivo: Node2D           # lo que se mueve en la base
var _bandera: Node2D
var _telas: Node2D          # las banderas, con sus colores: la gama no las toca
var _viejas: Array = []     # las de otros vuelos (Banderas.en)
var _recuerdos: Node2D      # huellas, cráteres y carga de otros vuelos
var _quedan: Array = []     # (Recuerdos.en)
var _suyo: Array[CaracterDibujo] = []   # lo que tiene de particular este mundo
var _cola: Node2D
var _encargo: Encargo       # si su baliza está aquí
var _sitio: Node2D          # lo que hay en ella
var _flora: ShaderMaterial  # lo que crece en su sistema, asomando tras las colinas
var _colinas: Array[Array] = []   # [perfil, tinte]
var _rocas: Array[Array] = []     # [sitio, tamaño, forma]
var _base := INF            # dónde está la base (rad), si hay
var _deposito := INF        # y el depósito de las lunas de paso
var _t := 0.0
var _plantada := -1.0       # segundos desde que se empezó a plantar

func _init(astro: Astro, destino := true) -> void:
	_astro = astro
	var r_astro := astro.radio
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 71 + int(r_astro)
	if astro.cola:
		_cola = Mallas.pieza(Mallas.cuadro(), Mallas.material("cola"))
		_cola.scale = Vector2(9.0, 2.6) * r_astro
		add_child(_cola)
	if destino and Nivel.encargo != null and Nivel.encargo.con_baliza():
		_encargo = Nivel.encargo
	_levantar_paisaje(rnd, destino)
	if destino and not Paisaje.en_la_tierra():
		_plantar(Paisaje.datos())
	_paisaje = Node2D.new()
	_paisaje.draw.connect(_pintar_paisaje)
	add_child(_paisaje)
	if astro.caracter != "":
		_suyo.append(CaracterDibujo.new(astro, false))
		add_child(_suyo[0])
	_vivo = Node2D.new()
	_vivo.draw.connect(_pintar_vivo)
	add_child(_vivo)
	var buf := PackedFloat32Array()
	var a := 0.0
	while a < TAU - 0.05:
		var r := rnd.randf_range(20, 46)
		var k := r / 110.0
		var t := Transform2D(a, Vector2(256, 160) * k, 0.0,
			Vector2(0, -(r_astro + r * rnd.randf_range(0.02, 0.30))).rotated(a))
		var op := rnd.randf_range(0.75, 1.0)
		if astro.zona_en(t.origin) >= 0:
			op *= 0.25  # que no tape las luces
		elif absf(angle_difference(t.origin.angle(), _base)) * r_astro < 90.0:
			op *= 0.30  # ni la base
		Mallas.apuntar(buf, t, Color.WHITE, Color(12 + rnd.randi() % 4,
			-1.0 if rnd.randf() < 0.5 else 1.0, rnd.randf(), op))
		a += r * rnd.randf_range(1.3, 3.4) / r_astro
	_polvo = Mallas.material("nubes_atlas")
	var polvo := Mallas.multi(buf, _polvo, preload("res://assets/tex/nubes_atlas.png"))
	polvo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(polvo)
	_disco = Mallas.material("luna_pintada")
	_disco.set_shader_parameter("R", r_astro)
	_disco.set_shader_parameter("tono", Vector3(astro.tono.r, astro.tono.g, astro.tono.b))
	_disco.set_shader_parameter("crateres", astro.crateres)
	_disco.set_shader_parameter("bandas", 1.0 if astro.anillo != Vector2.ZERO else 0.0)
	var disco := Mallas.pieza(Mallas.cuadro(), _disco)
	disco.scale = Vector2.ONE * r_astro * 1.02
	add_child(disco)
	if astro.caracter != "":
		_suyo.append(CaracterDibujo.new(astro, true))
		add_child(_suyo[1])
	_recuerdos = Node2D.new()
	_recuerdos.draw.connect(_pintar_recuerdos)
	add_child(_recuerdos)
	_luces = Node2D.new()
	_luces.draw.connect(_pintar_zonas)
	add_child(_luces)
	if _encargo != null:
		_sitio = Node2D.new()
		_sitio.draw.connect(_pintar_sitio)
		add_child(_sitio)
	_bandera = Node2D.new()
	_bandera.draw.connect(_pintar_bandera)
	add_child(_bandera)
	if not Tutorial.activo:
		_viejas = Banderas.en(astro)
		_quedan = Recuerdos.en(astro)
	_telas = Node2D.new()
	_telas.z_as_relative = false
	_telas.z_index = Mundo.Z_GAMA + 1
	_telas.draw.connect(_pintar_telas)
	add_child(_telas)

## Lo mismo que crece en el planeta de salida, más bajo: son del mismo sistema.
func _plantar(como: Dictionary) -> void:
	const TAM := 0.62
	var vueltas := maxf(roundf(TAU * _astro.radio / (2048.0 * TAM)), 1.0)
	_flora = Mallas.material("flora_tira")
	_flora.set_shader_parameter("viento", 0.0016 * float(como["viento"]))
	var m := Mallas.pieza(Mallas.corona(_astro.radio, PackedVector3Array([Vector3(-12.0 * TAM, 191.0 / 192.0, 1),
		Vector3(177.0 * TAM, 1.0 / 192.0, 1)]), vueltas, 360), _flora, load("res://assets/tex/%s_lejos.png" % como["tex"]))
	m.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	m.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_flora.set_shader_parameter("claro", 1.0)
	add_child(m)

func _libre(a: float, margen: float) -> bool:
	for z in _astro.zonas:
		if absf(angle_difference(a, z.x)) * _astro.radio < z.y * 0.5 + margen:
			return false
	return true

func _levantar_paisaje(rnd: RandomNumberGenerator, destino: bool) -> void:
	var r := _astro.radio
	if not destino:
		_deposito = rnd.randf() * TAU - PI
	elif r >= 300.0:
		for z in _astro.zonas:
			for s: float in [1.0, -1.0]:
				var a := z.x + s * (z.y * 0.5 + 74.0) / r
				if _base == INF and _libre(a, 66.0) and (_encargo == null
						or absf(angle_difference(a, _encargo.ang)) * r > 130.0):
					_base = wrapf(a, -PI, PI)
	# colinas: lomas anchas y bajas, más altas en las lunas grandes
	var alto := 30.0 * sqrt(r / 512.0)
	for fila in 2:
		var a := rnd.randf() * 0.4
		while a < TAU:
			var medio := rnd.randf_range(50, 150) / r * (1.3 if fila == 0 else 0.8)
			var h := alto * rnd.randf_range(0.45, 1.25) * (1.0 if fila == 0 else 0.55)
			var f := rnd.randf() * 9.0
			var perfil := PackedVector2Array()
			for i in 25:
				var k := i / 24.0
				var loma := pow(sin(k * PI), 1.4) * (1.0 + 0.22 * sin(k * 9.0 + f) + 0.10 * sin(k * 23.0 + f * 2.0))
				var b := a + (k * 2.0 - 1.0) * medio
				# baja donde hay luces, para que se vea la zona
				perfil.append(Vector2.from_angle(b) * (r - 3.0 + h * loma * (1.0 if _libre(b, 26.0) else 0.25)))
			_colinas.append([perfil, 0.30 if fila == 0 else 0.44])
			a += medio * rnd.randf_range(1.2, 3.0)
	for i in int(TAU * r / 62.0):
		var b := rnd.randf() * TAU
		if not _libre(b, 14.0) or absf(angle_difference(b, _base)) * r < 70.0:
			continue
		var forma := PackedVector2Array()
		for k in 9:
			forma.append(Vector2.from_angle(TAU * k / 9.0) * rnd.randf_range(0.75, 1.12))
		_rocas.append([b, 2.2 + pow(rnd.randf(), 2.5) * 10.0, forma])

func _tinte(k: float) -> Color:
	var t := _astro.tono
	return Color(t.r * k, t.g * k * 0.88, t.b * k * 0.74)

## Pone el lápiz de pie en un sitio de la superficie: -y es hacia arriba.
func _de_pie(l: Node2D, a: float, tam := Vector2.ONE, x := 0.0) -> void:
	var b := a + x / _astro.radio
	l.draw_set_transform(Vector2.from_angle(b) * _astro.radio, b + PI / 2.0, tam)

func _pintar_paisaje() -> void:
	var l := _paisaje
	for c in _colinas:
		var perfil: PackedVector2Array = c[0]
		var cara := perfil.duplicate()
		cara.append(perfil[-1].normalized() * (_astro.radio - 12.0))
		cara.append(perfil[0].normalized() * (_astro.radio - 12.0))
		if Geometry2D.triangulate_polygon(cara).size() > 0:
			l.draw_colored_polygon(cara, _tinte(c[1]))
		l.draw_polyline(perfil, _tinte(c[1] + 0.26), 1.3, true)
	for p in _rocas:
		var tam: float = p[1]
		_de_pie(l, p[0], Vector2.ONE * tam)
		l.draw_colored_polygon(p[2], _tinte(0.40))
		l.draw_set_transform_matrix(Transform2D(p[0] + PI / 2.0, Vector2.ONE * tam * 0.72, 0.0,
			Vector2.from_angle(p[0]) * (_astro.radio + tam * 0.22)))
		l.draw_colored_polygon(p[2], _tinte(0.70))
	if _base != INF:
		_pintar_base(l)
	if _deposito != INF:
		_de_pie(l, _deposito)
		var osc := Color("#3a2412")
		l.draw_line(Vector2(-13, 0), Vector2(-13, -9), osc, 2.4, true)
		l.draw_line(Vector2(13, 0), Vector2(13, -9), osc, 2.4, true)
		l.draw_line(Vector2(-13, -15), Vector2(13, -15), Color("#c98f4a"), 15.0, true)
		for s: float in [-1.0, 1.0]:
			l.draw_circle(Vector2(13.0 * s, -15), 7.5, Color("#c98f4a"), true, -1.0, true)
		l.draw_line(Vector2(-15, -19), Vector2(15, -19), Color("#ffe0aa"), 2.2, true)
		l.draw_line(Vector2(0, -22), Vector2(0, -7), osc, 3.0, true)
		l.draw_line(Vector2(24, 0), Vector2(24, -30), osc, 1.8, true)
	l.draw_set_transform(Vector2.ZERO)

## Dos cúpulas con las luces dadas, placas solares y una antena.
func _pintar_base(l: Node2D) -> void:
	var osc := Color("#4a2f18")
	var luz := Color("#ffe9b8")
	_de_pie(l, _base)
	l.draw_line(Vector2(-22, -4), Vector2(26, -4), osc, 9.0)
	for c: Vector2 in [Vector2(-22, 21), Vector2(24, 14)]:
		var cupula := PackedVector2Array()
		for i in 17:
			cupula.append(Vector2(c.x, 0) + Vector2.from_angle(PI + PI * i / 16.0) * c.y)
		l.draw_colored_polygon(cupula, Color("#8f6536"))
		l.draw_polyline(cupula.slice(1, 9), Color("#f0cd90"), 1.8, true)
		for i in 3:
			var p := Vector2(c.x + (i - 1) * c.y * 0.5, -c.y * 0.36)
			l.draw_circle(p, c.y * 0.30, Color(luz, 0.16), true, -1.0, true)
			l.draw_circle(p, c.y * 0.13, luz, true, -1.0, true)
	l.draw_line(Vector2(3, 0), Vector2(3, -46), osc, 1.6, true)
	l.draw_arc(Vector2(3, -36), 7.0, -0.35 * PI, 0.55 * PI, 12, Color("#c98f4a"), 2.0, true)
	for i in 2:
		_de_pie(l, _base, Vector2.ONE, -56.0 - 20.0 * i)
		l.draw_line(Vector2(0, 0), Vector2(0, -11), osc, 1.6, true)
		l.draw_line(Vector2(-8, -7), Vector2(8, -17), Color("#6d4a26"), 3.4, true)
		l.draw_line(Vector2(-8, -8.6), Vector2(8, -18.6), Color("#e2bd80"), 1.0, true)

## Balizas que parpadean y un vehículo que va y viene.
func _pintar_vivo() -> void:
	var l := _vivo
	var late := smoothstep(0.55, 1.0, sin(_t * 3.1))
	if _base != INF:
		_de_pie(l, _base)
		l.draw_circle(Vector2(3, -47), 7.0, Color(UiEstilo.PELIGRO, 0.30 * late), true, -1.0, true)
		l.draw_circle(Vector2(3, -47), 2.2, Color("#ffd9a0", 0.35 + 0.65 * late), true, -1.0, true)
		var fase := fposmod(_t * 0.05, 2.0)
		var ida := fase < 1.0
		_de_pie(l, _base, Vector2(1.0 if ida else -1.0, 1.0), 62.0 + 34.0 * smoothstep(0.05, 0.95, pingpong(fase, 1.0)))
		l.draw_rect(Rect2(-8, -8, 14, 4), Color("#8f6536"))
		l.draw_rect(Rect2(-1, -12, 6, 5), Color("#c98f4a"))
		for x: float in [-6.0, -0.5, 5.0]:
			l.draw_circle(Vector2(x, -2.6), 2.6, Color("#2b1a0d"), true, -1.0, true)
		l.draw_colored_polygon(PackedVector2Array([Vector2(6, -7), Vector2(34, -1), Vector2(34, -13)]), Color("#ffe9b8", 0.16))
		l.draw_circle(Vector2(6.5, -7), 1.4, Color("#fff6e0"), true, -1.0, true)
	if _deposito != INF:
		_de_pie(l, _deposito)
		l.draw_circle(Vector2(24, -32), 9.0, Color("#ffcf7d", 0.30 * late), true, -1.0, true)
		l.draw_circle(Vector2(24, -32), 2.6, Color("#fff0d2", 0.4 + 0.6 * late), true, -1.0, true)
	l.draw_set_transform(Vector2.ZERO)

## Cada zona: una losa oscura a ras de suelo, con luces y un poste en cada
## punta. Lo que sobresale es solo dibujo: el suelo sigue siendo el círculo.
func _pintar_zonas() -> void:
	var r := _astro.radio
	for z in _astro.zonas:
		var medio := z.y * 0.5 / r
		var losa := PackedVector2Array()
		for i in 13:
			losa.append(Vector2.from_angle(z.x + lerpf(-medio, medio, i / 12.0)) * (r + 0.5))
		for i in 13:
			losa.append(Vector2.from_angle(z.x + lerpf(medio * 1.12, -medio * 1.12, i / 12.0)) * (r - 11.0))
		_luces.draw_colored_polygon(losa, Color("#2b1a0d"))
		var n := maxi(5, int(z.y / 16.0))
		for i in n:
			var p := Vector2.from_angle(z.x + lerpf(-medio, medio, i / (n - 1.0))) * (r - 4.0)
			_luces.draw_circle(p, 6.0, Color("#ffcf7d", 0.22), true, -1.0, true)
			_luces.draw_circle(p, 2.2, Color("#fff0d2"), true, -1.0, true)
		for s: float in [-1.0, 1.0]:
			var u := Vector2.from_angle(z.x + medio * s)
			_luces.draw_line(u * r, u * (r + 26.0), Color("#6d3c13"), 2.0, true)
			_luces.draw_circle(u * (r + 27.0), 8.0, Color("#ffcf7d", 0.25), true, -1.0, true)
			_luces.draw_circle(u * (r + 27.0), 3.0, Color("#fff0d2"), true, -1.0, true)

## Vuelve a mirar lo que hay: acaba de quedar algo.
func recordar() -> void:
	_quedan = Recuerdos.en(_astro)
	_recuerdos.queue_redraw()

func _pintar_recuerdos() -> void:
	var l := _recuerdos
	var huella := Color(_tinte(0.42), 0.75)
	for b: Array in _viejas:
		Recuerdos.pintar_huellas(l, _astro.radio, b[0], huella)
	if _plantada >= 0.0:
		Recuerdos.pintar_huellas(l, _astro.radio, _bandera.get_meta("donde"), huella, lerpf(17.0, 47.0, clampf((_plantada - 0.25) / 1.0, 0.0, 1.0)))
	var orden := 0
	for r: Array in _quedan:
		var pie := Transform2D(float(r[0]) + PI / 2.0, Vector2.from_angle(r[0]) * _astro.radio)
		if r[1] == Recuerdos.CRATER:
			Recuerdos.de_pie(l, pie)
			Recuerdos.pintar_crater(l, r[2], _tinte(0.34), _tinte(0.80))
		else:
			pie = Transform2D(float(r[0]) - 42.0 / _astro.radio + PI / 2.0, Vector2.from_angle(float(r[0]) - 42.0 / _astro.radio) * (_astro.radio + 0.5))
			Recuerdos.de_pie(l, pie * Transform2D(0.0, Vector2(-1, 1), 0.0, Vector2.ZERO))
			Recuerdos.pintar_carga(l, orden, _t)
			orden += 1
	l.draw_set_transform(Vector2.ZERO)

## Dónde hay luces que se ven de noche: [ángulo, altura (m), alcance (m)].
func luces() -> Array[Vector3]:
	var lista: Array[Vector3] = []
	for z in _astro.zonas:
		for k: float in [-0.5, 0.0, 0.5]:
			lista.append(Vector3(z.x + z.y * k / _astro.radio, 14.0, 46.0))
	if _base != INF:
		lista.append(Vector3(_base, 14.0, 62.0))
	if _deposito != INF:
		lista.append(Vector3(_deposito, 20.0, 52.0))
	if _encargo != null:
		lista.append(Vector3(_encargo.ang, 20.0, 70.0))
	if _plantada >= 0.0:
		lista.append(Vector3(float(_bandera.get_meta("donde")) + 45.0 / _astro.radio, 22.0, 66.0))
	return lista

## Con `ya`, la bandera está puesta desde hace rato.
func celebrar(donde: float, ya := false) -> void:
	if not ya:
		if _plantada >= 0.0:  # ya había bajado en este vuelo
			_viejas.append([_bandera.get_meta("donde"), Ajustes.bandera, Ajustes.tela])
		_viejas = _viejas.filter(func(b: Array) -> bool:
			return absf(angle_difference(b[0], donde)) * _astro.radio > Banderas.JUNTO)
	_plantada = T_BANDERA if ya else 0.0
	_bandera.set_meta("donde", donde)
	_recuerdos.queue_redraw()

## ¿Ha bajado ya el astronauta en este vuelo?
func pisado() -> bool:
	return _plantada > 0.4

func quitar_bandera() -> void:
	_plantada = -1.0
	_bandera.queue_redraw()
	_recuerdos.queue_redraw()

## El astronauta baja, va dando saltos y planta la bandera a un lado.
func _pintar_bandera() -> void:
	if _plantada < 0.0:
		return
	var l := _bandera
	var a: float = l.get_meta("donde")
	var k := clampf((_plantada - 0.25) / 1.0, 0.0, 1.0)     # paseo
	var iza := smoothstep(1.2, T_BANDERA, _plantada)
	if iza > 0.0:
		_de_pie(l, a, Vector2.ONE, X_BANDERA)
		l.draw_line(Vector2.ZERO, Vector2(0, -MASTIL * minf(iza * 1.8, 1.0)), Color("#f0cd90"), 1.6, true)
	if k > 0.0:
		var salto := absf(sin(k * PI * 3.0)) * 8.0 * (1.0 - 0.4 * k)
		_de_pie(l, a, Vector2.ONE, lerpf(17.0, 47.0, k))
		_astronauta(l, Vector2(0, -salto), sin(k * PI * 6.0) * 2.2 if k < 1.0 else 0.0, iza >= 1.0)
	# quien viaje a bordo baja después, a mirar
	var baja := smoothstep(1.0, 2.0, _plantada)
	if baja > 0.0 and Pasajero.abajo and Ajustes.pasajero > 0:
		var b := a + lerpf(15.0, 32.0, baja) / _astro.radio
		Pasajero.entero(l, Pasajero.LISTA[Ajustes.pasajero]["clave"], Transform2D(b + PI / 2.0, Vector2.ONE * 1.4, 0.0, Vector2.from_angle(b) * _astro.radio), _t)
	l.draw_set_transform(Vector2.ZERO)

## Las telas de todas: la de ahora, izándose, y las que quedaron de otros vuelos.
func _pintar_telas() -> void:
	var l := _telas
	for i in _viejas.size():
		var b: Array = _viejas[i]
		_de_pie(l, b[0], Vector2.ONE, X_BANDERA)
		l.draw_line(Vector2(0, 2), Vector2(0, -MASTIL), Color("#d8c39a"), 1.6, true)
		Banderas.pintar(l, Vector2(0.6, -MASTIL + 0.5), TELA, _t + i * 1.7, b[1], b[2])
	var iza := smoothstep(1.2, T_BANDERA, _plantada)
	if iza > 0.35:
		_de_pie(l, _bandera.get_meta("donde"), Vector2.ONE, X_BANDERA)
		Banderas.pintar(l, Vector2(0.6, 0.5 - MASTIL * minf(iza * 1.8, 1.0)), TELA, _t, Ajustes.bandera, Ajustes.tela, smoothstep(0.35, 1.0, iza))
	l.draw_set_transform(Vector2.ZERO)

func _astronauta(l: Node2D, p: Vector2, paso: float, saluda: bool) -> void:
	var osc := Color("#3a2412")
	var traje := Color("#fff3dc")
	l.draw_line(p + Vector2(-1.4, -5), p + Vector2(-2.0 - paso, 0), traje, 2.6, true)
	l.draw_line(p + Vector2(1.4, -5), p + Vector2(2.0 + paso, 0), traje, 2.6, true)
	l.draw_line(p + Vector2(-3.4, -6), p + Vector2(-3.4, -11), osc, 2.6, true)
	l.draw_line(p + Vector2(0, -5.5), p + Vector2(0, -10.5), traje, 6.0, true)
	var brazo := Vector2(5.5, -14.0 + 2.0 * sin(_t * 9.0)) if saluda else Vector2(6.5, -8)
	l.draw_line(p + Vector2(2, -9.5), p + brazo, traje, 2.2, true)
	l.draw_circle(p + Vector2(0, -14), 4.0, traje, true, -1.0, true)
	l.draw_circle(p + Vector2(1.2, -14), 2.5, osc, true, -1.0, true)
	l.draw_circle(p + Vector2(2.0, -14.9), 0.8, Color("#ffcf7d"), true, -1.0, true)

## La baliza de la misión: hasta dónde vale posarse, marcado con luces, y en
## medio quien espera junto a su cápsula, o los cristales.
func _pintar_sitio() -> void:
	var l := _sitio
	var falta := _encargo.estado == Encargo.PENDIENTE
	var osc := Color("#3a2412")
	var late := smoothstep(0.35, 1.0, sin(_t * 4.2))
	if falta:
		var medio := Encargo.cerca() / _astro.radio
		l.draw_arc(Vector2.ZERO, _astro.radio - 5.0, _encargo.ang - medio, _encargo.ang + medio, 40, Color("#2b1a0d"), 9.0, true)
		var n := int(Encargo.cerca() / 12.0)
		for i in n:
			var k := i / (n - 1.0) * 2.0 - 1.0
			var corre := maxf(0.0, 1.0 - absf(absf(k) - fposmod(-_t * 0.7, 1.4)) * 4.0)  # corren hacia el centro
			var p := Vector2.from_angle(_encargo.ang + medio * k) * (_astro.radio - 5.0)
			l.draw_circle(p, 6.0, Color("#ffcf7d", 0.20 + 0.35 * corre), true, -1.0, true)
			l.draw_circle(p, 2.2 + 0.8 * corre, Color("#fff0d2", 0.8 + 0.2 * corre), true, -1.0, true)
	if _encargo.tipo == Encargo.RESCATE:
		_de_pie(l, _encargo.ang)
		# la cápsula, medio volcada
		l.draw_set_transform(Vector2.from_angle(_encargo.ang) * (_astro.radio - 1.0), _encargo.ang + PI / 2.0 - 0.32)
		l.draw_colored_polygon(PackedVector2Array([Vector2(-17, 0), Vector2(17, 0), Vector2(9, -25), Vector2(-9, -25)]), Color("#8f6536"))
		l.draw_colored_polygon(PackedVector2Array([Vector2(-17, 0), Vector2(-8, 0), Vector2(-3, -25), Vector2(-9, -25)]), Color("#c98f4a"))
		l.draw_line(Vector2(-19, 0), Vector2(19, 0), osc, 5.0, true)
		l.draw_circle(Vector2(1, -13), 5.0, osc, true, -1.0, true)
		l.draw_circle(Vector2(1, -13), 3.4, Color("#ffe9b8") if falta else Color("#5a3516"), true, -1.0, true)
		_de_pie(l, _encargo.ang, Vector2.ONE, -34.0)
		l.draw_line(Vector2.ZERO, Vector2(0, -40), osc, 2.0, true)
		if falta:
			l.draw_circle(Vector2(0, -42), 8.0 + 18.0 * late, Color(UiEstilo.PELIGRO, 0.22 * late), true, -1.0, true)
			l.draw_circle(Vector2(0, -42), 3.4, Color("#ffd9a0", 0.35 + 0.65 * late), true, -1.0, true)
			_de_pie(l, _encargo.ang, Vector2.ONE * 1.25, 34.0)
			_astronauta(l, Vector2(0, -absf(sin(_t * 4.2)) * 4.0), 0.0, true)
	else:
		const CRISTALES: Array[Vector3] = [Vector3(-19, 24, -0.42), Vector3(17, 28, 0.36), Vector3(-8, 38, -0.14), Vector3(7, 46, 0.10), Vector3(27, 15, 0.62)]
		for i in CRISTALES.size():
			var c := CRISTALES[i]
			if not falta and i in [2, 3]:
				continue  # los mejores van a bordo
			_de_pie(l, _encargo.ang)
			l.draw_circle(Vector2(c.x, -c.y * 0.6), c.y * 0.75, Color("#ffe9b8", 0.06 + 0.07 * late), true, -1.0, true)
			var ancho := c.y * 0.17
			var punta := Vector2(0, -c.y).rotated(c.z)
			var hombro := Vector2(0, -c.y * 0.72).rotated(c.z)
			var x := Vector2(ancho, 0).rotated(c.z)
			var pie := Vector2(c.x, 3)
			l.draw_colored_polygon(PackedVector2Array([pie - x * 0.7, pie + hombro - x, pie + punta, pie]), Color("#fff3dc"))
			l.draw_colored_polygon(PackedVector2Array([pie, pie + punta, pie + hombro + x, pie + x * 0.7]), Color("#d99438"))
	l.draw_set_transform(Vector2.ZERO)

func _process(dt: float) -> void:
	_t += dt
	if _plantada >= 0.0:
		_plantada += dt
		_bandera.queue_redraw()
		if _plantada < T_BANDERA:
			_recuerdos.queue_redraw()
	if _recuerdos.visible and not _quedan.is_empty():
		_recuerdos.queue_redraw()  # el humo
	if _vivo.visible:
		_vivo.queue_redraw()
	if _telas.visible and (_plantada >= 0.0 or not _viejas.is_empty()):
		_telas.queue_redraw()
	if _sitio != null and _sitio.visible:
		_sitio.queue_redraw()

func ver(radio: float) -> void:
	var s := radio / _astro.radio
	scale = Vector2.ONE * s
	_disco.set_shader_parameter("cerca", smoothstep(0.30, 0.95, s))
	_polvo.set_shader_parameter("opacidad", smoothstep(0.35, 0.80, s))
	_luces.modulate.a = smoothstep(0.12, 0.35, s)
	_luces.visible = s > 0.12
	_paisaje.modulate.a = smoothstep(0.15, 0.40, s)
	_paisaje.visible = s > 0.15
	if _flora != null:
		_flora.set_shader_parameter("opacidad", smoothstep(0.30, 0.70, s))
	_vivo.modulate.a = _paisaje.modulate.a
	_vivo.visible = _paisaje.visible
	_recuerdos.modulate.a = _paisaje.modulate.a
	_recuerdos.visible = _paisaje.visible
	_telas.modulate.a = _paisaje.modulate.a
	_telas.visible = _paisaje.visible
	for c in _suyo:
		c.modulate.a = _paisaje.modulate.a
		c.visible = _paisaje.visible
	if _sitio != null:
		_sitio.modulate.a = _luces.modulate.a
		_sitio.visible = _luces.visible

## La cola de un cometa apunta hacia atrás y algo hacia fuera.
func animar(t: float) -> void:
	for c in _suyo:
		c.animar(t)
	if _cola != null:
		var u := (_astro.centro(t).normalized() - _astro.vel(t).normalized() * 1.1).normalized()
		_cola.position = u * _astro.radio * 8.6
		_cola.rotation = u.angle()

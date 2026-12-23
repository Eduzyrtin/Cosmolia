class_name Mundo
extends Node2D
## Todo lo que se ve detrás del HUD, pintado en 2D como los bocetos 08, 09 y
## 11. La nave se dibuja siempre derecha y es el mundo, cielo incluido, el que
## gira a su alrededor. No hay cámara: cada fotograma se coloca cada astro
## respecto a la nave con las reglas de escala.gd.
##
## De atrás adelante: cielo a pantalla completa, cielo lejano, motas, anillo,
## astros (el más cercano encima), obstáculos, estela, trayectoria y nave; y
## encima de todo la gama de color, que solo dejan de recibir el aro y la marca
## de peligro.

const SALIDA := Vector2(0, -(FisicaCohete.R_JUEGO_T + FisicaCohete.MITAD_NAVE))
const MAX_LUNAS := 4       # las que caben en cielo_pintado.gdshader
const PARALAJE := 0.045    # lo que se desplaza el cielo lejano por metro
const TOPE_CIELO := 620.0  # y su máximo, por mucho que se aleje la nave
const FRENO_ANILLO := 0.0005  # lo que se comprime el anillo más allá de la nave
const Z_GAMA := 6          # lo que va por encima conserva su color

## Sitio y radio dibujados de cada astro, en píxeles de pantalla, en el orden
## de Nivel.astros: lo usa el HUD para las etiquetas.
var astros_px: Array[Vector3] = []

var zoom := 1.0            # píxeles de pantalla por píxel de diseño
var trayectoria: Trayectoria
var obstaculos: ObstaculosDibujo
var hallazgo: HallazgoDibujo
var _medio := Vector2.ZERO # mitad de la pantalla en píxeles de diseño
var _cielo: ColorRect
var _cielo_mat: ShaderMaterial
var _gama: ColorRect
var _destello: ColorRect
var _noche: ColorRect      # solo en la segunda vuelta (Nivel.de_noche)
var _centro: Node2D        # origen en el centro de la pantalla
var _lejano: CieloLejano
var _motas: MultiMeshInstance2D
var _tierra: TierraDibujo
var _dibujos: Array[Node2D] = []   # uno por astro
var _anillo: MeshInstance2D        # el del destino, si lo tiene
var _estela: Estela
var _nave: Node2D
var _vuelo: Fantasma       # el que acompaña a la nave, si lo hay
var _espectro: Node2D      # y su dibujo
var _dia := 0.0            # en la Tierra, lo de día que es y por dónde va el sol
var _sol := -1.0
var _ang := 0.0
var _t := 0.0
var _nave_px := Vector2.ZERO
var _clima: ClimaDibujo
var _posturas: Node2D
var _marco := Vector2.ZERO # lo que ha arrastrado a la nave una luna errante
var _adornos := 0          # el último cambio de Fluidez que se ha atendido
var _golpe := 0.0          # temblor de la cámara que queda, en píxeles
var _zumbido := 0.0        # y el del motor, que dura lo que él
var _fuego := 0.0          # luz de la llama sobre las nubes (0..1)
# Por cada astro: (x, y, radio) dibujados en píxeles de diseño, píxeles por
# metro de altura, altura real de la nave y cuánto se comprime lo que queda
# más allá de ella hacia cada uno de los otros.
var _sitio: Array[Vector3] = []
var _k := PackedFloat32Array()
var _e := PackedFloat32Array()
var _f := PackedFloat32Array()

func _init() -> void:
	_cielo = ColorRect.new()
	_cielo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cielo_mat = Mallas.material("cielo_pintado")
	_cielo.material = _cielo_mat
	add_child(_cielo)
	_centro = Node2D.new()
	add_child(_centro)
	_motas = _crear_motas()
	_centro.add_child(_motas)
	for i in Nivel.astros.size():
		var a := Nivel.astros[i]
		if i == 0:
			_dibujos.append(TierraDibujo.new())
		else:
			_dibujos.append(AgujeroDibujo.new(a) if a.agujero else LunaDibujo.new(a, i == 1))
		if a.anillo != Vector2.ZERO:
			_anillo = Mallas.pieza(Mallas.cuadro(), Mallas.material("anillo"))
			_centro.add_child(_anillo)
	_tierra = _dibujos[0]
	for i in range(_dibujos.size() - 1, -1, -1):
		_centro.add_child(_dibujos[i])
	if not Nivel.obstaculos.is_empty() or (Nivel.encargo != null and Nivel.encargo.tipo == Encargo.SATELITE):
		obstaculos = ObstaculosDibujo.new()
		obstaculos.z_index = 2
		_centro.add_child(obstaculos)
	if Nivel.hallazgo != null:
		hallazgo = HallazgoDibujo.new(Nivel.hallazgo)
		hallazgo.z_index = 2
		_centro.add_child(hallazgo)
	_gama = ColorRect.new()
	_gama.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gama.z_index = Z_GAMA
	_gama.material = Mallas.material("gama")
	add_child(_gama)
	_estela = Estela.new()
	_estela.z_index = 3
	_centro.add_child(_estela)
	trayectoria = Trayectoria.new(self)
	trayectoria.z_index = 3
	_centro.add_child(trayectoria)
	if Nivel.de_noche():
		_noche = ColorRect.new()
		_noche.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_noche.z_index = Z_GAMA - 1
		_noche.material = Mallas.material("oscuridad")
		add_child(_noche)
	_destello = ColorRect.new()
	_destello.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_destello.z_index = Z_GAMA - 1
	_destello.color = Color(1.0, 0.93, 0.78, 0.0)
	_destello.visible = false
	add_child(_destello)
	Fluidez.empezar()
	_aligerar()
	repintar()

## Pone la gama que toque ahora: la del destino o la elegida en el hangar. Y al
## elegir otro destino, el planeta del que se sale para ir a él.
func repintar() -> void:
	if _tierra.huella != Paisaje.huella():
		var antes := _tierra
		_tierra = TierraDibujo.new()
		_dibujos[0] = _tierra
		_centro.add_child(_tierra)
		_centro.move_child(_tierra, antes.get_index())
		antes.free()
		if _medio != Vector2.ZERO:
			_tierra.encuadrar(_medio)
	_cielo_mat.set_shader_parameter("velo", Paisaje.datos()["cielo"])
	var casa := Paisaje.en_la_tierra() and not Nivel.de_noche()
	_dia = Momento.dia() if casa else 0.0
	_sol = Momento.sol() if casa else -1.0
	_cielo_mat.set_shader_parameter("dia", _dia)
	_cielo_mat.set_shader_parameter("alba", Momento.alba() if casa else 0.0)
	Estilos.aplicar()
	var g := Estilos.gama()
	_gama.visible = not g.is_empty()
	for i in g.size():
		var c := Color(String(g[i]))
		(_gama.material as ShaderMaterial).set_shader_parameter("c%d" % i, Vector3(c.r, c.g, c.b))

## Cambia la estela por la elegida en el hangar.
func vestir() -> void:
	_estela.vestir()

func poner_nave(nave: Node2D) -> void:
	_nave = nave
	nave.z_index = 4
	_centro.add_child(nave)

## Un vuelo grabado que se ve, transparente, al lado de la nave.
func poner_fantasma(vuelo: Fantasma) -> void:
	_vuelo = vuelo
	_espectro = Node2D.new()
	_espectro.z_index = 3
	_espectro.draw.connect(_pintar_fantasma)
	_centro.add_child(_espectro)

func _pintar_fantasma() -> void:
	var tex: Texture2D = Naves.LISTA[_vuelo.nave]["tex"]
	var alto := FisicaCohete.MITAD_NAVE * 2.0
	_espectro.draw_texture_rect(preload("res://assets/tex/suave.png"), Rect2(-70, -95, 140, 190), false, Color(Mallas.CREMA, 0.40))
	var ancho := alto * tex.get_width() / tex.get_height()
	var empuja := _vuelo.en(_t).w
	if empuja != 0.0:
		var y := 30.0 * empuja
		_espectro.draw_colored_polygon(PackedVector2Array([Vector2(-6, y), Vector2(6, y), Vector2(0, y + 34.0 * empuja)]),
			Color(Mallas.CREMA, 0.75))
	_espectro.draw_texture_rect(tex, Rect2(-ancho * 0.5, -alto * 0.5, ancho, alto), false, Color(1.5, 1.5, 1.5))

## De cerca, a su tamaño y en su sitio; de lejos, donde lo pondría la línea de
## trayectoria. Encima de la nave no se ve.
func _mover_fantasma(pos: Vector2, t: float, angulo: float, nave: Vector2) -> void:
	var e := _vuelo.en(t)
	var p := Vector2(e.x, e.y)
	var hacia := p - pos
	var d := hacia.length()
	var girado := hacia.rotated(-angulo)
	var v := Vector3(girado.x, girado.y, FisicaCohete.MITAD_NAVE)
	if d > Escala.CERCA:
		v = Escala.obstaculo(girado, FisicaCohete.MITAD_NAVE, _medio, nave)
	v += Vector3(nave.x, nave.y, 0.0)
	var lejos := smoothstep(500.0, 1300.0, d)
	if lejos > 0.0:
		var q := a_pantalla(p, t)
		v = v.lerp(Vector3(q.x, q.y, 15.0), lejos)
	_espectro.position = Vector2(v.x, v.y)
	_espectro.rotation = e.z - angulo
	_espectro.scale = Vector2.ONE * maxf(v.z, 15.0) / FisicaCohete.MITAD_NAVE
	_espectro.modulate.a = 0.62 * smoothstep(15.0, 80.0, d)
	_espectro.queue_redraw()

## Sacudida de la cámara, en píxeles de diseño; se apaga sola.
func temblar(fuerza: float) -> void:
	if Ajustes.calma:
		return
	_golpe = maxf(_golpe, fuerza)

## Fogonazo a pantalla completa.
func destellar(fuerza: float) -> void:
	if Ajustes.calma:
		return
	_destello.color.a = fuerza
	_destello.visible = true

## El astronauta sale, planta la bandera y saluda.
func celebrar(astro: Astro, desde: Vector2, ya := false) -> void:
	var d := _dibujos[Nivel.astros.find(astro)]
	if d is LunaDibujo:
		(d as LunaDibujo).celebrar(desde.angle(), ya)

## Algo nuevo que se queda en ese mundo.
func recordar(astro: Astro) -> void:
	var d := _dibujos[Nivel.astros.find(astro)]
	if d is LunaDibujo:
		(d as LunaDibujo).recordar()

func quitar_bandera(astro: Astro) -> void:
	var d := _dibujos[Nivel.astros.find(astro)]
	if d is LunaDibujo:
		(d as LunaDibujo).quitar_bandera()

func poner_clima(clima: Clima) -> void:
	_clima = ClimaDibujo.new(clima)
	_clima.z_index = 2
	_centro.add_child(_clima)

## Para la foto de la llegada: la nave en varios momentos anteriores, más tenue
## cuanto más atrás, sobre el mundo tal como se ve en `ahora`.
func poner_posturas(tomas: Array[Repeticion.Toma], ahora: Repeticion.Toma) -> void:
	quitar_posturas()
	_posturas = Node2D.new()
	_posturas.z_index = 3
	_centro.add_child(_posturas)
	var tex: Texture2D = Naves.LISTA[Ajustes.nave]["tex"]
	var alto := FisicaCohete.MITAD_NAVE * 2.0
	var ancho := alto * tex.get_width() / tex.get_height()
	var suyo := FisicaCohete.astro_en(ahora.pos, ahora.t)
	_posturas.draw.connect(func() -> void:
		var antes := _nave_px
		for i in tomas.size():
			var x := tomas[i]
			# vista desde el astro, que puede haberse movido entretanto
			var desde := (x.pos - suyo.centro(x.t)) - (ahora.pos - suyo.centro(ahora.t))
			var p := _nave_px + desde.rotated(-ahora.angulo)
			var a := lerpf(0.80, 0.28, float(i) / maxf(tomas.size() - 1, 1))
			for k in 5:  # el camino, en puntos
				_posturas.draw_circle(antes.lerp(p, (k + 0.5) / 5.0), 1.8, Color(Mallas.CREMA, a * 0.75), true, -1.0, true)
			antes = p
			_posturas.draw_set_transform(p, x.angulo - ahora.angulo)
			if x.sentido != 0.0:
				var y := 30.0 * x.sentido
				_posturas.draw_colored_polygon(PackedVector2Array([Vector2(-6, y), Vector2(6, y), Vector2(0, y + 40.0 * x.sentido)]),
					Color(1.0, 0.82, 0.46, a * 0.9))
			_posturas.draw_texture_rect(tex, Rect2(-ancho * 0.5, -alto * 0.5, ancho, alto), false, Color(1, 1, 1, a))
			_posturas.draw_set_transform(Vector2.ZERO))

func quitar_posturas() -> void:
	if _posturas != null:
		_posturas.queue_free()
		_posturas = null

## Con cuántos adornos se dibuja, según lo que aguante el aparato (Fluidez).
func _aligerar() -> void:
	_adornos = Fluidez.cambios
	_motas.multimesh.visible_instance_count = int(_motas.multimesh.instance_count * Fluidez.motas())
	if _lejano != null:
		_lejano.aligerar()

func _process(dt: float) -> void:
	Fluidez.mirar()
	if _adornos != Fluidez.cambios:
		_aligerar()
	_golpe *= exp(-dt * 6.0)
	if _golpe < 0.05:
		_golpe = 0.0
	if _destello.visible:
		_destello.color.a = move_toward(_destello.color.a, 0.0, dt * 1.6)
		_destello.visible = _destello.color.a > 0.0

func _temblor() -> Vector2:
	var k := _golpe + (0.0 if Ajustes.calma else _zumbido)
	if k <= 0.0:
		return Vector2.ZERO
	var s := Time.get_ticks_msec() * 0.001
	return Vector2(sin(s * 61.0) + 0.6 * sin(s * 97.0 + 1.0), sin(s * 71.0 + 2.0) + 0.6 * sin(s * 113.0)) * k * 0.62

func _crear_motas() -> MultiMeshInstance2D:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 5
	var buf := PackedFloat32Array()
	for i in 260:
		Mallas.apuntar(buf, Transform2D.IDENTITY, Color(Mallas.chispa(rnd), rnd.randf_range(0.35, 0.9)),
			Color(rnd.randf(), rnd.randf(), rnd.randf_range(0.6, 1.7), rnd.randf_range(0.35, 1.0)))
	return Mallas.multi(buf, Mallas.material("motas"))

func _medir() -> void:
	var vp := get_viewport_rect().size
	zoom = minf(vp.x, vp.y) / 720.0
	var medio := vp / zoom * 0.5
	if medio.is_equal_approx(_medio):
		return
	_medio = medio
	_cielo.size = vp
	_gama.size = vp
	_destello.size = vp
	if _noche != null:
		_noche.size = vp
	_centro.scale = Vector2.ONE * zoom
	_tierra.encuadrar(medio)
	if _lejano != null:
		_lejano.queue_free()
	_lejano = CieloLejano.new(medio)
	_centro.add_child(_lejano)
	_centro.move_child(_lejano, 0)

func actualizar(pos: Vector2, vel: Vector2, angulo: float, t := 0.0) -> void:
	_medir()
	_centro.position = (_medio + _temblor()) * zoom
	var n := Nivel.astros.size()
	var manda := FisicaCohete.astro_en(pos, t)
	if manda.marcha != 0.0:
		_marco += manda.centro(t) - manda.centro(_t)
	_t = t
	_ang = angulo
	var hacia: Array[Vector2] = []
	var nave := Vector2.ZERO
	for i in n:
		var a := Nivel.astros[i]
		hacia.append((a.centro(t) - pos).rotated(-angulo))
		nave.y += Escala.bajada_nave(hacia[i], a.radio, a.radio_lejos, _medio, a.fondo)
	_nave_px = nave
	_sitio.resize(n)
	astros_px.resize(n)
	_k.resize(n)
	_e.resize(n)
	_f.resize(n * n)
	var huecos := PackedFloat32Array()
	var mas_cerca := 0
	for i in n:
		var a := Nivel.astros[i]
		var s := Escala.astro(hacia[i], a.radio, a.radio_lejos, _medio, nave, a.fondo)
		var c := nave + Vector2(s.x, s.y)
		_sitio[i] = Vector3(c.x, c.y, s.z)
		astros_px[i] = Vector3((c.x + _medio.x) * zoom, (c.y + _medio.y) * zoom, s.z * zoom)
		_e[i] = maxf(hacia[i].length() - a.radio, 1.0)
		huecos.append(maxf(Vector2(s.x, s.y).length() - s.z, 1.0))
		_k[i] = huecos[i] / _e[i]
		if _e[i] < _e[mas_cerca]:
			mas_cerca = i
		_dibujos[i].position = c
		_dibujos[i].rotation = -angulo
		_dibujos[i].ver(s.z)
		if i > 0:
			_dibujos[i].animar(t)
		if a.anillo != Vector2.ZERO:
			_poner_anillo(i, a)
	for i in n:
		_dibujos[i].z_index = 1 if i == mas_cerca and i > 0 else 0
		for j in n:
			_f[i * n + j] = maxf(_k[i] / huecos[j] - 1.0 / _e[j], 0.0)
	if _nave != null:
		_nave.position = nave
	if obstaculos != null:
		obstaculos.actualizar(pos, t, angulo, _medio, nave, self)
	if hallazgo != null:
		hallazgo.actualizar(pos, t, angulo, _medio, nave)
	if _clima != null:
		_clima.actualizar(pos, t, angulo, _e[0] - FisicaCohete.MITAD_NAVE, _medio, nave)
	if _vuelo != null:
		_mover_fantasma(pos, t, angulo, nave)
	_estela.rotation = -angulo
	_estela.position = nave - (pos - _marco).rotated(-angulo)
	# cielo lejano: gira sobre el centro y se desplaza un poco con la marcha
	var viaje := (SALIDA - pos) * PARALAJE
	viaje = viaje.normalized() * TOPE_CIELO * tanh(viaje.length() / TOPE_CIELO)
	var ct := _sitio[0]
	var aire := 1.0 - smoothstep(150.0, 2600.0, _e[0] - FisicaCohete.MITAD_NAVE)
	_lejano.rotation = -angulo
	_lejano.colocar(viaje, (Vector2(ct.x, ct.y) + _medio) * zoom, ct.z * zoom, zoom, aire)
	_lejano.modulate.a = 1.0 - 0.94 * _dia * aire
	var sol := Vector3.ZERO
	if _sol > -0.02 and _sol < 1.02:
		# sale por la izquierda, sube y se pone por la derecha, detrás del horizonte
		var q := Vector2(lerpf(-0.80, 0.80, _sol) * minf(_medio.x, 620.0), 210.0 - 470.0 * sin(clampf(_sol, 0.0, 1.0) * PI))
		q = (q - Vector2(0, 0.5 * viaje.length())).rotated(-angulo) + _medio
		sol = Vector3(q.x, q.y, 25.0)
	_cielo_mat.set_shader_parameter("sol", sol)
	_tierra.alumbrar((nave + Vector2(0, 62) + _medio) * zoom, zoom, _fuego)
	_tierra.vivir(pos.angle() + PI / 2.0, _fuego if _e[0] < 500.0 else 0.0)
	_cielo_mat.set_shader_parameter("tam", _medio * 2.0)
	_cielo_mat.set_shader_parameter("tierra", Vector3(ct.x + _medio.x, ct.y + _medio.y, ct.z))
	_cielo_mat.set_shader_parameter("escala", ct.z / FisicaCohete.R_JUEGO_T)
	_cielo_mat.set_shader_parameter("aire", aire)
	var lunas := PackedVector3Array()
	var cerca := PackedFloat32Array()
	lunas.resize(MAX_LUNAS)
	cerca.resize(MAX_LUNAS)
	for i in range(1, n):
		if Nivel.astros[i].agujero:
			continue
		lunas[i - 1] = Vector3(_sitio[i].x + _medio.x, _sitio[i].y + _medio.y, _sitio[i].z)
		cerca[i - 1] = smoothstep(0.30, 0.95, _sitio[i].z / Nivel.astros[i].radio)
	_cielo_mat.set_shader_parameter("lunas", lunas)
	_cielo_mat.set_shader_parameter("cerca", cerca)
	if _noche != null:
		_apagar(mas_cerca)
	Pasajero.abajo = _dibujos[mas_cerca] is LunaDibujo and (_dibujos[mas_cerca] as LunaDibujo).pisado() and _e[mas_cerca] < 45.0
	_motas.position = nave
	_motas.rotation = -angulo
	var marcha := vel - manda.vel(t)
	var m := _motas.material as ShaderMaterial
	m.set_shader_parameter("recorrido", pos - _marco)
	m.set_shader_parameter("estira", marcha * 0.05)
	m.set_shader_parameter("fuerza", 0.55 * smoothstep(12.0, 130.0, marcha.length()))

## De noche: qué se ve alrededor del astro que se tiene debajo.
func _apagar(i: int) -> void:
	var m := _noche.material as ShaderMaterial
	var s := _sitio[i]
	var a := Nivel.astros[i]
	m.set_shader_parameter("fuerza", 0.0 if a.agujero else 1.0 - smoothstep(700.0, 2600.0, _e[i]))
	m.set_shader_parameter("tam", _medio * 2.0)
	m.set_shader_parameter("astro", Vector3(s.x + _medio.x, s.y + _medio.y, s.z))
	m.set_shader_parameter("nave", _nave_px + _medio)
	m.set_shader_parameter("llama", _fuego)
	var luces: Array[Vector3] = []
	if _dibujos[i] is LunaDibujo:
		luces = (_dibujos[i] as LunaDibujo).luces()
	elif i == 0:
		luces = [Vector3(-PI / 2.0, 6.0, 120.0)]  # la plataforma
	var k := s.z / a.radio
	var pts := PackedVector3Array()
	pts.resize(16)
	for j in mini(luces.size(), 16):
		var q := Vector2(s.x, s.y) + Vector2.from_angle(luces[j].x - _ang) * (s.z + luces[j].y * k) + _medio
		pts[j] = Vector3(q.x, q.y, maxf(luces[j].z * k, 5.0))
	m.set_shader_parameter("luces", pts)

## El anillo de rocas se ve desde arriba, como todo el plano: una corona a la
## altura que le toca sobre el planeta, con la misma escala que la nave.
func _poner_anillo(i: int, a: Astro) -> void:
	var s := _sitio[i]
	var dentro := s.z + _hueco(a.anillo.x, _e[i], _k[i], FRENO_ANILLO)
	var fuera := s.z + _hueco(a.anillo.y, _e[i], _k[i], FRENO_ANILLO)
	_anillo.position = Vector2(s.x, s.y)
	_anillo.rotation = -_ang
	_anillo.scale = Vector2.ONE * fuera * 1.06
	var m := _anillo.material as ShaderMaterial
	m.set_shader_parameter("dentro", dentro / fuera)
	m.set_shader_parameter("giro", Nivel.obstaculos[0].marcha * _t if not Nivel.obstaculos.is_empty() else 0.0)
	m.set_shader_parameter("fuerza", lerpf(0.55, 0.16, smoothstep(60.0, 700.0, s.z)))

## Dónde se ve la cosa rara, en píxeles de pantalla (x, y, radio), o cero.
func hallazgo_px() -> Vector3:
	if hallazgo == null or not hallazgo.se_ve:
		return Vector3.ZERO
	var p := (hallazgo.px + _medio) * zoom
	return Vector3(p.x, p.y, hallazgo.radio() * zoom)

func rotacion() -> float:
	return _ang

## Dónde se dibuja algo que está a `desde` metros del centro de un astro con
## anillo, para que caiga sobre él.
func sobre_anillo(a: Astro, desde: Vector2) -> Vector2:
	var i := Nivel.astros.find(a)
	var r := _sitio[i].z + _hueco(desde.length() - a.radio, _e[i], _k[i], FRENO_ANILLO)
	return Vector2(_sitio[i].x, _sitio[i].y) + desde.normalized().rotated(-_ang) * r

## Píxeles de diseño por metro con que se ve un astro.
func escala_de(a: Astro) -> float:
	return _sitio[Nivel.astros.find(a)].z / a.radio

## El campo de un astro, como círculo a su alrededor (x, y, radio): con su
## propia escala, así que la nave lo cruza justo cuando cambia de campo.
func campo_px(i: int) -> Vector3:
	var a := Nivel.astros[i]
	var s := _sitio[i]
	return Vector3(s.x, s.y, s.z + _hueco(a.campo - a.radio, _e[i], _k[i], 0.0002))

## Dónde se dibuja la nave, respecto al centro de la pantalla.
func nave_px() -> Vector2:
	return _nave_px

## Lo mismo que a_pantalla(), en píxeles de pantalla.
func a_pixeles(p: Vector2) -> Vector2:
	return (a_pantalla(p, _t) + _medio) * zoom

## Dónde se dibuja un punto del plano por el que se pasará en el momento `t`.
## Los astros se ven encogidos y más cerca de lo que están, así que no hay una
## escala única: se mide desde cada astro (desde donde esté entonces) y se
## reparte según lo cerca que quede de su suelo. Es exacto en la nave y en
## todas las superficies, y de cerca todo va 1:1.
func a_pantalla(p: Vector2, t: float) -> Vector2:
	var n := _sitio.size()
	var b: Array[Vector2] = []
	var e := PackedFloat32Array()
	var cuenta := PackedFloat32Array()  # las lunas de paso, solo de cerca
	for i in n:
		var a := Nivel.astros[i]
		b.append(p - a.centro(t))
		e.append(maxf(b[i].length() - a.radio, 0.0))
		cuenta.append(1.0 if i < 2 else 1.0 / (1.0 + pow(2.0 * e[i] / a.campo, 2.0)))
	var suma := Vector2.ZERO
	var pesos := 0.0
	for i in n:
		# peso = producto de las alturas sobre los demás; y la compresión, la
		# del vecino al que más se acerque
		var w := cuenta[i]
		var f := 0.0
		var fw := 0.0
		for j in n:
			if j != i:
				w *= e[j] * 0.001
				var g := cuenta[j] / (e[j] + 1.0)
				f += _f[i * n + j] * g
				fw += g
		if w <= 0.0:
			continue
		var hueco := _hueco(e[i], _e[i], _k[i], f / fw)
		var s := _sitio[i]
		suma += (Vector2(s.x, s.y) + b[i].rotated(-_ang) * ((s.z + hueco) / maxf(b[i].length(), 1.0))) * w
		pesos += w
	return suma / maxf(pesos, 1e-9)

## Píxeles sobre un astro para una altura `e`. Hasta la nave (`nave`) va en
## proporción; más allá se comprime para no pasarse del otro astro, que está
## dibujado mucho más cerca de lo que le toca.
static func _hueco(e: float, nave: float, escala: float, freno: float) -> float:
	var mas := e - nave
	if mas <= 0.0:
		return e * escala
	return nave * escala + mas * escala / (1.0 + mas * freno)

## Polvo o explosión al tocar suelo. `normal` = hacia arriba en ese punto.
func levantar_polvo(p: Vector2, normal: Vector2, fuerza: float, explota := false) -> void:
	temblar(16.0 if explota else clampf(fuerza * 0.22, 0.0, 8.0))
	if explota:
		destellar(0.7)
	_estela.levantar(p - _marco, normal, fuerza, explota)

## Estela de la nave en este fotograma. `sentido`: 1 empuje, -1 inverso, 0 nada.
func soltar_estela(dt: float, pos: Vector2, vel: Vector2, angulo: float, sentido: float, altura: float) -> void:
	var morro := Vector2(sin(angulo), -cos(angulo))
	var chorro := -morro * (sentido if sentido != 0.0 else 1.0)
	var aire := exp(-altura / 900.0)
	_zumbido = lerpf(_zumbido, (0.35 + 1.5 * aire) if sentido != 0.0 else 0.0, 1.0 - exp(-dt * 10.0))
	_fuego = lerpf(_fuego, 1.0 if sentido != 0.0 else 0.0, 1.0 - exp(-dt * 9.0))
	_estela.avanzar(dt, sentido != 0.0, pos - _marco + chorro * 40.0, chorro, vel.length(), altura)

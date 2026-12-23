class_name Fondo3D
extends Node3D
## Fondo 3D (Ruta B): el mundo en Node3D. Plano de juego = XY
## (x, y_up = -y_física), profundidad = Z. Es hijo de _mundo en
## mision.gd: todo lo que cuelga de aquí gira con el mundo en torno
## a la nave, igual que en la versión 2D. El cielo es el Sky del
## Environment (shaders/cielo_3d.gdshader), no un nodo de aquí.

const Relieve3DScript := preload("res://scripts/relieve_3d.gd")
const TierraMallaScript := preload("res://scripts/tierra_malla.gd")
const NubeMallaScript := preload("res://scripts/nube_malla.gd")
const LunaMallaScript := preload("res://scripts/luna_malla.gd")

const R_TIERRA := 3840.0  # = FisicaCohete.R_JUEGO_T (1 m = 1 unidad)
const R_LUNA := 512.0     # = FisicaCohete.R_JUEGO_L
const D_LUNA_PX := 1024.0
const ALT_ATM_VISUAL := 1500.0
const F_VIA_LACTEA := 0.05
const PENDIENTE_VIA := -0.38
const PROF_VIA := 9000.0
const PROF_ESTRELLAS := 8000.0
const PROF_GALAXIA := 7000.0
const DIST_CAMARA := 870.0

var _luna: MeshInstance3D
var _mm_via: MultiMeshInstance3D
var _mm_estrellas: MultiMeshInstance3D
var _puntos_via: Array = []
var _puntos_estrellas: Array = []
var _galaxias: Array = []  # [Vector2 fracción de viewport, nodo, escala, velocidad]
var _fugaces: Array = []
var _sm_estrellas: Array = []  # materiales de estrellas (subida)
var _vw := 1280.0
var _vh := 720.0
var _g_fijo: Node3D  # contra-rotado: cielo fijo a la cámara
var _nubes_mmi: MultiMeshInstance3D

func _ready() -> void:
	_medir()
	# _g_fijo: contenedor con identidad (update()). Estrellas,
	# galaxias y fugaces van clavados al MUNDO: giran con la Tierra
	# al girar la nave, como el skybox, no a la pantalla. Tierra,
	# Luna, árboles y nubes también giran con el mundo.
	_g_fijo = Node3D.new()
	add_child(_g_fijo)
	# Tierra low-poly (Fase 1): malla generada en CPU con relieve
	# real y color por vértice; el shader solo ilumina las facetas.
	var tierra := MeshInstance3D.new()
	tierra.mesh = TierraMallaScript.generar()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/tierra_3d.gdshader")
	tierra.material_override = sm
	add_child(tierra)
	# Luna low-poly: malla CPU con cráteres geométricos y grises por
	# vértice (LunaMalla); la semilla de la partida la pone
	# Luna.semilla(), el shader solo ilumina por facetas.
	_luna = MeshInstance3D.new()
	_luna.mesh = LunaMallaScript.generar(Luna.semilla())
	var mat_luna := ShaderMaterial.new()
	mat_luna.shader = load("res://shaders/luna_3d.gdshader")
	_luna.material_override = mat_luna
	var c_l := FisicaCohete.centro_luna()
	_luna.position = Vector3(c_l.x, -c_l.y, 0.0)
	add_child(_luna)
	# relieve de juguete: montañas y árboles sobre la tierra (misma
	# máscara de continente que el shader). Los billboards de flora
	# 2D se quitaron: leían como siluetas de los 90 sobre el horizonte.
	add_child(Relieve3DScript.new())
	# estrellas y vía láctea (MultiMesh 3D con quads billboard)
	_mm_via = _mm_campo(18000, true, 7, PROF_VIA)
	_mm_estrellas = _mm_campo(6500, false, 21, PROF_ESTRELLAS)
	_crear_galaxias()
	_crear_fugaces()
	_nubes_planeta()
	# Sin planeta lejano dibujado (billboard con anillo): quitado a
	# petición del propietario. Quedan Tierra y Luna 3D reales y las
	# galaxias distantes.

func _medir() -> void:
	var vp := get_viewport().get_visible_rect().size
	_vw = vp.x
	_vh = vp.y

## Posición de la Luna en coords locales del mundo (mision.gd la usa
## para el radar, igual que Fondo.luna_local() en 2D).
func luna_local_3d() -> Vector3:
	return _luna.position

## Quad billboard con textura, a profundidad PROF desde el plano de
## la nave: el tamaño en mundo se compensa por la distancia para que
## se vea en píxeles como en 2D (1 unidad = 1 px en el plano z=0).
func _billboard_tex(tex: Texture2D, escala_px: float, prof: float) -> MeshInstance3D:
	var q := QuadMesh.new()
	var sz: Vector2 = tex.get_size() * escala_px * (DIST_CAMARA + prof) / DIST_CAMARA
	q.size = sz
	var mi := MeshInstance3D.new()
	mi.mesh = q
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_texture = tex
	mi.material_override = mat
	mi.position = Vector3.ZERO
	mi.position.z = -prof
	return mi

## Galaxias distantes: quads billboard con textura procedural, en el
## plano del mundo (giran con él), con deriva lentísima.
func _crear_galaxias() -> void:
	var defs: Array = [
		[Vector2(-0.34, -0.28), 1.15, -0.7, 101],
		[Vector2(0.30, -0.34), 0.85, 0.9, 202],
		[Vector2(0.40, 0.08), 0.7, 1.4, 303],
		[Vector2(-0.18, 0.32), 1.0, -1.1, 404],
		[Vector2(0.05, -0.45), 0.75, 0.4, 505],
		[Vector2(-0.45, 0.12), 0.9, 1.9, 606],
		[Vector2(0.22, 0.42), 0.65, -0.3, 707],
	]
	for d in defs:
		var g := _billboard_tex(Texturas.galaxia(int(d[3])), 1.0, PROF_GALAXIA)
		var esc: float = float(d[1])
		g.mesh.size = Vector2(200.0 * esc, 200.0 * esc * 0.72) * (DIST_CAMARA + PROF_GALAXIA) / DIST_CAMARA
		g.material_override.albedo_color = Color(1.0, 0.9, 0.7, 0.85)
		_g_fijo.add_child(g)
		_galaxias.append([d[0], g, esc, float(d[3]) * 0.013])

## Estrellas fugaces: cajas finas aditivas inactivas hasta que vence
## su temporizador; cada pasada dura ~0,8 s. Plano del mundo, z=-2000.
func _crear_fugaces() -> void:
	for i in 5:
		var b := BoxMesh.new()
		b.size = Vector3(1056.0, 4.3, 1.0)
		var mi := MeshInstance3D.new()
		mi.mesh = b
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		mat.albedo_color = Color(1.0, 0.9, 0.65, 0.0)
		mi.material_override = mat
		mi.visible = false
		_g_fijo.add_child(mi)
		_fugaces.append({"sprite": mi, "mat": mat, "t0": -1.0, "dur": 0.8,
			"inicio": Vector3.ZERO, "fin": Vector3.ZERO,
			"siguiente": 2.0 + float(i) * 3.0})

## Campo de estrellas MultiMesh 3D: quads billboard con textura de
## chispa y color por instancia (tinte + brillo). Con band=true genera
## la banda diagonal de la vía láctea (y derivada de x, como en 2D).
func _mm_campo(n: int, band: bool, semilla: int, prof: float) -> MultiMeshInstance3D:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var mmi := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = n
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	mm.mesh = q
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/estrella_3d.gdshader")
	mat.set_shader_parameter("dorada", 1.0 if band else 0.0)
	mmi.multimesh = mm
	mmi.material_override = mat
	_g_fijo.add_child(mmi)
	_sm_estrellas.append(mat)
	var puntos: Array = []
	var comp := (DIST_CAMARA + prof) / DIST_CAMARA
	for i in n:
		var sem: float = rnd.randf()
		var tam: float
		if band:
			tam = 1.0 + rnd.randf() * 2.4
		else:
			tam = [2.2, 3.8, 5.8, 8.4][rnd.randi_range(0, 3)] * rnd.randf_range(0.85, 1.15)
		var flar := 1.0 if rnd.randf() < (0.16 if band else 0.22) else 0.0
		var bri := rnd.randf_range(1.1, 1.7) if band else rnd.randf_range(0.75, 1.15)
		if rnd.randf() < (0.18 if band else 0.15):
			bri = rnd.randf_range(2.2, 3.2)  # héroes: más grandes y brillantes
			tam *= rnd.randf_range(1.25, 1.55)
		# los puntos se generan en el espacio ya compensado por
		# profundidad (4096*comp): si se generaran en 4096 y el tile
		# fuera 11x mayor, solo una quinta parte del cielo tendría
		# estrellas y el resto quedaría vacío
		var x := rnd.randf() * 4096.0 * comp
		# la banda va CENTRADA en y=0: con el tile compensado por
		# profundidad (19365 a z=-9000), un y base de 1200*comp dejaba
		# la banda pegada a los bordes del tile y al girar el mundo
		# aparecían dos franjas diagonales con cortes duros
		var y: float = rnd.randfn(0.0, (45.0 if rnd.randf() < 0.55 else 170.0) * comp) if band else rnd.randf() * 4096.0 * comp
		# datos por instancia en COLOR: (semilla, tamaño mundo, destello, brillo)
		mm.set_instance_color(i, Color(sem, tam * comp, flar, bri))
		puntos.append([Vector2(x, y), tam * comp])
	if band:
		_puntos_via = puntos
	else:
		_puntos_estrellas = puntos
	return mmi

## Proyecta los puntos de un campo PEGADO al cielo (hijo de
## _g_fijo, coordenadas globales): posición = nave + desplazamiento
## envuelto (tile mayor que la diagonal del viewport), con factor de
## parallax lejano. Como el contenedor está contra-rotado, girar la
## nave NO mueve las estrellas: solo se desplazan con la posición.
func _actualizar_mm_cielo(mmi: MultiMeshInstance3D, puntos: Array,
		ship3d: Vector3, factor: float, prof: float, band := false) -> void:
	var mm := mmi.multimesh
	# el tile se compensa por la profundidad: en píxeles de pantalla
	# debe ser mayor que la diagonal del viewport, y a z=-prof una
	# unidad de mundo ocupa (D+prof)/D menos píxeles que en z=0
	var tile: float = (sqrt(_vw * _vw + _vh * _vh) + 256.0) * (DIST_CAMARA + prof) / DIST_CAMARA
	var mitad: float = tile * 0.5
	for i in puntos.size():
		var rel_x: float = fposmod(puntos[i][0].x - ship3d.x * factor + mitad, tile) - mitad
		var rel_y: float
		if band:
			rel_y = fposmod(rel_x * PENDIENTE_VIA + puntos[i][0].y + ship3d.y * factor + mitad, tile) - mitad
		else:
			rel_y = fposmod(puntos[i][0].y + ship3d.y * factor + mitad, tile) - mitad
		# la escala la aplica el shader (instance_custom y = tamaño);
		# aquí solo se pone la posición en el plano z=-prof
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY,
			Vector3(ship3d.x + rel_x, ship3d.y - rel_y, -prof)))

## Nubes volumétricas (Fase 3): cúmulos de icosaedros low-poly
## opacos apoyados en la superficie real (TierraMalla.altura),
## hundidos a media esfera, sin alfa ni plano de z. ~90 cúmulos
## repartidos por la esfera (salvo el cap de la plataforma) con
## 12–25 puffs cada uno, clavados al planeta (sin deriva). El
## color por instancia sigue la rampa base oscura →
## dorado → blanco según la altura dentro del cúmulo.
func _nubes_planeta() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 41
	var R := R_TIERRA
	var datos: Array = []  # [Transform3D, Color]
	var base := Texturas.PALETA["medio"].lerp(Texturas.PALETA["sombra"], 0.4)
	var med := Texturas.PALETA["crema"].lerp(Texturas.PALETA["calido"], 0.25)
	var cima := Texturas.PALETA["blanco"]
	var N := 140
	var dorado := PI * (3.0 - sqrt(5.0))
	for k in N:
		var y: float = 1.0 - (float(k) / float(N - 1)) * 2.0
		var rad: float = sqrt(max(0.0, 1.0 - y * y))
		var theta: float = dorado * float(k) + rnd.randf_range(-0.05, 0.05)
		var d := Vector3(cos(theta) * rad, y, sin(theta) * rad)
		# solo la cara que se ve desde la nave (plano z=0, cámara en
		# +z): las decoraciones en la cara oculta se veían colgando
		# del limbo como si flotaran
		if d.z < -0.15:
			continue
		if acos(clampf(d.y, -1.0, 1.0)) < 0.35:
			continue  # nada sobre la plataforma de despegue
		var tang := _tangentes(d)
		var n_puffs := rnd.randi_range(12, 25)
		for j in n_puffs:
			var rr := rnd.randfn(0.0, 95.0)
			var ang := rnd.randf() * TAU
			var off := (tang[0] as Vector3) * cos(ang) * rr + (tang[1] as Vector3) * sin(ang) * rr
			var dir := (d + off / R).normalized()
			var h := 55.0 * pow(rnd.randf(), 0.9)  # altura dentro del cúmulo
			var rx := rnd.randf_range(28.0, 70.0)
			var ry := rx * rnd.randf_range(0.5, 0.7)
			var rz := rx * rnd.randf_range(0.7, 1.0)
			var b := _orient_y(dir) * Basis.from_euler(Vector3(0.0, rnd.randf() * TAU, 0.0)) \
				* Basis.from_scale(Vector3(rx, ry, rz))
			# base sobre el mínimo de FACETA de su huella (radio del
			# puff): el cúmulo mantiene su capa `h`, pero nunca flota
			# por encima del punto más bajo de la faceta renderizada
			var h0 := TierraMallaScript.altura_faceta(dir)
			var h_min := TierraMallaScript.altura_min_faceta(dir, maxf(rx, rz), 6)
			var r_pos := R + maxf(h0 + h, h_min - 10.0) + ry
			var pos := dir * r_pos
			var hc := clampf(h / 55.0, 0.0, 1.0)
			var col: Color
			if hc < 0.30:
				col = base.lerp(med, hc / 0.30)
			else:
				col = med.lerp(cima, (hc - 0.30) / 0.70)
			col *= rnd.randf_range(0.95, 1.05) * (0.9 + 0.25 * hc)
			datos.append([Transform3D(b, pos), col])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = datos.size()
	mm.mesh = NubeMallaScript.generar()
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/nube_3d.gdshader")
	_nubes_mmi = MultiMeshInstance3D.new()
	_nubes_mmi.multimesh = mm
	_nubes_mmi.material_override = sm
	add_child(_nubes_mmi)
	for i in datos.size():
		_nubes_mmi.multimesh.set_instance_transform(i, datos[i][0])
		_nubes_mmi.multimesh.set_instance_color(i, datos[i][1])

## Dos vectores tangentes ortogonales a `dir`.
func _tangentes(dir: Vector3) -> Array:
	var ref := Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT
	var t1 := dir.cross(ref).normalized()
	var t2 := dir.cross(t1).normalized()
	return [t1, t2]

## Rotación que lleva el eje +Y sobre `dir` por el arco menor.
static func _orient_y(dir: Vector3) -> Basis:
	var eje: Vector3 = Vector3.UP.cross(dir)
	if eje.length_squared() < 1e-8:
		return Basis.IDENTITY if dir.y > 0.0 else Basis(Vector3(1.0, 0.0, 0.0), PI)
	return Basis(eje.normalized(), acos(clampf(Vector3.UP.dot(dir), -1.0, 1.0)))

func update(_pos2: Vector2, ship3d: Vector3, alt_norm: float, angulo: float) -> void:
	for sm in _sm_estrellas:
		(sm as ShaderMaterial).set_shader_parameter("subida", smoothstep(0.0, 0.35, alt_norm))
	_medir()
	# _g_fijo con identidad: el cielo va CLAVADO AL MUNDO (gira con
	# la Tierra al girar la nave), no a la pantalla. Sus coords
	# locales son las globales; el parallax de las estrellas se
	# calcula en _actualizar_mm_cielo a partir de ship3d.
	_g_fijo.rotation.z = 0.0
	_g_fijo.position = Vector3.ZERO
	var t := Time.get_ticks_msec() * 0.001
	_actualizar_mm_cielo(_mm_via, _puntos_via, ship3d, F_VIA_LACTEA, PROF_VIA, true)
	_actualizar_mm_cielo(_mm_estrellas, _puntos_estrellas, ship3d, F_VIA_LACTEA, PROF_ESTRELLAS)
	# galaxias: ancladas a la nave con deriva lentísima (offsets en
	# píxeles compensados por la profundidad)
	for gi in _galaxias.size():
		var base: Vector2 = _galaxias[gi][0]
		var g: MeshInstance3D = _galaxias[gi][1]
		var esc: float = float(_galaxias[gi][2])
		var f: float = (DIST_CAMARA + PROF_GALAXIA) / DIST_CAMARA
		g.mesh.size = Vector2(200.0 * esc, 200.0 * esc * 0.72) * f
		g.position = Vector3(ship3d.x + base.x * _vw * f, ship3d.y - base.y * _vh * f, -PROF_GALAXIA)
		g.position += Vector3(sin(t * 0.011 + float(gi) * 1.7),
			cos(t * 0.009 + float(gi) * 2.3), 0.0) * 30.0
	# estrellas fugaces
	for fg in _fugaces:
		var mi: MeshInstance3D = fg["sprite"]
		if float(fg["t0"]) < 0.0:
			if t >= float(fg["siguiente"]):
				var k_f := (DIST_CAMARA + 2000.0) / DIST_CAMARA
				var off_ini := Vector2(randf_range(-_vw * 0.5, _vw * 0.5),
					randf_range(-_vh * 0.5, -_vh * 0.1))
				var ini := Vector3(ship3d.x + off_ini.x * k_f, ship3d.y - off_ini.y * k_f, -2000.0)
				var fin := ini + Vector3(320.0 * k_f, -190.0 * k_f, 0.0)
				fg["inicio"] = ini
				fg["fin"] = fin
				fg["t0"] = t
				fg["dur"] = randf_range(0.7, 0.9)
				mi.rotation.z = atan2(fin.y - ini.y, fin.x - ini.x)
			else:
				continue
		var p: float = (t - float(fg["t0"])) / float(fg["dur"])
		if p >= 1.0:
			mi.visible = false
			fg["t0"] = -1.0
			fg["siguiente"] = t + randf_range(4.0, 9.0)
		else:
			mi.visible = true
			mi.position = (fg["inicio"] as Vector3).lerp(fg["fin"] as Vector3, p)
			(fg["mat"] as StandardMaterial3D).albedo_color.a = sin(PI * p) * 0.9

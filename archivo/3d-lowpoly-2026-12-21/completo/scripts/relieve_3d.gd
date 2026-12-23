class_name Relieve3D
extends Node3D
## Relieve de juguete sobre la Tierra: montañas redondeadas con
## nieve (esferas aplastadas, shader montana_3d) y árboles de copa
## esponjosa (esfera principal + 2 satélites, shader copa_3d) como
## MultiMesh. La máscara tierra/mar y el ruido de vegetación
## reproducen EXACTAMENTE los ruidos de tierra_3d.gdshader (mismo
## hash, FBM y warp), así ningún árbol ni montaña cae sobre el mar.
## Orientación radial: el eje local Y apunta hacia fuera.

const TierraMallaScript := preload("res://scripts/tierra_malla.gd")

const R := 3840.0  # = FisicaCohete.R_JUEGO_T / Fondo3D.R_TIERRA

func _ready() -> void:
	var tierra: Array = []  # [dirección, continente, ruido veg]
	var N := 24000
	var dorado := PI * (3.0 - sqrt(5.0))
	for i in N:
		var y: float = 1.0 - (float(i) / float(N - 1)) * 2.0
		var rad: float = sqrt(max(0.0, 1.0 - y * y))
		var theta: float = dorado * float(i)
		var q := Vector3(cos(theta) * rad, y, sin(theta) * rad)
		var c: float = _cont(q)
		if c >= 0.52:
			tierra.append([q, c, _fbm(q * 38.0 + Vector3(13.1, 13.1, 13.1))])
	# montañas: continente alto y cresta ridged marcada
	var montanas: Array = []
	for d in tierra:
		var cresta: float = 1.0 - abs(2.0 * _fbm(d[0] * 26.0 + Vector3(7.7, 7.7, 7.7)) - 1.0)
		if float(d[1]) > 0.54 and cresta > 0.82 and float(d[0].z) >= -0.15:
			montanas.append(d[0])
	montanas.shuffle()
	montanas = montanas.slice(0, mini(130, montanas.size()))
	# árboles: tierra interior con ruido de vegetación alto (no
	# solo la franja de costa: bosques sobre los continentes)
	var candidatos: Array = []
	for d in tierra:
		if float(d[2]) >= 0.48:
			candidatos.append(d[0])
	# centros de arboleda en la cara visible (z >= -0.15): los que
	# caían en la cara oculta se veían colgando del limbo
	var cerca: Array = []
	for q in candidatos:
		if (q as Vector3).z >= -0.15:
			cerca.append(q)
	cerca.shuffle()
	var centros: Array = cerca.slice(0, mini(260, cerca.size()))
	if centros.size() < 260:
		candidatos.shuffle()
		for q in candidatos:
			if centros.size() >= 260:
				break
			if not centros.has(q):
				centros.append(q)
	_crear_montanas(montanas)
	_crear_arboles(centros)

## Montañas: conos facetados (7 lados) hundidos en la superficie;
## la nieve la pone el shader por altura local. Las esferas de
## antes se leían como bolas flotantes: el cono se lee como pico.
func _crear_montanas(dirs: Array) -> void:
	if dirs.is_empty():
		return
	# solo en terreno local suave: en pendientes fuertes la faceta
	# de delante oculta la base y al subir parece deslizarse
	var sel: Array = []  # [dir, sx, sy]
	for i in dirs.size():
		var dir: Vector3 = dirs[i]
		var sx: float = 0.8 + 0.6 * _u1(i)
		var sy: float = 0.7 + 0.8 * _u2(i)
		if TierraMallaScript.subida_faceta(dir, 100.0, 8) > 15.0:
			continue
		sel.append([dir, sx, sy])
	if sel.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = sel.size()
	var cono := CylinderMesh.new()
	cono.top_radius = 8.0
	cono.bottom_radius = 38.0
	cono.height = 80.0
	cono.radial_segments = 7
	mm.mesh = cono
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/montana_3d.gdshader")
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = sm
	add_child(mmi)
	var colores := [Color(0.38, 0.24, 0.13), Color(0.48, 0.31, 0.16), Color(0.33, 0.20, 0.11)]
	for i in sel.size():
		var dir: Vector3 = sel[i][0]
		var sx: float = sel[i][1]
		var sy: float = sel[i][2]
		var b := _orient_y(dir) * Basis.from_scale(Vector3(sx, sy, sx))
		# base sobre el mínimo de FACETA de la huella (radio de la
		# base): la faceta renderizada difiere de la altura suave
		# hasta 115 u en escarpes; plantar sobre la faceta evita que
		# la base flote o se hunda al subir la cámara
		var h_min := TierraMallaScript.altura_min_faceta(dir, 38.0 * sx, 8)
		# hundido 20: la base debe intersectar la faceta por delante
		# siempre; con 6 se veía posada sobre la arista y al subir la
		# faceta cercana caía más rápido que el cono (parecía deslizarse)
		mm.set_instance_transform(i, Transform3D(b, dir * (R + h_min - 20.0 + 40.0 * sy)))
		mm.set_instance_color(i, colores[int(_u1(i + 500) * 3.0) % 3])

## Árboles «broccoli» (Fase 2): racimos de 5–9 icosaedras low-poly
## por árbol, hundidas en el suelo y agrupadas en arboledas de 4–9
## árboles. Un solo MultiMesh de copas + uno de troncos. Colores
## oliva dorado derivados de PALETA (lit/calido/medio).
func _crear_arboles(centros: Array) -> void:
	if centros.is_empty():
		return
	# arboledas: árboles dispersos en el plano tangente de cada centro
	var arboles: Array = []  # [dirección, semilla]
	for gi in centros.size():
		var c: Vector3 = centros[gi]
		var tang := _tangentes(c)
		var n := 4 + int(_u1(gi * 31 + 7) * 6.0)
		for k in n:
			var a1 := (_u1(gi * 131 + k * 17) - 0.5) * 260.0
			var a2 := (_u2(gi * 131 + k * 19) - 0.5) * 260.0
			var d := (c + (tang[0] as Vector3) * (a1 / R) + (tang[1] as Vector3) * (a2 / R)).normalized()
			if d.z < -0.15:
				continue
			arboles.append([d, gi * 1000 + k])
	var troncos: Array = []  # [Transform3D, Color]
	var copas: Array = []    # [Transform3D, Color]
	for ti in arboles.size():
		var dir: Vector3 = arboles[ti][0]
		var semilla: int = arboles[ti][1]
		# solo donde el terreno circundante no sube mucho por encima
		# (ventana de 150 u): una faceta más alta de delante oculta la
		# base y al subir el árbol parece deslizarse por la ladera
		if TierraMallaScript.subida_faceta(dir, 150.0, 8) > 12.0:
			continue
		var h_fac := TierraMallaScript.altura_faceta(dir)
		var b0 := _orient_y(dir)
		var tang := _tangentes(dir)
		var t1: Vector3 = tang[0]
		var t2: Vector3 = tang[1]
		# tronco grueso y corto (alto 14), base sobre la faceta
		var ts := 0.9 + 0.4 * _u1(semilla + 3)
		troncos.append([Transform3D(b0 * Basis.from_scale(Vector3(ts, 1.0, ts)),
			dir * (R + h_fac - 14.0 + 7.0)), Texturas.PALETA["sombra"]])
		# copa principal: radio 20–32 vertical, base sobre el mínimo
		# de FACETA de su huella (la altura suave difiere de la
		# faceta renderizada hasta 115 u: plantar sobre ella era lo
		# que hacía cambiar el apoyo al subir)
		var ry := 20.0 + 12.0 * _u2(semilla + 5)
		var rx := ry * (0.9 + 0.3 * _u1(semilla + 9))
		var col := _color_oliva(semilla)
		var h_copa := TierraMallaScript.altura_min_faceta(dir, rx, 6)
		copas.append([Transform3D(b0 * Basis.from_euler(Vector3(0.0, _u1(semilla + 11) * TAU, 0.0))
			* Basis.from_scale(Vector3(rx, ry, rx)), dir * (R + h_copa - 18.0 + ry)), col])
		# satélites: 4–8 esferas en el plano tangente, también hundidas
		var n_sat := 4 + int(_u1(semilla + 13) * 5.0)
		for k in n_sat:
			var rr := 14.0 + 16.0 * _u2(semilla + 23 + k * 7)
			var ang := _u1(semilla + 29 + k * 11) * TAU
			var s := 0.45 + 0.35 * _u1(semilla + 41 + k * 17)
			# base sobre el mínimo de FACETA de SU huella (dirección
			# de la satélite, no la del árbol) y hundida 3: plantar
			# sobre la altura suave hacía flotar o enterrar la base
			# al subir la cámara
			var d_sat := (dir + (t1 * cos(ang) + t2 * sin(ang)) * (rr / R)).normalized()
			var h_sat := TierraMallaScript.altura_min_faceta(d_sat, rx * s, 4)
			var pos := d_sat * (R + h_sat - 14.0 + ry * s)
			copas.append([Transform3D(b0 * Basis.from_euler(Vector3(0.0, _u1(semilla + 53 + k * 19) * TAU, 0.0))
				* Basis.from_scale(Vector3(rx * s, ry * s, rx * s)), pos),
				col.lerp(Texturas.PALETA["calido"], 0.3 * _u2(semilla + 61 + k * 23))])
	_mmi_cilindros(troncos, 2.4, 2.8, 14.0, 7)
	_mmi_esferas(copas, 8, 4)

## Oliva dorado: entre el medio-lit oscuro y el lit-calido claro.
func _color_oliva(semilla: int) -> Color:
	var oscuro := Texturas.PALETA["medio"].lerp(Texturas.PALETA["lit"], 0.6)
	var claro := Texturas.PALETA["lit"].lerp(Texturas.PALETA["calido"], 0.35)
	return oscuro.lerp(claro, _u1(semilla + 500))

## MultiMesh de cilindros (troncos) con color por instancia.
func _mmi_cilindros(datos: Array, r_arriba: float, r_abajo: float,
		alto: float, seg: int) -> void:
	if datos.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = datos.size()
	var cil := CylinderMesh.new()
	cil.top_radius = r_arriba
	cil.bottom_radius = r_abajo
	cil.height = alto
	cil.radial_segments = seg
	mm.mesh = cil
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	add_child(mmi)
	for i in datos.size():
		mm.set_instance_transform(i, datos[i][0])
		mm.set_instance_color(i, datos[i][1])

## MultiMesh de esferas unidad (copas) con el shader de fresnel.
func _mmi_esferas(datos: Array, seg: int, rings: int) -> void:
	if datos.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = datos.size()
	var esf := SphereMesh.new()
	esf.radius = 1.0
	esf.height = 2.0
	esf.radial_segments = seg
	esf.rings = rings
	mm.mesh = esf
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/copa_3d.gdshader")
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = sm
	add_child(mmi)
	for i in datos.size():
		mm.set_instance_transform(i, datos[i][0])
		mm.set_instance_color(i, datos[i][1])

## Dos vectores tangentes ortogonales a `dir`.
func _tangentes(dir: Vector3) -> Array:
	var ref := Vector3.FORWARD if absf(dir.z) < 0.9 else Vector3.RIGHT
	var t1 := dir.cross(ref).normalized()
	var t2 := dir.cross(t1).normalized()
	return [t1, t2]

## Rotación que lleva el eje +Y (eje de la malla) sobre `dir`
## por el arco menor (Basis(Vector3, Vector3) no existe en Godot 4).
static func _orient_y(dir: Vector3) -> Basis:
	var eje: Vector3 = Vector3.UP.cross(dir)
	if eje.length_squared() < 1e-8:
		return Basis.IDENTITY if dir.y > 0.0 else Basis(Vector3(1.0, 0.0, 0.0), PI)
	return Basis(eje.normalized(), acos(clampf(Vector3.UP.dot(dir), -1.0, 1.0)))

## Escalas pseudo-aleatorias DETERMINISTAS por índice.
static func _u1(i: int) -> float:
	return fposmod(sin(float(i) * 12.9898) * 43758.5453, 1.0)

static func _u2(i: int) -> float:
	return fposmod(sin(float(i) * 78.233) * 43758.5453, 1.0)

# --- espejo en GDScript del ruido del shader (mismas constantes) ---
static func _hash(p: Vector3) -> float:
	return fposmod(sin(p.dot(Vector3(127.1, 311.7, 74.7))) * 43758.5453123, 1.0)

static func _vnoise(p: Vector3) -> float:
	var i: Vector3 = p.floor()
	var f: Vector3 = p - i
	f = f * f * (Vector3.ONE * 3.0 - f * 2.0)
	var c000 := _hash(i)
	var c100 := _hash(i + Vector3(1, 0, 0))
	var c010 := _hash(i + Vector3(0, 1, 0))
	var c110 := _hash(i + Vector3(1, 1, 0))
	var c001 := _hash(i + Vector3(0, 0, 1))
	var c101 := _hash(i + Vector3(1, 0, 1))
	var c011 := _hash(i + Vector3(0, 1, 1))
	var c111 := _hash(i + Vector3(1, 1, 1))
	return lerpf(
		lerpf(lerpf(c000, c100, f.x), lerpf(c010, c110, f.x), f.y),
		lerpf(lerpf(c001, c101, f.x), lerpf(c011, c111, f.x), f.y), f.z)

static func _fbm(p: Vector3) -> float:
	var v := 0.0
	var a := 0.55
	var off := Vector3.ZERO
	for _i in 4:
		v += a * _vnoise(p + off)
		p *= 2.15
		a *= 0.55
		off += Vector3(11.3, 5.1, 7.7)
	return v

## Continente como en tierra_3d.gdshader: warp mínimo + FBM×18.
static func _cont(q: Vector3) -> float:
	var warp := Vector3(_vnoise(q * 12.0 + Vector3(1.7, 1.7, 1.7)),
		_vnoise(q * 12.0 + Vector3(9.1, 9.1, 9.1)),
		_vnoise(q * 12.0 + Vector3(4.4, 4.4, 4.4))) - Vector3(0.5, 0.5, 0.5)
	return _fbm((q + warp * 0.12) * 18.0)

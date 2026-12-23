class_name Flora3D
extends Node3D
## Flora 3D (Ruta B): siluetas de vegetación como billboards sobre la
## cáscara de la Tierra. Reutiliza los generadores de formas de
## flora.gd (tallos con cabezuelas, juncos, hierbas, árboles...), los
## rasteriza una vez a texturas de silueta blanca y coloca 8 variantes
## en 3 filas (MultiMeshInstance3D, 8 draw calls en total). El viento
## de flora.gd no se porta: las siluetas quedan estáticas (deuda menor
## asumida en la Fase 7 del plan).

const W_TEX := 80
const H_TEX := 224
const OX := 40.0  # origen horizontal en la textura
const OY := 218.0  # origen vertical (base de la planta)

func _ready() -> void:
	var R := 3840.0  # FisicaCohete.R_JUEGO_T / Fondo3D.R_TIERRA
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 7
	# variantes: [semilla, generador] — 8 siluetas distintas
	var generadores: Array = [
		[11, func(r: RandomNumberGenerator) -> Node2D: return Flora._tallo_cabezuelas(r, 1.0, Color.WHITE, null)],
		[12, func(r: RandomNumberGenerator) -> PackedVector2Array: return Flora._junco(r, 1.0)],
		[13, func(r: RandomNumberGenerator) -> PackedVector2Array: return Flora._hierba(r, 1.0)],
		[14, func(r: RandomNumberGenerator) -> Node2D: return Flora._hojas_lanceoladas(r, 1.0, Color.WHITE, null)],
		[15, func(r: RandomNumberGenerator) -> Node2D: return Flora._arbol_abanico(r, 1.0, Color.WHITE, null)],
		[16, func(r: RandomNumberGenerator) -> PackedVector2Array: return Flora._arbusto(r, 1.0)],
		[21, func(r: RandomNumberGenerator) -> Node2D: return Flora._tallo_cabezuelas(r, 1.0, Color.WHITE, null)],
		[22, func(r: RandomNumberGenerator) -> PackedVector2Array: return Flora._junco(r, 1.0)],
	]
	var texturas: Array = []
	for g in generadores:
		var r := RandomNumberGenerator.new()
		r.seed = int(g[0])
		var forma: Variant = g[1].call(r)
		var imagen := Image.create(W_TEX, H_TEX, false, Image.FORMAT_RGBA8)
		imagen.fill(Color(0, 0, 0, 0))
		if forma is Node2D:
			for f in _extraer_formas(forma):
				_pintar(imagen, f)
		else:
			_rellenar(imagen, forma as PackedVector2Array)
		texturas.append(ImageTexture.create_from_image(imagen))
	# filas: color y escala, como en la flora 2D de fondo.gd
	var filas: Array = [
		[Color(0.11, 0.08, 0.06), 0.62],
		[Color(0.07, 0.05, 0.038), 1.0],
		[Color(0.045, 0.033, 0.025), 1.45],
	]
	var circ := PI * 7680.0
	# datos por variante: [posición, alto, color]
	var por_variante: Array = []
	for i in texturas.size():
		por_variante.append([])
	for fila in filas:
		var color: Color = fila[0]
		var esc: float = float(fila[1])
		var n := int(circ / 24.0)
		var alto := 200.0 * esc
		var ancho := alto * float(W_TEX) / float(H_TEX)
		for i in n:
			var phi := TAU * float(i) / float(n) + 0.08 * float((i % 3) - 1)
			# tilt pequeño: con 0.3 rad la flora salía a ±1150 en z,
			# parte detrás de la cámara (z>870) y parte oculta
			var tilt := rnd.randf_range(-0.02, 0.02)
			var dir := Vector3(sin(phi) * cos(tilt), cos(phi) * cos(tilt), sin(tilt)).normalized()
			var pos := dir * (R + alto * 0.42)
			por_variante[rnd.randi_range(0, texturas.size() - 1)].append([pos, Vector2(ancho, alto), color])
	for v in texturas.size():
		var datos: Array = por_variante[v]
		if datos.is_empty():
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.instance_count = datos.size()
		var q := QuadMesh.new()
		q.size = Vector2.ONE
		mm.mesh = q
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_texture = texturas[v]
		mat.vertex_color_use_as_albedo = true
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.material_override = mat
		add_child(mmi)
		for i in datos.size():
			var d: Array = datos[i]
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3((d[1] as Vector2).x, (d[1] as Vector2).y, 1.0)), d[0] as Vector3))
			mm.set_instance_color(i, d[2] as Color)

## Extrae las formas (polígonos y trazos) de un nodo de flora.gd,
## recursivamente: [tipo, puntos, ancho].
func _extraer_formas(nodo: Node) -> Array:
	var out: Array = []
	if nodo is Line2D:
		var l := nodo as Line2D
		out.append(["linea", l.points, l.width])
	elif nodo is Polygon2D:
		var p := nodo as Polygon2D
		out.append(["poligono", p.polygon, 0.0])
	for hijo in nodo.get_children():
		out.append_array(_extraer_formas(hijo))
	return out

func _pintar(imagen: Image, forma: Array) -> void:
	if forma[0] == "linea":
		_trazo(imagen, forma[1] as PackedVector2Array, float(forma[2]))
	else:
		_rellenar(imagen, forma[1] as PackedVector2Array)

func _rellenar(imagen: Image, pts: PackedVector2Array) -> void:
	if pts.size() < 3:
		return
	var minx := 1e9
	var maxx := -1e9
	var miny := 1e9
	var maxy := -1e9
	for p in pts:
		minx = minf(minx, p.x)
		maxx = maxf(maxx, p.x)
		miny = minf(miny, p.y)
		maxy = maxf(maxy, p.y)
	var x0 := maxi(0, int(floor(OX + minx)) - 1)
	var x1 := mini(W_TEX - 1, int(ceil(OX + maxx)) + 1)
	var y0 := maxi(0, int(floor(OY + miny)) - 1)
	var y1 := mini(H_TEX - 1, int(ceil(OY + maxy)) + 1)
	for py in range(y0, y1 + 1):
		for px in range(x0, x1 + 1):
			var lx := float(px) - OX
			var ly := float(py) - OY
			if _dentro(lx, ly, pts):
				imagen.set_pixel(px, py, Color(1, 1, 1, 1))

func _dentro(x: float, y: float, pts: PackedVector2Array) -> bool:
	var dentro := false
	var n := pts.size()
	for i in n:
		var a := pts[i]
		var b := pts[(i + 1) % n]
		if (a.y > y) != (b.y > y):
			var xin: float = a.x + (y - a.y) * (b.x - a.x) / (b.y - a.y)
			if x < xin:
				dentro = not dentro
	return dentro

func _trazo(imagen: Image, pts: PackedVector2Array, ancho: float) -> void:
	if pts.size() < 2:
		return
	var radio := ancho * 0.5
	var x0 := int(maxf(0.0, floor(OX + pts[0].x) - radio - 1.0))
	var x1 := int(minf(float(W_TEX) - 1.0, ceil(OX + pts[0].x) + radio + 1.0))
	var y0 := int(maxf(0.0, floor(OY + pts[0].y) - radio - 1.0))
	var y1 := int(minf(float(H_TEX) - 1.0, ceil(OY + pts[0].y) + radio + 1.0))
	for p in pts:
		x0 = int(maxf(0.0, minf(float(x0), floor(OX + p.x) - radio - 1.0)))
		x1 = int(minf(float(W_TEX) - 1.0, maxf(float(x1), ceil(OX + p.x) + radio + 1.0)))
		y0 = int(maxf(0.0, minf(float(y0), floor(OY + p.y) - radio - 1.0)))
		y1 = int(minf(float(H_TEX) - 1.0, maxf(float(y1), ceil(OY + p.y) + radio + 1.0)))
	for py in range(y0, y1 + 1):
		for px in range(x0, x1 + 1):
			var lx := float(px) - OX
			var ly := float(py) - OY
			for s in range(pts.size() - 1):
				if _dist_seg(lx, ly, pts[s], pts[s + 1]) <= radio:
					imagen.set_pixel(px, py, Color(1, 1, 1, 1))
					break

func _dist_seg(px: float, py: float, a: Vector2, b: Vector2) -> float:
	var ab := b - a
	var t := clampf(((Vector2(px, py) - a).dot(ab)) / maxf(0.001, ab.length_squared()), 0.0, 1.0)
	return (Vector2(px, py) - (a + ab * t)).length()

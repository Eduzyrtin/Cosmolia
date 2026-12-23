class_name Mallas
extends RefCounted
## Mallas 2D y MultiMesh que comparten las capas pintadas del mundo.

const CHISPAS: Array[Color] = [Color("#fff6e0"), Color("#ffdf9e"), Color("#ffbe63"),
	Color("#ff9d3d"), Color("#e5761d")]
const PESOS: PackedFloat32Array = [3.0, 4.0, 3.0, 2.0, 1.0]
const CREMA := Color("#ffe0aa")

static var _cuadro: ArrayMesh

## Color de chispa al azar, con los pesos del boceto.
static func chispa(rnd: RandomNumberGenerator) -> Color:
	return CHISPAS[rnd.rand_weighted(PESOS)]

## Cuadrado de -1 a 1 con UV de 0 a 1 (v = 0 arriba).
static func cuadro() -> ArrayMesh:
	if _cuadro == null:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = PackedVector2Array([Vector2(-1, -1), Vector2(1, -1),
			Vector2(1, 1), Vector2(-1, 1)])
		a[Mesh.ARRAY_TEX_UV] = PackedVector2Array([Vector2(0, 0), Vector2(1, 0),
			Vector2(1, 1), Vector2(0, 1)])
		a[Mesh.ARRAY_INDEX] = PackedInt32Array([0, 1, 2, 0, 2, 3])
		_cuadro = ArrayMesh.new()
		_cuadro.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return _cuadro

## Corona circular alrededor de un astro. `niveles` = (altura sobre `radio`,
## v de textura, alfa), de dentro afuera; u da `repite` vueltas de textura.
## `onda` hace variar el alfa a lo largo del horizonte.
static func corona(radio: float, niveles: PackedVector3Array, repite: float,
		segmentos: int, color := Color.WHITE, onda := 0.0) -> ArrayMesh:
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var n := niveles.size()
	for i in segmentos + 1:
		var k := float(i) / segmentos
		var dir := Vector2.from_angle(k * TAU - PI / 2.0)
		var var_a := 1.0 - onda * (0.5 + 0.5 * sin(k * TAU * 23.0 + 1.3) * sin(k * TAU * 9.0 + 0.4))
		for v in niveles:
			pts.append(dir * (radio + v.x))
			uvs.append(Vector2(k * repite, v.y))
			cols.append(Color(color, color.a * v.z * var_a))
		if i > 0:
			for j in n - 1:
				var b := i * n + j
				var a := b - n
				idx.append_array([a, a + 1, b + 1, a, b + 1, b])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = pts
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m

static func material(nombre: String) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/%s.gdshader" % nombre)
	return sm

static func pieza(malla: Mesh, mat: Material = null, tex: Texture2D = null) -> MeshInstance2D:
	var m := MeshInstance2D.new()
	m.mesh = malla
	m.material = mat
	m.texture = tex
	return m

## Añade una instancia al búfer de un MultiMesh 2D con color y datos propios.
static func apuntar(buf: PackedFloat32Array, t: Transform2D, c: Color, d: Color) -> void:
	buf.append_array([t.x.x, t.y.x, 0.0, t.origin.x, t.x.y, t.y.y, 0.0, t.origin.y,
		c.r, c.g, c.b, c.a, d.r, d.g, d.b, d.a])

static func multi(buf: PackedFloat32Array, mat: Material, tex: Texture2D = null) -> MultiMeshInstance2D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_2D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = cuadro()
	mm.instance_count = buf.size() / 16
	mm.buffer = buf
	var nodo := MultiMeshInstance2D.new()
	nodo.multimesh = mm
	nodo.material = mat
	nodo.texture = tex
	# el motor guarda el rectángulo del primer dibujo para descartar lo que
	# queda fuera; los shaders mueven los vértices, así que se fija a mano
	RenderingServer.canvas_item_set_custom_rect(nodo.get_canvas_item(), true,
		Rect2(-3e4, -3e4, 6e4, 6e4))
	return nodo

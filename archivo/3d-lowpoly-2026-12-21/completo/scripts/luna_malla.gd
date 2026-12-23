class_name LunaMalla
extends RefCounted
## Luna low-poly: malla CPU (rejilla lat/lon 64×32) con cráteres
## GEOMÉTRICOS — interior deprimido, anillo elevado y eyección —
## y color por vértice en grises de Luna real (tierras altas claras,
## maria oscuros, interior de cráter oscuro, anillo claro). La
## semilla por partida viene de Luna.semilla(). Radio visual 512 y
## relieve ±8 u: dentro de la hitbox, no la toca. El shader solo
## ilumina (3 bandas por faceta), igual que la Tierra.

const R := 512.0
const SEG := 64
const RINGS := 32

static func generar(semilla: Vector3) -> ArrayMesh:
	var craters := _crateres(semilla)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	for ir in range(RINGS - 1):
		var lat0 := -PI * 0.5 + PI * float(ir) / float(RINGS - 1)
		var lat1 := -PI * 0.5 + PI * float(ir + 1) / float(RINGS - 1)
		for iseg in SEG:
			var lon0 := TAU * float(iseg) / float(SEG)
			var lon1 := TAU * float(iseg + 1) / float(SEG)
			var a := _punto(lat0, lon0, semilla, craters)
			var b := _punto(lat1, lon0, semilla, craters)
			var c := _punto(lat1, lon1, semilla, craters)
			var d := _punto(lat0, lon1, semilla, craters)
			_tri(verts, norms, cols, a, b, d)
			_tri(verts, norms, cols, b, c, d)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = norms
	arrays[Mesh.ARRAY_COLOR] = cols
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return m

## 90 cráteres: [dirección, radio angular, profundidad, altura anillo].
static func _crateres(semilla: Vector3) -> Array:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = int(absf(semilla.x * 917.0 + semilla.y * 389.0 + semilla.z * 271.0)) % 100000 + 7
	var out: Array = []
	for _i in 90:
		var q := Vector3(rnd.randf_range(-1.0, 1.0), rnd.randf_range(-1.0, 1.0),
			rnd.randf_range(-1.0, 1.0))
		if q.length() < 0.2:
			continue
		out.append([q.normalized(), deg_to_rad(rnd.randf_range(1.5, 5.0)),
			rnd.randf_range(4.0, 9.0), rnd.randf_range(2.0, 4.0)])
	return out

## [posición, color] de un punto de la Luna según su relieve.
static func _punto(lat: float, lon: float, semilla: Vector3, craters: Array) -> Array:
	var q := Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))
	var h := 3.0 * (_fbm(q * 6.0 + semilla) - 0.5)
	var interior := 0.0  # 0..1: cuánto está dentro de un cráter
	var anillo := 0.0    # 0..1: cuánto está sobre un anillo
	for cr in craters:
		var centro: Vector3 = cr[0]
		var radio: float = cr[1]
		var cos_d := clampf(q.dot(centro), -1.0, 1.0)
		if cos_d <= cos(radio * 2.6):
			continue
		var t := acos(cos_d) / radio  # distancia en radios de cráter
		if t < 1.0:
			var f := 1.0 - smoothstep(0.25, 1.0, t)
			h -= float(cr[2]) * f
			interior = maxf(interior, f)
			anillo = maxf(anillo, exp(-pow((t - 1.0) * 3.0, 2.0)))
		else:
			anillo = maxf(anillo, exp(-pow((t - 1.0) * 3.0, 2.0)))
			h += float(cr[3]) * 0.35 * maxf(0.0, 1.0 - (t - 1.0) / 1.6)
	h = clampf(h, -8.0, 8.0)  # relieve ±8: dentro de la hitbox (512)
	# color: grises neutros (ligeramente cálidos)
	var n := _fbm(q * 6.0 + semilla)
	var g := lerpf(0.62, 0.78, smoothstep(0.40, 0.65, n))
	var m := _fbm(q * 3.2 + semilla * 1.7)  # maria oscuros
	g = lerpf(g, 0.42, smoothstep(0.52, 0.56, m))
	g = lerpf(g, 0.38, interior * 0.7)   # interior de cráter
	g = lerpf(g, 0.86, anillo * 0.6)     # anillo brillante
	return [q * (R + h), _gris(g)]

static func _gris(g: float) -> Color:
	var v := clampf(g, 0.0, 1.0)
	return Color(v * 1.03, v, v * 0.97)

## Un triángulo con normal plana común a sus 3 vértices.
static func _tri(verts: PackedVector3Array, norms: PackedVector3Array,
		cols: PackedColorArray, a: Array, b: Array, c: Array) -> void:
	var n: Vector3 = (b[0] - a[0]).cross(c[0] - a[0])
	if n.length_squared() < 1e-6:  # polo degenerado
		n = a[0].normalized()
	else:
		n = n.normalized()
	for v in [a, b, c]:
		verts.append(v[0])
		norms.append(n)
		cols.append(v[1])

# --- espejo del ruido (mismas constantes que tierra_malla.gd) ---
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

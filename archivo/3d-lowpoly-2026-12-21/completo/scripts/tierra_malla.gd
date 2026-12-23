class_name TierraMalla
extends RefCounted
## Tierra low-poly (Fase 1): esfera generada en CPU con relieve
## REAL en la malla, no en el shader. El desplazamiento radial
## usa EXACTAMENTE los ruidos de relieve_3d.gd (mismo hash, FBM y
## warp): océano hundido, tierra en meseta con escarpe de costa y
## colinas de cresta. Normales planas por cara (vértices
## duplicados por triángulo) y color por vértice: el shader solo
## ilumina, no inventa textura. El relieve visual (≤ ~120 u)
## queda dentro de la atmósfera y NO toca la hitbox (R = 3840).

const R := 3840.0
const SEG := 96    # meridianos
const RINGS := 48  # anillos de latitud

static func generar() -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	for ir in range(RINGS - 1):
		var lat0 := -PI * 0.5 + PI * float(ir) / float(RINGS - 1)
		var lat1 := -PI * 0.5 + PI * float(ir + 1) / float(RINGS - 1)
		for iseg in SEG:
			var lon0 := TAU * float(iseg) / float(SEG)
			var lon1 := TAU * float(iseg + 1) / float(SEG)
			var a := _punto(lat0, lon0)
			var b := _punto(lat1, lon0)
			var c := _punto(lat1, lon1)
			var d := _punto(lat0, lon1)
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

## Altura radial del relieve en una dirección (misma función que
## usa la malla: relieve_3d.gd coloca montañas y árboles sobre la
## superficie real, no sobre la esfera base).
static func altura(q: Vector3) -> float:
	var r := _relieve(q)
	# misma meseta de despegue que en _punto: sin esto, árboles y
	# nubes cerca de la plataforma se colocaban sobre una altura
	# distinta de la superficie real y se veían flotando
	var cap := 1.0 - smoothstep(0.10, 0.70, acos(clampf(q.y, -1.0, 1.0)))
	return _suavizar(q, lerpf(-40.0 * float(r[0]) + 12.0 * _fbm(q * 5.0 + Vector3(31.7, 31.7, 31.7)),
		45.0 + 20.0 * _fbm(q * 4.0 + Vector3(3.3, 3.3, 3.3)) + 10.0 * _fbm(q * 10.0 + Vector3(7.1, 7.1, 7.1)) + 25.0 * smoothstep(0.70, 0.92, float(r[2])),
		maxf(float(r[3]), cap)))

## Mínimo de altura en la huella de radio `radio` alrededor de `q`
## (centro + anillo). La decoración se planta sobre este mínimo:
## la altura del centro dejaba bases flotando cuando la huella
## caía por un escarpe o una cresta (hasta 112 u en 20 u) o la
## faceta quedaba por debajo de la superficie lisa (hasta 11 u).
static func altura_min(q: Vector3, radio: float, n: int = 6) -> float:
	var h_min := altura(q)
	if radio <= 0.0:
		return h_min
	var ref := Vector3.FORWARD if absf(q.z) < 0.9 else Vector3.RIGHT
	var t1 := q.cross(ref).normalized()
	var t2 := q.cross(t1).normalized()
	for k in n:
		var ang := TAU * float(k) / float(n)
		var qq := (q + (t1 * cos(ang) + t2 * sin(ang)) * (radio / R)).normalized()
		h_min = minf(h_min, altura(qq))
	return h_min

## Altura de la FACETA renderizada en `q` (distancia radial − R):
## intersección del rayo desde el origen con el triángulo de la
## rejilla que contiene a `q`, con los vértices de `_punto`. Es lo
## que se ve en pantalla: en valles la faceta queda por encima de
## la curva suave y en crestas por debajo, así que plantar con
## `altura()` dejaba el apoyo siempre desplazado. La rejilla se
## calcula una sola vez (estática) y se reutiliza.
static var _rejilla: Array = []  # fila por anillo de latitud

static func _asegurar_rejilla() -> void:
	if not _rejilla.is_empty():
		return
	for ir in range(RINGS):
		var lat := -PI * 0.5 + PI * float(ir) / float(RINGS - 1)
		var fila := PackedVector3Array()
		for iseg in SEG:
			fila.append((_punto(lat, TAU * float(iseg) / float(SEG)) as Array)[0])
		_rejilla.append(fila)

static func altura_faceta(q: Vector3) -> float:
	_asegurar_rejilla()
	var qq := q.normalized()
	var lat := asin(clampf(qq.y, -1.0, 1.0))
	var lon := atan2(qq.z, qq.x)
	if lon < 0.0:
		lon += TAU
	var fi := clampf((lat + PI * 0.5) / PI * float(RINGS - 1), 0.0, float(RINGS - 2))
	var ir := int(floor(fi))
	var fj := fposmod(lon / TAU * float(SEG), float(SEG))
	var iseg := int(floor(fj))
	var v := fi - float(ir)
	var u := fj - float(iseg)
	var nxt := (iseg + 1) % SEG
	var a: Vector3 = _rejilla[ir][iseg]
	var b: Vector3 = _rejilla[ir + 1][iseg]
	var c: Vector3 = _rejilla[ir + 1][nxt]
	var d: Vector3 = _rejilla[ir][nxt]
	# triángulo por (u,v): a(0,0) b(0,1) d(1,0) si u+v<=1, si no
	# b(0,1) c(1,1) d(1,0); interpolación baricéntrica en 3D
	var p: Vector3
	if u + v <= 1.0:
		p = (1.0 - u - v) * a + v * b + u * d
	else:
		p = (1.0 - u) * b + (u + v - 1.0) * c + (1.0 - v) * d
	return p.length() - R

## Mínimo de altura de FACETA en la huella de radio `radio`
## alrededor de `q` (centro + anillo): base de apoyo real de la
## decoración sobre la malla poligonal.
static func altura_min_faceta(q: Vector3, radio: float, n: int = 6) -> float:
	var h_min := altura_faceta(q)
	if radio <= 0.0:
		return h_min
	var ref := Vector3.FORWARD if absf(q.z) < 0.9 else Vector3.RIGHT
	var t1 := q.cross(ref).normalized()
	var t2 := q.cross(t1).normalized()
	for k in n:
		var ang := TAU * float(k) / float(n)
		var qq := (q + (t1 * cos(ang) + t2 * sin(ang)) * (radio / R)).normalized()
		h_min = minf(h_min, altura_faceta(qq))
	return h_min

## Rango (máx − mín) de altura de faceta en la huella de radio
## `radio` alrededor de `q`: la decoración solo se planta donde el
## terreno local es suave. En pendientes fuertes la faceta de
## delante oculta la base y, al subir, parece deslizarse.
static func rango_faceta(q: Vector3, radio: float, n: int = 6) -> float:
	var h_min := altura_faceta(q)
	var h_max := h_min
	if radio <= 0.0:
		return 0.0
	var ref := Vector3.FORWARD if absf(q.z) < 0.9 else Vector3.RIGHT
	var t1 := q.cross(ref).normalized()
	var t2 := q.cross(t1).normalized()
	# dos anillos (radio y radio/2): la faceta que oculta la base
	# está a 100–150 u, no en la huella inmediata
	for k in n:
		for rr in [radio, radio * 0.5]:
			var ang: float = TAU * (float(k) + 0.5) / float(n) if rr < radio else TAU * float(k) / float(n)
			var qq: Vector3 = (q + (t1 * cos(ang) + t2 * sin(ang)) * (rr / R)).normalized()
			var h := altura_faceta(qq)
			h_min = minf(h_min, h)
			h_max = maxf(h_max, h)
	return h_max - h_min

## Subida de la faceta alrededor de `q` (dos anillos, radio y
## radio/2): cuánto sube el terreno circundante por encima de `q`.
## Solo eso oculta la base al subir (una faceta más alta de
## delante); que el terreno caiga por debajo no oculta nada y se
## permite: árboles y montañas en crestas y llanos, no en valles.
static func subida_faceta(q: Vector3, radio: float, n: int = 8) -> float:
	var h0 := altura_faceta(q)
	var subida := 0.0
	if radio <= 0.0:
		return 0.0
	var ref := Vector3.FORWARD if absf(q.z) < 0.9 else Vector3.RIGHT
	var t1 := q.cross(ref).normalized()
	var t2 := q.cross(t1).normalized()
	for k in n:
		for rr in [radio, radio * 0.5]:
			var ang: float = TAU * (float(k) + 0.5) / float(n) if rr < radio else TAU * float(k) / float(n)
			var qq: Vector3 = (q + (t1 * cos(ang) + t2 * sin(ang)) * (rr / R)).normalized()
			subida = maxf(subida, altura_faceta(qq) - h0)
	return subida

## Aplana el relieve en el cap de la plataforma de despegue
## (dirección +Y): el cohete debe partir de la superficie visual
## (h = 0), ni flotando sobre el océano ni enterrado en la meseta.
static func _suavizar(q: Vector3, h: float) -> float:
	return h * smoothstep(0.10, 0.70, acos(clampf(q.y, -1.0, 1.0)))

## [profundidad marina, veg, cresta, blend tierra]
static func _relieve(q: Vector3) -> Array:
	var cont := _cont(q)
	var veg := _fbm(q * 38.0 + Vector3(13.1, 13.1, 13.1))
	var cresta := 1.0 - absf(2.0 * _fbm(q * 26.0 + Vector3(7.7, 7.7, 7.7)) - 1.0)
	return [clampf((0.48 - cont) / 0.12, 0.0, 1.0), veg, cresta, smoothstep(0.46, 0.52, cont)]

## [posición, color] de un punto de la esfera según su relieve.
static func _punto(lat: float, lon: float) -> Array:
	var q := Vector3(cos(lat) * cos(lon), sin(lat), cos(lat) * sin(lon))
	var r := _relieve(q)
	var cont := _cont(q)
	var profundidad: float = r[0]
	var veg: float = r[1]
	var cresta: float = r[2]
	var blend: float = r[3]
	# meseta de despegue: dentro del cap la altura y el color son de
	# tierra (aunque el ruido ponga océano), con bajada suave fuera
	var cap := 1.0 - smoothstep(0.10, 0.70, acos(clampf(q.y, -1.0, 1.0)))
	blend = maxf(blend, cap)
	var h := _suavizar(q, lerpf(-40.0 * profundidad + 12.0 * _fbm(q * 5.0 + Vector3(31.7, 31.7, 31.7)),
		45.0 + 20.0 * _fbm(q * 4.0 + Vector3(3.3, 3.3, 3.3)) + 10.0 * _fbm(q * 10.0 + Vector3(7.1, 7.1, 7.1)) + 25.0 * smoothstep(0.70, 0.92, cresta),
		blend))
	# color por vértice: profundidad del mar → arena → vegetación
	# oliva dorada → roca en crestas altas
	var profundo := Texturas.PALETA["medio"].lerp(Texturas.PALETA["calido"], 0.30)
	var somero := Texturas.PALETA["calido"].lerp(Texturas.PALETA["crema"], 0.35)
	var col := profundo.lerp(somero, 1.0 - profundidad)
	var oliva := Texturas.PALETA["lit"].lerp(Texturas.PALETA["calido"], 0.35)
	var tierra := Texturas.PALETA["calido"].lerp(oliva, smoothstep(0.40, 0.62, veg))
	col = col.lerp(tierra, blend)
	# (el cap ya forzó blend a tierra arriba: el cohete no despega
	# del mar)
	# franja de arena en el escarpe
	col = col.lerp(Texturas.PALETA["crema"], clampf(1.0 - absf(cont - 0.49) / 0.03, 0.0, 1.0) * 0.45 * blend)
	# alpha = factor de mar (1 = océano): el shader lo usa para el
	# especular sin recomputar ruido
	return [q * (R + h), Color(col.r, col.g, col.b, 1.0 - blend)]

# --- espejo del ruido de relieve_3d.gd / tierra_3d.gdshader ---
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

static func _cont(q: Vector3) -> float:
	var warp := Vector3(_vnoise(q * 12.0 + Vector3(1.7, 1.7, 1.7)),
		_vnoise(q * 12.0 + Vector3(9.1, 9.1, 9.1)),
		_vnoise(q * 12.0 + Vector3(4.4, 4.4, 4.4))) - Vector3(0.5, 0.5, 0.5)
	return _fbm((q + warp * 0.12) * 18.0)

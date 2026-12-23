class_name Qr
extends RefCounted
## Códigos QR, para meter una postal en la foto de la llegada: los hace
## (escribir) y los vuelve a leer de una imagen (leer). Letras del juego
## alfanumérico, corrección L y hasta la versión 25, que es más de lo que ocupa
## una postal.
##
## Solo lee imágenes derechas: la propia foto o una captura, aunque la hayan
## encogido o comprimido por el camino. A una pantalla se le apunta con la
## cámara del móvil, que sabe hacerlo sola, y el texto se pega en el juego.

const LETRAS := "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ $%*+-./:"
const MAX := 25
const BORDE := 4             # módulos claros alrededor
## Por versión, con corrección L: bytes de corrección por bloque, y bloques.
const CORRIGE: Array[int] = [7, 10, 15, 20, 26, 18, 20, 24, 30, 18, 20, 24, 26, 30, 22, 24, 28, 30, 28, 28, 28, 28, 30, 30, 26]
const BLOQUES: Array[int] = [1, 1, 1, 1, 1, 2, 2, 2, 2, 4, 4, 4, 4, 4, 6, 6, 6, 6, 7, 8, 8, 9, 9, 10, 12]
const UMBRAL := 118          # de 0 a 255: el código va en marrón sobre crema

static var _exp := PackedInt32Array()
static var _log := PackedInt32Array()

static func _tablas() -> void:
	if not _exp.is_empty():
		return
	_exp.resize(512)
	_log.resize(256)
	var x := 1
	for i in 255:
		_exp[i] = x
		_exp[i + 255] = x
		_log[x] = i
		x <<= 1
		if x > 255:
			x ^= 0x11d

static func _por(a: int, b: int) -> int:
	return 0 if a == 0 or b == 0 else _exp[_log[a] + _log[b]]

## Bytes que caben en total, con los de corrección.
static func _caben(v: int) -> int:
	var n := (16 * v + 128) * v + 64
	if v >= 2:
		var guias := v / 7 + 2
		n -= (25 * guias - 10) * guias - 55
		if v >= 7:
			n -= 36
	return n / 8

static func _datos(v: int) -> int:
	return _caben(v) - CORRIGE[v - 1] * BLOQUES[v - 1]

static func _cuenta(v: int) -> int:  # bits con que se dice cuántas letras van
	return 9 if v < 10 else 11

## Los bytes de cada bloque de datos: los últimos bloques llevan uno más.
static func _largos(v: int) -> PackedInt32Array:
	var n := BLOQUES[v - 1]
	var corto := _datos(v) / n
	var l := PackedInt32Array()
	for i in n:
		l.append(corto + int(i >= n - _datos(v) % n))
	return l

static func _guias(v: int) -> PackedInt32Array:
	var l := PackedInt32Array()
	if v == 1:
		return l
	var n := v / 7 + 2
	var paso := (v * 4 + n * 2 + 1) / (n * 2 - 2) * 2
	l.append(6)
	for i in range(n - 2, -1, -1):
		l.append(v * 4 + 10 - i * paso)
	return l

## Los módulos que no llevan datos: [fijo, oscuro], fila a fila.
static func _plantilla(v: int) -> Array[PackedByteArray]:
	var n := v * 4 + 17
	var fijo := PackedByteArray()
	var osc := PackedByteArray()
	fijo.resize(n * n)
	osc.resize(n * n)
	for i in n:
		for q: int in [6 * n + i, i * n + 6]:
			fijo[q] = 1
			osc[q] = int(i % 2 == 0)
	for c: Vector2i in [Vector2i(3, 3), Vector2i(n - 4, 3), Vector2i(3, n - 4)]:
		for y in range(maxi(c.y - 4, 0), mini(c.y + 5, n)):
			for x in range(maxi(c.x - 4, 0), mini(c.x + 5, n)):
				var d := maxi(absi(x - c.x), absi(y - c.y))
				fijo[y * n + x] = 1
				osc[y * n + x] = int(d != 2 and d != 4)
	var g := _guias(v)
	for i in g.size():
		for j in g.size():
			if (i == 0 and j == 0) or (i == 0 and j == g.size() - 1) or (i == g.size() - 1 and j == 0):
				continue
			for y in range(-2, 3):
				for x in range(-2, 3):
					var q := (g[j] + y) * n + g[i] + x
					fijo[q] = 1
					osc[q] = int(maxi(absi(x), absi(y)) != 1)
	for i in 9:  # el sitio del formato
		fijo[8 * n + i] = 1
		fijo[i * n + 8] = 1
		if i < 8:
			fijo[8 * n + n - 1 - i] = 1
			fijo[(n - 1 - i) * n + 8] = 1
	osc[(n - 8) * n + 8] = 1
	if v >= 7:
		var resto := v
		for i in 12:
			resto = (resto << 1) ^ ((resto >> 11) * 0x1f25)
		var bits := v << 12 | resto
		for i in 18:
			var a := n - 11 + i % 3
			var b := i / 3
			for q: int in [b * n + a, a * n + b]:
				fijo[q] = 1
				osc[q] = (bits >> i) & 1
	return [fijo, osc]

static func _tapa(m: int, x: int, y: int) -> bool:
	match m:
		0: return (x + y) % 2 == 0
		1: return y % 2 == 0
		2: return x % 3 == 0
		3: return (x + y) % 3 == 0
		4: return (x / 3 + y / 2) % 2 == 0
		5: return x * y % 2 + x * y % 3 == 0
		6: return (x * y % 2 + x * y % 3) % 2 == 0
	return ((x + y) % 2 + x * y % 3) % 2 == 0

## Los 15 bits de formato, con corrección L.
static func _formato(m: int) -> int:
	var d := 1 << 3 | m
	var resto := d
	for i in 10:
		resto = (resto << 1) ^ ((resto >> 9) * 0x537)
	return (d << 10 | resto) ^ 0x5412

## Dónde va el bit `i` del formato: está dos veces.
static func _sitios(n: int, i: int) -> Array[int]:
	var a := i * n + 8 if i < 6 else ((i + 1) * n + 8 if i < 8 else (8 * n + 7 if i == 8 else 8 * n + 14 - i))
	var b := 8 * n + n - 1 - i if i < 8 else (n - 15 + i) * n + 8
	return [a, b]

## El orden en que se recorren los módulos de datos.
static func _camino(n: int, fijo: PackedByteArray) -> PackedInt32Array:
	var l := PackedInt32Array()
	var x := n - 1
	while x >= 1:
		if x == 6:
			x = 5
		var sube := (x + 1) & 2 == 0
		for k in n:
			var y := n - 1 - k if sube else k
			for j in 2:
				if fijo[y * n + x - j] == 0:
					l.append(y * n + x - j)
		x -= 2
	return l

static func _divisor(grado: int) -> PackedInt32Array:
	_tablas()
	var d := PackedInt32Array()
	d.resize(grado)
	d[grado - 1] = 1
	var raiz := 1
	for i in grado:
		for j in grado:
			d[j] = _por(d[j], raiz)
			if j + 1 < grado:
				d[j] ^= d[j + 1]
		raiz = _por(raiz, 2)
	return d

static func _resto(datos: PackedByteArray, divisor: PackedInt32Array) -> PackedByteArray:
	var r := PackedByteArray()
	r.resize(divisor.size())
	for b in datos:
		var k := b ^ r[0]
		for i in r.size() - 1:
			r[i] = r[i + 1] ^ _por(divisor[i], k)
		r[r.size() - 1] = _por(divisor[r.size() - 1], k)
	return r

## El código de un texto: {lado, osc}, con un byte por módulo (1 = oscuro), sin
## el borde. Vacío si no cabe o lleva alguna letra que no puede ir.
static func escribir(texto: String) -> Dictionary:
	_tablas()
	var bits := PackedByteArray()
	var v := 1
	while v <= MAX and _datos(v) * 8 < 4 + _cuenta(v) + texto.length() / 2 * 11 + texto.length() % 2 * 6:
		v += 1
	if v > MAX:
		return {}
	var mete := func(valor: int, cuantos: int) -> void:
		for i in range(cuantos - 1, -1, -1):
			bits.append((valor >> i) & 1)
	mete.call(2, 4)
	mete.call(texto.length(), _cuenta(v))
	for i in range(0, texto.length(), 2):
		var a := LETRAS.find(texto[i])
		var b := LETRAS.find(texto[i + 1]) if i + 1 < texto.length() else 0
		if a < 0 or b < 0:
			return {}
		if i + 1 < texto.length():
			mete.call(a * 45 + b, 11)
		else:
			mete.call(a, 6)
	var tope := _datos(v) * 8
	mete.call(0, mini(4, tope - bits.size()))
	mete.call(0, posmod(-bits.size(), 8))
	var relleno := 0xec
	while bits.size() < tope:
		mete.call(relleno, 8)
		relleno ^= 0xec ^ 0x11
	var bytes := PackedByteArray()
	for i in range(0, tope, 8):
		var x := 0
		for j in 8:
			x = x << 1 | bits[i + j]
		bytes.append(x)
	# en bloques, cada uno con su corrección, y barajados
	var largos := _largos(v)
	var divisor := _divisor(CORRIGE[v - 1])
	var datos: Array[PackedByteArray] = []
	var corrige: Array[PackedByteArray] = []
	var van := 0
	for l in largos:
		datos.append(bytes.slice(van, van + l))
		corrige.append(_resto(datos[-1], divisor))
		van += l
	var todo := PackedByteArray()
	for i in largos[-1]:
		for d in datos:
			if i < d.size():
				todo.append(d[i])
	for i in CORRIGE[v - 1]:
		for c in corrige:
			todo.append(c[i])
	var n := v * 4 + 17
	var p := _plantilla(v)
	var camino := _camino(n, p[0])
	var limpio := p[1]
	for i in mini(camino.size(), todo.size() * 8):
		limpio[camino[i]] = (todo[i >> 3] >> (7 - (i & 7))) & 1
	var mejor := PackedByteArray()
	var peor := INF
	for m in 8:
		var osc := limpio.duplicate()
		for q in camino:
			if _tapa(m, q % n, q / n):
				osc[q] ^= 1
		var f := _formato(m)
		for i in 15:
			for q in _sitios(n, i):
				osc[q] = (f >> i) & 1
		var feo := _feo(osc, n)
		if feo < peor:
			peor = feo
			mejor = osc
	return {"lado": n, "osc": mejor}

## Cuánto cuesta leerlo: filas largas del mismo color, bloques y desequilibrio.
static func _feo(osc: PackedByteArray, n: int) -> float:
	var s := 0.0
	var oscuros := 0
	for de_pie in 2:
		for a in n:
			var seguidos := 0
			var antes := -1
			for b in n:
				var x := osc[b * n + a] if de_pie == 1 else osc[a * n + b]
				seguidos = seguidos + 1 if x == antes else 1
				antes = x
				if seguidos == 5:
					s += 3.0
				elif seguidos > 5:
					s += 1.0
	for y in n - 1:
		for x in n - 1:
			var q := y * n + x
			oscuros += osc[q]
			if osc[q] == osc[q + 1] and osc[q] == osc[q + n] and osc[q] == osc[q + n + 1]:
				s += 3.0
	return s + 10.0 * floorf(absf(20.0 * oscuros / (n * n) - 10.0))

static func pintar(c: CanvasItem, donde: Rect2, codigo: Dictionary, osc: Color, claro: Color) -> void:
	var n: int = codigo["lado"]
	var m := donde.size.x / (n + 2 * BORDE)
	var mod: PackedByteArray = codigo["osc"]
	c.draw_rect(donde, claro)
	for y in n:
		var x := 0
		while x < n:
			var largo := 0
			while x + largo < n and mod[y * n + x + largo] == 1:
				largo += 1
			if largo > 0:
				c.draw_rect(Rect2(donde.position + Vector2(x + BORDE, y + BORDE) * m, Vector2(largo, 1) * m), osc)
			x += largo + 1

## El texto del código que haya en una imagen, o vacío.
static func leer(img: Image) -> String:
	if img == null or img.is_empty():
		return ""
	var i := img.duplicate() as Image
	if i.is_compressed() and i.decompress() != OK:
		return ""
	i.clear_mipmaps()
	if maxi(i.get_width(), i.get_height()) > 4200:
		return ""
	i.convert(Image.FORMAT_L8)
	var texto := _leer(i)
	if texto == "" and mini(i.get_width(), i.get_height()) < 1100:  # muy encogida: algo más grande se lee mejor
		i.resize(i.get_width() * 2, i.get_height() * 2, Image.INTERPOLATE_CUBIC)
		texto = _leer(i)
	return texto

static func _leer(i: Image) -> String:
	var ancho := i.get_width()
	var alto := i.get_height()
	var px := i.get_data()
	var ojos := _ojos(px, ancho, alto)
	for a in ojos:       # la esquina de arriba a la izquierda
		for b in ojos:   # la de la derecha
			var lado := b.x - a.x
			if lado < a.z * 12.0 or absf(b.y - a.y) > a.z * 1.5 or absf(a.z - b.z) > a.z * 0.3:
				continue
			for c in ojos:   # y la de abajo
				if absf(c.x - a.x) > a.z * 1.5 or absf(c.y - a.y - lado) > a.z * 2.0:
					continue
				var v := roundi((lado / ((a.z + b.z + c.z) / 3.0) + 7.0 - 17.0) / 4.0)
				for otra: int in [v, v - 1, v + 1]:
					if otra >= 1 and otra <= MAX:
						var t := _descifrar(px, ancho, alto, Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(c.x, c.y), otra)
						if t != "":
							return t
	return ""

## Los cuadros de las esquinas: (x, y, tamaño del módulo). Se reconocen porque
## cualquier línea que los cruce ve oscuro y claro en proporción 1:1:3:1:1.
static func _ojos(px: PackedByteArray, ancho: int, alto: int) -> Array[Vector3]:
	var lista: Array[Vector3] = []
	var veces: Array[int] = []
	for y in range(0, alto, 2):
		var fila := y * ancho
		var r := PackedInt32Array([0, 0, 0, 0, 0])
		var osc := false
		var va := 0
		for x in ancho + 1:
			var es := x < ancho and px[fila + x] < UMBRAL
			if es == osc and x < ancho:
				va += 1
				continue
			r[0] = r[1]; r[1] = r[2]; r[2] = r[3]; r[3] = r[4]; r[4] = va
			va = 1
			if osc and _es_ojo(r):
				var m := (r[0] + r[1] + r[2] + r[3] + r[4]) / 7.0
				var cx := x - r[4] - r[3] - r[2] * 0.5
				var de_pie := _cruza(px, ancho, alto, int(cx), y, m)
				if de_pie.x >= 0.0:
					var p := Vector3(cx, de_pie.x, (m + de_pie.y) * 0.5)
					var nuevo := true
					for k in lista.size():
						if absf(lista[k].x - p.x) < m * 2.0 and absf(lista[k].y - p.y) < m * 2.0:
							lista[k] = (lista[k] * veces[k] + p) / (veces[k] + 1)
							veces[k] += 1
							nuevo = false
							break
					if nuevo:
						lista.append(p)
						veces.append(1)
			osc = es
	var buenos: Array[Vector3] = []
	for k in lista.size():
		if veces[k] >= 2 or lista[k].z < 3.0:
			buenos.append(lista[k])
	return buenos.slice(0, 24)

static func _es_ojo(r: PackedInt32Array) -> bool:
	var m := (r[0] + r[1] + r[2] + r[3] + r[4]) / 7.0
	if m < 1.0 or r[0] == 0:
		return false
	var holgura := maxf(m * 0.55, 0.9)
	return absf(r[0] - m) < holgura and absf(r[1] - m) < holgura and absf(r[2] - 3.0 * m) < holgura * 2.0 \
		and absf(r[3] - m) < holgura and absf(r[4] - m) < holgura

## Lo mismo de arriba abajo, por (x, y): (centro, módulo), o (-1, 0).
static func _cruza(px: PackedByteArray, ancho: int, alto: int, x: int, y: int, m: float) -> Vector2:
	if px[y * ancho + x] >= UMBRAL:
		return Vector2(-1, 0)
	var tope := int(m * 6.0) + 2
	var r := PackedInt32Array([0, 0, 0, 0, 0])
	var arriba := y
	for tramo: int in [2, 1, 0]:
		while arriba >= 0 and y - arriba < tope and (px[arriba * ancho + x] < UMBRAL) == (tramo != 1):
			r[tramo] += 1
			arriba -= 1
	var abajo := y + 1
	var medio := 0
	for tramo: int in [2, 3, 4]:
		while abajo < alto and abajo - y < tope and (px[abajo * ancho + x] < UMBRAL) == (tramo != 3):
			r[tramo] += 1
			abajo += 1
		if tramo == 2:
			medio = abajo
	if not _es_ojo(r):
		return Vector2(-1, 0)
	return Vector2(medio - r[2] * 0.5, (r[0] + r[1] + r[2] + r[3] + r[4]) / 7.0)

static func _descifrar(px: PackedByteArray, ancho: int, alto: int, a: Vector2, b: Vector2, c: Vector2, v: int) -> String:
	var n := v * 4 + 17
	var ex := (b - a) / (n - 7.0)
	var ey := (c - a) / (n - 7.0)
	var osc := PackedByteArray()
	osc.resize(n * n)
	var r := int(ex.x * 0.22)
	for y in n:
		for x in n:
			var p := a + ex * (x - 3.0) + ey * (y - 3.0)
			var suma := 0
			for j in range(-r, r + 1):
				for i in range(-r, r + 1):
					var qx := clampi(int(p.x) + i, 0, ancho - 1)
					var qy := clampi(int(p.y) + j, 0, alto - 1)
					suma += px[qy * ancho + qx]
			osc[y * n + x] = int(suma < UMBRAL * (2 * r + 1) * (2 * r + 1))
	# la máscara, la que menos bits tenga mal en cualquiera de las dos copias
	var tapa := -1
	var peor := 5
	for m in 8:
		var f := _formato(m)
		for copia in 2:
			var mal := 0
			for i in 15:
				mal += int(osc[_sitios(n, i)[copia]] != (f >> i) & 1)
			if mal < peor:
				peor = mal
				tapa = m
	if tapa < 0:
		return ""
	var camino := _camino(n, _plantilla(v)[0])
	var todo := PackedByteArray()
	todo.resize(_caben(v))
	for i in todo.size() * 8:
		var q := camino[i]
		var bit := osc[q] ^ int(_tapa(tapa, q % n, q / n))
		todo[i >> 3] |= bit << (7 - (i & 7))
	var largos := _largos(v)
	var bloques: Array[PackedByteArray] = []
	for l in largos:
		bloques.append(PackedByteArray())
	var k := 0
	for i in largos[-1]:
		for j in largos.size():
			if i < largos[j]:
				bloques[j].append(todo[k])
				k += 1
	for i in CORRIGE[v - 1]:
		for j in largos.size():
			bloques[j].append(todo[k])
			k += 1
	var datos := PackedByteArray()
	for j in largos.size():
		if not _corregir(bloques[j], CORRIGE[v - 1]):
			return ""
		datos.append_array(bloques[j].slice(0, largos[j]))
	return _texto(datos, v)

static func _texto(datos: PackedByteArray, v: int) -> String:
	var va := [0]
	var saca := func(cuantos: int) -> int:
		var x := 0
		for i in cuantos:
			var q: int = va[0]
			x = x << 1 | ((datos[q >> 3] >> (7 - (q & 7))) & 1 if q >> 3 < datos.size() else 0)
			va[0] = q + 1
		return x
	if saca.call(4) != 2:  # solo entiende los que hace este mismo juego
		return ""
	var n: int = saca.call(_cuenta(v))
	if n * 11 / 2 > datos.size() * 8:
		return ""
	var t := ""
	while n >= 2:
		var par: int = saca.call(11)
		if par >= 45 * 45:
			return ""
		t += LETRAS[par / 45] + LETRAS[par % 45]
		n -= 2
	if n == 1:
		var x: int = saca.call(6)
		t += LETRAS[mini(x, 44)]
	return t

## Arregla los bytes que se hayan leído mal (Reed-Solomon); falso si son demasiados.
static func _corregir(b: PackedByteArray, grado: int) -> bool:
	_tablas()
	var s := PackedInt32Array()
	var mal := false
	for i in grado:
		var x := 0
		for y in b:
			x = _por(x, _exp[i]) ^ y
		s.append(x)
		mal = mal or x != 0
	if not mal:
		return true
	# Berlekamp-Massey: el polinomio que dice dónde están los errores
	var c := PackedInt32Array([1])
	var antes := PackedInt32Array([1])
	var cuantos := 0
	var corre := 1
	var d0 := 1
	for i in grado:
		var d := s[i]
		for j in range(1, mini(cuantos, c.size() - 1) + 1):
			d ^= _por(c[j], s[i - j])
		if d == 0:
			corre += 1
			continue
		var t := c.duplicate()
		var k := _por(d, _exp[255 - _log[d0]])
		while c.size() < antes.size() + corre:
			c.append(0)
		for j in antes.size():
			c[j + corre] ^= _por(k, antes[j])
		if 2 * cuantos <= i:
			cuantos = i + 1 - cuantos
			antes = t
			d0 = d
			corre = 1
		else:
			corre += 1
	if cuantos * 2 > grado:
		return false
	var omega := PackedInt32Array()
	for i in grado:
		var x := 0
		for j in mini(i + 1, c.size()):
			x ^= _por(c[j], s[i - j])
		omega.append(x)
	var hallados := 0
	for i in b.size():
		var inv := (255 - (b.size() - 1 - i)) % 255   # el inverso del sitio, como potencia
		var x := 0
		var deriva := 0
		for j in c.size():
			var y := _por(c[j], _exp[inv * j % 255])
			x ^= y
			if j % 2 == 1:
				deriva ^= y
		if x != 0:
			continue
		if deriva == 0:
			return false
		var w := 0
		for j in omega.size():
			w ^= _por(omega[j], _exp[inv * j % 255])
		b[i] ^= _por(w, _exp[(255 - _log[deriva]) % 255])
		hallados += 1
	return hallados == cuantos

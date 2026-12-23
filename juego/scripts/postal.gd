class_name Postal
extends RefCounted
## Una postal: un vuelo metido en un texto que se copia y se pega. Quien lo
## recibe vuela en el mismo sitio, al lado del fantasma de quien la mandó. No
## hay servidor ni cuentas: el texto lleva dentro todo lo que hace falta, y
## nada de quién lo manda.
##
## El vuelo se guarda en momentos sueltos, cada segundo y más juntos al final;
## de cada uno, lo que se aparta de seguir recto, que son números pequeños y
## comprimen bien. Al leerlo se rehacen las muestras de Fantasma.
##
## Lo que llega de fuera no es de fiar: se comprueba todo antes de usarlo.

const MARCA := "COSMOLIA:"
const MARCA_QR := "COSMOLIA32:"  # en mayúsculas y cifras, que en un QR ocupan menos
const BASE32 := "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567"
const FORMATO := 1
const PASO := 10             # muestras de Fantasma entre momentos: un segundo
const PASO_FINAL := 2        # y al final, donde se ve de cerca
const FINAL := 80            # muestras del final
const TOPE := 24000          # bytes de una postal ya abierta
const LARGO := 12000         # y letras del texto
const GUARDA := 5            # las que se recuerdan
const GIRO := 256.0 / TAU    # pasos por radián

static var fichero := "user://postales.cfg"  # las pruebas usan otro
static var actual := {}      # la que se está jugando, o vacía
static var _destino_suyo := 0

## ¿Vale este vuelo para una postal? Solo los viajes sueltos, y a la ida.
static func se_puede(f: FisicaCohete) -> bool:
	return f.fin == "aterrizado" and not f.vuelta and Reto.actual.is_empty() and not Viaje.activo and not Tutorial.activo and not Ajustes.paseando()

static func escribir(vuelo: Fantasma, f: FisicaCohete) -> String:
	var b := StreamPeerBuffer.new()
	b.put_u8(FORMATO)
	b.put_u8(Nivel.VERSION)
	b.put_u8(Nivel.n)
	b.put_u8((1 if Ajustes.facil else 0) | (2 if f.clima != null else 0) | (f.nota << 2))
	b.put_u8(vuelo.nave)
	b.put_64(vuelo.semilla)
	b.put_u32(maxi(f.puntos, 0))
	b.put_u32(roundi(f.t * 100.0))
	var n := vuelo.datos.size() / Fantasma.CAMPOS
	b.put_u16(n)
	var donde := _momentos(n)
	# cada columna por su lado: así se parecen más y ocupan menos
	for campo in 3:
		var antes := 0
		var iba := 0
		for i in donde.size():
			var v := roundi(vuelo.datos[donde[i] * Fantasma.CAMPOS + campo] * (GIRO if campo == 2 else 1.0))
			var salto := v - antes
			# al cambiar de ritmo, lo que se esperaba también cambia
			_entero(b, salto - (_esperado(donde, i, iba) if campo < 2 else 0))
			iba = salto
			antes = v
	for i in donde.size():
		b.put_8(int(vuelo.datos[donde[i] * Fantasma.CAMPOS + 3]))
	var crudo := b.data_array
	var paquete := PackedByteArray()
	paquete.resize(4)
	paquete.encode_u32(0, crudo.size())  # y la suma, que va detrás, a cero
	paquete.append_array(crudo.compress(FileAccess.COMPRESSION_DEFLATE))
	paquete.encode_u16(2, _suma(paquete))
	return MARCA + Marshalls.raw_to_base64(paquete).rstrip("=")

## La misma postal, con las letras que mejor caben en el QR de la foto.
static func para_qr(texto: String) -> String:
	var letras := texto.get_slice(MARCA, 1)
	return MARCA_QR + _en_32(Marshalls.base64_to_raw(letras + "=".repeat((4 - letras.length() % 4) % 4)))

static func _en_32(b: PackedByteArray) -> String:
	var t := ""
	var resto := 0
	var bits := 0
	for x in b:
		resto = (resto << 8 | x) & 0xffff
		bits += 8
		while bits >= 5:
			bits -= 5
			t += BASE32[(resto >> bits) & 31]
	if bits > 0:
		t += BASE32[(resto << (5 - bits)) & 31]
	return t

static func _de_32(t: String) -> PackedByteArray:
	var b := PackedByteArray()
	var resto := 0
	var bits := 0
	for x in t:
		resto = (resto << 5 | BASE32.find(x)) & 0xffff
		bits += 5
		if bits >= 8:
			bits -= 8
			b.append((resto >> bits) & 255)
	return b

## El mensaje entero, con lo que dice encima.
static func mensaje(vuelo: Fantasma, f: FisicaCohete) -> String:
	return "%s\n%s\n%s" % [Idioma.t("He llegado a %s en %s segundos. ¿Me ganas?") % [Nivel.nombre(), Idioma.decimal("%.1f" % f.t)],
		Idioma.t("En Cosmolia: CUADERNO, POSTALES, PEGAR"), escribir(vuelo, f)]

## Qué muestras se guardan de un vuelo de `n`: la última, siempre.
static func _momentos(n: int) -> PackedInt32Array:
	var l := PackedInt32Array()
	var i := 0
	while i < n - 1:
		l.append(i)
		i += PASO if i + PASO <= n - 1 - FINAL else PASO_FINAL
	l.append(n - 1)
	return l

## Lo que se movería en este momento si siguiera como en el anterior.
static func _esperado(donde: PackedInt32Array, i: int, iba: int) -> int:
	if i < 2:
		return 0
	return roundi(float(iba) * (donde[i] - donde[i - 1]) / (donde[i - 1] - donde[i - 2]))

static func _suma(b: PackedByteArray) -> int:
	var a := 1
	var c := 0
	for x in b:
		a = (a + x) % 251
		c = (c + a) % 251
	return c * 256 + a

## Enteros de largo variable: los pequeños, en un byte.
static func _entero(b: StreamPeerBuffer, v: int) -> void:
	var u := (v << 1) if v >= 0 else ((-v << 1) - 1)
	while u > 127:
		b.put_u8((u & 127) | 128)
		u >>= 7
	b.put_u8(u)

static func _leer_entero(b: StreamPeerBuffer) -> int:
	var u := 0
	var corre := 0
	while corre < 35:
		if b.get_available_bytes() < 1:
			return 0
		var x := b.get_u8()
		u |= (x & 127) << corre
		if x < 128:
			break
		corre += 7
	return (u >> 1) if u & 1 == 0 else -((u + 1) >> 1)

## La postal que hay en un texto, aunque traiga más cosas alrededor o venga
## partida en líneas; vacía si no hay ninguna que sirva.
## {texto, destino, facil, nave, clima, nota, puntos, segundos, fantasma}
static func leer(texto: String) -> Dictionary:
	var q := texto.rfind(MARCA_QR)
	if q >= 0:
		var letras := RegEx.create_from_string("^[A-Z2-7\\s]*").search(texto.substr(q + MARCA_QR.length(), LARGO)).get_string()
		return _abrir_paquete(_de_32(RegEx.create_from_string("\\s").sub(letras, "", true)))
	var i := texto.rfind(MARCA)
	if i < 0:
		return {}
	var resto := RegEx.create_from_string("^[A-Za-z0-9+/\\s]*").search(texto.substr(i + MARCA.length(), LARGO)).get_string().strip_edges()
	# en una línea, como se copió; o partido por el camino en varias
	var p := _abrir(RegEx.create_from_string("^\\S*").search(resto).get_string())
	return p if not p.is_empty() else _abrir(RegEx.create_from_string("\\s").sub(resto, "", true))

static func _abrir(letras: String) -> Dictionary:
	if letras.length() < 16 or letras.length() % 4 == 1:
		return {}
	return _abrir_paquete(Marshalls.base64_to_raw(letras + "=".repeat((4 - letras.length() % 4) % 4)))

static func _abrir_paquete(paquete: PackedByteArray) -> Dictionary:
	if paquete.size() < 12:
		return {}
	var letras := Marshalls.raw_to_base64(paquete).rstrip("=")
	var largo := paquete.decode_u16(0)
	var suma := paquete.decode_u16(2)
	paquete.encode_u16(2, 0)
	if largo < 30 or largo > TOPE or suma != _suma(paquete):  # antes de abrirla
		return {}
	var crudo := paquete.slice(4).decompress(largo, FileAccess.COMPRESSION_DEFLATE)
	if crudo.size() != largo:
		return {}
	var b := StreamPeerBuffer.new()
	b.data_array = crudo
	if b.get_u8() != FORMATO or b.get_u8() != Nivel.VERSION:
		return {}
	var p := {"texto": MARCA + letras, "destino": b.get_u8()}
	var como := b.get_u8()
	p["facil"] = como & 1 == 1
	p["clima"] = como & 2 == 2
	p["nota"] = clampi((como >> 2) & 3, 0, 3)
	var v := Fantasma.new()
	v.nave = b.get_u8()
	v.semilla = b.get_64()
	p["nave"] = v.nave
	p["puntos"] = b.get_u32()
	p["segundos"] = b.get_u32() / 100.0
	var n := b.get_u16()
	if p["destino"] >= Nivel.LISTA.size() or v.nave >= Naves.LISTA.size() or v.semilla == 0 or n < 20 or n > Fantasma.TOPE \
			or p["segundos"] <= 0.0 or p["puntos"] > 1000000:
		return {}
	var donde := _momentos(n)
	if b.get_available_bytes() < donde.size() * 4:
		return {}
	var columnas: Array[PackedFloat32Array] = []
	for campo in 3:
		var c := PackedFloat32Array()
		var antes := 0
		var iba := 0
		for k in donde.size():
			iba = _leer_entero(b) + (_esperado(donde, k, iba) if campo < 2 else 0)
			antes += iba
			if absi(antes) > 1000000:
				return {}
			c.append(antes / GIRO if campo == 2 else float(antes))
		columnas.append(c)
	var motor := PackedFloat32Array()
	for k in donde.size():
		motor.append(clampf(b.get_8(), -1.0, 1.0) if b.get_available_bytes() > 0 else 0.0)
	v.datos = _rehacer(donde, columnas, motor)
	p["fantasma"] = v
	return p

## Las muestras de cada décima, en curva entre los momentos que se guardaron.
static func _rehacer(donde: PackedInt32Array, columnas: Array[PackedFloat32Array], motor: PackedFloat32Array) -> PackedFloat32Array:
	var d := PackedFloat32Array()
	var k := 0
	for i in range(donde[-1] + 1):
		while k < donde.size() - 2 and donde[k + 1] <= i:
			k += 1
		var antes := maxi(k - 1, 0)
		var luego := mini(k + 2, donde.size() - 1)
		var u := float(i - donde[k]) / (donde[k + 1] - donde[k])
		for c in columnas:
			d.append(cubic_interpolate_in_time(c[k], c[k + 1], c[antes], c[luego], u,
				donde[k + 1] - donde[k], donde[antes] - donde[k], donde[luego] - donde[k]))
		d.append(motor[k])
	return d

## Vuela contra ella, en su dificultad y con su mismo tiempo.
static func empezar(p: Dictionary) -> void:
	acabar()
	actual = p
	_destino_suyo = Nivel.n
	Nivel.n = p["destino"]
	Nivel.elegido = Encargo.LIBRE
	Ajustes.prestar(p["facil"])

## Al volver al menú: cada cosa a como la tenía el jugador.
static func acabar() -> void:
	if actual.is_empty():
		return
	actual = {}
	Nivel.n = _destino_suyo
	Ajustes.devolver()

## Las que han llegado, de la última a la primera.
static func recibidas() -> Array[Dictionary]:
	var c := ConfigFile.new()
	c.load(fichero)
	var lista: Array[Dictionary] = []
	for texto: Variant in c.get_value("postales", "textos", []):
		var p := leer(str(texto))
		if not p.is_empty():
			lista.append(p)
	return lista

## Guarda una recién llegada, la primera de la lista.
static func recibir(p: Dictionary) -> void:
	var textos := [p["texto"]]
	for otra in recibidas():
		if otra["texto"] != p["texto"] and textos.size() < GUARDA:
			textos.append(otra["texto"])
	var c := ConfigFile.new()
	c.set_value("postales", "textos", textos)
	c.save(fichero)

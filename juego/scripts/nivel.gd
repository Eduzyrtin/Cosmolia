class_name Nivel
extends RefCounted
## Los destinos del juego y el que se está jugando: sus astros, sus
## obstáculos, sus misiones y su gama de color. Estado estático compartido: mision.gd llama a
## nueva_partida() al empezar, así que cada intento estrena sitio, cráteres,
## zonas y obstáculos.

## alto = altitud de la superficie del destino; lado = [mínimo, máximo] del
## desvío lateral (nunca queda justo encima: hay que lanzar en arco); marcha =
## m/s a los que se mueve; anillo = alturas del anillo de rocas; gama = cinco
## colores de oscuro a claro con que se repinta todo (vacío: el dorado).
##
## otras = más astros en los que posarse para repostar y sumar puntos, o un
## agujero negro. astro = cómo se llama en pantalla el destino, si no es como el
## nivel. Hasta dónde atrae cada uno no se escribe: sale de lo que pesa y de lo
## lejos que está (alcance()). caracter = lo que tiene de suyo (Caracter). encargos = sus misiones (Encargo). corre = metros a un lado del camino directo (enfrente: al
## lado contrario del destino); fondo = lo lejos que se ve, de 0 a 1; gira =
## m/s a los que da vueltas al destino, a `alto` metros de él.
const LISTA: Array[Dictionary] = [
	{
		"nombre": "LA LUNA", "astro": "LUNA", "texto": "el viaje de siempre",
		"radio": 512.0, "g": 9.0, "alto": 20000.0, "lado": [2000.0, 7500.0],
		"encargos": ["carga", "muestra", "satelite"],
		"otras": [{"nombre": "SELIA", "radio": 170.0, "g": 5.0, "alto": 9000.0,
			"corre": [4500.0, 6500.0], "enfrente": true, "fondo": 0.72}],
	},
	{
		"nombre": "KELVAR-9", "texto": "tras un cinturón de asteroides", "caracter": "hielo",
		"radio": 512.0, "g": 8.0, "alto": 20000.0, "lado": [2000.0, 6000.0],
		"asteroides": 90, "encargos": ["correo", "rescate", "carga"],
		"otras": [{"nombre": "ORIX", "radio": 140.0, "g": 4.5, "alto": 8500.0,
			"corre": [2600.0, 4200.0], "fondo": 0.62}],
		"gama": ["#02040a", "#0a1730", "#1f4a7a", "#5fa8d8", "#eaf8ff"],
	},
	{
		"nombre": "NYMBRA", "texto": "planeta enano, con poca gravedad; satélites al salir", "caracter": "goma",
		"radio": 230.0, "g": 6.0, "alto": 18000.0, "lado": [2000.0, 6000.0],
		"satelites": 16, "encargos": ["satelite", "rescate"],
		"gama": ["#020806", "#07251f", "#137a5c", "#7be0a4", "#f3ffe6"],
	},
	{
		"nombre": "KORVOTH", "texto": "atrae mucho más: frena con tiempo",
		"radio": 660.0, "g": 14.0, "alto": 19000.0, "lado": [2000.0, 6500.0],
		"encargos": ["correo", "muestra"],
		"otras": [{"nombre": "BRAKKA", "radio": 160.0, "g": 5.0, "alto": 7600.0,
			"gira": 12.0, "fondo": 0.8}],
		"gama": ["#0a0202", "#35100b", "#a33a1c", "#f08a4a", "#ffeeda"],
	},
	{
		"nombre": "ZEPHYRA", "texto": "Morvane se cruza en el camino y te desvía", "caracter": "aire",
		"radio": 400.0, "g": 9.5, "alto": 22000.0, "lado": [2500.0, 6000.0],
		"encargos": ["correo", "carga"],
		"otras": [{"nombre": "MORVANE", "radio": 420.0, "g": 10.0, "alto": 10500.0,
			"corre": [900.0, 1700.0], "fondo": 0.5}],
		"gama": ["#05020a", "#1f0f3a", "#6a3aa0", "#e58ac8", "#fff0f6"],
	},
	{
		"nombre": "VAGAR-7", "texto": "un mundo errante: no se está quieto, y hay asteroides", "caracter": "polvo",
		"radio": 450.0, "g": 8.5, "alto": 19000.0, "lado": [1000.0, 5000.0],
		"marcha": 60.0, "asteroides": 60, "encargos": ["rescate", "carga"],
		"gama": ["#04060a", "#142033", "#41607a", "#a9c4c9", "#fffdf2"],
	},
	{
		"nombre": "ANULYS", "texto": "un gigante; cruza su anillo de rocas", "caracter": "viento",
		"radio": 820.0, "g": 11.0, "alto": 19500.0, "lado": [2000.0, 6000.0],
		"anillo": [900.0, 1500.0], "rocas": 24, "encargos": ["satelite", "muestra"],
		"gama": ["#02080a", "#062a30", "#0f6f78", "#5fd8cf", "#eafffb"],
	},
	{
		"nombre": "LYSSARA", "texto": "tres lunas por el camino: salta de una a otra", "caracter": "iman",
		"radio": 340.0, "g": 8.0, "alto": 22000.0, "lado": [2500.0, 6000.0],
		"encargos": ["correo", "rescate"],
		"otras": [
			{"nombre": "IXA", "radio": 190.0, "g": 6.0, "alto": 6500.0,
				"corre": [1700.0, 3000.0], "fondo": 0.45},
			{"nombre": "ONDRA", "radio": 150.0, "g": 5.0, "alto": 11000.0,
				"corre": [1600.0, 3200.0], "fondo": 0.62},
			{"nombre": "SYLPH", "radio": 210.0, "g": 6.0, "alto": 15500.0,
				"corre": [1800.0, 3400.0], "fondo": 0.80}],
		"gama": ["#0a0206", "#35102a", "#a03a6a", "#f08ab0", "#fff0f4"],
	},
	{
		"nombre": "VYRM-88", "texto": "un cometa pequeño y rápido: cázalo al vuelo", "caracter": "geiser",
		"radio": 200.0, "g": 5.5, "alto": 18000.0, "lado": [1000.0, 4000.0],
		"marcha": 75.0, "cola": true, "asteroides": 20, "encargos": ["muestra", "carga"],
		"gama": ["#060802", "#232a0a", "#6a7a1a", "#c8d85a", "#fbffe0"],
	},
	{
		"nombre": "ULTERION", "texto": "al otro lado de Vorax, un agujero negro",
		"radio": 480.0, "g": 10.0, "alto": 26000.0, "lado": [2500.0, 6000.0],
		"encargos": ["rescate", "carga"],
		"otras": [{"nombre": "VORAX", "radio": 200.0, "g": 280.0, "alto": 11000.0,
			"corre": [4500.0, 6000.0], "fondo": 0.5, "agujero": true}],
		"gama": ["#020208", "#10104a", "#3a3ac0", "#8a9aff", "#f0f2ff"],
	},
	{
		"nombre": "COSMOLIA", "texto": "el final del mapa", "caracter": "jardin",
		"radio": 620.0, "g": 8.5, "alto": 24000.0, "lado": [2000.0, 6000.0], "encargos": [],
		"gama": ["#0b0410", "#3a1236", "#b8466a", "#ffb578", "#fff6e2"],
	},
	{
		"nombre": "KARDYA-12", "texto": "una estrella muerta que aún late", "caracter": "latido",
		"radio": 360.0, "g": 10.0, "alto": 23000.0, "lado": [2500.0, 6000.0],
		"encargos": ["muestra", "correo", "satelite"],
		"otras": [{"nombre": "SYSTOL", "radio": 180.0, "g": 6.0, "alto": 9500.0,
			"corre": [2400.0, 4000.0], "fondo": 0.6}],
		"gama": ["#030304", "#16171b", "#5c5f68", "#c9ccd4", "#ffffff"],
	},
]

## El que no sale en el mapa hasta haber pisado los demás (Progreso.final_abierto).
## No es el último de LISTA: lo guardado (diario, álbum, postales) va por el
## número de cada mundo, así que los nuevos se añaden al final.
const SECRETO := 10
const VERSION := 3  # subirla si cambia el sorteo o la gravedad: los fantasmas viejos no valdrían
const N_CRATERES := 16
## Hasta dónde atrae cada astro: la esfera de influencia de Kerbal, la distancia
## por (su masa / la de aquello a lo que da vueltas) elevado a 0,4. ALCANCE la
## encoge para que la de la Luna mida 5 km y quede sitio entre unas y otras.
const ALCANCE := 0.5476
## Zonas con premio: [anchura respecto al radio, anchura mínima (m), entre qué
## ángulos contados desde el lado que mira a la Tierra (rad), multiplicador].
const ZONAS: Array[Array] = [
	[0.40, 100.0, 0.15, 0.75, 2], [0.25, 78.0, 1.0, 1.7, 3], [0.16, 60.0, 2.3, 3.0, 5]]

const ALTO_ASTEROIDES := [4500.0, 12500.0]  # altitudes entre las que hay
const ALTO_SATELITES := [900.0, 4500.0]

static var n := 0                         # destino elegido
static var elegido := Encargo.LIBRE       # la misión escogida en el menú
static var encargo: Encargo               # y la de la partida en curso
static var semilla := 0                   # de la que sale todo el sorteo
static var hallazgo: Hallazgo             # la cosa rara que hay por el camino, o nada
static var clima: Clima                   # lo que pasará en este vuelo, o nada
static var astros: Array[Astro] = []      # [Tierra, destino, otra luna…]
static var obstaculos: Array[Cuerpo] = []

static func datos() -> Dictionary:
	return Tutorial.LUNA if Tutorial.activo else LISTA[n]

## Cómo se lee un destino. El de LISTA es además con el que se guardan sus récords.
static func nombre(cual := n) -> String:
	return Idioma.t(LISTA[cual]["nombre"]) if cual == 0 else str(LISTA[cual]["nombre"])

## Los que tienen sitio en el mapa, en su orden.
static func del_mapa() -> Array:
	return range(LISTA.size()).filter(func(i: int) -> bool: return i != SECRETO)

## Los que se enseñan al elegir: el secreto, el último.
static func visibles() -> Array:
	return del_mapa() + ([SECRETO] if Progreso.final_abierto() else [])

## El mismo, si se enseña; si no, el primero.
static func visible(cual: int) -> int:
	return cual if cual in visibles() else 0

## El que va detrás del elegido, si está abierto; o -1.
static func siguiente() -> int:
	var hay := visibles()
	var i := hay.find(n) + 1
	return hay[i] if i > 0 and i < hay.size() and Progreso.abierto("destino", hay[i]) else -1

## Solo en los viajes sueltos: ni el reto, ni el viaje largo, ni las prácticas.
static func de_noche() -> bool:
	return Ajustes.noche and Progreso.noche_abierta() and Reto.actual.is_empty() and Postal.actual.is_empty() and not Viaje.activo and not Tutorial.activo

static func destino() -> Astro:
	return astros[1]

static func encargos(cual := -1) -> Array:
	return LISTA[n if cual < 0 else cual]["encargos"]

## Con `repite`, se monta otra vez el sorteo de esa semilla.
static func nueva_partida(repite := 0) -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.randomize()
	semilla = rnd.seed
	var que := elegido if elegido in encargos() and not Ajustes.paseando() else Encargo.LIBRE
	if not Reto.actual.is_empty():
		semilla = Reto.actual["semilla"]
		que = Reto.actual["encargo"]
	elif Tutorial.activo:
		semilla = Tutorial.SEMILLA
		que = Encargo.LIBRE
	elif not Postal.actual.is_empty():
		semilla = (Postal.actual["fantasma"] as Fantasma).semilla
		que = Encargo.LIBRE
	elif repite != 0:
		semilla = repite
	rnd.seed = semilla
	preparar(n, rnd, Tutorial.A_UN_LADO if Tutorial.activo else INF)
	encargo = Encargo.new(que, rnd)
	clima = null if Tutorial.activo or Pareja.activo or not Reto.actual.is_empty() or Ajustes.paseando() else Clima.new(semilla)
	if not Postal.actual.is_empty() and not Postal.actual["clima"]:
		clima = null
	if clima != null and not Viaje.salida.is_empty():
		clima.viento = 0.0  # solo sopla al salir de la Tierra
	# quien aún no ha llegado a ningún sitio ya tiene bastante
	var novato := Progreso.estrellas() == 0 and not Viaje.activo and not Ajustes.paseando()
	hallazgo = null if Tutorial.activo or Pareja.activo or not Reto.actual.is_empty() or not Postal.actual.is_empty() or novato else Hallazgo.sortear(semilla)

## Monta el destino `cual`. Con `lado`, el desvío lateral (m) no se sortea. En el
## viaje largo, tras la primera etapa, lo que hay alrededor lo pone Viaje.
static func preparar(cual: int, rnd: RandomNumberGenerator, lado := INF) -> void:
	n = cual
	var d := datos()
	var tierra := Astro.new()
	tierra.nombre = Paisaje.datos()["nombre"]
	tierra.radio = FisicaCohete.R_JUEGO_T
	tierra.g = FisicaCohete.G0
	tierra.radio_lejos = Escala.R_LEJOS_TIERRA
	astros = [tierra]
	var x := lado
	if not is_finite(x):
		x = rnd.randf_range(d["lado"][0], d["lado"][1]) * (1.0 if rnd.randf() < 0.5 else -1.0)
	var meta := luna(d, rnd)
	meta.nombre = d.get("astro", d["nombre"])
	meta.ang = asin(x / meta.dist)
	meta.marcha = d.get("marcha", 0.0) / meta.dist * (1.0 if rnd.randf() < 0.5 else -1.0)
	if Tutorial.activo:
		meta.borde = Tutorial.BORDE
	else:
		_poner_zonas(meta, rnd)
	meta.cola = d.get("cola", false)
	meta.caracter = d.get("caracter", "")
	meta.sopla = 1.0 if meta.crateres[0].x > 0.0 else -1.0  # al azar, sin otra tirada
	if meta.caracter == Caracter.GEISER:
		Caracter.colocar_geiseres(meta)
	astros.append(meta)
	for o: Dictionary in (d.get("otras", []) if Viaje.salida.is_empty() else []):
		var otra := luna(o, rnd)
		var lado_otra := 1.0 if rnd.randf() < 0.5 else -1.0
		otra.nombre = o["nombre"]
		otra.tono = Color("#c9a071")
		otra.fondo = o["fondo"]
		otra.agujero = o.get("agujero", false)
		if o.has("gira"):
			# siempre por el lado de allá, para no estorbar en la llegada
			otra.padre = meta
			otra.dist = meta.radio + o["alto"] + otra.radio
			otra.campo = alcance(otra)
			otra.ang = meta.ang + rnd.randf_range(0.5, 1.7) * lado_otra
			otra.marcha = -o["gira"] / otra.dist * lado_otra
		else:
			if o.get("enfrente", false):
				lado_otra = -1.0 if meta.ang >= 0.0 else 1.0
			otra.ang = meta.ang + rnd.randf_range(o["corre"][0], o["corre"][1]) / otra.dist * lado_otra
		astros.append(otra)
	obstaculos = []
	if d.has("anillo"):
		meta.anillo = Vector2(d["anillo"][0], d["anillo"][1])
		var sentido := 1.0 if rnd.randf() < 0.5 else -1.0
		for i in int(d["rocas"]):
			var r := Cuerpo.new()
			r.padre = meta
			r.dist = meta.radio + rnd.randf_range(meta.anillo.x, meta.anillo.y)
			r.ang = TAU * (i + rnd.randf_range(0.1, 0.9)) / d["rocas"]
			r.marcha = 0.016 * sentido  # todas a la par, como un disco
			r.radio = rnd.randf_range(22.0, 48.0)
			r.semilla = rnd.randf()
			obstaculos.append(r)
	if not Viaje.salida.is_empty():
		Viaje.montar(rnd)
		return
	for i in int(d.get("asteroides", 0)) + (Reto.LLUVIA if Reto.tiene("lluvia") else 0):
		var a := _suelto(rnd, ALTO_ASTEROIDES, meta.ang, 0.45, 4.0, 18.0)
		a.radio = lerpf(20.0, 62.0, pow(rnd.randf(), 1.6))
		while _estorba(a):  # sin pasar por dentro de una luna de paso
			a.dist = FisicaCohete.R_JUEGO_T + rnd.randf_range(ALTO_ASTEROIDES[0], ALTO_ASTEROIDES[1])
		obstaculos.append(a)
	for i in int(d.get("satelites", 0)):
		var s := _suelto(rnd, ALTO_SATELITES, 0.0, 0.8, 35.0, 80.0)
		s.tipo = Cuerpo.SATELITE
		s.radio = 24.0
		obstaculos.append(s)

static func _estorba(c: Cuerpo) -> bool:
	for i in range(2, astros.size()):
		if absf(c.dist - astros[i].dist) < astros[i].radio + c.radio + 300.0:
			return true
	return false

## Hasta dónde atrae un astro, contado desde su centro, según lo que pesa.
static func alcance(a: Astro) -> float:
	var centro: Astro = a.padre if a.padre != null else astros[0]
	return ALCANCE * a.dist * pow(a.mu() / centro.mu(), 0.4)

static func luna(d: Dictionary, rnd: RandomNumberGenerator) -> Astro:
	var l := Astro.new()
	l.radio = d["radio"]
	l.g = d["g"]
	l.dist = FisicaCohete.R_JUEGO_T + FisicaCohete.MITAD_NAVE + d["alto"] + l.radio
	l.campo = d.get("campo", alcance(l))
	l.radio_lejos = Escala.R_LEJOS_LUNA * sqrt(l.radio / FisicaCohete.R_JUEGO_L)
	l.tono = Color("#ffefc8")
	l.crateres = _crateres(rnd)
	return l

static func _suelto(rnd: RandomNumberGenerator, altos: Array, centro: float, abre: float,
		v_min: float, v_max: float) -> Cuerpo:
	var c := Cuerpo.new()
	c.dist = FisicaCohete.R_JUEGO_T + rnd.randf_range(altos[0], altos[1])
	c.ang = centro + rnd.randf_range(-abre, abre)
	c.marcha = rnd.randf_range(v_min, v_max) / c.dist * (1.0 if rnd.randf() < 0.5 else -1.0)
	c.semilla = rnd.randf()
	return c

## Cuanto más lejos del lado que mira a la Tierra, más estrecha y más premio.
static func _poner_zonas(l: Astro, rnd: RandomNumberGenerator) -> void:
	var a_tierra := (-l.centro(0.0)).angle()
	var lado := 1.0 if rnd.randf() < 0.5 else -1.0
	for z: Array in ZONAS:
		l.zonas.append(Vector3(wrapf(a_tierra + lado * rnd.randf_range(z[2], z[3]), -PI, PI),
			maxf(l.radio * z[0], z[1]), z[4]))
		lado = -lado

## Pocos cráteres grandes y unos cuantos pequeños, sin pisarse ni tocar el
## borde: así se leen como los dos lunares planos del boceto 09.
static func _crateres(rnd: RandomNumberGenerator) -> PackedVector3Array:
	var lista := PackedVector3Array()
	var intentos := 0
	while lista.size() < N_CRATERES and intentos < 900:
		intentos += 1
		var i := lista.size()
		var r := rnd.randf_range(0.17, 0.23) if i < 2 else (
			rnd.randf_range(0.07, 0.13) if i < 7 else rnd.randf_range(0.02, 0.05))
		var p := Vector2.from_angle(rnd.randf() * TAU) * sqrt(rnd.randf()) * (0.93 - r)
		var libre := true
		for k in lista:
			if p.distance_to(Vector2(k.x, k.y)) < (r + k.z) * 1.25:
				libre = false
				break
		if libre:
			lista.append(Vector3(p.x, p.y, r))
	while lista.size() < N_CRATERES:
		lista.append(Vector3(9.0, 9.0, 0.01))
	return lista

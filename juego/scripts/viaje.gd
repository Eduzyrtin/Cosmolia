class_name Viaje
extends RefCounted
## El viaje largo: de mundo en mundo con el depósito con el que se salió de la
## Tierra. De cada mundo se sale tal como se llegó, y lo único que da
## combustible son las lunas de paso, una vez cada una y menos cuanto más lejos
## se va. Se acaba al estrellarse o al quedarse sin nada: cuenta hasta dónde se
## llega. Solo reglas, sin nodos.
##
## La primera etapa es ir a la Luna, como siempre. En las demás, los mundos van
## uno al lado de otro alrededor de la Tierra, siempre hacia el mismo lado, con
## una luna de paso apartada del camino directo.

const CLAVE := "VIAJE LARGO"   # con qué nombre se guarda
const CAMPO := 0.6             # los mundos están más juntos que en un viaje suelto: atraen hasta menos lejos
const HUECO := 400.0           # m entre los campos de dos mundos seguidos
const HUECO_MAS := 250.0       # y los que se añaden en cada etapa
const ETAPAS_MAS := 8

static var activo := false
static var etapa := 0          # la que se está jugando, desde 0
static var mundos := 0         # a los que se ha llegado
static var puntos := 0
static var mejor := {}         # el récord que había al salir
static var salida := {}        # cómo quedó la nave al llegar: de ahí se sale
static var origen: Astro       # y en qué mundo
static var _rocas: Array[Cuerpo] = []  # las de su anillo
static var _lado := 1.0
static var _n_suyo := 0

static func empezar() -> void:
	acabar()
	activo = true
	etapa = 0
	mundos = 0
	puntos = 0
	mejor = Records.viaje()
	salida = {}
	origen = null
	_rocas = []
	_lado = 1.0 if randf() < 0.5 else -1.0
	_n_suyo = Nivel.n
	Nivel.n = 0
	Nivel.elegido = Encargo.LIBRE
	Ajustes.aplicar()  # aquí no se pasea

## Al volver al menú: el destino que tenía elegido el jugador.
static func acabar() -> void:
	if not activo:
		return
	activo = false
	etapa = 0
	salida = {}
	origen = null
	_rocas = []
	Nivel.n = _n_suyo
	Ajustes.aplicar()

## La parte del depósito que da cada luna en esta etapa.
static func da_luna() -> float:
	return maxf(0.75 - 0.05 * etapa, 0.3)

## Se ha posado en el mundo de la etapa. Devuelve si es el mejor viaje.
static func llegar(f: FisicaCohete) -> bool:
	mundos = etapa + 1
	puntos += f.puntos
	origen = Nivel.destino()
	if etapa == 0:
		origen.campo *= CAMPO
	_rocas = Nivel.obstaculos.filter(func(o: Cuerpo) -> bool: return o.padre == origen)
	salida = {"pos": f.pos, "angulo": f.angulo, "combustible": f.combustible}
	return Records.apuntar_viaje(mundos, puntos)

static func _mundo(cual: int) -> int:
	var hay := Nivel.del_mapa()
	return hay[cual % hay.size()]

static func siguiente() -> int:
	return _mundo(etapa + 1)

static func seguir() -> void:
	etapa += 1
	Nivel.n = _mundo(etapa)

## Coloca los astros y las rocas de una etapa que no sale de la Tierra.
## Nivel.astros trae ya la Tierra y el mundo al que se va.
static func montar(rnd: RandomNumberGenerator) -> void:
	var meta := Nivel.destino()
	meta.marcha = 0.0
	meta.campo *= CAMPO
	var hueco := HUECO + HUECO_MAS * mini(etapa, ETAPAS_MAS)
	meta.ang = origen.ang
	while meta.centro(0.0).distance_to(origen.centro(0.0)) < meta.campo + origen.campo + hueco:
		meta.ang += 0.004 * _lado
	var lunas: Array[Dictionary] = []
	for d in Nivel.LISTA:
		for o: Dictionary in d.get("otras", []):
			if not o.get("agujero", false):
				lunas.append(o)
	var dato := lunas[etapa % lunas.size()]
	var luna := Nivel.luna(dato, rnd)
	luna.nombre = dato["nombre"]
	luna.tono = Color("#c9a071")
	luna.fondo = 0.62
	luna.ang = lerpf(origen.ang, meta.ang, rnd.randf_range(0.46, 0.54))
	# lo justo hacia fuera o hacia la Tierra para que los campos no se pisen
	var sentido := 1.0 if rnd.randf() < 0.5 else -1.0
	var medio := (origen.dist + meta.dist) * 0.5
	luna.dist = medio
	luna.campo = Nivel.alcance(luna) * CAMPO
	while _pisa(luna, meta) or _pisa(luna, origen):
		luna.dist += 120.0 * sentido
		luna.campo = Nivel.alcance(luna) * CAMPO
	Nivel.astros.append(luna)
	Nivel.astros.append(origen)
	for r in _rocas:
		Nivel.obstaculos.append(r)
	for i in mini(6 * (etapa - 1), 36):
		var a := Cuerpo.new()
		a.radio = lerpf(20.0, 58.0, pow(rnd.randf(), 1.6))
		a.semilla = rnd.randf()
		for intento in 40:
			var k := rnd.randf()
			a.ang = lerpf(origen.ang, meta.ang, k)
			a.dist = lerpf(origen.dist, meta.dist, k) + rnd.randf_range(-2600.0, 2600.0)
			if [origen, meta, luna].all(func(l: Astro) -> bool:
					return a.centro(0.0).distance_to(l.centro(0.0)) > l.radio + 900.0):
				break
		a.marcha = rnd.randf_range(3.0, 14.0) / a.dist * (1.0 if rnd.randf() < 0.5 else -1.0)
		Nivel.obstaculos.append(a)

static func _pisa(a: Astro, b: Astro) -> bool:
	return a.centro(0.0).distance_to(b.centro(0.0)) < a.campo + b.campo + 250.0

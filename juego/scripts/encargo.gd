class_name Encargo
extends RefCounted
## La misión de un viaje: lo que hay que hacer además de llegar. Solo reglas,
## sin nodos: FisicaCohete llama a paso() en cada paso de vuelo, y mision.gd
## lee `novedad` para contarlo.
##
## Unas se cumplen al posarse en el destino (carga, satélite, correo) y otras
## al volver a la Tierra (rescate, muestra). Si al posarse aún no está hecha,
## se puede volver a despegar e intentarlo.

const LIBRE := "libre"
const CARGA := "carga"
const SATELITE := "satelite"
const CORREO := "correo"
const RESCATE := "rescate"
const MUESTRA := "muestra"

const NOMBRES := {LIBRE: "VIAJE LIBRE", CARGA: "CARGA FRÁGIL", SATELITE: "SATÉLITE",
	CORREO: "CORREO", RESCATE: "RESCATE", MUESTRA: "MUESTRA"}
const PREMIOS := {LIBRE: 0, CARGA: 200, SATELITE: 200, CORREO: 200, RESCATE: 400, MUESTRA: 400}

const PENDIENTE := 0
const HECHO := 1      # la parte difícil está hecha: falta llegar, o volver
const CUMPLIDO := 2
const FALLIDO := 3

const T_ORBITA := 3.0        # segundos en órbita, sin motor, para soltar el satélite
const BIDON := 0.25          # parte del depósito que se gana al recoger en la baliza
const APARTADO := 1.1        # rad a cada lado del punto que mira a la Tierra

var tipo := LIBRE
var estado := PENDIENTE
var motivo := ""             # por qué ha fallado
var novedad := ""            # algo que contar: lo vacía quien lo cuenta
var ang := 0.0               # dónde está la baliza en el destino (rad)
var satelite: Cuerpo         # ya suelto, dando vueltas
var recogidos := 0           # paquetes, en el correo

var _orbitando := 0.0

func _init(que := LIBRE, rnd: RandomNumberGenerator = null) -> void:
	tipo = que
	if rnd != null:
		_colocar(rnd)

## La baliza va en la cara que se ve al llegar y fuera de las zonas con premio.
func _colocar(rnd: RandomNumberGenerator) -> void:
	var l := Nivel.destino()
	var mejor := -INF
	var elegido := 0.0
	for i in 60:
		ang = wrapf((-l.centro(0.0)).angle() + rnd.randf_range(-APARTADO, APARTADO), -PI, PI)
		var libre := true
		var hueco := INF
		for z in l.zonas:  # en los astros pequeños no hay sitio para tanto margen
			libre = libre and absf(angle_difference(ang, z.x)) * l.radio > z.y * 0.5 + lerpf(130.0, 60.0, i / 59.0)
			hueco = minf(hueco, absf(angle_difference(ang, z.x)) * l.radio - z.y * 0.5)
		for g in l.geiseres:
			libre = libre and (i > 40 or absf(angle_difference(ang, g)) * l.radio > Caracter.ANCHO_GEISER + 20.0)  # si no hay dónde, junto a un géiser
		if libre:
			return
		if hueco > mejor:
			mejor = hueco
			elegido = ang
	ang = elegido  # sin sitio de sobra, lo más lejos que se pueda

## Lo que aguanta la carga frágil, en m/s al tocar.
static func aguanta() -> float:
	return 22.0 if FisicaCohete.facil else 14.0

## Lo cerca que hay que posarse de la baliza, en metros.
static func cerca() -> float:
	return 130.0 if FisicaCohete.facil else 90.0

## Segundos de vuelo que le dura el aire a quien espera.
static func oxigeno() -> float:
	return 210.0 if FisicaCohete.facil else 160.0

static func nombre(que: String) -> String:
	return Idioma.t(NOMBRES[que])

static func texto(que: String) -> String:
	match que:
		CARGA: return Idioma.t("toca a %d m/s o menos, o se rompe") % int(aguanta())
		SATELITE: return Idioma.t("ponlo en órbita del destino y luego pósate")
		CORREO: return Idioma.t("recoge en las lunas de paso y entrega en el destino")
		RESCATE: return Idioma.t("alguien espera en la baliza: llega antes de %d s y vuelve") % int(oxigeno())
		MUESTRA: return Paisaje.texto("pósate junto a los cristales y tráelos a la Tierra", "pósate junto a los cristales y tráelos a %s")
	return Idioma.t("llegar y posarse, sin más")

func con_baliza() -> bool:
	return tipo in [RESCATE, MUESTRA]

## Se cumple al volver a la Tierra, no al llegar.
func de_vuelta() -> bool:
	return con_baliza()

## Metros por el suelo desde la nave hasta la baliza; el signo dice el lado.
func distancia(f: FisicaCohete) -> float:
	var l := Nivel.destino()
	return angle_difference((f.pos - l.centro(f.t)).angle(), ang) * l.radio

## Las lunas de paso donde hay correo.
static func paradas() -> Array[Astro]:
	var lista: Array[Astro] = []
	for i in range(2, Nivel.astros.size()):
		if not Nivel.astros[i].agujero:
			lista.append(Nivel.astros[i])
	return lista

func paso(dt: float, f: FisicaCohete) -> void:
	if tipo == LIBRE or estado >= CUMPLIDO:
		return
	match tipo:
		CARGA:
			if FisicaCohete.pasa(f.golpe, aguanta()):
				_fallar(Idioma.t("la carga se ha roto: tocaste a %d m/s") % roundi(f.golpe))
				return
			estado = HECHO
		SATELITE:
			if estado == PENDIENTE:
				_probar_orbita(dt, f)
		CORREO:
			var van := 0
			for l in paradas():
				van += int(l in f.visitadas)
			if van > recogidos:
				recogidos = van
				novedad = "recogido"
				if van == paradas().size():
					estado = HECHO
		RESCATE:
			if estado == PENDIENTE and f.t > oxigeno():
				_fallar(Idioma.t("se le acabó el oxígeno"))
				return
	if f.fin != "aterrizado":
		return
	if con_baliza() and estado == PENDIENTE and absf(distancia(f)) <= cerca():
		estado = HECHO
		novedad = "a bordo"
	if estado == HECHO and f.vuelta == de_vuelta():
		estado = CUMPLIDO
		f.puntos += PREMIOS[tipo]

func _probar_orbita(dt: float, f: FisicaCohete) -> void:
	var l := Nivel.destino()
	if f.astro() != l or f.quemando or not f.en_orbita_lunar():
		_orbitando = 0.0
		return
	_orbitando += dt
	if _orbitando < T_ORBITA:
		return
	estado = HECHO
	novedad = "satelite"
	# se queda en una vuelta redonda, a la altura a la que se ha soltado
	var fuera := f.desde()
	satelite = Cuerpo.new()
	satelite.tipo = Cuerpo.SATELITE
	satelite.padre = l
	satelite.radio = 14.0
	satelite.dist = fuera.length()
	satelite.marcha = signf(fuera.cross(f.vel_rel())) * sqrt(l.mu()) / satelite.dist
	satelite.ang = fuera.angle() + PI / 2.0 - satelite.marcha * f.t

func _fallar(por: String) -> void:
	estado = FALLIDO
	motivo = por
	novedad = "fallido"

## Una línea para el HUD: qué toca hacer ahora.
func resumen(f: FisicaCohete) -> String:
	if tipo == LIBRE:
		return ""
	if estado == FALLIDO:
		return "%s  ·  %s" % [nombre(tipo), Idioma.t("misión fallida")]
	if estado == CUMPLIDO:
		return "%s  ·  %s" % [nombre(tipo), Idioma.t("misión cumplida")]
	var que := ""
	match tipo:
		CARGA: que = Idioma.t("intacta, máximo %d m/s") % int(aguanta())
		SATELITE:
			que = Idioma.t("en órbita, ahora pósate")
			if estado == PENDIENTE:
				que = Idioma.t("soltando %d…") % ceili(T_ORBITA - _orbitando) if _orbitando > 0.0 else Idioma.t("entra en órbita")
		CORREO:
			que = Idioma.t("entrega en %s") % Nivel.destino().titulo()
			if estado == PENDIENTE:
				var faltan := PackedStringArray()
				for l in paradas():
					if not l in f.visitadas:
						faltan.append(l.nombre)
				que = Idioma.t("recoge en %s") % ", ".join(faltan)
		RESCATE, MUESTRA:
			que = Paisaje.texto("a bordo, vuelve a la Tierra", "a bordo, vuelve a %s")
			if estado == PENDIENTE:
				que = Idioma.t("oxígeno %d s") % maxi(ceili(oxigeno() - f.t), 0) if tipo == RESCATE else Idioma.t("busca los cristales")
	return "%s  ·  %s" % [nombre(tipo), que]

## ¿Se acaba el tiempo?
func apura(f: FisicaCohete) -> bool:
	return estado == FALLIDO or (tipo == RESCATE and estado == PENDIENTE and oxigeno() - f.t < 30.0)

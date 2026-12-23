class_name FisicaCohete
extends RefCounted
## Modelo de vuelo, sin nodos. Plano centrado en la Tierra (coords Godot, y
## hacia abajo); 1 m = 1 px de cerca. `pos` es el centro de la nave.
##
## GRAVEDAD. Manda un astro cada vez, como en Kerbal Space Program o Angry
## Birds Space: dentro del campo de una luna tira solo esa luna y fuera solo la
## Tierra, con un relevo suave en el borde. Decae con la distancia (1/d), no
## con su cuadrado: se nota durante todo el viaje, la velocidad de órbita es
## la misma a cualquier altura (√(g·R): 232 m/s en la Tierra, 68 en la Luna)
## y ninguna velocidad escapa para siempre: tarde o temprano se vuelve a caer.
## Si la luna se mueve, su campo arrastra consigo a la nave: junto a ella todo
## funciona como si estuviera quieta, y las velocidades se miden desde ella.
##
## CHOQUES. La superficie es el círculo dibujado y la nave toca con su silueta
## (CASCO), no con un círculo: rebota y resbala. Las patas la enderezan si
## llega casi derecha; más torcida, vuelca. Se estrella si llega demasiado
## rápido o de cabeza. Se juzga la velocidad del centro, la que enseña el HUD.
## Rozar un asteroide o un satélite acaba la partida, y un agujero negro se
## traga la nave.
##
## GIRO. Al soltar los mandos el giro se para solo. En dificultad normal,
## orientar la nave es cosa del jugador; en la fácil, si va a caer se coloca
## sola: primero contra su marcha, para que empujar frene la caída y la deriva
## a la vez, y al final de pie. Los mandos mandan siempre sobre la ayuda.
##
## MUNDOS. Cada destino puede tener algo de suyo junto al suelo: hielo, aire,
## géiseres… (caracter.gd).
##
## PASEO. Para volar y mirar: el combustible no se acaba, la nave no se rompe,
## se endereza sola y los obstáculos no la tocan. Solo un agujero negro puede
## con ella.
##
## VUELTA. Tras alunizar se puede volver a la Tierra con lo que quede en el
## depósito. Al entrar en el aire se abre el paracaídas y frena casi todo.
##
## NAVES. Los números de aquí son los de la CLÁSICA; equipar() pone los de cada
## una: motor, depósito, giro, roce con el aire y lo que aguanta. La silueta es
## la misma en todas.

const G0 := 14.0              # gravedad en la superficie terrestre (m/s²)
const R_JUEGO_T := 3840.0     # radio de la Tierra: dibujo = superficie
const R_JUEGO_L := 512.0      # radio de la Luna del primer nivel (nivel.gd)
const H_META := 20000.0       # altitud a la que está
const H_ATM := 500.0          # altura de escala de la atmósfera terrestre
const CD_A := 0.35
const CD_PARACAIDAS := 9.0    # con él llega a unos 45 m/s: queda frenar un poco
const H_PARACAIDAS := 3000.0  # altura a la que se abre: el aire aún es fino
const T_PARACAIDAS := 3.0     # y lo que tarda en abrirse

const M_SECO := 320.0
const M_COMB_INI := 680.0
const EMPUJE := 30.0          # aceleración del motor (m/s²): unas 2 veces G0
const T_MOTOR := 55.0         # segundos de motor con el depósito lleno

const A_GIRO := 3.5           # aceleración angular con los mandos (rad/s²)
const A_PARAR := 7.0          # y al soltar: se para al momento
const V_GIRO_MAX := 1.7       # giro máximo con los mandos (rad/s)
const V_PATAS := 1.5          # giro con que las patas enderezan al apoyar
const LADEO_PATAS := 0.55     # más torcida que esto (32°) no la enderezan

const V_AYUDA := 1.8          # giro de la ayuda en fácil (rad/s)
const ESPERA_AYUDA := 0.6     # segundos sin girar hasta que vuelve
const V_VERTICAL := 28.0      # por debajo de esta velocidad busca la vertical
const LADEO_AYUDA := 0.9      # y cerca del suelo no se tumba más que esto

const MITAD_NAVE := 32.0      # del centro a los pies (la nave mide 64 px)
## Silueta de la nave: morro, hombros y, al final, las puntas de las aletas.
const CASCO: Array[Vector2] = [Vector2(0, -32), Vector2(-7, -23), Vector2(7, -23),
	Vector2(-9, -14), Vector2(9, -14), Vector2(-17.5, 32), Vector2(17.5, 32)]
const PRIMER_PIE := 5         # de este índice en adelante son las aletas
const RADIO_GIRO2 := 440.0    # inercia por unidad de masa (m²)
const REBOTE := 0.22          # fracción de velocidad que devuelve el suelo
const ROCE := 0.6
const ANCHO_CASCO := 9.0      # medio ancho del cuerpo, para los obstáculos

const COMB_ESTRELLA := 0.3    # depósito que hay que guardar para la tercera
const T_POSADA := 0.35        # segundos quieta de pie para darse por posada
const T_DERIVA := 4.0         # segundos a la deriva hasta darse por perdida
const H_PERDIDA := 40000.0    # sin combustible y tan lejos, volver llevaría minutos
const T_VUELTAS := 90.0       # y dando vueltas a la Tierra sin combustible ni aire que frene
const T_VOLCADA := 2.5        # y quieta pero tumbada, para darse por perdida

const VOLCADA := "la nave ha volcado: pósate más derecha"

## Lo que cambia de una nave a otra (Naves.LISTA).
static var empuje_max := EMPUJE
static var t_motor := T_MOTOR
static var agilidad := 1.0    # veces lo que gira la clásica
static var aire := 1.0        # y lo que la frena el aire
static var aguante := 1.0     # y los golpes que resiste

## Lo que aguanta la nave según la dificultad.
static var facil := false
static var paseo := false     # ni gasta ni se rompe
static var v_chocar := 35.0   # caída máxima (m/s)
static var v_chocar_x := 20.0 # velocidad lateral máxima al tocar
static var v_morro := 10.0    # y la máxima si toca con el morro
static var v_suave := 18.0    # tocar por debajo de esto es «suave»

var pos := Vector2.ZERO
var vel := Vector2.ZERO
var t := 0.0                  # reloj del vuelo; parado mientras está posada
var h := 0.0                  # altitud de los pies sobre la Tierra
var masa := M_SECO + M_COMB_INI
var combustible := M_COMB_INI
var angulo := 0.0             # sin límite: puede dar vueltas completas
var omega := 0.0
var quemando := false
var en_plataforma := true     # posada y con el motor apagado
var fin := ""                 # "" | "aterrizado" | "chocado" | "perdido" | "tragado"
var motivo_fin := ""
var tocando := false          # algún punto del casco apoya en el suelo
var golpe := 0.0              # el contacto más fuerte de este aterrizaje
var polvo := 0.0              # contacto por contar al dibujo (lo pone a 0)
var repostajes := 0
var vuelta := false           # ya alunizó: el destino es la Tierra
var paracaidas := 0.0         # 0 plegado, 1 abierto del todo
var nota := 0                 # estrellas del alunizaje
var premio := 1               # multiplicador de la zona en que alunizó
var puntos := 0
var bono := 1.0               # multiplicador por jugar con menos pistas
var visitadas: Array[Astro] = []  # lunas de paso en que se ha posado
var encargo: Encargo          # la misión, si la hay
var adelante := true          # hacia dónde empuja el motor encendido
var deposito := 1.0           # parte del depósito que se llena
var sin_inverso := false      # el empuje inverso no funciona
var clima: Clima              # viento, tormenta y lluvia de estrellas, si los hay
var origen: Astro             # en el viaje largo, el mundo del que se sale
var repuesto := -1.0          # y la parte del depósito que da cada luna; negativo, lo llena todo

var _quieta := 0.0
var _con_patas := false       # ya apoyó las patas en este aterrizaje
var _a_la_deriva := 0.0       # segundos sin combustible y sin salida
var _dando_vueltas := 0.0     # segundos así alrededor de la Tierra
var _sin_girar := INF         # segundos desde el último giro del jugador

## Pone los números de una nave; sin nada, los de la clásica. Después hay que
## volver a llamar a dificultad(), que cuenta con lo que aguanta.
static func equipar(nave := {}) -> void:
	empuje_max = nave.get("empuje", EMPUJE)
	t_motor = nave.get("motor", T_MOTOR)
	agilidad = nave.get("giro", 1.0)
	aire = nave.get("aire", 1.0)
	aguante = nave.get("aguante", 1.0)

## `dura` = aguanta como en fácil, aunque la nave no se coloque sola.
static func dificultad(es_facil: bool, dura := es_facil) -> void:
	facil = es_facil
	v_chocar = roundf((60.0 if dura else 35.0) * aguante)
	v_chocar_x = roundf((45.0 if dura else 20.0) * aguante)
	v_morro = (20.0 if dura else 10.0) * aguante
	v_suave = 25.0 if dura else 18.0

## Después de equipar() y dificultad(), que ponen lo de siempre.
static func pasear(si: bool) -> void:
	paseo = si
	if si:
		facil = true
		t_motor = INF
		v_chocar = INF
		v_chocar_x = INF
		v_morro = INF

## ¿Es demasiado? Cuenta la cifra que se enseña, sin decimales: con un máximo de
## 35, a «35» se salva y a «36» no.
static func pasa(v: float, tope: float) -> bool:
	return roundf(v) > tope

## La caída que aguanta la nave en ese suelo (m/s).
static func tope_caida(a: Astro) -> float:
	return v_chocar + (Caracter.COLCHON if a.caracter == Caracter.POLVO else 0.0)

func _init() -> void:
	reset()

func reset() -> void:
	pos = Vector2(0.0, -(R_JUEGO_T + MITAD_NAVE))
	vel = Vector2.ZERO
	t = 0.0
	h = 0.0
	masa = M_SECO + M_COMB_INI
	combustible = M_COMB_INI
	angulo = 0.0
	omega = 0.0
	quemando = false
	en_plataforma = true
	fin = ""
	motivo_fin = ""
	tocando = false
	golpe = 0.0
	polvo = 0.0
	repostajes = 0
	vuelta = false
	paracaidas = 0.0
	nota = 0
	premio = 1
	puntos = 0
	bono = 1.0
	visitadas.clear()
	_quieta = 0.0
	_con_patas = false
	_a_la_deriva = 0.0
	_dando_vueltas = 0.0
	_sin_girar = INF

## Aceleración de la gravedad en un punto del plano y un momento del vuelo.
static func gravedad_vec(p: Vector2, cuando := 0.0) -> Vector2:
	var a := Vector2.ZERO
	var resto := 1.0
	for i in range(1, Nivel.astros.size()):
		var l := Nivel.astros[i]
		var hacia := l.centro(cuando) - p
		var d := hacia.length()
		if d < l.campo:
			var k := l.peso(d)
			d = maxf(d, 1.0)
			a += hacia * (l.mu() * k / (d * d))
			if l.se_mueve():
				a += l.acel(cuando) * k
			resto -= k
	if resto > 0.0:
		a += p * (-G0 * R_JUEGO_T * resto / maxf(p.length_squared(), 1.0))
	return a

static func densidad_rel(alt: float) -> float:
	return exp(-maxf(alt, 0.0) / H_ATM)

## El astro que manda en un punto y un momento.
static func astro_en(p: Vector2, cuando: float) -> Astro:
	for i in range(1, Nivel.astros.size()):
		var l := Nivel.astros[i]
		if p.distance_squared_to(l.centro(cuando)) < l.campo * l.campo:
			return l
	return Nivel.astros[0]

func astro() -> Astro:
	return astro_en(pos, t)

func destino() -> Astro:
	return Nivel.astros[0] if vuelta else Nivel.astros[1]

## Posición y velocidad vistas desde el astro que manda.
func desde() -> Vector2:
	return pos - astro().centro(t)

func vel_rel() -> Vector2:
	return vel - astro().vel(t)

func relacion_empuje_peso() -> float:
	return empuje_max / maxf(gravedad_vec(pos, t).length(), 0.001)

func en_campo_lunar() -> bool:
	return astro().es_luna()

## Altura de los pies sobre un astro (sin decir cuál: el que manda).
func altura(sobre: Astro = null) -> float:
	var a := astro() if sobre == null else sobre
	return pos.distance_to(a.centro(t)) - a.radio - MITAD_NAVE

func altura_luna() -> float:
	return altura(Nivel.astros[1])

## ¿Pasará por esta distancia al astro que manda, sin motor? Exacto sin aire:
## se conservan la energía y el momento angular.
func _alcanza(radio: float) -> bool:
	var tangencial := desde().cross(vel_rel()) / radio
	return _v2_en(radio) > tangencial * tangencial

## Cuadrado de la velocidad que tendría a esa distancia.
func _v2_en(radio: float) -> float:
	return vel_rel().length_squared() + 2.0 * astro().mu() * log(maxf(desde().length(), 1.0) / radio)

## Velocidad con que tocaría suelo sin hacer nada más, o 0 si no va a tocarlo
## (sube, u orbita).
func caida_libre() -> float:
	var suelo := astro().radio + MITAD_NAVE
	if vel_rel().dot(desde()) >= 0.0 or not _alcanza(suelo):
		return 0.0
	return sqrt(maxf(_v2_en(suelo), 0.0))

## Órbita lunar cerrada: ni toca el suelo ni sale del campo.
func en_orbita_lunar() -> bool:
	return not astro().agujero and _da_vueltas()

## Distancia al centro de un astro a la que tira tanto como el motor: más cerca
## de eso, de un agujero negro ya no se sale empujando hacia fuera.
static func sin_retorno(a: Astro) -> float:
	return a.mu() / empuje_max

## ¿Se lo va a tragar? Porque ya tira casi como el motor, o porque cae hacia él.
func cae_al_pozo() -> bool:
	var a := astro()
	return a.agujero and (desde().length() < sin_retorno(a) * 1.4
		or (vel_rel().dot(desde()) < 0.0 and _alcanza(sin_retorno(a))))

func _da_vueltas() -> bool:
	var a := astro()
	return a.es_luna() and altura(a) > 5.0 \
		and not _alcanza(a.radio + MITAD_NAVE) and not _alcanza(a.campo - a.borde)

## Qué parte del motor haría falta para llegar despacio al suelo si se empezara
## a frenar ahora. Cerca de 1 ya casi no queda margen.
func freno() -> float:
	var a := astro()
	if a.agujero or (vuelta and not a.es_luna() and paracaidas < 1.0):
		return 0.0  # a la vuelta se encargan el aire y el paracaídas
	var cae := -vel_rel().dot(desde().normalized())
	if cae <= v_suave:
		return 0.0
	return ((cae * cae - v_suave * v_suave) / (2.0 * maxf(altura(a), 1.0)) + a.g * 0.7) / empuje_max

## Nota del alunizaje: una por posarse, otra por tocar suave y otra por
## guardar combustible.
func estrellas() -> int:
	return nota

## Parte del depósito que cuesta, más o menos, volver de una luna: salir de su
## campo empujando recto y frenar al final bajo el paracaídas.
static func para_volver(luna: Astro) -> float:
	var v := sqrt(2.0 * luna.mu() * log(luna.campo / (luna.radio + MITAD_NAVE)))
	var aire_suyo := 0.03 if luna.caracter in Caracter.ROCE_AIRE else 0.0  # que frena al salir
	return v / (empuje_max - luna.g * 0.8) / t_motor + 0.05 + aire_suyo

## Pone otro límite al depósito y lo llena.
func llenar(parte := deposito) -> void:
	deposito = parte
	combustible = M_COMB_INI * deposito
	masa = M_SECO + combustible

## Ya posada en el destino, vuelve a salir sin dar el viaje por acabado: para
## acercarse a la baliza o recoger lo que falte.
func seguir() -> void:
	fin = ""
	en_plataforma = true
	golpe = 0.0
	puntos = 0

## Tras alunizar: la nave queda posada en la luna y el destino pasa a ser la
## Tierra, con el mismo depósito. Quien vuelve de la baliza de una misión trae
## además un bidón: si no, desde los astros más pesados no se podría.
func volver() -> void:
	vuelta = true
	if encargo != null and encargo.de_vuelta() and encargo.estado == Encargo.HECHO:
		combustible = maxf(combustible, minf(combustible + M_COMB_INI * Encargo.BIDON, M_COMB_INI * deposito))
		masa = M_SECO + combustible
	fin = ""
	en_plataforma = true
	golpe = 0.0
	_a_la_deriva = 0.0

## Deja la nave posada donde acabó la etapa anterior del viaje largo.
func colocar(donde: Dictionary) -> void:
	pos = donde["pos"]
	angulo = donde["angulo"]
	combustible = donde["combustible"]
	masa = M_SECO + combustible
	h = pos.length() - R_JUEGO_T - MITAD_NAVE
	origen = astro()

## Lo que la frena el aire a esa altura (m²).
static func roce_en(alt: float, tela: float) -> float:
	return (CD_A * aire + CD_PARACAIDAS * tela) * densidad_rel(alt)

## Un paso de integración. `giro` en [-1, 1]; `inverso` = empuje en contra
## del morro (flecha ↓), que también gasta combustible.
func paso(dt: float, empuje: bool, giro: float, inverso := false) -> void:
	if fin != "":
		return
	_volar(dt, empuje, giro, inverso and not sin_inverso)
	if encargo != null:
		encargo.paso(dt, self)
	if clima != null:
		clima.paso(dt, self)

func _volar(dt: float, empuje: bool, giro: float, inverso: bool) -> void:
	var eje := (1.0 if empuje else 0.0) - (1.0 if inverso else 0.0)
	quemando = eje != 0.0 and combustible > 0.0
	adelante = eje > 0.0
	if en_plataforma:
		if eje <= 0.0 or not quemando:
			quemando = false
			_perder_si(combustible <= 0.0, dt, Idioma.t("sin combustible para volver") if repuesto < 0.0
				else Idioma.t("sin combustible para seguir"))
			return
		en_plataforma = false
		golpe = 0.0
	if quemando:
		combustible = maxf(0.0, combustible - M_COMB_INI / t_motor * dt)
		masa = M_SECO + combustible
	_abrir_paracaidas(dt)
	_girar(dt, giro)
	var a := gravedad_vec(pos, t)
	if quemando:
		a += Vector2(sin(angulo), -cos(angulo)) * (empuje_max * eje)
	if h < H_ATM * 8.0:
		a -= vel * (0.5 * vel.length() * roce_en(h, paracaidas) / masa)
	if clima != null and not vuelta:
		a += clima.empuja(pos, h, t)
	a += Caracter.empuja(astro(), pos, vel, t)
	vel += a * dt
	pos += vel * dt
	t += dt
	h = pos.length() - R_JUEGO_T - MITAD_NAVE
	var aqui := astro()
	_tocar(aqui)
	if fin == "":
		_chocar_obstaculos()
	if fin == "":
		_posar(dt, aqui)
	# en órbita, o demasiado lejos, y sin combustible no queda nada que hacer
	var lejos := h > H_PERDIDA
	# alrededor de la Tierra aún podría cruzarse con una luna: se le da tiempo
	var girando := combustible <= 0.0 and not aqui.es_luna() and not _alcanza(R_JUEGO_T + H_ATM * 8.0)
	_dando_vueltas = _dando_vueltas + dt if girando else 0.0
	_perder_si(combustible <= 0.0 and (lejos or _da_vueltas() or _dando_vueltas > T_VUELTAS), dt,
		Idioma.t("te has pasado de largo, sin combustible") if lejos else Idioma.t("sin combustible y en órbita"))

func _perder_si(perdida: bool, dt: float, motivo: String) -> void:
	_a_la_deriva = _a_la_deriva + dt if perdida and fin == "" else 0.0
	if _a_la_deriva > T_DERIVA:
		fin = "perdido"
		motivo_fin = motivo

## Solo a la vuelta y cayendo; si el motor la hace subir, se pliega.
func _abrir_paracaidas(dt: float) -> void:
	var abre := vuelta and h < H_PARACAIDAS and vel.dot(pos) < 0.0 and not en_campo_lunar() and not tocando
	paracaidas = move_toward(paracaidas, 1.0 if abre else 0.0, dt / (T_PARACAIDAS if abre else 0.6))

## El giro responde al momento y se para solo al soltar (como el SAS de KSP).
func _girar(dt: float, giro: float) -> void:
	_sin_girar = 0.0 if giro != 0.0 else _sin_girar + dt
	var quiere := giro * V_GIRO_MAX * agilidad
	var acel := A_GIRO * agilidad if giro != 0.0 else A_PARAR
	if giro == 0.0 and tocando:
		var falta := wrapf(desde().angle() + PI / 2.0 - angulo, -PI, PI)
		if absf(falta) < LADEO_PATAS or paseo:
			quiere = clampf(falta * 3.0, -V_PATAS, V_PATAS)
		else:
			acel = 0.0  # apoyada y torcida: vuelca por su peso
	elif giro == 0.0 and paracaidas > 0.0:
		# cuelga del paracaídas, que la pone contra la marcha
		var falta := wrapf((-vel).angle() + PI / 2.0 - angulo, -PI, PI)
		quiere = clampf(falta * 2.0, -1.0, 1.0) * paracaidas
	elif giro == 0.0 and facil and _sin_girar > ESPERA_AYUDA:
		var falta := _falta_para_pie()
		# con el motor encendido solo corrige: nunca le da la vuelta al chorro
		if not quemando or absf(falta) < 1.0:
			quiere = clampf(falta * 3.0, -V_AYUDA, V_AYUDA)
	omega = move_toward(omega, quiere, acel * dt)
	angulo += omega * dt

## Fácil: ángulo que falta para quedar contra la marcha o, ya despacio, de
## pie. 0 si la nave no va camino del suelo.
func _falta_para_pie() -> float:
	if caida_libre() == 0.0:
		return 0.0
	var arriba := desde().normalized()
	var v := vel_rel()
	var tope := lerpf(LADEO_AYUDA, PI, smoothstep(300.0, 900.0, altura()))
	var ladeo := clampf(arriba.angle_to(-v), -tope, tope) * smoothstep(V_VERTICAL, V_VERTICAL * 2.0, v.length())
	return wrapf(arriba.angle() + PI / 2.0 + ladeo - angulo, -PI, PI)

## Contacto del casco con un astro circular: impulsos en cada punto que toca,
## con rebote y roce. Tocar demasiado rápido, o de cabeza, es estrellarse.
func _tocar(aqui: Astro) -> void:
	tocando = false
	var centro := aqui.centro(t)
	var radio := aqui.radio
	if aqui.agujero:
		if pos.distance_to(centro) < radio + ANCHO_CASCO:
			fin = "tragado"
			motivo_fin = Idioma.t("nada sale de un agujero negro")
			quemando = false
		return
	if pos.distance_to(centro) > radio + 40.0:
		if pos.distance_to(centro) > radio + 120.0:
			golpe = 0.0
			_con_patas = false
		return
	var hundido := 0.0
	var primero := -1
	for i in CASCO.size():
		var prof := radio - (pos + CASCO[i].rotated(angulo)).distance_to(centro)
		if prof > -0.05:
			tocando = true
			if prof > hundido or primero < 0:
				primero = i
				hundido = maxf(prof, 0.0)
	if not tocando:
		return
	var suelo := aqui.vel(t)
	vel -= suelo
	var arriba := (pos - centro).normalized()
	var cae := -vel.dot(arriba)
	var lado := absf(vel.cross(arriba))
	if cae > 0.5:
		golpe = maxf(golpe, cae)
		polvo = maxf(polvo, minf(cae + lado * 0.5, 90.0))
		if pasa(cae, tope_caida(aqui)):
			_estrellar(Idioma.t("demasiado rápido: %d m/s (máximo %d)") % [roundi(cae), int(tope_caida(aqui))])
		elif pasa(lado, v_chocar_x):
			_estrellar(Idioma.t("demasiado de lado: %d m/s (máximo %d)") % [roundi(lado), int(v_chocar_x)])
		elif primero < PRIMER_PIE and cae > v_morro:
			_estrellar(Idioma.t(VOLCADA) if _con_patas else Idioma.t("de cabeza: hay que tocar con las patas"))
		if fin != "":
			vel += suelo
			return
	_con_patas = _con_patas or primero >= PRIMER_PIE
	# el rebote se fija antes de resolver, para que un pie no anule al otro
	var rebote := Caracter.rebote(aqui) if cae > 8.0 else 0.0
	if paseo:
		rebote = minf(rebote, 25.0 / maxf(cae, 1.0))
	var roce := Caracter.roce(aqui)
	for pasada in 6:
		for i in CASCO.size():
			var r := CASCO[i].rotated(angulo)
			var q := pos + r - centro
			if q.length() > radio + 0.05:
				continue
			var n := q.normalized()
			var tg := n.orthogonal()
			var v := vel + Vector2(-r.y, r.x) * omega
			var vn := v.dot(n)
			if vn < 0.0:
				var rn := r.cross(n)
				var jn := -vn * (1.0 + (rebote if pasada == 0 else 0.0)) / (1.0 + rn * rn / RADIO_GIRO2)
				var rt := r.cross(tg)
				var jt := clampf(-v.dot(tg) / (1.0 + rt * rt / RADIO_GIRO2), -roce * jn, roce * jn)
				vel += n * jn + tg * jt
				omega += (rn * jn + rt * jt) / RADIO_GIRO2
	pos += arriba * hundido
	vel += suelo

func _estrellar(motivo: String) -> void:
	fin = "chocado"
	motivo_fin = motivo
	quemando = false

## La nave cuenta aquí como un tubo del morro a la cola.
func _chocar_obstaculos() -> void:
	if paseo:
		return
	var eje := Vector2(sin(angulo), -cos(angulo)) * (MITAD_NAVE - ANCHO_CASCO)
	for o in Nivel.obstaculos:
		var c := o.centro(t)
		if absf(c.x - pos.x) > 140.0 or absf(c.y - pos.y) > 140.0:
			continue
		if Geometry2D.get_closest_point_to_segment(c, pos - eje, pos + eje).distance_to(c) < o.radio + ANCHO_CASCO:
			polvo = 30.0
			_estrellar(Idioma.t("contra un satélite") if o.tipo == Cuerpo.SATELITE else Idioma.t("contra un asteroide"))
			return

## Obstáculo contra el que va a dar si nadie toca nada: el primero que pase a
## menos de `margen` metros del casco en los próximos `plazo` segundos.
func amenaza(plazo := 6.0, margen := 22.0) -> Cuerpo:
	var peor: Cuerpo = null
	var antes := plazo
	for o in Nivel.obstaculos:
		var p := o.centro(t) - pos
		if p.length_squared() > 4.0e6:
			continue
		var v := o.vel(t) - vel
		var falta := -p.dot(v) / maxf(v.length_squared(), 1.0)
		if falta > 0.0 and falta < antes and (p + v * falta).length() < o.radio + ANCHO_CASCO + margen:
			antes = falta
			peor = o
	return peor

## ¿Se puede pasar deprisa este rato? Solo cayendo o planeando sin motor, sin
## nada en el camino y con el suelo a más de diez segundos.
func puede_avanzar() -> bool:
	if en_plataforma or fin != "" or quemando or tocando:
		return false
	var a := astro()
	if a.agujero or amenaza(9.0, 40.0) != null:
		return false
	var cae := -vel_rel().dot(desde().normalized())
	return altura(a) > maxf(cae * 10.0, 250.0)

## Quieta y de pie un momento = posada. En el destino es la victoria. En otro
## astro se llena el depósito, salvo a la vuelta, y se puede volver a salir
## desde ahí. Quieta y tumbada = perdida.
func _posar(dt: float, aqui: Astro) -> void:
	if not tocando or quemando or (vel - aqui.vel(t)).length() > 2.0 or absf(omega) > 0.2:
		_quieta = 0.0
		return
	_quieta += dt
	var fuera := pos - aqui.centro(t)
	if Vector2(sin(angulo), -cos(angulo)).dot(fuera.normalized()) < 0.94:
		if _quieta > T_VOLCADA and not paseo:
			_estrellar(Idioma.t(VOLCADA))
		return
	if _quieta < T_POSADA:
		return
	_quieta = 0.0
	vel = aqui.vel(t)
	omega = 0.0
	quemando = false
	if aqui == destino():
		fin = "aterrizado"
		if vuelta:
			puntos *= 2
			return
		var queda := combustible / M_COMB_INI
		nota = 1 + int(not pasa(golpe, v_suave)) + int(queda >= COMB_ESTRELLA)
		premio = aqui.premio(fuera)
		puntos = roundi((100 * (nota + visitadas.size()) + floori(100.0 * queda)) * premio * bono)
		if clima != null:
			puntos += Clima.PREMIO * clima.cazadas
		return
	en_plataforma = true
	if aqui.es_luna() and not vuelta and not aqui in visitadas and aqui != origen:
		visitadas.append(aqui)
		if repuesto >= 0.0:  # en el viaje largo cada luna da lo suyo, y una sola vez
			combustible = minf(combustible + M_COMB_INI * repuesto, M_COMB_INI)
			masa = M_SECO + combustible
			repostajes += 1
	if not vuelta and repuesto < 0.0:
		llenar()
		repostajes += 1

class_name Tutorial
extends RefCounted
## El vuelo de prácticas: ir a una luna pequeña que está muy cerca. No es un
## guion: mirar() ve cómo va la nave y dice qué toca hacer y con qué mando, así
## que quien se despista o se pasa de largo recibe el consejo que le sirve.
## Solo reglas, sin nodos: mision.gd lo enseña.

const LUNA := {"nombre": "TYRO", "texto": "tu primer vuelo", "radio": 260.0, "g": 7.0,
	"campo": 1100.0, "alto": 2000.0, "encargos": []}
const A_UN_LADO := 1400.0    # siempre a la derecha
const BORDE := 100.0         # el relevo con la Tierra, corto: es una luna pequeña
const SEMILLA := 4242

const PASOS: Array[String] = ["DESPEGAR", "GIRAR", "APUNTAR", "FRENAR", "POSARSE"]
const DESPEGAR := 0
const GIRAR := 1
const APUNTAR := 2
const FRENAR := 3
const POSARSE := 4

const H_GIRO := 110.0        # altura a la que se empieza a girar
const H_FINAL := 130.0       # y a la que ya se está llegando
const DESVIO := 0.42         # rad que se consienten antes de pedir que se gire
const ENDEREZADA := 0.18     # y a los que se da por bueno el giro
const REFLEJOS := 0.25       # s que se tarda en hacer caso: el consejo se adelanta
const DE_LADO := 14.0        # m/s de lado que hay que quitar antes de bajar

static var activo := false
static var _n_suyo := 0

var paso := DESPEGAR
var texto := ""
var mandos: Array[String] = []   # los que hay que tocar: "arriba", "izq", "der"

var _girando := false
var _frenando := false
var _de_lado := false         # quitando la velocidad de lado
var _subiendo := false        # cerca del suelo y hacia arriba: que caiga
var _tocada := false
var _reflejos := REFLEJOS     # los de quien juega, según se le ve girar
var _dicho := -1.0            # cuándo se le dijo que dejara de girar
var _iba := 0.0               # y a qué velocidad giraba

static func empezar() -> void:
	acabar()
	activo = true
	_n_suyo = Nivel.n
	Nivel.n = 0
	Ajustes.prestar(false, Ajustes.TODAS)

## Al volver al menú: cada cosa a como la tenía el jugador.
static func acabar() -> void:
	if not activo:
		return
	activo = false
	Nivel.n = _n_suyo
	Ajustes.devolver()

func _di(que: int, con: String, con_que: Array[String] = []) -> void:
	paso = que
	texto = con
	mandos = con_que

func mirar(f: FisicaCohete, linea: Trayectoria) -> void:
	var meta := Nivel.destino()
	if f.astro() == meta:
		_en_la_luna(f)
		return
	_frenando = false
	_de_lado = false
	_subiendo = false
	_tocada = false
	if f.en_plataforma or f.altura() < H_GIRO:
		_girando = false
		_di(DESPEGAR, Idioma.t("Mantén pulsado %s para despegar"), ["arriba"])
		return
	if linea.toca == meta:
		_girando = false
		_di(APUNTAR, Idioma.t("¡Ya llegas! Suelta el motor y déjate llevar"))
		return
	# al salir basta con apuntar más o menos; luego, mejor cuanto más deprisa va
	var gira := _girar_hacia(f, _hacia_la_luna(f, linea, meta), DESVIO if f.altura() < 300.0 else 0.30)
	if gira != "":
		_di(GIRAR, Idioma.t("Sin dejar de empujar, gira con %s\nhasta apuntar a la luna"), [gira, "arriba"])
	else:
		_di(APUNTAR, Idioma.t("La línea de puntos enseña por dónde irás sin motor.\nEmpuja con %s hasta que llegue a la luna"), ["arriba"])

## Hacia dónde empujar: a la luna, corrigiendo lo que la línea se aparta de ella.
func _hacia_la_luna(f: FisicaCohete, linea: Trayectoria, meta: Astro) -> Vector2:
	var hacia := meta.centro(f.t) - f.pos
	var cerca := INF
	var falla := 0.0
	for p in linea.puntos:
		var d := p.distance_to(meta.centro(f.t))
		if d < cerca:
			cerca = d
			falla = (p - f.pos).angle_to(hacia)
	return hacia.rotated(clampf(falla, -0.35, 0.35)) if f.altura() > 300.0 else hacia

func _en_la_luna(f: FisicaCohete) -> void:
	var arriba := f.desde().normalized()
	var vel := f.vel_rel()
	var alto := f.altura()
	var cae := -vel.dot(arriba)
	var lado := absf(vel.cross(arriba))
	var final := alto < H_FINAL
	var toca := POSARSE if final and cae < FisicaCohete.v_chocar else FRENAR
	# ya en el suelo, aunque bote o se balancee
	_tocada = f.tocando or f.en_plataforma or (_tocada and alto < 14.0)
	if _tocada:
		var pie := _girar_hacia(f, arriba, 0.30)
		if pie == "":
			_di(POSARSE, Idioma.t("Despacio y de pie: deja que las patas toquen el suelo"))
		else:
			_di(POSARSE, Idioma.t("Ponla de pie con %s"), [pie] as Array[String])
		return
	# primero se quita lo que va de lado, o lo que se escapa; después, de pie
	if lado > DE_LADO or cae < -25.0:
		_de_lado = true
	elif lado < DE_LADO * 0.35 and cae > -12.0:
		_de_lado = false
	# cerca del suelo no hay sitio para tumbarse: se quita mientras se cae
	var tope := lerpf(0.25, 0.6, smoothstep(20.0, 60.0, alto)) + (PI - 0.6) * smoothstep(60.0, 260.0, alto)
	if lado > 25.0:
		tope = maxf(tope, 1.2)  # tan deprisa, sí: inclinada así aún no cae
	_subiendo = _de_lado and tope < 1.8 and cae < (6.0 if _subiendo else -2.0)
	var hacia := arriba
	if _de_lado:
		hacia = arriba.rotated(clampf(arriba.angle_to(-vel), -tope, tope))
	# lo deprisa que se puede bajar a esa altura sin apuros
	var tope_v := 8.0 + sqrt(5.0 * maxf(alto - cae * REFLEJOS, 0.0))
	if cae > tope_v * 1.1:
		_frenando = true
	elif cae < tope_v * 0.65:
		_frenando = false
	var con: Array[String] = []
	var gira := _girar_hacia(f, hacia, 0.26 if alto < 60.0 else DESVIO)
	if gira != "":
		con.append(gira)
	var morro := Vector2(sin(f.angulo), -cos(f.angulo))
	if _subiendo:
		pass
	elif gira == "" and (_de_lado or _frenando):
		con.append("arriba")
	elif _frenando and morro.dot(arriba) > 0.5:
		con.append("arriba")  # con prisa, se endereza mientras frena
	if _de_lado and not _subiendo:
		# el mismo texto todo el rato; qué tocar en cada momento lo dice el mando
		_di(toca, Idioma.t("La luna ya te atrae. Gira hasta llevar la cola\npor delante y empuja: así el motor te frena"), con)
	elif gira != "":
		_di(toca, Idioma.t("Ponla de pie con %s"), con)
	elif not con.is_empty():
		_di(toca, Idioma.t("Frena: mantén %s"), con)
	elif final and not _subiendo:
		_di(toca, Idioma.t("Despacio y de pie: deja que las patas toquen el suelo"))
	else:
		_di(toca, Idioma.t("Así, muy bien. Ahora suelta el motor y déjate caer"))

## El mando que hay que tocar para mirar hacia ahí, o nada si ya se mira.
func _girar_hacia(f: FisicaCohete, hacia: Vector2, desvio := DESVIO) -> String:
	_medir_reflejos(f)
	# cuenta con lo que aún girará hasta que suelte el mando
	var falta := wrapf(hacia.angle() + PI / 2.0 - f.angulo - f.omega * _reflejos, -PI, PI)
	if absf(falta) > desvio:
		_girando = true
	elif absf(falta) < minf(ENDEREZADA, desvio * 0.5):
		if _girando and absf(f.omega) > 0.8:
			_dicho = f.t
			_iba = absf(f.omega)
		_girando = false
	return "" if not _girando else ("der" if falta > 0.0 else "izq")

## Cada cual suelta el mando a su ritmo: se mira cuánto sigue girando desde que
## se le dice que ya está, y la vez siguiente se le dice con esa ventaja.
func _medir_reflejos(f: FisicaCohete) -> void:
	if _dicho < 0.0:
		return
	var va := f.t - _dicho
	if absf(f.omega) < _iba * 0.6 or va > 0.8:
		_reflejos = lerpf(_reflejos, clampf(va, 0.08, 0.7), 0.5)
		_dicho = -1.0

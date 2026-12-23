class_name Pasajero
extends Node2D
## Quien viaja a bordo: al encontrar algunas de las cosas raras (Hallazgo) se
## cuela alguien, que se asoma por la ventanilla y baja a mirar cuando la nave
## se posa. Es solo compañía. Se elige en el hangar.
##
## Opina con gestos de lo que va pasando (sentir): el gato se esconde si se va
## deprisa, el ratón tiembla con los avisos, el robot saluda a los satélites, la
## medusa brilla en lo oscuro, y todos miran a donde se va y se duermen si el
## viaje es tranquilo.

## de = con qué hallazgo viene. El primero es ir sin nadie.
const LISTA: Array[Dictionary] = [
	{"clave": "", "nombre": "NADIE", "de": ""},
	{"clave": "gato", "nombre": "UN GATO", "de": "puerta"},
	{"clave": "raton", "nombre": "UN RATÓN", "de": "tetera"},
	{"clave": "medusa", "nombre": "UNA MEDUSA", "de": "medusas"},
	{"clave": "robot", "nombre": "UN ROBOT", "de": "sonda"},
]
const FUERA := 0.9       # segundos que tarda en asomarse o esconderse

static var abajo := false    # está fuera, mirando; en cuanto se despega, vuelve

const DEPRISA := 330.0   # m/s
const SUENO := 16.0      # s sin que pase nada
const SALUDA := 1300.0   # m a un satélite

static var gesto := ""      # "" | esconde | tiembla | saluda | brilla | duerme
static var contento := false  # el aterrizaje ha sido perfecto
static var _hacia := Vector2.ZERO  # adónde mira, vista desde la nave
static var _calma := 0.0    # s que lleva sin pasar nada
static var _peligro := false
static var _toca := 0

var _t := 0.0
var _sale := 0.0
var _mira := Vector2.ZERO

static func hay(cual: int) -> bool:
	return cual == 0 or Records.hallazgo(LISTA[cual]["de"])

static func alguno() -> bool:
	return range(1, LISTA.size()).any(hay)

## El que viene con un hallazgo, o 0.
static func de(hallazgo: String) -> int:
	for i in range(1, LISTA.size()):
		if LISTA[i]["de"] == hallazgo:
			return i
	return 0

## El siguiente de los que ya se tienen.
static func siguiente(cual: int) -> int:
	for i in LISTA.size():
		cual = (cual + 1) % LISTA.size()
		if hay(cual):
			break
	return cual

## Fuera de un vuelo no hay nada que opinar.
static func calma() -> void:
	gesto = ""
	contento = false
	_hacia = Vector2.ZERO
	_calma = 0.0
	_peligro = false

## Lo que le parece este momento del vuelo.
static func sentir(f: FisicaCohete, dt: float) -> void:
	var clave: String = LISTA[Ajustes.pasajero]["clave"]
	_toca += 1
	if _toca % 8 == 0:
		_peligro = not f.en_plataforma and (f.freno() > 0.55 or f.amenaza() != null)
	_hacia = (f.destino().centro(f.t) - f.pos).rotated(-f.angulo).normalized()
	var pasa := f.quemando or f.en_plataforma or _peligro or f.altura() < 1200.0
	_calma = 0.0 if pasa else _calma + dt
	gesto = ""
	match clave:
		"gato":
			if _peligro or (f.vel_rel().length() > DEPRISA and not f.en_plataforma):
				gesto = "esconde"
		"raton":
			if _peligro:
				gesto = "tiembla"
		"robot":
			var cerca := SALUDA
			for o in Nivel.obstaculos:
				var d := o.centro(f.t).distance_to(f.pos)
				if o.tipo == Cuerpo.SATELITE and d < cerca:
					cerca = d
					gesto = "saluda"
					_hacia = (o.centro(f.t) - f.pos).rotated(-f.angulo).normalized()
			if Nivel.hallazgo != null and Nivel.hallazgo.clave == "sonda" and Nivel.hallazgo.centro(f.t).distance_to(f.pos) < cerca:
				gesto = "saluda"
		"medusa":
			if not f.quemando and f.altura() > 4000.0 or Nivel.de_noche():
				gesto = "brilla"
	if gesto in ["", "brilla"] and _calma > SUENO:
		gesto = "duerme"

func _process(dt: float) -> void:
	if Ajustes.pasajero == 0:
		visible = false
		return
	visible = true
	_t += dt
	# se asoma un buen rato y se esconde un momento
	var fuera := (fposmod(_t, 13.0) < 11.0 or gesto != "") and not abajo and gesto != "esconde"
	_sale = move_toward(_sale, 1.0 if fuera else 0.0, dt / (FUERA if gesto != "esconde" else 0.35))
	var mira := Vector2.from_angle(_t * 0.7 + 2.0 * sin(_t * 0.37)) * 0.16
	if _hacia != Vector2.ZERO and (gesto == "saluda" or fposmod(_t, 9.0) < 5.5):
		mira = _hacia * 0.20
	_mira = _mira.lerp(mira, 1.0 - exp(-dt * 3.0))
	queue_redraw()

func _draw() -> void:
	var ojo: Vector3 = Naves.LISTA[Ajustes.nave]["ojo"]
	var k := ease(_sale, 0.4)
	if k > 0.05:
		cabeza(self, LISTA[Ajustes.pasajero]["clave"], Vector2(ojo.x, ojo.y + ojo.z * (0.25 + 0.6 * (1.0 - k))), ojo.z * 0.86 * k, _t, _mira, gesto)

## Solo la cabeza, de radio `r`. Cierra los ojos de vez en cuando.
static func cabeza(l: CanvasItem, clave: String, p: Vector2, r: float, t: float, mira := Vector2.ZERO, hace := "") -> void:
	var pelo := Color("#a86423")
	var claro := Color("#ffe0aa")
	var osc := Color("#1f1005")
	var abre := 0.12 if fposmod(t, 3.7) < 0.13 or hace == "duerme" else 1.0
	match hace:
		"tiembla":
			if not Ajustes.calma:
				p += Vector2(sin(t * 53.0), sin(t * 67.0)) * r * 0.10
		"brilla":
			for i in 3:
				l.draw_circle(p, r * (1.5 + 0.5 * i + 0.25 * sin(t * 2.2)), Color("#fff0d2", 0.10), true, -1.0, true)
		"saluda":
			var codo := p + Vector2(1.25, -0.10) * r
			l.draw_polyline(PackedVector2Array([p + Vector2(0.8, 0.45) * r, codo, codo + Vector2(0.45 * sin(t * 8.0), -0.95) * r]), claro, r * 0.26, true)
		"duerme":
			for i in 2:
				var k := fposmod(t * 0.35 + i * 0.5, 1.0)
				var z := p + Vector2(1.1 + 1.3 * k, -0.9 - 2.2 * k) * r
				var s := r * (0.30 + 0.30 * k)
				l.draw_polyline(PackedVector2Array([z + Vector2(-s, -s), z + Vector2(s, -s), z + Vector2(-s, s), z + Vector2(s, s)]),
					Color("#fff0d2", 0.9 * sin(k * PI)), r * 0.16, true)
	match clave:
		"gato":
			for s: float in [-1.0, 1.0]:
				l.draw_colored_polygon(PackedVector2Array([p + Vector2(s * 0.95, -0.25) * r, p + Vector2(s * 0.88, -1.30) * r, p + Vector2(s * 0.18, -0.70) * r]), pelo)
			l.draw_circle(p, r * 0.92, pelo, true, -1.0, true)
		"raton":
			for s: float in [-1.0, 1.0]:
				l.draw_circle(p + Vector2(s * 0.80, -0.75) * r, r * 0.55, pelo, true, -1.0, true)
				l.draw_circle(p + Vector2(s * 0.80, -0.75) * r, r * 0.32, claro, true, -1.0, true)
			l.draw_circle(p, r * 0.80, pelo, true, -1.0, true)
		"medusa":
			for i in 4:
				var x := (i - 1.5) * 0.42
				l.draw_polyline(PackedVector2Array([p + Vector2(x, 0.2) * r, p + Vector2(x + 0.14 * sin(t * 3.0 + i), 0.75) * r, p + Vector2(x - 0.12 * sin(t * 3.0 + i), 1.2) * r]), claro, r * 0.14, true)
			l.draw_circle(p + Vector2(0, -0.1) * r, r * 0.92, Color("#eeb055"), true, -1.0, true)
		"robot":
			l.draw_line(p + Vector2(0, -0.7) * r, p + Vector2(0, -1.35) * r, claro, r * 0.14, true)
			l.draw_circle(p + Vector2(0, -1.40) * r, r * 0.20, Color("#fff7e2", 0.45 + 0.55 * absf(sin(t * 2.0))), true, -1.0, true)
			l.draw_rect(Rect2(p - Vector2(0.95, 0.75) * r, Vector2(1.9, 1.5) * r), Color("#b09a78"))
			l.draw_rect(Rect2(p - Vector2(0.72, 0.42) * r, Vector2(1.44, 0.84) * r), osc)
	for s: float in [-1.0, 1.0]:
		var o := p + (Vector2(s * 0.38, -0.08) + mira) * r
		if clave == "robot":
			l.draw_rect(Rect2(o - Vector2(0.17, 0.22 * abre) * r, Vector2(0.34, 0.44 * abre) * r), Color("#fff7e2"))
		else:
			l.draw_set_transform_matrix(_aqui(l) * Transform2D(0.0, Vector2(1.0, abre), 0.0, o))
			l.draw_circle(Vector2.ZERO, r * 0.27, Color("#fff7e2"), true, -1.0, true)
			l.draw_circle(mira * r * 0.6, r * 0.14, osc, true, -1.0, true)
			l.draw_set_transform_matrix(_aqui(l))
	if clave == "gato" or clave == "raton":
		l.draw_circle(p + Vector2(0, 0.28) * r, r * 0.13, osc, true, -1.0, true)

static var _base := Transform2D.IDENTITY

static func _aqui(_l: CanvasItem) -> Transform2D:
	return _base

## En el suelo, con cuerpo y dando saltitos. `t` = la postura del lápiz.
static func entero(l: CanvasItem, clave: String, t: Transform2D, reloj: float) -> void:
	_base = t
	l.draw_set_transform_matrix(t)
	var pelo := Color("#a86423") if clave != "robot" else Color("#b09a78")
	var bota := absf(sin(reloj * 5.0)) * 3.0 * (1.0 if fposmod(reloj, 4.0) < 1.9 else 0.0)
	if contento:  # sin parar, y más alto
		bota = absf(sin(reloj * 5.0)) * 8.0
	if clave == "medusa":
		cabeza(l, clave, Vector2(0, -13.0 - (6.0 if contento else 2.5) * sin(reloj * (3.2 if contento else 1.6))), 4.4, reloj)
	else:
		var p := Vector2(0, -bota)
		if clave != "robot":  # la cola
			l.draw_polyline(PackedVector2Array([p + Vector2(-2.5, -2), p + Vector2(-6.5, -3), p + Vector2(-7.5, -7.0 - 1.5 * sin(reloj * 4.0))]), pelo, 1.3 if clave == "gato" else 0.7, true)
		l.draw_line(p + Vector2(0, -2.4), p + Vector2(0, -5.0), pelo, 5.6, true)
		for s: float in [-1.0, 1.0]:
			l.draw_line(p + Vector2(s * 1.8, -1.5), p + Vector2(s * 1.8, 0), pelo, 1.8, true)
		cabeza(l, clave, p + Vector2(0.6, -8.4), 3.9, reloj)
	_base = Transform2D.IDENTITY
	l.draw_set_transform(Vector2.ZERO)

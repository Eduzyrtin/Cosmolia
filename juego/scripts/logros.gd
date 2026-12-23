class_name Logros
extends RefCounted
## Retos sueltos, que se consiguen una vez y se quedan (Records). No abren nada:
## son para presumir. Hay uno de estos por vuelo, que va mirando; mision.gd lo
## llama en cada fotograma y al acabar, y cuenta los nuevos. Los iconos los
## dibuja medalla.gd.

const PLUMA := 5.0       # m/s
const PRISA := 75.0      # s
const PELOS := 15.0      # m entre cascos
const GOTAS := 0.03      # parte del depósito
const CAZADAS := 6
const DIAS := 3
const MUNDOS := 4

const LISTA: Array[Dictionary] = [
	{"clave": "luna", "nombre": "UN PEQUEÑO PASO", "texto": "pósate en la Luna"},
	{"clave": "pluma", "nombre": "PLUMA", "texto": "pósate a menos de 5 m/s"},
	{"clave": "libro", "nombre": "DE LIBRO", "texto": "gana las tres estrellas en un vuelo"},
	{"clave": "diana", "nombre": "DIANA", "texto": "pósate en una zona ×5"},
	{"clave": "ojo", "nombre": "A OJO", "texto": "pósate sin ninguna pista"},
	{"clave": "vuelta", "nombre": "IDA Y VUELTA", "texto": "vuelve a casa sin haber repostado"},
	{"clave": "ahorro", "nombre": "AHORRADOR", "texto": "pósate con medio depósito o más"},
	{"clave": "gotas", "nombre": "LAS ÚLTIMAS GOTAS", "texto": "pósate con menos de un 3 % de combustible"},
	{"clave": "prisa", "nombre": "CON PRISA", "texto": "pósate antes de 75 segundos"},
	{"clave": "orbita", "nombre": "DANDO VUELTAS", "texto": "ponte en órbita alrededor de un mundo"},
	{"clave": "pozo", "nombre": "FUERA DEL POZO", "texto": "escapa de un agujero negro"},
	{"clave": "pelos", "nombre": "POR LOS PELOS", "texto": "pasa a menos de 15 m de una roca o un satélite"},
	{"clave": "lunas", "nombre": "DE LUNA EN LUNA", "texto": "pisa tres lunas de paso en un mismo vuelo"},
	{"clave": "ciegas", "nombre": "A CIEGAS", "texto": "llega después de una tormenta solar"},
	{"clave": "caza", "nombre": "CAZAESTRELLAS", "texto": "caza seis estrellas en un vuelo"},
	{"clave": "clases", "nombre": "PARA TODO", "texto": "cumple una misión de cada clase"},
	{"clave": "atlas", "nombre": "CARTÓGRAFO", "texto": "pósate en todos los mundos del mapa"},
	{"clave": "naves", "nombre": "PILOTO DE PRUEBAS", "texto": "llega con las cinco naves"},
	{"clave": "racha", "nombre": "CONSTANCIA", "texto": "cumple el reto del día tres días seguidos"},
	{"clave": "viaje", "nombre": "TROTAMUNDOS", "texto": "llega al cuarto mundo del viaje largo"},
]

var _en_pozo := false
var _orbitando := 0.0
var _rozo := -1.0      # cuándo pasó rozando algo
var _t := 0.0

static func cuantos() -> int:
	var n := 0
	for l in LISTA:
		n += int(Records.logro(l["clave"]))
	return n

static func nombre(clave: String) -> String:
	for l in LISTA:
		if l["clave"] == clave:
			return Idioma.t(l["nombre"])
	return ""

## Los que se consiguen volando. Devuelve los nuevos.
func mirar(f: FisicaCohete) -> PackedStringArray:
	var si := {}
	var dt := maxf(f.t - _t, 0.0)
	_t = f.t
	if f.fin != "" and f.fin != "aterrizado":
		return PackedStringArray()
	var a := f.astro()
	if _en_pozo and not a.agujero:
		si["pozo"] = true
	# rozar el borde de su campo no es haber caído
	_en_pozo = a.agujero and (_en_pozo or f.desde().length() < a.campo * 0.45)
	_orbitando = _orbitando + dt if f.en_orbita_lunar() and not f.quemando else 0.0
	if _orbitando > Encargo.T_ORBITA:
		si["orbita"] = true
	if _rozo < 0.0 and _roza(f):
		_rozo = f.t
	if _rozo >= 0.0 and f.t > _rozo + 1.5:
		si["pelos"] = true
	if f.visitadas.size() >= 3:
		si["lunas"] = true
	if f.clima != null and f.clima.cazadas >= CAZADAS:
		si["caza"] = true
	return _nuevos(si)

func _roza(f: FisicaCohete) -> bool:
	for o in Nivel.obstaculos:
		if o.centro(f.t).distance_to(f.pos) < o.radio + FisicaCohete.ANCHO_CASCO + PELOS:
			return true
	return false

## Los que se cuentan al acabar, con los récords ya apuntados. `ayuda` = la
## mayor que se ha tenido (Ajustes.pistas).
func al_llegar(f: FisicaCohete, ayuda: int) -> PackedStringArray:
	var si := {}
	var queda := f.combustible / FisicaCohete.M_COMB_INI
	if f.vuelta:
		si["vuelta"] = f.repostajes == 0
	else:
		si["luna"] = Nivel.n == 0
		si["pluma"] = f.golpe < PLUMA
		si["libro"] = f.nota == 3
		si["diana"] = f.premio >= 5
		si["ojo"] = ayuda == Ajustes.NINGUNA
		si["ahorro"] = queda >= 0.5
		si["gotas"] = queda < GOTAS
		si["prisa"] = f.t < PRISA and Viaje.etapa == 0
		si["ciegas"] = f.clima != null and f.clima.pasada
		si["naves"] = Records.apuntar_nave(Naves.LISTA[Ajustes.nave]["nombre"]) >= Naves.LISTA.size()
		si["atlas"] = Progreso.mapa_entero()
		si["viaje"] = Viaje.activo and Viaje.mundos >= MUNDOS
	si["clases"] = Records.clases_de_encargo() >= Encargo.NOMBRES.size() - 1
	si["racha"] = Reto.racha() >= DIAS
	return _nuevos(si)

func _nuevos(si: Dictionary) -> PackedStringArray:
	var lista := PackedStringArray()
	for clave: String in si:
		if si[clave] and not Records.logro(clave):
			Records.apuntar_logro(clave)
			lista.append(clave)
	return lista

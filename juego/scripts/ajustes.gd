class_name Ajustes
extends RefCounted
## Lo que se elige una vez y se recuerda. Los récords van aparte (records.gd).

const MANOS: Array[String] = ["A DOS MANOS", "CON LA DERECHA", "CON LA IZQUIERDA"]
static var fichero := "user://ajustes.cfg"  # las pruebas usan otro

const NINGUNA := 0   # ni línea ni avisos: solo los números
const JUSTAS := 1    # la línea enseña los próximos segundos
const TODAS := 2     # la línea entera, hasta donde caerá

const PISTAS: Array[String] = ["NINGUNA", "JUSTAS", "TODAS"]
const PISTAS_TEXTO: Array[String] = ["sin línea ni avisos  ·  puntos ×2",
	"la línea solo enseña lo próximo  ·  puntos ×1,5", "la línea llega hasta el final"]
const PISTAS_BONO: Array[float] = [2.0, 1.5, 1.0]

static var sonido := true
static var musica := true
static var vibracion := true
static var facil := false
static var paseo := false    # volar sin combustible que se acabe ni puntos
static var pistas := JUSTAS
static var fantasma := false # volar al lado del mejor vuelo, en su mismo sitio
static var abierto := false  # todo abierto, sin ganarlo con estrellas
static var idioma := ""      # clave de Idioma.LISTA; vacío = el del aparato
static var aprendido := false  # ya sabe volar: no se le ofrece el tutorial
static var estilo := 0       # índice de Estilos.LISTA
static var nave := 0         # y de Naves.LISTA, Naves.LLAMAS y Naves.ESTELAS
static var llama := 0
static var estela := 0
static var pasajero := 0     # Pasajero.LISTA
static var noche := false    # los mundos, de noche: se gana con el final
static var grande := false   # textos más grandes
static var calma := false    # ni destellos ni temblores
static var daltonismo := false  # el peligro, en un color que no se confunda
static var mano := 0         # los mandos táctiles: a dos manos, o con una
static var bandera := 0      # Banderas.DIBUJOS
static var tela := 0         # Banderas.COLORES
static var planeta := false  # se sale del suyo, y no de la Tierra, para ir a la Luna
static var mio := {"nombre": 0, "flora": 0, "color": 0, "cielo": 0, "vuela": 0}  # y cómo es (Paisaje)

static var _puesto := {}     # lo último del hangar que sí estaba abierto
static var _suyo := {}       # lo que tenía el jugador mientras un reto manda otra cosa

## Impone la dificultad y, si se dice, las pistas, sin cambiar lo guardado.
static func prestar(es_facil: bool, que_pistas := -1) -> void:
	devolver()
	_suyo = {"facil": facil}
	facil = es_facil
	if que_pistas >= 0:
		_suyo["pistas"] = pistas
		pistas = que_pistas
	aplicar()

static func devolver() -> void:
	facil = _suyo.get("facil", facil)
	pistas = _suyo.get("pistas", pistas)
	_suyo = {}
	aplicar()

static func cargar() -> void:
	var c := ConfigFile.new()
	if c.load(fichero) == OK:
		sonido = bool(c.get_value("ajustes", "sonido", true))
		musica = bool(c.get_value("ajustes", "musica", true))
		vibracion = bool(c.get_value("ajustes", "vibracion", true))
		facil = bool(c.get_value("ajustes", "facil", false))
		paseo = bool(c.get_value("ajustes", "paseo", false))
		pistas = clampi(int(c.get_value("ajustes", "pistas", JUSTAS)), 0, PISTAS.size() - 1)
		fantasma = bool(c.get_value("ajustes", "fantasma", false))
		abierto = bool(c.get_value("ajustes", "abierto", false))
		idioma = str(c.get_value("ajustes", "idioma", ""))
		if Idioma.nombre(idioma) == "":
			idioma = ""
		aprendido = bool(c.get_value("ajustes", "aprendido", false))
		estilo = clampi(int(c.get_value("ajustes", "estilo", 0)), 0, Estilos.LISTA.size() - 1)
		nave = clampi(int(c.get_value("ajustes", "nave", 0)), 0, Naves.LISTA.size() - 1)
		llama = clampi(int(c.get_value("ajustes", "llama", 0)), 0, Naves.LLAMAS.size() - 1)
		estela = clampi(int(c.get_value("ajustes", "estela", 0)), 0, Naves.ESTELAS.size() - 1)
		bandera = clampi(int(c.get_value("ajustes", "bandera", 0)), 0, Banderas.DIBUJOS.size() - 1)
		pasajero = clampi(int(c.get_value("ajustes", "pasajero", 0)), 0, Pasajero.LISTA.size() - 1)
		noche = bool(c.get_value("ajustes", "noche", false))
		grande = bool(c.get_value("ajustes", "grande", false))
		calma = bool(c.get_value("ajustes", "calma", false))
		daltonismo = bool(c.get_value("ajustes", "daltonismo", false))
		mano = clampi(int(c.get_value("ajustes", "mano", 0)), 0, MANOS.size() - 1)
		tela = clampi(int(c.get_value("ajustes", "tela", 0)), 0, Banderas.COLORES.size() - 1)
		planeta = bool(c.get_value("ajustes", "planeta", false))
		for que: String in mio:
			mio[que] = clampi(int(c.get_value("planeta", que, 0)), 0, Paisaje.cuantos(que) - 1)
	aplicar()
	Idioma.aplicar()
	_puesto = {}
	quitar_cerrados()

## En el hangar se puede probar todo, pero lo que aún no se ha ganado no se
## queda puesto: vuelve lo último que sí se tenía.
static func quitar_cerrados() -> void:
	estilo = _ganado("estilo", estilo)
	nave = _ganado("nave", nave)
	llama = _ganado("llama", llama)
	estela = _ganado("estela", estela)
	aplicar()

static func _ganado(que: String, cual: int) -> int:
	if Progreso.abierto(que, cual):
		_puesto[que] = cual
	return _puesto.get(que, 0)

## En el reto del día, en las prácticas y volando dos, todas las naves vuelan como la clásica.
static func aplicar() -> void:
	FisicaCohete.equipar({} if Tutorial.activo or Pareja.activo or not Reto.actual.is_empty() else Naves.LISTA[nave])
	FisicaCohete.dificultad(facil or (Pareja.activo and paseo), facil or Tutorial.activo or (Pareja.activo and paseo))
	FisicaCohete.pasear(paseando())

## Solo en los viajes sueltos: ni el reto, ni el viaje largo, ni las prácticas.
static func paseando() -> bool:
	return paseo and Reto.actual.is_empty() and Postal.actual.is_empty() and not Viaje.activo and not Tutorial.activo and not Pareja.activo

## La siguiente dificultad: normal, fácil, paseo.
static func otra_dificultad() -> void:
	var toca := 0 if paseo else (2 if facil else 1)
	facil = toca == 1
	paseo = toca == 2

static func dificultad() -> String:
	return Idioma.t("PASEO") if paseo else (Idioma.t("FÁCIL") if facil else Idioma.t("NORMAL"))

static func guardar() -> void:
	aplicar()
	var c := ConfigFile.new()
	c.set_value("ajustes", "sonido", sonido)
	c.set_value("ajustes", "musica", musica)
	c.set_value("ajustes", "vibracion", vibracion)
	c.set_value("ajustes", "facil", _suyo.get("facil", facil))
	c.set_value("ajustes", "paseo", paseo)
	c.set_value("ajustes", "bandera", bandera)
	c.set_value("ajustes", "tela", tela)
	c.set_value("ajustes", "pasajero", pasajero)
	c.set_value("ajustes", "planeta", planeta)
	for que: String in mio:
		c.set_value("planeta", que, mio[que])
	c.set_value("ajustes", "noche", noche)
	c.set_value("ajustes", "grande", grande)
	c.set_value("ajustes", "calma", calma)
	c.set_value("ajustes", "daltonismo", daltonismo)
	c.set_value("ajustes", "mano", mano)
	c.set_value("ajustes", "pistas", _suyo.get("pistas", pistas))
	c.set_value("ajustes", "fantasma", fantasma)
	c.set_value("ajustes", "abierto", abierto)
	c.set_value("ajustes", "idioma", idioma)
	c.set_value("ajustes", "aprendido", aprendido)
	c.set_value("ajustes", "estilo", _ganado("estilo", estilo))
	c.set_value("ajustes", "nave", _ganado("nave", nave))
	c.set_value("ajustes", "llama", _ganado("llama", llama))
	c.set_value("ajustes", "estela", _ganado("estela", estela))
	c.save(fichero)

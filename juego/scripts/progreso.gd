class_name Progreso
extends RefCounted
## Lo que se va abriendo con estrellas: hasta tres por destino, una por cada
## misión cumplida y otra por cada reto del día. Se cuentan a partir de los
## récords, así que no hay nada más que guardar.

const PREMIOS: Array[Array] = [  # [estrellas, qué, cuál]
	[2, "destino", 2], [3, "nave", 1], [4, "destino", 3], [5, "llama", 1], [6, "estela", 1],
	[7, "destino", 4], [8, "estilo", 2], [10, "destino", 5], [11, "nave", 2], [12, "estilo", 3],
	[13, "destino", 6], [14, "estela", 2], [15, "estilo", 4], [17, "destino", 7], [18, "nave", 3],
	[19, "estilo", 5], [20, "llama", 2], [21, "destino", 8], [22, "estilo", 6], [24, "destino", 9],
	[26, "estela", 3], [27, "destino", 11], [28, "nave", 4], [30, "estilo", 7],
]

## Con cuántas llegadas aparece cada cosa del menú: de una en una, para que la
## primera vez solo haya que volar.
const SALE := {"HANGAR": 1, "CUADERNO": 1, "RETO DEL DÍA": 2, "VIAJE LARGO": 3, "DOS NAVES": 3, "CONTEMPLAR": 1, "MISIÓN": 1}

static func se_ve(que: String) -> bool:
	if Ajustes.abierto:
		return true
	if que == "LOGROS":
		return Logros.cuantos() > 0
	if que == "TU PLANETA":  # con algo que elegir además de lo de la Tierra
		return Records.llegadas() >= 1 and Nivel.LISTA.slice(1).any(func(d: Dictionary) -> bool: return Records.estrellas(d["nombre"]) > 0)
	return Records.llegadas() >= SALE.get(que, 0)

## ¿Está ahí y aún no se ha mirado? Lo que ya tenía quien jugaba de antes no.
static func es_nuevo(que: String) -> bool:
	if Ajustes.abierto or not (que in SALE or que in ["LOGROS", "TU PLANETA"]) or not se_ve(que):
		return false  # y lo que estuvo siempre, como AJUSTES, tampoco es nuevo
	if que == "CUADERNO" and Historias.todas() > Records.leidas():
		return true
	if Records.visto(que):
		return false
	return Records.llegadas() < Records.VETERANO or que in ["CONTEMPLAR", "TU PLANETA"]

## Lo que aparece en el menú justo con esta llegada.
static func aparece(llegadas: int) -> String:
	if Ajustes.abierto:
		return ""
	for que: String in ["HANGAR", "RETO DEL DÍA", "VIAJE LARGO"]:
		if SALE[que] == llegadas:
			return que
	return ""

static func estrellas() -> int:
	var n := Records.retos_hechos()
	for d in Nivel.LISTA:
		n += Records.estrellas(d["nombre"])
		for e: String in d["encargos"]:
			n += int(Records.encargo_hecho(d["nombre"], e))
	return n

## Las que hacen falta; 0 si está abierto desde el principio.
static func pide(que: String, cual: int) -> int:
	for p in PREMIOS:
		if p[1] == que and p[2] == cual:
			return p[0]
	return 0

## Si ya se ha estado en todos los del mapa.
static func mapa_entero() -> bool:
	return Nivel.del_mapa().all(func(i: int) -> bool: return Records.estrellas(Nivel.LISTA[i]["nombre"]) > 0)

## El mundo secreto: cuando ya se ha estado en los demás, o en él, si el mapa ha
## crecido después.
static func final_abierto() -> bool:
	return Ajustes.abierto or Records.estrellas(Nivel.LISTA[Nivel.SECRETO]["nombre"]) > 0 or mapa_entero()

## La segunda vuelta, de noche: después del final.
static func noche_abierta() -> bool:
	return Ajustes.abierto or Records.estrellas(Nivel.LISTA[Nivel.SECRETO]["nombre"]) > 0

static func abierto(que: String, cual: int) -> bool:
	if que == "destino" and cual == Nivel.SECRETO:
		return final_abierto()
	var hacen := pide(que, cual)
	return hacen == 0 or Ajustes.abierto or estrellas() >= hacen

static func nombre(p: Array) -> String:
	match p[1]:
		"destino": return Nivel.nombre(p[2])
		"nave": return Idioma.t("nave %s") % Idioma.t(Naves.LISTA[p[2]]["nombre"])
		"llama": return Idioma.t("llama %s") % Idioma.t(Naves.LLAMAS[p[2]])
		"estela": return Idioma.t("estela %s") % Idioma.t(Naves.ESTELAS[p[2]])
	return Idioma.t("color %s") % Idioma.t(Estilos.LISTA[p[2]]["nombre"])

## Lo que se ha abierto al pasar de unas estrellas a otras.
static func nuevos(antes: int, ahora: int) -> PackedStringArray:
	var lista := PackedStringArray()
	if not Ajustes.abierto:
		for p in PREMIOS:
			if p[0] > antes and p[0] <= ahora:
				lista.append(nombre(p))
	return lista

static func siguiente() -> String:
	var hay := estrellas()
	for p in PREMIOS:
		if p[0] > hay and not Ajustes.abierto:
			return Idioma.t("%s con %d") % [nombre(p), p[0]]
	return ""

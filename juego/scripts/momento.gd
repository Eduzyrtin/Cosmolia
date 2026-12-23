class_name Momento
extends RefCounted
## La hora y la estación de verdad, que son las que se ven al salir de la
## Tierra. Solo cambian el dibujo. La estación sale del mes y del país del
## aparato: en el hemisferio sur, al revés. No se pregunta nada a nadie.

enum {INVIERNO, PRIMAVERA, VERANO, OTONO}

const SUR: Array[String] = ["AR", "CL", "UY", "PY", "BO", "PE", "BR", "AU", "NZ", "ZA", "MZ", "AO", "NA", "BW", "ZW", "MG"]
## A qué hora sale y se pone el sol en cada estación.
const SOL: Array[Vector2] = [Vector2(8.2, 18.2), Vector2(7.2, 20.6), Vector2(6.9, 21.6), Vector2(8.0, 19.2)]

static var fijo := {}    # las pruebas y las capturas ponen aquí {hora, estacion, fecha}

static func hora() -> float:
	if fijo.has("hora"):
		return fijo["hora"]
	var t := Time.get_time_dict_from_system()
	return t["hour"] + t["minute"] / 60.0

## El mes y el día, como 1225.
static func fecha() -> int:
	if fijo.has("fecha"):
		return fijo["fecha"]
	var d := Time.get_date_dict_from_system()
	return d["month"] * 100 + d["day"]

static func estacion() -> int:
	if fijo.has("estacion"):
		return fijo["estacion"]
	var d := Time.get_date_dict_from_system()
	return estacion_de(d["month"], d["day"], OS.get_locale().get_slice("_", 1).left(2) in SUR)

static func estacion_de(mes: int, dia: int, sur := false) -> int:
	var n := (mes * 100 + dia)
	var e := INVIERNO
	if n >= 321 and n < 621:
		e = PRIMAVERA
	elif n >= 621 and n < 923:
		e = VERANO
	elif n >= 923 and n < 1221:
		e = OTONO
	return (e + 2) % 4 if sur else e

## Lo de día que es, de 0 (noche) a 1.
static func dia() -> float:
	var s := SOL[estacion()]
	var h := hora()
	return smoothstep(s.x - 0.5, s.x + 1.2, h) * (1.0 - smoothstep(s.y - 1.2, s.y + 0.5, h))

## Y lo que tiene de amanecer o de atardecer.
static func alba() -> float:
	var s := SOL[estacion()]
	return maxf(maxf(1.0 - absf(hora() - s.x) / 1.5, 1.0 - absf(hora() - s.y) / 1.5), 0.0)

## Por dónde va el sol: 0 al salir, 1 al ponerse; fuera de ahí, no está.
static func sol() -> float:
	var s := SOL[estacion()]
	return inverse_lerp(s.x, s.y, hora())

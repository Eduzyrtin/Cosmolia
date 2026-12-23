class_name Astro
extends Cuerpo
## Un astro con gravedad: la Tierra, una de las lunas del nivel o un agujero
## negro, que no tiene suelo.

var nombre := ""
var g := 0.0             # gravedad en su superficie (m/s²)
var campo := INF         # hasta dónde manda, desde su centro (m)
var borde := 400.0       # grosor del relevo con la Tierra
var radio_lejos := 18.0  # radio con que se dibuja desde lejos (px)
var fondo := 1.0         # lo lejos que se ve: 1 = junto al borde de la pantalla
var tono := Color.WHITE  # color de su suelo
var agujero := false     # se traga lo que lo toca
var cola := false        # es un cometa
var caracter := ""       # lo que tiene de suyo (Caracter)
var sopla := 1.0         # hacia dónde va su viento, si lo hay
var geiseres := PackedFloat32Array()  # dónde están (rad)
var anillo := Vector2.ZERO  # alturas (m) entre las que tiene un anillo de rocas
## Cráteres del dibujo: (x, y, radio) en unidades del radio.
var crateres := PackedVector3Array()
## Zonas de aterrizaje con premio: (dirección en rad desde su centro,
## anchura en metros, multiplicador).
var zonas := PackedVector3Array()

## Cómo se llama en pantalla: solo la Luna y la Tierra cambian de un idioma a otro.
func titulo() -> String:
	return Idioma.t(nombre) if nombre in ["LUNA", "TIERRA"] else nombre

## Todo lo que no es la Tierra, agujero negro incluido.
func es_luna() -> bool:
	return dist > 0.0

func mu() -> float:
	return g * radio

## Parte de la gravedad que pone este astro a esa distancia de su centro.
func peso(d: float) -> float:
	return clampf((campo - d) / borde, 0.0, 1.0)

## Zona que hay bajo un punto (`desde` = su vector desde el centro): índice, o -1.
func zona_en(desde: Vector2) -> int:
	for i in zonas.size():
		if absf(angle_difference(desde.angle(), zonas[i].x)) * radio <= zonas[i].y * 0.5:
			return i
	return -1

func premio(desde: Vector2) -> int:
	var i := zona_en(desde)
	return 1 if i < 0 else int(zonas[i].z)

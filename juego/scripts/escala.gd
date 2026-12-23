class_name Escala
extends RefCounted
## Cómo se ven los astros desde la nave. La física separa la Tierra (3840 m
## de radio) y la Luna 20 km: a tamaño real nunca se verían redondas ni
## cabrían en pantalla. Aquí se decide el tamaño y el sitio DIBUJADOS.
##
##   - Cerca (altura <= CERCA) todo va 1:1: el círculo dibujado es la hitbox.
##   - Al alejarse, el disco encoge de forma continua hasta caber entero, y el
##     hueco entre la nave y la superficie deja de crecer antes de salirse de
##     la pantalla. La dirección hacia el astro es siempre la real.
##
## Unidades: píxeles «de diseño» (el lado menor de la pantalla mide 720), con
## el origen en el centro de la pantalla.

const CERCA := 140.0       # altura (1 m = 1 px) hasta la que todo es 1:1
const LEJOS := FisicaCohete.H_META  # altura a la que el disco mide su radio lejano
const R_LEJOS_TIERRA := 34.0
const R_LEJOS_LUNA := 18.0
const MARGEN := 26.0       # aire entre el disco lejano y el borde

## Radio dibujado de un astro de radio real `radio`, visto a `altura` metros
## de su superficie. Decrece siempre con la altura, sin saltos.
static func radio_visible(altura: float, radio: float, radio_lejos: float) -> float:
	if altura <= CERCA:
		return radio
	var x := log(altura / CERCA) / log(LEJOS / CERCA)
	var f := 1.35 * x * x / (x + 0.35)  # 0 en CERCA (con pendiente 0), 1 en LEJOS
	return radio * exp(log(radio_lejos / radio) * f)

## Hueco dibujado entre los pies de la nave y la superficie. Coincide con la
## altura real hasta CERCA y después se satura en `tope`, sin quiebro.
static func hueco_visible(altura: float, tope: float) -> float:
	if altura <= CERCA:
		return altura
	var resto := maxf(tope - CERCA, 1.0)
	return CERCA + resto * (1.0 - exp(-(altura - CERCA) / resto))

## De la nave (`nave`, respecto al centro de la pantalla) al borde en la
## dirección `dir`. Se usa la elipse inscrita y no el rectángulo para que no
## haya saltos al girar. Nunca menos que desde el centro: si la nave está baja
## es porque está de pie sobre un astro, y ese hueco ya lo cuenta bajada_nave().
static func hasta_borde(dir: Vector2, medio: Vector2, nave := Vector2.ZERO) -> float:
	var d := dir / medio
	var o := nave / medio
	var a := d.dot(d)
	var b := o.dot(d)
	var c := minf(o.dot(o) - 1.0, 0.0)
	return maxf(1.0 / sqrt(a), (sqrt(b * b - a * c) - b) / a)

## `fondo` < 1 acerca el astro a la nave: con dos lunas casi alineadas, para
## que la de delante no tape a la otra.
static func tope_hueco(dir: Vector2, radio_lejos: float, medio: Vector2,
		nave := Vector2.ZERO, fondo := 1.0) -> float:
	return maxf((hasta_borde(dir, medio, nave) - FisicaCohete.MITAD_NAVE
		- 2.0 * radio_lejos - MARGEN) * fondo, CERCA * 1.15)

## Centro (relativo a la nave) y radio con que se dibuja un astro, dado el
## vector real nave -> centro del astro ya girado a pantalla: (x, y, radio).
static func astro(hacia: Vector2, radio: float, radio_lejos: float, medio: Vector2,
		nave := Vector2.ZERO, fondo := 1.0) -> Vector3:
	var d := maxf(hacia.length(), 0.001)
	var dir := hacia / d
	var altura := d - radio - FisicaCohete.MITAD_NAVE
	var r := radio_visible(altura, radio, radio_lejos)
	var c := dir * (FisicaCohete.MITAD_NAVE
		+ hueco_visible(altura, tope_hueco(dir, radio_lejos, medio, nave, fondo)) + r)
	return Vector3(c.x, c.y, r)

## Cuánto baja la nave respecto al centro de la pantalla: posada, el suelo
## queda cerca del borde inferior y al despegar es la nave la que sube. Solo
## actúa si está de pie sobre el astro (con el suelo debajo en pantalla).
static func bajada_nave(hacia: Vector2, radio: float, radio_lejos: float, medio: Vector2,
		fondo := 1.0) -> float:
	var d := maxf(hacia.length(), 0.001)
	var altura := d - radio - FisicaCohete.MITAD_NAVE
	var de_pie := smoothstep(0.25, 0.95, hacia.y / d)
	if de_pie <= 0.0:
		return 0.0
	var suelo := medio.y * (0.80 if medio.x > medio.y else 0.70)
	var hueco := hueco_visible(altura, tope_hueco(hacia / d, radio_lejos, medio, Vector2.ZERO, fondo))
	return de_pie * maxf(suelo - FisicaCohete.MITAD_NAVE - hueco, 0.0) \
		* (1.0 - smoothstep(300.0, 1600.0, altura))

## Los obstáculos se ven con una lente: de cerca, a su tamaño y en su sitio;
## más allá, encogidos hacia el borde, para verlos venir desde VER metros.
## Mismo trato que astro(): centro respecto a la nave y radio, (x, y, radio).
const VER := 2600.0
static func obstaculo(hacia: Vector2, radio: float, medio: Vector2, nave := Vector2.ZERO) -> Vector3:
	var d := maxf(hacia.length(), 0.001)
	var hueco := maxf(d - radio, 0.0)
	var visto := hueco
	if hueco > CERCA:
		var resto := maxf(hasta_borde(hacia / d, medio, nave) - CERCA - 14.0, 1.0)
		var tramo := maxf(250.0, resto * 0.5)  # nunca se ve ir más deprisa que de cerca
		visto = CERCA + resto * log(1.0 + (hueco - CERCA) / tramo) / log(1.0 + (VER - CERCA) / tramo)
	var r := radio * visto / maxf(hueco, 0.001) if hueco > CERCA else radio
	var c := hacia / d * (visto + r)
	return Vector3(c.x, c.y, r)

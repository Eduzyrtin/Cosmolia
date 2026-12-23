class_name Clima
extends RefCounted
## Lo que puede pasar en un vuelo, además de lo que ya hay en cada destino:
##   - viento al despegar, que empuja de lado hasta que el aire se acaba;
##   - una tormenta solar, que apaga la línea de puntos y los avisos un rato;
##   - una lluvia de estrellas: cazarlas da puntos, pero apartan del camino.
## Sale de la semilla del sorteo, con su propia tirada para no cambiar la de
## Nivel, así que al repetir un sitio con el fantasma se repite también. Solo
## reglas, sin nodos: FisicaCohete llama a paso(), clima_dibujo.gd lo pinta y
## mision.gd lo cuenta. Ni el reto del día ni las prácticas tienen clima.

const PREMIO := 25          # puntos por estrella cazada

const H_VIENTO := 900.0     # a esta altura ya sopla la tercera parte
const T_VIENTO := 40.0      # segundos de vuelo hasta que amaina
const T_TORMENTA := 8.0     # lo que dura
const AVISO := 2.5          # segundos antes en que se anuncia
const N_ESTRELLAS := 9
const CAZA := 130.0         # m a los que la nave se lleva una estrella
const T_ESPERA := 25.0      # si la lluvia no encuentra sitio en este rato, no cae

class Estrella:
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var fase := 0.0
	var cazada := -1.0      # cuándo, o negativo

var viento := 0.0           # m/s² junto al suelo; positivo, hacia la derecha
var tormenta := INF         # cuándo empieza, en el reloj del vuelo
var lluvia := INF
var estrellas: Array[Estrella] = []
var cazadas := 0
var novedades := PackedStringArray()  # lo que hay que contar: lo vacía quien lo cuenta
var pasada := false         # ha aguantado una tormenta entera

var _anunciada := false
var _lado := 1.0
var _fase := 0.0

func _init(semilla := 0) -> void:
	if semilla == 0:
		return
	var rnd := RandomNumberGenerator.new()
	rnd.seed = hash([semilla, "clima"])
	_lado = 1.0 if rnd.randf() < 0.5 else -1.0
	_fase = rnd.randf() * TAU
	var toca := rnd.randf()
	if (toca > 0.25 and toca < 0.45) or toca > 0.90:
		viento = rnd.randf_range(2.5, 4.5) * (1.0 if rnd.randf() < 0.5 else -1.0)
	if toca >= 0.45 and toca < 0.68:
		tormenta = rnd.randf_range(14.0, 26.0)
	if toca >= 0.68:
		lluvia = rnd.randf_range(12.0, 20.0)

func hay() -> bool:
	return viento != 0.0 or is_finite(tormenta) or is_finite(lluvia)

## Empuje del viento (m/s²) en un punto y un momento. Solo junto a la Tierra.
func empuja(p: Vector2, alt: float, t: float) -> Vector2:
	if viento == 0.0 or alt > H_VIENTO * 5.0:
		return Vector2.ZERO
	var derecha := Vector2(-p.y, p.x) / maxf(p.length(), 1.0)
	return derecha * (viento * exp(-maxf(alt, 0.0) / H_VIENTO) * (1.0 - smoothstep(T_VIENTO * 0.6, T_VIENTO, t)))

## El viento junto a la nave, en km/h, para enseñarlo.
func kmh(alt: float, t: float) -> float:
	return empuja(Vector2.UP, alt, t).x * 14.0

func a_ciegas(t: float) -> bool:
	return t >= tormenta and t < tormenta + T_TORMENTA

func paso(dt: float, f: FisicaCohete) -> void:
	if f.en_plataforma or f.fin != "":
		return
	_mirar_tormenta(f)
	if f.t >= lluvia and estrellas.is_empty():
		if f.t > lluvia + T_ESPERA or f.vuelta:
			lluvia = INF
		elif _hay_sitio(f):
			_soltar(f)
	for e in estrellas:
		if e.cazada >= 0.0:
			continue
		e.pos += e.vel * dt
		if e.pos.distance_squared_to(f.pos) < CAZA * CAZA:
			e.cazada = f.t
			cazadas += 1
			novedades.append("cazada")

## No empieza si ya se está llegando: posarse a ciegas no tendría gracia.
func _mirar_tormenta(f: FisicaCohete) -> void:
	if not is_finite(tormenta) or pasada:
		return
	if not _anunciada and f.t >= tormenta - AVISO:
		if f.vuelta or f.astro() == f.destino() or f.astro().agujero:
			tormenta = INF
			return
		_anunciada = true
		novedades.append("tormenta")
	if f.t >= tormenta + T_TORMENTA:
		pasada = true
		novedades.append("despejado")

func _hay_sitio(f: FisicaCohete) -> bool:
	return f.h > 2000.0 and not f.en_campo_lunar() and f.vel.length() > 90.0 \
		and f.destino().campo + 2500.0 < f.pos.distance_to(f.destino().centro(f.t))

## Por delante de la nave, en una hilera que se va abriendo hacia un lado: las
## primeras se cazan solas y las demás hay que ir a buscarlas.
func _soltar(f: FisicaCohete) -> void:
	var p := f.pos
	var v := f.vel
	var t := f.t
	for i in N_ESTRELLAS:
		for k in (12 if i == 0 else 4):
			v += FisicaCohete.gravedad_vec(p, t) * 0.25
			p += v * 0.25
			t += 0.25
		if FisicaCohete.astro_en(p, t).es_luna():
			break
		var e := Estrella.new()
		var lado := v.normalized().orthogonal() * _lado
		# caen hacia la Tierra: que lleguen a su sitio a la vez que la nave
		e.vel = -p.normalized() * 34.0 + lado * 12.0
		e.pos = p + lado * (50.0 + 36.0 * i + 26.0 * sin(_fase + i * 1.7)) - e.vel * (t - f.t)
		e.fase = _fase + i * 2.1
		estrellas.append(e)
	novedades.append("lluvia")

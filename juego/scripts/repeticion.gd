class_name Repeticion
extends RefCounted
## Los últimos segundos de un vuelo, fotograma a fotograma, para volver a
## verlos despacio (moviola.gd).

const GUARDA := 9.0      # segundos de vuelo

class Toma:
	var t := 0.0
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var angulo := 0.0
	var sentido := 0.0       # 1 empuja, -1 empuje inverso
	var paracaidas := 0.0
	var polvo := 0.0         # fuerza del contacto, si lo hay

var tomas: Array[Toma] = []

func apuntar(f: FisicaCohete) -> void:
	if not tomas.is_empty() and f.t <= tomas[-1].t:
		return
	var x := Toma.new()
	x.t = f.t
	x.pos = f.pos
	x.vel = f.vel
	x.angulo = f.angulo
	x.sentido = 0.0 if not f.quemando else (1.0 if f.adelante else -1.0)
	x.paracaidas = f.paracaidas
	x.polvo = f.polvo
	tomas.append(x)
	while tomas[0].t < f.t - GUARDA:
		tomas.pop_front()

func hay() -> bool:
	return tomas.size() > 20

func fin() -> float:
	return tomas[-1].t

func principio(segundos: float) -> float:
	return maxf(fin() - segundos, tomas[0].t)

## El momento `t`, entre dos fotogramas.
func en(t: float) -> Toma:
	var i := tomas.size() - 1
	while i > 0 and tomas[i - 1].t >= t:
		i -= 1
	var b := tomas[i]
	var a := tomas[maxi(i - 1, 0)]
	var k := clampf(inverse_lerp(a.t, b.t, t), 0.0, 1.0) if b.t > a.t else 1.0
	var x := Toma.new()
	x.t = lerpf(a.t, b.t, k)
	x.pos = a.pos.lerp(b.pos, k)
	x.vel = a.vel.lerp(b.vel, k)
	x.angulo = lerpf(a.angulo, b.angulo, k)
	x.sentido = b.sentido
	x.paracaidas = lerpf(a.paracaidas, b.paracaidas, k)
	return x

## El contacto más fuerte entre dos momentos.
func polvo_entre(desde: float, hasta: float) -> float:
	var p := 0.0
	for x in tomas:
		if x.t > desde and x.t <= hasta:
			p = maxf(p, x.polvo)
	return p

## Posturas separadas al menos `hueco` metros, de la última hacia atrás, para
## la foto con toda la llegada. Sin contar la última, que es la nave.
func posturas(hueco: float, cuantas: int) -> Array[Toma]:
	var lista: Array[Toma] = []
	var p := tomas[-1].pos
	for i in range(tomas.size() - 1, -1, -1):
		if tomas[i].pos.distance_to(p) >= hueco:
			p = tomas[i].pos
			lista.append(tomas[i])
			if lista.size() == cuantas:
				break
	return lista

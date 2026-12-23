class_name Cuerpo
extends RefCounted
## Algo que está en el plano dando vueltas a ritmo constante (o quieto)
## alrededor de la Tierra o de otro cuerpo: los astros (astro.gd) y los
## obstáculos. Todo se calcula a partir del reloj del vuelo, así que la línea
## de trayectoria puede preguntar dónde estará cada cosa dentro de un minuto.

const ASTEROIDE := 0
const SATELITE := 1

var radio := 0.0
var padre: Cuerpo    # alrededor de quién gira; sin nadie, de la Tierra
var dist := 0.0      # de su centro al del padre (m)
var ang := 0.0       # dirección al empezar, desde arriba y hacia la derecha (rad)
var marcha := 0.0    # vuelta alrededor del padre (rad/s)
var tipo := ASTEROIDE
var semilla := 0.0   # 0..1: forma y giro del dibujo

func centro(t: float) -> Vector2:
	var a := ang + marcha * t
	var c := Vector2(sin(a), -cos(a)) * dist
	return c if padre == null else c + padre.centro(t)

func vel(t: float) -> Vector2:
	var a := ang + marcha * t
	var v := Vector2(cos(a), sin(a)) * (dist * marcha)
	return v if padre == null else v + padre.vel(t)

func acel(t: float) -> Vector2:
	var a := ang + marcha * t
	var b := Vector2(-sin(a), cos(a)) * (dist * marcha * marcha)
	return b if padre == null else b + padre.acel(t)

func se_mueve() -> bool:
	return marcha != 0.0 or (padre != null and padre.se_mueve())

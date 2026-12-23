class_name Pareja
extends RefCounted
## Dos en la misma pantalla: cada uno con su nave, al mismo mundo, a ver quién se
## posa antes. Las dos vuelan igual que la clásica, para que no haya ventaja; quien
## choca vuelve a salir. No cuenta para nada más. La pantalla la lleva duelo.gd.

const PULGADAS := 3.9        # lado corto de la pantalla para que quepan cuatro pulgares

static var activo := false
static var va: Array[int] = [0, 0]   # las que ha ganado cada uno

static func empezar() -> void:
	activo = true
	va = [0, 0]
	Nivel.elegido = Encargo.LIBRE
	Ajustes.aplicar()

static func acabar() -> void:
	if activo:
		activo = false
		Ajustes.aplicar()

## Hace falta sitio, o que cada uno tenga algo suyo en la mano.
static func cabe() -> bool:
	if not DisplayServer.is_touchscreen_available() or Mando.todos().size() >= 2:
		return true
	var tam := DisplayServer.screen_get_size()
	return mini(tam.x, tam.y) / maxf(DisplayServer.screen_get_dpi(), 1.0) >= PULGADAS

## El siguiente destino de los que se tienen abiertos.
static func otro_destino() -> void:
	var hay := Nivel.visibles()
	for i in hay.size():
		Nivel.n = hay[(hay.find(Nivel.n) + 1) % hay.size()]
		if Progreso.abierto("destino", Nivel.n):
			break

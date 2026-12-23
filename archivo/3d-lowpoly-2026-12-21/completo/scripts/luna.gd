class_name Luna
extends RefCounted
## La Luna de cada partida (FASE 8): se genera aleatoriamente al empezar.
## Estado estático compartido: mision.gd llama nueva_partida() en su _ready,
## así que cada intento (R recarga la escena) estrena luna nueva.
##   x_obj  = posición horizontal del destino en metros de mundo (la física
##            exige aterrizar dentro de FisicaCohete.ZONA_LUNA de aquí)
##   textura = cráteres/tinte pintados por código con la semilla (texturas.gd)
## Ruta B: además se genera la textura equirectangular 3D (textura_3d).

const X_MAX := 280.0  # desvío horizontal máximo del destino (m), duplicado
                      # con la escala de la Luna (antes 140)

static var x_obj := 0.0
static var _tex: Texture2D = null
static var _tex3d: Texture2D = null
static var semilla_3d := Vector3.ZERO  # offset del shader lunar 3D

static func nueva_partida() -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = randi()
	x_obj = rnd.randf_range(-X_MAX, X_MAX)
	_tex = Texturas.luna_aleatoria(rnd)
	_tex3d = Texturas.luna_equirect(rnd)
	semilla_3d = Vector3(rnd.randf_range(0.0, 100.0),
		rnd.randf_range(0.0, 100.0), rnd.randf_range(0.0, 100.0))

## Offset de ruido para shaders/luna_3d.gdshader (una luna distinta
## por partida). Si se llama sin nueva_partida, genera uno al vuelo.
static func semilla() -> Vector3:
	if semilla_3d == Vector3.ZERO:
		semilla_3d = Vector3(randf() * 100.0, randf() * 100.0, randf() * 100.0)
	return semilla_3d

static func textura() -> Texture2D:
	if _tex == null:
		_tex = Texturas.luna()
	return _tex

static func textura_3d() -> Texture2D:
	if _tex3d == null:
		var rnd := RandomNumberGenerator.new()
		rnd.seed = randi()
		_tex3d = Texturas.luna_equirect(rnd)
	return _tex3d

class_name Estela
extends Node2D
## Estela de polvo dorado (boceto 09): motas que nacen en la tobera, se
## frenan y se quedan flotando donde estaban. Coordenadas del mundo a 1:1.
## La CPU solo escribe las motas que nacen o caducan; el shader las mueve.

const N := 2600
const VIDA := 9.0
const CICLO := 32.0  # el nacimiento viaja en media precisión: módulo 32 s

var _mm: MultiMesh
var _mat: ShaderMaterial
var _rnd := RandomNumberGenerator.new()
var _nacio := PackedFloat32Array()
var _t := 0.0
var _sig := 0     # próxima mota que se escribe
var _vieja := 0   # la más antigua que sigue encendida
var _resto := 0.0
var _antes := Vector2.INF

func _init() -> void:
	_rnd.seed = 8
	_nacio.resize(N)
	_mat = Mallas.material("estela")
	_mat.set_shader_parameter("vida", VIDA)
	vestir()
	var buf := PackedFloat32Array()
	for i in N:
		Mallas.apuntar(buf, Transform2D.IDENTITY, Color.WHITE, Color(-1, 0, 0, 0))
	var nodo := Mallas.multi(buf, _mat)
	_mm = nodo.multimesh
	add_child(nodo)

## Pone la estela elegida en el hangar.
func vestir() -> void:
	_mat.set_shader_parameter("forma", Ajustes.estela)

## `tobera` y `chorro` (dirección del escape) en coordenadas del mundo;
## `altura` de la tobera sobre el suelo: a ras, el polvo se abre a los lados.
func avanzar(dt: float, encendido: bool, tobera: Vector2, chorro: Vector2,
		rapidez: float, altura: float) -> void:
	_t += dt
	_mat.set_shader_parameter("ahora", fmod(_t, CICLO))
	while _vieja != _sig and _t - _nacio[_vieja] > VIDA:
		_mm.set_instance_custom_data(_vieja, Color(-1, 0, 0, 0))
		_vieja = (_vieja + 1) % N
	if encendido:
		if not _antes.is_finite():
			_antes = tobera
		# las figuras grandes van más sueltas; a ras de suelo, polvareda
		var espesor := 0.4 if Ajustes.estela in [1, 2] else 1.0
		_resto += dt * clampf(70.0 + rapidez * 0.95, 70.0, 290.0) * espesor * (1.0 + 0.9 * (1.0 - smoothstep(5.0, 70.0, altura)))
		var n := int(_resto)
		_resto -= n
		for i in n:
			_nacer(_antes.lerp(tobera, (i + _rnd.randf()) / n), chorro, altura)
		_antes = tobera
	else:
		_antes = Vector2.INF

## Polvo que salta al tocar suelo, a los lados y a ras; o, si `explota`, en
## abanico hacia arriba.
func levantar(p: Vector2, normal: Vector2, fuerza: float, explota: bool) -> void:
	var lado := normal.orthogonal()
	for i in (700 if explota else int(clampf(fuerza * 4.0, 20.0, 220.0))):
		var v := normal.rotated(_rnd.randf_range(-1.5, 1.5)) * _rnd.randf_range(20.0, 420.0) if explota \
			else lado * _rnd.randf_range(-7.0, 7.0) * fuerza + normal * _rnd.randf_range(0.0, 1.6) * fuerza
		_mota(p + lado * _rnd.randfn(0.0, 12.0), v)

func _nacer(p: Vector2, chorro: Vector2, altura: float) -> void:
	var lado := chorro.orthogonal()
	var v := chorro * _rnd.randf_range(20, 120) + lado * _rnd.randfn(0.0, 26.0)
	var ras := 1.0 - smoothstep(10.0, 110.0, altura)
	if _rnd.randf() < ras:
		v = lado * _rnd.randf_range(50, 330) * (1.0 if _rnd.randf() < 0.5 else -1.0) \
			- chorro * _rnd.randf_range(-6, 60)
	_mota(p + lado * _rnd.randfn(0.0, 3.0), v)

func _mota(p: Vector2, v: Vector2) -> void:
	_mm.set_instance_transform_2d(_sig, Transform2D(0.0, p))
	_mm.set_instance_color(_sig, Color(Mallas.chispa(_rnd), _rnd.randf_range(0.5, 1.0)))
	_mm.set_instance_custom_data(_sig, Color(fmod(_t, CICLO), v.x / 64.0, v.y / 64.0, _rnd.randf()))
	_nacio[_sig] = _t
	_sig = (_sig + 1) % N
	if _sig == _vieja:
		_vieja = (_vieja + 1) % N

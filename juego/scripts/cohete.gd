class_name Cohete
extends Node2D
## La nave: física (fisica.gd) y dibujo. Mide 64 px de alto (MITAD_NAVE = 32)
## y se pinta siempre derecha: mundo.gd la coloca y gira lo demás.

const AVANCE := 5     # veces que corre el tiempo en el avance rápido

var fisica := FisicaCohete.new()
var sentido := 0.0   # 1 empuja, -1 empuje inverso, 0 motor apagado
var t_vista := 0.0   # reloj del vuelo que corresponde a la última vista()
var manda := Callable()  # quién la lleva: (empuje, giro, inverso); si no, Entrada
var suya := -1       # qué nave se ve; si no, la del hangar
var avanza := false  # avance rápido: se quita solo en cuanto hace falta mirar

var _cuerpo: Sprite2D
var _llama: MeshInstance2D
var _llama_inv: MeshInstance2D
var _brasa: Sprite2D
var _tela: Node2D    # el paracaídas
var _pasajero: Pasajero
var _nivel := 0.0
var _nivel_inv := 0.0
var _pos_ant := Vector2.INF
var _ang_ant := 0.0
var _t_ant := 0.0

func _init() -> void:
	var suave: Texture2D = preload("res://assets/tex/suave.png")
	var halo := Sprite2D.new()
	halo.texture = suave
	halo.scale = Vector2(150, 220) / 256.0
	halo.modulate = Color(Mallas.CREMA, 0.24)
	add_child(halo)
	_brasa = Sprite2D.new()
	_brasa.texture = suave
	_brasa.scale = Vector2(150, 190) / 256.0
	add_child(_brasa)
	_tela = Node2D.new()
	_tela.draw.connect(_pintar_paracaidas)
	add_child(_tela)
	_llama = _crear_llama(Vector2(0, 28), 0.0, 1.0)
	_llama_inv = _crear_llama(Vector2(0, -28), PI, 0.62)
	_cuerpo = Sprite2D.new()
	_cuerpo.scale = Vector2.ONE * 64.0 / 384.0
	_cuerpo.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_cuerpo)
	_pasajero = Pasajero.new()
	add_child(_pasajero)
	vestir()
	_pintar(0.0)

## Pone la nave y la llama elegidas en el hangar.
func vestir() -> void:
	_cuerpo.texture = Naves.LISTA[Ajustes.nave if suya < 0 else suya]["tex"]
	if suya >= 0:  # para dos: cada uno la suya, y sin nadie a bordo
		_pasajero.set_process(false)
		_pasajero.visible = false
	for m: MeshInstance2D in [_llama, _llama_inv]:
		(m.material as ShaderMaterial).set_shader_parameter("forma", Ajustes.llama)

## Cuadro de 60x130 cuyo borde superior es la tobera.
func _crear_llama(tobera: Vector2, giro: float, tam: float) -> MeshInstance2D:
	var m := Mallas.pieza(Mallas.cuadro(), Mallas.material("llama_pintada"))
	m.scale = Vector2(30, 65) * tam
	m.rotation = giro
	m.position = tobera + Vector2(0, 65.0 * tam).rotated(giro)
	add_child(m)
	return m

func _physics_process(dt: float) -> void:
	_pos_ant = fisica.pos
	_ang_ant = fisica.angulo
	_t_ant = fisica.t
	var quiere: Vector3 = manda.call() if manda.is_valid() else Vector3(float(Entrada.empuje), float(Entrada.der) - float(Entrada.izq), float(Entrada.abajo))
	var empuje := quiere.x > 0.0
	var giro := quiere.y
	var inverso := quiere.z > 0.0
	var astro := fisica.astro()
	if empuje or inverso or giro != 0.0 or not fisica.puede_avanzar():
		avanza = false
	for i in (AVANCE if avanza else 1):
		fisica.paso(dt, empuje, giro, inverso)
		if avanza and (fisica.astro() != astro or not fisica.puede_avanzar()):
			avanza = false
			break
	sentido = 0.0
	if fisica.quemando and fisica.fin == "":
		sentido = 1.0 if fisica.adelante else -1.0

## Posición y ángulo suavizados entre dos pasos de física (60 por segundo),
## para que en pantallas más rápidas el mundo no avance a tirones.
func vista() -> Vector3:
	t_vista = fisica.t
	if not is_physics_processing() or not _pos_ant.is_finite() or fisica.fin != "" \
			or _pos_ant.distance_to(fisica.pos) > 60.0 * AVANCE:
		return Vector3(fisica.pos.x, fisica.pos.y, fisica.angulo)
	var k := Engine.get_physics_interpolation_fraction()
	var p := _pos_ant.lerp(fisica.pos, k)
	t_vista = lerpf(_t_ant, fisica.t, k)
	return Vector3(p.x, p.y, lerpf(_ang_ant, fisica.angulo, k))

func apagar() -> void:
	set_physics_process(false)
	sentido = 0.0
	avanza = false
	visible = not fisica.fin in ["chocado", "tragado"]  # en su sitio queda la explosión

func reanudar() -> void:
	_pos_ant = Vector2.INF
	set_physics_process(true)

func _process(dt: float) -> void:
	_pintar(dt)

func _pintar(dt: float) -> void:
	var k := 1.0 - exp(-dt * 16.0)
	_nivel = lerpf(_nivel, 1.0 if sentido > 0.0 else 0.0, k)
	_nivel_inv = lerpf(_nivel_inv, 1.0 if sentido < 0.0 else 0.0, k)
	_llama.visible = _nivel > 0.02
	_llama_inv.visible = _nivel_inv > 0.02
	(_llama.material as ShaderMaterial).set_shader_parameter("nivel", _nivel)
	(_llama_inv.material as ShaderMaterial).set_shader_parameter("nivel", _nivel_inv)
	_brasa.position = Vector2(0, 58.0 if _nivel >= _nivel_inv else -46.0)
	_brasa.modulate = Color(1.0, 0.62, 0.24, 0.30 * maxf(_nivel, _nivel_inv))
	var abierto := fisica.paracaidas
	_tela.visible = abierto > 0.02
	if _tela.visible:
		# tira en contra de la marcha, aunque la nave vaya torcida
		var tira := (-fisica.vel).rotated(-fisica.angulo)
		_tela.rotation = clampf(Vector2.UP.angle_to(tira), -1.2, 1.2) if tira.length() > 4.0 else 0.0
		_tela.queue_redraw()

## Casquete de gajos dorados con sus cuerdas, colgado del morro.
func _pintar_paracaidas() -> void:
	var k := ease(fisica.paracaidas, 0.5)
	var ancho := lerpf(5.0, 62.0, k)
	var alto := lerpf(16.0, 40.0, k)
	var base := Vector2(0, -28.0 - lerpf(30.0, 78.0, k))
	const GAJOS := 7
	const TONOS: Array[Color] = [Color("#ffe0aa"), Color("#d99438")]
	for i in GAJOS + 1:
		var x := lerpf(-ancho, ancho, float(i) / GAJOS)
		_tela.draw_line(Vector2(0, -28), base + Vector2(x, 0), Color(Mallas.CREMA, 0.55), 0.9, true)
	for i in GAJOS:
		var a := PI - PI * i / GAJOS
		var b := PI - PI * (i + 1) / GAJOS
		var xa := lerpf(-ancho, ancho, float(i) / GAJOS)
		var xb := lerpf(-ancho, ancho, (i + 1.0) / GAJOS)
		var gajo := PackedVector2Array([base + Vector2(xb, 0), base + Vector2((xa + xb) * 0.5, -5.0 * k), base + Vector2(xa, 0)])
		for j in 6:
			var c := lerpf(a, b, j / 5.0)
			var q := base + Vector2(cos(c) * ancho, -sin(c) * alto - 0.4)
			if q.distance_to(gajo[-1]) > 0.5 and q.distance_to(gajo[0]) > 0.5:
				gajo.append(q)
		if Geometry2D.triangulate_polygon(gajo).size() > 0:
			_tela.draw_colored_polygon(gajo, TONOS[i % 2])

extends Node2D
## Modo contemplar: la nave va sola de mundo en mundo, con la música y sin nada
## escrito encima. No hay física: sigue una curva que sale de la plataforma, pasa
## lejos de lo que haya por medio y acaba posada. Al llegar se queda un rato, se
## funde a negro y sale hacia otro. Cualquier tecla o toque vuelve al menú.

const VIAJE := 78.0          # segundos de un vuelo
const QUIETA := 11.0         # los que se queda posada
const FUNDIDO := 1.8
const AVISO := 5.0           # y los que se lee cómo salir
const RT := FisicaCohete.R_JUEGO_T + FisicaCohete.MITAD_NAVE

var _suyo := 0               # el destino que tenía elegido el jugador
var _seguia := false         # la pantalla ya estaba siempre encendida
var _orden: Array[int] = []  # los que faltan por ver
var _mundo: Mundo
var _nave: Cohete
var _pelicula: CanvasLayer
var _negro: ColorRect
var _aviso: Label
var _total := 0.0            # segundos desde que se entró
var _t := 0.0                # y desde que se salió de la plataforma
var _donde := 0.0            # rad: en qué punto del destino se posa
var _abre := 0.0             # m que se aparta del camino recto
var _ang := 0.0
var _antes := Vector2.ZERO
var _posada := false
var _sale := false

func _ready() -> void:
	_suyo = Nivel.n
	Reto.acabar()
	Postal.acabar()
	Tutorial.acabar()
	Viaje.acabar()
	_seguia = DisplayServer.screen_is_kept_on()
	DisplayServer.screen_set_keep_on(true)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	var capa := CanvasLayer.new()
	capa.layer = 4
	add_child(capa)
	_negro = ColorRect.new()
	_negro.color = Color.BLACK
	_negro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_negro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.add_child(_negro)
	_montar(_siguiente())
	var vp := get_viewport_rect().size
	var u := UiEstilo.escala(vp)
	_aviso = UiEstilo.etiqueta(UiEstilo.partir(Idioma.t("toca la pantalla para volver") if DisplayServer.is_touchscreen_available()
		else Idioma.t("pulsa una tecla para volver"), 16.0 * u, vp.x * 0.94), 16.0 * u, UiEstilo.DATO)
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_aviso.offset_bottom = -26.0 * u
	capa.add_child(_aviso)

func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	DisplayServer.screen_set_keep_on(_seguia)
	Nivel.n = _suyo

## Todos, barajados, antes de repetir ninguno; el primero, el elegido en el menú.
func _siguiente() -> int:
	if _orden.is_empty():
		_orden.assign(Nivel.visibles())
		_orden.shuffle()
		if _mundo == null:
			_orden.erase(_suyo)
			_orden.append(Nivel.visible(_suyo))
		elif _orden[-1] == Nivel.n:
			_orden.reverse()
	return _orden.pop_back()

func _montar(cual: int) -> void:
	for n: Node in [_mundo, _pelicula]:
		if n != null:
			n.queue_free()
	Nivel.n = cual
	Nivel.elegido = Encargo.LIBRE
	Nivel.nueva_partida()
	var meta := Nivel.destino()
	# por el lado que mira al planeta de salida, algo ladeada
	_donde = (-meta.centro(VIAJE)).angle() + randf_range(0.35, 0.9) * (1.0 if randf() < 0.5 else -1.0)
	_abre = _camino_libre()
	Nivel.obstaculos.assign(Nivel.obstaculos.filter(func(o: Cuerpo) -> bool: return not _estorba(o)))
	_mundo = Mundo.new()
	add_child(_mundo)
	move_child(_mundo, 0)
	_nave = Cohete.new()
	_nave.set_physics_process(false)
	_mundo.poner_nave(_nave)
	_mundo.trayectoria.visible = false
	_mundo.trayectoria.marca.visible = false
	_pelicula = Pelicula.capa()
	add_child(_pelicula)
	_t = -3.0
	_ang = 0.0
	_antes = lugar(0.0)
	_posada = false
	Pasajero.calma()
	Sonido.tono(cual)
	Sonido.agachar(1.0)

## Dónde está la nave en cada momento. El final se mueve con el destino.
func lugar(t: float) -> Vector2:
	var k := clampf(t / VIAJE, 0.0, 1.0)
	var s := k * k * (3.0 - 2.0 * k)
	var meta := Nivel.destino()
	var u := Vector2.from_angle(_donde)
	var d := meta.centro(maxf(t, 0.0)) + u * (meta.radio + FisicaCohete.MITAD_NAVE)
	var a := Vector2(0, -RT)
	var aparta := (d - a).normalized().orthogonal() * _abre
	return a.bezier_interpolate(a + Vector2(_abre * 0.15, -7000.0), d + u * 6000.0 + aparta, d, s)

## Cuánto hay que apartarse para no pasar por dentro de otro astro.
func _camino_libre() -> float:
	var mejor := 0.0
	var libre := -INF
	for x: float in [0.0, 2500.0, -2500.0, 5000.0, -5000.0, 8000.0, -8000.0, 12000.0, -12000.0]:
		_abre = x
		var cerca := INF
		for i in 79:
			var p := lugar(i * VIAJE / 78.0)
			for a in Nivel.astros.slice(1):
				if a != Nivel.destino():
					cerca = minf(cerca, a.centro(i * VIAJE / 78.0).distance_to(p) - a.radio * (5.0 if a.agujero else 1.0))
			if i > 10 and i < 60:  # ni rozar el suelo de salida ni el de llegada
				cerca = minf(cerca, minf(p.length() - RT, p.distance_to(Nivel.destino().centro(i * VIAJE / 78.0)) - Nivel.destino().radio))
		if cerca > 500.0:
			return x
		if cerca > libre:
			libre = cerca
			mejor = x
	return mejor

func _estorba(o: Cuerpo) -> bool:
	for i in 313:
		var t := i * VIAJE / 312.0
		if o.centro(t).distance_to(lugar(t)) < o.radio + 150.0:
			return true
	return false

func _process(dt: float) -> void:
	_total += dt
	_t += dt
	if _sale:
		_negro.color.a = move_toward(_negro.color.a, 1.0, dt * 2.5)
		if _negro.color.a >= 1.0:
			set_process(false)
			get_tree().change_scene_to_file("res://scenes/menu.tscn")
			return  # ya está fuera del árbol
		_volar(dt)
		return
	_aviso.modulate.a = 1.0 - smoothstep(AVISO - 1.0, AVISO, _total)
	var acaba := VIAJE + QUIETA
	_negro.color.a = maxf(1.0 - (_t + 3.0) / FUNDIDO, (_t - acaba + FUNDIDO) / FUNDIDO)
	_negro.color.a = clampf(_negro.color.a, 0.0, 1.0)
	if _t >= acaba:
		_montar(_siguiente())
	_volar(dt)

func _volar(dt: float) -> void:
	var k := clampf(_t / VIAJE, 0.0, 1.0)
	var p := lugar(_t)
	var vel := (p - _antes) / maxf(dt, 0.001) if _t > 0.0 else Vector2.ZERO
	_antes = p
	var meta := Nivel.destino()
	# primero de cara a donde va; a medio camino se da la vuelta para frenar
	var morro := 0.0
	if k > 0.0:
		var va := (lugar(_t + 0.05) - lugar(_t - 0.05)).angle() + PI / 2.0
		var de_pie := (p - meta.centro(maxf(_t, 0.0))).angle() + PI / 2.0
		morro = lerp_angle(0.0, va, smoothstep(0.01, 0.10, k))
		morro = lerp_angle(morro, de_pie, smoothstep(0.52, 0.66, k))
	_ang += angle_difference(_ang, morro)
	_nave.sentido = 1.0 if (k > 0.0 and k < 0.36) or (k > 0.70 and k < 0.995) else 0.0
	_mundo.actualizar(p, vel, _ang, maxf(_t, 0.0))
	var alto := p.length() - RT
	var sobre := p.distance_to(meta.centro(maxf(_t, 0.0))) - meta.radio - FisicaCohete.MITAD_NAVE
	_mundo.soltar_estela(dt, p, vel, _ang, _nave.sentido, minf(alto, sobre))
	if k >= 1.0 and not _posada:
		_posada = true
		_mundo.levantar_polvo(p - Vector2.from_angle(_donde) * FisicaCohete.MITAD_NAVE, Vector2.from_angle(_donde), 9.0, false)
		_mundo.celebrar(meta, p - meta.centro(_t))
	var lejos := smoothstep(900.0, 6000.0, alto)
	var cerca := 1.0 - smoothstep(600.0, maxf(meta.campo - meta.radio, 1800.0), sobre)
	Sonido.ambiente(maxf(1.0 - lejos, 0.9 * cerca), minf(lejos, 0.5 * lejos * (1.0 - cerca) + 0.6 * cerca), 0.0, lerpf(1.0, 0.45, lejos * (1.0 - cerca)))

func _input(e: InputEvent) -> void:
	if _sale or _total < 0.6:  # el toque que la abrió no la cierra
		return
	if (e is InputEventKey or e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventJoypadButton) and e.is_pressed():
		get_viewport().set_input_as_handled()
		salir()

func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_GO_BACK_REQUEST:
		salir.call_deferred()

func salir() -> void:
	_sale = true

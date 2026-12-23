extends Node
## Dos naves en la misma pantalla (Pareja): cada mitad es un visor con su mundo,
## su nave y sus datos. El sorteo es el mismo para las dos. Quien choca o se
## pierde vuelve a salir; gana quien se posa primero.
##
## Apaisada, una al lado de otra. De pie y con los dedos, una enfrente de la
## otra: la de arriba, vuelta del revés, para jugar con la tableta en la mesa.
## La izquierda (o la de abajo) lleva W, A, S y D, o el primer mando de consola;
## la otra, las flechas, o el segundo. Con uno solo, es para la otra.

const VUELVE := 1.7          # s entre chocar y volver a salir
const RAYA := 2.0

class Mitad:
	var visor: SubViewport
	var hoja: TextureRect
	var mundo: Mundo
	var nave: Cohete
	var hud: Hud
	var dedos: Mandos
	var pisa: Array[int] = []
	var girada := false      # del revés
	var espera := 0.0        # lo que falta para volver a salir
	var quemaba := false
	var pita := 0.0

var _m: Array[Mitad] = []
var _dedo := {}              # dedo -> en qué mitad se puso
var _capa: CanvasLayer
var _pausa: Button
var _encima: CanvasLayer
var _primera: Button
var _acabado := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Entrada.soltar()
	Nivel.nueva_partida()
	Sonido.tono(Nivel.n)
	Sonido.agachar(1.0)
	_capa = CanvasLayer.new()
	add_child(_capa)
	for i in 2:
		_m.append(_montar(i))
	_pausa = UiEstilo.opcion(Idioma.t("PAUSA"), 13.0)
	_pausa.focus_mode = Control.FOCUS_NONE
	_pausa.pressed.connect(func() -> void: Entrada.pulsar_pausa())
	_capa.add_child(_pausa)
	_colocar()
	get_tree().root.size_changed.connect(_colocar)
	for i in 2:
		_m[i].hud.aviso("%s\n%s" % [Nivel.nombre(), _controles(i)], 6.0)
	_refrescar(0.0)

func _montar(i: int) -> Mitad:
	var m := Mitad.new()
	m.visor = SubViewport.new()
	m.visor.size = Vector2i(64, 64)
	m.visor.disable_3d = true
	m.visor.gui_disable_input = true
	m.visor.size_2d_override_stretch = true
	m.visor.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(m.visor)
	m.hoja = TextureRect.new()
	m.hoja.texture = m.visor.get_texture()
	m.hoja.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	m.hoja.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_capa.add_child(m.hoja)
	return m

## Lo de dentro se monta cuando el visor ya tiene su tamaño.
func _llenar(i: int) -> void:
	var m := _m[i]
	m.mundo = Mundo.new()
	m.visor.add_child(m.mundo)
	m.nave = Cohete.new()
	m.nave.process_mode = Node.PROCESS_MODE_PAUSABLE
	m.nave.suya = (Ajustes.nave + i) % Naves.LISTA.size()
	m.nave.manda = _quiere.bind(i)
	m.nave.vestir()
	m.nave.fisica.bono = 1.0
	m.mundo.poner_nave(m.nave)
	m.visor.add_child(Pelicula.capa())
	m.hud = Hud.new()
	m.hud.sin_botones = true
	m.visor.add_child(m.hud)
	if DisplayServer.is_touchscreen_available():
		m.dedos = Mandos.new()
		m.dedos.recibe = func(pisa: Array[int]) -> void: m.pisa = pisa
		m.visor.add_child(m.dedos)

func _apaisado() -> bool:
	var vp := get_viewport().get_visible_rect().size
	return vp.x > vp.y

func _colocar() -> void:
	var vp := get_viewport().get_visible_rect().size
	var k := get_tree().root.size.x / vp.x   # píxeles de verdad por cada uno de los de dentro
	var tam := Vector2((vp.x - RAYA) * 0.5, vp.y) if _apaisado() else Vector2(vp.x, (vp.y - RAYA) * 0.5)
	for i in 2:
		var m := _m[i]
		m.visor.size = Vector2i((tam * k).round())
		m.visor.size_2d_override = Vector2i(tam.round())
		m.hoja.size = tam
		if _apaisado():
			m.hoja.position = Vector2(i * (tam.x + RAYA), 0)
		else:
			m.hoja.position = Vector2(0, (1 - i) * (tam.y + RAYA))
		m.girada = i == 1 and not _apaisado() and DisplayServer.is_touchscreen_available()
		m.hoja.pivot_offset = tam * 0.5
		m.hoja.rotation = PI if m.girada else 0.0
		if m.mundo == null:
			_llenar(i)
	_dedo.clear()
	var u := UiEstilo.escala(vp)
	_pausa.add_theme_font_size_override("font_size", int(13.0 * u))
	_pausa.reset_size()
	var suyo := _pausa.get_combined_minimum_size()
	_pausa.position = Vector2((vp.x - suyo.x) * 0.5, 62.0 * u) if _apaisado() else Vector2(vp.x - suyo.x - 4.0 * u, (vp.y - suyo.y) * 0.5)

## Con qué mando de consola juega cada mitad, o -1.
func _suyo(i: int) -> int:
	var l := Mando.todos()
	if l.size() >= 2:
		return l[i]
	return l[0] if l.size() == 1 and i == 1 else -1

func _quiere(i: int) -> Vector3:
	var m := _m[i]
	const TECLAS: Array[Array] = [[KEY_W, KEY_A, KEY_D, KEY_S], [KEY_UP, KEY_LEFT, KEY_RIGHT, KEY_DOWN]]
	var t: Array = TECLAS[i]
	var v := Vector3(float(Input.is_physical_key_pressed(t[0]) or 3 in m.pisa),
		float(Input.is_physical_key_pressed(t[2]) or 1 in m.pisa) - float(Input.is_physical_key_pressed(t[1]) or 0 in m.pisa),
		float(Input.is_physical_key_pressed(t[3]) or 2 in m.pisa))
	var d := _suyo(i)
	if d >= 0:
		v = Vector3(maxf(v.x, float(Mando.empuja(d))), clampf(v.y + Mando.gira(d), -1.0, 1.0), maxf(v.z, float(Mando.frena(d))))
	return v

func _controles(i: int) -> String:
	if _suyo(i) >= 0:
		return "%s: %s  ·  %s: %s\n%s" % [Mando.boton("empuja", Input.get_joy_name(_suyo(i))), Idioma.t("empuje"),
			Mando.boton("frena", Input.get_joy_name(_suyo(i))), Idioma.t("empuje inverso"), Idioma.t("palanca o cruceta: girar")]
	if DisplayServer.is_touchscreen_available():
		return Idioma.t("▲ empuje  ·  ▼ empuje inverso  ·  ◀ ▶ girar")
	return "%s: %s  ·  %s: %s\n%s" % [["W", "↑"][i], Idioma.t("empuje"), ["S", "↓"][i], Idioma.t("empuje inverso"),
		["A·D: %s", "←·→: %s"][i] % Idioma.t("girar")]

## Los dedos, cada uno a la mitad en que se puso.
func _input(ev: InputEvent) -> void:
	if not (ev is InputEventScreenTouch or ev is InputEventScreenDrag) or _encima != null:
		return
	var p: Vector2 = ev.position
	if ev is InputEventScreenTouch and ev.pressed:
		_dedo[ev.index] = 0 if Rect2(_m[0].hoja.position, _m[0].hoja.size).has_point(p) else 1
	if not _dedo.has(ev.index):
		return
	var m := _m[_dedo[ev.index]]
	p -= m.hoja.position
	if m.girada:
		p = m.hoja.size - p
	var abajo: bool = ev is InputEventScreenDrag or ev.pressed
	if m.dedos != null:
		m.dedos._mover(ev.index, p, abajo)
	if not abajo:
		_dedo.erase(ev.index)

func _exit_tree() -> void:
	get_tree().paused = false
	Sonido.callar()

func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_GO_BACK_REQUEST:
		_atras.call_deferred()

func _atras() -> void:
	if _acabado:
		if _encima != null:
			_al_menu()
	else:
		_pausar(not get_tree().paused)

func _process(dt: float) -> void:
	if Entrada.consume_pausa() or (Entrada.consume_atras() and get_tree().paused) or (Entrada.consume_suelto() and not get_tree().paused):
		_atras()
	if Entrada.consume_reintentar():
		_otra()
		return
	_refrescar(0.0 if get_tree().paused else dt)

func _refrescar(dt: float) -> void:
	var motor := 0.0
	var aire := 0.0
	var rapidez := 0.0
	var cerca := 0.0
	var lejos := 1.0
	for i in 2:
		var m := _m[i]
		var f := m.nave.fisica
		var v := m.nave.vista()
		var pos := Vector2(v.x, v.y)
		m.mundo.actualizar(pos, f.vel, v.z, m.nave.t_vista)
		m.hud.actualizar(f, m.mundo)
		if dt <= 0.0:
			continue
		m.mundo.soltar_estela(dt, pos, f.vel_rel(), v.z, m.nave.sentido, f.altura())
		m.mundo.trayectoria.actualizar(dt, f)
		_polvo(i)
		if f.fin == "" and not _acabado:
			_avisar(i, dt)
			if f.quemando and not m.quemaba:
				_vibrar(i, 45, 0.35)
			if _suyo(i) >= 0 and Ajustes.vibracion:
				Mando.ronronear(_suyo(i), f.quemando)
			m.quemaba = f.quemando
			motor = maxf(motor, float(f.quemando))
			aire = maxf(aire, FisicaCohete.densidad_rel(f.h))
			rapidez = maxf(rapidez, f.vel.length())
			lejos = minf(lejos, smoothstep(900.0, 6000.0, f.h))
			if f.astro() == f.destino():
				cerca = maxf(cerca, 1.0 - smoothstep(500.0, 3200.0, f.altura()))
		elif f.fin == "aterrizado" and not _acabado:
			_gana(i)
		elif f.fin != "" and not _acabado:
			_volver_a_salir(i, dt)
	if dt > 0.0 and not _acabado:
		Sonido.vuelo(motor, aire, rapidez)
		Sonido.ambiente(maxf(1.0 - lejos, 0.9 * cerca), lejos * 0.6, cerca, lerpf(1.0, 0.3, lejos * (1.0 - cerca)))

func _avisar(i: int, dt: float) -> void:
	var m := _m[i]
	var f := m.nave.fisica
	var texto := ""
	var ojo := f.amenaza() if Ajustes.pistas != Ajustes.NINGUNA and not f.en_plataforma else null
	if m.mundo.obstaculos != null:
		m.mundo.obstaculos.amenaza = ojo
	if ojo != null:
		texto = Idioma.t("¡ESQUIVA!")
	elif Ajustes.pistas != Ajustes.NINGUNA and f.cae_al_pozo():
		texto = Idioma.t("¡SAL DE AQUÍ!")
	elif Ajustes.pistas != Ajustes.NINGUNA and f.freno() > 0.55 and f.combustible > 0.0:
		texto = Idioma.t("¡FRENA!")
	m.pita -= dt
	if texto != "" and m.pita <= 0.0:
		m.pita = 0.55
		Sonido.tocar("alerta", 0.4)
	if texto == "" and f.combustible <= 0.0 and not f.en_plataforma:
		texto = Idioma.t("SIN COMBUSTIBLE")
	m.hud.alerta(texto)

func _polvo(i: int) -> void:
	var m := _m[i]
	var f := m.nave.fisica
	if f.polvo <= 3.0:
		return
	var arriba := f.desde().normalized()
	var explota := f.fin == "chocado"
	m.mundo.levantar_polvo(f.pos if explota else f.pos - arriba * FisicaCohete.MITAD_NAVE, arriba, f.polvo, explota)
	var fuerza := clampf(f.polvo / 35.0, 0.12, 1.0)
	Sonido.tocar("choque" if explota else "golpe", 0.8 if explota else fuerza)
	_vibrar(i, 400 if explota else int(40.0 + 140.0 * fuerza), 1.0 if explota else 0.25 + 0.6 * fuerza)
	f.polvo = 0.0

func _vibrar(i: int, ms: int, fuerza: float) -> void:
	if _suyo(i) >= 0:
		if Ajustes.vibracion:
			Mando.temblar(_suyo(i), fuerza, ms)
	elif DisplayServer.is_touchscreen_available():
		Sonido.vibrar(ms, fuerza)

func _volver_a_salir(i: int, dt: float) -> void:
	var m := _m[i]
	var f := m.nave.fisica
	if m.espera <= 0.0:
		m.espera = VUELVE
		m.nave.apagar()
		m.hud.alerta("")
		m.hud.aviso("%s\n%s" % [f.motivo_fin, Idioma.t("Vuelves a salir")], 3.0)
	m.espera -= dt
	if m.espera <= 0.0:
		f.reset()
		m.nave.visible = true
		m.nave.reanudar()

func _gana(i: int) -> void:
	_acabado = true
	Pareja.va[i] += 1
	Sonido.callar()
	Sonido.ambiente(0.35, 0.8)
	var f := _m[i].nave.fisica
	_m[i].mundo.celebrar(f.astro(), f.desde())
	for k in 2:
		_m[k].nave.apagar()
		_m[k].nave.visible = _m[k].nave.fisica.fin == "" or k == i
		_m[k].hud.alerta("")
		_m[k].hud.aviso(Idioma.t("¡HAS LLEGADO ANTES!") if k == i else Idioma.t("La otra nave ha llegado antes"), 60.0)
	for k in 3:
		get_tree().create_timer(0.15 + 0.28 * k).timeout.connect(Sonido.tocar.bind("estrella", 0.8, [1.0, 1.26, 1.5][k]))
	get_tree().create_timer(3.2).timeout.connect(_resultado)

## El marcador, con cada cifra en el lado de quien la lleva.
func _resultado() -> void:
	if not is_inside_tree():
		return
	for m in _m:
		m.hud.callado = true  # el marcador ya lo dice
	var caja := _abrir()
	var u := UiEstilo.escala(get_viewport().get_visible_rect().size)
	caja.add_child(UiEstilo.etiqueta("%d  –  %d" % ([Pareja.va[0], Pareja.va[1]] if _apaisado() else [Pareja.va[1], Pareja.va[0]]), 64.0 * u, UiEstilo.TEXTO, 300))
	_primera = _opcion(caja, Idioma.t("OTRA"), _otra)
	_opcion(caja, Idioma.t("OTRO DESTINO"), func() -> void:
		Pareja.otro_destino()
		_otra())
	_opcion(caja, Idioma.t("MENÚ"), _al_menu)
	get_tree().create_timer(0.6).timeout.connect(func() -> void:
		if is_instance_valid(_primera):
			_primera.grab_focus())

func _pausar(si: bool) -> void:
	get_tree().paused = si
	for m in _m:
		m.hud.callado = si
	if not si:
		_encima.queue_free()
		_encima = null
		_pausa.visible = true
		Sonido.agachar(1.0)
		return
	Sonido.callar()
	Sonido.agachar(0.4)
	var caja := _abrir()
	var u := UiEstilo.escala(get_viewport().get_visible_rect().size)
	caja.add_child(UiEstilo.etiqueta(Idioma.t("PAUSA"), 40.0 * u, UiEstilo.TEXTO, 300))
	_opcion(caja, Idioma.t("CONTINUAR"), func() -> void: Entrada.pulsar_pausa()).grab_focus()
	_opcion(caja, Idioma.t("REINTENTAR"), _otra)
	_opcion(caja, Idioma.t("MENÚ"), _al_menu)

func _abrir() -> VBoxContainer:
	for m in _m:
		if m.dedos != null:
			m.dedos._dedos.clear()
			m.dedos._aplicar()
	_dedo.clear()
	_pausa.visible = false
	_encima = CanvasLayer.new()
	_encima.layer = 5
	add_child(_encima)
	return UiEstilo.columna(_encima, 0.62, 10.0 * UiEstilo.escala(get_viewport().get_visible_rect().size))

func _opcion(caja: Control, texto: String, accion: Callable) -> Button:
	var b := UiEstilo.opcion(texto, 24.0 * UiEstilo.escala(get_viewport().get_visible_rect().size))
	b.pressed.connect(Sonido.tocar.bind("toque"))
	b.pressed.connect(accion)
	caja.add_child(b)
	return b

func _otra() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _al_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file("res://scenes/menu.tscn")

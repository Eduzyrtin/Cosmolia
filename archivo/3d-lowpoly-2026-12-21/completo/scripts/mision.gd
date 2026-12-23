extends Node3D
## Misión 3D (Ruta B): orquesta cámara 3D, fondo 3D, cohete 3D, HUD
## y estados (juego/pausa/fin). La física sigue siendo el plano 2D
## de FisicaCohete (x, y_down); la presentación usa (x, y_up=-y, z=0).
## La nave queda fija, derecha y centrada: el contenedor _mundo gira
## +θ (equivalente 3D del -θ de Node2D) y la nave cancela con
## rotation.z = -θ. La cámara mira siempre a la nave desde +Z.

const Fondo3DScript := preload("res://scripts/fondo_3d.gd")

var _cohete: Node3D
var _fondo: Node3D
var _mundo: Node3D  # contenedor del mundo que gira en torno a la nave

var _hud: CanvasLayer
var _cam: Camera3D
var _sky_mat: ShaderMaterial
var _estado := "juego"  # juego | pausa | fin
var _overlay: CanvasLayer
var _t0 := 0       # inicio de la partida (ms) para mostrar su duración

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Luna.nueva_partida()  # FASE 8: luna nueva cada partida (R = reintentar)
	_t0 = Time.get_ticks_msec()
	# Cielo 3D con nebulosas FBM cálidas + glow (Compatibility: el
	# brillo principal lo dan los materiales aditivos, como antes).
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	var sky := Sky.new()
	_sky_mat = ShaderMaterial.new()
	_sky_mat.shader = load("res://shaders/cielo_3d.gdshader")
	sky.sky_material = _sky_mat
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.42, 0.26)
	env.ambient_light_energy = 1.0
	env.glow_enabled = true
	env.glow_intensity = 0.8
	env.glow_hdr_threshold = 0.9
	env.fog_enabled = false
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	# luz direccional cálida desde arriba-izquierda-delante (hacia el
	# sol de la Tierra: sun_dir = (0.55, 0.75, 0.45) en tierra_3d)
	var luz := DirectionalLight3D.new()
	luz.light_color = Color(1.0, 0.88, 0.7)
	luz.light_energy = 1.35
	luz.shadow_enabled = false
	add_child(luz)
	luz.look_at(Vector3(-0.55, -0.75, -0.45), Vector3.UP)
	# cámara 3D: FOV según altura de pantalla para que 1 unidad =
	# 1 px en el plano de la nave (DIST_CAMARA = 870, como en 2D).
	_cam = Camera3D.new()
	_cam.near = 0.5
	_cam.far = 50000.0
	add_child(_cam)
	_ajustar_camara()
	_cam.make_current()
	get_tree().root.size_changed.connect(_ajustar_camara)
	_mundo = Node3D.new()
	# PAUSABLE a propósito: heredar ALWAYS de esta raíz hacía que la
	# física del cohete siguiera corriendo con get_tree().paused
	_mundo.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(_mundo)
	_fondo = Fondo3DScript.new()
	_mundo.add_child(_fondo)
	_cohete = Cohete.new()
	_mundo.add_child(_cohete)
	_hud = Hud.new()
	# el HUD (botón de pausa) debe seguir vivo con el árbol pausado
	_hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_hud)
	add_child(Pelicula.capa())  # V6: viñeta + grano cálido por encima de todo
	_hud.aviso("W / ↑ / ESPACIO: empuje   ·   ↓: empuje inverso   ·   A·D o ←·→: girar hacia la luna   ·   Esc o botón: pausa", 3.0)
	if DisplayServer.is_touchscreen_available():
		_botones_tactiles()

func _ajustar_camara() -> void:
	if _cam == null:
		return
	var vh := get_viewport().get_visible_rect().size.y
	_cam.fov = rad_to_deg(2.0 * atan((vh * 0.5) / Fondo3DScript.DIST_CAMARA))

## Controles táctiles NUEVOS (estilo panel de misión): dos grupos de
## pads de cristal con chevrons, en vez de discos con textura. Van en
## un CanvasLayer (coords de pantalla): si fueran hijos del mundo se
## inclinarían con la rotación de la cámara. button_down/up escribe
## en Entrada, igual que antes.
var _capa_tactil: CanvasLayer
var _grupo_izq: VBoxContainer
var _grupo_der: VBoxContainer
var _pads: Array = []  # botones de control, para reescalar al redimensionar

func _botones_tactiles() -> void:
	_capa_tactil = CanvasLayer.new()
	_capa_tactil.layer = 1
	add_child(_capa_tactil)
	_grupo_izq = _grupo_tactil(_capa_tactil, Control.PRESET_BOTTOM_LEFT, "GIRAR", HORIZONTAL_ALIGNMENT_LEFT)
	_grupo_der = _grupo_tactil(_capa_tactil, Control.PRESET_BOTTOM_RIGHT, "EMPUJE", HORIZONTAL_ALIGNMENT_RIGHT)
	var fila_izq := _grupo_izq.get_child(1) as HBoxContainer
	_pad(fila_izq, "\u25c0", Entrada.set_izq)
	_pad(fila_izq, "\u25b6", Entrada.set_der)
	var fila_der := _grupo_der.get_child(1) as HBoxContainer
	_pad(fila_der, "\u25bc", Entrada.set_abajo)   # inverso (izquierda del grupo)
	_pad(fila_der, "\u25b2", Entrada.set_empuje)  # empuje principal (derecha)
	_aplicar_tactil()
	get_tree().root.size_changed.connect(_aplicar_tactil)

func _grupo_tactil(capa: CanvasLayer, preset: int, titulo: String,
		align: HorizontalAlignment) -> VBoxContainer:
	var g := VBoxContainer.new()
	g.set_anchors_and_offsets_preset(preset)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var cap := UiEstilo.crear_etiqueta(titulo, 1.0, 12.0, UiEstilo.DIM, 400.0)
	cap.horizontal_alignment = align
	g.add_child(cap)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", int(12.0))
	fila.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_child(fila)
	capa.add_child(g)
	return g

func _pad(fila: HBoxContainer, texto: String, cb: Callable) -> void:
	var b := UiEstilo.crear_boton(texto, 1.0, false, Vector2(108.0, 108.0))
	b.add_theme_font_size_override("font_size", int(44.0))
	b.button_down.connect(cb.bind(true))
	b.button_up.connect(cb.bind(false))
	fila.add_child(b)
	_pads.append(b)

func _aplicar_tactil() -> void:
	var vp := get_viewport().get_visible_rect().size
	var u := UiEstilo.escala(vp)
	var ancho: float = 228.0 * u
	var alto: float = 148.0 * u
	# los pads van POR ENCIMA de la fila inferior del HUD (combustible
	# a -96..-18 y minimapa hasta -56 en vertical): con el borde inferior
	# en -118*u no solapan con ninguno
	_grupo_izq.offset_left = 20.0 * u
	_grupo_izq.offset_top = -alto - 118.0 * u
	_grupo_izq.offset_right = 20.0 * u + ancho
	_grupo_izq.offset_bottom = -118.0 * u
	_grupo_der.offset_left = -20.0 * u - ancho
	_grupo_der.offset_top = -alto - 118.0 * u
	_grupo_der.offset_right = -20.0 * u
	_grupo_der.offset_bottom = -118.0 * u
	for g in [_grupo_izq, _grupo_der]:
		var cap := g.get_child(0) as Label
		if cap != null:
			cap.add_theme_font_size_override("font_size", int(12.0 * u))
		var fila := g.get_child(1) as HBoxContainer
		if fila != null:
			fila.add_theme_constant_override("separation", int(12.0 * u))
	for b in _pads:
		(b as Button).custom_minimum_size = Vector2(108.0 * u, 108.0 * u)
		(b as Button).add_theme_font_size_override("font_size", int(44.0 * u))
		UiEstilo.reestilizar_boton(b as Button, u)

func _process(_dt: float) -> void:
	if Entrada.consume_pausa() and _estado != "fin":
		_estado = "pausa" if _estado == "juego" else "juego"
		get_tree().paused = _estado == "pausa"
		_hud.aviso("PAUSA — Esc para continuar" if _estado == "pausa" else "")
	if Entrada.consume_reintentar():
		get_tree().reload_current_scene()
	var f: FisicaCohete = _cohete.fisica
	var ship3d := Vector3(f.pos.x, -f.pos.y, 0.0)
	# _mundo.rotation.z = +θ y su posición dejan la nave en el mismo
	# punto global (ship3d): la cámara la mira desde +Z y la ve
	# derecha y centrada. La nave NO gira: gira el mundo en torno a
	# ella (el skybox y las estrellas quedan fijos vía _g_fijo).
	_mundo.rotation.z = f.angulo
	var ca := cos(f.angulo)
	var sa := sin(f.angulo)
	_mundo.position = ship3d - Vector3(ca * ship3d.x - sa * ship3d.y,
		sa * ship3d.x + ca * ship3d.y, ship3d.z)
	_cam.position = ship3d + Vector3(0, 0, Fondo3DScript.DIST_CAMARA)
	_cam.look_at(ship3d, Vector3.UP)
	var alt_norm: float = clamp(f.h / FisicaCohete.H_META, 0.0, 1.0)
	_sky_mat.set_shader_parameter("alt", alt_norm)
	_fondo.update(f.pos, ship3d, alt_norm, f.angulo)
	# la aguja del radar apunta a la luna en pantalla: el desvío local
	# (mundo) rotado por +θ y con y invertida a coords de pantalla.
	var local: Vector3 = _fondo.luna_local_3d() - ship3d
	var global := Vector3(ca * local.x - sa * local.y,
		sa * local.x + ca * local.y, local.z)
	_hud.update(f, Vector2(global.x, -global.y))
	if _estado == "juego" and f.fin != "":
		_estado = "fin"
		_cohete.set_physics_process(false)
		_overlay_fin(f)

func _overlay_fin(f: FisicaCohete) -> void:
	var capa := CanvasLayer.new()
	capa.layer = 5  # por encima del HUD (2) y de los botones táctiles (1)
	_overlay = capa
	add_child(capa)
	var u := UiEstilo.escala(get_viewport().get_visible_rect().size)
	var fondo := ColorRect.new()
	fondo.color = Color(0.02, 0.01, 0.008, 0.72)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.add_child(fondo)
	# panel de cristal centrado: título + filas de telemetría + botón
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.add_child(centro)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiEstilo.estilo_panel(u, true))
	centro.add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", int(14.0 * u))
	panel.add_child(caja)
	var titulo := UiEstilo.crear_etiqueta("", u, 42.0, UiEstilo.TEXTO, 500.0)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(titulo)
	var dur := (Time.get_ticks_msec() - _t0) * 0.001
	var detalle := UiEstilo.crear_etiqueta("", u, 19.0, UiEstilo.DIM, 400.0)
	detalle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(detalle)
	if f.fin == "aterrizado":
		titulo.text = "¡ATERRIZAJE SUAVE!"
		titulo.add_theme_color_override("font_color", UiEstilo.OK)
		detalle.text = "combustible %d%%   ·   impacto %.1f m/s   ·   duración %.1f s" % [
			int(round(100.0 * f.combustible / FisicaCohete.M_COMB_INI)),
			f.vh_impacto, dur]
	else:
		titulo.text = "HAS CHOCADO"
		titulo.add_theme_color_override("font_color", UiEstilo.PELIGRO)
		detalle.text = "%s   ·   duración %.1f s" % [f.motivo_fin, dur]
	var b := UiEstilo.crear_boton("REINTENTAR", u, true, Vector2(280.0, 60.0))
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.pressed.connect(func() -> void: get_tree().reload_current_scene())
	caja.add_child(b)
	var nota := UiEstilo.crear_etiqueta(
		"toca REINTENTAR para probar de nuevo" if DisplayServer.is_touchscreen_available()
		else "R para reintentar", u, 14.0, UiEstilo.DIM, 400.0)
	nota.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(nota)

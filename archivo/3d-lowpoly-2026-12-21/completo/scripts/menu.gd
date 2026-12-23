extends Node2D
## Menú nuevo (estilo panel de misión): consola de cristal centrada
## sobre el cielo del juego, con eyebrow de misión, título grande,
## botones a ancho completo y panel de controles. Enter/Espacio
## (botón con foco) = jugar; Esc = salir. Escala con UiEstilo.

var _u := 1.0
var _panel: Control

func _ready() -> void:
	var vp := get_viewport().get_visible_rect().size
	_u = UiEstilo.escala(vp)
	var ui := CanvasLayer.new()
	add_child(ui)
	# fondo pintado por GPU propio del menú (shaders/menu_fondo.gdshader):
	# degradado, nebulosas, cúmulos bajos y estrellas con parpadeo.
	# Sin texturas repetidas ni sprites de circulo.png sueltos.
	var fondo := ColorRect.new()
	fondo.color = Color.WHITE
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/menu_fondo.gdshader")
	fondo.material = sm
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	ui.add_child(fondo)
	# chip de estado arriba-izquierda, como una consola de misión
	var chip := PanelContainer.new()
	chip.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	chip.offset_left = 20.0 * _u
	chip.offset_top = 18.0 * _u
	chip.offset_right = 20.0 * _u + 150.0 * _u
	chip.offset_bottom = 18.0 * _u + 38.0 * _u
	chip.add_theme_stylebox_override("panel", UiEstilo.estilo_panel(_u))
	chip.add_child(UiEstilo.crear_etiqueta("SYS · ONLINE", _u, 12.0, UiEstilo.OK, 400.0))
	ui.add_child(chip)
	# consola centrada
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(centro)
	var consola := PanelContainer.new()
	consola.custom_minimum_size = Vector2(440.0 * _u, 0)
	consola.add_theme_stylebox_override("panel", UiEstilo.estilo_panel(_u, true))
	centro.add_child(consola)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", int(14.0 * _u))
	consola.add_child(caja)
	var eyebrow := UiEstilo.crear_etiqueta("MISIÓN · TIERRA → LUNA", _u, 12.0, UiEstilo.ACENTO, 400.0)
	eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(eyebrow)
	var titulo := UiEstilo.crear_etiqueta("COSMOLIA", _u, 56.0, UiEstilo.TEXTO, 500.0)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(titulo)
	var sub := UiEstilo.crear_etiqueta("despegue · ascenso · aterrizaje lunar", _u, 18.0, UiEstilo.DIM, 400.0)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(sub)
	var espacio := Control.new()
	espacio.custom_minimum_size = Vector2(0, 10.0 * _u)
	caja.add_child(espacio)
	var jugar := _boton(caja, "JUGAR", Vector2(360.0, 68.0), true)
	jugar.pressed.connect(func() -> void:
		get_tree().change_scene_to_file("res://scenes/mision.tscn"))
	_boton(caja, "CÓMO JUGAR", Vector2(360.0, 56.0), false).pressed.connect(
		func() -> void: _panel.visible = true)
	_boton(caja, "SALIR", Vector2(360.0, 56.0), false).pressed.connect(
		func() -> void: get_tree().quit())
	var pie := UiEstilo.crear_etiqueta(
		"W / ↑ / espacio empuje · ↓ inverso · A·D girar · Esc pausa · R reintentar",
		_u, 13.0, UiEstilo.DIM, 400.0)
	pie.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pie.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caja.add_child(pie)
	jugar.grab_focus()
	_crear_panel(ui)
	add_child(Pelicula.capa())  # V6: viñeta + grano cálido también en el menú

func _boton(parent: Control, texto: String, tam: Vector2, principal: bool) -> Button:
	var b := UiEstilo.crear_boton(texto, _u, principal, tam)
	b.focus_mode = Control.FOCUS_ALL  # menú: Enter/Espacio activan el botón
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	parent.add_child(b)
	return b

## Panel CÓMO JUGAR: fondo atenuado + panel centrado con los controles.
## Se abre y se cierra sin cambiar de escena.
func _crear_panel(ui: CanvasLayer) -> void:
	_panel = Control.new()
	_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.visible = false
	ui.add_child(_panel)
	var dim := ColorRect.new()
	dim.color = Color(0.02, 0.012, 0.008, 0.65)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(dim)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_panel.add_child(centro)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiEstilo.estilo_panel(_u, true))
	centro.add_child(panel)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", int(12.0 * _u))
	panel.add_child(caja)
	var tit := UiEstilo.crear_etiqueta("CÓMO JUGAR", _u, 28.0, UiEstilo.TEXTO, 500.0)
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caja.add_child(tit)
	var txt := UiEstilo.crear_etiqueta(
		"Despega desde la Tierra y aterriza suavemente en la Luna.\n\nTeclado:\nW / ↑ / espacio — empuje\n↓ — empuje inverso\nA·D o ←·→ — girar hacia la luna\nEsc — pausa · R — reintentar\n\nTáctil: 4 flechas en pantalla\n(←·→ giran, ↑ empuje, ↓ inverso).",
		_u, 19.0, UiEstilo.DIM, 400.0)
	caja.add_child(txt)
	var cerrar := _boton(caja, "CERRAR", Vector2(260.0, 52.0), true)
	cerrar.pressed.connect(func() -> void: _panel.visible = false)

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if (event as InputEventKey).keycode == KEY_ESCAPE:
			get_tree().quit()

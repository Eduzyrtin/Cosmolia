class_name Hud
extends CanvasLayer
## HUD nuevo (rediseño total, estilo panel de misión): chips de
## telemetría cristalinos arriba (ALT / VEL), T/W abajo-centro,
## combustible segmentado abajo-izquierda, radar arriba-centro y
## minimapa abajo-derecha. Todo escala con UiEstilo.escala() y se
## recalcula al cambiar el tamaño del viewport. Sin textos sueltos
## sobre el cielo: cada dato va en su panel.

const CREMA := UiEstilo.TEXTO
const APAGADO := UiEstilo.BORDE_TENUE

static var _fv: Font

## Compat: radar/minimapa usan Hud.fuente() desde antes.
static func fuente(peso := 300.0) -> Font:
	return UiEstilo.fuente(peso)

var _alt_val: Label
var _vel_val: Label
var _tw_val: Label
var _tw_chip: PanelContainer
var _porc: Label
var _comb_cap: Label
var _puntos: Array = []
var _aviso_panel: PanelContainer
var _aviso: Label
var _aviso_t := 0.0  # segundos restantes del aviso efímero (0 = fijo)
var _radar: Radar
var _minimapa  # preload de minimapa.gd (sin class_name: la caché global de
               # clases no se actualiza en ejecuciones headless)
var _btn_pausa: Button
var _u := 1.0
var _vp_prev := Vector2.ZERO

func _ready() -> void:
	layer = 2  # por encima del mundo (el planeta no tapa al HUD)
	_radar = Radar.new()
	add_child(_radar)
	_minimapa = preload("res://scripts/minimapa.gd").new()
	add_child(_minimapa)
	# aviso central: píldora cristalina, no un Label a pantalla completa
	_aviso_panel = PanelContainer.new()
	_aviso_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_aviso_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_aviso_panel.add_theme_stylebox_override("panel",
		UiEstilo.estilo_panel(1.0))
	_aviso = UiEstilo.crear_etiqueta("", 1.0, 20.0, CREMA, 400.0)
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aviso_panel.add_child(_aviso)
	add_child(_aviso_panel)
	_aviso_panel.visible = false
	_aplicar_escala()
	get_tree().root.size_changed.connect(_on_resize)

func _on_resize() -> void:
	_aplicar_escala()

func _process(_dt: float) -> void:
	var vp := get_viewport().get_visible_rect().size
	if vp != _vp_prev:
		_vp_prev = vp
		_aplicar_escala()
	if _aviso_t > 0.0:
		_aviso_t -= _dt
		# se desvanece en el último segundo de su vida (3 s en total)
		_aviso_panel.modulate.a = clampf(_aviso_t, 0.0, 1.0)
		if _aviso_t <= 0.0:
			_aviso.text = ""
			_aviso_panel.visible = false

## Construye (una vez) los chips y la barra de combustible y les
## aplica la escala actual. Los chips son PanelContainer con dos
## etiquetas: caption diminuto + valor grande.
func _aplicar_escala() -> void:
	var vp := get_viewport().get_visible_rect().size
	_vp_prev = vp
	_u = UiEstilo.escala(vp)
	if _alt_val == null:
		_chip(Control.PRESET_TOP_LEFT, "ALTITUD", true)
		_chip(Control.PRESET_TOP_RIGHT, "VELOCIDAD", false)
		_tw_chip = _chip(Control.PRESET_CENTER_BOTTOM, "EMPUJE / PESO", true)
		_tw_val = _chip_valor(_tw_chip)
		_barra_combustible()
		# botón de pausa en pantalla (rato y táctil): bajo el chip de
		# velocidad, a la derecha. focus_mode ya es NONE en crear_boton,
		# así espacio no lo dispara accidentalmente.
		_btn_pausa = UiEstilo.crear_boton("‖  PAUSA", _u, false, Vector2(150.0, 48.0))
		_btn_pausa.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		_btn_pausa.pressed.connect(func() -> void: Entrada.pulsar_pausa())
		add_child(_btn_pausa)
	# reubica todo con la nueva escala
	_aplicar_offsets()

func _chip(preset: int, caption: String, izquierda: bool) -> PanelContainer:
	var p := PanelContainer.new()
	p.set_anchors_and_offsets_preset(preset)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UiEstilo.estilo_panel(_u))
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", int(2.0 * _u))
	p.add_child(caja)
	var cap := UiEstilo.crear_etiqueta(caption, _u, 11.0, UiEstilo.DIM, 400.0)
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if izquierda else HORIZONTAL_ALIGNMENT_RIGHT
	caja.add_child(cap)
	var val := UiEstilo.crear_etiqueta("—", _u, 26.0, CREMA, 500.0)
	val.horizontal_alignment = cap.horizontal_alignment
	caja.add_child(val)
	add_child(p)
	if caption == "ALTITUD":
		_alt_val = val
	elif caption == "VELOCIDAD":
		_vel_val = val
	p.set_meta("val", val)
	return p

func _chip_valor(p: PanelContainer) -> Label:
	return p.get_meta("val") as Label

func _barra_combustible() -> void:
	var p := PanelContainer.new()
	p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", UiEstilo.estilo_panel(_u))
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", int(6.0 * _u))
	p.add_child(caja)
	var fila := HBoxContainer.new()
	fila.add_theme_constant_override("separation", int(12.0 * _u))
	caja.add_child(fila)
	_comb_cap = UiEstilo.crear_etiqueta("COMBUSTIBLE", _u, 11.0, UiEstilo.DIM, 400.0)
	fila.add_child(_comb_cap)
	_porc = UiEstilo.crear_etiqueta("100%", _u, 16.0, UiEstilo.ACENTO, 500.0)
	fila.add_child(_porc)
	var barra := HBoxContainer.new()
	barra.add_theme_constant_override("separation", int(4.0 * _u))
	caja.add_child(barra)
	for i in range(12):
		var seg := ColorRect.new()
		seg.color = CREMA
		seg.custom_minimum_size = Vector2(16.0 * _u, 10.0 * _u)
		seg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		barra.add_child(seg)
		_puntos.append(seg)
	add_child(p)
	p.set_meta("combustible", true)

func _aplicar_offsets() -> void:
	var u := _u
	# chips: esquinas superiores con margen de panel
	var chips := get_children()
	for c in chips:
		if not (c is PanelContainer):
			continue
		var p := c as PanelContainer
		p.add_theme_stylebox_override("panel", UiEstilo.estilo_panel(u))
		# reescala las etiquetas hijas de cada chip
		var caja := p.get_child(0) as VBoxContainer
		if caja != null:
			for k in caja.get_child_count():
				var l := caja.get_child(k) as Label
				if l != null and not l.text.begins_with("COMBUST"):
					# caption vs valor por posición en la columna
					l.add_theme_font_size_override("font_size",
						int((11.0 if k == 0 else 26.0) * u))
	# posiciones fijas por ancla
	for c in chips:
		if not (c is PanelContainer):
			continue
		var p := c as PanelContainer
		if p.has_meta("val") and p.get_meta("val") == _alt_val:
			p.offset_left = 20.0 * u
			p.offset_top = 18.0 * u
			p.offset_right = 20.0 * u + 190.0 * u
			p.offset_bottom = 18.0 * u + 74.0 * u
		elif p.has_meta("val") and p.get_meta("val") == _vel_val:
			p.offset_left = -20.0 * u - 190.0 * u
			p.offset_top = 18.0 * u
			p.offset_right = -20.0 * u
			p.offset_bottom = 18.0 * u + 74.0 * u
		elif p == _tw_chip:
			p.offset_left = -110.0 * u
			p.offset_top = -92.0 * u
			p.offset_right = 110.0 * u
			p.offset_bottom = -18.0 * u
		elif p.get_meta("combustible", false):
			p.offset_left = 20.0 * u
			p.offset_top = -96.0 * u
			p.offset_right = 20.0 * u + 260.0 * u
			p.offset_bottom = -18.0 * u
	if _btn_pausa != null:
		_btn_pausa.custom_minimum_size = Vector2(150.0 * u, 48.0 * u)
		_btn_pausa.offset_left = -20.0 * u - 150.0 * u
		_btn_pausa.offset_top = 18.0 * u + 74.0 * u + 10.0 * u
		_btn_pausa.offset_right = -20.0 * u
		_btn_pausa.offset_bottom = 18.0 * u + 74.0 * u + 10.0 * u + 48.0 * u
		_btn_pausa.add_theme_font_size_override("font_size", int(18.0 * u))
	# aviso: píldora centrada, ligeramente por encima del centro;
	# nunca más ancha que el 90 % del viewport (en vertical 720 px)
	var mitad_aviso: float = minf(430.0 * u, get_viewport().get_visible_rect().size.x * 0.45)
	_aviso_panel.offset_left = -mitad_aviso
	_aviso_panel.offset_top = -100.0 * u
	_aviso_panel.offset_right = mitad_aviso
	_aviso_panel.offset_bottom = -30.0 * u
	_aviso_panel.add_theme_stylebox_override("panel", UiEstilo.estilo_panel(u))
	_aviso.add_theme_font_size_override("font_size", int(19.0 * u))
	# segmentos de combustible a la nueva escala
	for seg in _puntos:
		(seg as ColorRect).custom_minimum_size = Vector2(16.0 * u, 10.0 * u)
	if _comb_cap != null:
		_comb_cap.add_theme_font_size_override("font_size", int(11.0 * u))
	if _porc != null:
		_porc.add_theme_font_size_override("font_size", int(16.0 * u))

## Con coma decimal: ALT «012,4», T/W «1,4», VEL entero «340».
## Estática: la usan también el radar y quien quiera formatear igual.
static func _coma(v: float, dec: int, enteros := 0) -> String:
	var i := int(floor(v))
	var p := 1.0
	for k in range(dec):
		p *= 10.0
	var d := int(round((v - i) * p))
	if d >= int(p):
		i += 1
		d -= int(p)
	var ds := str(d)
	while ds.length() < dec:
		ds = "0" + ds
	var ent := str(i)
	while ent.length() < enteros:
		ent = "0" + ent
	return ent + ("," + ds if dec > 0 else "")

func update(f: FisicaCohete, luna_offset := Vector2.INF) -> void:
	_alt_val.text = "%s km" % _coma(f.h / 1000.0, 1, 3)
	# Al acercarse a la Luna el chip de velocidad se reparte en
	# radial (↓, hacia el disco) y tangencial (↔): sin eso no se veía
	# por qué un contacto «lento» en total daba choque. Verde = dentro
	# de los límites de aterrizaje; ámbar/rojo = fuera.
	var d_luna: float = (f.pos - FisicaCohete.centro_luna()).length()
	if d_luna < FisicaCohete.R_JUEGO_L + 1500.0:
		var u: Vector2 = (f.pos - FisicaCohete.centro_luna()) / max(d_luna, 1e-6)
		var radial: float = abs(f.vel.dot(u))
		var tang: float = abs(f.vel.x * u.y - f.vel.y * u.x)
		_vel_val.text = "↓%s · ↔%s" % [_coma(radial, 0, 3), _coma(tang, 0, 3)]
		_vel_val.add_theme_color_override("font_color",
			UiEstilo.OK if (radial <= FisicaCohete.V_CHOCAR and tang <= FisicaCohete.V_CHOCAR_X)
			else (UiEstilo.ACENTO if tang <= FisicaCohete.V_CHOCAR_X else UiEstilo.PELIGRO))
	else:
		_vel_val.text = "%s m/s" % _coma(f.vel.length(), 0, 3)
		_vel_val.add_theme_color_override("font_color", CREMA)
	var tw := f.relacion_empuje_peso()
	if is_inf(tw):
		_tw_val.text = "SIN PESO"
		_tw_val.add_theme_color_override("font_color", UiEstilo.OK)
	else:
		_tw_val.text = _coma(tw, 1)
		_tw_val.add_theme_color_override("font_color", CREMA)
	var n := int(round(12.0 * f.combustible / FisicaCohete.M_COMB_INI))
	for i in range(_puntos.size()):
		(_puntos[i] as ColorRect).color = CREMA if i < n else APAGADO
	_porc.text = "%d%%" % int(round(100.0 * f.combustible / FisicaCohete.M_COMB_INI))
	_radar.update(f, luna_offset)
	_minimapa.update(f)

func aviso(texto: String, durar := 0.0) -> void:
	_aviso.text = texto
	_aviso_panel.visible = true
	_aviso_panel.modulate.a = 1.0
	_aviso_t = durar

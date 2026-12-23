class_name UiEstilo
extends RefCounted
## Interfaz de los bocetos 09 y 11: texto suelto sobre el cielo, sin paneles
## ni cajas, del color de la gama que toque (de serie, dorado). Las letras van sin
## contorno: lo que las separa del fondo es un velo (columna, sombreado). Fuente:
## JetBrains Mono (OFL), variable en peso.

static var DATO := Color("#ffcf7d", 0.92)     # datos del HUD y opciones
static var TENUE := Color("#ffcf7d", 0.66)    # rótulos y ayudas
static var TEXTO := Color("#fff0d2")          # títulos y opción elegida
static var APAGADO := Color("#452408", 0.85)  # puntos de combustible gastados
static var PELIGRO := Color("#ff7a4d")
static var SOMBRA := Color(0.02, 0.012, 0.008, 0.75)
static var de_dia := false                    # gama de fondo claro

## Pone los colores de una gama de Estilos; vacía, los dorados.
static func tema(gama: Array) -> void:
	de_dia = false
	if gama.is_empty():
		DATO = Color("#ffcf7d", 0.92)
		TEXTO = Color("#fff0d2")
		APAGADO = Color("#452408", 0.85)
		PELIGRO = Color("#ff7a4d")
		SOMBRA = Color(0.02, 0.012, 0.008, 0.75)
	else:
		var c: Array[Color] = []
		for s: String in gama:
			c.append(Color(s))
		de_dia = c[0].get_luminance() > c[4].get_luminance()
		DATO = Color(c[3].lerp(c[4], 0.25), 0.94)
		TEXTO = c[4]
		APAGADO = Color(c[1].lerp(c[2], 0.35), 0.85)
		SOMBRA = Color(c[0], 0.75)
		PELIGRO = Color("#ff7a4d")
		if de_dia:
			PELIGRO = Color("#c4260c")
		elif c[3].s > 0.5 and (c[3].h < 0.10 or c[3].h > 0.95):
			PELIGRO = Color("#ffe84d")  # sobre rojos, el naranja no se distingue
	if Ajustes.daltonismo:
		# azul contra los cálidos y ámbar contra los fríos y los rosas, que llevan
		# azul: se separan con cualquier daltonismo. Y los rótulos, menos apagados
		var calido := DATO.h < 0.20 or DATO.h > 0.96
		PELIGRO = Color("#0046b8") if de_dia else (Color("#5cc4ff") if calido else Color("#ffb000"))
	TENUE = Color(DATO, 0.86 if Ajustes.daltonismo else 0.66)

static var _fuentes := {}

static func fuente(peso := 400) -> Font:
	if not _fuentes.has(peso):
		var f := FontVariation.new()
		f.base_font = load("res://assets/fonts/JetBrainsMono.ttf")
		f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): peso}
		_fuentes[peso] = f
	return _fuentes[peso]

## Escala del texto según el lado menor de la pantalla (720 = 1). En una
## pantalla táctil se agranda: un móvil mide unos 7 cm de ancho. En las casi
## cuadradas (plegables, tabletas) manda el otro lado: las pantallas en dos
## columnas piden 900 de ancho, y en una, 715 de alto.
##
## Con TEXTO GRANDE crece todo un tercio, menos lo que diga `crece`: donde no
## queda sitio, encoge() lo ajusta.
const GRANDE := 1.33

static func escala(vp: Vector2, crece := true) -> float:
	return _escala(vp) * (GRANDE if Ajustes.grande and crece else 1.0)

static func _escala(vp: Vector2) -> float:
	var u := minf(vp.x, vp.y) / 720.0
	if DisplayServer.is_touchscreen_available():
		u *= 1.35
	return minf(u, vp.x / 900.0 if vp.x > vp.y else vp.y / 715.0)

static func etiqueta(texto: String, tam: float, color := TENUE, peso := 400) -> Label:
	var l := Label.new()
	l.text = texto
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", fuente(peso))
	l.add_theme_font_size_override("font_size", int(round(tam)))
	l.add_theme_color_override("font_color", color)
	return l

## Parte en líneas lo que no cabe en `ancho` píxeles. Los puntos que separan
## datos no se quedan colgando al principio ni al final de una línea.
static func partir(texto: String, tam: float, ancho: float) -> String:
	var caben := int(ancho / maxf(fuente().get_string_size("0", HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(tam))).x, 1.0))
	var lineas := PackedStringArray()
	for linea in texto.split("\n"):
		while linea.length() > caben:
			# líneas parecidas, mejor que una llena y otra con una palabra
			var justo := mini(caben, ceili(linea.length() / ceilf(float(linea.length()) / caben)) + 6)
			var corte := linea.rfind("  ·  ", justo)
			if corte < justo / 3:
				corte = linea.rfind(" ", justo)
			if corte <= 0:
				break
			lineas.append(linea.left(corte).trim_suffix(" ·").strip_edges())
			linea = linea.substr(corte).strip_edges().trim_prefix("·").strip_edges()
		lineas.append(linea)
	return "\n".join(lineas)

## Los mandos, en una táctil o con teclado.
static func controles() -> String:
	if Mando.usando:
		return Mando.controles()
	return Idioma.t("▲ empuje  ·  ▼ empuje inverso  ·  ◀ ▶ girar") if DisplayServer.is_touchscreen_available() \
		else Idioma.t("W, ↑ o espacio: empuje  ·  ↓: empuje inverso\nA·D o ←·→: girar  ·  F: avance rápido\nEsc: pausa  ·  R: reintentar")

## Nota de cero a tres estrellas. Dibujadas: la fuente no trae ese signo.
static func estrellas(n: int, tam: float) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.custom_minimum_size = Vector2(tam * 3.9, tam * 1.15)
	c.draw.connect(func() -> void:
		for i in 3:
			estrella(c, Vector2(c.size.x * 0.5 + (i - 1) * tam * 1.3, tam * 0.6), tam, i < n))
	return c

static func estrella(c: CanvasItem, centro: Vector2, tam: float, llena: bool) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		pts.append(centro + Vector2.from_angle(TAU * k / 10.0 - PI / 2.0) * tam * (0.55 if k % 2 == 0 else 0.23))
	if llena:
		c.draw_colored_polygon(pts, DATO)
	pts.append(pts[0])
	c.draw_polyline(pts, DATO if llena else Color(DATO, 0.5), tam * 0.035, true)

## Opción de menú: solo texto; la elegida se aclara y se subraya.
static func opcion(texto: String, tam: float) -> Button:
	var b := Button.new()
	b.text = texto
	b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	b.add_theme_font_override("font", fuente(500))
	b.add_theme_font_size_override("font_size", int(round(tam)))
	b.add_theme_color_override("font_color", DATO)
	for estado: String in ["font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(estado, TEXTO)
	for estado: String in ["normal", "hover", "pressed", "focus"]:
		var raya := StyleBoxFlat.new()
		raya.bg_color = Color.TRANSPARENT
		raya.border_color = Color(DATO, 0.0 if estado == "normal" else 0.8)
		raya.border_width_bottom = maxi(1, int(tam * 0.06))
		raya.set_content_margin_all(tam * 0.42)
		raya.content_margin_left = tam * 0.7
		raya.content_margin_right = tam * 0.7
		b.add_theme_stylebox_override(estado, raya)
	return b

## Un velo que baja desde arriba y se deshace, para leer sobre las nubes sin
## ponerle sombra a cada letra. `hasta` = qué parte de la pantalla ocupa.
static func sombreado(capa: CanvasLayer, fuerza: float, hasta: float) -> void:
	var velo := TextureRect.new()
	var degradado := GradientTexture2D.new()
	degradado.gradient = Gradient.new()
	degradado.gradient.colors = PackedColorArray([Color(SOMBRA, fuerza), Color(SOMBRA, fuerza * 0.82), Color(SOMBRA, 0.0)])
	degradado.gradient.offsets = PackedFloat32Array([0.0, 0.5, 1.0])
	degradado.fill_to = Vector2(0, 1)
	velo.texture = degradado
	velo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	velo.anchor_bottom = hasta
	velo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(velo)

## Un hueco entre un grupo de cosas y el siguiente.
static func aire(caja: Control, alto: float) -> void:
	var hueco := Control.new()
	hueco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hueco.custom_minimum_size.y = alto
	caja.add_child(hueco)

## Columna centrada en pantalla sobre un velo oscuro (pausa, final, ayuda).
static func columna(capa: CanvasLayer, velo: float, separacion: float) -> VBoxContainer:
	var fondo := ColorRect.new()
	fondo.color = Color(SOMBRA, velo)
	fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	capa.add_child(fondo)
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	capa.add_child(centro)
	var caja := VBoxContainer.new()
	caja.add_theme_constant_override("separation", int(separacion))
	centro.add_child(caja)
	centro.sort_children.connect(encoge.bind(centro, caja))
	return caja

## Si una columna no cabe en la pantalla, la encoge entera lo justo.
static func encoge(centro: Control, caja: Control) -> void:
	var pide := caja.get_combined_minimum_size()
	var vp := centro.get_viewport_rect().size
	if pide.x <= 0.0 or pide.y <= 0.0:
		return
	var k := minf(1.0, minf(vp.x * 0.97 / pide.x, vp.y * float(caja.get_meta("alto", 0.96)) / pide.y))
	# con más de lo que cabe, `centro` mide más que la pantalla: que su medio
	# caiga en el de ella
	centro.pivot_offset = (vp - centro.size.max(pide) * k) * 0.5 / (1.0 - k) if k < 1.0 else Vector2.ZERO
	centro.scale = Vector2.ONE * k

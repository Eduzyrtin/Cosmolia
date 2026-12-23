class_name Lector
extends ScrollContainer
## Un texto largo que se baja con el dedo, la rueda, las flechas o el mando.

const PASO := 900.0        # px/s con la tecla pulsada
const POR_TROZO := 40      # párrafos en cada etiqueta: solo se pintan las que se ven

var _baja := 0.0

func _init(texto: String, tam: float, medida: Vector2) -> void:
	custom_minimum_size = medida
	horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var caja := VBoxContainer.new()
	caja.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	caja.mouse_filter = Control.MOUSE_FILTER_PASS
	caja.add_theme_constant_override("separation", 0)
	add_child(caja)
	var parrafos := seguido(texto).split("\n")
	for i in range(0, parrafos.size(), POR_TROZO):
		var l := UiEstilo.etiqueta("\n".join(parrafos.slice(i, i + POR_TROZO)), tam, UiEstilo.DATO)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caja.add_child(l)

## Junta las líneas cortadas a 70 u 80 letras, para que cada pantalla las parta
## a su ancho. Las cortas y las que empiezan con sangría se dejan como están.
static func seguido(texto: String) -> String:
	var t := PackedStringArray()
	var larga := false
	for linea in texto.replace("\r", "").split("\n"):
		var limpia := linea.strip_edges()
		if larga and limpia != "" and not linea.begins_with("  ") and not limpia.begins_with("©") and not limpia.begins_with("License: "):
			t[-1] += " " + limpia
		else:
			t.append(limpia)
		larga = linea.length() > 54
	return "\n".join(t)

func _process(delta: float) -> void:
	var va := Input.get_axis("ui_up", "ui_down")
	if va == 0.0:
		_baja = 0.0
		return
	_baja += va * PASO * delta
	scroll_vertical += int(_baja)
	_baja -= int(_baja)

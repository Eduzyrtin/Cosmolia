class_name UiEstilo
extends RefCounted
## Sistema de estilo de interfaz NUEVO (rediseño total): panel de
## control de misión retro-futurista. Cristal oscuro translúcido,
## borde fino crema, esquinas marcadas, etiquetas diminutas en
## mayúsculas y valores grandes en mono. Sin gradientes ni sombras
## de «por defecto»: todo con StyleBoxFlat y colores planos.
## Fuente: JetBrains Mono (OFL), pesos 300/400/500.

const FONDO := Color(0.05, 0.035, 0.025, 0.84)        # cristal oscuro
const FONDO_CLARO := Color(0.11, 0.075, 0.045, 0.92)  # hover / principal
const FONDO_PRESIONADO := Color(0.20, 0.13, 0.06, 0.96)
const BORDE := Color(0.93, 0.80, 0.54, 0.95)          # crema fino
const BORDE_TENUE := Color(0.93, 0.80, 0.54, 0.35)
const TEXTO := Color(1.0, 0.95, 0.84, 1.0)
const DIM := Color(0.80, 0.66, 0.45, 0.95)
const ACENTO := Color(1.0, 0.72, 0.30, 1.0)           # ámbar
const OK := Color(0.50, 1.0, 0.55, 1.0)
const PELIGRO := Color(1.0, 0.42, 0.30, 1.0)

static var _fv: Font

static func fuente(peso := 400.0) -> Font:
	if _fv == null:
		var ff := load("res://assets/fonts/JetBrainsMono.ttf") as FontFile
		ff.set_variation_coordinates(0, {"Weight": peso})
		_fv = ff
	return _fv

## Factor de escala desde el lado MENOR del viewport: 1.0 en
## 1280x720 y en 720x1280, 0.8 en pantallas pequeñas, 1.5 tope.
static func escala(vp: Vector2) -> float:
	return clampf(minf(vp.x, vp.y) / 720.0, 0.8, 1.5)

## Panel de cristal: fondo oscuro, borde crema fino, esquinas
## redondeadas y esquinas marcadas con dos trazos cortos.
static func estilo_panel(u: float, principal := false) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = FONDO_CLARO if principal else FONDO
	sb.border_color = BORDE
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(int(10.0 * u))
	sb.content_margin_left = 14.0 * u
	sb.content_margin_right = 14.0 * u
	sb.content_margin_top = 10.0 * u
	sb.content_margin_bottom = 10.0 * u
	return sb

static func _estilo_boton(u: float, fondo: Color, borde: Color) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = fondo
	sb.border_color = borde
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(int(8.0 * u))
	sb.content_margin_left = 20.0 * u
	sb.content_margin_right = 20.0 * u
	sb.content_margin_top = 12.0 * u
	sb.content_margin_bottom = 12.0 * u
	return sb

## Botón del nuevo estilo: sin foco visible molesto, estados
## completos y fuente mono. El llamante conecta pressed /
## button_down / button_up según el caso.
static func crear_boton(texto: String, u: float, principal := false,
		tam := Vector2.ZERO) -> Button:
	var b := Button.new()
	b.text = texto
	b.focus_mode = Control.FOCUS_NONE
	if tam != Vector2.ZERO:
		b.custom_minimum_size = tam * u
	b.add_theme_font_override("font", fuente(500.0 if principal else 400.0))
	b.add_theme_font_size_override("font_size", int(22.0 * u))
	b.add_theme_color_override("font_color", TEXTO)
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 0.95))
	b.add_theme_color_override("font_pressed_color", Color(1.0, 1.0, 0.95))
	b.add_theme_color_override("font_focus_color", TEXTO)
	var fondo := FONDO_CLARO if principal else FONDO
	b.add_theme_stylebox_override("normal", _estilo_boton(u, fondo, BORDE))
	b.add_theme_stylebox_override("hover", _estilo_boton(u, FONDO_CLARO, BORDE))
	b.add_theme_stylebox_override("pressed", _estilo_boton(u, FONDO_PRESIONADO, BORDE))
	b.add_theme_stylebox_override("focus", _estilo_boton(u, fondo, BORDE))
	b.add_theme_stylebox_override("disabled", _estilo_boton(u, FONDO, BORDE_TENUE))
	return b

## Reaplica los StyleBoxFlat de un botón a una nueva escala (para
## redimensionados: sin esto el radio/márgenes quedan de la escala
## inicial). Devuelve el botón para encadenar.
static func reestilizar_boton(b: Button, u: float, principal := false) -> Button:
	var fondo := FONDO_CLARO if principal else FONDO
	b.add_theme_stylebox_override("normal", _estilo_boton(u, fondo, BORDE))
	b.add_theme_stylebox_override("hover", _estilo_boton(u, FONDO_CLARO, BORDE))
	b.add_theme_stylebox_override("pressed", _estilo_boton(u, FONDO_PRESIONADO, BORDE))
	b.add_theme_stylebox_override("focus", _estilo_boton(u, fondo, BORDE))
	b.add_theme_stylebox_override("disabled", _estilo_boton(u, FONDO, BORDE_TENUE))
	return b

## Etiqueta del nuevo estilo: mono, tamaño y color dados.
static func crear_etiqueta(texto: String, u: float, tam: float,
		color: Color, peso := 400.0) -> Label:
	var l := Label.new()
	l.text = texto
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", fuente(peso))
	l.add_theme_font_size_override("font_size", int(tam * u))
	l.add_theme_color_override("font_color", color)
	return l

## Dibuja las esquinas marcadas de un rectángulo (ticks de 8 px).
## Para CanvasItem (_draw de radar/minimapa): un trazo corto por
## esquina, en crema.
static func esquinas(ci: CanvasItem, rect: Rect2, u: float) -> void:
	var t: float = 8.0 * u
	var pts := [
		[rect.position, Vector2(t, 0), Vector2(0, t)],
		[Vector2(rect.end.x, rect.position.y), Vector2(-t, 0), Vector2(0, t)],
		[rect.position + Vector2(0, rect.size.y), Vector2(t, 0), Vector2(0, -t)],
		[rect.end, Vector2(-t, 0), Vector2(0, -t)],
	]
	for p in pts:
		ci.draw_line(p[0], p[0] + p[1], BORDE, 1.5 * u)
		ci.draw_line(p[0], p[0] + p[2], BORDE, 1.5 * u)

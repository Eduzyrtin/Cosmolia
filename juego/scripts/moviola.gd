class_name Moviola
extends CanvasLayer
## La repetición del final de un vuelo: los últimos segundos a cámara lenta, en
## el mismo mundo, una y otra vez. De ahí sale la foto: la nave posada con su
## llegada entera detrás, en varias posturas, y los datos al pie.

signal cerrada

const SEGUNDOS := 4.5       # de vuelo que se repiten
const PAUSA := 1.6          # y lo que se queda quieta al final
const HUECO := 58.0         # m entre las posturas de la foto
const POSTURAS := 7

var postal := Callable()     # el texto de la postal de este vuelo, si vale para una
var _mundo: Mundo
var _cohete: Cohete
var _rollo: Repeticion
var _datos := ""            # pie de la foto
var _nota := 0
var _choca := false
var _planta := false        # en este final se planta la bandera
var _t := 0.0
var _espera := 0.0
var _botones: BoxContainer
var _rotulo: Label
var _aviso: Label
var _pie: VBoxContainer
var _codigo: Control        # la postal, en un QR
var _ocupada := false       # haciendo la foto

func _init(mundo: Mundo, cohete: Cohete, rollo: Repeticion, datos: String, nota: int) -> void:
	layer = 6
	_mundo = mundo
	_cohete = cohete
	_rollo = rollo
	_datos = datos
	_nota = nota
	_choca = cohete.fisica.fin == "chocado"
	_planta = cohete.fisica.fin == "aterrizado" and not cohete.fisica.vuelta

func _ready() -> void:
	var u := UiEstilo.escala(get_viewport().get_visible_rect().size)
	_velo(false, 150.0 * u)
	var velo := _velo(true, 130.0 * u)
	_rotulo = UiEstilo.etiqueta(Idioma.t("REPETICIÓN"), 15.0 * u, UiEstilo.TENUE)
	_rotulo.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_rotulo.offset_top = 22.0 * u
	add_child(_rotulo)
	var abajo := VBoxContainer.new()
	abajo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	abajo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	abajo.offset_bottom = -14.0 * u
	abajo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(abajo)
	_aviso = UiEstilo.etiqueta("", 14.0 * u, UiEstilo.DATO)
	abajo.add_child(_aviso)
	_botones = BoxContainer.new()
	_botones.alignment = BoxContainer.ALIGNMENT_CENTER
	_botones.add_theme_constant_override("separation", int(26.0 * u))
	abajo.add_child(_botones)
	var foto := _boton(Idioma.t("COMPARTIR") if Foto.comparte() else Idioma.t("GUARDAR IMAGEN"), 22.0 * u, _foto)
	if postal.is_valid():
		_boton(Idioma.t("COPIAR POSTAL"), 22.0 * u, _copiar_postal)
	_boton(Idioma.t("VOLVER"), 22.0 * u, cerrar)
	var cabe := get_viewport().get_visible_rect().size.x * 0.97
	if _botones.get_combined_minimum_size().x > cabe:  # tres en fila, algo más pequeñas
		_botones.add_theme_constant_override("separation", int(6.0 * u))
		for b: Button in _botones.get_children():
			b.add_theme_font_size_override("font_size", int(17.0 * u))
	if _botones.get_combined_minimum_size().x > cabe:
		velo.offset_top = -260.0 * u
		_botones.vertical = true
		_botones.add_theme_constant_override("separation", 0)
	_pie = _hacer_pie(u)
	add_child(_pie)
	if postal.is_valid():
		_codigo = _hacer_codigo(u)
		add_child(_codigo)
	foto.grab_focus()
	_mundo.trayectoria.visible = false
	_mundo.trayectoria.marca.visible = false
	if _mundo.obstaculos != null:
		_mundo.obstaculos.amenaza = null
	_rebobinar()

## Sombra que se deshace desde un borde, para leer sobre una luna clara.
func _velo(abajo: bool, alto: float) -> TextureRect:
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.colors = PackedColorArray([Color(UiEstilo.SOMBRA, 0.80), Color(UiEstilo.SOMBRA, 0.0)])
	g.fill_from = Vector2(0, 1) if abajo else Vector2.ZERO
	g.fill_to = Vector2.ZERO if abajo else Vector2(0, 1)
	var v := TextureRect.new()
	v.texture = g
	v.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE if abajo else Control.PRESET_TOP_WIDE)
	if abajo:
		v.offset_top = -alto
	else:
		v.offset_bottom = alto
	add_child(v)
	return v

func _boton(texto: String, tam: float, accion: Callable) -> Button:
	var b := UiEstilo.opcion(texto, tam)
	b.pressed.connect(Sonido.tocar.bind("toque"))
	b.pressed.connect(accion)
	_botones.add_child(b)
	return b

## Este vuelo, en un texto para mandárselo a alguien.
func _copiar_postal() -> void:
	if _ocupada:
		return
	DisplayServer.clipboard_set(postal.call())
	var vp := get_viewport().get_visible_rect().size
	_aviso.text = UiEstilo.partir(Idioma.t("Copiada. Pégala en un mensaje: quien la reciba volará contra ti"), 14.0 * UiEstilo.escala(vp), vp.x * 0.94)
	_aviso.add_theme_color_override("font_color", UiEstilo.DATO)

## Lo que sale escrito en la foto: el juego, dónde y cómo.
func _hacer_pie(u: float) -> VBoxContainer:
	var vp := get_viewport().get_visible_rect().size
	var c := VBoxContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	c.offset_top = 26.0 * u
	c.add_theme_constant_override("separation", int(4.0 * u))
	c.add_child(UiEstilo.etiqueta("COSMOLIA", 44.0 * u, UiEstilo.TEXTO, 200))
	c.add_child(UiEstilo.etiqueta(UiEstilo.partir(_datos, 17.0 * u, vp.x * 0.94), 17.0 * u, UiEstilo.DATO))
	if not _choca:
		c.add_child(UiEstilo.estrellas(_nota, 30.0 * u))
	c.visible = false
	return c

## El vuelo, en la esquina de la foto. Lo bastante grande para que se lea aunque
## la foto llegue encogida y comprimida, como las dejan los chats.
func _hacer_codigo(u: float) -> Control:
	var q := Qr.escribir(Postal.para_qr(postal.call()))
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.visible = false
	if q.is_empty():
		return c
	c.draw.connect(func() -> void:
		var k := get_tree().root.size.x / c.size.x       # píxeles de la foto por cada uno de estos
		var largo := maxf(c.size.x, c.size.y) * k
		var modulo := ceilf(3.0 * maxf(largo / 1600.0, 1.0)) / k
		var lado: float = modulo * (q["lado"] + 2 * Qr.BORDE)
		var p := ((c.size - Vector2.ONE * (lado + 18.0 * u)) * k).round() / k
		c.draw_rect(Rect2(p - Vector2(0.0, 14.0 * u), Vector2(lado, 15.0 * u)), Color("#fff0d2"))  # para el rótulo
		Qr.pintar(c, Rect2(p, Vector2.ONE * lado), q, Color("#1f1005"), Color("#fff0d2"))
		var fu := UiEstilo.fuente(500)
		var texto := Idioma.t("VUELA CONTRA MÍ")
		var tam := int(13.0 * u)
		while tam > 8 and fu.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x > lado * 0.9:
			tam -= 1
		var x := p.x + (lado - fu.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x) * 0.5
		c.draw_string(fu, Vector2(x, p.y + 3.0 * u), texto, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color("#1f1005")))
	return c

func _rebobinar() -> void:
	_t = _rollo.principio(SEGUNDOS)
	_espera = 0.0
	_cohete.visible = true
	if _planta:
		_mundo.quitar_bandera(_cohete.fisica.astro())
	_ver(_rollo.en(_t), 0.0)

func _process(dt: float) -> void:
	if _ocupada:
		return
	var fin := _rollo.fin()
	if _t >= fin:
		_espera += dt
		_cohete.sentido = 0.0
		if _espera > PAUSA:
			_rebobinar()
		else:
			_ver(_rollo.en(fin), 0.0)
		return
	# cada vez más despacio, hasta el toque
	var paso := dt * lerpf(0.18, 0.55, smoothstep(0.4, 2.2, fin - _t))
	var antes := _t
	_t = minf(_t + paso, fin)
	var x := _rollo.en(_t)
	_ver(x, paso)
	var polvo := _rollo.polvo_entre(antes, _t)
	if polvo > 3.0:
		_tocar_suelo(x, polvo, _choca and _t >= fin)
	if _t >= fin:
		_cohete.sentido = 0.0
		_cohete.visible = not _choca
		if _planta:
			_mundo.celebrar(_cohete.fisica.astro(), _cohete.fisica.desde())

func _tocar_suelo(x: Repeticion.Toma, polvo: float, explota: bool) -> void:
	var arriba := (x.pos - FisicaCohete.astro_en(x.pos, x.t).centro(x.t)).normalized()
	_mundo.levantar_polvo(x.pos if explota else x.pos - arriba * FisicaCohete.MITAD_NAVE, arriba, polvo, explota)
	Sonido.tocar("choque" if explota else "golpe", clampf(polvo / 35.0, 0.15, 0.8), 0.6)

func _ver(x: Repeticion.Toma, paso: float) -> void:
	_cohete.sentido = x.sentido
	_cohete.fisica.paracaidas = x.paracaidas
	_mundo.actualizar(x.pos, x.vel, x.angulo, x.t)
	if paso > 0.0:
		var a := FisicaCohete.astro_en(x.pos, x.t)
		_mundo.soltar_estela(paso, x.pos, x.vel - a.vel(x.t), x.angulo, x.sentido,
			x.pos.distance_to(a.centro(x.t)) - a.radio - FisicaCohete.MITAD_NAVE)

## Compone la imagen, la coge de la pantalla y la guarda.
func _foto() -> void:
	if _ocupada:
		return
	_ocupada = true
	var x := _rollo.en(_rollo.fin())
	_cohete.visible = not _choca
	_ver(x, 0.0)
	_cohete.sentido = 0.0
	_mundo.poner_posturas(_rollo.posturas(HUECO, POSTURAS), x)
	if _planta:
		_mundo.celebrar(_cohete.fisica.astro(), _cohete.fisica.desde(), true)
	if _choca:
		_tocar_suelo(x, 30.0, true)
	_botones.visible = false
	_rotulo.visible = false
	_aviso.visible = false
	_pie.visible = true
	if _codigo != null:
		_codigo.visible = true
	for i in (14 if _choca else 4):
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	_mundo.destellar(0.6)
	_mundo.quitar_posturas()
	_pie.visible = false
	if _codigo != null:
		_codigo.visible = false
	_botones.visible = true
	_rotulo.visible = true
	_aviso.visible = true
	var u := UiEstilo.escala(get_viewport().get_visible_rect().size)
	var hecho := {"bien": false, "texto": Idioma.t("No se ha podido guardar")}
	if img != null and not img.is_empty():
		hecho = Foto.guardar(img, "Cosmolia  ·  " + _datos)
	_aviso.text = UiEstilo.partir(hecho["texto"], 14.0 * u, get_viewport().get_visible_rect().size.x * 0.94)
	_aviso.add_theme_color_override("font_color", UiEstilo.DATO if hecho["bien"] else UiEstilo.PELIGRO)
	(_botones.get_child(0) as Button).grab_focus()
	_t = _rollo.fin()
	_espera = 0.0
	_ocupada = false

## Deja el mundo como estaba al acabar el vuelo.
func cerrar() -> void:
	if _ocupada:
		return
	_ver(_rollo.en(_rollo.fin()), 0.0)
	_cohete.sentido = 0.0
	_cohete.visible = not _choca
	_mundo.trayectoria.visible = true
	_mundo.trayectoria.marca.visible = true
	if _planta:
		_mundo.celebrar(_cohete.fisica.astro(), _cohete.fisica.desde(), true)
	queue_free()
	cerrada.emit()

extends Node2D
## Menú sobre el mismo mundo del juego, con la nave en la plataforma: título
## y cuatro opciones en texto suelto; lo demás (logros, cuaderno, ayuda, ajustes)
## son iconos en una esquina. Encima, las pantallas de cada cosa. Enter o Espacio eligen; Esc sale (o cierra la pantalla
## abierta). Todo toma el color del destino elegido o el fijado en el hangar;
## al cambiarlo se rehacen los textos. Lo que aún no se ha ganado con estrellas
## (Progreso) se puede mirar, pero no usar.

const ALTO_HANGAR := 420.0   # m a los que sube la nave para verla volar

var _mundo: Mundo
var _nave: Cohete
var _pelicula: CanvasLayer
var _ui: CanvasLayer
var _encima: CanvasLayer        # destino, hangar, ayuda, ajustes…
var _pantalla := Callable()     # la que la ha montado, para rehacerla
var _de_donde := Callable()     # la pantalla a la que se vuelve al cerrarla, si no es el menú
var _menu_foco := "JUGAR"       # la opción del menú que la abrió
var _foco := ""                 # a quién le toca el foco al rehacer
var _foco_volver := ""    # y a quién al volver a la pantalla de antes
var _foto := 0                  # la del álbum que se mira grande
var _alto := 0.0
var _en_hangar := false
var _muestra: Button            # la opción del hangar que enseña la bandera
var _n_suyo := -1               # el destino elegido, mientras se retoca el planeta propio
var _nota: Label               # la línea que explica la opción que se mira
var _rotulo: Label             # el nombre del icono que se mira
var _a_bordo: Control           # y la que enseña a quien viaja

func _ready() -> void:
	Reto.acabar()
	Postal.acabar()
	Tutorial.acabar()
	Viaje.acabar()
	Pareja.acabar()
	Ajustes.quitar_cerrados()
	var destino := Nivel.n
	Nivel.n = 0
	Nivel.nueva_partida()
	Nivel.astros.resize(2)  # sin más lunas tras el título
	Nivel.encargo = Encargo.new()
	Nivel.hallazgo = null
	Nivel.n = Nivel.visible(destino)
	_mundo = Mundo.new()
	add_child(_mundo)
	_nave = Cohete.new()
	_nave.set_physics_process(false)
	_mundo.poner_nave(_nave)
	_pelicula = Pelicula.capa()
	add_child(_pelicula)
	Sonido.agachar(1.0)
	Sonido.tono(Nivel.n)
	Sonido.ambiente(0.9, 0.3)
	if Fondo.hay():
		Fondo.apuntar()
	_rehacer()
	get_tree().root.size_changed.connect(_rehacer)

func _process(dt: float) -> void:
	if is_instance_valid(_muestra):
		_muestra.queue_redraw()  # que ondee
	if is_instance_valid(_a_bordo):
		_a_bordo.queue_redraw()
	var antes := _alto
	_alto = lerpf(_alto, ALTO_HANGAR if _en_hangar else 0.0, 1.0 - exp(-dt * 1.6))
	if not _en_hangar and _alto < 0.5:
		_alto = 0.0
	var arriba := Vector2.UP * _alto
	var pos := Mundo.SALIDA + arriba
	var vel := Vector2.UP * ((_alto - antes) / maxf(dt, 0.001))
	_nave.sentido = 1.0 if _en_hangar else 0.0
	_mundo.actualizar(pos, vel, 0.0)
	if _en_hangar or _alto > 0.0:
		_mundo.soltar_estela(dt, pos, vel, 0.0, _nave.sentido, _alto)

## Vuelve a montar los textos, con el tamaño y los colores que toquen ahora.
func _rehacer() -> void:
	_crear_ui()
	if _pantalla.is_valid():
		_ui.visible = false
		_pantalla.call()

func _repintar() -> void:
	_mundo.repintar()
	Pelicula.repintar(_pelicula)
	Sonido.tono(Nivel.n)
	_rehacer.call_deferred()

func _crear_ui() -> void:
	if _ui != null:
		_ui.queue_free()
	if _encima != null:
		_encima.queue_free()
		_encima = null
	_ui = CanvasLayer.new()
	_ui.layer = Hud.CAPA
	add_child(_ui)
	var vp := get_viewport_rect().size
	var u := UiEstilo.escala(vp, false)  # ya son grandes, y no hay más sitio
	UiEstilo.sombreado(_ui, 0.50, 0.62 if vp.x > vp.y else 0.55)
	var caja := VBoxContainer.new()
	caja.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	# con el texto táctil, más grande, sube para no pisar las nubes
	var apaisado := vp.x > vp.y
	caja.offset_top = vp.y * ((0.09 if DisplayServer.is_touchscreen_available() else 0.17) if apaisado else 0.21)
	if vp.x < 1040.0 * u:  # el título llegaría hasta los iconos: por debajo de ellos
		caja.offset_top = maxf(caja.offset_top, 62.0 * u)
	caja.add_theme_constant_override("separation", int(2.0 * u))
	_ui.add_child(caja)
	caja.add_child(UiEstilo.etiqueta("COSMOLIA", 68.0 * u, UiEstilo.TEXTO, 200))
	if not Fiesta.hoy().is_empty():
		caja.add_child(_texto(Fiesta.hoy()["texto"], 17.0 * u))
	UiEstilo.aire(caja, (14.0 if apaisado else 30.0) * u)
	var jugar := _del_menu(caja, "JUGAR", 30.0 * u, _jugar)
	UiEstilo.aire(caja, (6.0 if apaisado else 16.0) * u)
	# en apaisado, las otras tres en una fila: no hay alto para una columna
	var resto := BoxContainer.new()
	resto.vertical = not apaisado
	resto.alignment = BoxContainer.ALIGNMENT_CENTER
	resto.add_theme_constant_override("separation", int((22.0 if apaisado else 12.0) * u))
	caja.add_child(resto)
	if Progreso.se_ve("VIAJE LARGO"):
		_del_menu(resto, "VIAJE LARGO", 18.0 * u, _abrir_viaje)
	if Progreso.se_ve("RETO DEL DÍA"):
		_del_menu(resto, "RETO DEL DÍA", 18.0 * u, _abrir_reto)
	if Progreso.se_ve("DOS NAVES") and Pareja.cabe():
		_del_menu(resto, "DOS NAVES", 18.0 * u, _abrir_duelo)
	if Progreso.se_ve("HANGAR"):
		_del_menu(resto, "HANGAR", 18.0 * u, _abrir_hangar)
	if not apaisado and vp.x >= 700.0 * u:  # casi cuadrada: en fila, si caben, para no pisar la nave
		resto.vertical = false
		resto.add_theme_constant_override("separation", int(10.0 * u))
		if resto.get_combined_minimum_size().x > vp.x * 0.96:
			resto.vertical = true
	# de JUGAR, hacia arriba, a los iconos y al idioma
	var arriba: Array[Button] = _poner_iconos(u)
	arriba.append(_poner_idioma(u))
	jugar.focus_neighbor_top = arriba[0].get_path()
	for i in arriba.size():
		arriba[i].focus_neighbor_left = arriba[maxi(i - 1, 0)].get_path()
		arriba[i].focus_neighbor_right = arriba[mini(i + 1, arriba.size() - 1)].get_path()
		arriba[i].focus_neighbor_bottom = jugar.get_path()

## Lo que no es volar, en iconos arriba a la izquierda. El nombre sale debajo al
## pasar por encima.
func _poner_iconos(u: float) -> Array[Button]:
	var fila := HBoxContainer.new()
	fila.position = Vector2(12.0, 12.0) * u
	fila.add_theme_constant_override("separation", int(10.0 * u))
	_ui.add_child(fila)
	_rotulo = UiEstilo.etiqueta("", 13.0 * u, UiEstilo.TEXTO, 500)
	_rotulo.position = Vector2(24.0, 62.0) * u
	_ui.add_child(_rotulo)
	if Progreso.se_ve("LOGROS"):
		_icono(fila, "LOGROS", "medalla", u, _al_menu.bind("LOGROS", _abrir_logros))
	if Progreso.se_ve("CUADERNO"):
		_icono(fila, "CUADERNO", "cuaderno", u, _al_menu.bind("CUADERNO", _abrir_cuaderno))
	if Progreso.se_ve("CONTEMPLAR"):
		_icono(fila, "CONTEMPLAR", "ojo", u, func() -> void:
			Records.apuntar_visto("CONTEMPLAR")
			get_tree().change_scene_to_file("res://scenes/contemplar.tscn"))
	_icono(fila, "CÓMO JUGAR", "duda", u, _al_menu.bind("CÓMO JUGAR", _abrir_ayuda))
	_icono(fila, "AJUSTES", "rueda", u, _al_menu.bind("AJUSTES", _abrir_ajustes))
	if not (OS.has_feature("web") or OS.has_feature("android")):  # en Android se sale con «atrás»
		_icono(fila, "SALIR", "salir", u, func() -> void: get_tree().quit())
	var botones: Array[Button] = []
	botones.assign(fila.get_children())
	return botones

func _icono(fila: HBoxContainer, texto: String, dibujo: String, u: float, accion: Callable) -> void:
	var b := Button.new()
	b.name = dibujo
	b.accessibility_name = Idioma.t(texto)
	b.custom_minimum_size = Vector2.ONE * 48.0 * u
	for estado: String in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	b.pressed.connect(Sonido.tocar.bind("toque"))
	b.pressed.connect(accion)
	b.draw.connect(func() -> void:
		var mira := b.has_focus() or b.is_hovered()
		var k := UiEstilo.TEXTO if mira else UiEstilo.DATO
		b.draw_set_transform(b.size * 0.5, 0.0, Vector2.ONE * 13.0 * u)
		Iconos.pintar(b, dibujo, k)
		b.draw_set_transform(Vector2.ZERO)
		if Progreso.es_nuevo(texto):
			_punto(b, Vector2(b.size.x * 0.80, b.size.y * 0.22), u))
	for aviso: Signal in [b.mouse_entered, b.mouse_exited, b.focus_entered, b.focus_exited]:
		aviso.connect(b.queue_redraw)
		aviso.connect(_nombrar.bind(fila))
	fila.add_child(b)
	if texto == _menu_foco and not _pantalla.is_valid():
		b.grab_focus()

## Un solo nombre bajo los iconos: el del que está bajo el ratón o, si no, el del
## que tiene el foco.
func _nombrar(fila: HBoxContainer) -> void:
	var cual := ""
	for b: Button in fila.get_children():
		if b.is_hovered():
			cual = b.accessibility_name
			break
		if b.has_focus():
			cual = b.accessibility_name
	_rotulo.text = cual

## La señal de que ahí hay algo que aún no se ha mirado.
func _punto(l: CanvasItem, p: Vector2, u: float) -> void:
	l.draw_circle(p, 3.8 * u, UiEstilo.TEXTO, true, -1.0, true)

func _marcar_nuevo(b: Button, que: String, u: float) -> void:
	if Progreso.es_nuevo(que):
		b.draw.connect(func() -> void: _punto(b, Vector2(b.size.x - 5.0 * u, b.size.y * 0.24), u))

## El idioma, a mano arriba a la derecha: con una bola del mundo, para dar con él
## aunque no se entienda el que ha salido.
func _poner_idioma(u: float) -> Button:
	var b := UiEstilo.opcion(Idioma.nombre(), 15.0 * u)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	b.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	b.offset_right = -14.0 * u
	b.offset_top = 14.0 * u
	b.custom_minimum_size.y = 46.0 * u
	b.pressed.connect(Sonido.tocar.bind("toque"))
	b.pressed.connect(_ir.bind(_abrir_idiomas))
	b.draw.connect(func() -> void:
		var c := Vector2(-7.0 * u, b.size.y * 0.5)
		var r := 9.0 * u
		var color := UiEstilo.TEXTO if b.has_focus() or b.is_hovered() else UiEstilo.DATO
		b.draw_arc(c, r, 0.0, TAU, 40, color, 1.3 * u, true)
		b.draw_line(c - Vector2(r, 0), c + Vector2(r, 0), color, 1.1 * u, true)
		b.draw_line(c - Vector2(0, r), c + Vector2(0, r), color, 1.1 * u, true)
		b.draw_set_transform(c, 0.0, Vector2(0.48, 1.0))
		b.draw_arc(Vector2.ZERO, r, 0.0, TAU, 40, color, 1.6 * u, true)
		b.draw_set_transform(Vector2.ZERO))
	_ui.add_child(b)
	return b

## Un texto traducido y, si no cabe a lo ancho, partido.
func _texto(texto: String, tam: float, color := UiEstilo.TENUE, peso := 400) -> Label:
	return _suelto(Idioma.t(texto), tam, color, peso)

func _suelto(texto: String, tam: float, color := UiEstilo.TENUE, peso := 400) -> Label:
	return UiEstilo.etiqueta(UiEstilo.partir(texto, tam, get_viewport_rect().size.x * 0.94), tam, color, peso)

## Abre una pantalla; al cerrarla se vuelve a `antes`, o al menú.
func _ir(pantalla: Callable, antes := Callable()) -> void:
	_foco = ""
	_de_donde = antes
	_pantalla = pantalla
	_rehacer.call_deferred()

func _del_menu(caja: Control, texto: String, tam: float, pantalla: Callable) -> Button:
	var b := _opcion(caja, Idioma.t(texto), tam, _al_menu.bind(texto, pantalla))
	_marcar_nuevo(b, texto, UiEstilo.escala(get_viewport_rect().size, false))
	if texto == _menu_foco and not _pantalla.is_valid():
		b.grab_focus()
	return b

## Abre una pantalla desde la opción `texto` del menú, a la que se volverá.
func _al_menu(texto: String, pantalla: Callable) -> void:
	_menu_foco = texto
	Records.apuntar_visto(texto)
	_de_donde = Callable()
	_foco = ""
	_pantalla = pantalla
	_ui.visible = false
	pantalla.call()

func _opcion(caja: Control, texto: String, tam: float, accion: Callable) -> Button:
	var b := UiEstilo.opcion(texto, tam)
	b.pressed.connect(Sonido.tocar.bind("toque"))
	if accion.is_valid():
		b.pressed.connect(accion)
	caja.add_child(b)
	return b

func _abrir(titulo: String, velo := 0.74, traducir := true) -> VBoxContainer:
	_encima = CanvasLayer.new()
	_encima.layer = 5
	add_child(_encima)
	var u := UiEstilo.escala(get_viewport_rect().size)
	var caja := UiEstilo.columna(_encima, velo, 12.0 * u)
	caja.add_child(_suelto(Idioma.t(titulo) if traducir else titulo, 34.0 * u, UiEstilo.TEXTO, 300))
	UiEstilo.aire(caja, 4.0 * u)
	return caja

## Si hay ancho para cuatro casillas seguidas: en apaisado y en las casi cuadradas.
func _ancha() -> bool:
	var vp := get_viewport_rect().size
	return vp.x >= 700.0 * UiEstilo.escala(vp)

## Una rejilla de opciones de un vistazo (Valor), en `columnas` de `ancho`.
func _rejilla(caja: Control, columnas: int, ancho: float, u: float) -> GridContainer:
	var g := GridContainer.new()
	g.columns = columnas
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.add_theme_constant_override("h_separation", int(6.0 * u))
	g.add_theme_constant_override("v_separation", int(10.0 * u))
	g.set_meta("ancho", minf(ancho, get_viewport_rect().size.x * 0.96 / columnas - 6.0 * u))
	caja.add_child(g)
	return g

## La línea que explica la opción que se mira; con ninguna, dice `si_no`. Tiene
## siempre el mismo alto, para que nada se mueva al cambiar.
func _poner_nota(caja: Control, u: float, si_no := "") -> void:
	_nota = _suelto(si_no if si_no != "" else " ", 15.0 * u)
	_nota.set_meta("si_no", si_no)
	_nota.custom_minimum_size.y = 20.0 * u * (1 if _apaisado() else 2)
	_nota.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	caja.add_child(_nota)

func _anotar(texto: String) -> void:
	if not is_instance_valid(_nota):
		return
	if texto.strip_edges() == "":
		texto = _nota.get_meta("si_no")
	_nota.text = UiEstilo.partir(texto, _nota.get_theme_font_size("font_size"), get_viewport_rect().size.x * 0.92)

## Las estrellas que se tienen, arriba a la derecha.
func _contador(u: float) -> void:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_encima.add_child(c)
	c.draw.connect(func() -> void:
		var n := str(Progreso.estrellas())
		var tam := int(24.0 * u)
		var ancho := UiEstilo.fuente(500).get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var p := Vector2(c.size.x - 28.0 * u - ancho, 48.0 * u)
		c.draw_string(UiEstilo.fuente(500), p, n, HORIZONTAL_ALIGNMENT_LEFT, -1, tam, UiEstilo.TEXTO)
		UiEstilo.estrella(c, p - Vector2(20.0 * u, 8.5 * u), 22.0 * u, true))

## JUGAR: los destinos o, a quien aún no ha volado nunca, las prácticas primero.
func _jugar() -> void:
	if Ajustes.aprendido or Progreso.estrellas() > 0:
		_abrir_destinos()
		return
	var caja := _abrir("¿TU PRIMER VUELO?")
	var u := UiEstilo.escala(get_viewport_rect().size)
	caja.add_child(_texto("En un minuto aprendes a despegar, apuntar, frenar y posarte.", 17.0 * u, UiEstilo.DATO))
	_opcion(caja, Idioma.t("APRENDER A VOLAR"), 26.0 * u, _practicar).grab_focus()
	_opcion(caja, Idioma.t("YA SÉ VOLAR"), 20.0 * u, func() -> void:
		Ajustes.aprendido = true
		Ajustes.guardar()
		_rehacer.call_deferred())
	_opcion(caja, Idioma.t("VOLVER"), 18.0 * u, _cerrar)

func _practicar() -> void:
	Tutorial.empezar()
	get_tree().change_scene_to_file("res://scenes/mision.tscn")

## Los destinos, en discos de su color, y los datos del elegido. Al pasar de
## uno a otro, el juego entero toma su color.
func _abrir_destinos() -> void:
	Nivel.n = Nivel.visible(Nivel.n)
	var caja := _abrir("ELIGE DESTINO")
	var abierto := Progreso.abierto("destino", Nivel.n)
	var vp := get_viewport_rect().size
	var u := UiEstilo.escala(vp)
	var apaisado := vp.x > vp.y
	_contador(u)
	var noche: Button = null
	if Progreso.noche_abierta():
		noche = _poner_noche(u)
		var titulo := caja.get_child(0) as Label  # que no llegue a la esquina
		titulo.add_theme_font_size_override("font_size", int(34.0 * u * minf(1.0, (vp.x - 112.0 * u) / titulo.get_minimum_size().x)))
	caja.add_theme_constant_override("separation", int((6.0 if apaisado else (12.0 if vp.y > vp.x * 1.6 else 6.0)) * u))
	var fila := GridContainer.new()
	var hay_discos := Nivel.visibles()
	fila.columns = hay_discos.size() if apaisado else ceili(hay_discos.size() / 2.0)
	fila.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	fila.add_theme_constant_override("h_separation", 0)
	fila.add_theme_constant_override("v_separation", 0)
	caja.add_child(fila)
	var lado := minf(96.0 * u, vp.x * 0.95 / fila.columns)
	if not apaisado and vp.y < vp.x * 1.5:
		lado *= 0.84  # casi cuadrada: dos filas de discos y todo lo demás no caben
	var elegido: Button = null
	for i in hay_discos:
		var b := _disco(i, lado)
		fila.add_child(b)
		if i == Nivel.n:
			elegido = b
	var d := Nivel.datos()
	caja.add_child(UiEstilo.etiqueta(Nivel.nombre(), 28.0 * u, UiEstilo.TEXTO, 400))
	caja.add_child(_texto(d["texto"], 16.0 * u, UiEstilo.DATO))
	var como := PackedStringArray([Idioma.t("gravedad %s (Tierra %d)") % [Hud.coma(d["g"], 0 if d["g"] == floorf(d["g"]) else 1), int(FisicaCohete.G0)]])
	if d.has("caracter"):
		como.append(Idioma.t(Caracter.CORTO[d["caracter"]]))
	caja.add_child(_suelto("  ·  ".join(como), 14.0 * u))
	var jugar := _opcion(caja, Idioma.t("DESPEGAR") if abierto else Idioma.t("SE ABRE CON %d ESTRELLAS") % Progreso.pide("destino", Nivel.n),
		26.0 * u, func() -> void:
			if abierto:
				get_tree().change_scene_to_file("res://scenes/mision.tscn"))
	jugar.modulate.a = 1.0 if abierto else 0.6
	elegido.pressed.connect(jugar.grab_focus)
	# ← y → recorren todos aunque vayan en dos filas
	var total := fila.get_child_count()
	for i in total:
		var b: Button = fila.get_child(i)
		b.focus_neighbor_left = fila.get_child(posmod(i - 1, total)).get_path()
		b.focus_neighbor_right = fila.get_child((i + 1) % total).get_path()
	jugar.focus_neighbor_top = elegido.get_path()
	var opciones := _rejilla(caja, 4 if _ancha() else 2, 205.0 * u if _ancha() else 250.0 * u, u)
	var nombre: String = d["nombre"]
	var encargos: Array = [Encargo.LIBRE] + Nivel.encargos()
	if not Nivel.elegido in encargos:
		Nivel.elegido = Encargo.LIBRE
	var paseo := Ajustes.paseo
	var mision := _conmutar(opciones, 17.0 * u, func() -> String:
		return Idioma.t("MISIÓN: %s") % Encargo.nombre(Encargo.LIBRE if paseo else Nivel.elegido),
		func() -> void:
			if not paseo:
				Nivel.elegido = encargos[(encargos.find(Nivel.elegido) + 1) % encargos.size()],
		func() -> String:
			if paseo:
				return Idioma.t("de paseo no hay misiones")
			if encargos.size() == 1:
				return Idioma.t("llegar y posarse")
			if Nivel.elegido == Encargo.LIBRE:
				var van := 0
				for e: String in Nivel.encargos():
					van += int(Records.encargo_hecho(nombre, e))
				return Idioma.t("llegar y posarse  ·  %d de %d misiones hechas") % [van, encargos.size() - 1]
			return Encargo.texto(Nivel.elegido) + ("  ·  " + Idioma.t("hecha") if Records.encargo_hecho(nombre, Nivel.elegido) else ""))
	mision.modulate.a = 0.6 if paseo or encargos.size() == 1 else 1.0
	# a quien aún no ha llegado a ninguna parte le sobran misiones y carreras
	mision.visible = Progreso.se_ve("MISIÓN")
	var hay := Fantasma.hay(Records.clave(nombre)) and not paseo
	var fantasma := _conmutar(opciones, 17.0 * u, func() -> String:
		return Idioma.t("FANTASMA: %s") % Idioma.si_no(Ajustes.fantasma and hay),
		func() -> void:
			if hay:
				Ajustes.fantasma = not Ajustes.fantasma,
		func() -> String:
			if paseo:
				return Idioma.t("de paseo no hay carreras")
			return Idioma.t("llega una vez para volar junto a tu mejor vuelo") if not hay else (
				Idioma.t("con tu mejor vuelo al lado, en su mismo sitio") if Ajustes.fantasma \
				else Idioma.t("el destino cambia de sitio en cada partida")))
	fantasma.modulate.a = 1.0 if hay else 0.6
	fantasma.visible = Progreso.se_ve("MISIÓN")
	var dificultad := _conmutar(opciones, 17.0 * u, func() -> String:
		return Idioma.t("DIFICULTAD: %s") % Ajustes.dificultad(),
		func() -> void:
			Ajustes.otra_dificultad()
			_foco = "DIFICULTAD"
			_rehacer.call_deferred(),  # los récords van aparte
		func() -> String:
			if paseo:
				return Idioma.t("volar y mirar: ni puntos ni choques, y el combustible no se acaba")
			return Idioma.t("la nave se coloca sola y aguanta más") if Ajustes.facil \
				else Idioma.t("girar y frenar es cosa tuya"))
	_conmutar(opciones, 17.0 * u, func() -> String:
		return Idioma.t("PISTAS: %s") % Idioma.t(Ajustes.PISTAS[Ajustes.pistas]),
		func() -> void: Ajustes.pistas = (Ajustes.pistas + 1) % Ajustes.PISTAS.size(),
		func() -> String: return Idioma.t(Ajustes.PISTAS_TEXTO[Ajustes.pistas]).get_slice("  ·  ", 0) if paseo else Idioma.t(Ajustes.PISTAS_TEXTO[Ajustes.pistas]))
	jugar.focus_neighbor_bottom = (mision if mision.visible else dificultad).get_path()
	var r := Records.de(nombre)
	_poner_nota(caja, u, "" if r.is_empty() else Idioma.t("récord %d") % r["puntos"] + "  ·  %s s" % Hud.coma(r["segundos"], 1))
	_opcion(caja, Idioma.t("VOLVER"), 18.0 * u, _cerrar)
	if _foco == "disco":
		elegido.grab_focus()
	elif _foco == "NOCHE" and noche != null:
		noche.grab_focus()
	elif _foco == "DIFICULTAD":
		dificultad.grab_focus()
	else:
		jugar.grab_focus()
	_foco = ""

## La segunda vuelta, en la esquina: los mismos mundos, a oscuras. El nombre sale
## al lado al pasar por encima.
func _poner_noche(u: float) -> Button:
	var b := Button.new()
	b.name = "noche"
	b.accessibility_name = Idioma.t("DE NOCHE: %s") % Idioma.si_no(Ajustes.noche)
	b.position = Vector2(4.0, 6.0) * u
	b.custom_minimum_size = Vector2.ONE * 44.0 * u
	for estado: String in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	b.pressed.connect(Sonido.tocar.bind("toque"))
	b.pressed.connect(func() -> void:
		Ajustes.noche = not Ajustes.noche
		Ajustes.guardar()
		_foco = "NOCHE"
		_rehacer.call_deferred())
	b.draw.connect(func() -> void:
		var mira := b.has_focus() or b.is_hovered()
		var c := b.size * 0.5
		b.draw_arc(c, 19.0 * u, 0.0, TAU, 48, Color(UiEstilo.TEXTO if mira else UiEstilo.DATO, 0.9 if mira or Ajustes.noche else 0.35), 1.4 * u, true)
		_media_luna(b, c + Vector2(2.0 * u, 0.0), 10.0 * u, UiEstilo.TEXTO if Ajustes.noche or mira else UiEstilo.TENUE)
		if mira:
			var fu := UiEstilo.fuente(500)
			var p := Vector2(6.0 * u, b.size.y + 12.0 * u)
			b.draw_string(fu, p, b.accessibility_name, HORIZONTAL_ALIGNMENT_LEFT, -1, int(13.0 * u), UiEstilo.TEXTO))
	for aviso: Signal in [b.mouse_entered, b.mouse_exited, b.focus_entered, b.focus_exited]:
		aviso.connect(b.queue_redraw)
	_encima.add_child(b)
	return b

func _media_luna(l: CanvasItem, c: Vector2, r: float, color: Color) -> void:
	var pts := PackedVector2Array()
	for i in 25:
		pts.append(c + Vector2.from_angle(lerpf(-2.2, 2.2, i / 24.0) + PI) * r)
	for i in range(1, 24):
		pts.append(c + Vector2(0.45 * r, 0.0) + Vector2.from_angle(lerpf(TAU - 1.40, 1.40, i / 24.0)) * r * 0.82)
	l.draw_colored_polygon(pts, color)

## El reto de hoy: qué toca, cómo va y la racha.
func _abrir_reto() -> void:
	var caja := _abrir("RETO DEL DÍA")
	var u := UiEstilo.escala(get_viewport_rect().size)
	caja.add_theme_constant_override("separation", int(6.0 * u))
	_contador(u)
	var hoy := Reto.dia()
	var r := Reto.de(hoy)
	var cond := Reto.CONDICIONES[r["condicion"]]
	caja.add_child(_suelto(Reto.fecha(hoy), 15.5 * u))
	var disco := Button.new()
	disco.flat = true
	disco.focus_mode = Control.FOCUS_NONE
	disco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disco.custom_minimum_size = Vector2.ONE * 110.0 * u
	disco.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	disco.draw.connect(func() -> void: Discos.pintar(disco, r["destino"], 110.0 * u))
	caja.add_child(disco)
	caja.add_child(UiEstilo.etiqueta(Nivel.nombre(r["destino"]), 27.0 * u, UiEstilo.TEXTO, 400))
	caja.add_child(UiEstilo.etiqueta(Encargo.nombre(r["encargo"]), 18.0 * u, UiEstilo.DATO, 500))
	Ajustes.prestar(false)  # se juega en normal: que los límites sean esos
	var suyo := Nivel.n
	Nivel.n = r["destino"]  # que nombre el planeta del que se saldrá
	caja.add_child(_suelto(Encargo.texto(r["encargo"]), 14.5 * u))
	Nivel.n = suyo
	UiEstilo.aire(caja, 8.0 * u)
	var mejor := Records.de(Reto.clave(hoy))
	Ajustes.devolver()
	if cond["clave"] != "":
		caja.add_child(_texto(cond["nombre"], 18.0 * u, UiEstilo.DATO, 500))
		caja.add_child(_texto(cond["texto"], 14.5 * u))
	var racha := Reto.racha()
	var va := PackedStringArray()
	if not mejor.is_empty():
		va = PackedStringArray([Idioma.t("tu mejor de hoy: %d puntos") % mejor["puntos"],
			Idioma.t("cumplido") if Reto.reto_hoy() else Idioma.t("misión sin cumplir")])
	if racha > 0:
		va.append((Idioma.t("racha de %d día") if racha == 1 else Idioma.t("racha de %d días")) % racha)
	if not va.is_empty():
		caja.add_child(_suelto("  ·  ".join(va), 15.5 * u, UiEstilo.TEXTO))
	UiEstilo.aire(caja, 8.0 * u)
	_opcion(caja, Idioma.t("DESPEGAR"), 26.0 * u, func() -> void:
		Reto.empezar()
		get_tree().change_scene_to_file("res://scenes/mision.tscn")).grab_focus()
	_opcion(caja, Idioma.t("VOLVER"), 18.0 * u, _cerrar)

## El viaje largo: en qué consiste, hasta dónde se ha llegado y con qué nave.
func _abrir_viaje() -> void:
	var caja := _abrir("VIAJE LARGO")
	var u := UiEstilo.escala(get_viewport_rect().size)
	caja.add_child(_parrafo("De mundo en mundo con un solo depósito. Solo las lunas de paso dan combustible.", u))
	UiEstilo.aire(caja, 2.0 * u)
	var r := Records.viaje()
	caja.add_child(_suelto(Idioma.t("aún sin intentar") if r.is_empty() else "%s  ·  %s" % [
		(Idioma.t("tu mejor viaje: %d mundo") if r["mundos"] == 1 else Idioma.t("tu mejor viaje: %d mundos")) % r["mundos"],
		Idioma.t("%d PUNTOS") % r["puntos"]], 17.0 * u, UiEstilo.TEXTO, 500))
	UiEstilo.aire(caja, 8.0 * u)
	var ir := _opcion(caja, Idioma.t("DESPEGAR"), 26.0 * u, func() -> void:
		Viaje.empezar()
		get_tree().change_scene_to_file("res://scenes/mision.tscn"))
	var opciones := _rejilla(caja, 2, 230.0 * u, u)
	_conmutar(opciones, 18.0 * u, func() -> String:
		return Idioma.t("NAVE: %s") % Idioma.t(Naves.LISTA[Ajustes.nave]["nombre"]),
		func() -> void:
			# solo las que ya se tienen
			for i in Naves.LISTA.size():
				Ajustes.nave = (Ajustes.nave + 1) % Naves.LISTA.size()
				if Progreso.abierto("nave", Ajustes.nave):
					break
			_nave.vestir(),
		func() -> String: return Idioma.t(Naves.LISTA[Ajustes.nave]["texto"]))
	var dificultad := _conmutar(opciones, 18.0 * u, func() -> String:
		return Idioma.t("DIFICULTAD: %s") % (Idioma.t("FÁCIL") if Ajustes.facil else Idioma.t("NORMAL")),
		func() -> void:
			Ajustes.facil = not Ajustes.facil
			_foco = "DIFICULTAD"
			_rehacer.call_deferred())  # el récord va aparte
	_poner_nota(caja, u)
	_opcion(caja, Idioma.t("VOLVER"), 18.0 * u, _cerrar)
	if _foco == "DIFICULTAD":
		dificultad.grab_focus()
	else:
		ir.grab_focus()
	_foco = ""

## Una explicación corta, en renglones que no cansen.
func _parrafo(texto: String, u: float) -> Label:
	return UiEstilo.etiqueta(UiEstilo.partir(Idioma.t(texto), 16.0 * u, minf(get_viewport_rect().size.x * 0.90, 520.0 * u)), 16.0 * u, UiEstilo.DATO)

## Dos en la misma pantalla: a dónde, y con qué dificultad.
func _abrir_duelo() -> void:
	var caja := _abrir("DOS NAVES")
	var vp := get_viewport_rect().size
	var u := UiEstilo.escala(vp)
	caja.add_child(_parrafo("En la misma pantalla, a ver quién se posa antes.", u))
	if not Progreso.abierto("destino", Nivel.n):
		Pareja.otro_destino()
	var disco := Control.new()
	disco.mouse_filter = Control.MOUSE_FILTER_IGNORE
	disco.custom_minimum_size = Vector2.ONE * 110.0 * u
	disco.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	disco.draw.connect(func() -> void: Discos.pintar(disco, Nivel.n, 110.0 * u))
	caja.add_child(disco)
	var ir := _opcion(caja, Idioma.t("DESPEGAR"), 26.0 * u, func() -> void:
		Pareja.empezar()
		get_tree().change_scene_to_file("res://scenes/duelo.tscn"))
	var opciones := _rejilla(caja, 2, 230.0 * u, u)
	var destino := _conmutar(opciones, 18.0 * u, func() -> String:
		return Idioma.t("DESTINO: %s") % Nivel.nombre(),
		func() -> void:
			Pareja.otro_destino()
			_foco = "DESTINO"
			_repintar())
	_conmutar(opciones, 18.0 * u, func() -> String:
		return Idioma.t("DIFICULTAD: %s") % (Idioma.t("FÁCIL") if Ajustes.facil else Idioma.t("NORMAL")),
		func() -> void: Ajustes.facil = not Ajustes.facil)
	_opcion(caja, Idioma.t("VOLVER"), 18.0 * u, _cerrar)
	if _foco == "DESTINO":
		destino.grab_focus()
	else:
		ir.grab_focus()
	_foco = ""

## Los logros, en medallas.
func _abrir_logros() -> void:
	_vitrina("LOGROS", "%d / %d" % [Logros.cuantos(), Logros.LISTA.size()], [4, 5, 7, 10], Logros.LISTA,
		func(l: Dictionary) -> bool: return Records.logro(l["clave"]),
		func(b: Button, lado: float, l: Dictionary, si: bool) -> void: Medalla.pintar(b, b.size * 0.5, lado, l["clave"], si),
		func(l: Dictionary, si: bool) -> PackedStringArray:
			return [Idioma.t(l["nombre"]), Idioma.t(l["texto"]) + ("  ·  " + Idioma.t("conseguido") if si else "")])

## El cuaderno: lo raro que se ha ido viendo por el camino.
func _abrir_cuaderno() -> void:
	var g := Estilos.gama()
	var colores := HallazgoDibujo.DORADO
	if not g.is_empty():
		colores = [Color(String(g[1])), Color(String(g[2])), Color(String(g[3])), Color(String(g[4]))]
	_vitrina("CUADERNO", "%d / %d" % [Hallazgo.cuantos(), Hallazgo.LISTA.size()], [2, 4, 8], Hallazgo.LISTA,
		func(h: Dictionary) -> bool: return Records.hallazgo(h["clave"]),
		func(b: Button, lado: float, h: Dictionary, si: bool) -> void:
			var c := b.size * 0.5
			b.draw_arc(c, lado * 0.42, 0.0, TAU, 56, Color(UiEstilo.DATO, 0.8 if si else 0.28), lado * 0.012, true)
			if si:
				HallazgoDibujo.pintar(b, h["clave"], c, lado * 0.31, 1.0, colores)
			else:
				var tam := int(lado * 0.36)
				var ancho := UiEstilo.fuente(300).get_string_size("?", HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
				b.draw_string(UiEstilo.fuente(300), c + Vector2(-ancho * 0.5, tam * 0.36), "?", HORIZONTAL_ALIGNMENT_LEFT, -1, tam, Color(UiEstilo.DATO, 0.45)),
		func(h: Dictionary, si: bool) -> PackedStringArray:
			return [Idioma.t(h["nombre"]), Idioma.t(h["texto"])] if si else ["?", Idioma.t("a veces hay algo a un lado del camino: acércate a mirar")],
		"" if Progreso.final_abierto() else "dicen que hay un mundo más, para quien pise todos los demás",
		func(caja: VBoxContainer, u: float) -> void:
			var fila := _rejilla(caja, 4 if _ancha() else 2, 190.0 * u if _ancha() else 240.0 * u, u)
			for o: Array in [["ÁLBUM", "%d / %d" % [Album.cuantas(), Nivel.visibles().size()], _abrir_album],
					["HISTORIAS", "%d / %d" % [Historias.todas(), 3 * Nivel.visibles().size()], _abrir_historias],
					["POSTALES", str(Postal.recibidas().size()), _abrir_postales], ["DIARIO", str(Diario.vuelos().size()), _abrir_diario]]:
				var b := Valor.new("%s: %s" % [Idioma.t(o[0]), o[1]], 17.0 * u, fila.get_meta("ancho"))
				b.pressed.connect(Sonido.tocar.bind("toque"))
				b.pressed.connect(_ir.bind(o[2], _abrir_cuaderno))
				fila.add_child(b)
				if o[0] == "HISTORIAS" and Historias.todas() > Records.leidas() and not Ajustes.abierto:
					b.draw.connect(func() -> void: _punto(b, Vector2(b.size.x - 14.0 * u, b.size.y * 0.24), u))
				if _foco == o[0]:
					b.grab_focus.call_deferred()
			_foco = "", Callable(), 1, 62.0 if _ancha() else 124.0)

func _apaisado() -> bool:
	return get_viewport_rect().size.x > get_viewport_rect().size.y

## Lo que cuenta cada mundo: una frase por estrella.
func _abrir_historias() -> void:
	_foco_volver = "HISTORIAS"
	Records.apuntar_leidas(Historias.todas())
	var hojas: Array[Dictionary] = []
	for i in Nivel.visibles():
		hojas.append({"n": i})
	_vitrina("HISTORIAS", "%d / %d" % [Historias.todas(), 3 * hojas.size()], [4, 6, 11, 12], hojas,
		func(h: Dictionary) -> bool: return Historias.cuantas(h["n"]) > 0,
		func(b: Button, lado: float, h: Dictionary, si: bool) -> void:
			Discos.pintar(b, h["n"], lado * 0.92, Vector2.ONE * lado * 0.04)
			if not si:
				b.draw_circle(b.size * 0.5, lado * 0.44, Color(UiEstilo.SOMBRA, 0.72), true, -1.0, true)
			for k in 3:
				b.draw_circle(Vector2(lado * (0.5 + (k - 1) * 0.12), lado * 0.93), lado * 0.030,
					Color(UiEstilo.DATO if k < Historias.cuantas(h["n"]) else UiEstilo.TENUE, 1.0 if k < Historias.cuantas(h["n"]) else 0.25), true, -1.0, true),
		func(h: Dictionary, si: bool) -> PackedStringArray:
			if not si:
				return [Nivel.nombre(h["n"]), Idioma.t("pósate ahí para saber qué cuenta")]
			var frases := PackedStringArray()
			for k in 3:
				frases.append(Historias.frase(h["n"], k) if k < Historias.cuantas(h["n"]) else "·  ·  ·")
			return [Nivel.nombre(h["n"]), "\n".join(frases)],
		"", Callable(), Callable(), 3 if _apaisado() else 6)

## Las postales: los vuelos que otros han mandado, para volar contra ellos.
func _abrir_postales() -> void:
	_foco_volver = "POSTALES"
	var caja := _abrir("POSTALES")
	var vp := get_viewport_rect().size
	var u := UiEstilo.escala(vp)
	caja.add_theme_constant_override("separation", int(6.0 * u))
	caja.add_child(_parrafo("Llega a un mundo, elige REPETICIÓN y mándala. Quien la reciba vuela contra ti.", u))
	UiEstilo.aire(caja, 6.0 * u)
	var aviso := UiEstilo.etiqueta(" ", 15.0 * u, UiEstilo.PELIGRO)
	var abre := func(texto: String) -> void:
		var p := Postal.leer(texto)
		if p.is_empty():
			aviso.text = UiEstilo.partir(Idioma.t("Ahí no hay ninguna postal que sirva: cópiala entera, o pide que la manden otra vez"), 15.0 * u, vp.x * 0.94)
			return
		Postal.recibir(p)
		_foco = "0"
		_rehacer.call_deferred()
	if OS.has_feature("web"):  # el navegador no deja mirar lo copiado: se pega a mano
		var hueco := LineEdit.new()
		hueco.placeholder_text = Idioma.t("pega aquí la postal")
		hueco.custom_minimum_size = Vector2(minf(vp.x * 0.9, 420.0 * u), 40.0 * u)
		hueco.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		hueco.add_theme_font_size_override("font_size", int(16.0 * u))
		hueco.text_changed.connect(func(texto: String) -> void:
			if texto.contains(Postal.MARCA):
				abre.call(texto))
		caja.add_child(hueco)
	var como: BoxContainer = HBoxContainer.new() if _apaisado() else VBoxContainer.new()
	como.alignment = BoxContainer.ALIGNMENT_CENTER
	como.add_theme_constant_override("separation", int((24.0 if _apaisado() else 6.0) * u))
	caja.add_child(como)
	var pega := _opcion(como, Idioma.t("PEGAR POSTAL"), 22.0 * u, func() -> void: abre.call(_copiado()))
	if not OS.has_feature("web"):
		_opcion(como, Idioma.t("DESDE UNA FOTO"), 22.0 * u, _elegir_foto.bind(func(img: Image) -> void: abre.call(Qr.leer(img))))
	caja.add_child(aviso)
	pega.grab_focus()
	var lista := Postal.recibidas()
	for i in lista.size():
		var p := lista[i]
		var b := _opcion(caja, "%s  ·  %s" % [Nivel.nombre(p["destino"]) if p["destino"] in Nivel.visibles() else "?", Idioma.t("%s s y %d puntos") % [Hud.coma(p["segundos"], 1), p["puntos"]]],
			18.0 * u, func() -> void:
				Postal.empezar(p)
				get_tree().change_scene_to_file("res://scenes/mision.tscn"))
		if _foco == str(i):
			b.grab_focus()
	_foco = ""
	_opcion(caja, Idioma.t("VOLVER"), 18.0 * u, _volver)

## Lo que hay copiado: el texto, o el de la foto si es una foto.
func _copiado() -> String:
	if not DisplayServer.has_feature(DisplayServer.FEATURE_CLIPBOARD):
		return ""
	if DisplayServer.clipboard_has_image():
		return Qr.leer(DisplayServer.clipboard_get_image())
	return DisplayServer.clipboard_get()

## Una imagen del aparato, con la ventana del propio sistema si la tiene.
func _elegir_foto(hecho: Callable) -> void:
	var lee := func(ruta: String) -> void: hecho.call(Foto.abrir(ruta))
	const VALEN: Array[String] = ["*.png,*.jpg,*.jpeg,*.webp;;image/png,image/jpeg,image/webp"]
	if DisplayServer.has_feature(DisplayServer.FEATURE_NATIVE_DIALOG_FILE):
		DisplayServer.file_dialog_show(Idioma.t("DESDE UNA FOTO"), "", "", false, DisplayServer.FILE_DIALOG_MODE_OPEN_FILE, VALEN,
			func(si: bool, rutas: PackedStringArray, _cual: int) -> void:
				if si and not rutas.is_empty():
					lee.call_deferred(rutas[0]))
		return
	var v := FileDialog.new()
	v.access = FileDialog.ACCESS_FILESYSTEM
	v.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	v.filters = VALEN
	v.file_selected.connect(lee)
	_encima.add_child(v)
	v.popup_centered_ratio(0.8)

## El diario: cuántas veces se ha llegado a cada mundo, y copiarlo para mandarlo.
func _abrir_diario() -> void:
	_foco_volver = "DIARIO"
	var caja := _abrir("DIARIO")
	var vp := get_viewport_rect().size
	var u := UiEstilo.escala(vp)
	caja.add_theme_constant_override("separation", int(8.0 * u))
	var c := Diario.cuenta()
	caja.add_child(_parrafo("Tus últimos vuelos. No salen de aquí si tú no los copias.", u))
	caja.add_child(_suelto("  ·  ".join([Idioma.t("llegadas: %d") % c["aterrizado"], Idioma.t("choques: %d") % c["chocado"],
		Idioma.t("a la deriva: %d") % (c["perdido"] + c["tragado"]), Idioma.t("a medias: %d") % c["dejado"]]), 16.0 * u, UiEstilo.DATO, 500))
	var filas := Nivel.visibles().filter(func(i: int) -> bool: return not Diario.en(i).is_empty())
	if not filas.is_empty():
		caja.add_child(_barras(filas, u))
	var copia := _opcion(caja, Idioma.t("COPIAR PARA MANDARLO"), 22.0 * u, Callable())
	copia.pressed.connect(func() -> void:
		DisplayServer.clipboard_set(Diario.informe())
		copia.text = Idioma.t("COPIADO"))
	copia.grab_focus()
	_foco = ""
	_opcion(caja, Idioma.t("VOLVER"), 18.0 * u, _volver)

## Una barra por mundo: lo lleno son las veces que se ha llegado.
func _barras(filas: Array, u: float) -> Control:
	var l := Control.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var columnas := 2 if _apaisado() and filas.size() > 4 else 1
	var por := ceili(filas.size() / float(columnas))
	var fu := UiEstilo.fuente(400)
	var tam := int(15.0 * u)
	var paso := Vector2(400.0, 25.0) * u
	l.custom_minimum_size = Vector2(paso.x * columnas - 20.0 * u, paso.y * por)
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	l.draw.connect(func() -> void:
		for i in filas.size():
			var suyos := Diario.en(filas[i])
			var bien: int = Diario.cuenta(suyos)["aterrizado"]
			var p := Vector2(i / por * paso.x, (i % por) * paso.y)
			l.draw_string(fu, p + Vector2(0, 17.0 * u), Nivel.nombre(filas[i]), HORIZONTAL_ALIGNMENT_LEFT, -1, tam, UiEstilo.DATO)
			var r := Rect2(p + Vector2(120.0, 8.0) * u, Vector2(180.0, 7.0) * u)
			l.draw_rect(r, UiEstilo.APAGADO)
			l.draw_rect(Rect2(r.position, Vector2(r.size.x * bien / suyos.size(), r.size.y)), UiEstilo.TEXTO)
			l.draw_string(fu, p + Vector2(314.0, 17.0) * u, "%d/%d" % [bien, suyos.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, tam, UiEstilo.TEXTO))
	return l

## El álbum: la última llegada a cada mundo. Al elegir una, se ve grande.
func _abrir_album() -> void:
	_foco_volver = "ÁLBUM"
	var hojas: Array[Dictionary] = []
	for i in Nivel.visibles():
		hojas.append({"n": i})
	_vitrina("ÁLBUM", "%d / %d" % [Album.cuantas(), hojas.size()], [3, 4, 6], hojas,
		func(h: Dictionary) -> bool: return Album.hay(h["n"]),
		func(b: Button, lado: float, h: Dictionary, si: bool) -> void:
			var r := Rect2(Vector2.ONE * lado * 0.05, Vector2.ONE * lado * 0.90)
			var foto := Album.leer(h["n"]) if si else null
			b.draw_rect(r, Color(UiEstilo.SOMBRA, 0.55))
			if foto != null:
				b.draw_texture_rect(foto, r, false)
				b.draw_rect(r, UiEstilo.TEXTO, false, lado * 0.022)
			else:
				b.draw_rect(r, Color(UiEstilo.DATO, 0.28), false, lado * 0.010)
				b.draw_set_transform(Vector2.ONE * lado * 0.24, 0.0, Vector2.ONE)
				Discos.pintar(b, h["n"], lado * 0.52)
				b.draw_set_transform(Vector2.ZERO)
				b.draw_rect(r, Color(UiEstilo.SOMBRA, 0.62)),
		func(h: Dictionary, si: bool) -> PackedStringArray:
			return [Nivel.nombre(h["n"]), Idioma.t("tu última llegada") if si else Idioma.t("pósate ahí y la foto se hace sola")],
		"", Callable(), func(h: Dictionary) -> void:
			if Album.hay(h["n"]):
				_foto = h["n"]
				_ir(_abrir_foto, _abrir_album))

## Una foto del álbum, grande, para guardarla o mandarla.
func _abrir_foto() -> void:
	var caja := _abrir(Nivel.nombre(_foto), 0.82, false)
	var vp := get_viewport_rect().size
	var u := UiEstilo.escala(vp)
	var lado := minf(vp.x * 0.92, vp.y - 230.0 * u)
	var hoja := Control.new()
	hoja.custom_minimum_size = Vector2.ONE * lado
	hoja.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	hoja.draw.connect(func() -> void:
		var foto := Album.leer(_foto)
		if foto != null:
			hoja.draw_texture_rect(foto, Rect2(Vector2.ZERO, hoja.size), false)
			hoja.draw_rect(Rect2(Vector2.ZERO, hoja.size), UiEstilo.TEXTO, false, 3.0 * u))
	caja.add_child(hoja)
	var aviso := UiEstilo.etiqueta(" ", 14.0 * u, UiEstilo.DATO)
	caja.add_child(aviso)
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", int(24.0 * u))
	caja.add_child(fila)
	_opcion(fila, Idioma.t("COMPARTIR") if Foto.comparte() else Idioma.t("GUARDAR IMAGEN"), 20.0 * u, func() -> void:
		var foto := Album.leer(_foto)
		if foto != null:
			var hecho := Foto.guardar(foto.get_image(), "Cosmolia  ·  " + Nivel.nombre(_foto))
			aviso.text = UiEstilo.partir(hecho["texto"], 14.0 * u, vp.x * 0.94)
			aviso.add_theme_color_override("font_color", UiEstilo.DATO if hecho["bien"] else UiEstilo.PELIGRO)).grab_focus()
	_opcion(fila, Idioma.t("VOLVER"), 20.0 * u, _volver)

## Una rejilla de cosas redondas; debajo, el nombre y el texto de la elegida.
## `columnas` = entre cuántas elegir, y se queda la que las deje más grandes;
## `mas` añade algo al final, de `alto_mas`; `elige` es lo que pasa al pulsar una,
## y `renglones`, lo que puede ocupar el texto.
func _vitrina(titulo: String, cuenta: String, columnas: Array[int], lista: Array[Dictionary], tiene: Callable,
		pinta: Callable, dice: Callable, pie := "", mas := Callable(), elige := Callable(), renglones := 1, alto_mas := 46.0) -> void:
	var caja := _abrir(titulo)
	var vp := get_viewport_rect().size
	var u := UiEstilo.escala(vp)
	caja.add_theme_constant_override("separation", int(8.0 * u))
	caja.add_child(_suelto(cuenta, 17.0 * u, UiEstilo.DATO))
	var rejilla := GridContainer.new()
	var lado := 0.0
	var tope := (210.0 if elige.is_valid() else (118.0 if lista.size() > 10 else 170.0)) * u
	for n in columnas:  # lo que ocupa todo lo demás: 215, el pie y lo añadido
		var cabe := minf(vp.x * 0.95 / n, (vp.y - (232.0 + (0.0 if pie == "" else 35.0) + (alto_mas if mas.is_valid() else 0.0) + 21.0 * (renglones - 1)) * u) / ceilf(lista.size() / float(n)))
		if minf(cabe, tope) > lado:
			lado = minf(cabe, tope)
			rejilla.columns = n
	rejilla.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rejilla.add_theme_constant_override("h_separation", 0)
	rejilla.add_theme_constant_override("v_separation", 0)
	caja.add_child(rejilla)
	var nombre := UiEstilo.etiqueta(" ", 22.0 * u, UiEstilo.TEXTO, 500)
	var texto := UiEstilo.etiqueta(" ", 15.5 * u, UiEstilo.DATO)
	if renglones > 1:  # que nada se mueva al pasar de una a otra
		texto.custom_minimum_size.y = 21.0 * u * renglones
		texto.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var botones: Array[Button] = []
	for l in lista:
		var si: bool = tiene.call(l)
		var rotulos: PackedStringArray = dice.call(l, si)
		var b := Button.new()
		b.custom_minimum_size = Vector2.ONE * lado
		for estado: String in ["normal", "hover", "pressed", "focus"]:
			b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
		b.tooltip_text = rotulos[0]
		b.draw.connect(func() -> void:
			pinta.call(b, lado, l, si)
			if b.has_focus() and elige.is_valid():
				b.draw_rect(Rect2(Vector2.ONE * lado * 0.02, Vector2.ONE * lado * 0.96), UiEstilo.TEXTO, false, lado * 0.02)
			elif b.has_focus():
				b.draw_arc(b.size * 0.5, lado * 0.475, 0.0, TAU, 56, UiEstilo.TEXTO, lado * 0.02, true))
		b.focus_entered.connect(func() -> void:
			nombre.text = rotulos[0]
			texto.text = UiEstilo.partir(rotulos[1], 15.5 * u, vp.x * 0.94)
			b.queue_redraw())
		b.focus_exited.connect(b.queue_redraw)
		b.pressed.connect(Sonido.tocar.bind("toque", 0.6, 1.12))
		if elige.is_valid():
			b.pressed.connect(elige.bind(l))
		rejilla.add_child(b)
		botones.append(b)
	for i in botones.size():
		botones[i].focus_neighbor_left = botones[posmod(i - 1, botones.size())].get_path()
		botones[i].focus_neighbor_right = botones[(i + 1) % botones.size()].get_path()
	caja.add_child(nombre)
	caja.add_child(texto)
	if pie != "":
		caja.add_child(_texto(pie, 13.5 * u))
	botones[0].grab_focus()
	if mas.is_valid():
		mas.call(caja, u)
	_opcion(caja, Idioma.t("VOLVER"), 18.0 * u, _volver)

## Un destino: su astro en pequeño y las estrellas ganadas debajo, o las que
## hacen falta para abrirlo.
func _disco(i: int, lado: float) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(lado, lado * 1.12)
	for estado: String in ["normal", "hover", "pressed", "focus"]:
		b.add_theme_stylebox_override(estado, StyleBoxEmpty.new())
	b.tooltip_text = Nivel.nombre(i)
	b.draw.connect(_pintar_disco.bind(b, i, lado))
	b.mouse_entered.connect(b.queue_redraw)
	b.mouse_exited.connect(b.queue_redraw)
	b.focus_entered.connect(func() -> void:
		b.queue_redraw()
		if i != Nivel.n:
			Nivel.n = i
			_foco = "disco"
			Sonido.tocar("toque", 0.6, 1.12)
			_repintar())
	b.focus_exited.connect(b.queue_redraw)
	return b

func _pintar_disco(b: Button, i: int, lado: float) -> void:
	var c := Vector2(lado, lado) * 0.5
	Discos.pintar(b, i, lado)
	if i == Nivel.n:
		b.draw_arc(c, lado * 0.45, 0.0, TAU, 64, Color(UiEstilo.TEXTO, 1.0 if b.has_focus() else 0.65),
			lado * 0.022, true)
	elif b.is_hovered():
		b.draw_arc(c, lado * 0.45, 0.0, TAU, 64, Color(UiEstilo.DATO, 0.35), lado * 0.016, true)
	if not Progreso.abierto("destino", i):
		b.draw_circle(c, lado * 0.42, Color(UiEstilo.SOMBRA, 0.62), true, -1.0, true)
		var pide := str(Progreso.pide("destino", i))
		var tam := int(lado * 0.24)
		var ancho := UiEstilo.fuente(500).get_string_size(pide, HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x
		var x := c.x - (ancho + lado * 0.25) * 0.5
		UiEstilo.estrella(b, Vector2(x + lado * 0.11, c.y - lado * 0.005), lado * 0.20, true)
		b.draw_string(UiEstilo.fuente(500), Vector2(x + lado * 0.25, c.y + lado * 0.085), pide,
			HORIZONTAL_ALIGNMENT_LEFT, -1, tam, UiEstilo.TEXTO)
		return
	if Ajustes.noche and Progreso.noche_abierta():
		b.draw_circle(c, lado * 0.50, Color(UiEstilo.SOMBRA, 0.50), true, -1.0, true)
		if Records.noche(Nivel.LISTA[i]["nombre"]):  # ya pisado a oscuras
			_media_luna(b, c + Vector2(lado * 0.03, 0.0), lado * 0.15, UiEstilo.TEXTO)
	var tiene := Records.estrellas(Nivel.LISTA[i]["nombre"])
	for k in 3:
		var p := Vector2(c.x + (k - 1) * lado * 0.13, lado * 1.05)
		var si := k < tiene
		b.draw_circle(p, lado * 0.035, Color(UiEstilo.DATO if si else UiEstilo.TENUE, 1.0 if si else 0.25), true, -1.0, true)

## Una pantalla que deja ver el mundo de abajo: los textos van arriba, sobre un
## velo que se deshace. Devuelve la columna y la escala.
func _abrir_arriba(titulo: String) -> Array:
	_encima = CanvasLayer.new()
	_encima.layer = 5
	add_child(_encima)
	var vp := get_viewport_rect().size
	var u := UiEstilo.escala(vp, false)  # la nave tiene que verse
	UiEstilo.sombreado(_encima, 0.88, 0.56 if _apaisado() else 0.64)
	var caja := VBoxContainer.new()
	caja.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	caja.offset_top = vp.y * (0.05 if _apaisado() else 0.10)
	caja.add_theme_constant_override("separation", int(4.0 * u))
	_encima.add_child(caja)
	caja.add_child(_texto(titulo, 34.0 * u, UiEstilo.TEXTO, 300))
	return [caja, u]

## El hangar: la nave sube un poco para verla volar mientras se elige.
func _abrir_hangar() -> void:
	_en_hangar = true
	var arriba := _abrir_arriba("HANGAR")
	var caja: VBoxContainer = arriba[0]
	var u: float = arriba[1]
	var apaisado := _apaisado()
	_contador(u)
	var rejilla := _rejilla(caja, 4 if _ancha() else 2, 215.0 * u if _ancha() else 250.0 * u, u)
	var ficha := _ficha(u, apaisado)
	_conmutar(rejilla, 18.0 * u,
		func() -> String: return Idioma.t("NAVE: %s") % Idioma.t(Naves.LISTA[Ajustes.nave]["nombre"]),
		func() -> void:
			Ajustes.nave = (Ajustes.nave + 1) % Naves.LISTA.size()
			_nave.vestir()
			ficha.queue_redraw(),
		func() -> String:
			var como := Idioma.t(Naves.LISTA[Ajustes.nave]["texto"])
			return como if Progreso.abierto("nave", Ajustes.nave) else _pide("nave", Ajustes.nave) + "  ·  " + como)
	_conmutar(rejilla, 18.0 * u,
		func() -> String: return Idioma.t("LLAMA: %s") % Idioma.t(Naves.LLAMAS[Ajustes.llama]),
		func() -> void:
			Ajustes.llama = (Ajustes.llama + 1) % Naves.LLAMAS.size()
			_nave.vestir(),
		func() -> String: return _pide("llama", Ajustes.llama))
	_conmutar(rejilla, 18.0 * u,
		func() -> String: return Idioma.t("ESTELA: %s") % Idioma.t(Naves.ESTELAS[Ajustes.estela]),
		func() -> void:
			Ajustes.estela = (Ajustes.estela + 1) % Naves.ESTELAS.size()
			_mundo.vestir(),
		func() -> String: return _pide("estela", Ajustes.estela))
	var color := _conmutar(rejilla, 18.0 * u,
		func() -> String: return Idioma.t("COLOR: %s") % Idioma.t(Estilos.LISTA[Ajustes.estilo]["nombre"]),
		func() -> void:
			Ajustes.estilo = (Ajustes.estilo + 1) % Estilos.LISTA.size()
			_foco = "COLOR"
			_repintar(),
		func() -> String: return _pide("estilo", Ajustes.estilo))
	_muestra = _conmutar(rejilla, 18.0 * u,
		func() -> String: return Idioma.t("BANDERA: %s") % Idioma.t(Banderas.DIBUJOS[Ajustes.bandera]),
		func() -> void: Ajustes.bandera = (Ajustes.bandera + 1) % Banderas.DIBUJOS.size(),
		func() -> String: return Idioma.t("se queda clavada donde te poses"))
	(_muestra as Valor).dibujo = func(b: Button, c: Vector2) -> void:
		var tam := Vector2(27.0, 17.0) * u
		var p := c - Vector2(tam.x * 0.5, tam.y * 0.42)
		b.draw_line(p, p + Vector2(0, tam.y + 7.0 * u), UiEstilo.DATO, 1.8 * u, true)
		Banderas.pintar(b, p, tam, Time.get_ticks_msec() * 0.001, Ajustes.bandera, Ajustes.tela)
	_conmutar(rejilla, 18.0 * u,
		func() -> String: return Idioma.t("TELA: %s") % Idioma.t(Banderas.COLORES[Ajustes.tela]["nombre"]),
		func() -> void: Ajustes.tela = (Ajustes.tela + 1) % Banderas.COLORES.size())
	if Pasajero.alguno():
		var quien := _conmutar(rejilla, 18.0 * u,
			func() -> String: return Idioma.t("A BORDO: %s") % Idioma.t(Pasajero.LISTA[Ajustes.pasajero]["nombre"]),
			func() -> void:
				Ajustes.pasajero = Pasajero.siguiente(Ajustes.pasajero)
				_asomar(u))
		_a_bordo = quien
		_asomar(u)
	if Progreso.se_ve("TU PLANETA"):
		var mio := Valor.new("%s: %s" % [Idioma.t("TU PLANETA"), Paisaje.nombre_mio() if Ajustes.planeta else "+"], 18.0 * u, rejilla.get_meta("ancho"))
		mio.pressed.connect(Sonido.tocar.bind("toque"))
		mio.pressed.connect(func() -> void:
			Records.apuntar_visto("TU PLANETA")
			_ir(_abrir_planeta, _abrir_hangar))
		mio.focus_entered.connect(func() -> void: _anotar(Idioma.t("hazte uno, y sal de él hacia la Luna")))
		mio.focus_exited.connect(_anotar.bind(""))
		rejilla.add_child(mio)
		_marcar_nuevo(mio, "TU PLANETA", u)
		if _foco == "TU PLANETA":
			mio.grab_focus.call_deferred()
	UiEstilo.aire(caja, 2.0 * u)
	_poner_nota(caja, u)
	caja.add_child(ficha)
	var abajo := CenterContainer.new()
	abajo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	abajo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	abajo.offset_bottom = -20.0 * u
	_encima.add_child(abajo)
	_opcion(abajo, Idioma.t("VOLVER"), 20.0 * u, _cerrar)
	if _foco == "COLOR":
		color.grab_focus()
	elif _foco != "TU PLANETA":
		(rejilla.get_child(0) as Button).grab_focus()
	_foco = ""

## La cara de quien va a bordo, junto a su nombre.
func _asomar(u: float) -> void:
	(_a_bordo as Valor).dibujo = Callable() if Ajustes.pasajero == 0 else func(b: Button, c: Vector2) -> void:
		Pasajero.cabeza(b, Pasajero.LISTA[Ajustes.pasajero]["clave"], c, 11.0 * u, Time.get_ticks_msec() * 0.001)

## El planeta propio: se va viendo detrás mientras se elige. Lo que hay para
## escoger sale de los mundos que se han pisado.
func _abrir_planeta() -> void:
	_foco_volver = "TU PLANETA"
	_en_hangar = false
	if _n_suyo < 0:
		_n_suyo = Nivel.n
		Nivel.n = 0
		_repintar()  # vuelve por aquí
		return
	var arriba := _abrir_arriba("TU PLANETA")
	var caja: VBoxContainer = arriba[0]
	var u: float = arriba[1]
	var rejilla := _rejilla(caja, 3 if _ancha() else 2, 250.0 * u, u)
	var filas := {}
	filas["sale"] = _conmutar(rejilla, 18.0 * u,
		func() -> String: return Idioma.t("SALIR DE: %s") % (Paisaje.nombre_mio() if Ajustes.planeta else Idioma.t("TIERRA")),
		func() -> void:
			Ajustes.planeta = not Ajustes.planeta
			_foco = "sale"
			_repintar(),
		func() -> String: return Idioma.t("en los viajes a la Luna"))
	var colores := func() -> String: return Idioma.t("ORO") if Ajustes.mio["color"] == 0 else Nivel.nombre(Ajustes.mio["color"])
	for o: Array in [["nombre", "NOMBRE: %s", Paisaje.nombre_mio], ["flora", "FLORA: %s", func() -> String: return Idioma.t(Paisaje.FLORAS[Ajustes.mio["flora"]])],
			["color", "COLOR: %s", colores], ["cielo", "CIELO: %s", func() -> String: return Idioma.t(Paisaje.CIELOS[Ajustes.mio["cielo"]])],
			["vuela", "EN EL AIRE: %s", func() -> String: return Idioma.t(Paisaje.FAUNA.values()[Ajustes.mio["vuela"]])]]:
		var que: String = o[0]
		var como: Callable = o[2]
		filas[que] = _conmutar(rejilla, 18.0 * u,
			func() -> String: return Idioma.t(o[1]) % como.call(),
			func() -> void:
				if Ajustes.planeta:  # la primera vez, solo se enseña
					Paisaje.otro(que)
				Ajustes.planeta = true
				_foco = que
				_repintar(),
			func() -> String:
				if que == "color" and Ajustes.estilo > 0:
					return Idioma.t("ahora manda el del hangar")
				if que == "flora" and not range(Paisaje.cuantos(que)).all(func(i: int) -> bool: return Paisaje.se_tiene(que, i)):
					return Idioma.t("cada mundo que pises trae lo suyo")
				return " ")
		(filas[que] as Button).modulate.a = 1.0 if Ajustes.planeta else 0.55
	_poner_nota(caja, u)
	var abajo := CenterContainer.new()
	abajo.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	abajo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	abajo.offset_bottom = -3.0 * u  # debajo de la plataforma
	_encima.add_child(abajo)
	_opcion(abajo, Idioma.t("VOLVER"), 20.0 * u, _volver)
	(filas.get(_foco, filas["sale"]) as Button).grab_focus()
	_foco = ""

## Al dejar el planeta, el destino que se tenía elegido y su color.
func _dejar_planeta() -> void:
	if _n_suyo < 0:
		return
	Nivel.n = _n_suyo
	_n_suyo = -1
	_repintar()

## Los números de la nave puesta, en puntos: motor, depósito, giro y aguante.
func _ficha(u: float, apaisado: bool) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tam := int(13.0 * u)
	var fu := UiEstilo.fuente(400)
	var ancho := 0.0  # el del rótulo más largo, en el idioma que toque
	for d in Naves.ficha(0):
		ancho = maxf(ancho, fu.get_string_size(Idioma.t(d[0]), HORIZONTAL_ALIGNMENT_LEFT, -1, tam).x)
	var columnas := 4 if apaisado and (ancho + 92.0 * u) * 4.0 < get_viewport_rect().size.x * 0.96 else 2
	var paso := ancho + 92.0 * u
	var hueco := 74.0 * u if paso * columnas + 74.0 * u < get_viewport_rect().size.x * 0.97 else 0.0  # por ahí asoma la nave
	c.custom_minimum_size = Vector2(paso * columnas + hueco, 24.0 * u * (4 / columnas))
	c.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	c.draw.connect(func() -> void:
		var datos := Naves.ficha(Ajustes.nave)
		for i in datos.size():
			var p := Vector2((i % columnas) * paso + 6.0 * u + (hueco if i % columnas >= columnas / 2 else 0.0), (i / columnas) * 24.0 * u + 16.0 * u)
			c.draw_string(fu, p, Idioma.t(datos[i][0]), HORIZONTAL_ALIGNMENT_LEFT, -1, tam, UiEstilo.DATO)
			for k in 5:
				c.draw_circle(p + Vector2(ancho + (12.0 + 13.0 * k) * u, -4.5 * u), 4.2 * u,
					UiEstilo.TEXTO if k < datos[i][1] else UiEstilo.APAGADO, true, -1.0, true))
	return c

## Lo que falta para poder usar algo del hangar.
func _pide(que: String, cual: int) -> String:
	return " " if Progreso.abierto(que, cual) else Idioma.t("se abre con %d estrellas") % Progreso.pide(que, cual)

func _abrir_ajustes() -> void:
	var caja := _abrir("AJUSTES")
	var u := UiEstilo.escala(get_viewport_rect().size)
	var b := _conmutar(caja, 20.0 * u, func() -> String:
		return Idioma.t("SONIDO: %s") % Idioma.si_no(Ajustes.sonido),
		func() -> void: Ajustes.sonido = not Ajustes.sonido)
	b.grab_focus()
	_conmutar(caja, 20.0 * u, func() -> String:
		return Idioma.t("MÚSICA: %s") % Idioma.si_no(Ajustes.musica),
		func() -> void: Ajustes.musica = not Ajustes.musica)
	if DisplayServer.is_touchscreen_available() or not Mando.todos().is_empty():
		_conmutar(caja, 20.0 * u, func() -> String:
			return Idioma.t("VIBRACIÓN: %s") % Idioma.si_no(Ajustes.vibracion),
			func() -> void:
				Ajustes.vibracion = not Ajustes.vibracion
				Sonido.vibrar(60, 0.6))
	_conmutar(caja, 20.0 * u, func() -> String:
		return Idioma.t("TODO ABIERTO: %s") % Idioma.si_no(Ajustes.abierto),
		func() -> void: Ajustes.abierto = not Ajustes.abierto,
		func() -> String: return Idioma.t("destinos y hangar sin esperar a las estrellas") if Ajustes.abierto \
			else Idioma.t("destinos y hangar se ganan con estrellas"))
	_poner_nota(caja, u)
	if Fondo.hay():
		_opcion(caja, Idioma.t("FONDO DE PANTALLA"), 20.0 * u, Fondo.elegir)
	var comodo := _opcion(caja, Idioma.t("ACCESIBILIDAD"), 20.0 * u, _ir.bind(_abrir_accesibilidad, _abrir_ajustes))
	var acerca := _opcion(caja, Idioma.t("ACERCA DE"), 20.0 * u, _ir.bind(_abrir_acerca, _abrir_ajustes))
	if _foco == "ACCESIBILIDAD":
		comodo.grab_focus()
	elif _foco == "ACERCA DE":
		acerca.grab_focus()
	_foco = ""
	_opcion(caja, Idioma.t("VOLVER"), 18.0 * u, _cerrar)

## De quién es el juego, con qué licencia y con qué está hecho.
func _abrir_acerca() -> void:
	_foco_volver = "ACERCA DE"
	var caja := _abrir("COSMOLIA", 0.80, false)
	var u := UiEstilo.escala(get_viewport_rect().size)
	caja.add_child(_suelto("%s  ·  © 2026 Eduardo Sanabria Gago" % ProjectSettings.get_setting("application/config/version"), 16.0 * u, UiEstilo.DATO))
	UiEstilo.aire(caja, 4.0 * u)
	caja.add_child(_suelto(Idioma.t("Software libre con licencia GPL v3, sin ninguna garantía."), 16.0 * u, UiEstilo.DATO))
	caja.add_child(_suelto(Licencias.CODIGO, 16.0 * u, UiEstilo.DATO))
	UiEstilo.aire(caja, 4.0 * u)
	caja.add_child(_suelto(Idioma.t("Hecho con %s. Letras: %s.") % ["Godot Engine", "JetBrains Mono, DejaVu Sans"], 16.0 * u, UiEstilo.DATO))
	UiEstilo.aire(caja, 6.0 * u)
	_opcion(caja, Idioma.t("LICENCIAS"), 20.0 * u, _ir.bind(_abrir_licencias, _abrir_acerca)).grab_focus()
	_foco = ""
	_opcion(caja, Idioma.t("VOLVER"), 18.0 * u, _volver)

func _abrir_licencias() -> void:
	var elegida := _foco
	_foco = ""
	_foco_volver = ""
	var caja := _abrir("LICENCIAS", 0.80)
	var u := UiEstilo.escala(get_viewport_rect().size)
	for i in Licencias.LISTA.size():
		var nombre: String = Licencias.LISTA[i]
		var b := _opcion(caja, nombre, 20.0 * u, _ir.bind(_abrir_licencia.bind(i), _abrir_licencias))
		if i == 0 or nombre == elegida:
			b.grab_focus()
	_opcion(caja, Idioma.t("VOLVER"), 18.0 * u, _volver)

## El texto entero de una licencia, en su idioma: el inglés.
func _abrir_licencia(cual: int) -> void:
	_foco_volver = Licencias.LISTA[cual]
	var caja := _abrir(Licencias.LISTA[cual], 0.90, false)
	var vp := get_viewport_rect().size
	var u := UiEstilo.escala(vp)
	caja.add_child(Lector.new(Licencias.texto(cual), 14.0 * u, Vector2(minf(vp.x * 0.90, 760.0 * u), vp.y * 0.66)))
	_opcion(caja, Idioma.t("VOLVER"), 18.0 * u, _volver).grab_focus()

## Para que lo pueda jugar más gente. Los cambios se ven en la misma pantalla.
func _abrir_accesibilidad() -> void:
	_foco_volver = "ACCESIBILIDAD"
	var caja := _abrir("ACCESIBILIDAD")
	var u := UiEstilo.escala(get_viewport_rect().size)
	caja.add_theme_constant_override("separation", int(6.0 * u))
	var filas := {}
	filas["grande"] = _conmutar(caja, 20.0 * u, func() -> String:
		return Idioma.t("TEXTO GRANDE: %s") % Idioma.si_no(Ajustes.grande),
		func() -> void:
			Ajustes.grande = not Ajustes.grande
			_foco = "grande"
			_rehacer.call_deferred(),
		func() -> String: return Idioma.t("los datos del vuelo y los avisos, un tercio más grandes"))
	filas["calma"] = _conmutar(caja, 20.0 * u, func() -> String:
		return Idioma.t("MENOS DESTELLOS: %s") % Idioma.si_no(Ajustes.calma),
		func() -> void: Ajustes.calma = not Ajustes.calma,
		func() -> String: return Idioma.t("ni fogonazos, ni temblores, ni avisos que laten"))
	filas["daltonismo"] = _conmutar(caja, 20.0 * u, func() -> String:
		return Idioma.t("COLORES PARA DALTONISMO: %s") % Idioma.si_no(Ajustes.daltonismo),
		func() -> void:
			Ajustes.daltonismo = not Ajustes.daltonismo
			Ajustes.aplicar()
			_foco = "daltonismo"
			_repintar(),
		func() -> String: return Idioma.t("el peligro, en azul o en ámbar, y los rótulos más claros"))
	if DisplayServer.is_touchscreen_available():
		filas["mano"] = _conmutar(caja, 20.0 * u, func() -> String:
			return Idioma.t("MANDOS: %s") % Idioma.t(Ajustes.MANOS[Ajustes.mano]),
			func() -> void: Ajustes.mano = (Ajustes.mano + 1) % Ajustes.MANOS.size(),
			func() -> String: return Idioma.t("cada pulgar a un lado") if Ajustes.mano == 0 else Idioma.t("los cuatro juntos: entre dos, se pisan los dos"))
	(filas.get(_foco, filas["grande"]) as Button).grab_focus()
	_foco = ""
	_poner_nota(caja, u)
	_opcion(caja, Idioma.t("VOLVER"), 18.0 * u, _volver)

## Cada idioma en el suyo; el primero, el que diga el aparato.
func _abrir_idiomas() -> void:
	var caja := _abrir("IDIOMA")
	var u := UiEstilo.escala(get_viewport_rect().size)
	caja.add_theme_constant_override("separation", int(4.0 * u))
	if Idioma.actual != "en":
		caja.add_child(_suelto("LANGUAGE", 14.0 * u))
	var rejilla := GridContainer.new()
	rejilla.columns = 3 if get_viewport_rect().size.x > get_viewport_rect().size.y else 1
	rejilla.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	rejilla.add_theme_constant_override("h_separation", int(26.0 * u))
	var suyo: Button = null
	for l: Array in [["", "%s (%s)" % [Idioma.t("AUTOMÁTICO"), Idioma.nombre(Idioma.del_aparato())]]] + Idioma.LISTA:
		var b := _opcion(caja if l[0] == "" else rejilla, l[1], 21.0 * u, func() -> void:
			Ajustes.idioma = l[0]
			Ajustes.guardar()
			Idioma.aplicar()
			_volver())
		if l[0] == Ajustes.idioma:
			suyo = b
	caja.add_child(rejilla)
	suyo.grab_focus()
	_opcion(caja, Idioma.t("VOLVER"), 18.0 * u, _volver)

## Opción que cambia un ajuste y lo guarda; `nota` = lo que la explica mientras se
## mira. En una _rejilla, una casilla; en una columna, un renglón.
func _conmutar(caja: Control, tam: float, texto: Callable, cambia: Callable,
		nota := Callable()) -> Valor:
	var en_fila := not caja.has_meta("ancho")
	var b := Valor.new(texto.call(), tam, caja.get_meta("ancho", minf(tam * 22.0, get_viewport_rect().size.x * 0.92)), en_fila)
	caja.add_child(b)
	var dice := func() -> void: _anotar(nota.call() if nota.is_valid() else "")
	b.focus_entered.connect(dice)
	b.focus_exited.connect(_anotar.bind(""))
	b.pressed.connect(func() -> void:
		cambia.call()
		Ajustes.guardar()
		Sonido.tocar("toque")
		b.poner(texto.call())
		dice.call())
	return b

func _abrir_ayuda() -> void:
	var caja := _abrir("CÓMO JUGAR")
	var u := UiEstilo.escala(get_viewport_rect().size)
	FisicaCohete.dificultad(Ajustes.facil)  # de paseo no hay límites que contar
	var pasos: Array[Array] = [
		[Idioma.t("DESPEGA"), UiEstilo.controles()],
		[Idioma.t("APUNTA"), Idioma.t("por delante de tu destino: la línea de puntos enseña a dónde vas")],
		[Idioma.t("FRENA"), Idioma.t("pósate de pie, a menos de %d m/s de caída y %d de lado") % [int(FisicaCohete.v_chocar), int(FisicaCohete.v_chocar_x)]],
	]
	Ajustes.aplicar()
	var tam := 16.0 * u
	var ancho := minf(get_viewport_rect().size.x * 0.90, tam * 0.6 * 52.0)
	for p in pasos:
		caja.add_child(UiEstilo.etiqueta(p[0], 20.0 * u, UiEstilo.TEXTO, 400))
		caja.add_child(UiEstilo.etiqueta(UiEstilo.partir(p[1], tam, ancho), tam, UiEstilo.DATO))
		UiEstilo.aire(caja, 6.0 * u)
	_opcion(caja, Idioma.t("VUELO DE PRÁCTICAS"), 22.0 * u, _practicar).grab_focus()
	_opcion(caja, Idioma.t("VOLVER"), 18.0 * u, _cerrar)

## Cierra la pantalla abierta: a la que la abrió, o al menú.
func _volver() -> void:
	if not _de_donde.is_valid():
		_cerrar()
		return
	_dejar_planeta()
	_pantalla = _de_donde
	# de algunas se vuelve aún a otra; de las demás, al menú
	_de_donde = {_abrir_album: _abrir_cuaderno, _abrir_acerca: _abrir_ajustes, _abrir_licencias: _abrir_acerca}.get(_pantalla, Callable())
	_foco = _foco_volver
	_rehacer.call_deferred()

func _cerrar() -> void:
	var antes := Ajustes.estilo
	_pantalla = Callable()
	_de_donde = Callable()
	_en_hangar = false
	_dejar_planeta()
	Ajustes.quitar_cerrados()
	_nave.vestir()
	_mundo.vestir()
	if Ajustes.estilo != antes:
		_mundo.repintar()
		Pelicula.repintar(_pelicula)
	_rehacer()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or (event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B):
		_atras()

func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_GO_BACK_REQUEST:  # el botón Atrás de Android
		_atras.call_deferred()  # durante el aviso no se pueden cambiar los nodos

func _atras() -> void:
	if _pantalla.is_valid():
		_volver()
	else:
		get_tree().quit()

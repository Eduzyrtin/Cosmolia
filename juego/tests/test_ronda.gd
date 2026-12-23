extends SceneTree
## El mando de consola, las dos naves en la misma pantalla, el consejo tras varios
## choques, los días señalados, la postal de la foto y lo que lee el fondo de
## pantalla.
## Uso: godot --headless --fixed-fps 60 --path . --script tests/test_ronda.gd

class Graba extends "res://tests/piloto.gd":
	var vuelo := Fantasma.new()
	func _dar() -> void:
		super()
		vuelo.apuntar(f)

const DT := 1.0 / 60.0
var _fallos := 0

func _initialize() -> void:
	Ajustes.fichero = "user://ajustes_prueba_ronda.cfg"
	Records.fichero = "user://records_prueba_ronda.cfg"
	Fantasma.carpeta = "user://fantasmas_prueba_ronda"
	Album.carpeta = "user://album_prueba_ronda"
	Diario.fichero = "user://diario_prueba_ronda.dat"
	Postal.fichero = "user://postales_prueba_ronda.cfg"
	Fluidez.fichero = "user://fluidez_prueba_ronda.cfg"
	_todo()

func _limpiar() -> void:
	for f: String in [Ajustes.fichero, Records.fichero, Postal.fichero, Fluidez.fichero, "user://fondo_prueba.txt"]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	Records._c = null
	Diario.borrar()

func _check(cond: bool, nombre: String) -> void:
	print("OK   " if cond else "FALLO ", nombre)
	_fallos += 0 if cond else 1

func _pasan(n: int) -> void:
	for i in n:
		await process_frame

func _boton(d: int, b: int, si: bool) -> void:
	var e := InputEventJoypadButton.new()
	e.device = d
	e.button_index = b
	e.pressed = si
	Input.parse_input_event(e)
	await _pasan(2)

func _eje(d: int, eje: int, v: float) -> void:
	var e := InputEventJoypadMotion.new()
	e.device = d
	e.axis = eje
	e.axis_value = v
	Input.parse_input_event(e)
	await _pasan(2)

func _toca(i: int, p: Vector2, si: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = root.get_final_transform() * p
	e.pressed = si
	Input.parse_input_event(e)
	await _pasan(2)

func _todo() -> void:
	await process_frame
	TranslationServer.set_locale("es")
	_limpiar()
	Ajustes.cargar()
	Ajustes.idioma = "es"
	Ajustes.aprendido = true
	Ajustes.guardar()
	Idioma.aplicar()
	Momento.fijo = {"fecha": 301}
	await _mando()
	_consejos()
	await _consejo_en_pantalla()
	_dias()
	await _foto()
	_fondo()
	await _dos()
	_limpiar()
	print("--- %s ---" % ("SIN FALLOS" if _fallos == 0 else "%d FALLOS" % _fallos))
	quit(1 if _fallos > 0 else 0)

func _mando() -> void:
	print("-- mando de consola")
	var e: Node = root.get_node("Entrada")
	Nivel.n = 0
	var m: Node = load("res://scenes/mision.tscn").instantiate()
	root.add_child(m)
	await _pasan(3)
	_check(UiEstilo.controles().contains("W, ↑"), "sin tocarlo, se enseñan las teclas")
	await _eje(0, JOY_AXIS_TRIGGER_RIGHT, 0.9)
	_check(e.empuje and Mando.usando, "el gatillo derecho empuja")
	await _pasan(40)
	_check(m._cohete.fisica.altura() > 1.0, "y la nave despega")
	await _eje(0, JOY_AXIS_LEFT_X, -0.8)
	_check(e.izq and e.empuje and not e.der, "se gira con la palanca sin dejar de empujar")
	await _eje(0, JOY_AXIS_LEFT_X, 0.2)
	_check(not e.izq and not e.der, "y si apenas se mueve, no cuenta")
	await _eje(0, JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _boton(0, JOY_BUTTON_DPAD_RIGHT, true)
	await _eje(0, JOY_AXIS_TRIGGER_LEFT, 0.7)
	_check(e.der and e.abajo and not e.empuje, "la cruceta gira y el izquierdo empuja al revés")
	await _boton(0, JOY_BUTTON_DPAD_RIGHT, false)
	await _eje(0, JOY_AXIS_TRIGGER_LEFT, 0.0)
	_check(UiEstilo.controles().begins_with("RT: empuje"), "los textos hablan del mando: %s" % UiEstilo.controles().get_slice("\n", 0))
	_check(Mando.boton("empuja", "PS5 Controller") == "R2" and Mando.boton("frena", "Nintendo Switch Pro Controller") == "ZL", "con el nombre que tenga cada botón en el suyo")
	await _boton(0, JOY_BUTTON_B, true)
	await _boton(0, JOY_BUTTON_B, false)
	_check(m._estado == "juego", "volver no hace nada en pleno vuelo")
	await _boton(0, JOY_BUTTON_START, true)
	await _boton(0, JOY_BUTTON_START, false)
	_check(m._estado == "pausa" and paused, "Start pausa")
	var foco := root.gui_get_focus_owner()
	await _boton(0, JOY_BUTTON_DPAD_DOWN, true)
	await _boton(0, JOY_BUTTON_DPAD_DOWN, false)
	_check(foco != null and root.gui_get_focus_owner() != foco, "por el menú se anda con la cruceta")
	await _boton(0, JOY_BUTTON_B, true)
	await _boton(0, JOY_BUTTON_B, false)
	_check(m._estado == "juego" and not paused, "y volver sigue el vuelo")
	Input.joy_connection_changed.emit(0, false)
	await _pasan(2)
	_check(m._estado == "pausa" and not Mando.usando, "si se desenchufa, pausa")
	paused = false
	m.queue_free()
	await _pasan(2)
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await _pasan(3)
	menu._al_menu("AJUSTES", menu._abrir_ajustes)
	await _pasan(2)
	await _boton(0, JOY_BUTTON_B, true)
	await _boton(0, JOY_BUTTON_B, false)
	_check(not menu._pantalla.is_valid(), "en los menús, el de la derecha cierra")
	menu.queue_free()
	Mando.quitar(0)
	await _pasan(2)

## Una caída sobre la Luna, frenando cuando diga `cuando` (altura).
func _cae(alto: float, v: Vector2, frena: Callable, ladeo := 0.0, comb := 1.0) -> Array:
	Nivel.n = 0
	Nivel.elegido = Encargo.LIBRE
	Nivel.nueva_partida(77)
	Nivel.obstaculos.clear()
	var f := FisicaCohete.new()
	f.encargo = Nivel.encargo
	var l := Leccion.new()
	var meta := Nivel.destino()
	var u := Vector2.from_angle(-PI / 2.0)
	f.en_plataforma = false
	f.pos = meta.centro(0.0) + u * (meta.radio + 32.0 + alto)
	f.vel = v
	f.angulo = ladeo
	f.combustible *= comb
	for i in 60 * 60:
		if f.fin != "":
			break
		f.paso(DT, frena.call(f), 0.0)
		l.apuntar(f)
	return [f, l.decir(f), l]

func _consejos() -> void:
	print("-- consejos")
	Ajustes.facil = false
	Ajustes.aplicar()
	var nunca := _cae(900.0, Vector2(0, 90), func(_f: FisicaCohete) -> bool: return false)
	_check(nunca[1].begins_with("No llegaste a frenar"), "sin frenar: %s" % nunca[1])
	# cuánto antes había que haber empezado: se comprueba frenando desde ahí
	var metros := float(nunca[1].to_int())
	var a_tiempo := _cae(900.0, Vector2(0, 90), func(f: FisicaCohete) -> bool: return f.altura() < metros + 25.0 and f.vel.y > 8.0)
	_check(a_tiempo[0].fin == "aterrizado", "y frenando desde %d m, se llega (%s)" % [metros + 25.0, a_tiempo[0].fin])
	var tarde := _cae(900.0, Vector2(0, 90), func(f: FisicaCohete) -> bool: return f.altura() < metros * 0.45)
	_check(tarde[0].fin == "chocado" and tarde[1].begins_with("Frenaste ") and tarde[1].contains(","), "tarde: %s" % tarde[1])
	var suelta := _cae(900.0, Vector2(0, 90), func(f: FisicaCohete) -> bool: return f.altura() < metros + 120.0 and f.altura() > metros * 0.75)
	_check(suelta[0].fin == "chocado" and suelta[1].begins_with("Soltaste"), "soltando antes: %s" % suelta[1])
	var torcida := _cae(900.0, Vector2(0, 90), func(f: FisicaCohete) -> bool: return f.altura() < metros + 60.0, 1.25)
	_check(torcida[0].fin == "chocado" and (torcida[1].begins_with("Empujaste") or torcida[1].begins_with("Antes de bajar")), "torcida: %s (%s)" % [torcida[1], torcida[0].motivo_fin])
	var seca := _cae(900.0, Vector2(0, 90), func(f: FisicaCohete) -> bool: return f.altura() < metros + 60.0, 0.0, 0.012)
	_check(seca[1].begins_with("No te quedó"), "sin combustible: %s" % seca[1])
	var lado := _cae(60.0, Vector2(30, 5), func(_f: FisicaCohete) -> bool: return false)
	_check(lado[1].begins_with("Antes de bajar"), "de lado: %s" % lado[1])
	var f := FisicaCohete.new()
	f.fin = "chocado"
	_check(Leccion.new().decir(f).begins_with("Apártate"), "contra un asteroide: %s" % Leccion.new().decir(f))
	Diario.borrar()
	for fin: String in ["chocado", "aterrizado", "chocado", "dejado", "perdido"]:
		Diario.apuntar({"mundo": 0, "modo": "", "fin": fin, "t": 9.0})
	Diario.apuntar({"mundo": 1, "modo": "", "fin": "chocado", "t": 9.0})
	_check(Diario.seguidos(0) == 2 and Diario.seguidos(1) == 1 and Diario.seguidos(2) == 0, "los fracasos seguidos se cuentan por mundo, desde la última llegada")

func _consejo_en_pantalla() -> void:
	Diario.borrar()
	Nivel.n = 0
	var salen := []
	for i in 3:
		var m: Node = load("res://scenes/mision.tscn").instantiate()
		root.add_child(m)
		await _pasan(2)
		var f: FisicaCohete = m._cohete.fisica
		var meta := Nivel.destino()
		f.en_plataforma = false
		f.pos = meta.centro(0.0) + Vector2.UP * (meta.radio + 500.0)
		f.vel = Vector2(0, 90)
		f.t = 5.0
		while m._overlay == null:
			await process_frame
		var hay := false
		for l: Label in m._overlay.find_children("*", "Label", true, false):
			hay = hay or l.text.replace("\n", " ").contains("No llegaste a frenar")
		salen.append(hay)
		m.queue_free()
		await _pasan(2)
	_check(salen == [false, false, true], "el consejo sale a la tercera, no antes: %s" % [salen])

func _dias() -> void:
	print("-- días señalados")
	var claves := {}
	for mes in range(1, 13):
		for dia in range(1, 32):
			Momento.fijo["fecha"] = mes * 100 + dia
			if Fiesta.clave() != "":
				claves[Fiesta.clave()] = claves.get(Fiesta.clave(), 0) + 1
	_check(claves.size() == 6 and claves["aguila"] == 1 and claves["navidad"] == 16, "son pocos: %s" % claves)
	var bien := true
	for d in Fiesta.DIAS:
		Momento.fijo["fecha"] = d["de"]
		var c := CieloLejano.new(Vector2(640, 360))
		root.add_child(c)
		var mios := c.find_children("*", "", true, false).filter(func(x: Node) -> bool: return x is Fiesta)
		bien = bien and mios.size() == 1
		for k in 300:
			for x: Node in mios:
				x._process(0.1)
		c.free()
	_check(bien, "cada uno pone lo suyo en el cielo")
	Momento.fijo["fecha"] = 301
	var vacio := CieloLejano.new(Vector2(640, 360))
	_check(not vacio.find_children("*", "", true, false).any(func(x: Node) -> bool: return x is Fiesta), "y un día cualquiera, nada")
	vacio.free()

func _foto() -> void:
	print("-- la postal en la foto")
	Nivel.n = 1
	Nivel.elegido = Encargo.LIBRE
	Nivel.nueva_partida(55)
	var f := FisicaCohete.new()
	f.encargo = Nivel.encargo
	var p := Graba.new(f)
	p.vuelo.semilla = Nivel.semilla
	p.vuelo.nave = 2
	p.posarse(Nivel.destino())
	f.puntos = 777
	var mensaje := Postal.mensaje(p.vuelo, f)
	var corto := Postal.para_qr(mensaje)
	var r := Postal.leer(corto)
	_check(not r.is_empty() and r["texto"] == Postal.leer(mensaje)["texto"], "la del QR es la misma postal (%d letras)" % corto.length())
	_check(not Postal.leer("he leído esto: " + corto + "\n").is_empty(), "también pegada desde la cámara del móvil")
	_check(Postal.leer(corto.left(200)).is_empty() and Postal.leer(Postal.MARCA_QR).is_empty(), "y a medias no vale")
	var q := Qr.escribir(corto)
	_check(q["lado"] <= 73, "cabe en un código de %d de lado" % q["lado"])
	await _pasan(1)

func _fondo() -> void:
	print("-- fondo de pantalla")
	Records.apuntar("LA LUNA", 400, 2, 90.0)
	Records.apuntar(Nivel.LISTA[4]["nombre"], 400, 1, 90.0)
	Ajustes.nave = 0
	Fondo.apuntar("user://fondo_prueba.txt")
	_check(FileAccess.get_file_as_string("user://fondo_prueba.txt") == "nave=0\nmundos=0,4\n", "se le deja escrito qué mundos se han pisado")
	_check(not Fondo.hay(), "y solo se ofrece en Android")

func _dos() -> void:
	print("-- dos naves")
	Nivel.n = 0
	Ajustes.nave = 1
	Ajustes.aplicar()
	Pareja.empezar()
	var llegadas := Records.llegadas()
	var vuelos := Diario.vuelos().size()
	_check(FisicaCohete.empuje_max == FisicaCohete.EMPUJE, "las dos vuelan como la clásica")
	root.size = Vector2i(1280, 720)
	var d: Node = load("res://scenes/duelo.tscn").instantiate()
	root.add_child(d)
	await _pasan(4)
	var a: FisicaCohete = d._m[0].nave.fisica
	var b: FisicaCohete = d._m[1].nave.fisica
	_check(a != b and d._m[0].nave.suya != d._m[1].nave.suya, "cada mitad, su nave")
	_check(Nivel.clima == null and Nivel.hallazgo == null, "sin tiempo ni cosas raras")
	var tecla := func(k: int, si: bool) -> void:
		var e := InputEventKey.new()
		e.physical_keycode = k
		e.pressed = si
		Input.parse_input_event(e)
	tecla.call(KEY_W, true)
	await _pasan(50)
	_check(a.altura() > 5.0 and b.en_plataforma, "la W solo mueve la de la izquierda")
	tecla.call(KEY_UP, true)
	await _pasan(50)
	_check(not b.en_plataforma, "y la flecha, la de la derecha")
	tecla.call(KEY_W, false)
	tecla.call(KEY_UP, false)
	await _eje(3, JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_check(d._quiere(1).x > 0.0 and d._quiere(0).x == 0.0, "un solo mando es para la otra")
	await _eje(5, JOY_AXIS_LEFT_X, 1.0)
	_check(d._quiere(0).x > 0.0 and d._quiere(1).x == 0.0 and d._quiere(1).y > 0.0, "y con dos, uno cada una")
	await _eje(3, JOY_AXIS_TRIGGER_RIGHT, 0.0)
	await _eje(5, JOY_AXIS_LEFT_X, 0.0)
	Mando.quitar(3)
	Mando.quitar(5)
	# chocar no acaba la partida
	var meta := Nivel.destino()
	a.pos = meta.centro(a.t) + Vector2.UP * (meta.radio + 80.0)
	a.vel = Vector2(0, 100)
	a.en_plataforma = false
	while a.fin == "":
		await process_frame
	_check(a.fin == "chocado" and not d._acabado, "chocar no acaba la partida")
	await _pasan(130)
	_check(a.fin == "" and a.en_plataforma and a.t == 0.0 and a.combustible == FisicaCohete.M_COMB_INI and d._m[0].nave.visible, "se vuelve a salir, con el depósito lleno")
	d._pausar(true)
	var t := b.t
	await _pasan(20)
	_check(b.t == t, "la pausa para a las dos")
	d._pausar(false)
	b.pos = meta.centro(b.t) + Vector2.UP * (meta.radio + 40.0)
	b.vel = Vector2(0, 5)
	b.angulo = 0.0
	b.omega = 0.0
	b.en_plataforma = false
	while b.fin == "":
		await process_frame
	await _pasan(230)
	_check(d._acabado and Pareja.va == [0, 1] and d._encima != null, "quien se posa primero gana: %s" % [Pareja.va])
	_check(Records.llegadas() == llegadas and Diario.vuelos().size() == vuelos, "y no cuenta para nada más")
	d.queue_free()
	await _pasan(2)
	# con los dedos, y de pie: la de arriba, del revés
	Input.emulate_touch_from_mouse = true
	root.size = Vector2i(900, 1400)
	await _pasan(2)
	d = load("res://scenes/duelo.tscn").instantiate()
	root.add_child(d)
	await _pasan(4)
	_check(d._m[1].girada and d._m[1].hoja.position.y < d._m[0].hoja.position.y, "de pie, una enfrente de la otra")
	var hoja: TextureRect = d._m[1].hoja
	var sitio := func(i: int, mando: int) -> Vector2:
		var h: TextureRect = d._m[i].hoja
		var c: Vector2 = d._m[i].dedos.centro(mando)
		return h.position + (h.size - c if d._m[i].girada else c)
	await _toca(0, sitio.call(1, 3), true)
	_check(d._quiere(1).x > 0.0 and d._quiere(0).x == 0.0, "el ▲ de arriba es de quien está arriba")
	await _toca(1, sitio.call(0, 0), true)
	_check(d._quiere(1).x > 0.0 and d._quiere(0).y < 0.0, "y a la vez, el otro gira")
	await _toca(0, sitio.call(1, 3), false)
	await _toca(1, sitio.call(0, 0), false)
	_check(d._quiere(0) == Vector3.ZERO and d._quiere(1) == Vector3.ZERO, "al soltar, nada")
	d.queue_free()
	await _pasan(2)
	Input.emulate_touch_from_mouse = false
	Pareja.acabar()
	_check(FisicaCohete.empuje_max == 37.0, "al volver, la nave de siempre")

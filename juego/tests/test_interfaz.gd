extends SceneTree
## Los menús y la misión, con el teclado simulado: elegir destino recolorea
## todo, el hangar viste la nave, las pistas deciden cuánto se ve y cuánto
## puntúa, el avance rápido, los récords, lo que está cerrado, las misiones, el
## fantasma y el reto del día.
## Uso: godot --headless --path . --script tests/test_interfaz.gd

var _fallos := 0

func _initialize() -> void:
	TranslationServer.set_locale("es")  # los textos se miran en español
	Idioma.aplicar()
	Ajustes.fichero = "user://ajustes_prueba.cfg"
	Records.fichero = "user://records_prueba_interfaz.cfg"
	Diario.fichero = "user://diario_prueba.dat"
	Fantasma.carpeta = "user://fantasmas_prueba_interfaz"
	_limpiar()
	_todo()

func _limpiar() -> void:
	for f: String in [Ajustes.fichero, Records.fichero]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	if DirAccess.dir_exists_absolute(Fantasma.carpeta):
		for f in DirAccess.get_files_at(Fantasma.carpeta):
			DirAccess.remove_absolute("%s/%s" % [Fantasma.carpeta, f])
	Records._c = null

func _check(cond: bool, nombre: String) -> void:
	print("OK   " if cond else "FALLO ", nombre)
	_fallos += 0 if cond else 1

func _tecla(codigo: Key) -> void:
	for abajo: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = codigo
		ev.physical_keycode = codigo
		ev.pressed = abajo
		Input.parse_input_event(ev)
		await _pasan(2)

func _pasan(n: int) -> void:
	for i in n:
		await process_frame

## La opción que tiene el foco.
func _foco() -> String:
	var c := root.gui_get_focus_owner()
	if c == null:
		return ""
	return c.text if (c as Button).text != "" else (c.accessibility_name if c is Valor else c.tooltip_text)

func _todo() -> void:
	await process_frame
	Ajustes.cargar()
	Ajustes.aprendido = true  # el vuelo de prácticas va en test_tutorial.gd
	for i in 3:
		Records.apuntar_llegada()  # el menú se descubre poco a poco: eso va en test_extras.gd
	await _cerrado()
	await _con_mision()
	await _reto()
	await _atras()
	_limpiar()
	Ajustes.abierto = true
	await _menu()
	await _licencias()
	await _pistas()
	await _avance()
	_records()
	_limpiar()
	print("--- %s ---" % ("SIN FALLOS" if _fallos == 0 else "%d FALLOS" % _fallos))
	quit(1 if _fallos > 0 else 0)

## Una escena puesta como la pondría el juego, para que pueda cambiar a otra.
func _abrir(escena: String) -> Node:
	change_scene_to_file(escena)
	await _pasan(4)
	return current_scene

func _cerrado() -> void:
	Nivel.n = 0
	var m := await _abrir("res://scenes/menu.tscn")
	await _tecla(KEY_ENTER)
	_check(_foco() == "DESPEGAR", "el primer destino está abierto")
	await _tecla(KEY_UP)
	await _tecla(KEY_RIGHT)
	await _tecla(KEY_RIGHT)
	await _pasan(2)
	await _tecla(KEY_ENTER)
	_check(Nivel.n == 2 and _foco() == "SE ABRE CON 2 ESTRELLAS", "el tercero se ve, pero no se abre (%s)" % _foco())
	await _tecla(KEY_ENTER)
	await _pasan(4)
	_check(current_scene == m, "y pulsar no despega")
	await _tecla(KEY_ESCAPE)
	m._menu_foco = "HANGAR"
	m._rehacer()
	await _tecla(KEY_ENTER)
	await _tecla(KEY_ENTER)
	_check(Ajustes.nave == 1 and m._nave._cuerpo.texture == Naves.LISTA[1]["tex"], "en el hangar se prueba lo que aún no se tiene")
	await _tecla(KEY_ESCAPE)
	_check(Ajustes.nave == 0 and m._nave._cuerpo.texture == Naves.LISTA[0]["tex"], "pero al salir vuelve la de antes")
	Nivel.n = 0

## Posa la nave en marcha en un punto de un astro.
func _posar(p: Node, l: Astro, ang: float) -> void:
	var f: FisicaCohete = p._cohete.fisica
	var u := Vector2.from_angle(ang)
	f.en_plataforma = false
	f.pos = l.centro(f.t) + u * (l.radio + FisicaCohete.MITAD_NAVE + 5.0)
	f.vel = l.vel(f.t) - u * 5.0
	f.angulo = ang + PI / 2.0
	for i in 400:
		await process_frame
		if p._estado == "fin":
			break
	await create_timer(4.2).timeout

func _con_mision() -> void:
	Nivel.n = 0
	var m := await _abrir("res://scenes/menu.tscn")
	await _tecla(KEY_ENTER)
	await _tecla(KEY_DOWN)
	_check(_foco() == "MISIÓN: VIAJE LIBRE", "debajo de DESPEGAR se elige la misión (%s)" % _foco())
	await _tecla(KEY_ENTER)
	await _tecla(KEY_ENTER)
	_check(Nivel.elegido == Encargo.MUESTRA and _foco() == "MISIÓN: MUESTRA", "y va cambiando")
	await _tecla(KEY_UP)
	await _tecla(KEY_ENTER)
	await _pasan(6)
	var p := current_scene
	_check(p != m and p.get("_cohete") != null and p._cohete.fisica.encargo.tipo == Encargo.MUESTRA, "DESPEGAR la lleva a la partida")
	_check(p._mundo._vuelo == null, "sin fantasma, porque aún no hay vuelo guardado")
	var semilla := Nivel.semilla
	var e: Encargo = p._cohete.fisica.encargo
	await _posar(p, Nivel.destino(), e.ang + 300.0 / Nivel.destino().radio)
	_check(_foco() == "DESPEGAR OTRA VEZ", "posarse lejos de los cristales deja volver a intentarlo (%s)" % _foco())
	await _tecla(KEY_ENTER)
	_check(p._estado == "juego" and p._cohete.fisica.fin == "" and p._cohete.fisica.en_plataforma, "y la partida sigue")
	await _posar(p, Nivel.destino(), e.ang)
	_check(e.estado == Encargo.HECHO and _foco() == "VOLVER A LA TIERRA", "al acertar, toca volver (%s)" % _foco())
	await _tecla(KEY_ENTER)
	await _posar(p, Nivel.astros[0], -PI / 2.0)
	_check(e.estado == Encargo.CUMPLIDO and Records.encargo_hecho("LA LUNA", "muestra"), "y en la Tierra se cumple")
	_check(Progreso.estrellas() >= 2 and _foco().begins_with("SIGUIENTE") or _foco() == "REINTENTAR", "con su estrella (%d)" % Progreso.estrellas())
	_check(Fantasma.hay(Records.clave("LA LUNA")), "el vuelo queda guardado")
	Nivel.elegido = Encargo.LIBRE
	Ajustes.fantasma = true
	p = await _abrir("res://scenes/mision.tscn")
	_check(p._mundo._vuelo != null and Nivel.semilla == semilla, "con FANTASMA se repite el sitio, y ahí está")
	Ajustes.fantasma = false
	p = await _abrir("res://scenes/mision.tscn")
	_check(p._mundo._vuelo == null and Nivel.semilla != semilla, "y sin él, otro sitio")

func _reto() -> void:
	Nivel.n = 1
	Ajustes.facil = true
	Ajustes.guardar()
	var m := await _abrir("res://scenes/menu.tscn")
	m._menu_foco = "RETO DEL DÍA"
	m._rehacer()
	await _tecla(KEY_ENTER)
	_check(_foco() == "DESPEGAR", "el reto del día se abre")
	await _tecla(KEY_ENTER)
	await _pasan(6)
	var hoy := Reto.de(Reto.dia())
	var p := current_scene
	var f: FisicaCohete = p._cohete.fisica
	_check(Nivel.n == hoy["destino"] and Nivel.semilla == hoy["semilla"] and f.encargo.tipo == hoy["encargo"]
		and not FisicaCohete.facil, "con el destino, el sitio y la misión de hoy, en normal")
	f.encargo.estado = Encargo.HECHO if not f.encargo.de_vuelta() else Encargo.CUMPLIDO
	await _posar(p, Nivel.destino(), 1.0)
	_check(not Records.de(Reto.clave(Reto.dia())).is_empty(), "deja su propio récord")
	_check(Reto.reto_hoy() and Reto.racha() == 1, "y cuenta como cumplido")
	_check(Reto.resultado(f).contains("reto del") and Reto.resultado(f).contains("★"), "el resultado se puede copiar:\n%s" % Reto.resultado(f))
	await _abrir("res://scenes/mision.tscn")
	_check(current_scene._mundo._vuelo != null, "repetirlo es volar contra el mejor intento de hoy")
	await _abrir("res://scenes/menu.tscn")
	_check(Reto.actual.is_empty() and Nivel.n == 1 and Ajustes.facil, "y en el menú vuelve todo a lo suyo")
	Ajustes.facil = false
	Ajustes.guardar()
	current_scene.queue_free()
	await _pasan(2)

## El botón Atrás del móvil, que llega como aviso y no como tecla.
func _atras() -> void:
	_check(not ProjectSettings.get_setting("application/config/quit_on_go_back"), "Atrás no cierra el juego por su cuenta")
	Nivel.n = 0
	Nivel.elegido = Encargo.LIBRE
	var p := await _abrir("res://scenes/mision.tscn")
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _pasan(3)
	_check(p._estado == "pausa" and paused and p._overlay != null, "en vuelo, Atrás abre la pausa")
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _pasan(3)
	_check(p._estado == "juego" and not paused, "y otra vez, sigue la partida")
	await _posar(p, Nivel.destino(), 1.0)
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _pasan(5)
	var m := current_scene
	_check(m != p and m.get("_pantalla") != null, "con el resultado en pantalla, va al menú")
	await _tecla(KEY_ENTER)
	_check(m._pantalla.is_valid(), "se abren los destinos")
	root.propagate_notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _pasan(3)
	_check(not m._pantalla.is_valid() and current_scene == m, "y Atrás los cierra")
	m.queue_free()
	await _pasan(2)

func _menu() -> void:
	Nivel.n = 0
	var m: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	await _pasan(3)
	_check(_foco() == "JUGAR", "el menú empieza en JUGAR")
	await _tecla(KEY_ENTER)
	_check(_foco() == "DESPEGAR", "JUGAR abre los destinos, con DESPEGAR a mano")
	var dorado := UiEstilo.DATO
	await _tecla(KEY_UP)
	_check(_foco() == "LA LUNA", "arriba, el disco elegido (%s)" % _foco())
	var vistos := {}
	var orden := Nivel.visibles()
	for i: int in orden:
		_check(_foco() == Nivel.LISTA[i]["nombre"] and Nivel.n == i, "disco de %s" % Nivel.LISTA[i]["nombre"])
		vistos[UiEstilo.DATO.to_html()] = true
		if i != orden[-1]:
			await _tecla(KEY_RIGHT)
			await _pasan(2)
	_check(vistos.size() == Nivel.LISTA.size() and UiEstilo.DATO != dorado, "cada destino da su color a la interfaz")
	await _tecla(KEY_ENTER)
	_check(_foco() == "DESPEGAR", "elegir un disco lleva a DESPEGAR")
	await _tecla(KEY_ESCAPE)
	_check(_foco() == "JUGAR", "Esc vuelve al menú")
	m._menu_foco = "HANGAR"
	m._rehacer()
	await _tecla(KEY_ENTER)
	_check(_foco().begins_with("NAVE") and m._en_hangar, "el hangar se abre")
	for i in Naves.LISTA.size():
		await _tecla(KEY_ENTER)
	_check(Ajustes.nave == 0, "pasar por todas las naves da la vuelta")
	await _tecla(KEY_ENTER)
	var tex: Texture2D = m._nave._cuerpo.texture
	_check(Ajustes.nave == 1 and tex == Naves.LISTA[1]["tex"], "y la nave cambia al momento")
	m._foco = "COLOR"
	m._rehacer()
	await _pasan(2)
	await _tecla(KEY_ENTER)
	await _pasan(2)
	_check(Ajustes.estilo == 1 and _foco().contains("ORO"), "el color se fija y se queda elegido (%s)" % _foco())
	Ajustes.nave = 0
	Ajustes.cargar()
	_check(Ajustes.nave == 1 and Ajustes.estilo == 1, "y queda guardado")
	Ajustes.nave = 0
	Ajustes.estilo = 0
	m.queue_free()
	await _pasan(2)

func _mision(pistas: int) -> Node:
	Nivel.n = 0
	Ajustes.pistas = pistas
	var p: Node = load("res://scenes/mision.tscn").instantiate()
	root.add_child(p)
	await _pasan(2)
	return p

## Nave en vuelo, sin motor, a `alt` metros sobre la Tierra.
func _suelta(p: Node, alt: float, vel: Vector2) -> FisicaCohete:
	var f: FisicaCohete = p._cohete.fisica
	f.en_plataforma = false
	f.pos = Vector2(0, -(FisicaCohete.R_JUEGO_T + FisicaCohete.MITAD_NAVE + alt))
	f.h = alt
	f.vel = vel
	return f

## AJUSTES, ACERCA DE y las licencias, que tienen que ir enteras con el juego.
func _licencias() -> void:
	var m: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	await _pasan(3)
	m._al_menu("AJUSTES", m._abrir_ajustes)
	await _pasan(2)
	m._ir(m._abrir_acerca, m._abrir_ajustes)
	await _pasan(3)
	_check(_foco() == "LICENCIAS", "ACERCA DE lleva a las licencias (%s)" % _foco())
	await _tecla(KEY_ENTER)
	await _pasan(3)
	_check(_foco() == Licencias.LISTA[0], "que salen en lista (%s)" % _foco())
	_check(FileAccess.get_file_as_string("res://assets/licencias/COSMOLIA.txt") == FileAccess.get_file_as_string(ProjectSettings.globalize_path("res://") + "../LICENSE"), "la del juego es la misma LICENSE del repositorio")
	var claves := ["GNU GENERAL PUBLIC LICENSE", "Juan Linietsky", "FreeType", "SIL OPEN FONT LICENSE", "Bitstream Vera"]
	for i in Licencias.LISTA.size():
		_check(Licencias.texto(i).contains(claves[i]), "%s: %d letras" % [Licencias.LISTA[i], Licencias.texto(i).length()])
	await _tecla(KEY_ENTER)
	await _pasan(3)
	var l := m.find_children("*", "ScrollContainer", true, false)[0] as Lector
	Input.action_press("ui_down")
	await create_timer(0.5).timeout
	Input.action_release("ui_down")
	_check(l.scroll_vertical > 50 and _foco() == "VOLVER", "y se baja con las flechas o el mando (%d)" % l.scroll_vertical)
	for donde: String in [Licencias.LISTA[0], "LICENCIAS", "ACERCA DE"]:
		await _tecla(KEY_ESCAPE)
		await _pasan(3)
		_check(_foco() == donde, "Esc vuelve un paso (%s)" % _foco())
	await _tecla(KEY_ESCAPE)
	await _pasan(3)
	_check(not m._pantalla.is_valid(), "y de AJUSTES, al menú")
	m.queue_free()
	await _pasan(2)

func _pistas() -> void:
	for caso: Array in [[Ajustes.NINGUNA, 2.0], [Ajustes.JUSTAS, 1.5], [Ajustes.TODAS, 1.0]]:
		var p: Node = await _mision(caso[0])
		var f := _suelta(p, 900.0, Vector2(0, 130.0))
		await _pasan(20)
		var tr: Trayectoria = p._mundo.trayectoria
		_check(f.bono == caso[1], "pistas %s: puntos ×%s" % [Ajustes.PISTAS[caso[0]], f.bono])
		_check(tr.ve_toque() == (caso[0] != Ajustes.NINGUNA), "y %s dónde va a caer si le quedan 6 s" % (
			"no enseña" if caso[0] == Ajustes.NINGUNA else "enseña"))
		_check((p._hud._alerta != "") == (caso[0] != Ajustes.NINGUNA), "y %savisa de que frene" % ("no " if caso[0] == Ajustes.NINGUNA else ""))
		_suelta(p, 6000.0, Vector2(20, -120.0))
		await _pasan(20)
		_check(tr.ve_toque() == (caso[0] == Ajustes.TODAS), "a más de un minuto, solo lo enseñan TODAS")
		if caso[0] == Ajustes.NINGUNA:
			p._pausar(true)
			await _pasan(2)
			await _tecla(KEY_DOWN)
			await _tecla(KEY_DOWN)
			await _tecla(KEY_DOWN)
			_check(_foco().begins_with("PISTAS"), "en la pausa se pueden cambiar")
			await _tecla(KEY_ENTER)
			await _tecla(KEY_ENTER)
			_check(Ajustes.pistas == Ajustes.TODAS and f.bono == 1.0, "pedir más ayuda quita el premio")
			await _tecla(KEY_ENTER)
			_check(Ajustes.pistas == Ajustes.NINGUNA and f.bono == 1.0, "y quitarla después no lo devuelve")
			p._pausar(false)
		p.queue_free()
		await _pasan(2)

func _avance() -> void:
	var p: Node = await _mision(Ajustes.JUSTAS)
	var f := _suelta(p, 4000.0, Vector2(40, -150.0))
	await _pasan(5)
	var t0 := f.t
	await create_timer(1.0).timeout
	var normal := f.t - t0
	_check(p._hud._avance.visible, "subiendo sin motor se ofrece el avance rápido")
	await _tecla(KEY_F)
	t0 = f.t
	await create_timer(1.0).timeout
	_check(p._cohete.avanza and f.t - t0 > normal * 3.5, "F lo enciende: %.1f s de vuelo en uno" % (f.t - t0))
	var e: Node = root.get_node("Entrada")
	e.set_empuje(true)
	await _pasan(6)
	e.set_empuje(false)
	_check(not p._cohete.avanza, "y tocar un mando lo quita")
	_suelta(p, 700.0, Vector2(0, 90.0))
	await _pasan(6)
	await _tecla(KEY_F)
	_check(not p._cohete.avanza and not p._hud._avance.visible, "cerca del suelo no se puede")
	p.queue_free()
	await _pasan(2)

func _records() -> void:
	Ajustes.facil = false
	_check(Records.de("PRUEBA").is_empty(), "sin partidas no hay récord")
	_check(Records.apuntar("PRUEBA", 400, 3, 120.0), "la primera lo es")
	_check(not Records.apuntar("PRUEBA", 300, 1, 90.0), "una peor, no")
	var r := Records.de("PRUEBA")
	_check(r["puntos"] == 400 and r["estrellas"] == 3 and r["segundos"] == 90.0, "se guarda lo mejor de cada cosa")
	Ajustes.facil = true
	_check(Records.de("PRUEBA").is_empty(), "la dificultad fácil lleva los suyos")
	Ajustes.facil = false
	Records._c = null
	_check(Records.de("PRUEBA").get("puntos", 0) == 400, "y siguen ahí al volver a abrir el juego")

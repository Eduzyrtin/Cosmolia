extends SceneTree
## El vuelo de prácticas: un alumno que solo hace lo que se le dice, con sus
## reflejos y sus despistes, tiene que acabar posado. Y luego, lo mismo en la
## partida de verdad, con sus textos y sus botones.
## Uso: godot --headless --fixed-fps 60 --path . --script tests/test_tutorial.gd

const DT := 1.0 / 60.0

var _fallos := 0

func _initialize() -> void:
	Ajustes.fichero = "user://ajustes_prueba_tutorial.cfg"
	Records.fichero = "user://records_prueba_tutorial.cfg"
	Diario.fichero = "user://diario_prueba.dat"
	_limpiar()
	TranslationServer.set_locale("es")
	Idioma.aplicar()
	_todo()

func _limpiar() -> void:
	for f: String in [Ajustes.fichero, Records.fichero]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	Records._c = null

func _check(cond: bool, nombre: String) -> void:
	print("OK   " if cond else "FALLO ", nombre)
	_fallos += 0 if cond else 1

func _pasan(n: int) -> void:
	for i in n:
		await process_frame

func _todo() -> void:
	await process_frame
	Ajustes.cargar()
	_alumnos()
	await _ofrecido()
	await _de_verdad()
	_limpiar()
	print("--- %s ---" % ("SIN FALLOS" if _fallos == 0 else "%d FALLOS" % _fallos))
	quit(1 if _fallos > 0 else 0)

## Un vuelo siguiendo los consejos. `tarda` = segundos en hacer caso a algo
## nuevo, más o menos; `suelta` = en dejar lo que ya se hace, que se ve venir.
func _alumno(tarda: float, suelta: float, semilla: int) -> Dictionary:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	Nivel.nueva_partida()
	var f := FisicaCohete.new()
	f.encargo = Nivel.encargo
	var linea := Trayectoria.new(null)
	var guia := Tutorial.new()
	var pisa := {"arriba": false, "izq": false, "der": false}
	var falta := {"arriba": INF, "izq": INF, "der": INF}
	var pasos := {}
	var reloj := 0.0
	var cambios := 0
	var fugaces := 0      # consejos que duran menos de lo que se tarda en leerlos
	var desde := -1.0
	var antes := ""
	while f.fin == "" and reloj < 240.0:
		linea.calcular(f)
		guia.mirar(f, linea)
		if guia.texto != antes:
			cambios += 1
			fugaces += int(reloj - desde < 0.4)
			desde = reloj
			antes = guia.texto
		pasos[guia.paso] = pasos.get(guia.paso, 0.0) + DT
		for m: String in pisa:
			if (m in guia.mandos) == pisa[m]:
				falta[m] = INF
				continue
			if falta[m] == INF:
				falta[m] = (suelta if pisa[m] else tarda) * rnd.randf_range(0.6, 1.4)
			falta[m] -= DT
			if falta[m] <= 0.0:
				pisa[m] = not pisa[m]
				falta[m] = INF
		f.paso(DT, pisa["arriba"], (1.0 if pisa["der"] else 0.0) - (1.0 if pisa["izq"] else 0.0))
		reloj += DT
	linea.free()
	return {"f": f, "pasos": pasos, "reloj": reloj, "cambios": cambios, "fugaces": fugaces}

func _alumnos() -> void:
	Nivel.n = 4
	Ajustes.pistas = Ajustes.NINGUNA
	Tutorial.empezar()
	_check(Nivel.datos()["nombre"] == "TYRO" and Ajustes.pistas == Ajustes.TODAS, "el vuelo de prácticas va a su luna, con todas las pistas")
	for caso: Array in [["de reflejos perfectos", 0.0, 0.0], ["atento", 0.2, 0.2], ["normal", 0.5, 0.25],
			["lento", 0.9, 0.3], ["muy lento", 1.5, 0.4], ["que suelta tarde", 0.6, 0.5]]:
		var bien := 0
		var tiempos := []
		var golpes := []
		var cambios := []
		var motivos := {}
		var completo := 0
		for k in 12:
			var r := _alumno(caso[1], caso[2], 100 + k)
			var f: FisicaCohete = r["f"]
			if f.fin == "aterrizado":
				bien += 1
				tiempos.append(roundi(r["reloj"]))
				golpes.append(roundi(f.golpe))
				cambios.append("%d/%d" % [r["fugaces"], r["cambios"]])
				completo += int(r["pasos"].size() == Tutorial.PASOS.size())
			else:
				var por := "%s %s" % [f.fin, f.motivo_fin]
				motivos[por] = motivos.get(por, 0) + 1
		_check(bien >= (12 if caso[1] < 1.0 else 11), "alumno %s: se posa %d de 12, en %s s, a %s m/s, con %s consejos fugaces %s" % [caso[0], bien, tiempos, golpes, cambios,
			motivos if not motivos.is_empty() else ""])
		_check(completo == bien, "y pasa por los cinco pasos")
	Tutorial.acabar()
	_check(Nivel.n == 4 and Ajustes.pistas == Ajustes.NINGUNA and Nivel.datos()["nombre"] == "ZEPHYRA", "y al acabar vuelve lo del jugador")
	Nivel.n = 0
	Ajustes.pistas = Ajustes.JUSTAS

func _tecla(codigo: Key) -> void:
	for abajo: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = codigo
		ev.physical_keycode = codigo
		ev.pressed = abajo
		Input.parse_input_event(ev)
		await _pasan(2)

func _foco() -> String:
	var c := root.gui_get_focus_owner() as Button
	return "" if c == null else (c.text if c.text != "" else c.accessibility_name)

func _abrir(escena: String) -> Node:
	change_scene_to_file(escena)
	await _pasan(4)
	return current_scene

## A quien no ha volado nunca se le ofrece antes de los destinos.
func _ofrecido() -> void:
	Ajustes.aprendido = false
	await _abrir("res://scenes/menu.tscn")
	await _tecla(KEY_ENTER)
	_check(_foco() == "APRENDER A VOLAR", "al que nunca ha volado, JUGAR le ofrece aprender (%s)" % _foco())
	await _tecla(KEY_ESCAPE)
	_check(_foco() == "JUGAR", "y Esc lo deja para otro día")
	await _tecla(KEY_ENTER)
	await _tecla(KEY_DOWN)
	await _tecla(KEY_ENTER)
	await _pasan(3)
	_check(_foco() == "DESPEGAR" and Ajustes.aprendido, "quien ya sabe pasa a los destinos (%s)" % _foco())
	Ajustes.aprendido = false
	Ajustes.cargar()
	_check(Ajustes.aprendido, "y no se le vuelve a preguntar")
	current_scene._menu_foco = "CÓMO JUGAR"
	current_scene._cerrar()
	await _pasan(2)
	await _tecla(KEY_ENTER)
	_check(_foco() == "VUELO DE PRÁCTICAS", "en CÓMO JUGAR sigue estando (%s)" % _foco())
	Ajustes.aprendido = false
	Ajustes.guardar()

## La partida entera desde el menú, tocando los mandos que pide.
func _de_verdad() -> void:
	Nivel.n = 3
	Ajustes.abierto = true
	Ajustes.pistas = Ajustes.NINGUNA
	Ajustes.guardar()
	await _tecla(KEY_ENTER)
	await _pasan(6)
	var p := current_scene
	_check(p.get("_tutor") != null and Tutorial.activo, "se abre el vuelo de prácticas")
	_check(p._hud._guia.size() == 3 and p._hud._guia[1].contains("↑") and p._hud._guia[2] == "↑",
		"y empieza por el despegue: «%s»" % (p._hud._guia[1] if p._hud._guia.size() == 3 else ""))
	p._pausar(true)
	_check(p._hud.callado and not p._overlay.find_children("*", "Button", true, false).any(
		func(b: Button) -> bool: return b.accessibility_name.begins_with("PISTAS")), "en pausa el consejo se calla, y las pistas no se tocan")
	p._pausar(false)
	var e: Node = root.get_node("Entrada")
	var f: FisicaCohete = p._cohete.fisica
	var tope := 60 * 120
	while f.fin == "" and tope > 0:
		var pide: Array[String] = p._tutor.mandos
		e.set_empuje("arriba" in pide)
		e.set_izq("izq" in pide)
		e.set_der("der" in pide)
		tope -= 1
		await process_frame
	e.soltar()
	_check(f.fin == "aterrizado", "haciendo lo que dice se llega: %s %s, a %.0f m/s en %.0f s" % [f.fin, f.motivo_fin, f.golpe, f.t])
	await create_timer(4.5).timeout
	_check(_foco() == "IR A LA LUNA" and p._hud._guia.is_empty(), "y propone ir a la Luna (%s)" % _foco())
	_check(Ajustes.aprendido and Progreso.estrellas() == 0 and Records.de("TYRO").is_empty(), "sin récord ni estrellas: era de prácticas")
	var c := ConfigFile.new()
	c.load(Ajustes.fichero)
	_check(int(c.get_value("ajustes", "pistas")) == Ajustes.NINGUNA, "sin tocar las pistas guardadas")
	await _tecla(KEY_ENTER)
	await _pasan(6)
	_check(not Tutorial.activo and Nivel.n == 0 and current_scene != p and Ajustes.pistas == Ajustes.NINGUNA
		and current_scene._tutor == null, "la Luna, ya sin guía y con lo del jugador")
	# y dejándolo a medias
	Tutorial.empezar()
	p = await _abrir("res://scenes/mision.tscn")
	p._cohete.fisica._estrellar("de prueba")
	await create_timer(3.0).timeout
	_check(_foco() == "REINTENTAR", "si se estrella, se puede repetir (%s)" % _foco())
	await _abrir("res://scenes/menu.tscn")
	_check(not Tutorial.activo and Nivel.n == 0 and Ajustes.pistas == Ajustes.NINGUNA, "y en el menú se acaba")
	current_scene.queue_free()
	await _pasan(2)

extends SceneTree
## Lo que tiene de suyo cada mundo, las cosas raras del camino, las banderas, el
## paseo, el mundo secreto con su final y los iconos del menú.
## Uso: godot --headless --fixed-fps 60 --path . --script tests/test_mundos.gd

const DT := 1.0 / 60.0

var _fallos := 0

func _initialize() -> void:
	Ajustes.fichero = "user://ajustes_prueba_mundos.cfg"
	Records.fichero = "user://records_prueba_mundos.cfg"
	Diario.fichero = "user://diario_prueba.dat"
	Fantasma.carpeta = "user://fantasmas_prueba_mundos"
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

func _pasan(n: int) -> void:
	for i in n:
		await process_frame

func _todo() -> void:
	await process_frame
	TranslationServer.set_locale("es")
	_limpiar()
	Ajustes.cargar()
	Ajustes.idioma = "es"
	Ajustes.aprendido = true
	Ajustes.guardar()
	Idioma.aplicar()
	_caracteres()
	_linea()
	_hallazgos()
	_banderas()
	_paseo()
	_secreto()
	await _en_marcha()
	await _de_paseo()
	await _final()
	await _menu()
	_limpiar()
	print("--- %s ---" % ("SIN FALLOS" if _fallos == 0 else "%d FALLOS" % _fallos))
	quit(1 if _fallos > 0 else 0)

func _tecla(codigo: Key) -> void:
	for abajo: bool in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = codigo
		ev.physical_keycode = codigo
		ev.pressed = abajo
		Input.parse_input_event(ev)
		await _pasan(2)

func _cual(caracter: String) -> int:
	for i in Nivel.LISTA.size():
		if Nivel.LISTA[i].get("caracter", "") == caracter:
			return i
	return 0

## Una nave a `alt` metros sobre el destino, en el ángulo `ang` (o lejos de las
## zonas), de pie y con esa velocidad hacia arriba y de lado.
func _sobre(destino: int, alt: float, sube: float, lado: float, ang := INF, semilla := 7) -> FisicaCohete:
	Nivel.n = destino
	Nivel.elegido = Encargo.LIBRE
	Nivel.nueva_partida(semilla)
	var l := Nivel.destino()
	var a := ang if ang != INF else _lejos(l)
	var u := Vector2.from_angle(a)
	var f := FisicaCohete.new()
	f.encargo = Nivel.encargo
	f.en_plataforma = false
	f.pos = l.centro(0.0) + u * (l.radio + FisicaCohete.MITAD_NAVE + alt)
	f.vel = l.vel(0.0) + u * sube + Vector2(-u.y, u.x) * lado
	f.angulo = a + PI / 2.0
	f.h = f.pos.length() - FisicaCohete.R_JUEGO_T - FisicaCohete.MITAD_NAVE
	return f

## Un sitio sin zona ni géiser a mano.
func _lejos(l: Astro) -> float:
	var mejor := 0.0
	var libre := -1.0
	for i in 180:
		var a := TAU * i / 180.0 - PI
		var d := INF
		for z in l.zonas:
			d = minf(d, absf(angle_difference(a, z.x)) * l.radio - z.y * 0.5)
		for g in l.geiseres:
			d = minf(d, absf(angle_difference(a, g)) * l.radio)
		if d > libre:
			libre = d
			mejor = a
	return mejor

func _cae(f: FisicaCohete, tope := 40.0) -> void:
	while f.fin == "" and f.t < tope:
		f.paso(DT, false, 0.0)

func _angulo(f: FisicaCohete) -> float:
	return (f.pos - Nivel.destino().centro(f.t)).angle()

func _caracteres() -> void:
	print("-- mundos con carácter")
	var suyos := {}
	for d in Nivel.LISTA:
		if d.has("caracter"):
			suyos[d["caracter"]] = true
			_check(Caracter.TEXTO.has(d["caracter"]) and Caracter.CORTO.has(d["caracter"]), "%s: %s" % [d["nombre"], Caracter.CORTO[d["caracter"]]])
	_check(suyos.size() == Caracter.TEXTO.size(), "cada uno en su mundo, sin repetir")
	var g := {}
	for d in Nivel.LISTA:
		g[d["g"]] = g.get(d["g"], 0) + 1
	_check(g.values().max() <= 2, "no hay más de dos mundos con la misma gravedad %s" % g)
	# hielo: lo que recorre tras tocar a 12 m/s de lado
	var corre := []
	for n: int in [0, _cual(Caracter.HIELO)]:
		var f := _sobre(n, 1.0, -3.0, 12.0)
		var a0 := _angulo(f)
		_cae(f)
		corre.append(absf(angle_difference(a0, _angulo(f))) * Nivel.destino().radio)
		_check(f.fin == "aterrizado", "tocar a 12 m/s de lado en %s acaba bien (%.0f m) %s" % [Nivel.destino().nombre, corre[-1], f.motivo_fin])
	_check(corre[1] > corre[0] * 2.5, "en el hielo se resbala mucho más")
	# goma: hasta dónde rebota
	var bota := []
	for n: int in [0, _cual(Caracter.GOMA)]:
		var f := _sobre(n, 1.0, -25.0, 0.0)
		var toco := false
		var alto := 0.0
		while f.fin == "" and f.t < 60.0:
			f.paso(DT, false, 0.0)
			toco = toco or f.tocando
			alto = maxf(alto, f.altura()) if toco else 0.0
		bota.append(alto)
		_check(f.fin == "aterrizado", "y al final se para (%s, %.0f s)" % [Nivel.destino().nombre, f.t])
	_check(bota[1] > 9.0 and bota[1] > bota[0] * 4.0, "en la goma se rebota: %.1f m, y en la Luna %.1f" % [bota[1], bota[0]])
	# aire: a qué velocidad llega algo que cae desde 900 m
	var con := _sobre(_cual(Caracter.AIRE), 900.0, 0.0, 0.0)
	var sin := _sobre(_cual(Caracter.AIRE), 900.0, 0.0, 0.0)
	Nivel.destino().caracter = ""
	var v := []
	for f: FisicaCohete in [sin, con]:
		while not f.tocando and f.fin == "":
			f.paso(DT, false, 0.0)
		v.append(f.golpe)
		Nivel.destino().caracter = Caracter.AIRE
	_check(v[1] < v[0] * 0.72 and v[1] > FisicaCohete.v_chocar, "el aire frena la caída, pero no basta: %.0f m/s en vez de %.0f" % [v[1], v[0]])
	# polvo: perdona un golpe que en otro sitio rompe la nave
	for n: int in [0, _cual(Caracter.POLVO)]:
		var f := _sobre(n, 0.5, -39.0, 0.0)
		_cae(f)
		_check(f.fin == ("chocado" if n == 0 else "aterrizado"), "tocar a 39 m/s en %s: %s" % [Nivel.destino().nombre, f.fin])
	var fuerte := _sobre(_cual(Caracter.POLVO), 0.5, -55.0, 0.0)
	_cae(fuerte)
	_check(fuerte.fin == "chocado" and fuerte.motivo_fin.contains(str(int(FisicaCohete.v_chocar + Caracter.COLCHON))), "pero no cualquiera (%s)" % fuerte.motivo_fin)
	# viento: aparta de lado, siempre hacia el mismo, y arriba no se nota
	var w := _sobre(_cual(Caracter.VIENTO), 120.0, 0.0, 0.0)
	for i in 180:
		w.paso(DT, false, 0.0)
	var u := w.desde().normalized()
	var de_lado := w.vel_rel().dot(Vector2(-u.y, u.x)) * Nivel.destino().sopla
	_check(de_lado > 3.0 and de_lado < 9.0, "en 3 s el viento la pone a %.1f m/s de lado" % de_lado)
	_check(Caracter.empuja(Nivel.destino(), Nivel.destino().centro(0.0) + Vector2.UP * 4000.0, Vector2.ZERO, 0.0) == Vector2.ZERO, "de lejos no hay nada de esto")
	# imán: cae hacia la zona
	var l := _sobre(_cual(Caracter.IMAN), 200.0, 0.0, 0.0)
	var z := Nivel.destino().zonas[1]
	l = _sobre(_cual(Caracter.IMAN), 260.0, 0.0, 0.0, z.x + (z.y * 0.5 + 35.0) / Nivel.destino().radio)
	while not l.tocando and l.fin == "":
		l.paso(DT, false, 0.0)
	_check(Nivel.destino().zona_en(l.desde()) == 1, "a 35 m de una zona, el imán la mete dentro (a %.0f m del centro, de %.0f)" % [absf(angle_difference(l.desde().angle(), z.x)) * Nivel.destino().radio, z.y * 0.5])
	_check(absf(l.vel_rel().cross(l.desde().normalized())) < FisicaCohete.v_chocar_x, "sin pasarse de lado (%.0f m/s)" % absf(l.vel_rel().cross(l.desde().normalized())))
	# géiseres
	var frio := 99
	for s in 40:
		_sobre(_cual(Caracter.GEISER), 10.0, 0.0, 0.0, INF, s + 1)
		frio = mini(frio, Nivel.destino().geiseres.size())
		for x in Nivel.destino().geiseres:
			if Nivel.destino().zona_en(Vector2.from_angle(x)) >= 0:
				frio = -1
	_check(frio >= 2, "siempre hay al menos dos géiseres, y ninguno en una zona (%d)" % frio)
	var c := _sobre(_cual(Caracter.GEISER), 60.0, 0.0, 0.0)
	var cometa := Nivel.destino()
	_sobre(_cual(Caracter.GEISER), 60.0, 0.0, 0.0)
	_check(cometa.geiseres == Nivel.destino().geiseres, "la misma semilla los pone en el mismo sitio")
	c = _sobre(_cual(Caracter.GEISER), 60.0, 0.0, 0.0, cometa.geiseres[0])
	c.t = Caracter.CADA_GEISER + 0.4
	cometa = Nivel.destino()
	c.pos = cometa.centro(c.t) + Vector2.from_angle(cometa.geiseres[0]) * (cometa.radio + 92.0)
	c.vel = cometa.vel(c.t)
	for i in 90:
		c.paso(DT, false, 0.0)
	_check(c.vel_rel().dot(c.desde()) > 0.0, "un chorro la lleva hacia arriba")
	var abierto := 0
	for i in 900:
		abierto += int(Caracter.chorro(0, i * 0.01) > 0.5)
	_check(abierto > 200 and abierto < 400, "y está abierto un tercio del tiempo (%d %%)" % (abierto / 9))

## La línea de puntos acierta también donde hay aire, viento o imanes.
func _linea() -> void:
	print("-- la línea")
	var escena := Node2D.new()
	root.add_child(escena)
	for n in Nivel.LISTA.size():
		var f := _sobre(n, 320.0, -20.0, 14.0)
		var m := Mundo.new()
		escena.add_child(m)
		m.actualizar(f.pos, f.vel, f.angulo, f.t)
		m.trayectoria.calcular(f)
		var dice := m.trayectoria.toque - Nivel.destino().centro(f.t)  # vista desde el mundo
		var toca := m.trayectoria.toca
		while not f.tocando and f.fin == "":
			f.paso(DT, false, 0.0)
		var falla := absf(angle_difference(dice.angle(), f.desde().angle())) * Nivel.destino().radio
		_check(toca == Nivel.destino() and falla < 14.0, "%s: acierta dónde cae (se va %.0f m)" % [Nivel.destino().nombre, falla])
		m.free()
	escena.free()

func _hallazgos() -> void:
	print("-- cosas raras")
	Nivel.n = 0
	Nivel.nueva_partida(3)
	_check(Nivel.hallazgo == null, "quien no ha llegado a ningún sitio no encuentra nada")
	Records.apuntar("LA LUNA", 100, 1, 100.0)
	var hay := 0
	var mal := 0
	var cuales := {}
	for i in 330:
		Nivel.n = i % Nivel.LISTA.size()
		Nivel.nueva_partida(500 + i)
		var h := Nivel.hallazgo
		if h == null:
			continue
		hay += 1
		cuales[h.clave] = true
		for a in Nivel.astros.slice(1):
			mal += int(a.centro(0.0).distance_to(h.centro(0.0)) < a.campo)
		# a tiro de quien va derecho al destino
		var v := Geometry2D.get_closest_point_to_segment(h.centro(0.0), Mundo.SALIDA, Nivel.destino().centro(0.0))
		mal += int(v.distance_to(h.centro(0.0)) > 1400.0 or v.distance_to(h.centro(0.0)) < 400.0)
	_check(hay > 120 and hay < 210, "sale algo en %d de 330 vuelos" % hay)
	_check(mal == 0, "fuera del campo de las lunas y a la vista del camino (%d mal)" % mal)
	_check(cuales.size() == Hallazgo.LISTA.size(), "y de todas las clases")
	Nivel.n = 0
	Nivel.nueva_partida(501)
	var uno := Nivel.hallazgo
	Nivel.nueva_partida(501)
	_check((uno == null) == (Nivel.hallazgo == null) and (uno == null or uno.centro(9.0) == Nivel.hallazgo.centro(9.0)), "la misma semilla trae lo mismo")
	Reto.empezar()
	Nivel.nueva_partida()
	_check(Nivel.hallazgo == null, "en el reto del día no hay")
	Reto.acabar()
	Tutorial.empezar()
	Nivel.nueva_partida()
	_check(Nivel.hallazgo == null, "ni en las prácticas")
	Tutorial.acabar()
	Nivel.nueva_partida(5)
	for h in Hallazgo.LISTA.slice(1):
		Records.apuntar_hallazgo(h["clave"])
	var falta := 0
	var total := 0
	for i in 200:
		var h := Hallazgo.sortear(i, true)
		total += int(h != null)
		falta += int(h != null and h.clave == Hallazgo.LISTA[0]["clave"])
	_check(falta > total * 0.7, "la que falta sale más: %d de %d" % [falta, total])
	_limpiar()

func _banderas() -> void:
	print("-- banderas")
	Nivel.n = 0
	Nivel.nueva_partida(11)
	var l := Nivel.destino()
	var norte := (-l.centro(0.0)).angle()
	Ajustes.bandera = 2
	Ajustes.tela = 3
	Banderas.clavar(l, Vector2.from_angle(norte + 0.5) * l.radio)
	_check(Banderas.en(l).size() == 1 and absf(angle_difference(Banderas.en(l)[0][0], norte + 0.5)) < 0.001, "se queda donde se clavó")
	Nivel.nueva_partida(12)
	l = Nivel.destino()
	norte = (-l.centro(0.0)).angle()
	Records._c = null
	var b := Banderas.en(l)
	_check(b.size() == 1 and absf(angle_difference(b[0][0], norte + 0.5)) < 0.001 and b[0][1] == 2 and b[0][2] == 3, "y en otro vuelo sigue ahí, con su dibujo y su color")
	Banderas.clavar(l, Vector2.from_angle(norte + 0.5 + 30.0 / l.radio) * l.radio)
	_check(Banderas.en(l).size() == 1, "clavar otra al lado sustituye a la que había")
	for i in 20:
		Banderas.clavar(l, Vector2.from_angle(norte + i * 0.3) * l.radio)
	_check(Banderas.en(l).size() == Banderas.CABEN, "caben %d" % Banderas.CABEN)
	_check(Banderas.en(Nivel.astros[2]).is_empty(), "y cada mundo tiene las suyas")
	Ajustes.guardar()
	Ajustes.bandera = 0
	Ajustes.tela = 0
	Ajustes.cargar()
	_check(Ajustes.bandera == 2 and Ajustes.tela == 3, "la elegida se recuerda")
	_limpiar()

func _paseo() -> void:
	print("-- paseo")
	Ajustes.facil = false
	Ajustes.paseo = false
	var pasos := []
	for i in 3:
		Ajustes.otra_dificultad()
		pasos.append(Ajustes.dificultad())
	_check(pasos == ["FÁCIL", "PASEO", "NORMAL"], "la dificultad va pasando: %s" % [pasos])
	Ajustes.paseo = true
	Ajustes.aplicar()
	Nivel.elegido = Encargo.MUESTRA
	Nivel.n = 0
	Nivel.nueva_partida(5)
	_check(Nivel.encargo.tipo == Encargo.LIBRE and Nivel.clima == null, "sin misión ni mal tiempo")
	Nivel.elegido = Encargo.LIBRE
	var f := FisicaCohete.new()
	f.encargo = Nivel.encargo
	for i in 60 * 120:
		f.paso(DT, true, 0.0)
	_check(f.combustible == FisicaCohete.M_COMB_INI and f.fin == "", "dos minutos de motor no gastan nada")
	for v: float in [60.0, 400.0]:
		var c := _sobre(0, 300.0, -v, 40.0)
		c.angulo += 2.6
		_cae(c, 120.0)
		_check(c.fin == "aterrizado", "caer a %d m/s, casi de cabeza, acaba de pie (%s, %.0f s)" % [v, c.fin, c.t])
	Nivel.n = 1
	Nivel.nueva_partida(5)
	f = FisicaCohete.new()
	f.encargo = Nivel.encargo
	f.en_plataforma = false
	f.pos = Nivel.obstaculos[0].centro(0.0)
	f.paso(DT, false, 0.0)
	_check(f.fin == "", "los asteroides no la tocan")
	f = _sobre(9, 10.0, 0.0, 0.0)
	f.pos = Nivel.astros[2].centro(0.0) + Vector2(260, 0)
	_cae(f)
	_check(f.fin == "tragado", "un agujero negro sigue siendo un agujero negro")
	Viaje.empezar()
	_check(not FisicaCohete.paseo and is_finite(FisicaCohete.t_motor), "el viaje largo no se hace de paseo")
	Viaje.acabar()
	_check(FisicaCohete.paseo, "y al acabarlo vuelve")
	Reto.empezar()
	_check(not FisicaCohete.paseo, "ni el reto")
	Reto.acabar()
	Ajustes.paseo = false
	Ajustes.aplicar()
	_check(FisicaCohete.v_chocar == 35.0 and is_finite(FisicaCohete.t_motor), "al quitarlo, todo como antes")

func _secreto() -> void:
	print("-- el mundo secreto")
	Ajustes.abierto = false
	var mapa := Nivel.del_mapa()
	_check(Nivel.LISTA.size() == 12 and Nivel.visibles() == mapa and mapa.size() == 11, "doce mundos, y uno no se enseña")
	for i: int in mapa.slice(0, -1):
		Records.apuntar(Nivel.LISTA[i]["nombre"], 200, 2, 90.0)
	_check(not Progreso.final_abierto(), "si falta uno, tampoco")
	Records.apuntar("COSMOLIA", 200, 1, 90.0)
	_check(Progreso.final_abierto(), "a quien ya estuvo en él no se le cierra aunque el mapa crezca")
	_limpiar()
	for i: int in mapa:
		Records.apuntar(Nivel.LISTA[i]["nombre"], 200, 1, 90.0)
	_check(Progreso.final_abierto() and Progreso.abierto("destino", Nivel.SECRETO) and Nivel.visibles() == mapa + [Nivel.SECRETO], "con todos, aparece, y el último")
	var fuera := true
	for i in 400:
		fuera = fuera and Reto.de(20800 + i)["destino"] in mapa
	_check(fuera, "al reto del día no va")
	_limpiar()
	Ajustes.abierto = true
	_check(Progreso.final_abierto(), "TODO ABIERTO también lo enseña")
	Ajustes.abierto = false

func _mision(n: int) -> Node:
	Nivel.n = n
	var p: Node = load("res://scenes/mision.tscn").instantiate()
	root.add_child(p)
	await _pasan(3)
	return p

func _posar(p: Node) -> void:
	var f: FisicaCohete = p._cohete.fisica
	var l := Nivel.destino()
	var u := Vector2.from_angle(_lejos(l))
	f.en_plataforma = false
	f.pos = l.centro(f.t) + u * (l.radio + FisicaCohete.MITAD_NAVE + 4.0)
	f.vel = l.vel(f.t) - u * 4.0
	f.angulo = u.angle() + PI / 2.0
	for i in 900:
		await process_frame
		if p._estado == "fin":
			break

## Pasar cerca de algo en plena misión.
func _en_marcha() -> void:
	print("-- en marcha")
	Records.apuntar("LA LUNA", 100, 1, 100.0)
	var p: Node = null
	for i in 60:  # hasta que toque un vuelo con algo
		p = await _mision(0)
		if Nivel.hallazgo != null:
			break
		p.queue_free()
		await _pasan(1)
	var h := Nivel.hallazgo
	_check(h != null and p._mundo.hallazgo != null, "hay algo por el camino")
	var f: FisicaCohete = p._cohete.fisica
	f.en_plataforma = false
	f.pos = h.centro(f.t) + Vector2(0, 1500)
	f.vel = Vector2.ZERO
	await _pasan(4)
	_check(p._dichos.has("hallazgo") and p._mundo.hallazgo_px() != Vector3.ZERO, "al verlo, avisa")
	_check(not h.visto and Hallazgo.cuantos() == 0, "pero desde ahí no cuenta")
	f.pos = h.centro(f.t) + Vector2(0, 350)
	await _pasan(4)
	_check(h.visto and Records.hallazgo(h.clave) and p._hud._aviso.contains("en el cuaderno, 1 de 8"), "al pasar cerca, al cuaderno: %s" % p._hud._aviso.replace("\n", " / "))
	await _posar(p)
	_check(Banderas.en(Nivel.destino()).size() == 1, "al posarse queda la bandera")
	p.queue_free()
	await _pasan(2)
	p = await _mision(0)
	_check(p._mundo._dibujos[1]._viejas.size() == 1, "y en el vuelo siguiente se ve")
	p.queue_free()
	await _pasan(2)

func _de_paseo() -> void:
	print("-- un paseo entero")
	Ajustes.paseo = true
	Ajustes.aplicar()
	var antes := FileAccess.get_file_as_string(Records.fichero).split("[BANDERAS]")[0]
	var logros := Logros.cuantos()
	var p: Node = await _mision(4)
	_check(p._mundo._vuelo == null and p._cohete.fisica.encargo.tipo == Encargo.LIBRE, "sin fantasma ni misión")
	await _posar(p)
	await create_timer(3.0).timeout
	var c := root.gui_get_focus_owner()
	for i in 90:
		await process_frame
		c = root.gui_get_focus_owner()
	_check(c != null and (c as Button).text == "SEGUIR VOLANDO", "al posarse se ofrece seguir")
	_check(Records.de("ZEPHYRA").is_empty() and Logros.cuantos() == logros
		and FileAccess.get_file_as_string(Records.fichero).split("[BANDERAS]")[0] == antes, "sin récord, estrellas ni logros")
	(c as Button).pressed.emit()
	await _pasan(3)
	_check(p._estado == "juego" and p._cohete.fisica.fin == "" and p._cohete.fisica.en_plataforma, "y se sigue desde ahí")
	p.queue_free()
	await _pasan(2)
	Ajustes.paseo = false
	Ajustes.aplicar()

func _final() -> void:
	print("-- el final")
	_limpiar()
	for i: int in Nivel.del_mapa().slice(0, -1):
		Records.apuntar(Nivel.LISTA[i]["nombre"], 200, 2, 90.0)
	var p: Node = await _mision(Nivel.del_mapa()[-1])
	await _posar(p)
	await create_timer(3.2).timeout
	var dicho := false
	for l: Label in p._overlay.find_children("*", "Label", true, false):
		dicho = dicho or l.text.replace("\n", " ") == "HA APARECIDO UN MUNDO QUE NO ESTABA EN EL MAPA"
	_check(dicho, "al pisar el último que falta se anuncia")
	_check(p._overlay.find_children("*", "Button", true, false).any(func(b: Button) -> bool: return b.text == "SIGUIENTE: COSMOLIA"), "y se puede ir")
	p.queue_free()
	await _pasan(2)
	p = await _mision(Nivel.SECRETO)
	await _posar(p)
	await create_timer(3.0).timeout
	_check(is_instance_valid(p._despedida) and p._overlay == null, "al posarse sale la despedida, antes del resultado")
	var d: Node = p._despedida
	await create_timer(4.0).timeout
	_check(d._sonados > 0 and d._sonados < 12, "los mundos van saliendo (%d)" % d._sonados)
	await _tecla(KEY_SPACE)
	_check(d._seguir != null and d._t >= d.TODO, "una tecla lo adelanta")
	await _tecla(KEY_ENTER)
	await _pasan(3)
	_check(not is_instance_valid(p._despedida) and p._overlay != null and Records.estrellas("COSMOLIA") > 0, "y otra lleva al resultado, con sus estrellas")
	p.queue_free()
	await _pasan(2)
	p = await _mision(Nivel.SECRETO)
	await _posar(p)
	await create_timer(3.0).timeout
	p._notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
	await _pasan(3)
	_check(not is_instance_valid(p._despedida) and p._overlay != null, "Atrás también la pasa")
	p.queue_free()
	await _pasan(2)
	_limpiar()

func _menu() -> void:
	print("-- menú")
	for i in 3:
		Records.apuntar_llegada()  # el menú se descubre poco a poco: eso va en test_extras.gd
	Nivel.n = Nivel.SECRETO  # como si se quitara TODO ABIERTO estando en él
	var m: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	await _pasan(4)
	_check(Nivel.n != Nivel.SECRETO, "sin haberlo ganado, el secreto no se queda elegido")
	var textos := []
	var iconos := []
	for b: Button in m._ui.find_children("*", "Button", true, false):
		if b.text == "":
			iconos.append(b)
		else:
			textos.append(b.text)
	_check(textos.slice(0, 5) == ["JUGAR", "VIAJE LARGO", "RETO DEL DÍA", "DOS NAVES", "HANGAR"], "cinco opciones: %s" % [textos])
	_check(iconos.size() == 5 + int(Progreso.se_ve("LOGROS")), "y %d iconos" % iconos.size())
	await _tecla(KEY_UP)
	var c := root.gui_get_focus_owner()
	_check(c in iconos or (c as Button).text == Idioma.nombre(), "con las flechas se llega a ellos (%s)" % c)
	for i in iconos.size() - 1:
		var b: Button = m._ui.find_children("*", "Button", true, false).filter(func(x: Button) -> bool: return x.text == "")[i]
		var nombre := b.accessibility_name
		if nombre == "CONTEMPLAR":
			continue  # es otra escena
		b.grab_focus()
		_check(m._rotulo.text == nombre, "bajo los iconos, un solo nombre: %s" % nombre)
		await _tecla(KEY_ENTER)
		var rotulos: Array = m._encima.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
		_check(nombre in rotulos, "el icono de %s abre lo suyo" % nombre)
		await _tecla(KEY_ESCAPE)
		c = root.gui_get_focus_owner()
		_check(c != null and c.accessibility_name == nombre, "y al cerrar se vuelve a él")
	m.queue_free()
	await _pasan(2)

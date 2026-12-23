extends SceneTree
## El planeta de salida de cada destino, la hora y la estación, lo que queda en
## los mundos, quien viaja a bordo, el álbum, la noche y la accesibilidad.
## Uso: godot --headless --fixed-fps 60 --path . --script tests/test_paisajes.gd

var _fallos := 0

func _initialize() -> void:
	Ajustes.fichero = "user://ajustes_prueba_paisajes.cfg"
	Records.fichero = "user://records_prueba_paisajes.cfg"
	Diario.fichero = "user://diario_prueba.dat"
	Fantasma.carpeta = "user://fantasmas_prueba_paisajes"
	Album.carpeta = "user://album_prueba_paisajes"
	Foto.carpeta = "user://fotos_prueba_paisajes"
	_todo()

func _limpiar() -> void:
	for f: String in [Ajustes.fichero, Records.fichero]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	for c: String in [Fantasma.carpeta, Album.carpeta, Foto.carpeta]:
		if DirAccess.dir_exists_absolute(c):
			for f in DirAccess.get_files_at(c):
				DirAccess.remove_absolute("%s/%s" % [c, f])
	Records._c = null
	Album._vistas = {}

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
	Ajustes.guardar()
	Idioma.aplicar()
	_paisajes()
	_momento()
	_recuerdos()
	_pasajeros()
	_album()
	await _en_vuelo()
	await _de_noche()
	await _en_el_menu()
	await _accesible()
	_limpiar()
	print("--- %s ---" % ("SIN FALLOS" if _fallos == 0 else "%d FALLOS" % _fallos))
	quit(1 if _fallos > 0 else 0)

func _paisajes() -> void:
	print("-- planetas de salida")
	_check(Paisaje.LISTA.size() == Nivel.LISTA.size(), "uno por destino")
	var nombres := {}
	var dibujos := {}
	var estan := true
	for p in Paisaje.LISTA:
		nombres[p["nombre"]] = true
		dibujos[p["tex"]] = true
		if p["tex"] != "flora":
			for capa: String in ["lejos", "cerca", "alta"]:
				estan = estan and ResourceLoader.exists("res://assets/tex/%s_%s.png" % [p["tex"], capa])
	_check(nombres.size() == Paisaje.LISTA.size() and dibujos.size() == Paisaje.LISTA.size(), "cada uno con su nombre y su paisaje")
	_check(estan, "y sus dibujos están")
	for d in Nivel.LISTA:
		_check(not nombres.has(d["nombre"]), "%s no se confunde con un planeta de salida" % d["nombre"])
	var iguales := true
	for i in Nivel.LISTA.size():
		Nivel.n = i
		Nivel.nueva_partida(3)
		var t := Nivel.astros[0]
		iguales = iguales and t.nombre == Paisaje.LISTA[i]["nombre"] and t.radio == FisicaCohete.R_JUEGO_T and t.g == FisicaCohete.G0
	_check(iguales, "todos pesan y miden lo mismo: solo cambia el dibujo")
	Nivel.n = 3
	_check(Paisaje.texto("VOLVER A LA TIERRA", "VOLVER A %s") == "VOLVER A IGNAR", "los textos dicen de cuál se ha salido")
	Viaje.empezar()
	_check(Paisaje.en_la_tierra(), "el viaje largo sale de la Tierra")
	Viaje.acabar()
	Nivel.n = 0
	_check(Paisaje.texto("VOLVER A LA TIERRA", "VOLVER A %s") == "VOLVER A LA TIERRA", "y a la Luna se va desde la Tierra")

func _momento() -> void:
	print("-- hora y estación")
	_check(Momento.estacion_de(1, 10) == Momento.INVIERNO and Momento.estacion_de(5, 1) == Momento.PRIMAVERA
		and Momento.estacion_de(8, 1) == Momento.VERANO and Momento.estacion_de(10, 30) == Momento.OTONO
		and Momento.estacion_de(12, 22) == Momento.INVIERNO, "la estación sale de la fecha")
	_check(Momento.estacion_de(1, 10, true) == Momento.VERANO and Momento.estacion_de(10, 30, true) == Momento.PRIMAVERA, "y en el hemisferio sur, al revés")
	var va := []
	for h: float in [3.0, 7.0, 13.0, 21.6, 23.5]:
		Momento.fijo = {"hora": h, "estacion": Momento.VERANO}
		va.append([Momento.dia(), Momento.alba()])
	_check(va[0][0] == 0.0 and va[2][0] == 1.0 and va[4][0] == 0.0, "de noche es de noche y a mediodía, de día")
	_check(va[1][1] > 0.8 and va[3][1] > 0.8 and va[2][1] == 0.0, "y al salir y ponerse el sol, amanece y atardece")
	Momento.fijo = {}

func _recuerdos() -> void:
	print("-- lo que queda en los mundos")
	Nivel.n = 1
	Nivel.nueva_partida(9)
	var l := Nivel.destino()
	var u := (-l.centro(0.0)).normalized().rotated(0.3)
	Recuerdos.dejar(l, u * l.radio, Recuerdos.CRATER, 14.0)
	Recuerdos.dejar(l, u.rotated(0.4) * l.radio, Recuerdos.CARGA, 1.0)
	Nivel.nueva_partida(77)  # otro sorteo: la luna está en otro sitio
	l = Nivel.destino()
	var hay := Recuerdos.en(l)
	var norte := (-l.centro(0.0)).angle()
	_check(hay.size() == 2 and absf(angle_difference(norte + 0.3, hay[0][0])) < 0.001 and hay[0][2] == 14.0, "siguen en su sitio en otro vuelo")
	Recuerdos.dejar(l, Vector2.from_angle(norte + 0.3 + 10.0 / l.radio) * l.radio, Recuerdos.CRATER, 9.0)
	_check(Recuerdos.en(l).size() == 2, "un cráter encima de otro lo sustituye")
	for i in 20:
		Recuerdos.dejar(l, Vector2.from_angle(norte + i * TAU / 20.0) * l.radio, Recuerdos.CRATER, 9.0)
	hay = Recuerdos.en(l)
	_check(hay.filter(func(r: Array) -> bool: return r[1] == Recuerdos.CRATER).size() <= Recuerdos.CABEN
		and hay.any(func(r: Array) -> bool: return r[1] == Recuerdos.CARGA), "caben %d de cada clase, y unos no echan a los otros" % Recuerdos.CABEN)

func _pasajeros() -> void:
	print("-- a bordo")
	_check(not Pasajero.alguno() and Pasajero.siguiente(0) == 0, "al principio no hay nadie")
	var bien := true
	for i in range(1, Pasajero.LISTA.size()):
		var de: String = Pasajero.LISTA[i]["de"]
		bien = bien and Hallazgo.LISTA.any(func(h: Dictionary) -> bool: return h["clave"] == de) and Pasajero.de(de) == i
	_check(bien and Pasajero.de("faro") == 0, "cada uno viene con un hallazgo que existe")
	Records.apuntar_hallazgo("tetera")
	_check(Pasajero.hay(2) and not Pasajero.hay(1) and Pasajero.siguiente(0) == 2 and Pasajero.siguiente(2) == 0, "se eligen solo los que se han encontrado")

func _album() -> void:
	print("-- álbum")
	_check(Album.cuantas() == 0 and Album.leer(2) == null, "empieza vacío")
	var img := Image.create(64, 64, false, Image.FORMAT_RGB8)
	img.fill(Color.ORANGE)
	_check(Album.guardar(img, 2) and Album.hay(2) and Album.cuantas() == 1 and Album.leer(2).get_width() == 64, "una foto se guarda y se lee")
	img.fill(Color.BLUE)
	Album.guardar(img, 2)
	_check(Album.cuantas() == 1 and Album.leer(2).get_image().get_pixel(9, 9).b > 0.8, "la siguiente del mismo mundo la sustituye")
	_check(not Album.guardar(null, 3) and not Album.hay(3), "y si no ha salido, no se guarda nada")

func _mision(destino: int, encargo := Encargo.LIBRE) -> Node:
	Nivel.n = destino
	Nivel.elegido = encargo
	var p: Node = load("res://scenes/mision.tscn").instantiate()
	root.add_child(p)
	return p

func _acercar(p: Node, alto: float, cae: float) -> void:
	var f: FisicaCohete = p._cohete.fisica
	var c := Nivel.destino().centro(f.t)
	f.en_plataforma = false
	f.pos = c - c.normalized() * (Nivel.destino().radio + FisicaCohete.MITAD_NAVE + alto)
	f.angulo = f.desde().angle() + PI / 2.0
	f.vel = Nivel.destino().vel(f.t) - f.desde().normalized() * cae

func _cierra(p: Node) -> void:
	p.queue_free()
	await _pasan(2)

func _hasta_el_fin(p: Node) -> void:
	for i in 1200:
		if p._estado == "fin":
			return
		await process_frame

func _en_vuelo() -> void:
	print("-- en vuelo")
	_limpiar()
	var p := _mision(4, Encargo.CARGA)
	await _pasan(2)
	_check(p._hud._aviso.begins_with("AERIS  →  ZEPHYRA"), "al empezar dice de dónde a dónde (%s)" % p._hud._aviso.get_slice("\n", 0))
	_check(p._mundo._tierra.cual == 4, "y el paisaje es el suyo")
	_acercar(p, 6.0, 3.0)
	await _hasta_el_fin(p)
	var l := Nivel.destino()
	var hay := Records.recuerdos(l.nombre)
	_check(p._cohete.fisica.encargo.estado == Encargo.CUMPLIDO and hay.size() == 1 and hay[0][1] == Recuerdos.CARGA, "la carga entregada se queda allí")
	_check(p._mundo._dibujos[1]._quedan.size() == 1, "y se ve en el momento")
	await _pasan(60)
	_check(Pasajero.abajo, "quien va a bordo baja a mirar")
	p._volver()
	p._cohete.fisica.en_plataforma = false
	p._cohete.fisica.pos += p._cohete.fisica.desde().normalized() * 90.0
	await _pasan(3)
	_check(not Pasajero.abajo, "y al despegar ya está dentro")
	_check(p._hud._aviso.begins_with("VUELTA A AERIS"), "la vuelta es a su planeta")
	await _cierra(p)
	p = _mision(4)
	_acercar(p, 60.0, 80.0)
	await _hasta_el_fin(p)
	hay = Records.recuerdos(l.nombre)
	_check(p._cohete.fisica.fin == "chocado" and hay.size() == 2 and hay[1][1] == Recuerdos.CRATER and hay[1][2] > 8.0, "donde se choca queda un cráter")
	await _cierra(p)
	p = _mision(4)
	_check(p._mundo._dibujos[1]._quedan.size() == 2, "y en el vuelo siguiente sigue todo")
	Nivel.hallazgo = Hallazgo.sortear(3, true)
	Nivel.hallazgo.clave = "puerta"
	var f: FisicaCohete = p._cohete.fisica
	f.en_plataforma = false
	f.pos = Nivel.hallazgo.centro(f.t) + Vector2(60, 0)
	f.h = f.pos.length() - FisicaCohete.R_JUEGO_T
	await _pasan(4)
	_check(Ajustes.pasajero == 1 and p._hud._aviso.contains("UN GATO"), "al encontrar la puerta se cuela un gato")
	await _cierra(p)
	Tutorial.empezar()
	p = _mision(0)
	_acercar(p, 60.0, 90.0)
	await _hasta_el_fin(p)
	_check(p._cohete.fisica.fin == "chocado" and Records.recuerdos("LUNA").is_empty(), "en las prácticas no queda nada")
	await _cierra(p)
	Tutorial.acabar()
	# la música, en medio del vacío y junto a un mundo
	var so: Node = root.get_node("Sonido")
	p = _mision(4)
	_check(so._quiere_voz == 4, "cada mundo toca con su instrumento")
	f = p._cohete.fisica
	f.en_plataforma = false
	f.pos = Vector2(0, -(FisicaCohete.R_JUEGO_T + 9000.0))
	f.h = 9000.0
	p._sonar(f)
	var vacio: Dictionary = so._mezcla.duplicate()
	_acercar(p, 700.0, 0.0)
	f.h = 9000.0
	p._sonar(f)
	_check(vacio["base"] < 0.2 and vacio["tierra"] == 0.0 and so._mezcla["base"] > 0.9 and so._mezcla["tierra"] > 0.8, "en el vacío casi calla y al acercarse vuelve")
	await _cierra(p)

func _de_noche() -> void:
	print("-- de noche")
	Ajustes.abierto = false
	Ajustes.noche = true
	Nivel.n = 2
	_check(not Progreso.noche_abierta() and not Nivel.de_noche(), "hasta el final no hay noche")
	Records.apuntar(Nivel.LISTA[Nivel.SECRETO]["nombre"], 100, 1, 50.0)
	_check(Progreso.noche_abierta() and Nivel.de_noche(), "después, sí")
	Viaje.empezar()
	_check(not Nivel.de_noche(), "pero no en el viaje largo")
	Viaje.acabar()
	var p := _mision(2)
	await _pasan(2)
	_check(p._mundo._noche != null and p._hud._aviso.contains("Es de noche"), "el mundo se apaga y se avisa")
	_acercar(p, 6.0, 3.0)
	await _pasan(2)
	var m: ShaderMaterial = p._mundo._noche.material
	var luces: PackedVector3Array = m.get_shader_parameter("luces")
	_check(m.get_shader_parameter("fuerza") > 0.99 and Array(luces).any(func(v: Vector3) -> bool: return v.z > 0.0), "junto al suelo solo se ve lo que tiene luz")
	await _hasta_el_fin(p)
	_check(Records.noche(Nivel.LISTA[2]["nombre"]) and not Records.noche(Nivel.LISTA[3]["nombre"]), "y queda apuntado que se ha pisado a oscuras")
	await _cierra(p)
	Ajustes.noche = false
	p = _mision(2)
	_check(p._mundo._noche == null, "de día no hay nada tapado")
	await _cierra(p)

func _foco() -> String:
	var c := root.gui_get_focus_owner() as Button
	return "" if c == null else (c.text if c.text != "" else c.accessibility_name)

func _boton(m: Node, empieza: String) -> Button:
	for b: Button in m.find_children("*", "Button", true, false):
		if (b.text if b.text != "" else b.accessibility_name).begins_with(empieza) and b.is_visible_in_tree():
			return b
	return null

func _en_el_menu() -> void:
	print("-- en el menú")
	Ajustes.aprendido = true
	Ajustes.abierto = true
	Ajustes.pasajero = 0
	Nivel.n = 0
	Album.guardar(Image.create(32, 32, false, Image.FORMAT_RGB8), 1)
	var m: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	await _pasan(3)
	m._al_menu("JUGAR", m._abrir_destinos)
	await _pasan(2)
	_check(m._mundo._tierra.cual == 0, "con la Luna elegida, se está en la Tierra")
	var discos: Array = m._encima.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.tooltip_text == Nivel.nombre(5))
	(discos[0] as Button).grab_focus()
	await _pasan(4)
	_check(Nivel.n == 5 and m._mundo._tierra.cual == 5, "al elegir otro destino cambia el planeta")
	var noche: Button = m._encima.get_node("noche")
	noche.pressed.emit()
	await _pasan(3)
	_check(Ajustes.noche and root.gui_get_focus_owner() == m._encima.get_node("noche"), "la noche se pone en la esquina, y ahí se queda el foco")
	Ajustes.noche = false
	m._cerrar()
	m._al_menu("CUADERNO", m._abrir_cuaderno)
	await _pasan(2)
	_boton(m, "ÁLBUM").pressed.emit()
	await _pasan(3)
	var fotos: Array = m._encima.find_children("*", "Button", true, false).filter(func(b: Button) -> bool: return b.tooltip_text == Nivel.nombre(3) or b.tooltip_text == Nivel.nombre(1))
	(fotos[1] as Button).pressed.emit()
	await _pasan(3)
	_check(_boton(m, "GUARDAR IMAGEN") == null, "un mundo sin foto no se abre")
	(fotos[0] as Button).pressed.emit()
	await _pasan(3)
	_check(_foco() == "GUARDAR IMAGEN", "del cuaderno al álbum, y de ahí a una foto")
	_boton(m, "GUARDAR IMAGEN").pressed.emit()
	_check(DirAccess.get_files_at(Foto.carpeta).size() == 1, "que se puede guardar fuera")
	m._volver()
	await _pasan(3)
	m._volver()
	await _pasan(3)
	_check(_foco().begins_with("ÁLBUM"), "y se vuelve paso a paso (%s)" % _foco())
	m._volver()
	await _pasan(3)
	_check(not m._pantalla.is_valid(), "hasta el menú")
	m._al_menu("HANGAR", m._abrir_hangar)
	await _pasan(2)
	var quien := _boton(m, "A BORDO")
	_check(quien != null and quien.accessibility_name == "A BORDO: NADIE", "en el hangar se elige quién va")
	quien.pressed.emit()
	_check(quien.accessibility_name == "A BORDO: UN GATO", "de los que se han encontrado")
	m._cerrar()
	m._al_menu("AJUSTES", m._abrir_ajustes)
	await _pasan(2)
	_boton(m, "ACCESIBILIDAD").pressed.emit()
	await _pasan(3)
	_boton(m, "TEXTO GRANDE").pressed.emit()
	await _pasan(3)
	_check(Ajustes.grande and _foco() == "TEXTO GRANDE: SÍ", "el texto grande se ve en la misma pantalla")
	_boton(m, "COLORES PARA").pressed.emit()
	await _pasan(3)
	_boton(m, "MENOS DESTELLOS").pressed.emit()
	m._volver()
	await _pasan(3)
	_check(_foco() == "ACCESIBILIDAD", "y se vuelve a AJUSTES")
	m.queue_free()
	await _pasan(2)

func _accesible() -> void:
	print("-- accesibilidad")
	Ajustes.grande = false
	Ajustes.calma = false
	Ajustes.daltonismo = false
	Ajustes.cargar()
	_check(Ajustes.grande and Ajustes.calma and Ajustes.daltonismo, "queda guardada")
	var vp := Vector2(1280, 720)
	_check(is_equal_approx(UiEstilo.escala(vp), 1.33 * UiEstilo.escala(vp, false)), "los textos crecen un tercio")
	var p := _mision(0)
	p._mundo._destello.color.a = 0.0
	p._mundo._golpe = 0.0
	p._mundo.temblar(1.0)
	p._mundo.destellar(1.0)
	_check(p._mundo._golpe == 0.0 and p._mundo._destello.color.a == 0.0, "sin fogonazos ni temblores")
	await _cierra(p)
	# el peligro tiene que separarse de los datos también en luminancia o en azul
	var peor := 9.0
	for i in Nivel.LISTA.size():
		UiEstilo.tema(Estilos.gama(i))
		var a := UiEstilo.PELIGRO
		var b := UiEstilo.DATO
		peor = minf(peor, absf(a.b - b.b) + absf(a.get_luminance() - b.get_luminance()))
	_check(peor > 0.25, "el peligro se separa de los datos en los once mundos sin contar con rojo y verde (%.2f)" % peor)
	Ajustes.grande = false
	Ajustes.calma = false
	Ajustes.daltonismo = false
	Ajustes.aplicar()

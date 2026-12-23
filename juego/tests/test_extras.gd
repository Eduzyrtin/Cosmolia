extends SceneTree
## Postales, diario, fluidez, historias, el menú que se va descubriendo, el
## planeta propio, los gestos de quien va a bordo y el modo contemplar.
## Uso: godot --headless --fixed-fps 60 --path . --script tests/test_extras.gd

class Graba extends "res://tests/piloto.gd":
	var vuelo := Fantasma.new()
	func _dar() -> void:
		super()
		vuelo.apuntar(f)

const DT := 1.0 / 60.0
var _fallos := 0

func _initialize() -> void:
	Ajustes.fichero = "user://ajustes_prueba_extras.cfg"
	Records.fichero = "user://records_prueba_extras.cfg"
	Fantasma.carpeta = "user://fantasmas_prueba_extras"
	Album.carpeta = "user://album_prueba_extras"
	Diario.fichero = "user://diario_prueba_extras.dat"
	Postal.fichero = "user://postales_prueba_extras.cfg"
	Fluidez.fichero = "user://fluidez_prueba_extras.cfg"
	_todo()

func _limpiar() -> void:
	for f: String in [Ajustes.fichero, Records.fichero, Diario.fichero, Postal.fichero, Fluidez.fichero]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	if DirAccess.dir_exists_absolute(Fantasma.carpeta):
		for f in DirAccess.get_files_at(Fantasma.carpeta):
			DirAccess.remove_absolute("%s/%s" % [Fantasma.carpeta, f])
	Records._c = null
	Diario.borrar()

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
	_postales()
	await _contra_una_postal()
	await _diario()
	_fluidez()
	_historias()
	await _se_descubre()
	await _planeta()
	_gestos()
	await _contemplar()
	_limpiar()
	print("--- %s ---" % ("SIN FALLOS" if _fallos == 0 else "%d FALLOS" % _fallos))
	quit(1 if _fallos > 0 else 0)

func _volado(d: int, semilla: int) -> Graba:
	Nivel.n = d
	Nivel.elegido = Encargo.LIBRE
	Nivel.nueva_partida(semilla)
	var f := FisicaCohete.new()
	f.encargo = Nivel.encargo
	var p := Graba.new(f)
	p.vuelo.semilla = Nivel.semilla
	p.vuelo.nave = 2
	p.posarse(Nivel.destino())
	f.puntos = 777
	return p

func _postales() -> void:
	print("-- postales")
	var largos := []
	var peor := 0.0
	var al_final := 0.0
	var gira := 0.0
	var mal := []
	for d in Nivel.LISTA.size():
		var p := _volado(d, -7000000000000000000 + d if d % 2 == 0 else 300 + d)
		var texto := Postal.escribir(p.vuelo, p.f)
		largos.append(texto.length())
		var r := Postal.leer(texto)
		if r.is_empty() or r["destino"] != d or r["puntos"] != 777 or absf(r["segundos"] - p.f.t) > 0.01 or r["nave"] != 2 \
				or (r["fantasma"] as Fantasma).semilla != p.vuelo.semilla or r["fantasma"].datos.size() != p.vuelo.datos.size():
			mal.append([Nivel.LISTA[d]["nombre"], r.get("destino"), r.get("puntos"), r.get("segundos"), p.f.t, r.get("nave"), p.vuelo.datos.size(), r["fantasma"].datos.size() if r else 0])
			continue
		for i in int(p.f.t * 10.0):
			var a := p.vuelo.en(i * 0.1)
			var b: Vector4 = r["fantasma"].en(i * 0.1)
			var e := Vector2(a.x - b.x, a.y - b.y).length()
			peor = maxf(peor, e)
			gira = maxf(gira, absf(a.z - b.z))
			if i > p.f.t * 10.0 - 70.0:
				al_final = maxf(al_final, e)
	_check(mal.is_empty(), "un vuelo a cada mundo va y vuelve en una postal %s" % [mal if not mal.is_empty() else ""])
	_check(largos.max() < 600, "y caben en un mensaje: de %d a %d letras" % [largos.min(), largos.max()])
	_check(peor < 6.0 and al_final < 3.0 and gira < 0.6, "el fantasma va por el mismo sitio: se aparta %.1f m como mucho, %.1f al llegar, y %.2f rad" % [peor, al_final, gira])
	var p := _volado(1, 55)
	var bueno := Postal.escribir(p.vuelo, p.f)
	var entero := Postal.mensaje(p.vuelo, p.f)
	_check(not Postal.leer(entero).is_empty() and entero.contains("KELVAR-9"), "se lee del mensaje entero: %s" % entero.get_slice("\n", 0))
	_check(not Postal.leer("mira esto\n\n" + entero + "\n\nqué te parece").is_empty() and not Postal.leer("> " + bueno + "\nhola").is_empty(), "aunque lleve algo escrito alrededor")
	var partido := ""
	for i in range(0, bueno.length(), 60):
		partido += bueno.substr(i, 60) + "\n"
	_check(not Postal.leer(partido).is_empty(), "o venga partido en líneas")
	_check(not entero.to_lower().contains("edu") and Postal.leer(bueno).keys().size() == 9, "no lleva nada de quien la manda")
	# lo que llega de fuera no es de fiar
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 3
	var pasan := 0
	for i in 400:
		var b := bueno
		var donde := rnd.randi_range(Postal.MARCA.length(), bueno.length() - 1)
		b[donde] = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"[rnd.randi() % 64]
		if b != bueno and not Postal.leer(b).is_empty():
			pasan += 1
	_check(pasan <= 4, "con una letra cambiada no vale (%d de 400 se cuelan)" % pasan)
	var basura := 0
	for i in 200:
		var b := PackedByteArray()
		for k in rnd.randi_range(0, 400):
			b.append(rnd.randi() % 256)
		basura += int(not Postal.leer(Postal.MARCA + Marshalls.raw_to_base64(b)).is_empty())
	_check(basura == 0 and Postal.leer("").is_empty() and Postal.leer("COSMOLIA:").is_empty() and Postal.leer(bueno.left(120)).is_empty(), "ni la basura, ni una a medias")
	for i in 7:
		var q := _volado(i % 3, 90 + i)
		Postal.recibir(Postal.leer(Postal.escribir(q.vuelo, q.f)))
	var lista := Postal.recibidas()
	_check(lista.size() == Postal.GUARDA and lista[0]["destino"] == 0, "se guardan las %d últimas" % lista.size())
	Postal.recibir(lista[3])
	_check(Postal.recibidas().size() == Postal.GUARDA and Postal.recibidas()[0]["texto"] == lista[3]["texto"], "la repetida sube la primera, sin duplicarse")

## En la misión: el mismo sitio, su fantasma y quién llega antes.
func _contra_una_postal() -> void:
	print("-- contra una postal")
	var p := _volado(7, 4242)
	var donde := Nivel.destino().centro(0.0)
	var postal := Postal.leer(Postal.escribir(p.vuelo, p.f))
	Nivel.n = 1
	Ajustes.facil = true
	Ajustes.aplicar()
	Postal.empezar(postal)
	_check(not Progreso.abierto("destino", 7), "el destino está cerrado para quien la recibe")
	var m: Node = load("res://scenes/mision.tscn").instantiate()
	root.add_child(m)
	await _pasan(3)
	_check(Nivel.n == 7 and Nivel.semilla == 4242 and Nivel.destino().centro(0.0).is_equal_approx(donde), "se vuela en el mismo sitio")
	_check(m._mundo._vuelo == postal["fantasma"] and not FisicaCohete.facil, "con su fantasma al lado y en su dificultad")
	var f: FisicaCohete = m._cohete.fisica
	for k: int in [0, 1]:
		f.fin = "aterrizado"
		f.nota = 2
		f.t = p.f.t + (-3.0 if k == 0 else 4.0)
		m._estado = "fin"
		m._fin()
		await _pasan(1)
		var textos := PackedStringArray()
		for l: Label in m._overlay.find_children("*", "Label", true, false):
			textos.append(l.text.replace("\n", " "))
		_check(" ".join(textos).contains("HAS LLEGADO ANTES, POR 3,0" if k == 0 else "LLEGÓ ANTES LA POSTAL, POR 4,0"), "dice quién llegó antes: %s" % textos[1])
		m._cerrar_overlay()
	_check(Records.de("LYSSARA").is_empty() and Progreso.estrellas() == 0, "sin contar para un destino que no se ha abierto")
	m.queue_free()
	await _pasan(2)
	Postal.acabar()
	_check(Nivel.n == 1 and Ajustes.facil and Postal.actual.is_empty(), "y al volver, todo como estaba")
	Ajustes.facil = false
	Ajustes.aplicar()

func _diario() -> void:
	print("-- diario")
	Diario.borrar()
	var p := _volado(0, 12)
	Diario.apuntar(Diario.de(p.f, "", 1))
	p = _volado(0, 13)
	p.f.fin = "chocado"
	p.f.motivo_fin = "la nave ha volcado"
	Diario.apuntar(Diario.de(p.f, "", 1))
	Diario._leido = ""  # como al abrir otra vez el juego
	var c := Diario.cuenta()
	_check(Diario.vuelos().size() == 2 and c["aterrizado"] == 1 and c["chocado"] == 1, "cada vuelo se queda apuntado")
	var informe := Diario.informe()
	_check(informe.contains("LA LUNA: 2 vuelos, llega 1, choca 1") and informe.contains("la nave ha volcado") and informe.contains("al intento 1"), "el informe dice qué pasó")
	_check(not informe.contains(OS.get_user_data_dir()) and not informe.contains(OS.get_unique_id()), "y nada de quién es el aparato")
	# dejarlo a medias también cuenta
	Nivel.n = 2
	for t: float in [1.0, 20.0]:
		var m: Node = load("res://scenes/mision.tscn").instantiate()
		root.add_child(m)
		await _pasan(2)
		m._cohete.fisica.t = t
		m.queue_free()
		await _pasan(2)
	_check(Diario.cuenta()["dejado"] == 1 and Diario.en(2).size() == 1, "irse a los 20 s se apunta; al segundo de salir, no")
	for i in 230:
		Diario.apuntar({"mundo": 1, "modo": "", "fin": "chocado", "t": 9.0})
	_check(Diario.vuelos().size() == Diario.TOPE, "y no crece sin parar")
	Diario.borrar()

func _tanda(dt: float, veces := 1) -> void:
	for i in Fluidez.TANDA * veces:
		Fluidez.contar(dt, 1.0 / 60.0)

func _fluidez() -> void:
	print("-- fluidez")
	Fluidez.fija = -1
	Fluidez.olvidar()
	_tanda(1.0 / 60.0, 6)
	_check(Fluidez.nivel == 0, "si va bien, no toca nada")
	_tanda(0.030)
	_tanda(1.0 / 60.0)
	_tanda(0.030)
	_check(Fluidez.nivel == 0, "ni por un mal rato suelto")
	for i in Fluidez.TANDA * 4:
		Fluidez.contar(0.9 if i % 40 == 0 else 1.0 / 60.0, 1.0 / 60.0)
	_check(Fluidez.nivel == 0, "ni por unos tirones")
	Fluidez.olvidar()
	_tanda(0.030, 2)
	_check(Fluidez.nivel == 1 and not Fluidez.grano() and Fluidez.estrellas() < 1.0, "si va mal, quita adornos")
	_tanda(1.0 / 60.0, 5)
	_check(Fluidez.nivel == 1, "y se queda en cuanto va bien")
	Fluidez._leido = false
	_check(Fluidez.escalon() == 1, "se acuerda la próxima vez del mismo día")
	var c := ConfigFile.new()
	c.load(Fluidez.fichero)
	c.set_value("fluidez", "dia", "2020-01-01")
	c.save(Fluidez.fichero)
	Fluidez._leido = false
	_check(Fluidez.escalon() == 0, "y otro día vuelve a probar con más")
	Fluidez.olvidar()
	_tanda(0.033, 12)
	_check(Fluidez.nivel == 0 and Fluidez._dejado, "si quitarlos no sirve de nada, los devuelve y no insiste")
	Fluidez._leido = false
	Fluidez.escalon()
	_check(Fluidez._dejado, "tampoco al abrirlo mañana")
	Fluidez.olvidar()
	# lo que se quita se nota en el dibujo, y sin rehacerlo
	Fluidez.fija = 3
	Nivel.n = 0
	Nivel.nueva_partida(3)
	var m := Mundo.new()
	root.add_child(m)
	m.actualizar(Mundo.SALIDA, Vector2.ZERO, 0.0)
	var van := m._lejano._campos[0].multimesh.visible_instance_count
	_check(van > 0 and van < CieloLejano.N_CAMPO / 4 and m._motas.multimesh.visible_instance_count < 60, "con lo mínimo quedan %d estrellas de %d" % [van, CieloLejano.N_CAMPO])
	m.free()
	Fluidez.fija = 0

func _historias() -> void:
	print("-- historias")
	var vistas := {}
	var largas := 0
	for i in Historias.LISTA.size():
		for x: String in Historias.LISTA[i]:
			vistas[x] = true
			largas = maxi(largas, x.length())
	_check(Historias.LISTA.size() == Nivel.LISTA.size() and vistas.size() == 36 and largas < 62, "tres frases por mundo, distintas y cortas")
	_limpiar()
	_check(Historias.todas() == 0, "al principio no hay ninguna")
	Records.apuntar("KORVOTH", 500, 2, 80.0)
	_check(Historias.cuantas(3) == 2 and Historias.todas() == 2, "se gana una por estrella")

## Un jugador nuevo no lo ve todo de golpe; el que ya jugaba, sí.
func _se_descubre() -> void:
	print("-- el menú se descubre")
	_limpiar()
	Nivel.n = 0
	var pasos := []
	for i in 5:
		var m: Node = load("res://scenes/menu.tscn").instantiate()
		root.add_child(m)
		await _pasan(3)
		var hay := []
		for b: Button in m._ui.find_children("*", "Button", true, false):
			hay.append(b.text if b.text != "" else b.accessibility_name)
		pasos.append(hay)
		m.queue_free()
		await _pasan(2)
		Records.apuntar_llegada()
		Records.apuntar("LA LUNA", 100, 1, 90.0)
		if i == 0:
			Records.apuntar_logro("luna")
	_check(pasos[0] == ["JUGAR", "CÓMO JUGAR", "AJUSTES", "SALIR", "ESPAÑOL"], "la primera vez solo hay que jugar: %s" % [pasos[0]])
	_check("HANGAR" in pasos[1] and "CUADERNO" in pasos[1] and "LOGROS" in pasos[1] and not "RETO DEL DÍA" in pasos[1], "con la primera llegada, el hangar y el cuaderno")
	_check("RETO DEL DÍA" in pasos[2] and not "VIAJE LARGO" in pasos[2] and "VIAJE LARGO" in pasos[3], "luego el reto, y luego el viaje largo")
	_check(Progreso.aparece(1) == "HANGAR" and Progreso.aparece(2) == "RETO DEL DÍA" and Progreso.aparece(3) == "VIAJE LARGO" and Progreso.aparece(4) == "", "y se dice de uno en uno")
	_check(Progreso.es_nuevo("HANGAR") and Progreso.es_nuevo("CUADERNO"), "lo que no se ha mirado lleva señal")
	_check(not ["JUGAR", "CÓMO JUGAR", "AJUSTES", "SALIR"].any(Progreso.es_nuevo), "lo que estuvo siempre, no")
	var m: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	await _pasan(2)
	m._al_menu("HANGAR", m._abrir_hangar)
	m._cerrar()
	m._al_menu("CUADERNO", m._abrir_cuaderno)
	_check(not Progreso.es_nuevo("HANGAR") and Progreso.es_nuevo("CUADERNO"), "se quita al entrar; en el cuaderno queda la historia por leer")
	m._ir(m._abrir_historias, m._abrir_cuaderno)
	await _pasan(3)
	_check(not Progreso.es_nuevo("CUADERNO"), "hasta que se lee")
	m.queue_free()
	await _pasan(2)
	# quien ya jugaba, sin cuenta de llegadas
	_limpiar()
	Records.apuntar("LA LUNA", 100, 1, 90.0)
	_check(["HANGAR", "CUADERNO", "RETO DEL DÍA", "VIAJE LARGO", "CONTEMPLAR", "MISIÓN"].all(Progreso.se_ve), "quien ya jugaba lo tiene todo desde el principio")
	_check(not Progreso.es_nuevo("HANGAR") and Progreso.es_nuevo("CONTEMPLAR"), "y solo lleva señal lo que no había")
	_limpiar()
	Ajustes.abierto = true
	_check(Progreso.se_ve("VIAJE LARGO") and not Progreso.es_nuevo("CONTEMPLAR"), "con TODO ABIERTO está todo, sin señales")
	Ajustes.abierto = false

func _planeta() -> void:
	print("-- el planeta propio")
	_limpiar()
	_check(not Progreso.se_ve("TU PLANETA"), "sin haber pisado otro mundo no hay con qué hacerlo")
	Records.apuntar("LA LUNA", 100, 1, 90.0)
	Records.apuntar("NYMBRA", 100, 1, 90.0)
	_check(Progreso.se_ve("TU PLANETA"), "con uno, ya sí")
	Ajustes.mio = {"nombre": 0, "flora": 0, "color": 0, "cielo": 0, "vuela": 0}
	Ajustes.planeta = true
	var floras := {}
	for i in 6:
		Paisaje.otro("flora")
		Paisaje.otro("vuela")
		floras[Ajustes.mio["flora"]] = true
	_check(floras.keys().size() == 2 and floras.has(2) and floras.has(0), "solo se escoge de lo que se ha visto (%s)" % [floras.keys()])
	var nombres := {}
	for i in Paisaje.cuantos("nombre"):
		Ajustes.mio["nombre"] = i
		nombres[Paisaje.nombre_mio()] = true
	_check(nombres.size() > 150, "%d nombres para elegir, como %s" % [nombres.size(), ", ".join(PackedStringArray(nombres.keys().slice(20, 24)))])
	Ajustes.mio = {"nombre": 5, "flora": 2, "color": 2, "cielo": 5, "vuela": 2}
	Ajustes.guardar()
	Ajustes.mio = {"nombre": 0, "flora": 0, "color": 0, "cielo": 0, "vuela": 0}
	Ajustes.planeta = false
	Ajustes.cargar()
	_check(Ajustes.planeta and Ajustes.mio["flora"] == 2 and Ajustes.mio["nombre"] == 5, "se recuerda")
	Nivel.n = 0
	Nivel.nueva_partida(9)
	var suyo := Nivel.destino().centro(0.0)
	_check(Nivel.astros[0].nombre == Paisaje.nombre_mio() and not Paisaje.en_la_tierra() and Estilos.gama() == Nivel.LISTA[2]["gama"], "a la Luna se sale de %s, con su color" % Nivel.astros[0].titulo())
	_check(Nivel.astros[0].g == FisicaCohete.G0 and Nivel.astros[0].radio == FisicaCohete.R_JUEGO_T, "que pesa y mide lo mismo que la Tierra")
	Ajustes.planeta = false
	Nivel.nueva_partida(9)
	_check(Nivel.destino().centro(0.0) == suyo and Nivel.astros[0].nombre == Paisaje.TIERRA, "y no cambia el sorteo")
	Ajustes.planeta = true
	Nivel.n = 1
	_check(Paisaje.datos()["nombre"] == "FRIGGA", "a los demás mundos se sale de donde siempre")
	Viaje.empezar()
	_check(Paisaje.en_la_tierra(), "y el viaje largo, de la Tierra")
	Viaje.acabar()
	# en el hangar
	Nivel.n = 3
	var m: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	await _pasan(2)
	m._al_menu("HANGAR", m._abrir_hangar)
	m._ir(m._abrir_planeta, m._abrir_hangar)
	await _pasan(5)
	_check(m._mundo._tierra.cual == -1 and Nivel.n == 0, "se ve mientras se hace")
	var antes := Ajustes.mio.duplicate()
	for b: Button in m._encima.find_children("*", "Button", true, false):
		if b.accessibility_name.begins_with("FLORA"):
			b.pressed.emit()
	await _pasan(4)
	_check(Ajustes.mio["flora"] != antes["flora"] and root.gui_get_focus_owner().accessibility_name.begins_with("FLORA"), "tocar una cosa la cambia, y sigue ahí el foco")
	m._volver()
	await _pasan(4)
	_check(Nivel.n == 3 and m._en_hangar and m._mundo._tierra.cual == 3, "al volver al hangar, el destino que había")
	m.queue_free()
	await _pasan(2)
	Ajustes.planeta = false
	Ajustes.guardar()

func _gestos() -> void:
	print("-- los gestos de a bordo")
	Nivel.n = 2  # hay satélites
	Nivel.nueva_partida(5)
	var f := FisicaCohete.new()
	f.encargo = Nivel.encargo
	f.en_plataforma = false
	f.t = 5.0
	var siente := func(quien: int, h: float, v: Vector2, veces := 20) -> String:
		Ajustes.pasajero = quien
		Pasajero.calma()
		f.pos = Vector2(0, -(FisicaCohete.R_JUEGO_T + FisicaCohete.MITAD_NAVE + h))
		f.h = h
		f.vel = v
		for i in veces:
			Pasajero.sentir(f, 0.1)
		return Pasajero.gesto
	_check(siente.call(1, 9000.0, Vector2(0, -400)) == "esconde" and siente.call(1, 9000.0, Vector2(0, -150)) == "", "el gato se esconde si va deprisa")
	_check(siente.call(2, 260.0, Vector2(0, 160)) == "tiembla" and siente.call(2, 9000.0, Vector2(0, -150)) == "", "el ratón tiembla si hay que frenar")
	var sat: Cuerpo = Nivel.obstaculos.filter(func(o: Cuerpo) -> bool: return o.tipo == Cuerpo.SATELITE)[0]
	Ajustes.pasajero = 4
	f.pos = sat.centro(f.t) + Vector2(400, 0)
	Pasajero.sentir(f, 0.1)
	_check(Pasajero.gesto == "saluda" and Pasajero._hacia.x < -0.9, "el robot saluda al satélite que pasa, y lo mira")
	_check(siente.call(3, 9000.0, Vector2(0, -150)) == "brilla", "la medusa brilla lejos del suelo")
	_check(siente.call(1, 9000.0, Vector2(0, -150), 200) == "duerme", "y con un rato tranquilo, se duermen")
	f.quemando = true
	Pasajero.sentir(f, 0.1)
	_check(Pasajero.gesto == "", "hasta que arranca el motor")
	Pasajero.calma()
	Ajustes.pasajero = 0

func _contemplar() -> void:
	print("-- contemplar")
	Ajustes.abierto = true
	Nivel.n = 4
	var c: Node = load("res://scenes/contemplar.tscn").instantiate()
	root.add_child(c)
	await _pasan(2)
	_check(Nivel.n == 4, "empieza por el elegido en el menú")
	var vistos := {}
	var mal := []
	for i in Nivel.LISTA.size():
		vistos[Nivel.n] = true
		var cerca := INF
		var salto := 0.0
		var antes: Vector2 = c.lugar(0.0)
		for k in range(1, 781):
			var t := k * 0.1
			var p: Vector2 = c.lugar(t)
			salto = maxf(salto, p.distance_to(antes) * 10.0)
			antes = p
			if t > 6.0 and t < 72.0:
				for a in Nivel.astros:
					cerca = minf(cerca, p.distance_to(a.centro(t)) - (a.radio if not a.agujero else FisicaCohete.sin_retorno(a)))
				for o in Nivel.obstaculos:
					cerca = minf(cerca, p.distance_to(o.centro(t)) - o.radio)
		var llega: float = c.lugar(c.VIAJE).distance_to(Nivel.destino().centro(c.VIAJE)) - Nivel.destino().radio - FisicaCohete.MITAD_NAVE
		if cerca < 40.0 or absf(llega) > 1.0 or salto > 700.0:
			mal.append("%s: pasa a %d m, acaba a %.1f, %d m/s" % [Nivel.LISTA[Nivel.n]["nombre"], cerca, llega, salto])
		c._t = c.VIAJE - 0.2
		await _pasan(20)
		if not c._posada:
			mal.append("%s: no se posa" % Nivel.LISTA[Nivel.n]["nombre"])
		c._t = c.VIAJE + c.QUIETA
		await _pasan(3)
	_check(vistos.size() == Nivel.LISTA.size(), "pasa por todos antes de repetir (%d)" % vistos.size())
	_check(mal.is_empty(), "sin rozar nada y hasta el suelo %s" % [mal if not mal.is_empty() else ""])
	_check(Records.de("ZEPHYRA").is_empty() and Diario.vuelos().is_empty(), "no cuenta para nada")
	c._total = 9.0
	var ev := InputEventKey.new()
	ev.keycode = KEY_A
	ev.pressed = true
	c._input(ev)
	_check(c._sale, "cualquier tecla lo deja")
	c.queue_free()
	await _pasan(2)
	_check(Nivel.n == 4, "y el destino elegido sigue siendo el mismo")
	Ajustes.abierto = false

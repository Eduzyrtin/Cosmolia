extends SceneTree
## Capturas de la misión en momentos fijos, para comparar con los bocetos.
## Necesita ventana (o pantalla virtual):
##   godot --path . --resolution 1280x720 --script tools/capturar.gd -- CARPETA [opciones] [nombre…]
## Opciones: tactil (salen los mandos de móvil), destino=N, estilo=N, nave=N,
## llama=N, estela=N, pistas=N, mision=N (de las del destino; después de
## destino=), idioma=es (o en, fr…; si no, el del aparato), hora=H,
## estacion=N y fecha=MMDD (Momento), grande, calma y daltonismo=1, mano=N y cerrado=1 (sin nada ganado). No cambian los ajustes guardados.

const RT := FisicaCohete.R_JUEGO_T + FisicaCohete.MITAD_NAVE

var _alto := 0.0  # altitud del destino

func _initialize() -> void:
	Ajustes.fichero = "user://ajustes_prueba_capturas.cfg"  # las prácticas guardan que ya se sabe volar
	Records.fichero = "user://records_prueba.cfg"
	Fantasma.carpeta = "user://fantasmas_prueba"
	Diario.fichero = "user://diario_prueba.dat"
	Postal.fichero = "user://postales_prueba.cfg"
	Fluidez.fija = 0  # aquí se pinta sin tarjeta gráfica: que no quite adornos
	_todo()

func _todo() -> void:
	if FileAccess.file_exists(Ajustes.fichero):
		DirAccess.remove_absolute(Ajustes.fichero)
	await process_frame  # que el juego cargue lo suyo antes de cambiarlo
	var args := OS.get_cmdline_user_args()
	var carpeta := args[0]
	var solo := Array(args.slice(1))
	var cerrado := false
	if "tactil" in solo:
		solo.erase("tactil")
		Input.emulate_touch_from_mouse = true
	for a: String in solo.duplicate():
		var trozos := a.split("=")
		if trozos.size() < 2:
			continue
		solo.erase(a)
		var v := int(trozos[1])
		match trozos[0]:
			"destino": Nivel.n = v
			"estilo": Ajustes.estilo = v
			"nave": Ajustes.nave = v
			"llama": Ajustes.llama = v
			"estela": Ajustes.estela = v
			"pistas": Ajustes.pistas = v
			"cerrado": cerrado = v == 1
			"hora": Momento.fijo["hora"] = float(trozos[1])
			"estacion": Momento.fijo["estacion"] = v
			"fecha": Momento.fijo["fecha"] = v
			"idioma": Ajustes.idioma = trozos[1]
			"grande": Ajustes.grande = v == 1
			"calma": Ajustes.calma = v == 1
			"daltonismo": Ajustes.daltonismo = v == 1
			"mano": Ajustes.mano = v
			"mision": Nivel.elegido = Nivel.encargos()[v]
	Ajustes.abierto = not cerrado
	Ajustes.aplicar()
	Idioma.aplicar()
	Foto.carpeta = carpeta
	for i in 9:  # algunos logros ya conseguidos
		Records.apuntar_logro(Logros.LISTA[i * 2 % Logros.LISTA.size()]["clave"])
	for i in 5:
		Records.apuntar_hallazgo(Hallazgo.LISTA[(i * 3 + 2) % Hallazgo.LISTA.size()]["clave"])
	if cerrado:  # como quien acaba de empezar
		Records.fichero = "user://records_prueba_cerrado.cfg"
		Records.apuntar("LA LUNA", 412, 2, 118.0)
		Records.apuntar_encargo("LA LUNA", Encargo.CARGA)
	Momento.fijo.merge({"hora": 23.0, "estacion": Momento.VERANO, "fecha": 301})  # salvo que se pida otra cosa
	_alto = Nivel.datos()["alto"]
	DirAccess.make_dir_recursive_absolute(carpeta)
	seed(4)
	# nombre: [altura, ángulo, velocidad hacia arriba, empuje]
	var casos := {
		"01-suelo": [0.0, 0.0, 0.0, false], "02-despegue": [45.0, 0.0, 60.0, true],
		"03-150m": [150.0, 0.12, 90.0, true], "04-600m": [600.0, 0.25, 150.0, true],
		"05-1500m-girada": [1500.0, 1.2, 160.0, true], "06-4000m": [4000.0, 0.3, 300.0, false],
		"07-10000m": [10000.0, 0.2, 250.0, false], "07-16000m": [16000.0, 0.2, 250.0, false],
		"08-luna-2500m": [_alto - 2500.0, 2.4, 120.0, false], "08-luna-900m": [_alto - 900.0, 2.4, 120.0, false],
		"09-luna-250m": [_alto - 250.0, PI - 0.15, 60.0, true], "10-luna-40m": [_alto - 40.0, PI, 25.0, true],
	}
	if solo.is_empty() or "00-menu" in solo:
		var menu: Node = load("res://scenes/menu.tscn").instantiate()
		root.add_child(menu)
		await _guardar(carpeta, "00-menu", 30)
		for pantalla: String in ["ayuda", "destinos", "reto", "viaje", "logros", "cuaderno", "ajustes", "acerca", "licencias", "idiomas", "hangar"]:
			menu._pantalla = Callable(menu, "_abrir_" + pantalla)
			menu._rehacer()
			await _guardar(carpeta, "00-menu-" + pantalla, 160 if pantalla == "hangar" else 5)
			menu._cerrar()
		if cerrado:
			Records.fichero = "user://records_prueba_nadie.cfg"
			Records._c = null
			menu._pantalla = menu._jugar
			menu._rehacer()
			await _guardar(carpeta, "00-menu-primer-vuelo", 5)
		menu.queue_free()
	if solo.is_empty() or "11-pausa" in solo:
		var p: Node = load("res://scenes/mision.tscn").instantiate()
		root.add_child(p)
		await _guardar(carpeta, "11-aviso", 5)
		p._pausar(true)
		await _guardar(carpeta, "11-pausa", 5)
		p._pausar(false)
		p.queue_free()
		await process_frame
	if solo.is_empty() or "12-chocado" in solo:
		var p: Node = load("res://scenes/mision.tscn").instantiate()
		root.add_child(p)
		p._hud.aviso("", 0.0)
		var fp: FisicaCohete = p._cohete.fisica
		_soltar(fp, 330.0, PI - 0.3, Vector2(14, -78))
		await _guardar(carpeta, "12-frena", 60)
		while fp.fin == "":
			await process_frame
		await _guardar(carpeta, "12-explosion", 14)
		await _guardar(carpeta, "12-chocado", 90)
		p.queue_free()
		await process_frame
	if solo.is_empty() or "13-gana" in solo:
		var p: Node = load("res://scenes/mision.tscn").instantiate()
		root.add_child(p)
		p._hud.aviso("", 0.0)
		var fp: FisicaCohete = p._cohete.fisica
		_soltar(fp, 40.0, 0.0, Vector2.ZERO)
		# de pie sobre la zona ×3
		var u := Vector2.from_angle(Nivel.destino().zonas[1].x)
		fp.pos = Nivel.destino().centro(0.0) + u * (Nivel.destino().radio + 72.0)
		fp.angulo = u.angle() + PI / 2.0
		fp.vel = u * -10.0
		await _guardar(carpeta, "13-zona", 40)
		while fp.fin == "":
			await process_frame
		await _guardar(carpeta, "13-bandera", 100)
		await _guardar(carpeta, "13-gana", 160)
		p._volver()
		await _guardar(carpeta, "13-vuelta", 5)
		p._hud.aviso("", 0.0)
		fp.en_plataforma = false
		fp.pos = Vector2(-500, -(RT + 700.0))
		fp.vel = Vector2(20, 90)
		fp.angulo = -0.1
		fp.paracaidas = 1.0
		fp.h = 700.0
		await _guardar(carpeta, "13-paracaidas", 60)
		p.queue_free()
		await process_frame
	if solo.is_empty() or "16-tutorial" in solo:
		await _practicas(carpeta)
	if solo.is_empty() or "17-clima" in solo:
		await _tiempo(carpeta)
	if solo.is_empty() or "18-viaje" in solo:
		await _viaje_largo(carpeta)
	if solo.is_empty() or "19-repeticion" in solo:
		await _repeticion(carpeta)
	if solo.is_empty() or "20-mundos" in solo:
		await _mundos(carpeta)
	if solo.is_empty() or "21-hallazgos" in solo:
		await _hallazgos(carpeta)
	if solo.is_empty() or "22-final" in solo:
		await _el_final(carpeta)
	if solo.is_empty() or "23-paseo" in solo:
		await _de_paseo(carpeta)
	if solo.is_empty() or "24-salidas" in solo:
		await _salidas(carpeta)
	if solo.is_empty() or "25-noche" in solo:
		await _de_noche(carpeta)
	if solo.is_empty() or "26-recuerdos" in solo:
		await _lo_que_queda(carpeta)
	if solo.is_empty() or "27-planeta" in solo:
		await _planeta(carpeta)
	if solo.is_empty() or "28-cuaderno" in solo:
		await _del_cuaderno(carpeta)
	if solo.is_empty() or "29-contemplar" in solo:
		await _contemplar(carpeta)
	if solo.is_empty() or "30-gestos" in solo:
		await _gestos(carpeta)
	if solo.is_empty() or "31-primera" in solo:
		await _primera(carpeta)
	if solo.is_empty() or "32-dos" in solo:
		await _dos_naves(carpeta)
	if solo.is_empty() or "33-fiestas" in solo:
		await _fiestas(carpeta)
	if solo.is_empty() or "34-consejo" in solo:
		await _consejo(carpeta)
	if solo.is_empty() or "35-foto" in solo:
		await _foto_con_codigo(carpeta)
	if solo.is_empty() or "14-mision" in solo:
		await _mision_cerca(carpeta)
	if solo.is_empty() or "15-fantasma" in solo:
		await _con_fantasma(carpeta)
	for nombre: String in casos:
		if not solo.is_empty() and not nombre in solo:
			continue
		var m: Node = load("res://scenes/mision.tscn").instantiate()
		root.add_child(m)
		Nivel.astros[1].ang = 60.0 / Nivel.astros[1].dist
		m._hud.aviso("", 0.0)
		var c: Array = casos[nombre]
		var f: FisicaCohete = m._cohete.fisica
		if c[0] > 0.0:
			f.en_plataforma = false
			f.pos = Vector2(0.0 if c[0] < _alto - 1000.0 else 60.0, 0.0)
			f.angulo = c[1]
			f.combustible = 680.0 * (1.0 - c[0] / _alto / 1.5)
			# un trecho de vuelo antes de la foto, para que haya estela
			f.vel = Vector2(0, -c[2]).rotated(c[1] * 0.4 if c[0] < _alto - 1000.0 else 0.0)
			f.pos.y = -(RT + c[0])
			f.pos -= f.vel * 1.2
			f.h = f.pos.length() - RT
			var e: Node = root.get_node("Entrada")
			e.set_empuje(c[3])
			for i in 72:
				var v: Vector2 = Vector2(0, -c[2]).rotated(c[1] * 0.4 if c[0] < _alto - 1000.0 else 0.0)
				f.vel = v
				f.angulo = c[1]
				await process_frame
			f.vel = Vector2(0, -c[2]).rotated(c[1] * 0.4 if c[0] < _alto - 1000.0 else 0.0)
			print("%s: h=%.0f fin=%s" % [nombre, f.h, f.fin])
			await _guardar(carpeta, nombre, 1)
			e.set_empuje(false)
		else:
			await _guardar(carpeta, nombre, 30)
		m.queue_free()
		await process_frame
	quit()

## Dos naves: su pantalla, la salida, en vuelo, una que choca y el marcador.
func _dos_naves(carpeta: String) -> void:
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	menu._pantalla = menu._abrir_duelo
	menu._rehacer()
	await _guardar(carpeta, "32-dos-antes", 10)
	menu.queue_free()
	await process_frame
	Pareja.empezar()
	Pareja.va = [2, 1]
	var d: Node = load("res://scenes/duelo.tscn").instantiate()
	root.add_child(d)
	await _guardar(carpeta, "32-dos-sale", 30)
	for m in d._m:
		m.hud.aviso("", 0.0)
	var a: FisicaCohete = d._m[0].nave.fisica
	var b: FisicaCohete = d._m[1].nave.fisica
	var meta := Nivel.destino()
	a.en_plataforma = false
	a.pos = Vector2(80.0, -(RT + 500.0))
	a.vel = Vector2(20, -90)
	a.angulo = 0.3
	b.en_plataforma = false
	b.pos = meta.centro(b.t) + Vector2.UP * (meta.radio + 260.0)
	b.vel = Vector2(4, 40)
	await _guardar(carpeta, "32-dos-vuela", 40)
	while b.fin == "":
		await process_frame
	await _guardar(carpeta, "32-dos-choca", 50)
	a.pos = meta.centro(a.t) + Vector2.UP * (meta.radio + 45.0)
	a.vel = Vector2(0, 6)
	a.angulo = 0.0
	a.omega = 0.0
	while a.fin == "":
		await process_frame
	await _guardar(carpeta, "32-dos-gana", 90)
	await _guardar(carpeta, "32-dos-marcador", 140)
	d.queue_free()
	await process_frame
	Pareja.acabar()

## El menú en cada día señalado.
func _fiestas(carpeta: String) -> void:
	var antes := Momento.fijo.duplicate()
	for f in Fiesta.DIAS:
		Momento.fijo["fecha"] = f["de"]
		var menu: Node = load("res://scenes/menu.tscn").instantiate()
		root.add_child(menu)
		for i in 5:
			await _guardar(carpeta, "33-%04d-%d" % [f["de"], i], 50)
		menu.queue_free()
		await process_frame
	Momento.fijo = antes

## El consejo, al tercer choque seguido.
func _consejo(carpeta: String) -> void:
	for i in 2:
		Diario.apuntar({"mundo": Nivel.n, "modo": "", "fin": "chocado", "t": 80.0})
	var p: Node = load("res://scenes/mision.tscn").instantiate()
	root.add_child(p)
	p._hud.aviso("", 0.0)
	var f: FisicaCohete = p._cohete.fisica
	_soltar(f, 700.0, 0.0, Vector2(0, 60))
	while f.fin == "":
		root.get_node("Entrada").set_empuje(f.altura() < 60.0)
		await process_frame
	root.get_node("Entrada").set_empuje(false)
	await _guardar(carpeta, "34-consejo", 100)
	p.queue_free()
	await process_frame

## La foto que se comparte, con la postal dentro: se guarda y se vuelve a leer.
func _foto_con_codigo(carpeta: String) -> void:
	Postal.empezar(Postal.leer(await _una_postal(Nivel.n)))
	Postal.acabar()
	var p: Node = load("res://scenes/mision.tscn").instantiate()
	root.add_child(p)
	p._hud.aviso("", 0.0)
	var f: FisicaCohete = p._cohete.fisica
	f.t = 88.0
	f.en_plataforma = false
	var u := Vector2.from_angle(-PI / 2.0 + 0.1)
	f.pos = Nivel.destino().centro(f.t) + u * (Nivel.destino().radio + 60.0)
	f.angulo = u.angle() + PI / 2.0
	f.vel = u * -8.0
	while f.fin == "":
		await process_frame
	await _guardar(carpeta, "35-final", 200)
	p._repetir()
	await _guardar(carpeta, "35-repeticion", 60)
	await p._moviola._foto()
	var hay := Array(DirAccess.get_files_at(carpeta)).filter(func(x: String) -> bool: return x.begins_with("cosmolia"))
	var img := Foto.abrir(carpeta + "/" + hay.back())
	print("foto: %s, se lee: %s" % [img.get_size(), not Postal.leer(Qr.leer(img)).is_empty()])
	p.queue_free()
	await process_frame

## Un planeta propio: al hacerlo en el hangar y al salir de él.
func _planeta(carpeta: String) -> void:
	var suyo := Nivel.n
	Nivel.n = 3
	Ajustes.planeta = true
	Ajustes.mio = {"nombre": 23, "flora": 2, "color": 7, "cielo": 1, "vuela": 3}
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	menu._pantalla = menu._abrir_hangar
	menu._rehacer()
	menu._ir(menu._abrir_planeta, menu._abrir_hangar)
	await _guardar(carpeta, "27-planeta", 60)
	menu._volver()
	await _guardar(carpeta, "27-hangar", 160)
	menu.queue_free()
	Nivel.n = 0
	await process_frame
	for n: int in [23, 60]:
		Ajustes.mio["nombre"] = n
		Ajustes.mio["flora"] = 2 if n == 23 else 8
		Ajustes.mio["color"] = 7 if n == 23 else 5
		await _salida(carpeta, "27-salida-%d" % n)
	Ajustes.planeta = false
	Nivel.n = suyo

## Las historias, las postales y el diario; y un vuelo contra una postal.
func _del_cuaderno(carpeta: String) -> void:
	for i in 7:
		Records.apuntar(Nivel.LISTA[i]["nombre"], 700 + 90 * i, 1 + i % 3, 90.0 + 7 * i)
	Diario.borrar()
	for i in 60:
		var fin: String = ["aterrizado", "chocado", "aterrizado", "chocado", "dejado", "aterrizado", "perdido"][i * 5 % 7]
		Diario.apuntar({"dia": "2026-12-20", "mundo": i % 9, "modo": "", "facil": false, "pistas": 1, "fin": fin, "por": "", "vuelta": false,
			"t": 80.0 + i, "golpe": 14, "queda": 35, "alto": 0, "junto": "LUNA", "nota": 2, "mision": "", "cumplida": false})
	for d: int in [4, 1, 0]:
		Postal.recibir(Postal.leer(await _una_postal(d)))
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	for pantalla: String in ["cuaderno", "historias", "postales", "diario"]:
		menu._pantalla = Callable(menu, "_abrir_" + pantalla)
		menu._rehacer()
		await _guardar(carpeta, "28-" + pantalla, 6)
	menu.queue_free()
	await process_frame
	Postal.empezar(Postal.recibidas()[0])
	var p: Node = load("res://scenes/mision.tscn").instantiate()
	root.add_child(p)
	await _guardar(carpeta, "28-postal-aviso", 20)
	p._hud.aviso("", 0.0)
	var f: FisicaCohete = p._cohete.fisica
	f.t = 88.0
	f.en_plataforma = false
	var u := Vector2.from_angle(-PI / 2.0 + 0.1)
	f.pos = Nivel.destino().centro(f.t) + u * (Nivel.destino().radio + 60.0)
	f.angulo = u.angle() + PI / 2.0
	f.vel = u * -8.0
	while f.fin == "":
		await process_frame
	await _guardar(carpeta, "28-postal-fin", 200)
	p._repetir()
	await _guardar(carpeta, "28-moviola", 10)
	p.queue_free()
	await process_frame
	Postal.acabar()

## Un vuelo en línea recta que da para una postal.
func _una_postal(d: int) -> String:
	var suyo := Nivel.n
	Nivel.n = d
	Nivel.nueva_partida(31 + d)
	var v := Fantasma.new()
	v.semilla = Nivel.semilla
	v.nave = d % 5
	var f := FisicaCohete.new()
	f.encargo = Nivel.encargo
	var a := f.pos
	var b := Nivel.destino().centro(80.0) + Vector2.DOWN * (Nivel.destino().radio + 32.0)
	for i in 800:
		f.t = i * 0.1
		var k := smoothstep(0.0, 1.0, i / 799.0)
		f.pos = a.lerp(b, k)
		v.apuntar(f)
	f.nota = 2
	f.puntos = 640
	var texto := Postal.escribir(v, f)
	Nivel.n = suyo
	return texto

func _contemplar(carpeta: String) -> void:
	var c: Node = load("res://scenes/contemplar.tscn").instantiate()
	root.add_child(c)
	await _guardar(carpeta, "29-contemplar-00", 90)
	for s: int in [4, 10, 22, 40, 52, 66, 75, 84]:
		while c._t < s - 0.6:
			c._process(1.0 / 30.0)
		await _guardar(carpeta, "29-contemplar-%02d" % s, 40)
	c.queue_free()
	await process_frame

## La primera vez que se llega a un sitio: el menú de antes, el final y el de después.
func _primera(carpeta: String) -> void:
	var suyos := Records.fichero
	var abierto := Ajustes.abierto
	Records.fichero = "user://records_prueba_primera.cfg"
	if FileAccess.file_exists(Records.fichero):
		DirAccess.remove_absolute(Records.fichero)
	Records._c = null
	Ajustes.abierto = false
	Ajustes.pasajero = 1
	Nivel.n = 0
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await _guardar(carpeta, "31-primera-antes", 60)
	menu.queue_free()
	await process_frame
	var p: Node = load("res://scenes/mision.tscn").instantiate()
	root.add_child(p)
	p._hud.aviso("", 0.0)
	var f: FisicaCohete = p._cohete.fisica
	f.t = 88.0
	f.en_plataforma = false
	var u := Vector2.from_angle(-PI / 2.0 + 0.1)
	f.pos = Nivel.destino().centro(f.t) + u * (Nivel.destino().radio + 60.0)
	f.angulo = u.angle() + PI / 2.0
	f.vel = u * -8.0
	while f.fin == "":
		await process_frame
	await _guardar(carpeta, "31-primera-fin", 200)
	p.queue_free()
	await process_frame
	menu = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	await _guardar(carpeta, "31-primera-despues", 60)
	menu.queue_free()
	await process_frame
	Ajustes.pasajero = 0
	Ajustes.abierto = abierto
	Records.fichero = suyos
	Records._c = null

## Quien va a bordo, con cada gesto.
func _gestos(carpeta: String) -> void:
	for i: int in [1, 2, 3, 4]:
		Ajustes.pasajero = i
		var hojas: Array = [["", "duerme"], ["tiembla", "duerme"], ["brilla", "duerme"], ["saluda", "duerme"]][i - 1]
		for g: String in hojas:
			var l := Node2D.new()
			var fondo := ColorRect.new()
			fondo.color = Color("#2b1a0d")
			fondo.size = root.get_visible_rect().size
			root.add_child(fondo)
			root.add_child(l)
			var clave: String = Pasajero.LISTA[i]["clave"]
			l.draw.connect(func() -> void: Pasajero.cabeza(l, clave, root.get_visible_rect().size * 0.5, 120.0, 1.1, Vector2(0.12, -0.1), g))
			await _guardar(carpeta, "30-gesto-%s-%s" % [clave, g], 4)
			l.queue_free()
			fondo.queue_free()
			await process_frame
	Ajustes.pasajero = 0

## El planeta de salida de cada destino, y la Tierra a varias horas.
func _salidas(carpeta: String) -> void:
	var suyo := Nivel.n
	for n in range(1, Nivel.LISTA.size()):
		Nivel.n = n
		await _salida(carpeta, "24-salida-%02d" % n)
	Nivel.n = 0
	var antes := Momento.fijo.duplicate()
	for h: Array in [["alba", 7.0, Momento.PRIMAVERA], ["dia", 13.0, Momento.VERANO], ["otono", 17.6, Momento.OTONO], ["nieve", 11.0, Momento.INVIERNO], ["nieve-noche", 22.0, Momento.INVIERNO]]:
		Momento.fijo = {"hora": h[1], "estacion": h[2]}
		await _salida(carpeta, "24-tierra-" + h[0])
	Momento.fijo = antes
	Nivel.n = suyo

func _salida(carpeta: String, nombre: String) -> void:
	var p: Node = load("res://scenes/mision.tscn").instantiate()
	root.add_child(p)
	p._hud.aviso("", 0.0)
	await _guardar(carpeta, nombre, 60)
	p.queue_free()
	await process_frame

## Tres mundos a oscuras: al salir, al llegar y ya posada.
func _de_noche(carpeta: String) -> void:
	var antes := Nivel.n
	Ajustes.noche = true
	for n: int in [0, 3, 7]:
		Nivel.n = n
		await _salida(carpeta, "25-noche-%02d-sale" % n)
		var p: Node = load("res://scenes/mision.tscn").instantiate()
		root.add_child(p)
		p._hud.aviso("", 0.0)
		_acercar(p, 150.0)
		await _guardar(carpeta, "25-noche-%02d-llega" % n, 20)
		_acercar(p, 40.0)
		while p._cohete.fisica.fin == "":
			await process_frame
		await _guardar(carpeta, "25-noche-%02d-posada" % n, 145)
		p.queue_free()
		await process_frame
	Ajustes.noche = false
	Nivel.n = antes

## De pie sobre el destino, a unos metros y bajando despacio.
func _acercar(p: Node, alto: float) -> void:
	var f: FisicaCohete = p._cohete.fisica
	_soltar(f, alto, 0.0, Vector2.ZERO)
	f.angulo = f.desde().angle() + PI / 2.0
	f.vel = Nivel.destino().vel(f.t) - f.desde().normalized() * 9.0

## Cráteres, carga y huellas de otros vuelos, con cada pasajero, y su álbum.
func _lo_que_queda(carpeta: String) -> void:
	var antes := Nivel.n
	Album.carpeta = "user://album_prueba"
	for k in 4:
		Nivel.n = [0, 1, 4, 6][k]
		Ajustes.pasajero = k + 1
		var quien: String = Nivel.LISTA[Nivel.n].get("astro", Nivel.LISTA[Nivel.n]["nombre"])
		var r: float = Nivel.LISTA[Nivel.n]["radio"]
		var aqui := 0.0
		for vez in 2:
			var p: Node = load("res://scenes/mision.tscn").instantiate()
			root.add_child(p)
			p._hud.aviso("", 0.0)
			_acercar(p, 40.0)
			if vez == 0:  # lo justo para saber dónde se posará
				aqui = angle_difference((-Nivel.destino().centro(0.0)).angle(), p._cohete.fisica.desde().angle())
				Records.apuntar_banderas(quien, [[aqui - 150.0 / r, 3, 2]])
				var lista := [[aqui - 235.0 / r, Recuerdos.CRATER, 18.0], [aqui + 150.0 / r, Recuerdos.CRATER, 10.0]]
				for i in k:
					lista.append([aqui + (225.0 + 90.0 * i) / r, Recuerdos.CARGA, 1.0])
				Records.apuntar_recuerdos(quien, lista)
			else:
				while p._cohete.fisica.fin == "":
					await process_frame
				await _guardar(carpeta, "26-recuerdos-%d" % k, 150)
			p.queue_free()
			await process_frame
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	for pantalla: String in ["album", "foto", "accesibilidad"]:
		menu._foto = 1
		menu._pantalla = Callable(menu, "_abrir_" + pantalla)
		menu._rehacer()
		await _guardar(carpeta, "26-" + pantalla, 5)
		menu._cerrar()
	menu.queue_free()
	await process_frame
	Ajustes.pasajero = 0
	Nivel.n = antes

## El vuelo de prácticas, haciendo lo que dice, con una foto de cada paso.
func _practicas(carpeta: String) -> void:
	Tutorial.empezar()
	var p: Node = load("res://scenes/mision.tscn").instantiate()
	root.add_child(p)
	await _guardar(carpeta, "16-tutorial-0", 40)
	var e: Node = root.get_node("Entrada")
	var f: FisicaCohete = p._cohete.fisica
	var espera := 0
	var fotos := {0: true}
	while f.fin == "" and f.t < 120.0:
		var pide: Array[String] = p._tutor.mandos
		e.set_empuje("arriba" in pide)
		e.set_izq("izq" in pide)
		e.set_der("der" in pide)
		await process_frame
		espera = espera + 1 if not fotos.has(p._tutor.paso) else 0
		if espera > 8:
			fotos[p._tutor.paso] = true
			await _guardar(carpeta, "16-tutorial-%d" % p._tutor.paso, 1)
	e.soltar()
	await _guardar(carpeta, "16-tutorial-fin", 240)
	p.queue_free()
	await process_frame
	Tutorial.acabar()

## Viento en la salida, tormenta a medio camino y lluvia de estrellas.
func _tiempo(carpeta: String) -> void:
	for que: String in ["viento", "tormenta", "lluvia"]:
		var p: Node = load("res://scenes/mision.tscn").instantiate()
		root.add_child(p)
		var f: FisicaCohete = p._cohete.fisica
		var c := Clima.new()
		f.clima = c
		p._mundo.poner_clima(c)
		if que == "viento":
			c.viento = 4.2
			await _guardar(carpeta, "17-viento", 20)
		else:
			p._hud.aviso("", 0.0)
			f.en_plataforma = false
			f.pos = Vector2(0, -(RT + 6000.0))
			f.h = 6000.0
			f.vel = Vector2(60, -330)
			f.angulo = 0.18
			f.t = 20.0
			f.combustible = 400.0
			if que == "tormenta":
				c.tormenta = 21.0
			else:
				c.lluvia = 20.0
			await _guardar(carpeta, "17-" + que, 110)
			await _guardar(carpeta, "17-%s-2" % que, 110)
		p.queue_free()
		await process_frame

## Lo que se ve al empezar la tercera etapa, y sus dos finales.
func _viaje_largo(carpeta: String) -> void:
	Viaje.empezar()
	for k in 2:
		Nivel.nueva_partida(40 + k)
		var g := FisicaCohete.new()
		var l := Nivel.destino()
		var u := Vector2.from_angle((-l.centro(0.0)).angle() + 0.5)
		g.pos = l.centro(0.0) + u * (l.radio + FisicaCohete.MITAD_NAVE)
		g.angulo = u.angle() + PI / 2.0
		g.combustible = 420.0
		g.puntos = 340
		Viaje.llegar(g)
		Viaje.seguir()
	for fin: String in ["aterrizado", "perdido"]:
		var p: Node = load("res://scenes/mision.tscn").instantiate()
		root.add_child(p)
		if fin == "aterrizado":
			await _guardar(carpeta, "18-viaje-sale", 40)
		p._hud.aviso("", 0.0)
		var f: FisicaCohete = p._cohete.fisica
		f.en_plataforma = false
		f.vel = f.desde().normalized() * 160.0
		f.pos += f.desde().normalized() * 1500.0
		await _guardar(carpeta, "18-viaje-vuela", 60)
		if fin == "aterrizado":
			_soltar(f, 30.0, 0.0, Vector2.ZERO)
			f.angulo = f.desde().angle() + PI / 2.0
			while f.fin == "":
				await process_frame
		else:
			f.fin = "perdido"
			f.motivo_fin = Idioma.t("sin combustible y en órbita")
		await _guardar(carpeta, "18-viaje-" + fin, 230)
		p.queue_free()
		await process_frame
	Viaje.acabar()

## Una llegada de lado, vista otra vez, y la foto que se guarda.
func _repeticion(carpeta: String) -> void:
	for choca: bool in [false, true]:
		var p: Node = load("res://scenes/mision.tscn").instantiate()
		root.add_child(p)
		p._hud.aviso("", 0.0)
		var f: FisicaCohete = p._cohete.fisica
		_soltar(f, 330.0, 0.0, Vector2.ZERO)
		var arriba := f.desde().normalized()
		f.vel = arriba * -46.0 + arriba.orthogonal() * (26.0 if not choca else -30.0)
		f.angulo = arriba.angle() + PI / 2.0 + 0.55
		var e: Node = root.get_node("Entrada")
		while f.fin == "" and f.t < 40.0:
			var baja := -f.vel_rel().dot(f.desde().normalized())
			var falta := wrapf(f.desde().angle() + PI / 2.0 + (0.35 if f.altura() > 90.0 else 0.0) - f.angulo - f.omega * 0.2, -PI, PI)
			e.set_empuje(not choca and baja > 9.0 + f.altura() * 0.12)
			e.set_der(falta > 0.06)
			e.set_izq(falta < -0.06)
			await process_frame
		e.soltar()
		var como := "choque" if choca else "llegada"
		print("repetición: ", f.fin, " ", f.motivo_fin)
		await _guardar(carpeta, "19-%s-fin" % como, 230)
		p._repetir()
		await _guardar(carpeta, "19-%s-lenta" % como, 150)
		for k in 2:  # la foto, tal cual sale
			p._moviola._foto()
			await _guardar(carpeta, "19-%s-foto" % como, 6)
			await _guardar(carpeta, "19-%s-guardada" % como, 60)
		p._moviola.cerrar()
		await _guardar(carpeta, "19-%s-vuelve" % como, 10)
		p.queue_free()
		await process_frame

## Cada mundo de cerca, con banderas de otros vuelos y la de ahora.
func _mundos(carpeta: String) -> void:
	var antes := Nivel.n
	for i in Nivel.LISTA.size():
		Nivel.n = i
		Ajustes.bandera = i % Banderas.DIBUJOS.size()
		Ajustes.tela = i % Banderas.COLORES.size()
		Records.apuntar_banderas(Nivel.LISTA[i].get("astro", Nivel.LISTA[i]["nombre"]), [[-0.10 * 512.0 / Nivel.LISTA[i]["radio"], (i + 3) % 8, (i + 2) % 7], [0.42, (i + 5) % 8, (i + 4) % 7]])
		var p: Node = load("res://scenes/mision.tscn").instantiate()
		root.add_child(p)
		p._hud.aviso("", 0.0)
		var f: FisicaCohete = p._cohete.fisica
		_soltar(f, 210.0, 0.0, Vector2.ZERO)
		var l := Nivel.destino()
		if not l.geiseres.is_empty():
			f.pos = l.centro(f.t) + Vector2.from_angle(l.geiseres[0] + 0.4) * (l.radio + 240.0)
			f.t = Caracter.CADA_GEISER + 0.9
		f.angulo = f.desde().angle() + PI / 2.0
		f.vel = l.vel(f.t) - f.desde().normalized() * 12.0
		await _guardar(carpeta, "20-mundo-%02d-llega" % i, 20)
		f.pos = l.centro(f.t) + f.desde().normalized() * (l.radio + 40.0)
		f.vel = l.vel(f.t)
		while f.fin == "":
			await process_frame
		await _guardar(carpeta, "20-mundo-%02d-posada" % i, 135)
		p.queue_free()
		await process_frame
	Nivel.n = antes

## Las cosas raras, a un lado del camino.
func _hallazgos(carpeta: String) -> void:
	for h in Hallazgo.LISTA:
		var p: Node = load("res://scenes/mision.tscn").instantiate()
		Nivel.n = Hallazgo.LISTA.find(h)
		root.add_child(p)
		p._hud.aviso("", 0.0)
		var f: FisicaCohete = p._cohete.fisica
		if Nivel.hallazgo == null:
			Nivel.hallazgo = Hallazgo.sortear(3, true)
		Nivel.hallazgo.clave = h["clave"]
		if p._mundo.hallazgo == null:
			p._mundo.hallazgo = HallazgoDibujo.new(Nivel.hallazgo)
			p._mundo.hallazgo.z_index = 2
			p._mundo._centro.add_child(p._mundo.hallazgo)
		f.en_plataforma = false
		f.t = 20.0
		f.combustible = 400.0
		f.pos = Nivel.hallazgo.centro(20.0) + Vector2(-330, 420)
		f.vel = Vector2(20, -90)
		f.angulo = 0.15
		await _guardar(carpeta, "21-hallazgo-" + h["clave"], 75)
		p.queue_free()
		await process_frame

func _el_final(carpeta: String) -> void:
	var antes := Nivel.n
	Nivel.n = Nivel.SECRETO
	var p: Node = load("res://scenes/mision.tscn").instantiate()
	root.add_child(p)
	p._hud.aviso("", 0.0)
	var f: FisicaCohete = p._cohete.fisica
	_soltar(f, 12.0, 0.0, Vector2.ZERO)
	f.angulo = f.desde().angle() + PI / 2.0
	while f.fin == "":
		await process_frame
	while p._despedida == null:
		await process_frame
	p._despedida._t = 5.6
	await _guardar(carpeta, "22-final-1", 3)
	p._despedida._t = 12.0  # ya entero
	await _guardar(carpeta, "22-final-2", 20)
	p._despedida.cerrar()
	await _guardar(carpeta, "22-final-3", 90)
	p.queue_free()
	await process_frame
	Nivel.n = antes

func _de_paseo(carpeta: String) -> void:
	Ajustes.facil = false
	Ajustes.paseo = true
	Ajustes.aplicar()
	var menu: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(menu)
	menu._pantalla = menu._abrir_destinos
	menu._rehacer()
	await _guardar(carpeta, "23-paseo-menu", 5)
	menu.queue_free()
	await process_frame
	var p: Node = load("res://scenes/mision.tscn").instantiate()
	root.add_child(p)
	await _guardar(carpeta, "23-paseo-aviso", 20)
	p._hud.aviso("", 0.0)
	var f: FisicaCohete = p._cohete.fisica
	_soltar(f, 300.0, 1.0, Vector2(0, -70))
	await _guardar(carpeta, "23-paseo-vuela", 60)
	while f.fin == "":
		await process_frame
	await _guardar(carpeta, "23-paseo-fin", 230)
	p.queue_free()
	await process_frame
	Ajustes.paseo = false
	Ajustes.aplicar()

## La misión elegida, junto a su baliza: antes, al posarse lejos y al acertar.
func _mision_cerca(carpeta: String) -> void:
	var p: Node = load("res://scenes/mision.tscn").instantiate()
	root.add_child(p)
	await _guardar(carpeta, "14-aviso", 5)
	p._hud.aviso("", 0.0)
	var f: FisicaCohete = p._cohete.fisica
	var l := Nivel.destino()
	var e := f.encargo
	if e.tipo == Encargo.SATELITE:
		f.en_plataforma = false
		f.pos = l.centro(0.0) + Vector2.from_angle(l.centro(0.0).angle() + PI) * (l.radio + 420.0)
		f.vel = (f.pos - l.centro(0.0)).normalized().orthogonal() * sqrt(l.mu())
		f.angulo = f.vel.angle() + PI / 2.0
		await _guardar(carpeta, "14-orbita", 100)
		while e.estado == Encargo.PENDIENTE:
			await process_frame
		f.vel *= 0.8
		await _guardar(carpeta, "14-suelto", 330)
	for lejos: float in [260.0, 40.0]:
		if f.fin != "":
			p._seguir()
		p._hud.aviso("", 0.0)
		var u := Vector2.from_angle(e.ang + lejos / l.radio)
		f.en_plataforma = false
		f.pos = l.centro(f.t) + u * (l.radio + 62.0)
		f.angulo = u.angle() + PI / 2.0
		f.vel = l.vel(f.t) - u * 2.0
		f.combustible = 330.0
		await _guardar(carpeta, "14-mision-%d" % int(lejos), 35)
		while f.fin == "":
			await process_frame
		await _guardar(carpeta, "14-fin-%d" % int(lejos), 230)
	p.queue_free()
	await process_frame

## Con un vuelo grabado que va un poco por delante.
func _con_fantasma(carpeta: String) -> void:
	for alto: float in [260.0, 5000.0]:
		var p: Node = load("res://scenes/mision.tscn").instantiate()
		root.add_child(p)
		p._hud.aviso("", 0.0)
		var f: FisicaCohete = p._cohete.fisica
		var g := Fantasma.new()
		g.nave = 1
		for i in 300:
			var t := i * Fantasma.CADA
			g.datos.append_array([90.0 + (t - 10.0) * 14.0 + alto * 0.1, -(RT + alto * 1.1 + 70.0 + (t - 10.0) * 90.0), 0.2, 1.0])
		p._mundo.poner_fantasma(g)
		f.en_plataforma = false
		f.t = 10.0
		f.pos = Vector2(0, -(RT + alto))
		f.vel = Vector2(0, -90)
		f.angulo = 0.05
		await _guardar(carpeta, "15-fantasma-%d" % int(alto), 30)
		p.queue_free()
		await process_frame

## Nave suelta a `alt` metros sobre el polo de la Luna que mira a la Tierra.
func _soltar(f: FisicaCohete, alt: float, angulo: float, vel: Vector2) -> void:
	var c := Nivel.destino().centro(0.0)
	f.en_plataforma = false
	f.pos = c - c.normalized() * (Nivel.destino().radio + FisicaCohete.MITAD_NAVE + alt)
	f.h = f.pos.length() - RT
	f.vel = vel
	f.angulo = angulo
	f.combustible = 300.0

func _guardar(carpeta: String, nombre: String, fotogramas: int) -> void:
	for i in fotogramas:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [carpeta, nombre])

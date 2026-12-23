extends SceneTree
## Los idiomas: que a la tabla no le falte ni le sobre nada, que se elija el que
## toca según el aparato, que se pueda cambiar desde el menú y que en todos ellos
## los textos quepan en la pantalla, sin pisarse, en apaisado, vertical y móvil.
## Uso: godot --headless --path . --script tests/test_idiomas.gd

## Tamaño en píxeles y si es táctil.
const PANTALLAS := {"apaisado": [Vector2i(1280, 720), false], "móvil apaisado": [Vector2i(1560, 720), true],
	"móvil": [Vector2i(720, 1560), true], "móvil muy largo": [Vector2i(720, 1720), true],
	"tableta": [Vector2i(960, 1280), true], "tableta apaisada": [Vector2i(1280, 960), true],
	"tableta 16:10": [Vector2i(1280, 800), true], "plegable": [Vector2i(1200, 1033), true],
	"plegable de pie": [Vector2i(1033, 1200), true], "cuadrada": [Vector2i(1000, 1000), true],
	"ventana cuadrada": [Vector2i(1000, 960), false], "ventana de pie": [Vector2i(700, 1000), false]}

var _fallos := 0
var _mirados := 0

func _initialize() -> void:
	Ajustes.fichero = "user://ajustes_prueba_idiomas.cfg"
	Records.fichero = "user://records_prueba_idiomas.cfg"
	Fantasma.carpeta = "user://fantasmas_prueba_idiomas"
	Album.carpeta = "user://album_prueba_idiomas"
	Diario.fichero = "user://diario_prueba_idiomas.dat"
	Postal.fichero = "user://postales_prueba_idiomas.cfg"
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

func _pasan(n: int) -> void:
	for i in n:
		await process_frame

func _todo() -> void:
	await process_frame
	Ajustes.cargar()
	_tabla()
	_del_aparato()
	await _elegir()
	await _caben()
	_limpiar()
	print("--- %s ---" % ("SIN FALLOS" if _fallos == 0 else "%d FALLOS" % _fallos))
	quit(1 if _fallos > 0 else 0)

## Los huecos de un texto (%d, %s, {dia}) en su orden, y luego los «%%».
func _huecos(texto: String) -> PackedStringArray:
	var re := RegEx.create_from_string("%%|%[ds]|\\{\\w+\\}")
	var h := PackedStringArray()
	for m in re.search_all(texto):
		if m.get_string() != "%%":
			h.append(m.get_string())
	for i in texto.count("%%"):
		h.append("%%")
	if texto.contains("{"):
		h.sort()  # estos llevan nombre: da igual el orden
	return h

func _tabla() -> void:
	_check(Idioma.LISTA.size() == Textos.COLUMNAS.size() + 1 and Idioma.LISTA.all(
		func(l: Array) -> bool: return l[0] == "es" or l[0] in Textos.COLUMNAS), "los %d idiomas tienen su columna" % Idioma.LISTA.size())
	var mal := []
	for clave: String in Textos.TABLA:
		var fila: Array = Textos.TABLA[clave]
		if fila.size() != Textos.COLUMNAS.size():
			mal.append(clave)
			continue
		for texto: String in fila:
			if texto.strip_edges() == "" or _huecos(texto) != _huecos(clave):
				mal.append("%s -> %s" % [clave, texto])
	_check(mal.is_empty(), "%d textos, completos y con los mismos huecos %s" % [Textos.TABLA.size(), mal if not mal.is_empty() else ""])
	var codigo := ""
	for f in DirAccess.get_files_at("res://scripts"):
		if f.ends_with(".gd") and f != "textos.gd":
			codigo += FileAccess.get_file_as_string("res://scripts/" + f)
	var faltan := []
	for m in RegEx.create_from_string('Idioma\\.t\\("((?:[^"\\\\]|\\\\.)*)"').search_all(codigo):
		var clave := m.get_string(1).c_unescape()
		if not Textos.TABLA.has(clave):
			faltan.append(clave)
	for m in RegEx.create_from_string('Paisaje\\.texto\\("((?:[^"\\\\]|\\\\.)*)",\\s*"((?:[^"\\\\]|\\\\.)*)"').search_all(codigo):
		for i: int in [1, 2]:
			if not Textos.TABLA.has(m.get_string(i).c_unescape()):
				faltan.append(m.get_string(i))
	for d in Fiesta.DIAS:
		if not Textos.TABLA.has(d["texto"]):
			faltan.append(d["texto"])
	_check(faltan.is_empty(), "ninguno de los del código se queda sin traducir %s" % [faltan if not faltan.is_empty() else ""])
	var sobran := []
	for clave: String in Textos.TABLA:
		if not codigo.contains('"%s"' % clave.replace("\n", "\\n")):
			sobran.append(clave)
	_check(sobran.is_empty(), "ni sobra ninguno %s" % [sobran if not sobran.is_empty() else ""])

func _del_aparato() -> void:
	var casos := {"es_ES": "es", "es-MX": "es", "en_US": "en", "fr_CA": "fr", "de_AT": "de", "it": "it", "pt_BR": "pt",
		"ca_ES": "ca", "eu_ES": "eu", "gl_ES": "gl", "ca_ES_VALENCIA": "ca", "ast_ES": "es", "oc_FR": "fr", "qu_PE": "es",
		"ca_AD": "ca", "zh_Hans_CN": "en", "ja_JP": "en", "nl_NL": "en", "C": "en", "": "en"}
	var mal := []
	for local: String in casos:
		if Idioma.para(local) != casos[local]:
			mal.append("%s -> %s" % [local, Idioma.para(local)])
	_check(mal.is_empty(), "manda el idioma del aparato; si no lo hay, su país; y si no, inglés %s" % [mal if not mal.is_empty() else ""])
	for local: String in ["fr_FR", "ja_JP"]:
		TranslationServer.set_locale(local)
		Ajustes.cargar()
		_check(Idioma.actual == ("fr" if local == "fr_FR" else "en") and Ajustes.idioma == "", "un aparato en %s arranca en %s" % [local, Idioma.nombre()])
	Ajustes.idioma = "eu"
	Ajustes.guardar()
	Ajustes.idioma = ""
	Ajustes.cargar()
	_check(Idioma.actual == "eu", "pero si se elige uno, se queda")
	Ajustes.idioma = ""
	Ajustes.guardar()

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

func _boton(m: Node, texto: String) -> Button:
	for b: Button in m.find_children("*", "Button", true, false):
		if b.text == texto and b.is_visible_in_tree():
			return b
	return null

## Desde el menú y desde AJUSTES.
func _elegir() -> void:
	TranslationServer.set_locale("ja_JP")
	Ajustes.cargar()
	var m: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	await _pasan(3)
	_check(_foco() == "PLAY" and _boton(m, "ENGLISH") != null, "en un aparato en japonés, el menú sale en inglés")
	_boton(m, "ENGLISH").pressed.emit()
	await _pasan(3)
	_check(_foco() == "AUTOMATIC (ENGLISH)", "el idioma se abre desde el menú (%s)" % _foco())
	_boton(m, "GALEGO").pressed.emit()
	await _pasan(3)
	_check(Ajustes.idioma == "gl" and _foco() == "XOGAR" and _boton(m, "GALEGO") != null, "elegir uno lo cambia al momento (%s)" % _foco())
	_boton(m, "GALEGO").pressed.emit()
	await _pasan(3)
	_check(_foco() == "GALEGO", "y se abre con el puesto elegido")
	await _tecla(KEY_ESCAPE)
	await _pasan(2)
	_check(_foco() == "XOGAR", "Esc vuelve al menú (%s)" % _foco())
	_boton(m, "GALEGO").pressed.emit()
	await _pasan(3)
	_boton(m, "%s (ENGLISH)" % Idioma.t("AUTOMÁTICO")).pressed.emit()
	await _pasan(3)
	_check(Ajustes.idioma == "" and Idioma.actual == "en" and _foco() == "PLAY", "y AUTOMÁTICO lo devuelve al del aparato (%s)" % _foco())
	m.queue_free()
	await _pasan(2)

## Lo que se sale de la pantalla o se pisa con otra cosa.
func _mal(donde: Node) -> Array:
	var vp := Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(1.0)
	var cosas := []
	var mal := []
	for c: Control in donde.find_children("*", "Control", true, false):
		if not (c is Label or c is Button) or not c.is_visible_in_tree() or not c.get_canvas_layer_node().visible:
			continue
		var como: String = c.text if c.text != "" else c.tooltip_text
		if como == "":
			como = c.accessibility_name  # los iconos
		if como == "":
			continue
		if c is Valor and c.aprieta < 0.68:
			mal.append("«%s» se queda en nada (%.2f)" % [como, c.aprieta])
		var r := c.get_global_rect()
		if c is Label:  # lo que ocupan las letras, no la columna
			var ancho: float = c.get_minimum_size().x * c.get_global_transform().get_scale().x
			r = Rect2(r.get_center().x - ancho * 0.5, r.position.y, ancho, r.size.y)
		_mirados += 1
		if not vp.encloses(r):
			mal.append("se sale «%s» %s" % [como.left(50), r])
		for otra: Array in cosas:
			if otra[1].grow(-1.5).intersects(r.grow(-1.5)):
				mal.append("«%s» pisa «%s»" % [como.left(40), otra[0].left(40)])
		cosas.append([como, r])
	return mal

func _menus(donde: Array) -> void:
	var m: Node = load("res://scenes/menu.tscn").instantiate()
	root.add_child(m)
	await _pasan(2)
	donde.append_array(_mal(m).map(func(x: String) -> String: return "menú: " + x))
	Ajustes.abierto = true  # con todo lo que puede llegar a tener, y cada día señalado
	for d in Fiesta.DIAS:
		Momento.fijo["fecha"] = d["de"]
		m._rehacer()
		await _pasan(1)
		donde.append_array(_mal(m).map(func(x: String) -> String: return "menú lleno: " + x))
	Momento.fijo["fecha"] = 301
	Ajustes.abierto = false
	Ajustes.aprendido = false
	for pantalla: String in ["jugar", "abrir_destinos", "abrir_reto", "abrir_viaje", "abrir_duelo", "abrir_logros", "abrir_cuaderno", "abrir_hangar", "abrir_ayuda", "abrir_ajustes", "abrir_idiomas",
			"abrir_album", "abrir_foto", "abrir_accesibilidad", "abrir_acerca", "abrir_licencias", "abrir_historias", "abrir_postales", "abrir_diario", "abrir_planeta"]:
		var veces: int = {"abrir_destinos": 6, "abrir_hangar": 5, "abrir_viaje": 5, "abrir_logros": Logros.LISTA.size(), "abrir_cuaderno": Hallazgo.LISTA.size(), "abrir_album": 3, "abrir_historias": 12, "abrir_postales": 2, "abrir_diario": 2, "abrir_planeta": 12}.get(pantalla, 1)
		for k in veces:
			if pantalla == "abrir_destinos":
				Nivel.n = [0, 3, 11, 9, 7, 10][k]
				Ajustes.abierto = k == 5
				Ajustes.paseo = k >= 4
				Nivel.elegido = ([Encargo.LIBRE] + Nivel.encargos())[k % (Nivel.encargos().size() + 1)]
				Ajustes.pistas = k % 3
				Ajustes.facil = k % 2 == 0
			elif pantalla == "abrir_viaje":
				Ajustes.nave = k
				if k > 2:
					Records.apuntar_viaje(k - 2, 1234)
			elif pantalla == "abrir_hangar":
				Ajustes.nave = k % Naves.LISTA.size()
				Ajustes.llama = (k + 1) % Naves.LLAMAS.size()
				Ajustes.estela = (k + 1) % Naves.ESTELAS.size()
				Ajustes.estilo = (k * 3 + 1) % Estilos.LISTA.size()
				Ajustes.bandera = k + 3
				Ajustes.tela = k + 1
				Records.apuntar_hallazgo("sonda" if k > 2 else "medusas")
				Ajustes.pasajero = k if Pasajero.hay(k) else 0
			elif pantalla == "abrir_historias":
				Ajustes.abierto = true  # con el último mundo
				if k == 0:
					for d in Nivel.LISTA:
						Records.apuntar(d["nombre"], 900, 3, 100.0)
			elif pantalla == "abrir_postales" and k == 1:
				for d: int in [1, 6, 7, 11, 8]:
					Postal.recibir(_postal(d))
			elif pantalla == "abrir_diario":
				Diario.borrar()
				for i in k * 200:
					Diario.apuntar({"mundo": i % 12, "modo": "", "fin": ["aterrizado", "chocado", "perdido", "dejado"][i % 4], "t": 80.0})
			elif pantalla == "abrir_planeta":
				Ajustes.abierto = true
				Ajustes.planeta = k > 0
				Ajustes.estilo = k % 2
				Ajustes.mio = {"nombre": 7 * k, "flora": k, "color": k, "cielo": k % 8, "vuela": k % 7}
			elif pantalla == "abrir_cuaderno" and k % 2 == 0:
				Records.apuntar_hallazgo(Hallazgo.LISTA[k]["clave"])
			m._pantalla = Callable(m, "_" + pantalla)
			m._rehacer()
			await _pasan(2)
			if pantalla == "abrir_planeta" and m._encima == null:
				await _pasan(3)
			if pantalla == "abrir_postales" and k == 1:
				_boton(m, Idioma.t("PEGAR POSTAL")).pressed.emit()  # sin nada copiado: el aviso
				await _pasan(1)
			if pantalla in ["abrir_logros", "abrir_cuaderno", "abrir_album", "abrir_historias"]:
				(m._encima.find_children("*", "Button", true, false)[k] as Button).grab_focus()
				await _pasan(1)
			donde.append_array(_mal(m).map(func(x: String) -> String: return pantalla + ": " + x))
		Ajustes.abierto = false
		Ajustes.paseo = false
		Ajustes.planeta = false
		Ajustes.estilo = 0
	m._dejar_planeta()
	await _pasan(2)
	Nivel.n = 0
	Nivel.elegido = Encargo.LIBRE
	Ajustes.nave = 0
	Ajustes.llama = 0
	Ajustes.estela = 0
	Ajustes.bandera = 0
	Ajustes.tela = 0
	Ajustes.pasajero = 0
	Ajustes.estilo = 0
	Ajustes.facil = false
	Ajustes.pistas = Ajustes.JUSTAS
	m.queue_free()
	await _pasan(2)

## Una postal cualquiera a un destino.
var _postales := {}

func _postal(d: int) -> Dictionary:
	if not _postales.has(d):
		var suyo := Nivel.n
		Nivel.n = d
		Nivel.nueva_partida(40 + d)
		var f := FisicaCohete.new()
		f.encargo = Nivel.encargo
		var v := Fantasma.new()
		v.semilla = Nivel.semilla
		for i in 1234:
			f.t = i * 0.1
			f.pos.y -= 10.0
			v.apuntar(f)
		f.puntos = 12345
		_postales[d] = Postal.leer(Postal.escribir(v, f))
		Nivel.n = suyo
	return _postales[d]

## Los finales posibles, sin volar: se pone el resultado y se enseña.
func _mision(donde: Array) -> void:
	for k in 18:  # 12 y 13, de paseo; 14, el último mundo; de 15 en adelante, postales
		Records._c = null
		if FileAccess.file_exists(Records.fichero):
			DirAccess.remove_absolute(Records.fichero)
		Nivel.n = 3 if k < 7 else 0
		if k >= 12:
			Nivel.n = 7 if k < 14 else Nivel.SECRETO
			Ajustes.paseo = k < 14
			Ajustes.aplicar()
		elif k >= 9:
			Viaje.empezar()
		Nivel.elegido = Encargo.LIBRE
		if k in [1, 2, 3, 4]:
			Nivel.elegido = [Encargo.MUESTRA, Encargo.RESCATE, Encargo.CORREO, Encargo.CARGA][k - 1]
		if k == 6:
			Reto.empezar()
		elif k in [7, 8]:
			Tutorial.empezar()
		elif k >= 15:
			Postal.empezar(_postal(1 if k < 17 else 7))
		var p: Node = load("res://scenes/mision.tscn").instantiate()
		root.add_child(p)
		await _pasan(3)
		p._pausar(true)
		await _pasan(2)
		donde.append_array(_mal(p._overlay).map(func(x: String) -> String: return "pausa: " + x))
		p._pausar(false)
		p.set_process(false)
		p._cohete.set_physics_process(false)
		var f: FisicaCohete = p._cohete.fisica
		p._estado = "fin"
		f.fin = "aterrizado"
		f.golpe = 27.0
		f.en_plataforma = false
		f.pos = Nivel.destino().centro(0.0) + Vector2.UP * (Nivel.destino().radio + FisicaCohete.MITAD_NAVE)
		f.nota = 2
		for i in 40:  # para que se ofrezca la repetición
			f.t = i * 0.1
			p._rollo.apuntar(f)
		f.puntos = 1234
		f.t = 218.4
		f.bono = 1.5
		f.premio = 5
		f.combustible = 90.0
		if Nivel.astros.size() > 2:
			f.visitadas.append(Nivel.astros[2])
		match k:
			0, 8, 10, 13, 16:
				f.fin = "chocado"
				f.motivo_fin = Idioma.t(FisicaCohete.VOLCADA) + " (%d m/s)" % 62
			2: f.encargo.estado = Encargo.HECHO
			4:  # con todo lo que puede sumar puntos a la vez
				f.encargo.estado = Encargo.CUMPLIDO
				f.nota = 3
				f.puntos = 12345
				f.repostajes = 1
				if f.clima != null:
					f.clima.cazadas = 5
			3:  # y a punto de abrir algo, con la mejor frase
				for i in 2:
					Records.apuntar(Nivel.LISTA[i]["nombre"], 100, 1, 90.0)
			5:
				f.vuelta = true
				f.nota = 3
		if k in [10, 11]:  # con un viaje mejor hecho antes
			Records.apuntar_viaje(12, 3000)
			Viaje.mundos = 2
		if k == 14:
			p._final()
			await _pasan(8)  # se encoge en los primeros fotogramas
			p._despedida.adelantar()
			await _pasan(3)
			var libre: float = p._despedida._seguir.position.y
			if p._despedida.abajo > libre + 4.0:
				donde.append("despedida: el texto llega a %d y la opción empieza en %d" % [p._despedida.abajo, libre])
			p._despedida.cerrar()
		else:
			if k == 0:  # con el consejo más largo
				for i in 3:
					Diario.apuntar({"mundo": Nivel.n, "modo": "", "fin": "chocado", "t": 80.0})
				f.golpe = 5.0
				f.tocando = true
				p._leccion._lado = 90.0
			p._fin()
		await _pasan(2)
		donde.append_array(_mal(p._overlay).map(func(x: String) -> String: return "final %d: " % k + x))
		if k in [0, 3, 9, 15]:
			p._repetir()
			await _pasan(2)
			for pie: bool in [false, true]:
				p._moviola._pie.visible = pie
				p._moviola._botones.visible = not pie
				p._moviola._rotulo.visible = not pie
				p._moviola._aviso.text = "" if pie else Idioma.t("No se ha podido guardar")
				await _pasan(1)
				donde.append_array(_mal(p._moviola).map(func(x: String) -> String: return "repetición %d: " % k + x))
			p._moviola.cerrar()
		Reto.acabar()
		Postal.acabar()
		Tutorial.acabar()
		Viaje.acabar()
		Ajustes.paseo = false
		Ajustes.aplicar()
		p.queue_free()
		await _pasan(2)
	Nivel.n = 0
	Nivel.elegido = Encargo.LIBRE
	Pareja.empezar()
	var d: Node = load("res://scenes/duelo.tscn").instantiate()
	root.add_child(d)
	await _pasan(2)
	d._pausar(true)
	await _pasan(2)
	donde.append_array(_mal(d._encima).map(func(x: String) -> String: return "dos, pausa: " + x))
	d._pausar(false)
	d._resultado()
	await _pasan(2)
	donde.append_array(_mal(d._encima).map(func(x: String) -> String: return "dos, final: " + x))
	d.queue_free()
	await _pasan(2)
	Pareja.acabar()

func _caben() -> void:
	Idioma.faltan = {}
	for pantalla: String in PANTALLAS:
		root.size = PANTALLAS[pantalla][0]
		Input.emulate_touch_from_mouse = PANTALLAS[pantalla][1]
		await _pasan(2)
		for l: Array in Idioma.LISTA:
			Ajustes.idioma = l[0]
			Idioma.aplicar()
			var mal := []
			await _menus(mal)
			await _mision(mal)
			var uno := {}
			for x: String in mal:
				uno[x] = true
			_check(mal.is_empty(), "%s, %s %s: todo cabe%s" % [pantalla, l[1], root.get_visible_rect().size, "" if mal.is_empty() else "\n      " + "\n      ".join(PackedStringArray(uno.keys()))])
	Ajustes.grande = true
	for pantalla: String in ["apaisado", "móvil apaisado", "móvil", "plegable", "ventana de pie"]:
		root.size = PANTALLAS[pantalla][0]
		Input.emulate_touch_from_mouse = PANTALLAS[pantalla][1]
		await _pasan(2)
		for l: String in ["es", "de", "eu"]:
			Ajustes.idioma = l
			Idioma.aplicar()
			var mal := []
			await _menus(mal)
			await _mision(mal)
			_check(mal.is_empty(), "%s, %s, con el texto grande: todo cabe%s" % [pantalla, l, "" if mal.is_empty() else "\n      " + "\n      ".join(PackedStringArray(mal.slice(0, 12)))])
	Ajustes.grande = false
	_check(_mirados > 5000, "%d textos mirados" % _mirados)
	_check(Idioma.faltan.is_empty(), "y ninguno sin traducir %s" % [Idioma.faltan.keys() if not Idioma.faltan.is_empty() else ""])
	Input.emulate_touch_from_mouse = false
	Ajustes.idioma = ""
	Idioma.aplicar()

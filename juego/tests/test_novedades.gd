extends SceneTree
## Naves con carácter, clima, viaje largo, logros y la repetición con su foto.
## Uso: godot --headless --fixed-fps 60 --path . --script tests/test_novedades.gd

const Piloto := preload("res://tests/piloto.gd")
const DT := 1.0 / 60.0
const RT := FisicaCohete.R_JUEGO_T + FisicaCohete.MITAD_NAVE

var _fallos := 0

func _initialize() -> void:
	Ajustes.fichero = "user://ajustes_prueba_novedades.cfg"
	Records.fichero = "user://records_prueba_novedades.cfg"
	Diario.fichero = "user://diario_prueba.dat"
	Fantasma.carpeta = "user://fantasmas_prueba_novedades"
	Foto.carpeta = "user://fotos_prueba"
	_todo()

func _limpiar() -> void:
	for f: String in [Ajustes.fichero, Records.fichero]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	for c: String in [Fantasma.carpeta, Foto.carpeta]:
		if DirAccess.dir_exists_absolute(c):
			for f in DirAccess.get_files_at(c):
				DirAccess.remove_absolute("%s/%s" % [c, f])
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
	Ajustes.abierto = true
	Ajustes.guardar()
	Idioma.aplicar()
	_naves()
	_clima()
	_viaje()
	_logros()
	await _mision_clima()
	await _mision_viaje()
	await _repeticion()
	Ajustes.nave = 0
	Ajustes.aplicar()
	_limpiar()
	print("--- %s ---" % ("SIN FALLOS" if _fallos == 0 else "%d FALLOS" % _fallos))
	quit(1 if _fallos > 0 else 0)

func _nave(destino := 0, semilla := 5) -> FisicaCohete:
	Nivel.n = destino
	Nivel.elegido = Encargo.LIBRE
	Nivel.nueva_partida(semilla)
	var f := FisicaCohete.new()
	f.encargo = Nivel.encargo
	return f

func _suelta(f: FisicaCohete, alto: float, vel: Vector2) -> void:
	f.en_plataforma = false
	f.pos = Vector2(0, -(RT + alto))
	f.h = alto
	f.vel = vel

func _naves() -> void:
	print("-- naves")
	var medidas := []
	for i in Naves.LISTA.size():
		Ajustes.nave = i
		Ajustes.aplicar()
		var f := _nave()
		for k in 180:
			f.paso(DT, true, 0.0)
		var gasta := 1.0 - f.combustible / FisicaCohete.M_COMB_INI
		var g := _nave()
		_suelta(g, 9000.0, Vector2(0, -100))
		for k in 30:
			g.paso(DT, false, 1.0)
		medidas.append([f.vel.length(), 3.0 / gasta, g.omega, FisicaCohete.v_chocar])
	var c: Array = medidas[0]
	_check(is_equal_approx(FisicaCohete.EMPUJE, Naves.LISTA[0]["empuje"]) and is_equal_approx(FisicaCohete.T_MOTOR, Naves.LISTA[0]["motor"])
		and c[3] == 35.0, "la clásica vuela como siempre")
	_check(medidas[1][0] > c[0] and medidas[1][1] < c[1] and medidas[1][3] < c[3], "la sonda acelera más, con menos depósito y menos aguante")
	_check(medidas[2][1] > c[1] * 1.3 and medidas[2][2] < c[2] and medidas[2][0] < c[0], "la de tres etapas dura mucho más y es más lenta en todo")
	_check(medidas[3][2] > c[2] and medidas[3][3] < c[3], "el lápiz gira más y aguanta menos")
	_check(medidas[4][3] > c[3] and medidas[4][0] < c[0], "el farolillo aguanta más y acelera menos (%s)" % [medidas[4]])
	var fichas := {}
	for i in Naves.LISTA.size():
		var ficha := Naves.ficha(i)
		fichas[str(ficha)] = true
		_check(ficha.all(func(d: Array) -> bool: return d[1] >= 1 and d[1] <= 5), "%s: %s" % [Naves.LISTA[i]["nombre"], ficha])
	_check(fichas.size() == Naves.LISTA.size(), "no hay dos fichas iguales")
	Ajustes.nave = 1
	Ajustes.aplicar()
	Reto.empezar()
	_check(FisicaCohete.empuje_max == FisicaCohete.EMPUJE and FisicaCohete.v_chocar == 35.0, "en el reto del día todas vuelan igual")
	Reto.acabar()
	_check(FisicaCohete.empuje_max == 37.0, "y al acabar, cada una como es")
	Tutorial.empezar()
	_check(FisicaCohete.empuje_max == FisicaCohete.EMPUJE, "en las prácticas también")
	Tutorial.acabar()
	Ajustes.nave = 0
	Ajustes.aplicar()

func _clima() -> void:
	print("-- clima")
	var hubo := {"viento": 0, "tormenta": 0, "lluvia": 0, "nada": 0}
	for i in 400:
		var c := Clima.new(1000 + i)
		hubo["viento"] += int(c.viento != 0.0)
		hubo["tormenta"] += int(is_finite(c.tormenta))
		hubo["lluvia"] += int(is_finite(c.lluvia))
		hubo["nada"] += int(not c.hay())
	_check(hubo.values().all(func(n: int) -> bool: return n > 50 and n < 200), "sale de todo, y a veces nada: %s de 400" % hubo)
	_check(Clima.new(77).viento == Clima.new(77).viento and Clima.new(77).tormenta == Clima.new(77).tormenta, "el mismo sorteo trae el mismo tiempo")
	Reto.empezar()
	Nivel.nueva_partida()
	_check(Nivel.clima == null, "el reto del día no tiene clima")
	Reto.acabar()
	# viento: aparta al subir, y la línea de puntos lo sabe
	var con := _nave()
	con.clima = Clima.new()
	con.clima.viento = 4.0
	var sin := _nave()
	for i in 60 * 14:
		con.paso(DT, true, 0.0)
		sin.paso(DT, true, 0.0)
	_check(con.pos.x > sin.pos.x + 100.0 and con.pos.x < sin.pos.x + 1200.0, "el viento aparta la nave %d m en 14 s" % roundi(con.pos.x - sin.pos.x))
	_check(con.clima.empuja(con.pos, 6000.0, 10.0) == Vector2.ZERO and con.clima.empuja(con.pos, 10.0, 50.0).length() < 0.01, "arriba no hay, y al rato amaina")
	var quieta := _nave()
	quieta.clima = con.clima
	for i in 120:
		quieta.paso(DT, false, 0.0)
	_check(quieta.en_plataforma and quieta.pos.x == 0.0, "no mueve la nave posada")
	# tormenta: avisa, dura lo suyo y apaga la línea
	var f := _nave()
	_suelta(f, 7000.0, Vector2(0, -300))
	f.t = 10.0
	f.clima = Clima.new()
	f.clima.tormenta = 15.0
	var avisa := -1.0
	var pasa := -1.0
	while f.t < 26.0 and f.fin == "":
		f.paso(DT, false, 0.0)
		if avisa < 0.0 and "tormenta" in f.clima.novedades:
			avisa = f.t
		if pasa < 0.0 and "despejado" in f.clima.novedades:
			pasa = f.t
	_check(avisa > 12.0 and avisa < 13.0 and absf(pasa - 23.0) < 0.1 and f.clima.pasada, "la tormenta se anuncia antes y dura %d s" % int(Clima.T_TORMENTA))
	_check(f.clima.a_ciegas(16.0) and not f.clima.a_ciegas(14.0) and not f.clima.a_ciegas(23.5), "solo ciega mientras dura")
	f = _nave()
	f.en_plataforma = false
	f.pos = Nivel.destino().centro(0.0) + Vector2.UP * 1500.0
	f.clima = Clima.new()
	f.clima.tormenta = 1.0
	for i in 60:
		f.paso(DT, false, 0.0)
	_check(not is_finite(f.clima.tormenta), "llegando ya al destino no hay tormenta")
	# lluvia: sin hacer nada cae alguna; yendo a por ellas, casi todas
	for va: bool in [false, true]:
		var cazadas := []
		for k in 6:
			f = _nave(0, 20 + k)
			_suelta(f, 5000.0, Vector2(40.0 * (k - 2), -330))
			f.t = 12.0
			f.clima = Clima.new(900 + k)
			f.clima.viento = 0.0
			f.clima.tormenta = INF
			f.clima.lluvia = 12.0
			while f.t < 30.0 and f.fin == "":
				var giro := 0.0
				var motor := false
				if va:
					for e in f.clima.estrellas:
						var hacia := e.pos - f.pos
						if e.cazada < 0.0 and hacia.dot(f.vel) > 0.0:
							var rel := f.vel - e.vel
							var pasa_a := rel.normalized().orthogonal() * rel.normalized().orthogonal().dot(hacia)
							if pasa_a.length() > 60.0:
								var falta := wrapf(pasa_a.angle() + PI / 2.0 - f.angulo - f.omega * 0.15, -PI, PI)
								giro = signf(falta) if absf(falta) > 0.05 else 0.0
								motor = absf(falta) < 0.4
							break
				f.paso(DT, motor, giro)
			cazadas.append(f.clima.cazadas)
		cazadas.sort()
		_check(cazadas[2] >= (Logros.CAZADAS if va else 1) and (va or cazadas[-1] <= 5), "%s se cazan %s de %d" % ["yendo a por ellas" if va else "sin tocar nada", cazadas, Clima.N_ESTRELLAS])
	f = _nave()
	f.clima = Clima.new()
	f.clima.cazadas = 4
	_posar(f, 8.0)
	_check(f.fin == "aterrizado" and f.puntos >= 100 * f.nota + 4 * Clima.PREMIO, "y suman puntos al llegar (%d)" % f.puntos)

## La deja caer de pie sobre el destino.
func _posar(f: FisicaCohete, v: float) -> void:
	var l := Nivel.destino()
	var u := Vector2.from_angle((-l.centro(f.t)).angle() + 0.05)
	f.en_plataforma = false
	f.pos = l.centro(f.t) + u * (l.radio + FisicaCohete.MITAD_NAVE + 1.0)
	f.vel = l.vel(f.t) - u * v
	f.angulo = u.angle() + PI / 2.0
	f.omega = 0.0
	for i in 600:
		if f.fin != "":
			return
		f.paso(DT, false, 0.0)

func _viaje() -> void:
	print("-- viaje largo")
	var suyo := Nivel.n
	seed(3)
	Viaje.empezar()
	_check(Viaje.activo and Viaje.etapa == 0 and Nivel.n == 0, "empieza yendo a la Luna")
	var junta := []
	for k in 14:
		Nivel.nueva_partida()
		if k > 0:
			for i in range(1, Nivel.astros.size()):
				for j in range(i + 1, Nivel.astros.size()):
					var a := Nivel.astros[i]
					var b := Nivel.astros[j]
					if a.centro(0.0).distance_to(b.centro(0.0)) < a.campo + b.campo:
						junta.append("%d: %s y %s" % [k, a.nombre, b.nombre])
			for a in Nivel.astros.slice(1):
				if a.dist - a.campo < FisicaCohete.R_JUEGO_T + 800.0 or a.dist + a.campo > FisicaCohete.R_JUEGO_T + FisicaCohete.H_PERDIDA:
					junta.append("%d: %s a %d m" % [k, a.nombre, int(a.dist)])
			for o in Nivel.obstaculos:
				if o.padre == null and Viaje.origen.centro(0.0).distance_to(o.centro(0.0)) < Viaje.origen.radio + 300.0:
					junta.append("%d: roca sobre la salida" % k)
		var f := FisicaCohete.new()
		if k > 0:
			f.colocar(Viaje.salida)
			if absf(f.altura(Viaje.origen)) > 1.0 or not f.en_plataforma:
				junta.append("%d: no sale posada (%.1f m)" % [k, f.altura(Viaje.origen)])
		_posar(f, 6.0)
		Viaje.llegar(f)
		Viaje.seguir()
	_check(junta.is_empty(), "catorce etapas: los campos no se pisan y se sale de donde se llegó %s" % [junta if not junta.is_empty() else ""])
	_check(Viaje.mundos == 14 and Records.viaje()["mundos"] == 14, "se cuentan los mundos y queda el récord")
	Viaje.acabar()
	_check(Nivel.n == suyo and not Viaje.activo, "al acabar vuelve el destino que había")
	_check(not Records.apuntar_viaje(13, 99999) and Records.apuntar_viaje(14, 99999), "manda lo lejos que se llega; luego, los puntos")
	# repostar
	Viaje.empezar()
	Nivel.nueva_partida(8)
	var f := FisicaCohete.new()
	f.repuesto = 0.5
	f.combustible = 100.0
	var luna := Nivel.astros[2]
	var u := Vector2.from_angle(1.0)
	for vez in 2:
		f.en_plataforma = false
		f.pos = luna.centro(0.0) + u * (luna.radio + 33.0)
		f.vel = Vector2.ZERO
		f.angulo = u.angle() + PI / 2.0
		for i in 120:
			f.paso(DT, false, 0.0)
	_check(f.en_plataforma and absf(f.combustible - 440.0) < 1.0 and f.visitadas.size() == 1, "una luna da medio depósito, y solo una vez")
	f = FisicaCohete.new()
	f.repuesto = 0.5
	f.combustible = 50.0
	f.en_plataforma = false
	f.pos.y -= 1.0
	for i in 120:
		f.paso(DT, false, 0.0)
	_check(f.en_plataforma and f.combustible == 50.0, "la Tierra no da nada")
	Viaje.acabar()
	# hasta dónde llega quien lo hace casi todo bien
	for para: bool in [false, true]:
		var llega := []
		for k in 3:
			seed(k)
			Viaje.empezar()
			while Viaje.etapa < 20:
				Nivel.nueva_partida()
				f = FisicaCohete.new()
				f.encargo = Nivel.encargo
				f.repuesto = Viaje.da_luna()
				if Viaje.etapa > 0:
					f.colocar(Viaje.salida)
				var p := Piloto.new(f)
				var ir := p.posarse if Viaje.etapa == 0 else p.saltar
				if (para and not ir.call(Nivel.astros[2])) or not ir.call(Nivel.destino()) or f.fin != "aterrizado":
					break
				Viaje.llegar(f)
				Viaje.seguir()
			llega.append(Viaje.mundos)
			Viaje.acabar()
		llega.sort()
		_check((llega[1] >= Logros.MUNDOS + 1 and llega[2] < 20) if para else (llega[1] >= 1 and llega[2] <= 4),
			"%s, un buen piloto llega a %s mundos" % ["parando en las lunas" if para else "sin parar", llega])

func _logros() -> void:
	print("-- logros")
	var claves := {}
	for l in Logros.LISTA:
		claves[l["clave"]] = true
	_check(claves.size() == 20, "son veinte, todos distintos")
	_limpiar()
	Ajustes.nave = 0
	var f := _nave()
	var l := Logros.new()
	_posar(f, 3.0)
	f.golpe = 4.0
	f.nota = 2
	f.combustible = 10.0
	f.t = 90.0
	var van := l.al_llegar(f, Ajustes.JUSTAS)
	_check("luna" in van and "pluma" in van and "gotas" in van and not "ojo" in van and not "prisa" in van and not "libro" in van, "posarse suave y seco en la Luna: %s" % [van])
	_check(l.al_llegar(f, Ajustes.JUSTAS).is_empty() and Logros.cuantos() == van.size(), "cada uno, una sola vez")
	f.combustible = 400.0
	f.t = 45.0
	f.nota = 3
	f.premio = 5
	f.clima = Clima.new()
	f.clima.pasada = true
	van = l.al_llegar(f, Ajustes.NINGUNA)
	_check(van.size() == 6 and ["libro", "diana", "ojo", "ahorro", "prisa", "ciegas"].all(func(c: String) -> bool: return c in van), "y los demás de la llegada: %s" % [van])
	f.vuelta = true
	f.repostajes = 1
	_check(not "vuelta" in l.al_llegar(f, 0), "volver repostando no vale")
	f.repostajes = 0
	_check("vuelta" in l.al_llegar(f, 0), "volver sin repostar, sí")
	f.vuelta = false
	for i in range(1, 5):
		Ajustes.nave = i
		van = l.al_llegar(f, 2)
	_check("naves" in van, "con las cinco naves")
	Ajustes.nave = 0
	for d in Nivel.LISTA:
		Records.apuntar(d["nombre"], 100, 1, 90.0)
	for e: String in [Encargo.CARGA, Encargo.SATELITE, Encargo.CORREO, Encargo.RESCATE]:
		Records.apuntar_encargo("X", e)
	van = l.al_llegar(f, 2)
	_check("atlas" in van and not "clases" in van, "los diez destinos")
	Records.apuntar_encargo("LA LUNA", Encargo.MUESTRA)
	for i in 3:
		Records.apuntar_reto(Reto.dia() - i)
	van = l.al_llegar(f, 2)
	_check("clases" in van and "racha" in van, "una misión de cada clase y tres días de reto")
	# en vuelo
	f = _nave(9)
	l = Logros.new()
	var pozo := Nivel.astros[2]
	f.en_plataforma = false
	f.pos = pozo.centro(0.0) + Vector2.UP * pozo.campo * 0.9
	van = l.mirar(f)
	f.pos = pozo.centro(0.0) + Vector2.UP * (pozo.campo + 50.0)
	_check(l.mirar(f).is_empty(), "rozar el campo del agujero negro no es escapar")
	f.pos = pozo.centro(0.0) + Vector2.UP * pozo.campo * 0.4
	l.mirar(f)
	f.pos = pozo.centro(0.0) + Vector2.UP * (pozo.campo + 50.0)
	_check("pozo" in l.mirar(f), "haber caído y salir, sí")
	f = _nave(1)
	l = Logros.new()
	var o := Nivel.obstaculos[0]
	f.en_plataforma = false
	f.pos = o.centro(0.0) + Vector2.UP * (o.radio + FisicaCohete.ANCHO_CASCO + 10.0)
	l.mirar(f)
	f.t = 2.0
	_check("pelos" in l.mirar(f), "pasar rozando una roca y contarlo")
	f = _nave(0)
	l = Logros.new()
	var m := Nivel.destino()
	f.en_plataforma = false
	f.pos = m.centro(0.0) + Vector2.UP * 1500.0
	f.vel = Vector2.RIGHT * sqrt(m.mu())
	van.clear()
	for i in 60 * 5:
		f.paso(DT, false, 0.0)
		van.append_array(l.mirar(f))
	_check("orbita" in van, "dar vueltas a un mundo")
	Viaje.empezar()
	Viaje.mundos = Logros.MUNDOS
	f = _nave(0)
	_posar(f, 9.0)
	_check("viaje" in l.al_llegar(f, 2), "el cuarto mundo del viaje largo")
	Viaje.acabar()

func _abrir() -> Node:
	var m: Node = load("res://scenes/mision.tscn").instantiate()
	root.add_child(m)
	current_scene = m
	return m

func _cerrar_escena() -> void:
	current_scene.queue_free()
	current_scene = null
	await _pasan(2)

func _mision_clima() -> void:
	print("-- clima en la misión")
	_limpiar()
	Nivel.n = 0
	Ajustes.pistas = Ajustes.TODAS
	var m := _abrir()
	await _pasan(2)
	_check(m._cohete.fisica.clima == null, "quien aún no ha llegado a ningún sitio no tiene clima")
	await _cerrar_escena()
	Records.apuntar("LA LUNA", 100, 1, 90.0)
	var hubo := 0
	for i in 12:
		m = _abrir()
		await _pasan(1)
		hubo += int(m._cohete.fisica.clima != null)
		await _cerrar_escena()
	_check(hubo > 3, "después, casi siempre (%d de 12)" % hubo)
	m = _abrir()
	await _pasan(2)
	var f: FisicaCohete = m._cohete.fisica
	f.clima = Clima.new()
	f.clima.tormenta = 13.0
	m._mundo.poner_clima(f.clima)
	_suelta(f, 7000.0, Vector2(20, -300))
	f.t = 11.0
	var tr: Trayectoria = m._mundo.trayectoria
	await _pasan(30)
	var antes := tr.a_ciegas
	await _pasan(110)
	_check(not antes and tr.a_ciegas and not tr.ve_toque(), "la tormenta apaga la línea")
	await _pasan(60 * 9)
	_check(not tr.a_ciegas, "y después vuelve")
	await _cerrar_escena()
	Ajustes.pistas = Ajustes.JUSTAS

func _mision_viaje() -> void:
	print("-- el viaje largo en pantalla")
	Viaje.empezar()
	var m := _abrir()
	await _pasan(2)
	var f: FisicaCohete = m._cohete.fisica
	_check(f.repuesto > 0.7 and f.origen == null, "la primera etapa sale de la Tierra")
	_posar(f, 7.0)
	f.combustible = 300.0
	m._refrescar(0.0)
	await _pasan(60 * 4)
	_check(m._primera != null and m._primera.text == "SEGUIR: KELVAR-9" and Viaje.mundos == 1, "al llegar se ofrece seguir (%s)" % m._primera.text)
	var pos := f.pos
	m._primera.pressed.emit()
	await _pasan(4)
	m = current_scene
	f = m._cohete.fisica
	_check(Viaje.etapa == 1 and Nivel.n == 1 and f.en_plataforma and f.pos.distance_to(pos) < 1.0 and f.combustible == 300.0 and f.origen != null,
		"y la siguiente sale de ahí, con lo que quedaba")
	await _pasan(120)
	_check(f.en_plataforma and f.fin == "" and absf(f.combustible - 300.0) < 0.1 and f.visitadas.is_empty(), "estar posado en la salida no reposta")
	f.fin = "perdido"
	f.motivo_fin = "x"
	await _pasan(60 * 3)
	_check(m._primera.text == "EMPEZAR DE NUEVO" and Records.viaje()["mundos"] == 1, "al perderse, se empieza de nuevo")
	m._primera.pressed.emit()
	await _pasan(4)
	_check(Viaje.activo and Viaje.etapa == 0 and Nivel.n == 0 and Viaje.puntos == 0 and current_scene._cohete.fisica.combustible == FisicaCohete.M_COMB_INI, "desde la Tierra y con el depósito lleno")
	await _cerrar_escena()
	Viaje.acabar()

func _repeticion() -> void:
	print("-- repetición")
	Nivel.n = 0
	var m := _abrir()
	await _pasan(2)
	var f: FisicaCohete = m._cohete.fisica
	f.clima = null
	var l := Nivel.destino()
	var u := (-l.centro(0.0)).normalized()
	f.en_plataforma = false
	f.pos = l.centro(0.0) + u * (l.radio + 160.0)
	f.vel = u * -4.0
	f.angulo = u.angle() + PI / 2.0
	var e: Node = root.get_node("Entrada")
	while f.fin == "" and f.t < 60.0:
		e.set_empuje(-f.vel.dot(u) > 12.0)
		await process_frame
	e.soltar()
	_check(f.fin == "aterrizado", "se posa (%s)" % f.motivo_fin)
	await _pasan(60 * 4)
	var puntos: int = Records.de("LA LUNA")["puntos"]
	var pos := f.pos
	var t := f.t
	_check(m._rollo.hay() and m._rollo.fin() - m._rollo.tomas[0].t <= Repeticion.GUARDA + 0.1, "se guardan los últimos segundos y no más")
	var b: Button = null
	for x: Button in m._overlay.find_children("*", "Button", true, false):
		if x.text.contains("REPETICIÓN"):
			b = x
	_check(b != null, "el final ofrece la repetición")
	b.pressed.emit()
	await _pasan(3)
	var v: Node = m._moviola  # sin nombrar la clase: usa el autoload Sonido, que aquí aún no existe al compilar
	_check(m._estado == "repite" and v != null and not m._overlay.visible, "se abre")
	var lento: float = v._t
	await _pasan(60)
	_check(v._t > lento and v._t - lento < 0.75, "va a cámara lenta: en 1 s pasan %.2f" % (v._t - lento))
	var menor: float = v._t
	for i in 60 * 16:
		await process_frame
		if v._t < menor:
			break
		menor = v._t
	_check(absf(menor - v._rollo.fin()) < 0.01 and v._t < menor, "llega al final y vuelve a empezar")
	_check(v._rollo.posturas(v.HUECO, 7).size() >= 1, "hay posturas para la foto")
	_check(Foto.guardar(Image.create(8, 8, false, Image.FORMAT_RGB8), "x")["bien"] and DirAccess.get_files_at(Foto.carpeta).size() == 1, "la imagen se guarda")
	e.pulsar_pausa()
	await _pasan(3)
	_check(m._estado == "fin" and m._overlay.visible and m._moviola == null, "Esc vuelve al resultado")
	_check(f.pos == pos and f.t == t and f.fin == "aterrizado" and Records.de("LA LUNA")["puntos"] == puntos, "sin haber tocado nada del vuelo")
	m._volver()
	await _pasan(5)
	_check(m._estado == "juego" and m._hud.visible and f.vuelta, "y se puede volver a la Tierra")
	await _cerrar_escena()

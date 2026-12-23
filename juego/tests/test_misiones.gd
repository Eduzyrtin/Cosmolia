extends SceneTree
## Las misiones, el reto del día, lo que se desbloquea y los fantasmas.
## Un piloto automático comprueba que todo se puede cumplir de verdad.
## Uso: godot --headless --path . --script tests/test_misiones.gd [-- PARTIDAS [DIAS [solo]]]

const Piloto := preload("res://tests/piloto.gd")

var _fallos := 0

func _initialize() -> void:
	TranslationServer.set_locale("es")  # los textos se miran en español
	Idioma.aplicar()
	Records.fichero = "user://records_prueba_misiones.cfg"
	Ajustes.fichero = "user://ajustes_prueba_misiones.cfg"
	Fantasma.carpeta = "user://fantasmas_prueba"
	_limpiar()
	Ajustes.facil = false
	Ajustes.abierto = false
	Ajustes.aplicar()
	var args := OS.get_cmdline_user_args()
	var partidas := int(args[0]) if args.size() > 0 else 4
	var dias := int(args[1]) if args.size() > 1 else 40
	if args.size() < 3:
		_reglas()
		_sorteo()
		_progreso()
		_fantasma()
	_se_pueden(partidas)
	_retos(dias)
	_limpiar()
	print("--- %s ---" % ("SIN FALLOS" if _fallos == 0 else "%d FALLOS" % _fallos))
	quit(1 if _fallos > 0 else 0)

func _limpiar() -> void:
	for f: String in [Records.fichero, Ajustes.fichero]:
		if FileAccess.file_exists(f):
			DirAccess.remove_absolute(f)
	if DirAccess.dir_exists_absolute(Fantasma.carpeta):
		for f in DirAccess.get_files_at(Fantasma.carpeta):
			DirAccess.remove_absolute("%s/%s" % [Fantasma.carpeta, f])
	Records._c = null

func _check(cond: bool, nombre: String) -> void:
	print("OK   " if cond else "FALLO ", nombre)
	_fallos += 0 if cond else 1

func _nave(destino: int, que: String, semilla := 5) -> FisicaCohete:
	Nivel.n = destino
	Nivel.elegido = que
	Nivel.nueva_partida(semilla)
	var f := FisicaCohete.new()
	f.encargo = Nivel.encargo
	return f

## Deja la nave de pie sobre un astro, a `alt` metros y cayendo a `v`.
func _sobre(f: FisicaCohete, l: Astro, ang: float, v: float) -> void:
	var u := Vector2.from_angle(ang)
	f.en_plataforma = false
	f.pos = l.centro(f.t) + u * (l.radio + FisicaCohete.MITAD_NAVE + 6.0)
	f.vel = l.vel(f.t) - u * v
	f.angulo = ang + PI / 2.0
	f.omega = 0.0

func _hasta_el_fin(f: FisicaCohete, tope := 30.0) -> void:
	for i in int(tope * 60.0):
		if f.fin != "" or (f.en_plataforma and i > 5):
			return
		f.paso(1.0 / 60.0, false, 0.0)

func _reglas() -> void:
	var f := _nave(0, Encargo.CARGA)
	_sobre(f, Nivel.destino(), 1.0, 8.0)
	_hasta_el_fin(f)
	_check(f.fin == "aterrizado" and f.encargo.estado == Encargo.CUMPLIDO, "carga: tocando a %.0f m/s llega entera" % f.golpe)
	var con := f.puntos
	f = _nave(0, Encargo.LIBRE)
	_sobre(f, Nivel.destino(), 1.0, 8.0)
	_hasta_el_fin(f)
	_check(con == f.puntos + 200, "y da 200 puntos más")
	f = _nave(0, Encargo.CARGA)
	_sobre(f, Nivel.destino(), 1.0, 17.0)
	_hasta_el_fin(f)
	_check(f.fin == "aterrizado" and f.encargo.estado == Encargo.FALLIDO, "a %.0f m/s se rompe, aunque la nave aguante" % f.golpe)

	f = _nave(1, Encargo.CORREO)
	_sobre(f, Nivel.destino(), 1.0, 8.0)
	_hasta_el_fin(f)
	_check(f.fin == "aterrizado" and f.encargo.estado == Encargo.PENDIENTE, "correo: sin pasar por %s no vale" % Nivel.astros[2].nombre)
	f.seguir()
	_sobre(f, Nivel.astros[2], 0.5, 8.0)
	_hasta_el_fin(f)
	_check(f.encargo.estado == Encargo.HECHO and f.encargo.novedad == "recogido", "pero se puede volver a por él")
	_sobre(f, Nivel.destino(), 1.0, 8.0)
	_hasta_el_fin(f)
	_check(f.encargo.estado == Encargo.CUMPLIDO, "y entregarlo")

	for que: String in [Encargo.RESCATE, Encargo.MUESTRA]:
		var n := 1 if que == Encargo.RESCATE else 0
		f = _nave(n, que)
		var e := f.encargo
		_sobre(f, Nivel.destino(), e.ang + 250.0 / Nivel.destino().radio, 8.0)
		_hasta_el_fin(f)
		_check(f.fin == "aterrizado" and e.estado == Encargo.PENDIENTE and absf(e.distancia(f) + 250.0) < 15.0,
			"%s: a 250 m no vale" % que)
		f.seguir()
		_sobre(f, Nivel.destino(), e.ang + 60.0 / Nivel.destino().radio, 8.0)
		_hasta_el_fin(f)
		_check(e.estado == Encargo.HECHO and e.novedad == "a bordo", "a 60 m, a bordo")
		var antes := f.puntos
		f.volver()
		_sobre(f, Nivel.astros[0], -1.0, 8.0)
		_hasta_el_fin(f)
		_check(e.estado == Encargo.CUMPLIDO and f.puntos == antes * 2 + 400, "y se cumple en la Tierra, +400")
	f = _nave(1, Encargo.RESCATE)
	f.t = Encargo.oxigeno() - 0.05
	_sobre(f, Nivel.destino(), f.encargo.ang, 8.0)
	_hasta_el_fin(f)
	_check(f.encargo.estado == Encargo.FALLIDO, "rescate: si se acaba el oxígeno, falla")

	f = _nave(0, Encargo.SATELITE)
	var l := Nivel.destino()
	f.en_plataforma = false
	f.pos = l.centro(0.0) + Vector2(1500, 0)
	f.vel = Vector2(0, sqrt(l.mu()))
	for i in 60 * 2:
		f.paso(1.0 / 60.0, false, 0.0)
	_check(f.encargo.estado == Encargo.PENDIENTE and f.encargo.resumen(f).contains("soltando"), "satélite: dos segundos en órbita no bastan")
	for i in 90:
		f.paso(1.0 / 60.0, false, 0.0)
	var s := f.encargo.satelite
	_check(f.encargo.estado == Encargo.HECHO and s != null, "a los tres se suelta")
	_check(s.centro(f.t).distance_to(f.pos) < 40.0 and s.vel(f.t).distance_to(f.vel) < 6.0,
		"donde está la nave y a su paso (%.0f m)" % s.centro(f.t).distance_to(f.pos))
	_sobre(f, l, 1.0, 8.0)
	_hasta_el_fin(f)
	_check(f.encargo.estado == Encargo.CUMPLIDO, "y se cumple al posarse")

func _sorteo() -> void:
	for i: int in Nivel.del_mapa():
		var fotos := []
		for que: String in [Encargo.LIBRE, Nivel.encargos(i)[0], Encargo.LIBRE]:
			_nave(i, que, 1234)
			var foto := []
			for a in Nivel.astros:
				foto.append([a.centro(17.0), a.zonas])
			for o in Nivel.obstaculos:
				foto.append([o.centro(17.0), o.radio])
			fotos.append(foto)
		_check(fotos[0] == fotos[1] and fotos[0] == fotos[2], "%s: la misma semilla repite el sitio, con misión o sin ella" % Nivel.datos()["nombre"])
	var mal := 0
	for i in 200:
		var n: int = Nivel.del_mapa()[i % 11]
		for que: String in Nivel.encargos(n):
			_nave(n, que, 9000 + i)
			var e := Nivel.encargo
			if e.con_baliza() and Nivel.destino().zona_en(Vector2.from_angle(e.ang)) >= 0:
				mal += 1
	_check(mal == 0, "ninguna baliza cae en una zona con premio")

func _progreso() -> void:
	_check(Progreso.estrellas() == 0 and Progreso.abierto("destino", 1) and not Progreso.abierto("destino", 2), "sin estrellas hay dos destinos")
	var antes := 0
	for p in Progreso.PREMIOS:
		# con lo que ya estaba abierto tiene que haber estrellas de sobra
		var hay := 0
		for i: int in Nivel.del_mapa():
			if Progreso.pide("destino", i) < p[0]:
				hay += 3 + Nivel.encargos(i).size()
		_check(p[0] >= antes and hay >= p[0] + 3, "%s se abre con %d y hay %d a mano" % [Progreso.nombre(p), p[0], hay])
		antes = p[0]
	Records.apuntar("LA LUNA", 300, 2, 100.0)
	_check(Progreso.estrellas() == 2 and Progreso.abierto("destino", 2), "con dos estrellas se abre el tercero")
	Ajustes.facil = true
	Records.apuntar("LA LUNA", 300, 3, 100.0)
	Ajustes.facil = false
	_check(Progreso.estrellas() == 3, "de cada destino cuenta la dificultad con más, no la suma")
	Records.apuntar_encargo("LA LUNA", "carga")
	Records.apuntar_encargo("LA LUNA", "carga")
	Records.apuntar_reto(Reto.dia())
	Records.apuntar_reto(Reto.dia() - 1)
	Records.apuntar_reto(Reto.dia() - 3)
	_check(Progreso.estrellas() == 7, "una más por misión y por reto (%d)" % Progreso.estrellas())
	_check(Reto.racha() == 2, "racha de dos días")
	_check(", ".join(Progreso.nuevos(3, 7)) == "KORVOTH, llama PLASMA, estela ESTRELLAS, ZEPHYRA", "y se anuncia lo que abre: %s" % ", ".join(Progreso.nuevos(3, 7)))
	Ajustes.nave = 1
	Ajustes._puesto = {}
	Ajustes.guardar()
	Ajustes.nave = 3
	Ajustes.guardar()
	Ajustes.cargar()
	_check(Ajustes.nave == 1, "una nave sin ganar se prueba, pero no se queda")
	Ajustes.abierto = true
	_check(Progreso.abierto("destino", 9) and Progreso.nuevos(0, 9).is_empty(), "con TODO ABIERTO, todo abierto")
	Ajustes.abierto = false
	Ajustes.nave = 0

func _fantasma() -> void:
	var f := _nave(0, Encargo.LIBRE, 77)
	var g := Fantasma.new()
	g.semilla = Nivel.semilla
	g.nave = 2
	var fijos := {}
	for i in 60 * 9:
		f.paso(1.0 / 60.0, i < 400, 1.0 if i > 200 and i < 230 else 0.0)
		if i % 3 == 0:  # a 20 fotogramas por segundo
			g.apuntar(f)
		if i % 60 == 0:
			fijos[f.t] = Vector3(f.pos.x, f.pos.y, f.angulo)
	g.guardar("PRUEBA fácil")
	var h := Fantasma.cargar("PRUEBA fácil")
	_check(h != null and h.semilla == 77 and h.nave == 2 and absf(h.duracion() - f.t) < 0.2, "el vuelo se guarda y se lee")
	var peor := 0.0
	var giro := 0.0
	for t: float in fijos:
		var v := h.en(t)
		peor = maxf(peor, Vector2(v.x, v.y).distance_to(Vector2(fijos[t].x, fijos[t].y)))
		giro = maxf(giro, absf(angle_difference(v.z, fijos[t].z)))
	_check(peor < 1.5 and giro < 0.05, "y repite el camino (se aparta %.2f m y %.3f rad)" % [peor, giro])
	_check(h.en(3.0).w == 1.0 and h.en(8.0).w == 0.0, "con el motor cuando tocaba")
	_check(Fantasma.cargar("OTRA") == null and not Fantasma.hay("OTRA"), "sin vuelo guardado no hay fantasma")
	f = _nave(5, Encargo.LIBRE, 78)
	g = Fantasma.new()
	_sobre(f, Nivel.destino(), 1.0, 8.0)
	for i in 300:
		f.paso(1.0 / 60.0, false, 0.0)
		g.apuntar(f)
	var d0 := f.pos - Nivel.destino().centro(f.t)
	var v := g.en(f.t + 60.0)
	_check((Vector2(v.x, v.y) - Nivel.destino().centro(f.t + 60.0)).distance_to(d0) < 8.0, "posado en un mundo que se mueve, se va con él")

func _se_pueden(partidas: int) -> void:
	for facil: bool in ([false, true] if partidas < 6 else [false]):
		Ajustes.facil = facil
		Ajustes.aplicar()
		for i: int in Nivel.del_mapa():
			for que: String in Nivel.encargos(i):
				var bien := 0
				var tiempos := []
				var queda := []
				var motivos := {}
				for k in partidas:
					var p := _volar(func() -> FisicaCohete: return _nave(i, que, 300 + k))
					var f := p.f
					if f.encargo.estado == Encargo.CUMPLIDO:
						bien += 1
						tiempos.append(roundi(p.t_posada[Nivel.destino()]))
						queda.append(roundi(100.0 * f.combustible / FisicaCohete.M_COMB_INI))
					else:
						var por := "%s %s %s" % [f.fin, f.motivo_fin, f.encargo.motivo]
						motivos[por] = motivos.get(por, 0) + 1
				_check(bien >= partidas * 0.7, "%s, %s%s: %d de %d, llega en %s s, sobra %s %% %s" % [Nivel.datos()["nombre"], que,
					" (fácil)" if facil else "", bien, partidas, tiempos, queda, motivos if not motivos.is_empty() else ""])
	Ajustes.facil = false
	Ajustes.aplicar()

## Vuela la misión; si falla, prueba a salir por otro camino.
func _volar(prepara: Callable) -> Piloto:
	var p: Piloto
	for sesgo: float in [0.0, 0.25, -0.25, 0.5, -0.5, 0.8, -0.8]:
		p = Piloto.new(prepara.call())
		p.sesgo = sesgo
		p.toca_a = 9.0 + sesgo * 4.0
		if p.cumplir():
			break
	return p

func _nave_de_reto() -> FisicaCohete:
	Nivel.nueva_partida()
	var f := FisicaCohete.new()
	f.encargo = Nivel.encargo
	f.llenar(Reto.DEPOSITO if Reto.tiene("deposito") else 1.0)
	f.sin_inverso = Reto.tiene("inverso")
	return f

func _retos(dias: int) -> void:
	var hoy := Reto.dia()
	_check(Reto.dia({"year": 2026, "month": 12, "day": 22}) == 20809 and Reto.fecha(20809) == "22 de diciembre"
		and Reto.clave(20809) == "RETO 2026-12-22", "la fecha es la que es")
	_check(Reto.de(hoy) == Reto.de(hoy), "el reto de un día es siempre el mismo")
	var destinos := {}
	var conds := {}
	var decena := hoy - hoy % 11
	for d in 11:
		destinos[Reto.de(decena + d)["destino"]] = true
	for d in 60:
		conds[Reto.de(hoy + d)["condicion"]] = true
	_check(destinos.size() == 11 and conds.size() == Reto.CONDICIONES.size(), "en once días salen los once del mapa, y en dos meses todas las condiciones")
	Nivel.n = 3
	Ajustes.facil = true
	Ajustes.pistas = Ajustes.TODAS
	for d in 60:
		if Reto.CONDICIONES[Reto.de(hoy + d)["condicion"]]["clave"] == "pistas":
			Reto.actual = {}
			Reto.empezar()
			Reto.actual = Reto.de(hoy + d)
			Ajustes.prestar(false, Ajustes.NINGUNA)
			break
	Ajustes.guardar()
	_check(not Ajustes.facil and not FisicaCohete.facil and Ajustes.pistas == Ajustes.NINGUNA, "el reto manda en la dificultad y las pistas")
	Reto.acabar()
	_check(Ajustes.facil and Ajustes.pistas == Ajustes.TODAS and Nivel.n == 3, "y al acabar vuelve lo del jugador")
	Ajustes.cargar()
	_check(Ajustes.facil and Ajustes.pistas == Ajustes.TODAS, "que es lo que se guardó")
	Ajustes.facil = false
	Ajustes.aplicar()
	var bien := 0
	for d in dias:
		Reto.actual = Reto.de(hoy + d)
		Nivel.n = Reto.actual["destino"]
		var f := _volar(_nave_de_reto).f
		var ok := f.encargo.estado == Encargo.CUMPLIDO
		bien += int(ok)
		if not ok:
			print("      %s, %s, %s, %s: %s %s %s (%.0f s)" % [Reto.clave(hoy + d), Nivel.datos()["nombre"], Nivel.encargo.tipo,
				Reto.CONDICIONES[Reto.actual["condicion"]]["nombre"].to_lower(),
				f.fin, f.motivo_fin, f.encargo.motivo, f.t])
	Reto.actual = {}
	_check(bien >= dias * 0.95, "el piloto cumple %d de los %d próximos retos" % [bien, dias])

extends SceneTree
## Partidas enteras con un piloto automático que usa los mandos del juego
## como lo haría una persona: lleva la línea hasta la Luna, esquiva, suelta el
## motor, se da la vuelta, frena y, ya posado, vuelve a la Tierra. Juega los
## once destinos; con una carpeta como argumento y ventana, juega el que se
## diga (0 si no se dice) y guarda capturas del viaje.
## Uso: godot --headless --fixed-fps 60 --path . --script tests/test_partida.gd [-- CARPETA [DESTINO]]

var _partidas := [[0, 2500.0], [0, -7300.0], [1, 4000.0], [2, -4000.0], [3, 4500.0], [4, 4000.0], [5, 3000.0],
	[6, 3500.0], [7, 3500.0], [8, 2500.0], [9, 4500.0], [10, 4000.0]]
var _fallos := 0
var _m: Node
var _e: Node
var _carpeta := ""
var _t := 0.0
var _hitos := []
var _tras_fin := 0.0
var _rumbo := 0.0
var _suelto := false  # la línea ya llega: motor apagado
var _peor_us := 0
var _suma_us := 0
var _n := 0

func _initialize() -> void:
	TranslationServer.set_locale("es")  # los textos se miran en español
	Idioma.aplicar()
	Records.fichero = "user://records_prueba.cfg"
	Diario.fichero = "user://diario_prueba.dat"
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		_carpeta = args[0]
		_partidas = [[int(args[1]) if args.size() > 1 else 0, 4000.0]]
		DirAccess.make_dir_recursive_absolute(_carpeta)

func _empezar() -> void:
	var p: Array = _partidas.pop_front()
	_e = root.get_node("Entrada")
	FisicaCohete.dificultad(false)
	# la misión sortea su Luna al entrar: con esto sale siempre la misma
	Nivel.n = p[0]
	_m = load("res://scenes/mision.tscn").instantiate()
	root.add_child(_m)
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 7
	Nivel.preparar(p[0], rnd, p[1])
	_m._mundo.queue_free()  # y el mundo se rehace con ella
	_m._cohete.get_parent().remove_child(_m._cohete)
	_m._mundo = Mundo.new()
	_m.add_child(_m._mundo)
	_m._mundo.poner_nave(_m._cohete)
	_m._cohete.fisica.clima = null  # y sin viento ni tormenta: el piloto no los mira
	_t = 0.0
	_tras_fin = 0.0
	_rumbo = 0.0
	_suelto = false
	var alto: float = Nivel.datos()["alto"]
	_hitos = [40.0, 400.0, 1200.0, 4000.0, 7000.0, 10000.0, alto - 5500.0, alto - 3000.0, alto - 1200.0, alto - 500.0, alto - 150.0]

func _process(dt: float) -> bool:
	if _m == null:
		_empezar()
		return false
	_t += dt
	var f: FisicaCohete = _m._cohete.fisica
	var t0 := Time.get_ticks_usec()
	_m._mundo.actualizar(f.pos, f.vel, f.angulo, f.t)
	_m._mundo.trayectoria.calcular(f)
	var us := Time.get_ticks_usec() - t0
	_peor_us = maxi(_peor_us, us)
	_suma_us += us
	_n += 1
	if _carpeta != "":
		_fotos(f)
	if f.fin == "":
		_pilotar(f)
		if _t < 600.0:
			return false
	_e.soltar()
	_tras_fin += dt
	if _tras_fin < 0.25 and _tras_fin + dt >= 0.25:
		_foto("vuelta-toque" if f.vuelta else "vuelo-toque")
	if _tras_fin < 2.2:
		return false
	_foto("vuelta-fin" if f.vuelta else "vuelo-fin")
	var bien := f.fin == "aterrizado"
	print("OK   " if bien else "FALLO ", "%s, %s: fin=%s %s (%.0f s, toca a %.1f m/s, %d estrellas, zona ×%d, %d puntos, combustible %d %%)" % [
		Nivel.datos()["nombre"], "vuelta" if f.vuelta else "ida", f.fin, f.motivo_fin, _t, f.golpe, f.nota, f.premio, f.puntos,
		int(100.0 * f.combustible / FisicaCohete.M_COMB_INI)])
	_fallos += 0 if bien else 1
	if bien and not f.vuelta:
		_tras_fin = 0.0
		_m._volver()
		if _carpeta != "":
			_hitos = [-1.0, -1.0]
		return false
	_m.free()
	_m = null
	if not _partidas.is_empty():
		return false
	print("colocar el mundo y calcular la línea: media %.0f us, peor %d us" % [float(_suma_us) / _n, _peor_us])
	print("SIN FALLOS" if _fallos == 0 else "CON FALLOS")
	quit(_fallos)
	return false

func _fotos(f: FisicaCohete) -> void:
	if not f.vuelta:
		if not _hitos.is_empty() and f.h > _hitos[0]:
			print("%5.1f s  h=%5.0f m  v=%4.0f m/s" % [_t, f.h, f.vel.length()])
			_foto("vuelo-%05d" % int(_hitos.pop_front()))
		if f.amenaza() != null and not _m.has_meta("susto"):
			_m.set_meta("susto", true)
			_foto("vuelo-esquiva")
	elif _hitos.size() == 2 and not f.en_campo_lunar():
		_hitos.pop_front()
		_foto("vuelta-sale")
	elif _hitos.size() == 1 and f.paracaidas == 1.0 and f.h < 700.0:
		_hitos.pop_front()
		_foto("vuelta-paracaidas")

func _foto(nombre: String) -> void:
	if _carpeta != "":
		root.get_texture().get_image().save_png("%s/%s.png" % [_carpeta, nombre])

func _girar_a(f: FisicaCohete, angulo: float, fino := 0.05) -> float:
	var falta := wrapf(angulo - f.angulo - f.omega * 0.15, -PI, PI)
	_e.set_der(falta > fino)
	_e.set_izq(falta < -fino)
	return absf(falta)

func _pilotar(f: FisicaCohete) -> void:
	var arriba := f.desde().normalized()
	var vel := f.vel_rel()
	var alt := f.altura()
	var cae := -vel.dot(arriba)
	if f.astro().agujero and not _m._mundo.trayectoria.llega:
		# de costado a él y hacia donde ya se iba, hasta salir
		var huye := (arriba * 1.4 + vel.normalized()).normalized()
		_e.set_empuje(_girar_a(f, huye.angle() + PI / 2.0) < 0.5)
		_suelto = false
		return
	var peligro := f.amenaza(7.0, 30.0)
	if peligro != null and not f.en_plataforma and not (f.vuelta and f.en_campo_lunar() and alt < 300.0):
		# se aparta de costado, hacia donde ya pasaría más lejos
		var relativa := f.vel - peligro.vel(f.t)
		var lado := relativa.orthogonal().normalized()
		if lado.dot(peligro.centro(f.t) - f.pos) > 0.0:
			lado = -lado
		_e.set_empuje(_girar_a(f, (lado + relativa.normalized() * 0.4).angle() + PI / 2.0) < 0.5)
		_suelto = false
		return
	if f.vuelta:
		if f.en_campo_lunar():
			# sale recto y se va inclinando hacia la Tierra
			var morro := arriba
			if alt > 80.0:
				morro = (arriba + (-f.pos).normalized() * 0.5).normalized()
			_girar_a(f, morro.angle() + PI / 2.0)
			_e.set_empuje(f._v2_en(f.astro().campo) < 400.0)
			return
		_girar_a(f, arriba.angle() + PI / 2.0)
		_e.set_empuje(alt < 400.0 and cae > 13.0 + sqrt(16.0 * maxf(alt - 12.0, 0.0)))
		return
	if f.astro() == f.destino():
		# el morro contra la marcha y, ya despacio, de pie corrigiendo la deriva
		var lado := vel.dot(arriba.orthogonal())
		# en órbita, o va a pasar de largo: frenar del todo
		var orbita := f.en_orbita_lunar() or (alt < 1500.0 and vel.length() > 25.0 and f.caida_libre() == 0.0)
		var ladeo := clampf(arriba.angle_to(-vel), -1.6, 1.6) if vel.length() > 22.0 and (cae > 0.0 or orbita) \
			else clampf(lado * 0.03, -0.3, 0.3)
		if alt < 20.0:
			ladeo = 0.0
		var falta := _girar_a(f, arriba.angle() + PI / 2.0 + ladeo, 0.06)
		var v := vel.length() if vel.length() > 35.0 else cae
		_e.set_empuje(falta < 0.5 and (orbita or (absf(lado) > 12.0 + alt * 0.06 and vel.length() > 22.0) or v > 13.0 + sqrt(16.0 * maxf(alt - 12.0, 0.0)) and cae > -5.0))
		return
	# sale recto y se inclina hacia donde la línea se queda corta
	var tr: Trayectoria = _m._mundo.trayectoria
	var luna := f.destino()
	var cerca := INF
	var err := 0.0
	for i in tr.puntos.size():
		var c := luna.centro(tr.tiempos[i])
		var d := tr.puntos[i].distance_to(c)
		if d < cerca:
			cerca = d
			err = tr.puntos[i].angle_to(c)
	if f.h > 60.0:
		_rumbo = clampf(_rumbo + clampf(err, -0.05, 0.05) * 0.2, -0.8, 0.8)
	_girar_a(f, _rumbo)
	if tr.llega:
		_suelto = true
	elif _suelto and absf(err) > 0.003:
		_suelto = false  # algo la ha desviado: corrige
	_e.set_empuje(not _suelto)

extends SceneTree
## Pruebas de fisica.gd y de la línea de trayectoria: gravedad, órbitas,
## choques con la silueta de la nave, giro, dificultad, zonas, obstáculos,
## luna errante, lunas de paso, agujero negro, vuelta a la Tierra y victoria.
## Uso: godot --headless --path . --script tests/test_fisica.gd

const DT := 1.0 / 60.0
const RT := FisicaCohete.R_JUEGO_T + FisicaCohete.MITAD_NAVE
const RL := FisicaCohete.R_JUEGO_L + FisicaCohete.MITAD_NAVE  # la luna del primer nivel

var _fallos := 0
var _luna: Astro  # el destino montado

func _check(cond: bool, nombre: String) -> void:
	print("OK   " if cond else "FALLO ", nombre)
	if not cond:
		_fallos += 1

## Nave en vuelo a `alt` metros del suelo de un astro. `desde` = dirección
## hacia fuera; `ladeo` = inclinación respecto a la vertical del sitio; `cae`
## y `lado` = velocidad hacia el suelo y de costado.
func _nave(luna: bool, desde: Vector2, alt: float, ladeo: float, cae: float, lado := 0.0) -> FisicaCohete:
	var f := FisicaCohete.new()
	var u := desde.normalized()
	f.en_plataforma = false
	f.pos = (_luna.centro(0.0) + u * (RL + alt)) if luna else u * (RT + alt)
	f.h = f.pos.length() - RT
	f.vel = -u * cae + u.orthogonal() * lado
	f.angulo = u.angle() + PI / 2.0 + ladeo
	return f

func _volar(f: FisicaCohete, segundos: float, empuje := false, giro := 0.0, inverso := false) -> void:
	for i in int(segundos / DT):
		f.paso(DT, empuje, giro, inverso)

## Monta un destino con la Luna a `lado` metros de la vertical.
func _nivel(cual := 0, lado := 0.0, semilla := 1) -> void:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	Nivel.preparar(cual, rnd, lado)
	_luna = Nivel.destino()

func _initialize() -> void:
	TranslationServer.set_locale("es")  # los textos se miran en español
	Idioma.aplicar()
	FisicaCohete.dificultad(false)
	_nivel()
	_gravedad()
	_despegue()
	_orbitas()
	_giro()
	_choques()
	_trayectoria()
	_facil()
	_niveles()
	_pozos()
	_zonas()
	_obstaculos()
	_errante()
	_paradas()
	_agujero()
	_avance()
	_vuelta()
	print("--- %s ---" % ("SIN FALLOS" if _fallos == 0 else "%d FALLOS" % _fallos))
	quit(1 if _fallos > 0 else 0)

func _gravedad() -> void:
	var c := _luna.centro(0.0)
	var g := FisicaCohete.gravedad_vec(Vector2(0, -FisicaCohete.R_JUEGO_T))
	_check(absf(g.length() - FisicaCohete.G0) < 0.01, "en el suelo terrestre, G0 (%.2f)" % g.length())
	var gl := FisicaCohete.gravedad_vec(c + Vector2(FisicaCohete.R_JUEGO_L, 0))
	_check(gl.is_equal_approx(Vector2(-_luna.g, 0)), "en el suelo lunar, G_LUNA y solo hacia la Luna (%s)" % gl)
	var fuera := _luna.campo + 1.0
	var dentro := _luna.campo - _luna.borde
	var radial := true
	for grados in range(0, 360, 15):
		var u := Vector2.from_angle(deg_to_rad(grados))
		radial = radial and FisicaCohete.gravedad_vec(c + u * dentro).normalized().dot(-u) > 0.9999
		var p := c + u * fuera
		radial = radial and FisicaCohete.gravedad_vec(p).normalized().dot(-p.normalized()) > 0.9999
	_check(radial, "dentro del campo lunar tira solo la Luna; fuera, solo la Tierra")
	var salto := 0.0
	for i in 400:
		var a := FisicaCohete.gravedad_vec(c + Vector2(0, dentro - 50.0 + i))
		salto = maxf(salto, a.distance_to(FisicaCohete.gravedad_vec(c + Vector2(0, dentro - 49.0 + i))))
	_check(salto < 0.05, "el relevo entre campos no da tirones (%.3f m/s² por metro)" % salto)
	_check(FisicaCohete.gravedad_vec(Vector2(0, -(RT + 5000.0))).length() > FisicaCohete.G0 * 0.4,
		"a 5 km la gravedad aún es más del 40 % de la del suelo")
	_nivel(0, 7500.0)
	_check(absf(_luna.centro(0.0).length() - c.length()) < 0.01, "la Luna está siempre a la misma distancia")
	_nivel()

func _despegue() -> void:
	var f := FisicaCohete.new()
	var p := f.pos
	_volar(f, 1.0, false, 1.0)
	_check(f.pos == p and f.angulo == 0.0, "posada y sin motor ni se mueve ni gira")
	_volar(f, 1.0, false, 0.0, true)
	_check(f.pos == p and f.en_plataforma, "↓ en la plataforma no lanza")
	_volar(f, 3.0, true)
	_check(f.h > 50.0 and f.fin == "", "con empuje despega (h=%.0f m)" % f.h)
	var gasto := 1.0 - f.combustible / FisicaCohete.M_COMB_INI
	_check(absf(gasto - 3.0 / FisicaCohete.T_MOTOR) < 0.002, "el depósito baja a ritmo constante")
	var g := _nave(false, Vector2.UP, 1500.0, 0.0, -100.0)
	var libre := _nave(false, Vector2.UP, 1500.0, 0.0, -100.0)
	_volar(g, 1.0, false, 0.0, true)
	_volar(libre, 1.0)
	_check(g.vel.y - libre.vel.y > FisicaCohete.EMPUJE * 0.95, "↓ empuja hacia atrás")
	g = _nave(false, Vector2.UP, 1500.0, 0.0, -100.0)
	_volar(g, 1.0, true, 0.0, true)
	_check(g.vel.is_equal_approx(libre.vel) and g.combustible == libre.combustible, "↑ y ↓ a la vez se anulan y no gastan")

func _orbitas() -> void:
	for luna: bool in [false, true]:
		var nombre := "la Luna" if luna else "la Tierra"
		var g := _luna.g if luna else FisicaCohete.G0
		var r := FisicaCohete.R_JUEGO_L if luna else FisicaCohete.R_JUEGO_T
		var f := _nave(luna, Vector2.UP, 500.0 if luna else 3000.0, 0.0, 0.0, sqrt(g * r))
		var c := f.astro().centro(0.0)
		var r0 := f.pos.distance_to(c)
		var desvio := 0.0
		var ang := 0.0
		var ant := f.pos - c
		for i in int(150.0 / DT):
			f.paso(DT, false, 0.0)
			ang += ant.angle_to(f.pos - c)
			ant = f.pos - c
			desvio = maxf(desvio, absf(ant.length() - r0) / r0)
			if luna == false and f.en_campo_lunar():
				break
		_check(f.fin == "" and desvio < 0.02 and absf(ang) > (TAU if luna else 1.0),
			"órbita circular alrededor de %s a %.0f m/s (%.1f vueltas, se desvía %.1f %%)" % [
				nombre, sqrt(g * r), absf(ang) / TAU, desvio * 100.0])
	var f := _nave(false, Vector2.RIGHT, 100.0, 0.0, -600.0)
	var t := 0.0
	while f.vel.dot(f.pos) > 0.0 and t < 2000.0:
		f.paso(DT, false, 0.0)
		t += DT
	_check(t < 2000.0, "ni a 600 m/s se escapa: a los %.0f s vuelve a caer" % t)

func _giro() -> void:
	var f := _nave(false, Vector2.UP, 2500.0, 0.0, -200.0)
	_volar(f, 0.1, false, 1.0)
	_volar(f, 0.5)
	_check(f.omega == 0.0 and f.angulo > 0.01 and f.angulo < 0.08,
		"un toque corto gira poco y se para solo (%.1f°)" % rad_to_deg(f.angulo))
	_volar(f, 5.0, false, 1.0)
	_check(f.angulo > TAU, "manteniendo, da vueltas completas (%.0f°)" % rad_to_deg(f.angulo))
	var a := f.angulo
	f = _nave(false, Vector2.UP, 1500.0, 1.2, -200.0)
	a = f.angulo
	_volar(f, 2.0)
	_check(f.angulo == a, "subiendo desde la Tierra nadie toca el rumbo del jugador")
	f = _nave(true, Vector2.DOWN, 2000.0, PI, 100.0, 60.0)
	a = f.angulo
	_volar(f, 3.0)
	_check(f.angulo == a, "y junto a la Luna tampoco: darse la vuelta es cosa suya")

## Suelta la nave y espera a que acabe o se pose.
func _posar(f: FisicaCohete) -> String:
	for i in int(120.0 / DT):
		f.paso(DT, false, 0.0)
		if f.fin != "" or f.en_plataforma:
			break
	return f.fin if not f.en_plataforma else "tierra"

func _choques() -> void:
	for u: Vector2 in [Vector2.DOWN, Vector2.RIGHT, Vector2(-1, -1)]:
		var f := _nave(true, u, 5.0, 0.0, 10.0)
		_check(_posar(f) == "aterrizado" and absf(f.altura_luna()) < 0.5 and f.estrellas() == 3,
			"alunizar despacio gana desde %s (altura final %.2f m)" % [u, f.altura_luna()])
	var f := _nave(true, Vector2.DOWN, 20.0, 0.35, 25.0, 12.0)
	_check(_posar(f) == "aterrizado", "torcida 20°, a 25 m/s y 12 de lado: bota, se endereza y gana")
	_check(f.golpe > FisicaCohete.v_suave and f.estrellas() == 2, "pero pierde la estrella de tocar suave (%.0f m/s)" % f.golpe)
	for ladeo: float in [0.9, -1.2]:
		f = _nave(true, Vector2.DOWN, 10.0, ladeo, 5.0)
		_check(_posar(f) == "chocado" and f.motivo_fin.contains("volcado"), "despacio pero torcida %d°, vuelca (%s)" % [rad_to_deg(ladeo), f.motivo_fin])
	f = _nave(true, Vector2.DOWN, 20.0, 0.0, 48.0)
	_check(_posar(f) == "chocado" and f.motivo_fin.contains("rápido"), "a 50 m/s se estrella")
	# manda la cifra que se ve: ningún choque dice «35, máximo 35»
	var claro := true
	var justas := 0
	for i in 60:
		f = _nave(true, Vector2.DOWN, 1.0, 0.0, 33.0 + i * 0.05)
		var fin := _posar(f)
		justas += int(fin == "aterrizado" and f.golpe > FisicaCohete.v_chocar)
		claro = claro and (fin == "chocado") == (roundi(f.golpe) > 35)
	_check(claro and justas > 0, "a «35» con un máximo de 35 se salva, y a «36» no (%d por los pelos)" % justas)
	f = _nave(true, Vector2.DOWN, 20.0, 0.0, 15.0, 28.0)
	_check(_posar(f) == "chocado" and f.motivo_fin.contains("lado"), "a 28 m/s de lado se estrella")
	f = _nave(true, Vector2.DOWN, 6.0, PI, 30.0)
	_check(_posar(f) == "chocado" and f.motivo_fin.contains("cabeza"), "de cabeza se estrella")
	f = _nave(true, Vector2.UP, _luna.campo - RL - 400.0, 0.0, 0.0)
	_check(_posar(f) == "chocado", "caer desde el borde del campo sin frenar no vale (%.0f m/s)" % f.golpe)
	# empezar a frenar cuando sale el aviso basta, en los dos astros
	for luna: bool in [true, false]:
		f = _nave(luna, Vector2.DOWN, 900.0, 0.0, 60.0)
		while f.freno() < 0.55:
			f.paso(DT, false, 0.0)
		_volar(f, 0.5)  # lo que tarda una persona en reaccionar
		while f.fin == "" and not f.tocando:
			f.paso(DT, -f.vel.dot(f.desde().normalized()) > 14.0, 0.0)
		_check(f.fin == "" and f.golpe <= FisicaCohete.v_suave,
			"frenar medio segundo después del aviso basta en la %s (toca a %.0f m/s)" % ["Luna" if luna else "Tierra", f.golpe])
	# la nave toca con su silueta, no con un círculo de 32 m
	f = _nave(true, Vector2.DOWN, -12.0, PI / 2.0, 0.0)
	f.paso(DT, false, 0.0)
	_check(not f.tocando, "tumbada a 20 m del centro al suelo aún no toca")
	f = _nave(true, Vector2.DOWN, -17.0, PI / 2.0, 0.0)
	f.paso(DT, false, 0.0)
	_check(f.tocando, "y a 15 m toca con la aleta")
	# en la Tierra no se gana: se reposta y se sigue
	f = _nave(false, Vector2(1, -2), 20.0, 0.2, 25.0)
	f.combustible = 50.0
	_check(_posar(f) == "tierra" and f.fin == "" and f.combustible == FisicaCohete.M_COMB_INI,
		"posarse en la Tierra llena el depósito y se sigue jugando")
	_volar(f, 4.0, true)
	_check(f.h > 80.0, "y se puede volver a despegar desde ahí (h=%.0f m)" % f.h)
	f = _nave(false, Vector2.UP, 20.0, 0.0, 90.0)
	_check(_posar(f) == "chocado", "contra la Tierra también se estrella")

func _trayectoria() -> void:
	var tr := Trayectoria.new(null)
	_nivel(0, 3500.0)
	var peor := 0.0
	var peor_v := 0.0
	var ok := true
	var lunas := 0
	for caso: Array in [[0.13, 450.0], [0.15, 480.0], [0.05, 300.0], [-0.3, 250.0], [0.17, 520.0]]:
		var f := _nave(false, Vector2.UP, 1500.0, 0.0, 0.0)
		f.vel = Vector2(0, -caso[1]).rotated(caso[0])
		f.combustible = 300.0
		f.masa = FisicaCohete.M_SECO + 300.0
		tr.calcular(f)
		var astro := "" if tr.toca == null else ("luna" if tr.toca.es_luna() else "tierra")
		var toque := tr.toque
		var vt := tr.v_toque
		if astro != "luna" and astro != "tierra":
			continue
		var n := 0
		while f.fin == "" and not f.tocando and n < 15000:
			f.paso(DT, false, 0.0)
			n += 1
		var c := _luna.centro(0.0) if astro == "luna" else Vector2.ZERO
		var r := FisicaCohete.R_JUEGO_L if astro == "luna" else FisicaCohete.R_JUEGO_T
		ok = ok and f.en_campo_lunar() == (astro == "luna")
		lunas += int(astro == "luna")
		peor = maxf(peor, toque.distance_to(c + (f.pos - c).normalized() * r))
		peor_v = maxf(peor_v, absf(vt - f.golpe))
	_check(ok and lunas >= 2 and peor < 60.0 and peor_v < 6.0,
		"la línea acierta dónde y a qué velocidad cae la nave (error %.0f m y %.1f m/s, %d a la Luna)" % [peor, peor_v, lunas])
	_nivel()
	var o := _nave(true, Vector2.UP, 400.0, 0.0, 0.0, sqrt(_luna.g * FisicaCohete.R_JUEGO_L))
	tr.calcular(o)
	_check(tr.orbita, "la línea reconoce una órbita lunar")
	_check(o.caida_libre() == 0.0 and o.en_orbita_lunar(), "y la física también")
	o.combustible = 0.0
	_volar(o, 5.0)
	_check(o.fin == "perdido", "en órbita y sin combustible, la partida acaba (%s)" % o.motivo_fin)
	o = _nave(false, Vector2.UP, 39000.0, 0.0, -400.0)
	o.combustible = 0.0
	_volar(o, 10.0)
	_check(o.fin == "perdido", "pasarse de largo sin combustible también (%s)" % o.motivo_fin)
	o = _nave(true, Vector2.UP, -0.2, 0.0, 0.0)
	_check(not o.en_orbita_lunar(), "apoyada en el suelo no es estar en órbita")
	o = _nave(true, Vector2.UP, 3000.0, 0.0, -20.0)
	o.combustible = 0.0
	_check(not o.en_orbita_lunar() and _posar(o) == "chocado", "pero si va a caer, se espera a que caiga")
	var q := _nave(true, Vector2.UP, 900.0, 0.0, 40.0, 10.0)
	var prevista := q.caida_libre()
	while not q.tocando and q.fin == "":
		q.paso(DT, false, 0.0)
	_check(absf(prevista - q.vel.length()) < 2.0, "caida_libre() acierta la velocidad de llegada (%.0f m/s)" % prevista)
	tr.free()

func _facil() -> void:
	FisicaCohete.dificultad(true)
	var f := _nave(true, Vector2.DOWN, 2000.0, PI, 60.0, 12.0)
	_volar(f, 4.0)
	var morro := Vector2(sin(f.angulo), -cos(f.angulo))
	_check(morro.dot(-f.vel_rel().normalized()) > 0.97, "fácil: cayendo a la Luna, la nave se pone sola contra la marcha")
	f = _nave(true, Vector2.DOWN, 20.0, 0.0, 48.0)
	_check(_posar(f) == "aterrizado" and f.nota == 2, "fácil: aguanta 50 m/s de caída")
	f = _nave(false, Vector2.UP, 1500.0, 1.2, -200.0)
	var a := f.angulo
	_volar(f, 2.0)
	_check(f.angulo == a, "fácil: subiendo tampoco toca el rumbo")
	FisicaCohete.dificultad(false)
	f = _nave(true, Vector2.DOWN, 20.0, 0.0, 48.0)
	_check(_posar(f) == "chocado", "y en normal, a 50 m/s se rompe")

## Que cada destino esté bien montado, con cualquier sorteo.
func _niveles() -> void:
	for i in Nivel.LISTA.size():
		var ok := true
		var despejado := true
		for semilla in 40:
			_nivel(i, INF, semilla)
			var suelos := 0
			for k in range(1, Nivel.astros.size()):
				var l := Nivel.astros[k]
				for t in [0.0, 60.0, 150.0, 300.0]:
					for j in range(k + 1, Nivel.astros.size()):
						var otra := Nivel.astros[j]
						ok = ok and l.centro(t).distance_to(otra.centro(t)) > l.campo + otra.campo
					ok = ok and l.centro(t).length() - l.campo > RT + 1000.0
				ok = ok and l.zonas.size() == (3 if k == 1 else 0)
				suelos += int(not l.agujero)
			ok = ok and suelos >= 1 and FisicaCohete.new().astro() == Nivel.astros[0]
			for z in _luna.zonas:
				ok = ok and z.y >= 60.0 and z.y < _luna.radio
			for o in Nivel.obstaculos:
				for t in [0.0, 60.0, 150.0]:
					despejado = despejado and o.centro(t).distance_to(Vector2(0, -RT)) > 700.0
					for k in range(1, Nivel.astros.size()):
						var l := Nivel.astros[k]
						var libre := 1500.0 if k == 1 and l.anillo == Vector2.ZERO else 200.0
						despejado = despejado and o.centro(t).distance_to(l.centro(t)) > l.radio + o.radio + libre
		_check(ok, "%s: los campos no se pisan y tiene sus tres zonas" % Nivel.LISTA[i]["nombre"])
		_check(despejado, "%s: nada estorba en la salida ni junto a las lunas" % Nivel.LISTA[i]["nombre"])
	_nivel()

## El pozo de cada astro sale de lo que pesa y de lo lejos que está.
func _pozos() -> void:
	var ok := true
	var todos: Array[Astro] = []
	for i in Nivel.LISTA.size():
		_nivel(i)
		for a: Astro in Nivel.astros.slice(1):
			ok = ok and absf(a.campo - Nivel.alcance(a)) < 0.01
			if a.padre == null:
				todos.append(a)
	for a in todos:
		for b in todos:
			ok = ok and not (a.mu() > b.mu() and a.dist >= b.dist and a.campo <= b.campo)
	_check(ok, "a igual distancia, el que más pesa atrae desde más lejos")
	_nivel()

func _zonas() -> void:
	for z in _luna.zonas:
		var dentro := _nave(true, Vector2.from_angle(z.x), 5.0, 0.0, 8.0)
		var fin := _posar(dentro)
		var queda := floori(100.0 * dentro.combustible / FisicaCohete.M_COMB_INI)
		_check(fin == "aterrizado" and dentro.premio == int(z.z) and dentro.puntos == (300 + queda) * int(z.z),
			"zona ×%d: posarse dentro multiplica (%d puntos)" % [int(z.z), dentro.puntos])
		var fuera := _nave(true, Vector2.from_angle(z.x + (z.y * 0.5 + 6.0) / _luna.radio), 5.0, 0.0, 8.0)
		_posar(fuera)
		_check(fuera.premio == 1, "zona ×%d: unos metros fuera, no" % int(z.z))

func _obstaculos() -> void:
	_nivel(1, 3000.0)
	var o := Nivel.obstaculos[0]
	Nivel.obstaculos = [o]
	# contra él, y pasando justo al lado, con el casco de costado
	for caso: Array in [[0.0, true], [o.radio + 5.0, true], [o.radio + 16.0, false]]:
		var f := FisicaCohete.new()
		f.en_plataforma = false
		f.angulo = PI / 2.0
		f.vel = Vector2(400, 0)
		f.pos = o.centro(0.0) + Vector2(-120, caso[0])
		f.h = f.pos.length() - RT
		var avisa := f.amenaza() == o
		for i in 40:
			f.paso(DT, false, 0.0)
		_check((f.fin == "chocado") == caso[1] and avisa,
			"asteroide de %.0f m, pasando a %.0f de su centro: %s, y avisa antes" % [o.radio, caso[0], "choca" if caso[1] else "libra"])
	_nivel(2, 3000.0)
	_check(Nivel.obstaculos[0].tipo == Cuerpo.SATELITE, "la luna enana tiene satélites al salir")
	_nivel()

## Junto a una luna que se mueve todo funciona como si estuviera quieta.
func _errante() -> void:
	_nivel(5, 3000.0)
	Nivel.obstaculos = []
	var v := _luna.vel(0.0)
	_check(absf(v.length() - 60.0) < 0.1, "la luna errante va a %.0f m/s" % v.length())
	var suelta := func(cae: float, lado: float, alt: float) -> FisicaCohete:
		var f := FisicaCohete.new()
		f.en_plataforma = false
		f.pos = _luna.centro(0.0) + Vector2(0, _luna.radio + FisicaCohete.MITAD_NAVE + alt)
		f.h = f.pos.length() - RT
		f.angulo = PI
		f.vel = v + Vector2(lado, -cae)
		return f
	var f: FisicaCohete = suelta.call(12.0, 0.0, 30.0)
	_check(_posar(f) == "aterrizado" and f.golpe < 30.0, "yendo a su paso se posa en ella (toca a %.0f m/s)" % f.golpe)
	f = suelta.call(12.0, 0.0, 30.0)
	f.vel -= v
	_check(_posar(f) == "chocado" and f.motivo_fin.contains("lado"), "y sin acompañarla, llega de lado")
	f = suelta.call(0.0, sqrt(_luna.mu()), 500.0)
	var r0 := f.desde().length()
	var peor := 0.0
	for i in int(90.0 / DT):
		f.paso(DT, false, 0.0)
		peor = maxf(peor, absf(f.desde().length() - r0) / r0)
	_check(f.fin == "" and peor < 0.02, "se puede orbitar mientras se mueve (se desvía %.1f %%)" % (peor * 100.0))
	var tr := Trayectoria.new(null)
	f = suelta.call(60.0, 8.0, 1500.0)
	tr.calcular(f)
	var previsto := tr.toque - _luna.centro(0.0)
	while not f.tocando and f.fin == "":
		f.paso(DT, false, 0.0)
	_check(tr.toca == _luna and previsto.normalized().dot(f.desde().normalized()) > 0.9995,
		"la línea acierta dónde caerá en ella")
	tr.free()
	_nivel()

## Nave a 5 m del suelo de un astro, por el lado que mira a la Tierra.
func _junto_a(a: Astro, cae := 8.0) -> FisicaCohete:
	var f := FisicaCohete.new()
	var u := -(a.centro(0.0)).normalized()
	f.en_plataforma = false
	f.pos = a.centro(0.0) + u * (a.radio + FisicaCohete.MITAD_NAVE + 5.0)
	f.h = f.pos.length() - RT
	f.vel = a.vel(0.0) - u * cae
	f.angulo = u.angle() + PI / 2.0
	return f

func _paradas() -> void:
	for nivel in Nivel.LISTA.size():
		_nivel(nivel, 3000.0)
		Nivel.obstaculos = []
		for i in range(2, Nivel.astros.size()):
			var a := Nivel.astros[i]
			if a.agujero:
				continue
			var f := _junto_a(a)
			f.combustible = 100.0
			_check(_posar(f) == "tierra" and f.visitadas == [a] and f.combustible == FisicaCohete.M_COMB_INI,
				"%s: posarse en %s llena el depósito y la apunta" % [Nivel.LISTA[nivel]["nombre"], a.nombre])
			# y se sigue el viaje desde ahí, aunque se mueva
			_volar(f, 5.0, true)
			_check(f.fin == "" and f.altura(a) > 60.0, "y se despega de ella (a %.0f m)" % f.altura(a))
	_nivel()
	var f := _junto_a(Nivel.astros[2])
	_posar(f)
	_volar(f, 0.5, true)
	_posar(f)
	_check(f.visitadas.size() == 1 and f.repostajes == 2, "volver a la misma luna de paso no suma otra vez")
	var g := _junto_a(_luna)
	g.visitadas = f.visitadas
	g.bono = 1.5
	_posar(g)
	var queda := floori(100.0 * g.combustible / FisicaCohete.M_COMB_INI)
	_check(g.fin == "aterrizado" and g.puntos == roundi((400 + queda) * g.premio * 1.5),
		"una luna de paso suma 100 y jugar con menos pistas multiplica (%d puntos)" % g.puntos)

func _agujero() -> void:
	_nivel(9, 3000.0)
	var a := Nivel.astros[2]
	_check(a.agujero and a.zonas.is_empty(), "el agujero negro no tiene suelo ni zonas")
	for caso: Array in [[a, 1200.0, 20.0], [Nivel.astros[0], FisicaCohete.R_JUEGO_T + 6000.0, 110.0]]:
		var sola := FisicaCohete.new()
		var alrededor: Astro = caso[0]
		sola.en_plataforma = false
		sola.combustible = 0.0
		# por el lado de allá del destino, para que no se cruce con nada
		var hacia := (alrededor.centro(0.0) - Nivel.destino().centro(0.0)).normalized()
		sola.pos = alrededor.centro(0.0) + hacia * caso[1]
		sola.vel = hacia.orthogonal() * sqrt(alrededor.mu())
		for i in int(caso[2] * 60.0):
			sola.paso(1.0 / 60.0, false, 0.0)
		_check(sola.fin == "perdido", "dar vueltas a %s sin combustible acaba la partida (%s, %.0f s)" % [
			alrededor.nombre, sola.fin, sola.t])
	var f := _junto_a(a, 0.0)
	f.pos += (f.pos - a.centro(0.0)).normalized() * 1500.0
	_check(f.freno() == 0.0 and not f.puede_avanzar() and not f.en_orbita_lunar(), "cerca de él no se pide frenar ni se ofrece el avance")
	_check(_posar(f) == "tragado", "caer en él acaba la partida (%s)" % f.motivo_fin)
	# de cerca atrae más que el motor; de lejos se puede salir
	var u := (f.pos - a.centro(0.0)).normalized()
	var limite := FisicaCohete.sin_retorno(a)
	_check(FisicaCohete.gravedad_vec(a.centro(0.0) + u * limite * 0.95).length() > FisicaCohete.EMPUJE
		and FisicaCohete.gravedad_vec(a.centro(0.0) + u * limite * 1.05).length() < FisicaCohete.EMPUJE,
		"a menos de %d m ya no se puede salir; más lejos, sí" % int(limite))
	_check(a.mu() > Nivel.astros[0].mu() and a.campo > 1.3 * Nivel.destino().campo,
		"pesa más que la Tierra y su pozo es el mayor (%d m)" % int(a.campo))
	var g := _junto_a(a, 0.0)
	g.pos = a.centro(0.0) + u * 2600.0
	g.vel = Vector2.ZERO
	g.angulo = u.angle() + PI / 2.0
	_check(g.cae_al_pozo(), "tan cerca avisa del peligro")
	_volar(g, 32.0, true)
	_check(g.fin == "" and g.astro() != a, "empujando hacia fuera se sale de su campo (%s, a %d m)" % [g.motivo_fin, int(g.pos.distance_to(a.centro(g.t)))])
	_nivel()

func _avance() -> void:
	var f := _nave(false, Vector2.UP, 3000.0, 0.0, -200.0)
	_check(f.puede_avanzar(), "subiendo sin motor se puede avanzar deprisa")
	f.paso(DT, true, 0.0)
	_check(not f.puede_avanzar(), "con el motor encendido, no")
	f = _nave(true, Vector2.DOWN, 600.0, 0.0, 80.0)
	_check(not f.puede_avanzar(), "ni a menos de diez segundos del suelo")
	_check(not FisicaCohete.new().puede_avanzar(), "ni en la plataforma")
	_nivel(1, 3000.0)
	var o := Nivel.obstaculos[0]
	f = _nave(false, Vector2.UP, 3000.0, 0.0, 0.0)
	f.pos = o.centro(0.0) + Vector2(-1500, 0)
	f.h = f.pos.length() - RT
	f.vel = Vector2(300, 0)
	Nivel.obstaculos = [o]
	_check(not f.puede_avanzar(), "ni con un asteroide en el camino")
	_nivel()

func _vuelta() -> void:
	var f := _nave(true, Vector2.DOWN, 5.0, 0.0, 8.0)
	f.combustible = 0.42 * FisicaCohete.M_COMB_INI
	_posar(f)
	var puntos := f.puntos
	f.volver()
	_check(f.fin == "" and f.en_plataforma and f.destino() == Nivel.astros[0], "tras alunizar se puede salir hacia la Tierra")
	while f.en_campo_lunar() and f.fin == "":
		f.paso(DT, f.vel.length() < 175.0, 0.0)
	_check(f.fin == "", "con el 42 %% del depósito sale del campo lunar (queda un %d %%)" % int(100.0 * f.combustible / FisicaCohete.M_COMB_INI))
	var peor_a := 0.0
	var v_tela := 0.0
	while f.fin == "" and f.h > 60.0:
		var antes := f.vel
		f.paso(DT, false, 0.0)
		if f.paracaidas > 0.0:
			peor_a = maxf(peor_a, (f.vel - antes).length() / DT)
		v_tela = f.vel.length()
	_check(f.paracaidas == 1.0 and v_tela < 60.0 and peor_a < 150.0,
		"el aire y el paracaídas la dejan a %.0f m/s (tirón máximo %.0f m/s²)" % [v_tela, peor_a])
	while f.fin == "":
		f.paso(DT, -f.vel.dot(f.pos.normalized()) > 14.0, 0.0)
	_check(f.fin == "aterrizado" and f.puntos == puntos * 2, "posarse en la Tierra dobla los puntos (%d → %d) %s" % [puntos, f.puntos, f.motivo_fin])
	for i in Nivel.LISTA.size():
		_nivel(i, 3000.0)
		Nivel.obstaculos = []
		var g := _nave(true, Vector2.DOWN, 5.0, 0.0, 8.0)
		g.pos = _luna.centro(0.0) + Vector2(0, _luna.radio + FisicaCohete.MITAD_NAVE + 5.0)
		g.vel = _luna.vel(0.0) + Vector2(0, -8)
		var pide := FisicaCohete.para_volver(_luna)
		g.combustible = pide * FisicaCohete.M_COMB_INI
		_posar(g)
		g.volver()
		var tiempo := 0.0
		if Nivel.astros.size() > 2:
			Nivel.astros.resize(2)  # la cuenta es sin nada en medio
		while g.fin == "" and tiempo < 600.0:
			var baja := g.vuelta and not g.en_campo_lunar() and -g.vel.dot(g.pos.normalized()) > 13.0 + sqrt(16.0 * maxf(g.h - 12.0, 0.0)) and g.h < 400.0
			var sube := g.en_campo_lunar() and g._v2_en(_luna.campo) < 100.0
			g.paso(DT, baja or sube, 0.0)
			tiempo += DT
		_check(g.fin == "aterrizado", "%s: con el %d %% que dice el juego se vuelve a la Tierra (sobra un %d %%, %.0f s) %s" % [
			Nivel.LISTA[i]["nombre"], ceili(100.0 * pide), int(100.0 * g.combustible / FisicaCohete.M_COMB_INI), tiempo, g.motivo_fin])
	_nivel()
	f = _nave(true, Vector2.DOWN, 5.0, 0.0, 8.0)
	_posar(f)
	f.volver()
	f.combustible = 100.0
	_volar(f, 1.0, true)
	var quedaba := f.combustible
	f.angulo = PI
	f.omega = 0.0
	for i in int(60.0 / DT):
		f.paso(DT, false, 0.0)
		if f.en_plataforma or f.fin != "":
			break
	_check(f.en_plataforma and f.combustible <= quedaba and f.fin == "", "a la vuelta, volver a posarse en la Luna no llena el depósito")
	f.combustible = 0.0
	_volar(f, 5.0)
	_check(f.fin == "perdido", "y allí sin combustible, la partida acaba (%s)" % f.motivo_fin)

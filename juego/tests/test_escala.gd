extends SceneTree
## Pruebas de escala.gd: de cerca lo dibujado ES la hitbox, al acercarse el
## disco siempre crece y ningún astro se sale de la pantalla.
## Uso: godot --headless --path . --script tests/test_escala.gd

const RT := FisicaCohete.R_JUEGO_T
const RL := FisicaCohete.R_JUEGO_L
const MITAD := FisicaCohete.MITAD_NAVE
const PANTALLAS := {"apaisado": Vector2(640, 360), "vertical": Vector2(360, 640),
	"móvil 20:9": Vector2(800, 360), "tableta 4:3": Vector2(480, 360)}

var _fallos := 0

func _check(cond: bool, nombre: String) -> void:
	print("OK   " if cond else "FALLO ", nombre)
	if not cond:
		_fallos += 1

func _initialize() -> void:
	TranslationServer.set_locale("es")  # los textos se miran en español
	Idioma.aplicar()
	_todo()

func _todo() -> void:
	await process_frame  # hasta aquí no hay ventana que medir
	for astro: Array in [["Tierra", RT, Escala.R_LEJOS_TIERRA], ["Luna", RL, Escala.R_LEJOS_LUNA]]:
		var nombre: String = astro[0]
		var radio: float = astro[1]
		var lejos: float = astro[2]
		_check(is_equal_approx(Escala.radio_visible(0.0, radio, lejos), radio)
			and is_equal_approx(Escala.radio_visible(Escala.CERCA, radio, lejos), radio),
			"%s: tamaño real a menos de %d m" % [nombre, int(Escala.CERCA)])
		_check(absf(Escala.radio_visible(Escala.LEJOS, radio, lejos) - lejos) < 0.01,
			"%s: %d px de radio a %d m" % [nombre, int(lejos), int(Escala.LEJOS)])
		var crece := true
		var suave := true
		var ant := Escala.radio_visible(Escala.CERCA, radio, lejos)
		for h in range(int(Escala.CERCA) + 1, 20000):
			var r := Escala.radio_visible(h, radio, lejos)
			crece = crece and r < ant
			suave = suave and (ant - r) / ant < 0.01
			ant = r
		_check(crece, "%s: el disco siempre crece al acercarse" % nombre)
		_check(suave, "%s: sin saltos (menos de un 1 %% por metro)" % nombre)
		for p: String in PANTALLAS:
			_probar_pantalla(nombre, radio, lejos, p, PANTALLAS[p])
	_probar_proyeccion()
	_probar_lente()
	print("--- %s ---" % ("SIN FALLOS" if _fallos == 0 else "%d FALLOS" % _fallos))
	quit(1 if _fallos > 0 else 0)

## La línea de trayectoria usa Mundo.a_pantalla(): tiene que coincidir con lo
## dibujado y no fingir que llega a la Luna antes de tiempo. En todos los
## destinos, también con dos lunas o con una que se mueve.
func _probar_proyeccion() -> void:
	for nivel in Nivel.LISTA.size():
		var rnd := RandomNumberGenerator.new()
		rnd.seed = 3
		Nivel.preparar(nivel, rnd, 4000.0)
		var m := Mundo.new()
		root.add_child(m)
		var luna := Nivel.destino()
		var exacta := true
		var honrada := true
		var tr := Trayectoria.new(m)
		var t := 20.0
		var c := luna.centro(t)
		for k: float in [0.002, 0.01, 0.06, 0.2, 0.5, 0.8, 0.95, 0.99]:
			var nave := Mundo.SALIDA.lerp(c - (c - Mundo.SALIDA).normalized() * (luna.radio + MITAD), k)
			m.actualizar(nave, Vector2.ZERO, 0.7, t)
			exacta = exacta and m.a_pantalla(nave, t).distance_to(m.nave_px()) < 0.1
			for g in range(0, 360, 30):
				var u := Vector2.from_angle(deg_to_rad(g))
				for i in Nivel.astros.size():
					var a := Nivel.astros[i]
					var s := m._sitio[i]
					exacta = exacta and absf(m.a_pantalla(a.centro(t) + u * a.radio, t).distance_to(Vector2(s.x, s.y)) - s.z) < 0.1
		for h: float in [100.0, 400.0, 1200.0, 3000.0, 5000.0]:
			var f := FisicaCohete.new()
			f.en_plataforma = false
			f.pos = Vector2(0, -(RT + MITAD + h))
			f.h = h
			m.actualizar(f.pos, Vector2.ZERO, 0.3, 0.0)
			for v in range(60, 421, 40):
				f.vel = f.pos.direction_to(luna.centro(0.0)) * v
				tr.calcular(f)
				var real := INF
				var dibujo := INF
				var s := m._sitio[1]
				for i in tr.puntos.size():
					real = minf(real, tr.puntos[i].distance_to(luna.centro(tr.tiempos[i])) - luna.radio)
					dibujo = minf(dibujo, m.a_pantalla(tr.puntos[i], tr.tiempos[i]).distance_to(Vector2(s.x, s.y)) - s.z)
				real = 1.0 - real / m._e[1]
				dibujo = 1.0 - dibujo / (m._k[1] * m._e[1])
				var desviada := false  # rodea la otra luna: ahí la vista no es recta
				for i in tr.puntos.size():
					desviada = desviada or not FisicaCohete.astro_en(tr.puntos[i], tr.tiempos[i]) in [Nivel.astros[0], luna]
				honrada = honrada and (desviada or (dibujo > 0.92 if tr.llega else (real > 0.75 or dibujo < 0.85)))
		_check(exacta, "%s: línea exacta en la nave y en todas las superficies" % Nivel.LISTA[nivel]["nombre"])
		_check(honrada, "%s: la línea solo parece llegar a la Luna cuando llega" % Nivel.LISTA[nivel]["nombre"])
		tr.free()
		m.free()

## Un obstáculo de cerca está donde se ve, y siempre se acerca sin saltos.
func _probar_lente() -> void:
	for p: String in PANTALLAS:
		var bien := true
		var crece := true
		for grados in range(0, 360, 15):
			var u := Vector2.from_angle(deg_to_rad(grados))
			var ant := Vector3.ZERO
			for d in range(60, int(Escala.VER), 5):
				var o := Escala.obstaculo(u * d, 40.0, PANTALLAS[p])
				if d - 40 <= Escala.CERCA:
					bien = bien and Vector2(o.x, o.y).distance_to(u * d) < 0.01 and is_equal_approx(o.z, 40.0)
				var lejos := Vector2(o.x, o.y).length()
				bien = bien and absf(o.x) <= PANTALLAS[p].x and absf(o.y) <= PANTALLAS[p].y
				if ant != Vector3.ZERO:
					crece = crece and o.z <= ant.z + 0.001 and lejos > ant.x - 0.001 and lejos - ant.x < 12.0
				ant = Vector3(lejos, 0.0, o.z)
		_check(bien, "obstáculos, %s: de cerca, a tamaño real; y siempre en pantalla" % p)
		_check(crece, "obstáculos, %s: se acercan y crecen sin saltos" % p)

func _probar_pantalla(nombre: String, radio: float, lejos: float, pantalla: String, medio: Vector2) -> void:
	var contacto := true
	var visible := true
	var entero := true
	var creciente := true
	for grados in range(0, 360, 5):
		var dir := Vector2.from_angle(deg_to_rad(grados))
		var hueco_ant := -1.0
		for h: float in [0.0, 5.0, 40.0, 100.0, 139.0, 141.0, 200.0, 300.0, 450.0, 700.0, 1000.0,
				1600.0, 2500.0, 4000.0, 6000.0, 8000.0, 12000.0]:
			var hacia := dir * (h + MITAD + radio)
			var nave := Vector2(0, Escala.bajada_nave(hacia, radio, lejos, medio))
			var a := Escala.astro(hacia, radio, lejos, medio, nave)
			var c := nave + Vector2(a.x, a.y)
			var hueco := Vector2(a.x, a.y).length() - a.z - MITAD
			if h < Escala.CERCA:
				contacto = contacto and absf(hueco - h) < 0.01 and is_equal_approx(a.z, radio)
			creciente = creciente and hueco > hueco_ant - 0.01
			hueco_ant = hueco
			# el punto de la superficie más próximo a la nave, en pantalla
			var suelo := c - dir * a.z
			visible = visible and absf(suelo.x) <= medio.x and absf(suelo.y) <= medio.y
			if h >= Escala.LEJOS:
				entero = entero and absf(c.x) + a.z <= medio.x and absf(c.y) + a.z <= medio.y
	_check(contacto, "%s, %s: de cerca, hueco dibujado = altura real" % [nombre, pantalla])
	_check(creciente, "%s, %s: el hueco nunca encoge al alejarse" % [nombre, pantalla])
	_check(visible, "%s, %s: la superficie siempre queda en pantalla" % [nombre, pantalla])
	_check(entero, "%s, %s: desde lejos el disco cabe entero" % [nombre, pantalla])

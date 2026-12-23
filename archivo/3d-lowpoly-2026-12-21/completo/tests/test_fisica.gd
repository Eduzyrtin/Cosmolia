extends SceneTree
## Pruebas headless del modelo de física FASE 10 (mundo 2D real: la Tierra y
## la Luna son discos circulares verdaderos; hitbox = círculo dibujado).
## Uso: godot --headless --path . --script tests/test_fisica.gd

var _fallos := 0

func _check(cond: bool, nombre: String) -> void:
	if cond:
		print("OK   ", nombre)
	else:
		_fallos += 1
		print("FALLO ", nombre)

func _hasta_toque(f: FisicaCohete) -> void:
	var n := 0
	while f.fin == "" and n < 12000:
		f.paso(1.0 / 60.0, false, 0.0)
		n += 1

func _initialize() -> void:
	print("--- pruebas de fisica.gd (FASE 10: mundo 2D real) ---")
	var f := FisicaCohete.new()
	_check(f.relacion_empuje_peso() > 1.0, "T/W inicial > 1 (puede despegar)")
	# en plataforma sin empuje: quieto
	var pos0 := f.pos
	for i in range(60):
		f.paso(1.0 / 60.0, false, 0.0)
	_check(f.pos == pos0 and f.fin == "", "en plataforma sin empuje no se mueve")
	# empuje máximo: despega y sube
	var t := 0.0
	var ultimo_h := -1.0
	var monotono := true
	while f.fin == "" and t < 600.0:
		f.paso(1.0 / 60.0, true, 0.0)
		t += 1.0 / 60.0
		if f.h < ultimo_h:
			monotono = false
		ultimo_h = f.h
	_check(f.h > 0.0, "con empuje despega (h=%.0f m en %.0f s)" % [f.h, t])
	_check(monotono, "la altitud crece de forma monotona con empuje pleno")
	# empuje pleno hasta la Luna: choca contra su disco (ángulo/torcido)
	_check(f.fin == "chocado", "empuje pleno hasta la meta choca (fin=%s)" % f.fin)
	var d_meta: float = (f.pos - FisicaCohete.centro_luna()).length()
	_check(abs(d_meta - (FisicaCohete.R_JUEGO_L + FisicaCohete.MITAD_NAVE)) < 1e-6,
		"el choque lunar ocurre sobre el disco (d=%.1f)" % d_meta)
	_check(f.combustible < FisicaCohete.M_COMB_INI, "el combustible se consume")
	# FASE 10: gravedad newtoniana de los dos astros (vector, en el plano)
	var g := FisicaCohete.new()
	var g_suelo := g.gravedad_vec(Vector2(0.0, -FisicaCohete.R_JUEGO_T))
	_check(abs(g_suelo.length() - FisicaCohete.G0) < 0.05,
		"gravedad terrestre en la superficie ≈ G0 (%.3f)" % g_suelo.length())
	_check(g.gravedad_vec(Vector2(0.0, -5000.0)).length() < g_suelo.length(),
		"la gravedad terrestre decae con la altura")
	# la gravedad es RADIAL: en cualquier punto tira hacia el centro del astro
	var radial := true
	for p in [Vector2(5000.0, 0.0), Vector2(0.0, 5000.0),
			Vector2(-5000.0, 0.0), Vector2(4000.0, 4000.0)]:
		var a := g.gravedad_vec(p)
		if a.dot(-p.normalized()) <= 0.0:
			radial = false
	_check(radial, "la gravedad es radial (hacia el centro venga de donde venga)")
	# en la superficie lunar manda la Luna (G_LUNA) y tira hacia su centro.
	# OJO: con la escala nueva (R_JUEGO_T=3840, R_JUEGO_L=512, H_META=8000)
	# la Tierra tira ~1.15 m/s² donde está la Luna; el neto lunar es
	# ≈ G_LUNA − 1.15 ≈ 4.05. La Luna sigue mandando (y su pozo alcanza
	# ~528 m sobre su superficie).
	var c_l := FisicaCohete.centro_luna()
	var g_luna_sup := g.gravedad_vec(c_l + Vector2(0.0, FisicaCohete.R_JUEGO_L))
	_check(g_luna_sup.dot(Vector2(0.0, -1.0)) > FisicaCohete.G_LUNA * 0.7,
		"en la superficie lunar la gravedad tira hacia el centro lunar (%.2f)" % g_luna_sup.length())
	_check(g.densidad_rel(FisicaCohete.H_META) < 0.01, "casi sin atmósfera arriba")
	# FASE 10 (pedido del propietario): ÓRBITA REAL alrededor de la Tierra.
	# Con la velocidad circular v=√(g·r) la nave queda en órbita: el radio se
	# mantiene (sin chocar ni escapar) durante 60 s simulados.
	var o := FisicaCohete.new()
	var r0 := FisicaCohete.R_JUEGO_T + FisicaCohete.MITAD_NAVE + 2000.0
	o.pos = Vector2(0.0, -r0)
	o.vel = Vector2(sqrt(FisicaCohete.G0 * FisicaCohete.R_JUEGO_T * FisicaCohete.R_JUEGO_T / r0), 0.0)
	o.en_plataforma = false
	var r_min := 1e18
	var r_max := 0.0
	var ang_recorrido := 0.0
	var ang_ant: float = atan2(o.pos.y, o.pos.x)
	for i in range(3600):
		o.paso(1.0 / 60.0, false, 0.0)
		var rr := o.pos.length()
		r_min = min(r_min, rr)
		r_max = max(r_max, rr)
		var ang: float = atan2(o.pos.y, o.pos.x)
		ang_recorrido += fposmod(ang - ang_ant + PI, TAU) - PI
		ang_ant = ang
	_check(o.fin == "", "la órbita no termina la partida (fin=%s)" % o.fin)
	_check(r_min > r0 * 0.75 and r_max < r0 * 1.25,
		"el radio orbital se mantiene 60 s ([%.0f, %.0f] sobre %.0f)" % [r_min, r_max, r0])
	_check(abs(ang_recorrido) > 0.5, "la nave DA VUELTAS alrededor de la Tierra (%.2f rad en 60 s)" % abs(ang_recorrido))
	# FASE 10: hitbox circular VERDADERA de la Tierra: la nave que viene de
	# lado choca/aterriza contra el CÍRCULO (no contra un plano): contacto a
	# |pos| = R_JUEGO_T+MITAD_NAVE desde cualquier dirección. Con las patas
	# hacia el centro (ángulo radial) el contacto es suave y permite seguir.
	var h_t := FisicaCohete.new()
	h_t.en_plataforma = false
	h_t.pos = Vector2(5000.0, 0.0)  # fuera del disco (R_JUEGO_T=3840)
	h_t.vel = Vector2(-60.0, 0.0)  # cae de lado hacia el centro
	h_t.angulo = PI / 2.0          # patas hacia el centro terrestre al tocar
	_hasta_toque(h_t)
	_check(h_t.en_plataforma and abs(h_t.pos.length() - (FisicaCohete.R_JUEGO_T + FisicaCohete.MITAD_NAVE)) < 1e-6,
		"contacto terrestre = círculo (|pos|=%.1f)" % h_t.pos.length())
	# aterrizar suavemente en la Tierra permite SEGUIR JUGANDO: despegar de
	# nuevo desde donde se haya aterrizado (patas hacia el centro)
	_check(h_t.fin == "", "aterrar suave en la Tierra no acaba la partida")
	var h_subio := h_t.pos.length()
	for i in range(300):
		h_t.paso(1.0 / 60.0, true, 0.0)
	_check(h_t.pos.length() > h_subio + 100.0,
		"desde el aterrizaje lateral se vuelve a despegar (%.0f → %.0f)" % [h_subio, h_t.pos.length()])
	# pasar de lado de la luna NO acaba la partida en su superficie: la nave
	# pasa a 1100 m del centro lunar (fuera del equilibrio ~972 m, manda la
	# Tierra) con velocidad tangencial 30 m/s: el pozo la desvía pero no la
	# frena hasta el disco (radio 512 + MITAD_NAVE)
	Luna.x_obj = 0.0
	var z := FisicaCohete.new()
	z.en_plataforma = false
	z.pos = Vector2(0.0, FisicaCohete.centro_luna().y + 1100.0)
	z.vel = Vector2(30.0, 0.0)  # pasa de lado con deriva tangencial
	var paso_lado := 0
	while z.fin == "" and paso_lado < 600:
		z.paso(1.0 / 60.0, false, 0.0)
		paso_lado += 1
	_check(z.fin == "", "pasar de lado de la luna no acaba la partida (%s)" % z.fin)
	var n2 := 0
	while z.fin == "" and n2 < 20000:
		z.paso(1.0 / 60.0, false, 0.0)
		n2 += 1
	# FASE 9/10: la Tierra NO acaba la partida (no es condición de victoria):
	# al caer suavemente a ella la nave queda de pie y se puede seguir jugando;
	# sólo el disco lunar da victoria/derrota.
	_check(z.fin == "" or z.motivo_fin.contains("Tierra"),
		"pasar de largo junto a la luna y caer a la Tierra sigue en juego (%s)" % z.fin)
	Luna.x_obj = 0.0
	# choque por velocidad radial
	var b := FisicaCohete.new()
	b.en_plataforma = false
	b.pos = Vector2(0.0, FisicaCohete.centro_luna().y + FisicaCohete.R_JUEGO_L + FisicaCohete.MITAD_NAVE + 200.0)
	b.vel = Vector2(0.0, -200.0)  # sube rápido hacia la Luna
	b.angulo = PI  # patas hacia el centro lunar
	_hasta_toque(b)
	_check(b.fin == "chocado", "impacto rápido = chocado")
	# choque por deriva tangencial
	var c := FisicaCohete.new()
	c.en_plataforma = false
	c.pos = Vector2(0.0, FisicaCohete.centro_luna().y + FisicaCohete.R_JUEGO_L + FisicaCohete.MITAD_NAVE + 200.0)
	c.vel = Vector2(20.0, -2.0)  # deriva tangencial > V_CHOCAR_X (15)
	c.angulo = PI
	_hasta_toque(c)
	_check(c.fin == "chocado", "deriva tangencial al tocar = chocado")
	# mapa de altura: 0 en el suelo y monótono (constante histórica)
	_check(FisicaCohete.mapa_altura(0.0) == 0.0, "mapa_altura(0)=0")
	var mono := true
	var ant := -1.0
	for alt in [100.0, 1000.0, 10000.0, 40000.0, 70000.0, 200000.0]:
		var m := FisicaCohete.mapa_altura(alt)
		if m <= ant:
			mono = false
		ant = m
	_check(mono, "mapa_altura monótono")
	# giro de 360° con inercia: empieza lento, acelera hasta un tope, puede dar
	# vueltas completas y al soltar se frena hasta pararse
	var r := FisicaCohete.new()
	for i in range(10):
		r.paso(1.0 / 60.0, false, 1.0)
	var paso1: float = r.angulo
	for i in range(10):
		r.paso(1.0 / 60.0, false, 1.0)
	var paso2: float = r.angulo - paso1
	_check(paso2 > paso1 and paso1 > 0.0,
		"el giro empieza lento y acelera (1º sexto: %.4f rad, 2º: %.4f)" % [paso1, paso2])
	for i in range(120):
		r.paso(1.0 / 60.0, false, 1.0)
	_check(r.omega > FisicaCohete.V_GIRO_MAX - 0.05,
		"el giro acelera hasta su tope (%.2f rad/s)" % r.omega)
	for i in range(600):
		r.paso(1.0 / 60.0, false, 1.0)
	_check(r.angulo > 2.0 * PI, "puede dar vueltas completas (ang=%.1f rad)" % r.angulo)
	var omega_soltar := r.omega
	for i in range(120):
		r.paso(1.0 / 60.0, false, 0.0)
	_check(r.omega > 0.0 and r.omega < omega_soltar,
		"en la atmósfera el freno aéreo frena poco pero frena (%.2f → %.2f rad/s)" % [omega_soltar, r.omega])
	_check(r.angulo > 2.0 * PI, "al soltar el ángulo se mantiene (no vuelve a posición)")
	# en el espacio la inercia es real: el giro se mantiene sin frenarse
	var s := FisicaCohete.new()
	s.en_plataforma = false
	s.pos = Vector2(0.0, -(FisicaCohete.R_JUEGO_T + FisicaCohete.MITAD_NAVE + 2500.0))
	s.vel = Vector2(0.0, -50.0)
	s.angulo = 0.4
	s.omega = 1.0
	for i in range(60):
		s.paso(1.0 / 60.0, false, 0.0)
	_check(abs(s.omega - 1.0) < 0.05, "en el espacio la rotación se mantiene (inercia real)")
	_check(s.angulo > 0.4 and s.angulo < 1.6, "el ángulo progresa sin volver atrás")
	# FASE 9/10: para aterrizar hay que girar la nave DERECHA (patas hacia el
	# centro del astro): el ángulo del impacto se mide contra el «arriba» local.
	# OJO (escala nueva: R_JUEGO_L=512, H_META=8000): desde 200 m sobre la
	# superficie (744 m del centro) ya manda la Luna (~1.9 frente a ~1.0 m/s²
	# de la Tierra), así que la nave llega con velocidad de aproximación (-30)
	# en vez de -2, con margen de sobra para los límites de aterrizaje.
	var q := FisicaCohete.new()
	q.en_plataforma = false
	q.pos = Vector2(0.0, FisicaCohete.centro_luna().y + FisicaCohete.R_JUEGO_L + FisicaCohete.MITAD_NAVE + 200.0)
	q.vel = Vector2(0.0, -30.0)
	q.angulo = 0.5  # torcida: > ANG_CHOCAR (≈26°)
	_hasta_toque(q)
	_check(q.fin == "chocado" and q.motivo_fin.contains("inclinación"),
		"aterrizar torcida = chocado (%s)" % q.motivo_fin)
	# el ángulo no tiene tope: una vuelta completa devuelve a patas al centro
	var w := FisicaCohete.new()
	w.en_plataforma = false
	w.pos = Vector2(0.0, FisicaCohete.centro_luna().y + FisicaCohete.R_JUEGO_L + FisicaCohete.MITAD_NAVE + 200.0)
	w.vel = Vector2(0.0, -30.0)
	w.angulo = TAU + PI + 0.05  # una vuelta y 3°: patas hacia el centro
	_hasta_toque(w)
	_check(w.fin == "aterrizado", "una vuelta completa y derecha = aterrizado")
	var v := FisicaCohete.new()
	v.en_plataforma = false
	v.pos = Vector2(0.0, FisicaCohete.centro_luna().y + FisicaCohete.R_JUEGO_L + FisicaCohete.MITAD_NAVE + 200.0)
	v.vel = Vector2(0.0, -30.0)
	v.angulo = -TAU + PI + 0.1  # una vuelta hacia atrás y 6°: patas al centro
	_hasta_toque(v)
	_check(v.fin == "aterrizado", "giro hacia atrás y derecha = aterrizado")
	# FASE 9/10: empuje inverso (↓): frena la subida y gasta combustible;
	# ↑+↓ a la vez se cancelan; ↓ en la plataforma no lanza
	var inv := FisicaCohete.new()
	inv.en_plataforma = false
	inv.pos = Vector2(0.0, -(FisicaCohete.R_JUEGO_T + FisicaCohete.MITAD_NAVE + 1000.0))
	inv.vel = Vector2(0.0, -100.0)
	var comb_inv := inv.combustible
	for i in range(60):
		inv.paso(1.0 / 60.0, false, 0.0, true)
	_check(inv.vel.length() < 95.0, "el empuje inverso frena la subida (%.1f m/s)" % inv.vel.length())
	_check(inv.combustible < comb_inv, "el empuje inverso gasta combustible")
	var ambos := FisicaCohete.new()
	ambos.en_plataforma = false
	ambos.pos = Vector2(0.0, -(FisicaCohete.R_JUEGO_T + FisicaCohete.MITAD_NAVE + 1000.0))
	ambos.vel = Vector2(0.0, -100.0)
	for i in range(30):
		ambos.paso(1.0 / 60.0, true, 0.0, true)  # ↑+↓: thrust neto 0
	_check(abs(ambos.vel.length() - 100.0) < 6.0, "↑+↓ se cancelan (%.1f m/s)" % ambos.vel.length())
	var pad := FisicaCohete.new()
	for i in range(60):
		pad.paso(1.0 / 60.0, false, 0.0, true)
	_check(pad.pos == pad0_check() and pad.en_plataforma, "↓ en la plataforma no lanza")
	print("--- %s ---" % ("SIN FALLOS" if _fallos == 0 else "%d FALLOS" % _fallos))
	quit(1 if _fallos > 0 else 0)

func pad0_check() -> Vector2:
	return Vector2(0.0, -(FisicaCohete.R_JUEGO_T + FisicaCohete.MITAD_NAVE))

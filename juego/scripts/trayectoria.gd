class_name Trayectoria
extends Node2D
## Por dónde iría la nave si se apagara el motor ahora: una línea de puntos
## que acaba en una marca sobre el suelo. Usa la misma gravedad que la física.
## La marca avisa con el color de peligro si ese golpe rompería la nave.
## Alrededor de cada luna, un círculo tenue enseña hasta dónde atrae: el del
## destino siempre, y los de las lunas de paso al tenerlas cerca.
##
## Cuánto se ve lo deciden las pistas (Ajustes.pistas): la línea entera, solo
## los próximos JUSTO segundos, o nada. Calcularse, se calcula siempre.
##
## Mientras dura una tormenta solar (Clima) no se ve nada de esto.
##
## Con una luna que se mueve, la línea se dibuja vista desde ella: si acaba en
## la luna, es que la nave y la luna coincidirán allí.

const PASO := 0.3       # segundos de cada paso del cálculo
const CADA := 2         # se guarda un punto de cada tantos pasos
const PUNTOS := 130     # 78 s de vuelo: si no llega a la Luna, falta impulso
const BORDE := 60       # puntos del círculo del campo lunar
const LLEGA := 600.0    # pasar a esta altura de la Luna ya cuenta como llegar
const JUSTO := 14.0     # segundos de línea que se enseñan con las pistas justas

var toca: Astro         # el astro en que acaba, si acaba en alguno
var orbita := false     # o si se queda dando vueltas a una luna
var llega := false      # pasa lo bastante cerca del destino para posarse
var toque := Vector2.ZERO    # punto del suelo donde acaba
var v_toque := 0.0      # y velocidad con que llegaría
var puntos := PackedVector2Array()
var tiempos := PackedFloat32Array()  # reloj del vuelo en cada punto
var t_toque := 0.0      # y al tocar el suelo
var marca: Node2D       # la del suelo: aparte, para que no la repinte la gama

var a_ciegas := false   # una tormenta solar la apaga
var _mundo: Mundo
var _punto: Texture2D = preload("res://assets/tex/suave.png")
var _reloj := 0.0
var _faltan := 0        # fotogramas hasta volver a calcular
var _borde_visible := 0.0
var _t := 0.0
var _pos := Vector2.ZERO
var _manda: Astro

func _init(mundo: Mundo) -> void:
	_mundo = mundo
	marca = Node2D.new()
	marca.z_as_relative = false
	marca.z_index = Mundo.Z_GAMA + 1
	marca.draw.connect(_pintar_marca)
	add_child(marca)

func actualizar(dt: float, f: FisicaCohete) -> void:
	_reloj += dt
	_faltan -= 1
	_t = f.t
	_pos = f.pos
	_manda = f.astro()
	a_ciegas = f.clima != null and f.clima.a_ciegas(f.t)
	if f.en_plataforma or f.fin != "":
		olvidar()
		_faltan = 0
	elif _faltan <= 0:
		calcular(f)
		# sin motor ni aire la línea no cambia: basta con repasarla
		_faltan = 1 if f.quemando or f.tocando or f.h < 1500.0 else 12
	# cerca del suelo la vista está tan comprimida que saldría deformado
	_borde_visible = smoothstep(700.0, 1800.0, f.altura()) * smoothstep(1800.0, 3800.0, f.h)
	queue_redraw()
	marca.queue_redraw()

## ¿Se le enseña al jugador dónde va a caer?
func ve_toque() -> bool:
	return toca != null and not a_ciegas and not puntos.is_empty() and (Ajustes.pistas == Ajustes.TODAS
		or (Ajustes.pistas == Ajustes.JUSTAS and t_toque - _t < JUSTO))

func olvidar() -> void:
	puntos.clear()
	tiempos.clear()
	toca = null
	orbita = false
	llega = false

func calcular(f: FisicaCohete) -> void:
	olvidar()
	const RT := FisicaCohete.R_JUEGO_T + FisicaCohete.MITAD_NAVE
	var meta := f.destino()
	var p := f.pos
	var v := f.vel
	var t := f.t
	# los puntos caen en instantes fijos del reloj, para que la nave pase por
	# encima de ellos en vez de arrastrarlos
	var dt := PASO * CADA - fmod(_reloj, PASO * CADA)
	var vuelta := 0.0
	var aqui := f.astro()
	var ant := p - aqui.centro(t)
	var a := FisicaCohete.gravedad_vec(p, t)
	for i in PUNTOS * CADA:
		v += a * dt * 0.5
		p += v * dt
		t += dt
		a = FisicaCohete.gravedad_vec(p, t)
		var alt := p.length() - RT
		if alt < 3000.0:
			var tela := 1.0 if f.vuelta and alt < FisicaCohete.H_PARACAIDAS else 0.0
			a -= v * minf(0.5 * v.length() * FisicaCohete.roce_en(alt, tela) / f.masa, 1.0 / PASO)
			if f.clima != null and not f.vuelta:
				a += f.clima.empuja(p, alt, t)
		a += Caracter.empuja(aqui, p, v, t)
		v += a * dt * 0.5
		dt = PASO
		var m := FisicaCohete.astro_en(p, t)
		var l := p - m.centro(t)
		var dl := l.length()
		if m == meta and dl < m.radio + FisicaCohete.MITAD_NAVE + LLEGA:
			llega = true
		if dl <= m.radio + FisicaCohete.MITAD_NAVE:
			toca = m
			t_toque = t
			toque = m.centro(f.t) + l.normalized() * m.radio
			v_toque = absf((v - m.vel(t)).dot(l.normalized()))
			return
		if m != aqui:
			aqui = m
			vuelta = 0.0
		elif m.es_luna():
			vuelta += ant.angle_to(l)
			if absf(vuelta) > TAU * 0.96:
				orbita = true
				return
		ant = l
		if i % CADA == 0:
			puntos.append(p)
			tiempos.append(t)
	orbita = aqui.es_luna()  # sigue dentro del campo sin tocarla

func _draw() -> void:
	if Ajustes.pistas == Ajustes.NINGUNA or a_ciegas:
		return
	if _borde_visible > 0.0:
		for i in range(1, Nivel.astros.size()):
			var l := Nivel.astros[i]
			var a := _borde_visible
			if i > 1:
				a *= 1.0 - smoothstep(2.2, 3.4, _pos.distance_to(l.centro(_t)) / l.campo)
			if a <= 0.0 or (_manda.es_luna() and _manda != l):
				continue
			var c := _mundo.campo_px(i)
			for k in BORDE:
				var p := Vector2(c.x, c.y) + Vector2.from_angle(TAU * k / BORDE - _mundo.rotacion()) * c.z
				_poner(p, 10.0, Color(Mallas.CREMA, 0.62 * a))
	var nave := _mundo.nave_px()
	var buena := orbita or (toca != null and toca.es_luna())
	var color := Color("#ffe3a6") if buena else Color("#ffb765")
	for i in puntos.size():
		var q := _mundo.a_pantalla(puntos[i], tiempos[i])
		var a := smoothstep(30.0, 60.0, q.distance_to(nave))
		if Ajustes.pistas == Ajustes.JUSTAS:
			a *= 1.0 - smoothstep(0.35, 1.0, (tiempos[i] - _t) / JUSTO)
			if a <= 0.0 and tiempos[i] > _t + JUSTO:
				break
		elif toca == null:
			a *= 1.0 - smoothstep(0.6, 1.0, float(i) / PUNTOS)
		_poner(q, 11.0, Color(color, 0.95 * a))

func _pintar_marca() -> void:
	if not ve_toque():
		return
	var m := _mundo.a_pantalla(toque, _t)
	var mal := toca.agujero or FisicaCohete.pasa(v_toque, FisicaCohete.tope_caida(toca))
	var c := UiEstilo.PELIGRO if mal else UiEstilo.TEXTO
	marca.draw_texture_rect(_punto, Rect2(m - Vector2.ONE * 17.0, Vector2.ONE * 34.0), false, Color(c, 0.5))
	marca.draw_arc(m, 9.0, 0.0, TAU, 28, c, 2.0, true)

func _poner(p: Vector2, tam: float, color: Color) -> void:
	draw_texture_rect(_punto, Rect2(p.x - tam * 0.5, p.y - tam * 0.5, tam, tam), false, color)

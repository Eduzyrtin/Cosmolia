class_name Flora
extends Node2D
## V3 vegetación del boceto (20-dic): siluetas casi negras (Polygon2D/
## Line2D) con el reparto del boceto: dominante el TALLO FINO CON
## CABEZUELAS (52 %), juncos (20 %), hierbas (10 %), hojas lanceoladas
## (8 %), árbol de copas en abanico (6 %) y roseta/arbusto solo como
## acento (4 %). Cada fila comparte un ShaderMaterial de viento
## (shaders/viento.gdshader) cuyo vértice desplaza la punta más que la base.

## Construye una fila de siluetas ancha ancha px, centrada en el origen y
## con las bases en y=0 (crecen hacia -y). escala agranda las plantas;
## alto = altura de referencia del shader de viento (factor punta/base).
static func fila(semilla: int, color: Color, escala: float, z: int,
		ancho: float, amp: float, vel: float, alto: float) -> Node2D:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var nodo := Node2D.new()
	nodo.z_index = z
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/viento.gdshader")
	sm.set_shader_parameter("alto", alto)
	sm.set_shader_parameter("amp", amp)
	sm.set_shader_parameter("vel", vel)
	var n := int(ancho / 24.0)
	for i in n:
		var x := rnd.randf_range(-ancho / 2.0, ancho / 2.0)
		var tipo := rnd.randi_range(0, 99)
		var planta: Node2D
		if tipo < 52:
			planta = _tallo_cabezuelas(rnd, escala, color, sm)
		elif tipo < 72:
			planta = _poligono(_junco(rnd, escala), color, sm)
		elif tipo < 82:
			planta = _poligono(_hierba(rnd, escala), color, sm)
		elif tipo < 90:
			planta = _hojas_lanceoladas(rnd, escala, color, sm)
		elif tipo < 96:
			planta = _arbol_abanico(rnd, escala, color, sm)
		else:
			planta = _poligono(_arbusto(rnd, escala), color, sm)
		planta.position = Vector2(x, 0.0)
		nodo.add_child(planta)
	return nodo

static func _poligono(pts: PackedVector2Array, color: Color,
		sm: ShaderMaterial) -> Polygon2D:
	var p := Polygon2D.new()
	p.polygon = pts
	p.color = color
	p.material = sm
	return p

static func _linea(pts: PackedVector2Array, ancho: float, color: Color,
		sm: ShaderMaterial) -> Line2D:
	var l := Line2D.new()
	l.points = pts
	l.width = ancho
	l.default_color = color
	l.begin_cap_mode = Line2D.LINE_CAP_ROUND
	l.end_cap_mode = Line2D.LINE_CAP_ROUND
	l.joint_mode = Line2D.LINE_JOINT_ROUND
	l.material = sm
	return l

## Junco: hoja fina y larga en forma de cuña curvada, de base estrecha
## a punta casi nula (polígono afilado).
static func _junco(rnd: RandomNumberGenerator, escala: float) -> PackedVector2Array:
	var h: float = rnd.randf_range(60.0, 190.0) * escala
	var curva: float = rnd.randf_range(-0.3, 0.3) * h
	var w0: float = rnd.randf_range(1.4, 3.2) * escala
	var s := 8
	var pts := PackedVector2Array()
	for i in s + 1:
		var t := float(i) / float(s)
		pts.append(Vector2(curva * t * t - w0 * pow(1.0 - t, 1.3), -h * t))
	for i in range(s, -1, -1):
		var t := float(i) / float(s)
		pts.append(Vector2(curva * t * t + w0 * pow(1.0 - t, 1.3), -h * t))
	return pts

## Hierba alta: hoja más corta y muy arqueada (arco senoidal).
static func _hierba(rnd: RandomNumberGenerator, escala: float) -> PackedVector2Array:
	var h: float = rnd.randf_range(34.0, 110.0) * escala
	var curva: float = rnd.randf_range(-0.6, 0.6) * h
	var w0: float = rnd.randf_range(0.9, 2.0) * escala
	var s := 8
	var pts := PackedVector2Array()
	for i in s + 1:
		var t := float(i) / float(s)
		var bx: float = curva * sin(t * PI * 0.5)
		var hw: float = w0 * (1.0 - t)
		pts.append(Vector2(bx - hw, -h * t))
	for i in range(s, -1, -1):
		var t := float(i) / float(s)
		var bx: float = curva * sin(t * PI * 0.5)
		var hw: float = w0 * (1.0 - t)
		pts.append(Vector2(bx + hw, -h * t))
	return pts

## Tallo fino con cabezuelas (TIPO DOMINANTE del boceto): tallo curvo
## casi desnudo que remata en una cabezuela redondeada, con a veces una
## ramita lateral con otra cabezuela menor. Es el perfil que se ve a
## miles en el boceto-09: puntas finas contra el cielo, no masas.
static func _tallo_cabezuelas(rnd: RandomNumberGenerator, escala: float,
		color: Color, sm: ShaderMaterial) -> Node2D:
	var h: float = rnd.randf_range(70.0, 190.0) * escala
	var curva: float = rnd.randf_range(-0.18, 0.18) * h
	var tallo := PackedVector2Array()
	for i in 5:
		var t := float(i) / 4.0
		tallo.append(Vector2(curva * t * t, -h * t))
	var nodo := _linea(tallo, 1.5 * escala, color, sm)
	var punta := Vector2(curva, -h)
	# cabezuela principal en la punta
	var p := Polygon2D.new()
	p.polygon = _trasladar(_cabezuelas(rnd, escala, rnd.randf_range(4.5, 8.0)),
		punta)
	p.color = color
	p.material = sm
	nodo.add_child(p)
	# a veces, una ramita lateral con cabezuela menor
	if rnd.randf() < 0.55:
		var t := rnd.randf_range(0.55, 0.82)
		var base := Vector2(curva * t * t, -h * t)
		var lado := 1.0 if rnd.randf() < 0.5 else -1.0
		var rama := PackedVector2Array([base, base + Vector2(lado * rnd.randf_range(8.0, 16.0) * escala,
			-rnd.randf_range(10.0, 20.0) * escala)])
		var ramita := _linea(rama, 1.1 * escala, color, sm)
		nodo.add_child(ramita)
		var q := Polygon2D.new()
		q.polygon = _trasladar(_cabezuelas(rnd, escala, rnd.randf_range(3.0, 5.5)), rama[1])
		q.color = color
		q.material = sm
		nodo.add_child(q)
	# a veces, una hojita pequeña a media altura
	if rnd.randf() < 0.3:
		var t := rnd.randf_range(0.3, 0.55)
		var base := Vector2(curva * t * t, -h * t)
		var d := Vector2(1.0 if rnd.randf() < 0.5 else -1.0, -0.7).normalized()
		var hoja := Polygon2D.new()
		hoja.polygon = _trasladar(_lanceolada(rnd, escala, d, 12.0, 24.0), base)
		hoja.color = color
		hoja.material = sm
		nodo.add_child(hoja)
	return nodo

## Cabezuelas: disco redondeado y algo achatado con ruido de borde,
## centrado en el origen (se traslada a la punta del tallo).
static func _cabezuelas(rnd: RandomNumberGenerator, escala: float, radio: float) -> PackedVector2Array:
	var s := 10
	var pts := PackedVector2Array()
	for i in s:
		var a := TAU * float(i) / float(s)
		var r: float = radio * escala * rnd.randf_range(0.8, 1.2)
		pts.append(Vector2(cos(a) * r, sin(a) * r * 0.8))
	return pts

## Árbol con copas en abanico: tronco fino y, en la copa, un abanico de
## hojas lanceoladas largas radiando hacia arriba (el árbol del boceto).
static func _arbol_abanico(rnd: RandomNumberGenerator, escala: float,
		color: Color, sm: ShaderMaterial) -> Node2D:
	var h: float = rnd.randf_range(90.0, 170.0) * escala
	var curva: float = rnd.randf_range(-0.12, 0.12) * h
	var tronco := PackedVector2Array()
	for i in 5:
		var t := float(i) / 4.0
		tronco.append(Vector2(curva * t * t, -h * t))
	var nodo := _linea(tronco, 2.2 * escala, color, sm)
	var copa := Vector2(curva, -h)
	var nh := rnd.randi_range(5, 8)
	for k in nh:
		var a := lerpf(-1.15, 1.15, float(k) / float(maxi(nh - 1, 1))) + rnd.randf_range(-0.1, 0.1)
		var d := Vector2(sin(a), -cos(a) * 0.92 - 0.08).normalized()
		var hoja := Polygon2D.new()
		hoja.polygon = _trasladar(_lanceolada(rnd, escala, d, 30.0, 58.0), copa)
		hoja.color = color
		hoja.material = sm
		nodo.add_child(hoja)
	# dos ramitas medias con dos hojas cada una
	for r in 2:
		var t := rnd.randf_range(0.55, 0.8)
		var base := Vector2(curva * t * t, -h * t)
		var lado := 1.0 if r == 0 else -1.0
		var rama := PackedVector2Array([base, base + Vector2(lado * 12.0 * escala,
			-10.0 * escala)])
		nodo.add_child(_linea(rama, 1.2 * escala, color, sm))
		for k in 2:
			var d := Vector2(lado * rnd.randf_range(0.5, 1.0), -1.0).normalized()
			var hoja := Polygon2D.new()
			hoja.polygon = _trasladar(_lanceolada(rnd, escala, d, 18.0, 34.0), rama[1])
			hoja.color = color
			hoja.material = sm
			nodo.add_child(hoja)
	return nodo

## Tallo con hojas lanceoladas (en forma de lanza: ancho en el medio,
## punta y base afiladas) salidas en abanico.
static func _hojas_lanceoladas(rnd: RandomNumberGenerator, escala: float,
		color: Color, sm: ShaderMaterial) -> Node2D:
	var h: float = rnd.randf_range(50.0, 130.0) * escala
	var curva: float = rnd.randf_range(-0.25, 0.25) * h
	var tallo := PackedVector2Array()
	for i in 5:
		var t := float(i) / 4.0
		tallo.append(Vector2(curva * t * t, -h * t))
	var nodo := _linea(tallo, 1.6 * escala, color, sm)
	var hojas := rnd.randi_range(3, 5)
	for k in hojas:
		var t := rnd.randf_range(0.35, 1.0)
		var base := Vector2(curva * t * t, -h * t)
		var ang := rnd.randf_range(-1.15, 1.15) + (PI if rnd.randf() < 0.5 else 0.0)
		var d := Vector2(cos(ang), sin(ang) * 0.35 - 0.8).normalized()
		var hoja := _lanceolada(rnd, escala, d)
		var p := Polygon2D.new()
		p.polygon = _trasladar(hoja, base)
		p.color = color
		p.material = sm
		nodo.add_child(p)
	return nodo

## Hoja lanceolada: envolvente sinusoidal a lo largo de la dirección d.
static func _lanceolada(rnd: RandomNumberGenerator, escala: float,
		d: Vector2, l_min := 16.0, l_max := 38.0) -> PackedVector2Array:
	var L: float = rnd.randf_range(l_min, l_max) * escala
	var W: float = L * rnd.randf_range(0.2, 0.32)
	var bend: float = rnd.randf_range(-0.3, 0.3) * L
	var perp := d.orthogonal()
	var s := 8
	var pts := PackedVector2Array()
	for i in s + 1:
		var t := float(i) / float(s)
		var hw: float = W * 0.5 * pow(sin(PI * t), 1.2)
		var c: float = d.dot(perp) * 0.0 + t * L
		pts.append(Vector2(0, 0) + d * c + perp * (bend * sin(PI * t) - hw))
	for i in range(s, -1, -1):
		var t := float(i) / float(s)
		var hw: float = W * 0.5 * pow(sin(PI * t), 1.2)
		var c: float = t * L
		pts.append(Vector2(0, 0) + d * c + perp * (bend * sin(PI * t) + hw))
	return pts

static func _trasladar(pts: PackedVector2Array, off: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in pts:
		out.append(p + off)
	return out

## Arbusto redondo (ROSETA, solo acento: 4 %): mancha radial ruidosa,
## algo achatada y de menor radio que antes.
static func _arbusto(rnd: RandomNumberGenerator, escala: float) -> PackedVector2Array:
	var R: float = rnd.randf_range(10.0, 24.0) * escala
	var achatado: float = rnd.randf_range(0.6, 0.85)
	var s := 16
	var pts := PackedVector2Array()
	var ruido: Array = []
	for i in s:
		ruido.append(rnd.randf_range(-0.22, 0.28))
	for i in s:
		var a := TAU * float(i) / float(s)
		var r: float = R * (1.0 + ruido[i])
		pts.append(Vector2(cos(a) * r, -R * 0.95 + sin(a) * r * achatado))
	# unos tallos finos bajo el copete, como en el boceto
	return pts
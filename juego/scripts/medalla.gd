class_name Medalla
extends RefCounted
## Los dibujos de los logros: un disco con un icono de trazo. Conseguido, claro
## sobre la gama; sin conseguir, apagado.

static func pintar(c: CanvasItem, centro: Vector2, lado: float, clave: String, si: bool) -> void:
	var r := lado * 0.40
	if si:
		c.draw_circle(centro, r, Color(UiEstilo.DATO, 0.22), true, -1.0, true)
	c.draw_arc(centro, r, 0.0, TAU, 56, Color(UiEstilo.DATO, 0.95 if si else 0.28), lado * (0.028 if si else 0.018), true)
	var k := UiEstilo.TEXTO if si else Color(UiEstilo.DATO, 0.34)
	c.draw_set_transform(centro, 0.0, Vector2.ONE * r)
	_icono(c, clave, k, 0.085)
	c.draw_set_transform(Vector2.ZERO)

## En un cuadro de -1 a 1; `g` = grosor del trazo.
static func _icono(c: CanvasItem, clave: String, k: Color, g: float) -> void:
	match clave:
		"luna":  # la bandera
			_arco(c, Vector2(0, 1.35), 1.0, -2.2, -0.94, k, g)
			_linea(c, [Vector2(-0.18, 0.36), Vector2(-0.18, -0.60)], k, g)
			c.draw_colored_polygon(PackedVector2Array([Vector2(-0.18, -0.60), Vector2(0.46, -0.42), Vector2(-0.18, -0.14)]), k)
		"pluma":
			var eje := [Vector2(-0.46, 0.56), Vector2(-0.20, 0.14), Vector2(0.10, -0.20), Vector2(0.46, -0.52)]
			_linea(c, eje, k, g)
			for i in 4:
				var p := Vector2(-0.16, 0.10).lerp(Vector2(0.38, -0.44), i / 3.0)
				_linea(c, [p, p + Vector2(0.34 - 0.06 * i, 0.02)], k, g * 0.8)
				_linea(c, [p, p + Vector2(-0.02, -0.34 + 0.06 * i)], k, g * 0.8)
		"libro":
			for i in 3:
				_estrella(c, Vector2((i - 1) * 0.46, 0.10 if i != 1 else -0.14), 0.27, k)
		"diana":
			for r: float in [0.58, 0.34]:
				_arco(c, Vector2.ZERO, r, 0.0, TAU, k, g)
			_punto(c, Vector2.ZERO, 0.13, k)
		"ojo":
			_arco(c, Vector2(0, 0.42), 0.78, -PI * 0.80, -PI * 0.20, k, g)
			_arco(c, Vector2(0, -0.46), 0.78, PI * 0.20, PI * 0.80, k, g)
			_punto(c, Vector2(0, -0.02), 0.19, k)
		"vuelta":
			_arco(c, Vector2.ZERO, 0.50, -PI * 0.92, -PI * 0.10, k, g)
			_arco(c, Vector2.ZERO, 0.50, PI * 0.08, PI * 0.90, k, g)
			_punta(c, Vector2(0.50, -0.02), Vector2(0.15, 1.0), k)
			_punta(c, Vector2(-0.50, 0.02), Vector2(-0.15, -1.0), k)
		"ahorro", "gotas":  # el depósito, a medias o casi seco
			_linea(c, [Vector2(-0.34, -0.55), Vector2(-0.34, 0.55), Vector2(0.34, 0.55), Vector2(0.34, -0.55), Vector2(-0.34, -0.55)], k, g)
			var alto := 0.55 if clave == "ahorro" else 0.13
			c.draw_rect(Rect2(-0.23, 0.44 - alto, 0.46, alto), k)
			if clave == "gotas":
				_punto(c, Vector2(0, -0.02), 0.10, k)
				c.draw_colored_polygon(PackedVector2Array([Vector2(-0.09, -0.06), Vector2(0, -0.28), Vector2(0.09, -0.06)]), k)
		"prisa":  # un cronómetro
			_arco(c, Vector2(0, 0.08), 0.46, 0.0, TAU, k, g)
			_linea(c, [Vector2(0, 0.08), Vector2(0.20, -0.16)], k, g)
			_linea(c, [Vector2(0, -0.40), Vector2(0, -0.62)], k, g)
			_linea(c, [Vector2(-0.14, -0.62), Vector2(0.14, -0.62)], k, g)
		"orbita":
			_punto(c, Vector2.ZERO, 0.23, k)
			_elipse(c, 0.66, 0.28, -0.45, k, g)
			_punto(c, Vector2(0.60, -0.26), 0.10, k)
		"pozo":  # una espiral y la flecha que sale
			var pts: Array = []
			for i in 34:
				pts.append(Vector2.from_angle(i * 0.36) * (0.06 + 0.0135 * i))
			_linea(c, pts, k, g)
			_linea(c, [Vector2(0.22, -0.22), Vector2(0.56, -0.56)], k, g)
			_punta(c, Vector2(0.60, -0.60), Vector2(1, -1), k)
		"pelos":
			_punto(c, Vector2(-0.22, 0.14), 0.34, k)
			_linea(c, [Vector2(0.06, 0.62), Vector2(0.24, 0.20), Vector2(0.22, -0.20), Vector2(0.04, -0.50)], k, g)
			_punta(c, Vector2(0.0, -0.56), Vector2(-0.5, -1), k)
		"lunas":
			for i in 3:
				_punto(c, Vector2(-0.46 + 0.46 * i, 0.34 - 0.30 * i), 0.15 + 0.03 * i, k)
			_arco(c, Vector2(-0.23, 0.12), 0.32, -PI * 0.85, -PI * 0.30, k, g * 0.8)
			_arco(c, Vector2(0.23, -0.18), 0.32, -PI * 0.85, -PI * 0.30, k, g * 0.8)
		"ciegas":  # el sol
			_punto(c, Vector2.ZERO, 0.24, k)
			for i in 8:
				var u := Vector2.from_angle(TAU * i / 8.0)
				_linea(c, [u * 0.38, u * (0.64 if i % 2 == 0 else 0.54)], k, g)
		"caza":
			_estrella(c, Vector2(-0.16, 0.16), 0.40, k)
			for i in 3:
				var p := Vector2(0.10 + 0.10 * i, -0.22 + 0.16 * i)
				_linea(c, [p, p + Vector2(0.34, -0.34)], k, g * 0.8)
		"clases":  # una caja
			_linea(c, [Vector2(-0.48, -0.26), Vector2(0, -0.50), Vector2(0.48, -0.26), Vector2(0.48, 0.30), Vector2(0, 0.56), Vector2(-0.48, 0.30), Vector2(-0.48, -0.26)], k, g)
			_linea(c, [Vector2(-0.48, -0.26), Vector2(0, -0.02), Vector2(0.48, -0.26)], k, g)
			_linea(c, [Vector2(0, -0.02), Vector2(0, 0.56)], k, g)
		"atlas":
			_arco(c, Vector2.ZERO, 0.56, 0.0, TAU, k, g)
			_elipse(c, 0.24, 0.56, 0.0, k, g * 0.8)
			_linea(c, [Vector2(-0.56, 0), Vector2(0.56, 0)], k, g * 0.8)
		"naves":
			_linea(c, [Vector2(0, -0.62), Vector2(0.20, -0.26), Vector2(0.20, 0.28), Vector2(-0.20, 0.28), Vector2(-0.20, -0.26), Vector2(0, -0.62)], k, g)
			_linea(c, [Vector2(-0.20, 0.02), Vector2(-0.42, 0.44), Vector2(-0.20, 0.28)], k, g)
			_linea(c, [Vector2(0.20, 0.02), Vector2(0.42, 0.44), Vector2(0.20, 0.28)], k, g)
			_linea(c, [Vector2(0, 0.40), Vector2(0, 0.62)], k, g)
		"racha":  # tres días marcados
			_linea(c, [Vector2(-0.52, -0.42), Vector2(0.52, -0.42), Vector2(0.52, 0.50), Vector2(-0.52, 0.50), Vector2(-0.52, -0.42)], k, g)
			_linea(c, [Vector2(-0.52, -0.16), Vector2(0.52, -0.16)], k, g * 0.8)
			for i in 3:
				_punto(c, Vector2(-0.28 + 0.28 * i, 0.17), 0.10, k)
		"viaje":  # mundos en fila
			_linea(c, [Vector2(-0.56, 0.30), Vector2(-0.20, -0.16), Vector2(0.18, 0.16), Vector2(0.54, -0.32)], k, g * 0.7)
			for p: Vector2 in [Vector2(-0.56, 0.30), Vector2(-0.20, -0.16), Vector2(0.18, 0.16), Vector2(0.54, -0.32)]:
				_punto(c, p, 0.13, k)

## Un disco: draw_circle con los bordes suavizados no sale a esta escala.
static func _punto(c: CanvasItem, p: Vector2, r: float, k: Color) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		pts.append(p + Vector2.from_angle(TAU * i / 28.0) * r)
	c.draw_colored_polygon(pts, k)

static func _linea(c: CanvasItem, pts: Array, k: Color, g: float) -> void:
	c.draw_polyline(PackedVector2Array(pts), k, g, true)

static func _arco(c: CanvasItem, centro: Vector2, r: float, a: float, b: float, k: Color, g: float) -> void:
	c.draw_arc(centro, r, a, b, 36, k, g, true)

static func _elipse(c: CanvasItem, rx: float, ry: float, giro: float, k: Color, g: float) -> void:
	var pts := PackedVector2Array()
	for i in 41:
		pts.append(Vector2(cos(TAU * i / 40.0) * rx, sin(TAU * i / 40.0) * ry).rotated(giro))
	c.draw_polyline(pts, k, g, true)

static func _punta(c: CanvasItem, p: Vector2, hacia: Vector2, k: Color) -> void:
	var u := hacia.normalized() * 0.17
	c.draw_colored_polygon(PackedVector2Array([p + u, p - u * 0.6 + u.orthogonal(), p - u * 0.6 - u.orthogonal()]), k)

static func _estrella(c: CanvasItem, p: Vector2, r: float, k: Color) -> void:
	var pts := PackedVector2Array()
	for i in 10:
		pts.append(p + Vector2.from_angle(TAU * i / 10.0 - PI / 2.0) * r * (1.0 if i % 2 == 0 else 0.42))
	c.draw_colored_polygon(pts, k)

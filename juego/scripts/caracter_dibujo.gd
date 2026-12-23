class_name CaracterDibujo
extends Node2D
## Lo que se ve de Caracter: el hielo que brilla, los géiseres, el viento, el
## jardín… En metros desde el centro del astro. Hay uno detrás del disco, con lo
## que asoma, y otro delante, con lo que cubre el borde. Cada uno pinta una vez
## lo quieto y en cada fotograma lo que se mueve.

const CLARO := Color("#fff3dc")
const LUZ := Color("#ffe0aa")
const MEDIO := Color("#c98f4a")
const OSCURO := Color("#5a3a1c")

var _a: Astro
var _delante: bool
var _vivo := Node2D.new()
var _t := 0.0              # el reloj del vuelo: los géiseres van con él
var _reloj := 0.0
var _suave: Texture2D = preload("res://assets/tex/suave.png")
var _aire: Mesh           # guardada: draw_mesh no la sujeta, y se borraría sin pintarse
var _cosas: Array[Vector4] = []   # (ángulo, tamaño, forma, fase), al azar

func _init(astro: Astro, delante: bool) -> void:
	_a = astro
	_delante = delante
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 19 + int(astro.radio)
	for i in int(TAU * astro.radio / (19.0 if astro.caracter == Caracter.JARDIN else 34.0)):
		_cosas.append(Vector4(rnd.randf() * TAU - PI, rnd.randf(), rnd.randf(), rnd.randf() * TAU))
	_vivo.draw.connect(_pintar_vivo)
	add_child(_vivo)

func _process(dt: float) -> void:
	_reloj += dt
	if is_visible_in_tree():
		_vivo.queue_redraw()

func animar(t: float) -> void:
	_t = t

func _libre(ang: float, margen: float) -> bool:
	for z in _a.zonas:
		if absf(angle_difference(ang, z.x)) * _a.radio < z.y * 0.5 + margen:
			return false
	return true

func _de_pie(l: CanvasItem, ang: float, tam := 1.0, alto := 0.0) -> void:
	l.draw_set_transform(Vector2.from_angle(ang) * (_a.radio + alto), ang + PI / 2.0, Vector2.ONE * tam)

func _nube(l: CanvasItem, p: Vector2, r: float, c: Color) -> void:
	l.draw_texture_rect(_suave, Rect2(p - Vector2.ONE * r, Vector2.ONE * r * 2.0), false, c)

## Lo que está quieto.
func _draw() -> void:
	var r := _a.radio
	match _a.caracter:
		Caracter.HIELO:
			if not _delante:
				for c in _cosas:  # agujas de hielo
					if c.y > 0.62 and _libre(c.x, 24.0):
						_de_pie(self, c.x)
						var alto := 10.0 + 22.0 * c.z
						draw_colored_polygon(PackedVector2Array([Vector2(-4, 2), Vector2(4, 2), Vector2(alto * 0.12, -alto)]), LUZ)
						draw_colored_polygon(PackedVector2Array([Vector2(0, 2), Vector2(4, 2), Vector2(alto * 0.12, -alto)]), MEDIO)
				draw_set_transform(Vector2.ZERO)
				return
			draw_arc(Vector2.ZERO, r - 5.0, 0.0, TAU, 256, Color(CLARO, 0.88), 10.0, true)
			draw_arc(Vector2.ZERO, r - 17.0, 0.0, TAU, 256, Color(CLARO, 0.28), 14.0, true)
			for c in _cosas:  # grietas y reflejos
				var a: float = c.x
				var hondo := 14.0 + 34.0 * c.y
				if c.z < 0.4:
					var pts := PackedVector2Array()
					for i in 5:
						pts.append(Vector2.from_angle(a + (0.5 - absf(fmod(i, 2.0) - 0.5)) * 6.0 / r) * (r - 4.0 - hondo * i / 4.0))
					draw_polyline(pts, Color(OSCURO, 0.45), 1.2, true)
				else:
					draw_arc(Vector2.ZERO, r - hondo * 0.6 - 6.0, a, a + (12.0 + 30.0 * c.y) / r, 8, Color(CLARO, 0.55), 1.8, true)
		Caracter.GOMA:
			if _delante:
				draw_arc(Vector2.ZERO, r - 6.0, 0.0, TAU, 200, Color(LUZ, 0.5), 9.0, true)
		Caracter.AIRE, Caracter.JARDIN:
			if _delante:
				if _a.caracter == Caracter.JARDIN:
					draw_arc(Vector2.ZERO, r - 4.0, 0.0, TAU, 256, Color(MEDIO, 0.9), 8.0, true)
				return
			var capas := PackedVector3Array([Vector3(-4, 0, 0.21), Vector3(40, 0, 0.14), Vector3(100, 0, 0.075), Vector3(180, 0, 0.03), Vector3(300, 0, 0.0)])
			_aire = Mallas.corona(r, capas, 1.0, 160, LUZ)
			draw_mesh(_aire, null)
			if _a.caracter == Caracter.JARDIN:
				_plantar()
		Caracter.POLVO:
			if _delante:
				for c in _cosas:
					var u := Vector2.from_angle(c.x)
					_nube(self, u * (r - 5.0), 20.0 + 26.0 * c.y, Color(LUZ, 0.34 if _libre(c.x, 10.0) else 0.12))
		Caracter.GEISER:
			if not _delante:
				for g in _a.geiseres:  # la boca
					_de_pie(self, g)
					draw_colored_polygon(PackedVector2Array([Vector2(-34, 3), Vector2(-13, -13), Vector2(13, -13), Vector2(34, 3)]), OSCURO)
					draw_colored_polygon(PackedVector2Array([Vector2(-34, 3), Vector2(-13, -13), Vector2(-6, -13), Vector2(-14, 3)]), MEDIO)
					draw_line(Vector2(-13, -13), Vector2(13, -13), LUZ, 2.4, true)
				draw_set_transform(Vector2.ZERO)

## El jardín del último mundo: árboles redondos, flores y hierba.
func _plantar() -> void:
	for c in _cosas:
		if not _libre(c.x, 16.0):
			continue
		_de_pie(self, c.x)
		if c.y > 0.60:
			var alto := 26.0 + 34.0 * c.z
			var copa := alto * 0.34
			draw_line(Vector2(0, 3), Vector2(0, -alto), OSCURO, 3.0, true)
			for k: Vector3 in [Vector3(-0.55, 0.12, 0.72), Vector3(0.55, 0.05, 0.70), Vector3(0, -0.40, 0.86)]:
				draw_circle(Vector2(k.x * copa, -alto + k.y * copa), copa * k.z, MEDIO, true, -1.0, true)
				draw_circle(Vector2((k.x - 0.16) * copa, -alto + (k.y - 0.18) * copa), copa * k.z * 0.66, LUZ, true, -1.0, true)
		elif c.y > 0.25:
			var alto := 9.0 + 9.0 * c.z
			var x := 6.0 * sin(c.w)
			draw_line(Vector2(0, 2), Vector2(x * 0.4, -alto), MEDIO, 1.5, true)
			for k in 5:
				draw_circle(Vector2(x * 0.4, -alto) + Vector2.from_angle(TAU * k / 5.0) * 3.0, 2.3, CLARO, true, -1.0, true)
			draw_circle(Vector2(x * 0.4, -alto), 1.7, OSCURO, true, -1.0, true)
		else:
			for k in 5:
				draw_line(Vector2(k * 3.0 - 6.0, 2), Vector2(k * 4.6 - 9.0, -7.0 - 5.0 * c.z), MEDIO, 1.5, true)
	draw_set_transform(Vector2.ZERO)

## Lo que se mueve.
func _pintar_vivo() -> void:
	var l := _vivo
	var r := _a.radio
	match _a.caracter:
		Caracter.HIELO:
			if _delante:
				for c in _cosas:  # destellos
					var k := maxf(0.0, sin(_reloj * 1.3 + c.w) - 0.86) / 0.14
					if k > 0.0:
						var p := Vector2.from_angle(c.x) * (r - 3.0)
						for i in 2:
							var u := Vector2.from_angle(c.x + i * PI / 2.0) * (5.0 + 10.0 * c.y) * k
							l.draw_line(p - u, p + u, Color(CLARO, k), 1.4, true)
		Caracter.GOMA:
			if not _delante:
				for c in _cosas:  # ampollas que respiran
					if not _libre(c.x, 12.0):
						continue
					var tam := (9.0 + 20.0 * c.y * c.y) * (1.0 + 0.07 * sin(_reloj * 2.2 + c.w))
					_de_pie(l, c.x)
					l.draw_circle(Vector2(0, tam * 0.12), tam, MEDIO, true, -1.0, true)
					l.draw_circle(Vector2(-tam * 0.12, 0), tam * 0.80, LUZ, true, -1.0, true)
					l.draw_circle(Vector2(-tam * 0.38, -tam * 0.42), tam * 0.17, CLARO, true, -1.0, true)
		Caracter.AIRE:
			if not _delante:
				for c in _cosas:  # jirones de nube que dan la vuelta despacio
					if c.y > 0.62:
						var alto := 34.0 + 190.0 * c.z
						var a := c.x + _reloj * (0.012 + 0.02 * c.y)
						var medio := (30.0 + 70.0 * c.y) / r
						_tira(l, r + alto, a, medio, Color(CLARO, 0.34 * (1.0 - c.z * 0.6)), 5.0)
		Caracter.POLVO:
			if _delante:
				for c in _cosas:
					var sube := fposmod(_reloj * 0.05 + c.w / TAU, 1.0)
					var p := Vector2.from_angle(c.x + sin(_reloj * 0.2 + c.w) * 14.0 / r) * (r + 4.0 + 46.0 * sube)
					l.draw_circle(p, 1.0 + 1.4 * c.y, Color(LUZ, 0.7 * sin(sube * PI)), true, -1.0, true)
		Caracter.VIENTO:
			if _delante:
				for c in _cosas:
					var alto := 5.0 + 190.0 * c.y * c.y
					var a := c.x + _a.sopla * _reloj * (95.0 + 70.0 * c.z) / r
					_tira(l, r + alto, a, (24.0 + 40.0 * c.z) / r, Color(CLARO, 0.55 * exp(-alto / 120.0)), 2.0)
		Caracter.IMAN:
			if not _delante:
				for z in _a.zonas:
					_campo(l, z)
		Caracter.GEISER:
			if not _delante:
				for i in _a.geiseres.size():
					_chorro(l, i)
		Caracter.LATIDO:
			var k := 0.5 + 0.5 * Caracter.latido(_t)
			if _delante:
				l.draw_arc(Vector2.ZERO, r - 4.0, 0.0, TAU, 256, Color(CLARO, 0.35 + 0.6 * k), 5.0 + 5.0 * k, true)
				return
			for s: float in [0.0, PI]:  # los dos haces de la estrella
				var u := Vector2.from_angle(_reloj * 0.22 + s)
				var lado := Vector2(-u.y, u.x)
				for ancho: float in [1.0, 0.55]:
					for m: float in [-1.0, 1.0]:  # del centro, claro, a cada borde, nada
						l.draw_polygon(PackedVector2Array([u * r * 0.9, u * r * 0.9 + lado * m * 16.0 * ancho, u * (r + 1300.0) + lado * m * 190.0 * ancho, u * (r + 1300.0)]),
							PackedColorArray([Color(CLARO, 0.24), Color(CLARO, 0.0), Color(CLARO, 0.0), Color(CLARO, 0.0)]))
			for i in 5:  # ondas: bajan cuando atrae más y suben cuando afloja
				var alto := (44.0 + 62.0 * i + 13.0 * i * i) * (1.0 + 0.26 * cos(TAU * _t / Caracter.CADA_LATIDO))
				l.draw_arc(Vector2.ZERO, r + alto, 0.0, TAU, 200, Color(LUZ, (0.20 + 0.34 * k) * (1.0 - i * 0.17)), 2.6 - 0.3 * i, true)
		Caracter.JARDIN:
			if _delante:
				for c in _cosas:  # luciérnagas
					var k := 0.5 + 0.5 * sin(_reloj * (0.8 + c.y) + c.w)
					var p := Vector2.from_angle(c.x + sin(_reloj * 0.35 + c.w * 3.0) * 26.0 / r) \
						* (r + 12.0 + 80.0 * c.z + 8.0 * sin(_reloj * 0.8 + c.w))
					_nube(l, p, 9.0, Color(LUZ, 0.55 * k))
					l.draw_circle(p, 1.5, Color(CLARO, k), true, -1.0, true)
	l.draw_set_transform(Vector2.ZERO)

## Un trazo pegado al horizonte que se deshace en las puntas.
func _tira(l: CanvasItem, radio: float, a: float, medio: float, c: Color, grosor: float) -> void:
	var pts := PackedVector2Array()
	var colores := PackedColorArray()
	for i in 15:
		var k := i / 7.0 - 1.0
		pts.append(Vector2.from_angle(a + medio * k) * radio)
		colores.append(Color(c, c.a * (1.0 - k * k)))
	l.draw_polyline_colors(pts, colores, grosor, true)

## Las líneas de un imán, con puntos que van hacia la zona.
func _campo(l: CanvasItem, z: Vector3) -> void:
	_de_pie(l, z.x)
	for s: float in [-1.0, 1.0]:
		for i in 4:
			var ancho := z.y * 0.35 + 46.0 * (i + 1)
			var alto := 40.0 + 58.0 * i
			var pts := PackedVector2Array()
			for j in 21:
				var b := PI * j / 20.0
				pts.append(Vector2(s * (z.y * 0.18 + ancho * (0.5 - 0.5 * cos(b))), -alto * sin(b)))
			# el suelo es curvo: que las líneas acaben en él
			for j in pts.size():
				pts[j].y += pts[j].x * pts[j].x / (2.0 * _a.radio)
			l.draw_polyline(pts, Color(LUZ, 0.30 - 0.055 * i), 1.6, true)
			var va := fposmod(-_reloj * 0.22 + i * 0.3, 1.0) * 20.0
			l.draw_circle(pts[int(va)].lerp(pts[mini(int(va) + 1, 20)], fmod(va, 1.0)), 3.0, Color(CLARO, 0.85), true, -1.0, true)

## Vapor que sale; un poco antes ya humea.
func _chorro(l: CanvasItem, i: int) -> void:
	var fuerza := Caracter.chorro(i, _t)
	var avisa := Caracter.chorro(i, _t + 1.6)
	_de_pie(l, _a.geiseres[i])
	for k in 5:
		var s := fposmod(_reloj * 0.5 + k * 0.2, 1.0)
		_nube(l, Vector2(sin(_reloj + k * 2.0) * 5.0, -14.0 - 46.0 * s), 9.0 + 16.0 * s, Color(LUZ, (0.22 + 0.4 * avisa) * (1.0 - s)))
	if fuerza <= 0.01:
		return
	var alto := Caracter.ALTO_GEISER * fuerza
	var blanco := Color(CLARO, 0.24 * fuerza)
	l.draw_polygon(PackedVector2Array([Vector2(-9, -12), Vector2(9, -12), Vector2(26, -alto), Vector2(-26, -alto)]),
		PackedColorArray([blanco, blanco, Color(CLARO, 0.0), Color(CLARO, 0.0)]))
	for k in 26:
		var s := fposmod(_reloj * 1.5 + k / 26.0, 1.0)
		var x := sin(k * 7.3) * (6.0 + 30.0 * s)
		_nube(l, Vector2(x, -12.0 - alto * s), 12.0 + 32.0 * s, Color(CLARO, 0.60 * fuerza * (1.0 - s * 0.85)))
		l.draw_circle(Vector2(x * 1.2, -12.0 - alto * s), 1.8, Color(CLARO, fuerza * (1.0 - s)), true, -1.0, true)

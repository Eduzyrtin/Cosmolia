extends "res://tools/generar_texturas.gd"
## Lo que crece en los planetas de los que se sale para ir a cada mundo
## (scripts/paisaje.gd): por cada uno, la tira del fondo, la de delante y dos
## matas altas, con las mismas medidas que las de la Tierra.
##   godot --path . --script tools/generar_floras.gd [-- nombre…]
## Necesita ventana. Después, `godot --headless --path . --import`.
##
## Se pinta en dorados, como todo: la gama del mundo pone el color. Lo que
## tenga luz propia va en tonos claros.

const FONDO := Color("#1a0e06")      # siluetas del fondo
const CARA := Color("#3a1f0a")       # caras que cogen algo de luz
const FILO := Color("#8f521b")
const BRILLO := Color("#eeb055")
const ASCUA := Color("#ffdf9e")
const Y_LEJOS := 180.0
const Y_CERCA := 176.0
const Y_ALTA := 712.0

const TODAS: Array[String] = ["hielo", "setas", "volcan", "globos", "arcos", "velas", "prismas", "zarcillos", "obeliscos", "jardin", "ondas"]

func _todo() -> void:
	await process_frame
	var piden := OS.get_cmdline_user_args()
	for n in TODAS:
		if not piden.is_empty() and not n in piden:
			continue
		_guardar(await _hornear(2048, 192, 4, 0.42, _tira_de.bind(n, true)), "%s_lejos" % n)
		_guardar(await _hornear(2048, 192, 4, 0.35, _tira_de.bind(n, false)), "%s_cerca" % n)
		_guardar(await _hornear(1024, 720, 3, 0.35, _mata_de.bind(n)), "%s_alta" % n)
	print("FLORAS LISTAS")
	quit()

## Repartidos por igual, para que no queden calvas ni corros.
func _tejido(l: Node2D, semilla: int, n: int, f: Callable) -> void:
	for i in n:
		for dx: float in [-2048.0, 0.0, 2048.0]:
			_rnd.seed = hash([semilla, i, n])
			var x := fposmod((i + _rnd.randf_range(0.0, 0.92)) / n * 2048.0 + 37.0 * semilla, 2048.0) + dx
			if x > -300.0 and x < 2348.0:
				f.call(x)

func _tira_de(l: Node2D, n: String, lejos: bool) -> void:
	call("_%s_%s" % [n, "lejos" if lejos else "cerca"], l)
	# el suelo, con sus lomas
	var y := Y_LEJOS if lejos else Y_CERCA
	var c := FONDO if lejos else SILUETA
	if not n in ["prismas", "obeliscos", "ondas"]:
		_tejido(l, 90, 60, func(x: float) -> void: _elipse(l, x, y + 4, _rnd.randf_range(24, 80), _rnd.randf_range(5, 13), c))
	l.draw_rect(Rect2(0, y, 2048, 30), c)

func _mata_de(l: Node2D, n: String) -> void:
	for m in 2:
		_rnd.seed = hash(n) + m * 31
		call("_%s_alta" % n, l, 256.0 + m * 512.0, m)

# ---------------- piezas ----------------

## Una punta de cristal con dos caras: la de la derecha coge luz.
func _aguja(l: Node2D, x: float, y: float, alto: float, ancho: float, lean: float, osc: Color, luz: Color, filo := 0.0) -> void:
	var g := Vector2(sin(lean), -cos(lean))
	var p := Vector2(-g.y, g.x)
	var b := Vector2(x, y)
	var hombro := alto * 0.80
	b -= g * 6.0
	var punta := b + g * alto
	_poli(l, PackedVector2Array([b - p * ancho * 0.8, b + g * hombro - p * ancho, punta, b + p * ancho * 0.15]), osc)
	_poli(l, PackedVector2Array([b + p * ancho * 0.15, punta, b + g * (hombro * 0.94) + p * ancho, b + p * ancho * 0.8]), luz)
	if filo > 0.0:
		l.draw_line(b + p * ancho * 0.15, punta, Color(BRILLO, filo), maxf(0.6, ancho * 0.07))

func _manojo(l: Node2D, x: float, y: float, alto: float, n: int, osc: Color, luz: Color, filo := 0.0) -> void:
	for i in n:
		var k := (i + 0.5) / n * 2.0 - 1.0
		var h := alto * (1.0 - 0.55 * absf(k)) * _rnd.randf_range(0.7, 1.1)
		_aguja(l, x + k * alto * 0.22, y + 2.0, h, h * _rnd.randf_range(0.055, 0.10), k * 0.55 + _rnd.randfn(0.0, 0.06), osc, luz, filo)

func _seta(l: Node2D, x: float, y: float, alto: float, c: Color, luz: float, cabe := 400.0) -> void:
	var lean := _rnd.randfn(0.0, alto * 0.10) if cabe >= 400.0 else 0.0
	var r := minf(alto * _rnd.randf_range(0.30, 0.52), cabe)
	var g := maxf(1.0, alto * 0.035)
	var copa := Vector2(x + lean, y - alto)
	var pie := _curva(Vector2(x - g * 1.7, y + 2), Vector2(x - g * 0.4, y - alto * 0.5), copa + Vector2(-g, 0))
	pie.append_array(_curva(copa + Vector2(g, 0), Vector2(x + g * 1.6, y - alto * 0.5), Vector2(x + g * 1.7, y + 2)))
	_poli(l, pie, c)
	# las láminas, encendidas por debajo
	_mancha(l, copa.x, copa.y + r * 0.22, r * 1.05, r * 0.55, BRILLO, 0.55 * luz)
	_elipse(l, copa.x, copa.y, r * 0.94, r * 0.20, Color("#8f521b").lerp(ASCUA, 0.55 * luz))
	for i in 9:
		var k := (i + 0.5) / 9.0 * 2.0 - 1.0
		l.draw_line(copa + Vector2(k * r * 0.2, r * 0.02), copa + Vector2(k * r * 0.88, r * 0.12 * (1.0 - k * k)), Color(c, 0.8), maxf(0.5, r * 0.03))
	var casco := PackedVector2Array()
	for i in 21:
		var a := PI + PI * i / 20.0
		casco.append(copa + Vector2(cos(a) * r, sin(a) * r * 0.62))
	casco.append_array(_curva(copa + Vector2(r, 0), copa + Vector2(0, r * 0.10), copa + Vector2(-r, 0)).slice(1, -1))
	_poli(l, casco, c)
	for i in _rnd.randi_range(3, 6):
		var a := _rnd.randf_range(PI * 1.15, PI * 1.85)
		var d := _rnd.randf_range(0.35, 0.80)
		_elipse(l, copa.x + cos(a) * r * d, copa.y + sin(a) * r * 0.60 * d, r * 0.085, r * 0.06, Color(BRILLO, 0.30 + 0.5 * luz))

func _bola(l: Node2D, x: float, y: float, r: float, c: Color, luz: float) -> void:
	_elipse(l, x, y, r, r, c)
	_mancha(l, x - r * 0.25, y - r * 0.25, r * 0.85, r * 0.85, BRILLO, luz)

func _basalto(l: Node2D, x: float, y: float, alto: float, n: int, ancho: float, grieta: float) -> void:
	for i in n:
		var k := (i + 0.5) / n * 2.0 - 1.0
		var h := maxf(4.0, alto * (1.0 - 0.62 * pow(absf(k), 1.3)) * _rnd.randf_range(0.72, 1.06))
		var x0 := x + (i - n * 0.5) * ancho
		var c := SILUETA if grieta > 0.0 else FONDO
		l.draw_rect(Rect2(x0, y - h, ancho - 0.6, h + 3), c)
		# la tapa, y la cara de la derecha
		_poli(l, PackedVector2Array([Vector2(x0, y - h), Vector2(x0 + ancho * 0.3, y - h - ancho * 0.28), Vector2(x0 + ancho * 0.8, y - h - ancho * 0.22), Vector2(x0 + ancho - 0.6, y - h)]), CARA)
		l.draw_rect(Rect2(x0 + ancho * 0.68, y - h, ancho * 0.30, h), Color(CARA, 0.75))
		if _rnd.randf() < grieta:
			var p := Vector2(x0 + ancho * _rnd.randf_range(0.1, 0.5), y)
			var pts := PackedVector2Array([p])
			while p.y > y - h * _rnd.randf_range(0.5, 0.95):
				p += Vector2(_rnd.randfn(0.0, ancho * 0.14), -h * 0.10)
				p.x = clampf(p.x, x0 + 1.0, x0 + ancho - 1.5)
				pts.append(p)
			if pts.size() > 1:
				l.draw_polyline(pts, Color(FILO, 0.55), maxf(1.4, ancho * 0.16))
				l.draw_polyline(pts, ASCUA, maxf(0.7, ancho * 0.06))

func _globo(l: Node2D, x: float, y: float, alto: float, r: float, c: Color, luz: float) -> void:
	var lean := _rnd.randfn(0.0, alto * 0.14)
	var p := Vector2(x + lean, y - alto)
	l.draw_polyline(_curva(Vector2(x, y + 2), Vector2(x - lean * 0.6, y - alto * 0.5), p + Vector2(0, r)), c, maxf(0.7, r * 0.07))
	_mancha(l, p.x, p.y, r * 1.9, r * 1.9, BRILLO, 0.16 * luz)
	_elipse(l, p.x, p.y, r, r * 1.12, c.lerp(CARA, 0.6))
	_mancha(l, p.x - r * 0.15, p.y - r * 0.2, r * 0.95, r * 1.05, BRILLO, 0.55 * luz)
	for k: float in [-0.55, 0.0, 0.55]:
		l.draw_polyline(_curva(p + Vector2(0, -r * 1.1), p + Vector2(k * r * 2.0, 0), p + Vector2(0, r * 1.1), 12), Color(c, 0.75), maxf(0.5, r * 0.05))
	for i in 3:  # flecos
		var f := p + Vector2((i - 1) * r * 0.30, r * 1.05)
		l.draw_polyline(_curva(f, f + Vector2(_rnd.randfn(0.0, r * 0.3), r * 0.5), f + Vector2(_rnd.randfn(0.0, r * 0.4), r * _rnd.randf_range(0.7, 1.3))), c, maxf(0.5, r * 0.05))

func _arco(l: Node2D, x: float, y: float, ancho: float, alto: float, c: Color) -> void:
	var g := ancho * _rnd.randf_range(0.16, 0.26)
	var lean := _rnd.randf_range(-0.2, 0.2) * ancho
	var pts := PackedVector2Array()
	for i in 19:
		var a := PI + PI * i / 18.0
		pts.append(Vector2(x + lean * -sin(a) + cos(a) * ancho * (1.0 + 0.05 * sin(i * 2.3)), y + 3 + sin(a) * alto * (1.0 + 0.04 * sin(i * 1.7))))
	for i in 19:
		var a := TAU - PI * i / 18.0
		pts.append(Vector2(x + lean * -sin(a) + cos(a) * (ancho - g), y + 3 + sin(a) * (alto - g * 0.8)))
	_poli(l, pts, c)
	l.draw_polyline(pts.slice(3, 10), Color(FILO, 0.45), 1.0)

func _costilla(l: Node2D, x: float, y: float, alto: float, lado: float, c: Color) -> void:
	var g := alto * 0.05
	var punta := Vector2(x + lado * alto * 0.50, y - alto)
	var pts := _curva(Vector2(x - g * lado, y + 3), Vector2(x - lado * alto * 0.42, y - alto * 0.72), punta, 14)
	pts.append_array(_curva(punta, Vector2(x - lado * alto * 0.26, y - alto * 0.66), Vector2(x + g * lado, y + 3), 14).slice(1))
	_poli(l, pts, c)
	l.draw_polyline(_curva(Vector2(x - g * lado, y), Vector2(x - lado * alto * 0.42, y - alto * 0.72), punta, 14), Color(FILO, 0.45), maxf(0.7, g * 0.22))

func _piedras(l: Node2D, x: float, y: float, r: float, n: int, c: Color) -> void:
	var yy := y + r * 0.3
	for i in n:
		var rr := r * (1.0 - 0.72 * i / n) * _rnd.randf_range(0.85, 1.12)
		yy -= rr * 0.62
		var xx := x + _rnd.randfn(0.0, r * 0.10)
		_elipse(l, xx, yy, rr, rr * 0.62, c)
		_mancha(l, xx - rr * 0.25, yy - rr * 0.25, rr * 0.7, rr * 0.34, FILO, 0.40)
		yy -= rr * 0.55

## Todo inclinado hacia la derecha, que es hacia donde sopla.
func _vela(l: Node2D, x: float, y: float, alto: float, c: Color, luz: float) -> void:
	var punta := Vector2(x + alto * 0.62, y - alto * 0.92)
	var tallo := _curva(Vector2(x, y + 2), Vector2(x + alto * 0.04, y - alto * 0.72), punta, 14)
	var g := maxf(0.9, alto * 0.022)
	l.draw_polyline(tallo, c, g * 1.6)
	for i in 5:
		var k := 0.42 + 0.14 * i
		var p := tallo[int(k * 14)]
		var largo := alto * lerpf(0.50, 0.28, i / 4.0) * _rnd.randf_range(0.85, 1.1)
		var hoja := _curva(p, p + Vector2(largo * 0.45, -largo * 0.34), p + Vector2(largo, -largo * 0.02), 10)
		hoja.append_array(_curva(p + Vector2(largo, -largo * 0.02), p + Vector2(largo * 0.5, largo * 0.10), p + Vector2(0, g * 2.0), 10).slice(1))
		_poli(l, hoja, c.lerp(CARA, 0.35 * luz))
		l.draw_polyline(_curva(p, p + Vector2(largo * 0.45, -largo * 0.34), p + Vector2(largo, -largo * 0.02), 10), Color(BRILLO, 0.45 * luz), maxf(0.6, g * 0.5))

func _cubo(l: Node2D, c: Vector2, r: float, giro: float, osc: Color, luz: float) -> void:
	# visto de esquina: tres caras
	var v: Array[Vector2] = []
	for i in 6:
		v.append(c + Vector2.from_angle(giro + TAU * i / 6.0 + PI / 6.0) * r)
	_poli(l, PackedVector2Array([c, v[0], v[1], v[2]]), osc)
	_poli(l, PackedVector2Array([c, v[2], v[3], v[4]]), osc.lerp(CARA, 0.55))
	_poli(l, PackedVector2Array([c, v[4], v[5], v[0]]), osc.lerp(FILO, 0.25 + 0.45 * luz))
	for e: int in [0, 2, 4]:
		l.draw_line(c, v[e], Color(BRILLO, 0.25 + 0.4 * luz), maxf(0.5, r * 0.05))
	# el escalón de dentro, como en el bismuto
	for k: float in [0.66, 0.36]:
		l.draw_polyline(PackedVector2Array([c.lerp(v[4], k), c.lerp(v[5], k), c.lerp(v[0], k)]), Color(ASCUA, 0.18 + 0.35 * luz), maxf(0.5, r * 0.04))

func _zarcillo(l: Node2D, x: float, y: float, alto: float, lado: float, c: Color, ojo: float) -> void:
	# sube recto y se enrosca en la punta
	var pts := PackedVector2Array()
	var p := Vector2(x, y + 3)
	var a := -PI / 2.0 - lado * 0.22
	var paso := alto / 26.0
	for i in 60:
		pts.append(p)
		var k := i / 59.0
		a += lado * (0.012 + 0.34 * pow(k, 2.4))
		p += Vector2.from_angle(a) * paso * lerpf(1.35, 0.42, k)
	var g := alto * 0.055
	var borde := PackedVector2Array()
	for i in pts.size() - 1:
		var ancho := maxf(0.7, g * (1.0 - 0.86 * i / 59.0))
		l.draw_line(pts[i], pts[i + 1], c, ancho * 2.0)
		l.draw_circle(pts[i + 1], ancho, c)
		borde.append(pts[i] + (pts[i + 1] - pts[i]).orthogonal().normalized() * ancho * 0.7 * lado)
	l.draw_polyline(borde, Color(FILO, 0.45), maxf(0.6, g * 0.16))
	for i in range(6, 40, 4):  # ventosas
		var q := pts[i] - (pts[i + 1] - pts[i]).orthogonal().normalized() * g * 0.45 * lado
		_punto(l, q.x, q.y, g * 0.20 * (1.0 - i / 60.0), BRILLO, 0.55)
	if ojo > 0.0:
		var q := pts[-1]
		_mancha(l, q.x, q.y, g * 5.0, g * 5.0, BRILLO, 0.5 * ojo)
		_punto(l, q.x, q.y, g * 1.0, ASCUA)
		_punto(l, q.x + g * 0.15 * lado, q.y, g * 0.45, SILUETA)

func _losa(l: Node2D, x: float, y: float, alto: float, ancho: float, c: Color, luz: float) -> void:
	var lean := _rnd.randfn(0.0, 0.035)
	var t := Vector2(lean * alto, 0)
	var corta := _rnd.randf_range(-0.12, 0.12) * alto if _rnd.randf() < 0.5 else 0.0
	_poli(l, PackedVector2Array([Vector2(x - ancho, y + 3), Vector2(x - ancho * 0.86, y - alto) + t, Vector2(x + ancho * 0.86, y - alto + corta) + t, Vector2(x + ancho, y + 3)]), c)
	_poli(l, PackedVector2Array([Vector2(x + ancho * 0.52, y + 3), Vector2(x + ancho * 0.45, y - alto + corta * 0.75) + t, Vector2(x + ancho * 0.86, y - alto + corta) + t, Vector2(x + ancho, y + 3)]), c.lerp(CARA, 0.8))
	# trazos de luz en ángulo recto
	var n := int(alto / maxf(ancho * 0.9, 5.0))
	var g := maxf(0.6, ancho * 0.07)
	for i in n:
		if _rnd.randf() > luz:
			continue
		var yy := y - alto * (0.10 + 0.78 * (i + 0.5) / n)
		var xx := x + lean * (y - yy) + _rnd.randf_range(-0.6, 0.0) * ancho
		var w := _rnd.randf_range(0.25, 0.75) * ancho
		var q := PackedVector2Array([Vector2(xx, yy), Vector2(xx + w, yy)])
		if _rnd.randf() < 0.6:
			q.append(Vector2(xx + w, yy - _rnd.randf_range(0.3, 0.9) * ancho))
		l.draw_polyline(q, Color(FILO, 0.5), g * 2.6)
		l.draw_polyline(q, ASCUA, g)
		_punto(l, xx, yy, g * 1.3, ASCUA)

func _flor(l: Node2D, x: float, y: float, alto: float, r: float, c: Color, luz: float, petalos := 7) -> void:
	var lean := _rnd.randfn(0.0, alto * 0.10)
	var p := Vector2(x + lean, y - alto)
	l.draw_polyline(_curva(Vector2(x, y + 2), Vector2(x - lean * 0.4, y - alto * 0.55), p, 10), c, maxf(0.8, r * 0.10))
	for s: float in [-1.0, 1.0]:  # dos hojas
		if alto > r * 1.6:
			var q := Vector2(x, y - alto * 0.30)
			var hoja := _curva(q, q + Vector2(s * r * 0.7, -r * 0.8), q + Vector2(s * r * 1.5, -r * 0.5))
			hoja.append_array(_curva(q + Vector2(s * r * 1.5, -r * 0.5), q + Vector2(s * r * 0.8, -r * 0.1), q).slice(1, -1))
			_poli(l, hoja, c)
	_mancha(l, p.x, p.y, r * 1.8, r * 1.8, BRILLO, 0.22 * luz)
	var giro := _rnd.randf() * TAU
	var tono := Color("#6d3c13").lerp(BRILLO, luz)
	for capa in 2:
		var rr := r * (1.0 if capa == 0 else 0.62)
		for i in petalos:
			var u := Vector2.from_angle(giro + TAU * (i + capa * 0.5) / petalos)
			var w := u.orthogonal() * rr * 1.5 / petalos
			var pet := _curva(p, p + u * rr * 0.6 + w * 1.5, p + u * rr, 6)
			pet.append_array(_curva(p + u * rr, p + u * rr * 0.6 - w * 1.5, p, 6).slice(1, -1))
			_poli(l, pet, tono.darkened(0.28) if capa == 0 else tono)
	_punto(l, p.x, p.y, r * 0.22, ASCUA)
	_punto(l, p.x, p.y, r * 0.12, FILO)

# ---------------- los paisajes ----------------
func _hielo_lejos(l: Node2D) -> void:
	_tejido(l, 1, 9, func(x: float) -> void: _manojo(l, x, Y_LEJOS, _rnd.randf_range(80, 140), 5, FONDO, Color("#59300e"), 0.6))
	_tejido(l, 2, 26, func(x: float) -> void: _manojo(l, x, Y_LEJOS, _rnd.randf_range(26, 64), 4, FONDO, Color("#59300e"), 0.4))

func _hielo_cerca(l: Node2D) -> void:
	_tejido(l, 3, 44, func(x: float) -> void: _manojo(l, x, Y_CERCA, _rnd.randf_range(14, 44), _rnd.randi_range(3, 5), SILUETA, CARA, 0.6))
	_tejido(l, 4, 7, func(x: float) -> void: _manojo(l, x, Y_CERCA, _rnd.randf_range(70, 118), 5, SILUETA, Color("#4c280b"), 0.8))
	_tejido(l, 5, 60, func(x: float) -> void: _punto(l, x, Y_CERCA - 1.0, _rnd.randf_range(0.7, 1.6), ASCUA, 0.8))

func _hielo_alta(l: Node2D, cx: float, m: int) -> void:
	for i in 9:
		var k := (i + 0.5) / 9.0 * 2.0 - 1.0
		var alto := lerpf(620.0, 240.0, absf(k)) * _rnd.randf_range(0.82, 1.05) * (1.0 if m == 0 else 0.86)
		_aguja(l, cx + k * 120.0, Y_ALTA, alto, alto * _rnd.randf_range(0.05, 0.075), k * 0.34, SILUETA, CARA, 0.85)
	for i in 16:
		_punto(l, cx + _rnd.randfn(0.0, 90.0), Y_ALTA - _rnd.randf_range(60, 480), _rnd.randf_range(0.8, 2.0), ASCUA, 0.7)

func _setas_lejos(l: Node2D) -> void:
	_tejido(l, 1, 9, func(x: float) -> void: _seta(l, x, Y_LEJOS, _rnd.randf_range(78, 138), FONDO, 0.35))
	_tejido(l, 2, 24, func(x: float) -> void: _seta(l, x, Y_LEJOS, _rnd.randf_range(24, 60), FONDO, 0.30))

func _setas_cerca(l: Node2D) -> void:
	_tejido(l, 3, 60, func(x: float) -> void:
		var h := _rnd.randf_range(16, 52)
		l.draw_line(Vector2(x, Y_CERCA + 2), Vector2(x + h * 0.08, Y_CERCA - h), SILUETA, 1.1)
		_punto(l, x + h * 0.08, Y_CERCA - h, 1.7, BRILLO, 0.9))
	_tejido(l, 4, 34, func(x: float) -> void: _seta(l, x, Y_CERCA, _rnd.randf_range(14, 44), SILUETA, 0.75))
	_tejido(l, 5, 6, func(x: float) -> void: _seta(l, x, Y_CERCA, _rnd.randf_range(74, 112), SILUETA, 0.75))
	_tejido(l, 6, 22, func(x: float) -> void: _bola(l, x, Y_CERCA - 2, _rnd.randf_range(4, 11), SILUETA, 0.30))

func _setas_alta(l: Node2D, cx: float, m: int) -> void:
	for d: Vector2 in [Vector2(84, 350), Vector2(-96, 450), Vector2(10, 590), Vector2(130, 190), Vector2(-150, 230), Vector2(-20, 150)]:
		_seta(l, cx + d.x * (1.0 if m == 0 else -1.0), Y_ALTA, d.y * _rnd.randf_range(0.9, 1.05) * (1.0 if d.y > 300.0 else 0.9), SILUETA, 0.9, minf(130.0, 248.0 - absf(d.x)))

func _volcan_lejos(l: Node2D) -> void:
	_tejido(l, 1, 4, func(x: float) -> void:
		var h := _rnd.randf_range(96, 146)
		var w := h * _rnd.randf_range(1.15, 1.5)
		var b := h * 0.17
		_mancha(l, x, Y_LEJOS - h, b * 3.2, b * 2.6, BRILLO, 0.45)
		var pts := _curva(Vector2(x - w, Y_LEJOS + 3), Vector2(x - w * 0.36, Y_LEJOS - h * 0.24), Vector2(x - b, Y_LEJOS - h), 10)
		pts.append(Vector2(x, Y_LEJOS - h + b * 0.4))
		pts.append_array(_curva(Vector2(x + b, Y_LEJOS - h), Vector2(x + w * 0.36, Y_LEJOS - h * 0.24), Vector2(x + w, Y_LEJOS + 3), 10))
		_poli(l, pts, FONDO)
		l.draw_line(Vector2(x - b * 0.8, Y_LEJOS - h + 1), Vector2(x + b * 0.8, Y_LEJOS - h + 1), ASCUA, 1.8)
		for i in 3:  # la lava que baja
			var p := Vector2(x + (i - 1) * b * 0.7, Y_LEJOS - h + 1)
			var cae := PackedVector2Array([p])
			for k in _rnd.randi_range(5, 10):
				p += Vector2((i - 1) * h * 0.045 + _rnd.randfn(0.0, 1.6), h * 0.075)
				cae.append(p)
			l.draw_polyline(cae, Color(FILO, 0.6), 3.0)
			l.draw_polyline(cae, BRILLO, 1.2))
	_tejido(l, 2, 20, func(x: float) -> void: _basalto(l, x, Y_LEJOS, _rnd.randf_range(20, 62), _rnd.randi_range(4, 8), 6.0, 0.0))

func _volcan_cerca(l: Node2D) -> void:
	_tejido(l, 3, 30, func(x: float) -> void: _basalto(l, x, Y_CERCA, _rnd.randf_range(12, 40), _rnd.randi_range(4, 9), 7.0, 0.22))
	_tejido(l, 4, 6, func(x: float) -> void: _basalto(l, x, Y_CERCA, _rnd.randf_range(66, 112), _rnd.randi_range(5, 8), 9.0, 0.4))
	_tejido(l, 5, 40, func(x: float) -> void: _punto(l, x, Y_CERCA - 1.0, _rnd.randf_range(0.8, 2.0), ASCUA, 0.85))

func _volcan_alta(l: Node2D, cx: float, m: int) -> void:
	_basalto(l, cx + 30, Y_ALTA, 610.0 if m == 0 else 520.0, 8, 34.0, 0.55)
	_basalto(l, cx - 90, Y_ALTA, 330.0, 5, 30.0, 0.6)
	_basalto(l, cx + 60, Y_ALTA, 180.0, 9, 26.0, 0.6)

func _globos_lejos(l: Node2D) -> void:
	_tejido(l, 1, 16, func(x: float) -> void: _globo(l, x, Y_LEJOS, _rnd.randf_range(80, 142), _rnd.randf_range(9, 20), FONDO, 0.45))
	_tejido(l, 2, 34, func(x: float) -> void: _globo(l, x, Y_LEJOS, _rnd.randf_range(24, 74), _rnd.randf_range(5, 10), FONDO, 0.35))

func _globos_cerca(l: Node2D) -> void:
	_tejido(l, 3, 110, func(x: float) -> void: _junco(l, x, Y_CERCA, _rnd.randf_range(10, 34), SILUETA))
	_tejido(l, 4, 40, func(x: float) -> void: _globo(l, x, Y_CERCA, _rnd.randf_range(24, 70), _rnd.randf_range(4, 9), SILUETA, 0.75))
	_tejido(l, 5, 7, func(x: float) -> void: _globo(l, x, Y_CERCA, _rnd.randf_range(98, 130), _rnd.randf_range(12, 19), SILUETA, 0.8))

func _globos_alta(l: Node2D, cx: float, m: int) -> void:
	for i in 9:
		var k := (i + 0.5) / 9.0 * 2.0 - 1.0
		_globo(l, cx + k * 96.0, Y_ALTA, _rnd.randf_range(230, 600) * (1.0 - 0.35 * absf(k)) * (1.0 if m == 0 else 0.9), _rnd.randf_range(26, 54), SILUETA, 0.85)

func _arcos_lejos(l: Node2D) -> void:
	_tejido(l, 1, 5, func(x: float) -> void:  # mesas
		var h := _rnd.randf_range(44, 92)
		var w := _rnd.randf_range(50, 110)
		_poli(l, PackedVector2Array([Vector2(x - w * 1.3, Y_LEJOS + 3), Vector2(x - w, Y_LEJOS - h * 0.5), Vector2(x - w * 0.92, Y_LEJOS - h), Vector2(x + w * 0.88, Y_LEJOS - h * 0.96), Vector2(x + w, Y_LEJOS - h * 0.42), Vector2(x + w * 1.35, Y_LEJOS + 3)]), FONDO)
		for i in 3:
			l.draw_line(Vector2(x - w * 0.95, Y_LEJOS - h * (0.92 - 0.2 * i)), Vector2(x + w * 0.90, Y_LEJOS - h * (0.89 - 0.2 * i)), Color(CARA, 0.8), 2.0))
	_tejido(l, 2, 7, func(x: float) -> void: _arco(l, x, Y_LEJOS, _rnd.randf_range(34, 72), _rnd.randf_range(60, 128), FONDO))
	_tejido(l, 3, 12, func(x: float) -> void: _piedras(l, x, Y_LEJOS, _rnd.randf_range(8, 15), _rnd.randi_range(4, 6), FONDO))

func _arcos_cerca(l: Node2D) -> void:
	_tejido(l, 4, 30, func(x: float) -> void:  # dunas
		var h := _rnd.randf_range(7, 20)
		var w := h * _rnd.randf_range(3.2, 5.0)
		var pts := _curva(Vector2(x - w, Y_CERCA + 3), Vector2(x - w * 0.2, Y_CERCA - h * 0.3), Vector2(x + w * 0.3, Y_CERCA - h))
		var filo := pts.duplicate()
		pts.append_array(_curva(Vector2(x + w * 0.3, Y_CERCA - h), Vector2(x + w * 0.45, Y_CERCA - h * 0.4), Vector2(x + w * 0.8, Y_CERCA + 3)).slice(1))
		_poli(l, pts, SILUETA)
		l.draw_polyline(filo, Color(FILO, 0.5), 0.9))
	_tejido(l, 5, 3, func(x: float) -> void:  # el espinazo de algo enorme
		for i in 7:
			_costilla(l, x + i * 21.0, Y_CERCA, (104.0 - 9.0 * absf(i - 2.5)) * _rnd.randf_range(0.92, 1.05), 1.0, SILUETA))
	_tejido(l, 6, 12, func(x: float) -> void: _piedras(l, x, Y_CERCA, _rnd.randf_range(7, 12), _rnd.randi_range(3, 6), SILUETA))

func _arcos_alta(l: Node2D, cx: float, m: int) -> void:
	if m == 0:
		for i in 4:
			_costilla(l, cx - 130.0 + i * 74.0, Y_ALTA, 600.0 - 95.0 * i, 1.0, SILUETA)
	else:
		_piedras(l, cx, Y_ALTA, 96.0, 7, SILUETA)
	_piedras(l, cx + 120.0, Y_ALTA, 40.0, 4, SILUETA)
	_piedras(l, cx - 110.0, Y_ALTA, 34.0, 3, SILUETA)

func _velas_lejos(l: Node2D) -> void:
	_tejido(l, 1, 14, func(x: float) -> void: _vela(l, x, Y_LEJOS, _rnd.randf_range(80, 146), FONDO, 0.5))
	_tejido(l, 2, 40, func(x: float) -> void: _vela(l, x, Y_LEJOS, _rnd.randf_range(24, 60), FONDO, 0.4))

func _velas_cerca(l: Node2D) -> void:
	_tejido(l, 3, 230, func(x: float) -> void:
		var h := _rnd.randf_range(12, 44)
		l.draw_polyline(_curva(Vector2(x, Y_CERCA + 1), Vector2(x + h * 0.06, Y_CERCA - h * 0.7), Vector2(x + h * 0.9, Y_CERCA - h * 0.8)), SILUETA, _rnd.randf_range(0.9, 1.8)))
	_tejido(l, 4, 26, func(x: float) -> void: _vela(l, x, Y_CERCA, _rnd.randf_range(34, 76), SILUETA, 0.7))
	_tejido(l, 5, 5, func(x: float) -> void: _vela(l, x, Y_CERCA, _rnd.randf_range(100, 134), SILUETA, 0.8))

func _velas_alta(l: Node2D, cx: float, m: int) -> void:
	for i in 7:
		_vela(l, cx - 215.0 + i * 24.0, Y_ALTA, _rnd.randf_range(260, 400) * (1.0 if m == 0 else 0.85) * (1.0 if i > 0 else 1.15), SILUETA, 0.75)

func _prismas_lejos(l: Node2D) -> void:
	_tejido(l, 1, 12, func(x: float) -> void:
		var r := _rnd.randf_range(16, 30)
		for i in 3:
			_cubo(l, Vector2(x + (i - 1) * r * 1.2, Y_LEJOS - r * (0.35 + 1.1 * (1.0 - absf(i - 1.0)))), r * (1.0 if i != 1 else 1.15), 0.0, FONDO, 0.25))
	_tejido(l, 2, 11, func(x: float) -> void:  # flotan
		_cubo(l, Vector2(x, Y_LEJOS - _rnd.randf_range(88, 152)), _rnd.randf_range(6, 15), _rnd.randf_range(-0.4, 0.4), FONDO, 0.4))
	_tejido(l, 3, 40, func(x: float) -> void: _cubo(l, Vector2(x, Y_LEJOS - 2), _rnd.randf_range(6, 15), _rnd.randf_range(-0.3, 0.3), FONDO, 0.2))

func _prismas_cerca(l: Node2D) -> void:
	_tejido(l, 4, 70, func(x: float) -> void: _cubo(l, Vector2(x, Y_CERCA), _rnd.randf_range(5, 16), _rnd.randf_range(-0.5, 0.5), SILUETA, 0.35))
	_tejido(l, 5, 8, func(x: float) -> void:
		var r := _rnd.randf_range(13, 19)
		for i in 4:
			_cubo(l, Vector2(x + _rnd.randfn(0.0, r * 0.22), Y_CERCA - r * (0.4 + 1.35 * i)), r * (1.0 - 0.16 * i), _rnd.randfn(0.0, 0.14), SILUETA, 0.55)
		_cubo(l, Vector2(x, Y_CERCA - r * 6.3), r * 0.36, 0.3, SILUETA, 0.9))

func _prismas_alta(l: Node2D, cx: float, m: int) -> void:
	for c: Vector3 in [Vector3(-120, 40, 66), Vector3(110, 36, 74), Vector3(0, 90, 96), Vector3(-30, 236, 80), Vector3(24, 354, 64), Vector3(-10, 452, 46), Vector3(16, 556, 30), Vector3(96, 330, 24), Vector3(-116, 270, 30), Vector3(-90, 420, 16), Vector3(84, 480, 15), Vector3(-6, 640, 14)]:
		_cubo(l, Vector2(cx + c.x * (1.0 if m == 0 else -1.0), Y_ALTA - c.y), c.z, _rnd.randfn(0.0, 0.16), SILUETA, 0.65)

func _zarcillos_lejos(l: Node2D) -> void:
	_tejido(l, 1, 13, func(x: float) -> void: _zarcillo(l, x, Y_LEJOS, _rnd.randf_range(80, 128), 1.0 if _rnd.randf() < 0.5 else -1.0, FONDO, 0.35))
	_tejido(l, 2, 34, func(x: float) -> void: _zarcillo(l, x, Y_LEJOS, _rnd.randf_range(24, 58), 1.0 if _rnd.randf() < 0.5 else -1.0, FONDO, 0.0))

func _zarcillos_cerca(l: Node2D) -> void:
	_tejido(l, 3, 70, func(x: float) -> void: _zarcillo(l, x, Y_CERCA, _rnd.randf_range(16, 46), 1.0 if _rnd.randf() < 0.5 else -1.0, SILUETA, 0.0))
	_tejido(l, 4, 9, func(x: float) -> void: _zarcillo(l, x, Y_CERCA, _rnd.randf_range(80, 118), 1.0 if _rnd.randf() < 0.5 else -1.0, SILUETA, 0.9))
	_tejido(l, 5, 18, func(x: float) -> void:  # vainas entreabiertas
		var r := _rnd.randf_range(6, 11)
		_elipse(l, x, Y_CERCA - r * 0.8, r * 0.75, r * 1.2, SILUETA)
		_elipse(l, x, Y_CERCA - r * 0.9, r * 0.24, r * 0.75, BRILLO))

func _zarcillos_alta(l: Node2D, cx: float, m: int) -> void:
	for i in 6:
		var k := (i + 0.5) / 6.0 * 2.0 - 1.0
		_zarcillo(l, cx + k * 130.0, Y_ALTA, _rnd.randf_range(300, 430) * (1.0 - 0.40 * absf(k)) * (1.0 if m == 0 else 0.92), signf(k), SILUETA, 1.0 if i in [1, 2, 4] else 0.0)

func _obeliscos_lejos(l: Node2D) -> void:
	_tejido(l, 1, 4, func(x: float) -> void:  # un aro roto, medio enterrado
		var r := _rnd.randf_range(58, 86)
		var a0 := PI + _rnd.randf_range(0.0, 0.2)
		var a1 := TAU - _rnd.randf_range(0.5, 1.1)
		l.draw_arc(Vector2(x, Y_LEJOS - r * 0.45), r, a0 - 0.5, a1, 48, FONDO, r * 0.16)
		l.draw_arc(Vector2(x, Y_LEJOS - r * 0.45), r, a0 - 0.5, a1, 48, Color(BRILLO, 0.6), 1.1))
	_tejido(l, 2, 15, func(x: float) -> void: _losa(l, x, Y_LEJOS, _rnd.randf_range(56, 146), _rnd.randf_range(6, 13), FONDO, 0.35))
	_tejido(l, 3, 30, func(x: float) -> void: _losa(l, x, Y_LEJOS, _rnd.randf_range(12, 44), _rnd.randf_range(6, 16), FONDO, 0.3))

func _obeliscos_cerca(l: Node2D) -> void:
	_tejido(l, 4, 44, func(x: float) -> void: _losa(l, x, Y_CERCA, _rnd.randf_range(8, 34), _rnd.randf_range(5, 14), SILUETA, 0.45))
	_tejido(l, 5, 7, func(x: float) -> void: _losa(l, x, Y_CERCA, _rnd.randf_range(76, 128), _rnd.randf_range(9, 15), SILUETA, 0.7))

func _obeliscos_alta(l: Node2D, cx: float, m: int) -> void:
	for c: Vector3 in [Vector3(-110, 330, 40), Vector3(74, 440, 44), Vector3(-24, 590, 50), Vector3(150, 200, 34), Vector3(20, 150, 60)]:
		_losa(l, cx + c.x * (1.0 if m == 0 else -1.0), Y_ALTA, c.y, c.z, SILUETA, 0.75)

func _jardin_lejos(l: Node2D) -> void:
	_tejido(l, 1, 10, func(x: float) -> void: _arbol(l, x, Y_LEJOS, _rnd.randf_range(60, 120), FONDO))
	_tejido(l, 2, 12, func(x: float) -> void: _flor(l, x, Y_LEJOS, _rnd.randf_range(64, 128), _rnd.randf_range(13, 24), FONDO, 0.35))
	_tejido(l, 3, 100, func(x: float) -> void: _tallo(l, x, Y_LEJOS, _rnd.randf_range(20, 56), 1.3, FONDO))

func _jardin_cerca(l: Node2D) -> void:
	_tejido(l, 4, 150, func(x: float) -> void: _junco(l, x, Y_CERCA, _rnd.randf_range(12, 44), SILUETA))
	_tejido(l, 5, 50, func(x: float) -> void: _flor(l, x, Y_CERCA, _rnd.randf_range(12, 56), _rnd.randf_range(5, 10), SILUETA, 0.75, _rnd.randi_range(5, 8)))
	_tejido(l, 6, 7, func(x: float) -> void: _flor(l, x, Y_CERCA, _rnd.randf_range(86, 126), _rnd.randf_range(16, 24), SILUETA, 0.75, 8))

func _jardin_alta(l: Node2D, cx: float, m: int) -> void:
	for i in 8:
		var dx := _rnd.randfn(0.0, 60.0)
		_tallo(l, cx + dx, Y_ALTA, _rnd.randf_range(200, 420), 2.8, SILUETA, 0.4)
	for i in 6:
		var k := (i + 0.5) / 6.0 * 2.0 - 1.0
		_flor(l, cx + k * 130.0, Y_ALTA, _rnd.randf_range(260, 570) * (1.0 - 0.35 * absf(k)) * (1.0 if m == 0 else 0.92), _rnd.randf_range(48, 80), SILUETA, 0.8, _rnd.randi_range(6, 9))

## Una línea de cumbres, como el trazo de un púlsar: cada una tapa a la de atrás.
## Los senos caben enteros en 2048, para que la tira empalme.
func _onda(l: Node2D, y: float, alto: float, k: int, c: Color, luz: float) -> void:
	var linea := PackedVector2Array()
	for i in 1025:
		var x := i * 2.0
		var a := TAU * x / 2048.0
		var monte := pow(0.5 + 0.5 * sin(a * 4.0 + k * 0.5 + 0.7 * sin(a * 2.0 + k)), 3.0)
		var pico := 0.42 + 0.30 * sin(a * 23.0 + k * 1.9) + 0.18 * sin(a * 41.0 + k * 3.1) + 0.10 * sin(a * 79.0 + k * 0.7)
		linea.append(Vector2(x, y - alto * maxf(0.0, monte * pico) - 1.0 * absf(sin(a * 61.0 + k * 2.3))))
	var forma := linea.duplicate()
	forma.append(Vector2(2048, 200))
	forma.append(Vector2(0, 200))
	_poli(l, forma, c)
	l.draw_polyline(linea, Color(ASCUA, luz), 1.3)

## Un diente de león de aros, que vibra.
func _aro(l: Node2D, x: float, y: float, alto: float, c: Color, luz: float) -> void:
	var lean := _rnd.randfn(0.0, alto * 0.07)
	var p := Vector2(x + lean, y - alto)
	l.draw_polyline(_curva(Vector2(x, y + 2), Vector2(x, y - alto * 0.5), p), c, maxf(1.0, alto * 0.018))
	var r := alto * 0.17
	_mancha(l, p.x, p.y, r * 1.3, r * 1.3, BRILLO, 0.22 * luz)
	for i in 3:
		l.draw_arc(p, r * (0.36 + 0.32 * i), 0.0, TAU, 40, Color(c.lerp(ASCUA, luz * (0.95 - 0.28 * i)), 1.0), maxf(0.8, r * 0.055))
	_elipse(l, p.x, p.y, r * 0.15, r * 0.15, ASCUA.lerp(c, 1.0 - luz))

func _ondas_lejos(l: Node2D) -> void:
	for i in 7:
		_onda(l, Y_LEJOS - 66.0 + 11.0 * i, 96.0 - 6.0 * i, i, FONDO, 0.30 + 0.06 * i)

func _ondas_cerca(l: Node2D) -> void:
	_tejido(l, 4, 16, func(x: float) -> void: _aro(l, x, Y_CERCA, _rnd.randf_range(40, 124), SILUETA, 0.8))
	for i in 2:
		_onda(l, Y_CERCA - 8.0 + 9.0 * i, 34.0, 20 + i, SILUETA, 0.55)

func _ondas_alta(l: Node2D, cx: float, m: int) -> void:
	for i in 6:
		var k := (i + 0.5) / 6.0 * 2.0 - 1.0
		_aro(l, cx + k * 135.0 * (1.0 if m == 0 else -1.0), Y_ALTA, [330.0, 520.0, 250.0, 600.0, 400.0, 290.0][i] * (1.0 if m == 0 else 0.92), SILUETA, 0.85)

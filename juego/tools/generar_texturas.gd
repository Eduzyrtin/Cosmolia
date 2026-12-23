extends SceneTree
## Pinta las texturas del juego con las mismas recetas que
## ../bocetos/generar_estilo.py (masas de nube, maíz, juncos, árboles,
## cohete) y las guarda en assets/tex/. Necesita ventana (usa la GPU):
##   godot --path . --script tools/generar_texturas.gd
## y después `godot --headless --path . --import`.

const SOMBRAS: Array[Color] = [Color("#150b04"), Color("#1f1005"), Color("#2a1607")]
const MEDIOS: Array[Color] = [Color("#452408"), Color("#59300e"), Color("#6d3c13")]
const LUZ: Array[Color] = [Color("#8f521b"), Color("#a86423"), Color("#c07c2e")]
const CALIENTE: Array[Color] = [Color("#d99438"), Color("#eeb055"), Color("#ffc97e")]
const CREMA: Array[Color] = [Color("#ffe0aa"), Color("#ffefc8"), Color("#fff7e2")]
const L_SOMBRAS: Array[Color] = [Color("#171009"), Color("#211810"), Color("#2b2015")]
const L_MEDIOS: Array[Color] = [Color("#3a2c1e"), Color("#4a3826"), Color("#5c4830")]
const L_LUZ: Array[Color] = [Color("#7a6448"), Color("#94805f"), Color("#b09a78")]
const L_CALIENTE: Array[Color] = [Color("#c4ac8c"), Color("#d8c4a4"), Color("#e8d8bc")]
const L_CREMA: Array[Color] = [Color("#f4ead4"), Color("#fff7e2"), Color("#ffffff")]
const SILUETA := Color("#0a0503")
const DESTINO := "res://assets/tex/"

const DESENFOQUE := "
shader_type canvas_item;
render_mode blend_disabled, unshaded;
uniform sampler2D fuente : filter_nearest, repeat_disable;
uniform float sigma = 1.0;
uniform int radio = 3;
void fragment() {
	vec2 px = 1.0 / vec2(textureSize(fuente, 0));
	vec4 suma = vec4(0.0);
	float peso = 0.0;
	for (int y = -radio; y <= radio; y++) {
		for (int x = -radio; x <= radio; x++) {
			vec2 d = vec2(float(x), float(y));
			float w = exp(-dot(d, d) / (2.0 * sigma * sigma));
			suma += texture(fuente, UV + d * px) * w;
			peso += w;
		}
	}
	suma /= peso;
	COLOR = vec4(suma.a > 0.0005 ? suma.rgb / suma.a : vec3(0.0), suma.a);
}
"

class Lienzo extends Node2D:
	var pintar: Callable
	func _draw() -> void:
		if pintar.is_valid():
			pintar.call(self)

var _rnd := RandomNumberGenerator.new()
var _suave: GradientTexture2D

func _initialize() -> void:
	_suave = GradientTexture2D.new()
	_suave.width = 256
	_suave.height = 256
	_suave.fill = GradientTexture2D.FILL_RADIAL
	_suave.fill_from = Vector2(0.5, 0.5)
	_suave.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0.22), Color(1, 1, 1, 0)])
	_suave.gradient = g
	_todo()

## Con «naves» como argumento pinta solo las naves.
func _todo() -> void:
	await process_frame
	for n: String in ["sonda", "etapas", "lapiz", "farol"]:
		_guardar(await _hornear(240, 384, 4, 0.4, Callable(self, "_nave_" + n)), "nave_" + n)
	if "naves" in OS.get_cmdline_user_args():
		quit()
		return
	# atlas de nubes 4x4: filas 0-1 banco (como el boceto 09), fila 2
	# torres (boceto 08), fila 3 polvo lunar (boceto 11)
	var atlas := Image.create(2048, 1280, false, Image.FORMAT_RGBA8)
	for i in 16:
		var celda: Image
		if i < 8:
			celda = await _hornear(512, 320, 2, 2.6 * 2.2, _celda_masa.bind(300 + i * 13, 50.0, 2.2, 0.62, false))
		elif i < 12:
			celda = await _hornear(512, 320, 2, 2.6, _celda_masa.bind(700 + i * 17, 110.0, 1.0, 0.62, false))
		else:
			celda = await _hornear(512, 320, 2, 2.6 * 2.2, _celda_masa.bind(900 + i * 11, 50.0, 2.2, 0.34, true))
		atlas.blit_rect(celda, Rect2i(0, 0, 512, 320), Vector2i((i % 4) * 512, (i / 4) * 320))
	_guardar(atlas, "nubes_atlas")
	_guardar(await _hornear(2048, 192, 4, 0.45, _tira_lejos), "flora_lejos")
	_guardar(await _hornear(2048, 192, 4, 0.35, _tira_cerca), "flora_cerca")
	_guardar(await _hornear(1024, 720, 3, 0.35, _mata_alta), "flora_alta")
	_guardar(await _hornear(240, 384, 4, 0.4, _cohete), "cohete")
	_guardar(_suave.get_image(), "suave")
	print("TEXTURAS LISTAS")
	quit()

func _guardar(img: Image, nombre: String) -> void:
	var err := img.save_png(DESTINO + nombre + ".png")
	print("%s.png %dx%d -> %s" % [nombre, img.get_width(), img.get_height(), error_string(err)])

## Pinta a `ss` veces el tamaño y reduce con un desenfoque gaussiano
## (sigma en píxeles finales) sobre alfa premultiplicado.
func _hornear(w: int, h: int, ss: int, sigma: float, pintar: Callable) -> Image:
	var a := SubViewport.new()
	a.size = Vector2i(w * ss, h * ss)
	a.transparent_bg = true
	a.disable_3d = true
	a.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var l := Lienzo.new()
	l.scale = Vector2(ss, ss)
	l.pintar = pintar
	a.add_child(l)
	root.add_child(a)
	var b := SubViewport.new()
	b.size = Vector2i(w, h)
	b.transparent_bg = true
	b.disable_3d = true
	b.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var r := ColorRect.new()
	r.size = Vector2(w, h)
	var sm := ShaderMaterial.new()
	sm.shader = Shader.new()
	sm.shader.code = DESENFOQUE
	sm.set_shader_parameter("fuente", a.get_texture())
	sm.set_shader_parameter("sigma", sigma * ss)
	sm.set_shader_parameter("radio", clampi(int(ceil(sigma * ss * 2.6)), 1, 32))
	r.material = sm
	b.add_child(r)
	root.add_child(b)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := b.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	a.queue_free()
	b.queue_free()
	return img

func _elige(lista: Array[Color]) -> Color:
	return lista[_rnd.randi() % lista.size()]

func _punto(l: Node2D, x: float, y: float, r: float, c: Color, op := 1.0) -> void:
	l.draw_circle(Vector2(x, y), maxf(0.2, r), Color(c, op))

func _mancha(l: Node2D, x: float, y: float, rx: float, ry: float, c: Color, op: float) -> void:
	l.draw_texture_rect(_suave, Rect2(x - rx, y - ry, rx * 2.0, ry * 2.0), false, Color(c, op))

# ---------------- nubes: masa() del boceto ----------------
func _celda_masa(l: Node2D, semilla: int, R: float, esc: float, aplast: float, lunar: bool) -> void:
	l.draw_set_transform(Vector2(256, 168), 0.0, Vector2(esc, esc))
	_masa(l, R, aplast, semilla, lunar)

func _masa(l: Node2D, R: float, aplast: float, semilla: int, lunar: bool) -> void:
	_rnd.seed = semilla
	var som := L_SOMBRAS if lunar else SOMBRAS
	var med := L_MEDIOS if lunar else MEDIOS
	var luz := L_LUZ if lunar else LUZ
	var cal := L_CALIENTE if lunar else CALIENTE
	var cre := L_CREMA if lunar else CREMA
	var lobulos: Array[Vector3] = [Vector3(0, 0, 1)]
	for i in _rnd.randi_range(3, 5):
		var a := _rnd.randf() * TAU
		var d := _rnd.randf_range(0.30, 0.72)
		lobulos.append(Vector3(cos(a) * d, sin(a) * d, _rnd.randf_range(0.32, 0.60)))
	var nR := R
	for lob in lobulos:
		var nx := lob.x * R * 1.05
		var ny := lob.y * R * aplast * 0.95
		nR = R * lob.z
		for i in int(16 + nR * 1.15):
			var a := _rnd.randf() * TAU
			var rr := nR * (0.04 + 0.96 * pow(_rnd.randf(), 0.62))
			var x := nx + cos(a) * rr * 1.22
			var y := ny + sin(a) * rr * aplast
			var t := clampf(0.5 - 0.62 * y / (R * aplast) + _rnd.randfn(0.0, 0.18), 0.0, 1.0)
			var col: Color
			if t < 0.24: col = _elige(som)
			elif t < 0.52: col = _elige(med)
			elif t < 0.78: col = _elige(luz)
			elif t < 0.92: col = _elige(cal)
			else: col = _elige(cre)
			var r := nR * (0.055 + 0.125 * _rnd.randf())
			_punto(l, x + _rnd.randfn(0.0, r * 0.35), y + _rnd.randfn(0.0, r * 0.35), r, col)
	# brotes de coliflor en el perímetro
	for i in _rnd.randi_range(7, 10):
		var a := _rnd.randf() * TAU
		var rr := R * (0.92 + 0.18 * _rnd.randf())
		var bx := cos(a) * rr * 1.22
		var by := sin(a) * rr * aplast
		var arriba := -by / (R * aplast) > -0.2
		var col := (_elige(cal) if _rnd.randf() < 0.7 else _elige(cre)) if arriba \
			else (_elige(som) if _rnd.randf() < 0.55 else _elige(med))
		for j in _rnd.randi_range(4, 8):
			var br := nR * (0.04 + 0.07 * _rnd.randf())
			_punto(l, bx + _rnd.randfn(0.0, br * 1.6), by + _rnd.randfn(0.0, br * 1.6), br, col, 0.95)
	# grano interno fino
	for i in int(R * 0.55):
		var x := clampf(_rnd.randfn(0.0, R * 0.60), -R * 1.5, R * 1.5)
		var y := -minf(absf(_rnd.randfn(0.0, R * 0.34)), R * 0.9) - R * 0.08
		_punto(l, x, y, 0.5 + _rnd.randf() * 1.5, _elige(cre), 0.35 + 0.5 * _rnd.randf())
	# translucidez interior
	_mancha(l, 0, -R * aplast * 0.30, R * 0.80, R * aplast * 0.62, cal[1], 0.34)
	_mancha(l, 0, -R * aplast * 0.45, R * 0.48, R * aplast * 0.42, cre[0], 0.38)

# ---------------- flora en silueta ----------------
static func _curva(p0: Vector2, c: Vector2, p1: Vector2, n := 8) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		out.append(p0.lerp(c, t).lerp(c.lerp(p1, t), t))
	return out

func _poli(l: Node2D, pts: PackedVector2Array, c: Color) -> void:
	# descarta polígonos degenerados: draw_colored_polygon no los admite
	if not Geometry2D.triangulate_polygon(pts).is_empty():
		l.draw_colored_polygon(pts, c)

func _tallo(l: Node2D, x: float, y: float, alto: float, grosor: float, c: Color, rima := 0.30) -> void:
	var x2 := x + _rnd.randfn(0.0, alto * 0.05)
	var tronco := _curva(Vector2(x - grosor, y), Vector2(x - grosor * 0.4, y - alto * 0.5), Vector2(x2 - 0.5, y - alto))
	tronco.append_array(_curva(Vector2(x2 + 0.5, y - alto), Vector2(x + grosor * 0.4, y - alto * 0.5), Vector2(x + grosor, y)))
	_poli(l, tronco, c)
	for i in _rnd.randi_range(5, 8):
		var k := _rnd.randf_range(0.25, 0.92)
		var yy := y - alto * k
		var xx := lerpf(x, x2, k * k)
		var lado := -1.0 if _rnd.randf() < 0.5 else 1.0
		var largo := alto * _rnd.randf_range(0.09, 0.22)
		var sag := _rnd.randf_range(0.12, 0.32) * largo
		var hoja := _curva(Vector2(xx, yy), Vector2(xx + lado * largo * 0.55, yy - sag), Vector2(xx + lado * largo, yy - largo * 0.55))
		var vuelta := _curva(Vector2(xx + lado * largo, yy - largo * 0.55), Vector2(xx + lado * largo * 0.50, yy + sag * 0.45), Vector2(xx + lado * 0.6, yy + grosor * 0.9))
		vuelta.remove_at(0)
		hoja.append_array(vuelta)
		_poli(l, hoja, c)
	if _rnd.randf() < rima:
		l.draw_polyline(_curva(Vector2(x + grosor * 0.9, y), Vector2(x + grosor * 0.2, y - alto * 0.5), Vector2(x2, y - alto)), Color("#c07c2e", 0.30), 0.8)

func _junco(l: Node2D, x: float, y: float, alto: float, c: Color) -> void:
	var lean := _rnd.randfn(0.0, alto * 0.12)
	l.draw_polyline(_curva(Vector2(x, y), Vector2(x + lean, y - alto * 0.5), Vector2(x + lean * 1.6, y - alto)), c, _rnd.randf_range(0.8, 1.8))

func _elipse(l: Node2D, x: float, y: float, rx: float, ry: float, c: Color) -> void:
	var pts := PackedVector2Array()
	for i in 28:
		var a := TAU * i / 28.0
		pts.append(Vector2(x + cos(a) * rx, y + sin(a) * ry))
	l.draw_colored_polygon(pts, c)

func _arbol(l: Node2D, x: float, y: float, alto: float, c: Color) -> void:
	var tr := alto * 0.42
	_poli(l, PackedVector2Array([Vector2(x - alto * 0.03, y), Vector2(x - alto * 0.015, y - tr),
		Vector2(x + alto * 0.015, y - tr), Vector2(x + alto * 0.03, y)]), c)
	var cy := y - tr - alto * 0.18
	for i in _rnd.randi_range(4, 7):
		var rx := alto * _rnd.randf_range(0.10, 0.20)
		_elipse(l, x + _rnd.randfn(0.0, alto * 0.10), cy + _rnd.randfn(0.0, alto * 0.07), rx, rx * _rnd.randf_range(0.6, 0.9), c)
	if _rnd.randf() < 0.5:
		_mancha(l, x - alto * 0.06, cy - alto * 0.06, alto * 0.14, alto * 0.10, Color("#c07c2e"), 0.22)

## Repite cada elemento a ±2048 para que la tira cierre sin costura.
func _tejido(l: Node2D, semilla: int, n: int, f: Callable) -> void:
	for i in n:
		for dx in [-2048.0, 0.0, 2048.0]:
			_rnd.seed = semilla * 1009 + i * 7919
			var x: float = _rnd.randf() * 2048.0 + dx
			if x > -200.0 and x < 2248.0:
				f.call(x)

func _tira_lejos(l: Node2D) -> void:
	var c := SILUETA.lerp(Color("#2b1608"), 0.30)
	var y := 180.0
	_tejido(l, 1, 11, func(x: float) -> void: _arbol(l, x, y, _rnd.randf_range(44, 104), c))
	_tejido(l, 2, 130, func(x: float) -> void: _tallo(l, x, y, _rnd.randf_range(26, 74), 1.3, c))
	_tejido(l, 3, 60, func(x: float) -> void: _elipse(l, x, y + 4, _rnd.randf_range(24, 80), _rnd.randf_range(6, 17), c))
	l.draw_rect(Rect2(0, y, 2048, 20), c)

func _tira_cerca(l: Node2D) -> void:
	var y := 176.0
	_tejido(l, 11, 190, func(x: float) -> void: _junco(l, x, y, _rnd.randf_range(16, 58), SILUETA))
	_tejido(l, 12, 105, func(x: float) -> void: _tallo(l, x, y, _rnd.randf_range(28, 86), 1.6, SILUETA))
	_tejido(l, 13, 9, func(x: float) -> void: _tallo(l, x, y, _rnd.randf_range(95, 150), 2.2, SILUETA))
	_tejido(l, 14, 16, func(x: float) -> void:
		for k in _rnd.randi_range(3, 5):
			var r := _rnd.randf_range(5, 13)
			_elipse(l, x + _rnd.randfn(0.0, 9.0), y - r * 0.4, r * 1.3, r, SILUETA))
	_tejido(l, 15, 70, func(x: float) -> void: _elipse(l, x, y + 3, _rnd.randf_range(18, 70), _rnd.randf_range(4, 11), SILUETA))
	l.draw_rect(Rect2(0, y, 2048, 30), SILUETA)
	# flores: acento rosado contenido
	_tejido(l, 16, 9, func(x: float) -> void:
		for k in 7:
			_punto(l, x + _rnd.randfn(0.0, 16.0), y - 3.0 + _rnd.randfn(0.0, 4.0), _rnd.randf_range(1.0, 2.0),
				_elige([Color("#8f4a42"), Color("#a4524a"), Color("#b96a5c"), Color("#ffe0aa")] as Array[Color]), 0.8))

## Dos matas de maíz alto (512 px cada una) para enmarcar el primer plano.
func _mata_alta(l: Node2D) -> void:
	for m in 2:
		_rnd.seed = 4000 + m * 31
		var cx := 256.0 + m * 512.0
		for i in 15:
			var dx := _rnd.randfn(0.0, 52.0)
			var alto := _rnd.randf_range(250, 660) * (1.0 - minf(absf(dx) / 260.0, 0.6))
			_tallo(l, cx + dx, 712.0, alto, 2.8, SILUETA, 0.4)

# ---------------- cohete del boceto 09 (240x384 = 40x64 a 6x) ----------------
func _cohete(l: Node2D) -> void:
	# el boceto va de y=-27 (punta) a y=+30 (aletas); aquí ocupa -32..+32
	var k := 64.0 / 57.0
	l.draw_set_transform(Vector2(120, 192 + (27.0 * k - 32.0) * 6.0), 0.0, Vector2(6.0 * k, 6.0 * k))
	var cobre := Color("#c07c2e")
	for s in [-1.0, 1.0]:
		_poli(l, PackedVector2Array([Vector2(s * 7, 11), Vector2(s * 16, 30), Vector2(s * 7, 24.5)]), cobre)
		_poli(l, PackedVector2Array([Vector2(s * 7, 18), Vector2(s * 16, 30), Vector2(s * 7, 24.5)]), Color("#8f521b"))
	_poli(l, PackedVector2Array([Vector2(-4.6, 25), Vector2(4.6, 25), Vector2(5.6, 28.5), Vector2(-5.6, 28.5)]), Color("#2a1607"))
	var cuerpo := PackedVector2Array([Vector2(-8, 26)])
	cuerpo.append_array(_curva(Vector2(-8, -14), Vector2(0, -40), Vector2(8, -14), 28))
	cuerpo.append(Vector2(8, 26))
	_poli(l, cuerpo, Color("#e8dcc8"))
	# costado derecho apenas en sombra: da volumen sin romper el plano
	var lado := PackedVector2Array([Vector2(3.6, 26)])
	for p in _curva(Vector2(-8, -14), Vector2(0, -40), Vector2(8, -14), 28):
		if p.x > 3.6:
			lado.append(p)
	lado.append(Vector2(8, 26))
	_poli(l, lado, Color("#cdb795"))
	l.draw_rect(Rect2(-8, 21.6, 16, 1.5), Color("#c07c2e"))
	l.draw_circle(Vector2(0, -6), 5.9, Color("#c07c2e"))
	l.draw_circle(Vector2(0, -6), 4.6, Color("#2a1607"))
	l.draw_circle(Vector2(-1.5, -7.6), 1.1, Color("#ffe0aa"))


# ---------------- las otras naves (Naves.LISTA) ----------------
# Mismo lienzo a 6x con el origen en el centro: de y=-32 a y=+32 y dentro de
# FisicaCohete.CASCO, que es con lo que choca la nave. La llama sale de y=28.
const HUESO := Color("#e8dcc8")
const HUESO_SOMBRA := Color("#cdb795")
const COBRE := Color("#c07c2e")
const CUERO := Color("#8f521b")
const OSCURO := Color("#2a1607")

func _centrar(l: Node2D) -> void:
	l.draw_set_transform(Vector2(120, 192), 0.0, Vector2(6, 6))

func _ojo(l: Node2D, c: Vector2, r: float) -> void:
	l.draw_circle(c, r, COBRE)
	l.draw_circle(c, r * 0.78, OSCURO)
	l.draw_circle(c + Vector2(-0.26, -0.27) * r, r * 0.19, Color("#ffe0aa"))

## La del boceto 11: cabeza cuadrada, faldón y patas abiertas.
func _nave_sonda(l: Node2D) -> void:
	_centrar(l)
	l.draw_line(Vector2(2.6, -26), Vector2(0.4, -31.6), COBRE, 0.7)
	l.draw_circle(Vector2(0.4, -31.0), 1.0, Color("#ffe0aa"))
	for s: float in [-1.0, 1.0]:
		l.draw_line(Vector2(s * 7.5, 6), Vector2(s * 15.6, 30.4), CUERO, 1.9)
		l.draw_line(Vector2(s * 10.0, 15.5), Vector2(s * 13.0, 22.4), COBRE, 2.9)
		l.draw_line(Vector2(s * 3.5, 16), Vector2(s * 12.8, 23.0), CUERO, 1.2)
		_poli(l, PackedVector2Array([Vector2(s * 12.6, 30.4), Vector2(s * 17.5, 30.4), Vector2(s * 17.5, 32), Vector2(s * 12.2, 32)]), COBRE)
	_poli(l, PackedVector2Array([Vector2(-3.0, 15), Vector2(3.0, 15), Vector2(5.4, 27.5), Vector2(-5.4, 27.5)]), OSCURO)
	_poli(l, PackedVector2Array([Vector2(-6.4, -14), Vector2(6.4, -14), Vector2(10.6, 16), Vector2(-10.6, 16)]), HUESO)
	_poli(l, PackedVector2Array([Vector2(2.6, -14), Vector2(6.4, -14), Vector2(10.6, 16), Vector2(4.6, 16)]), HUESO_SOMBRA)
	_poli(l, PackedVector2Array([Vector2(-10.1, 12.4), Vector2(10.1, 12.4), Vector2(10.6, 16), Vector2(-10.6, 16)]), COBRE)
	l.draw_line(Vector2(-7.6, -4.6), Vector2(7.6, -4.6), HUESO_SOMBRA.darkened(0.15), 0.6)
	l.draw_rect(Rect2(-4.6, -0.6, 9.2, 8.6), HUESO_SOMBRA.darkened(0.12))
	l.draw_rect(Rect2(-3.8, 0.2, 7.6, 7.0), HUESO)
	l.draw_rect(Rect2(-5.8, -15.6, 11.6, 2.2), OSCURO)
	l.draw_rect(Rect2(-5.6, -27, 11.2, 11.6), HUESO)
	l.draw_rect(Rect2(2.4, -27, 3.2, 11.6), HUESO_SOMBRA)
	_ojo(l, Vector2(0, -21.2), 4.3)

## Lanzador de tres etapas, cada una más ancha, con su torre de escape.
func _nave_etapas(l: Node2D) -> void:
	_centrar(l)
	for s: float in [-1.0, 1.0]:
		_poli(l, PackedVector2Array([Vector2(s * 8.4, 14), Vector2(s * 17.5, 32), Vector2(s * 8.4, 26)]), COBRE)
		_poli(l, PackedVector2Array([Vector2(s * 8.4, 20), Vector2(s * 17.5, 32), Vector2(s * 8.4, 26)]), CUERO)
	for x: float in [-5.2, 0.0, 5.2]:
		_poli(l, PackedVector2Array([Vector2(x - 1.5, 25), Vector2(x + 1.5, 25), Vector2(x + 2.4, 29.4), Vector2(x - 2.4, 29.4)]), OSCURO)
	# [medio ancho, desde, hasta]
	for e: Vector3 in [Vector3(9.0, 5, 26), Vector3(7.2, -8, 3), Vector3(5.2, -18, -10)]:
		l.draw_rect(Rect2(-e.x, e.y, e.x * 2.0, e.z - e.y), HUESO)
		l.draw_rect(Rect2(e.x * 0.42, e.y, e.x * 0.58, e.z - e.y), HUESO_SOMBRA)
	_poli(l, PackedVector2Array([Vector2(-7.2, 3), Vector2(7.2, 3), Vector2(9.0, 5), Vector2(-9.0, 5)]), OSCURO)
	_poli(l, PackedVector2Array([Vector2(-5.2, -10), Vector2(5.2, -10), Vector2(7.2, -8), Vector2(-7.2, -8)]), OSCURO)
	_poli(l, PackedVector2Array([Vector2(-1.4, -25.5), Vector2(1.4, -25.5), Vector2(5.2, -18), Vector2(-5.2, -18)]), COBRE)
	_poli(l, PackedVector2Array([Vector2(0.4, -25.5), Vector2(1.4, -25.5), Vector2(5.2, -18), Vector2(2.2, -18)]), CUERO)
	l.draw_line(Vector2(0, -25), Vector2(0, -32), OSCURO, 1.0)
	l.draw_line(Vector2(0, -28.4), Vector2(0, -30.8), COBRE, 1.8)
	# damero de las cintas
	l.draw_rect(Rect2(-9, 19, 6, 7), OSCURO)
	l.draw_rect(Rect2(3, 19, 6, 7), OSCURO)
	l.draw_rect(Rect2(-3, 12, 6, 7), OSCURO)
	l.draw_rect(Rect2(-7.2, -3.4, 14.4, 1.6), COBRE)
	_ojo(l, Vector2(0, -14.2), 2.7)

func _nave_lapiz(l: Node2D) -> void:
	_centrar(l)
	for s: float in [-1.0, 1.0]:
		_poli(l, PackedVector2Array([Vector2(s * 7.6, 8), Vector2(s * 17.5, 32), Vector2(s * 7.6, 25)]), HUESO)
		_poli(l, PackedVector2Array([Vector2(s * 7.6, 17), Vector2(s * 17.5, 32), Vector2(s * 7.6, 25)]), HUESO_SOMBRA)
	_poli(l, PackedVector2Array([Vector2(-6.4, 25), Vector2(6.4, 25), Vector2(5.4, 29.6), Vector2(-5.4, 29.6)]), Color("#a4524a"))
	# madera, mina y tres caras del cuerpo
	_poli(l, PackedVector2Array([Vector2(0, -32), Vector2(8.4, -12), Vector2(-8.4, -12)]), Color("#ecc890"))
	_poli(l, PackedVector2Array([Vector2(0, -32), Vector2(8.4, -12), Vector2(3.4, -12)]), Color("#cfa468"))
	_poli(l, PackedVector2Array([Vector2(0, -32), Vector2(2.7, -25.6), Vector2(-2.7, -25.6)]), OSCURO)
	for c: Array in [[-8.4, -3.2, Color("#ffc97e")], [-3.2, 3.6, Color("#eeb055")], [3.6, 8.4, Color("#c98630")]]:
		var x0: float = c[0]
		var x1: float = c[1]
		var pts := PackedVector2Array([Vector2(x0, 20), Vector2(x0, -12)])
		for i in range(1, 8):  # el pico de la pintura al sacar punta
			var k := i / 8.0
			pts.append(Vector2(lerpf(x0, x1, k), -12.0 - sin(k * PI) * 2.4))
		pts.append_array([Vector2(x1, -12), Vector2(x1, 20)])
		_poli(l, pts, c[2])
	l.draw_rect(Rect2(-8.6, 19, 17.2, 6.4), Color("#d8c4a4"))
	l.draw_rect(Rect2(3.6, 19, 5.0, 6.4), Color("#a98f68"))
	for y: float in [20.4, 22.6]:
		l.draw_rect(Rect2(-8.6, y, 17.2, 0.8), CUERO)
	_ojo(l, Vector2(0, -3.0), 4.6)

## Farol de papel encendido por dentro.
func _nave_farol(l: Node2D) -> void:
	_centrar(l)
	for s: float in [-1.0, 1.0]:
		var pata := _curva(Vector2(s * 4.0, 19), Vector2(s * 15.5, 17), Vector2(s * 16.2, 31), 20)
		l.draw_polyline(pata, CUERO, 1.8)
		l.draw_circle(Vector2(s * 16.0, 30.6), 1.5, COBRE)
	_poli(l, PackedVector2Array([Vector2(-3.4, 22), Vector2(3.4, 22), Vector2(4.6, 28.5), Vector2(-4.6, 28.5)]), OSCURO)
	l.draw_arc(Vector2(0, -29.4), 2.0, 0.0, TAU, 24, COBRE, 0.8)
	var papel := PackedVector2Array()
	for i in 48:
		var a := TAU * i / 48.0
		# un barril: más lleno que una elipse
		papel.append(Vector2(signf(cos(a)) * pow(absf(cos(a)), 0.72) * 9.6, -2.5 + signf(sin(a)) * pow(absf(sin(a)), 0.86) * 21.5))
	_poli(l, papel, Color("#e08a30"))
	_mancha(l, 0, -1, 9.0, 21.0, Color("#ffdf9e"), 0.95)
	_mancha(l, 0, 1, 6.0, 13.0, Color("#fff7e2"), 0.9)
	for i in 9:
		var y := -20.0 + i * 4.5
		var w := 9.6 * pow(maxf(1.0 - pow(absf(y + 2.5) / 21.5, 2.4), 0.0), 0.46)
		l.draw_polyline(_curva(Vector2(-w, y), Vector2(0, y + 2.0), Vector2(w, y), 16), Color(CUERO, 0.62), 0.55)
	l.draw_rect(Rect2(-5.6, -27.4, 11.2, 3.4), OSCURO)
	l.draw_rect(Rect2(-5.6, -25.0, 11.2, 1.0), COBRE)
	l.draw_rect(Rect2(-5.6, 18.6, 11.2, 3.6), OSCURO)
	l.draw_rect(Rect2(-5.6, 18.6, 11.2, 1.0), COBRE)

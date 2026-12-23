class_name Texturas
extends RefCounted
## Texturas del juego. Las pintadas (dorados cálidos sobre negro, con desenfoque
## gaussiano real) vienen pre-renderizadas en assets/tex/ — genera con
## tools/generar_assets.py y vuelve a cargar. Aquí sólo se cargan; el cohete y
## la llama se dibujan a mano porque son formas simples que leen bien chicas.

const PALETA := {
	"negro": Color("#050302"),
	"sombra": Color("#150b04"),
	"medio": Color("#452408"),
	"lit": Color("#8f521b"),
	"calido": Color("#d99438"),
	"crema": Color("#ffe0aa"),
	"blanco": Color("#fff7e2"),
}

static func _tex(ruta: String) -> Texture2D:
	return load(ruta) as Texture2D

static func estrellas_densa() -> Texture2D:
	return _tex("res://assets/tex/estrellas_densa.png")

static func estrellas_suelta() -> Texture2D:
	return _tex("res://assets/tex/estrellas_suelta.png")

## Compat: campo_polvo(..., semilla) → densa (7) o suelta (8).
static func campo_polvo(_w := 512, _h := 512, _n := 900, semilla := 7) -> Texture2D:
	return estrellas_suelta() if semilla == 8 else estrellas_densa()

static func nubes() -> Texture2D:
	return _tex("res://assets/tex/nubes.png")

static func planeta() -> Texture2D:
	return _tex("res://assets/tex/planeta.png")

static func planeta_silueta() -> Texture2D:
	return _tex("res://assets/tex/planeta_silueta.png")

static func luna() -> Texture2D:
	return _tex("res://assets/tex/luna.png")

## Luna aleatoria por partida (FASE 8): disco con caída radial suave, tinte
## cálido random, maria oscuros, tierras altas claras, cráteres (elipses
## oscuras con caída cuadrática y brillo tenue en el borde) y terminador
## (la mitad contraria a la luz se oscurece). Sin bordes duros: el filtro
## lineal del proyecto las suaviza.
static func luna_aleatoria(rnd: RandomNumberGenerator) -> ImageTexture:
	var w := 512
	var img := _img(w, w)
	img.fill(Color(0, 0, 0, 0))
	var c := w / 2.0
	var r := w * 0.5  # radio exacto: con la escala D_LUNA_PX/512 el radio
	                  # visible queda en 512 = ZONA_LUNA (mismo círculo que
	                  # la Tierra: disco sólido, borde de ~1 px de AA)
	var base := PALETA["calido"].lerp(PALETA["crema"], rnd.randf_range(0.15, 0.6))
	var oscuro := PALETA["sombra"].lerp(PALETA["medio"], rnd.randf())
	# disco: opaco dentro, limbo cálido suave (como la Tierra: se lee
	# SÓLIDO sobre el cielo negro, sin borde difuminado). La luz viene de
	# arriba-izquierda: el terminador oscurece la parte inferior-derecha.
	var x0 := int(c - r)
	var x1 := int(c + r)
	for y in range(max(0, int(c - r)), min(w - 1, int(c + r)) + 1):
		for x in range(max(0, x0), min(w - 1, x1) + 1):
			var d := Vector2(x - c, y - c).length() / r
			if d <= 1.0:
				var col := base.lerp(oscuro, smoothstep(0.72, 1.0, d) * 0.55)
				var lit: float = clamp(0.5 + (-(x - c) * 0.8 - (y - c) * 0.6) / (r * 1.2) * 0.7, 0.0, 1.0)
				col = col.lerp(col * 0.45, 1.0 - lit)
				# borde de círculo exacto: sólo ~1 px de antialiasing
				_poner(img, x, y, col, clamp((1.0 - d) * r * 2.0, 0.0, 1.0))
	# maria: grandes manchas oscuras planas (los mares lunares son oscuros)
	for i in range(rnd.randi_range(2, 4)):
		var ang2 := rnd.randf() * TAU
		var d2 := rnd.randf_range(0.0, r * 0.45)
		_elipse_tinta(img, c + cos(ang2) * d2, c + sin(ang2) * d2,
			rnd.randf_range(70.0, 130.0), rnd.randf_range(48.0, 90.0),
			oscuro, rnd.randf_range(0.18, 0.28))
	# tierras altas: manchas claras suaves
	for i in range(rnd.randi_range(1, 3)):
		var ang3 := rnd.randf() * TAU
		var d3 := rnd.randf_range(r * 0.2, r * 0.65)
		_elipse_tinta(img, c + cos(ang3) * d3, c + sin(ang3) * d3,
			rnd.randf_range(34.0, 70.0), rnd.randf_range(24.0, 48.0),
			PALETA["crema"], rnd.randf_range(0.12, 0.2))
	# cráteres: elipses oscuras suaves + brillo tenue en el borde
	var n := rnd.randi_range(9, 15)
	for i in range(n):
		var ang := rnd.randf() * TAU
		var dist := sqrt(rnd.randf()) * r * 0.75
		var cx := c + cos(ang) * dist
		var cy := c + sin(ang) * dist * 0.9
		var cr := rnd.randf_range(14.0, 42.0)
		_elipse_tinta(img, cx, cy, cr, cr * rnd.randf_range(0.7, 1.0), oscuro,
			rnd.randf_range(0.3, 0.55))
		_elipse_tinta(img, cx + cr * 0.35, cy - cr * 0.35, cr * 0.45,
			cr * 0.35, PALETA["blanco"], 0.14)
	return ImageTexture.create_from_image(img)

static func tierra() -> Texture2D:
	return _tex("res://assets/tex/tierra.png")

static func chispa_tex() -> Texture2D:
	return _tex("res://assets/tex/chispa.png")

static func circulo() -> Texture2D:
	return _tex("res://assets/tex/circulo.png")

## Galaxia espiral elíptica procedural (FASE 2): 128x128, núcleo
## brillante, disco difuso y dos brazos que se enrollan; el color va
## de crema en el centro a dorado/marrón en el borde. Se genera una
## vez por semilla y se usa como sprite lejano en fondo.gd.
static func galaxia(semilla := 101) -> ImageTexture:
	var w := 128
	var img := _img(w, w)
	img.fill(Color(0, 0, 0, 0))
	var rnd := RandomNumberGenerator.new()
	rnd.seed = semilla
	var c := w / 2.0
	var incl := rnd.randf_range(0.35, 0.55)  # aplastamiento del disco
	var ang := rnd.randf_range(0.0, TAU)
	var fase := rnd.randf_range(0.0, TAU)
	var ca := cos(ang)
	var sa := sin(ang)
	for y in range(w):
		for x in range(w):
			var dx := x - c
			var dy := y - c
			# rota a la inclinación de la galaxia
			var u := dx * ca + dy * sa
			var v: float = (-dx * sa + dy * ca) / maxf(0.25, incl)
			var d: float = sqrt(u * u + v * v) / (w * 0.46)
			if d >= 1.0:
				continue
			var a := atan2(v, u)
			# brazos: dos espirales que se enrollan con el radio
			var brazo: float = pow(0.5 + 0.5 * cos(2.0 * (a + 2.3 * d) - fase), 4.0)
			var brillo: float = exp(-d * 2.6) * 0.9 + brazo * exp(-d * 2.0) * 0.7
			var col := Color(1.0, 0.95, 0.85).lerp(Color(0.85, 0.6, 0.3), clamp(d * 1.2, 0.0, 1.0))
			col = col.lerp(Color(0.35, 0.2, 0.08), clamp(d - 0.55, 0.0, 0.45) * 2.0)
			img.set_pixel(x, y, Color(col.r, col.g, col.b, clamp(brillo, 0.0, 0.92)))
	return ImageTexture.create_from_image(img)

## Luna 3D (Ruta B): textura equirectangular 1024x512 para la esfera
## de MeshInstance3D. Misma lógica que luna_aleatoria (base cálida,
## maria oscuros, tierras altas claras, cráteres) pero en espacio
## lon/lat: el terminador lo pone la luz direccional, no la textura.
## Se genera una vez por partida desde Luna.nueva_partida().
static func luna_equirect(rnd: RandomNumberGenerator) -> ImageTexture:
	var w := 1024
	var h := 512
	var img := _img(w, h)
	var base := PALETA["calido"].lerp(PALETA["crema"], rnd.randf_range(0.15, 0.6))
	var oscuro := PALETA["sombra"].lerp(PALETA["medio"], rnd.randf())
	for y in range(h):
		for x in range(w):
			# ligera variación polar para que no sea una esfera plana
			var lat: float = PI * 0.5 - (float(y) + 0.5) / float(h) * PI
			var tono: float = 0.96 + 0.08 * cos(lat)
			img.set_pixel(x, y, Color(base.r * tono, base.g * tono, base.b * tono))
	# maria: manchas oscuras en lon/lat, dibujadas con _elipse_tinta en píxeles
	for i in range(rnd.randi_range(2, 4)):
		var lon := rnd.randf_range(-PI, PI)
		var lat := rnd.randf_range(-0.9, 0.9)
		_elipse_tinta(img,
			(lon + PI) / TAU * float(w), (PI * 0.5 - lat) / PI * float(h),
			rnd.randf_range(60.0, 130.0), rnd.randf_range(40.0, 90.0),
			oscuro, rnd.randf_range(0.18, 0.28))
	# tierras altas claras
	for i in range(rnd.randi_range(1, 3)):
		var lon := rnd.randf_range(-PI, PI)
		var lat := rnd.randf_range(-1.1, 1.1)
		_elipse_tinta(img,
			(lon + PI) / TAU * float(w), (PI * 0.5 - lat) / PI * float(h),
			rnd.randf_range(30.0, 70.0), rnd.randf_range(20.0, 50.0),
			PALETA["crema"], rnd.randf_range(0.12, 0.2))
	# cráteres: oscuro + borde claro desplazado
	var n := rnd.randi_range(9, 15)
	for i in range(n):
		var lon := rnd.randf_range(-PI, PI)
		var lat := rnd.randf_range(-1.3, 1.3)
		var cr := rnd.randf_range(12.0, 40.0)
		var cx: float = (lon + PI) / TAU * float(w)
		var cy: float = (PI * 0.5 - lat) / PI * float(h)
		_elipse_tinta(img, cx, cy, cr, cr * rnd.randf_range(0.7, 1.0), oscuro,
			rnd.randf_range(0.3, 0.55))
		_elipse_tinta(img, cx + cr * 0.35, cy - cr * 0.35, cr * 0.45,
			cr * 0.35, PALETA["blanco"], 0.14)
	return ImageTexture.create_from_image(img)

static func _img(w: int, h: int) -> Image:
	return Image.create(w, h, false, Image.FORMAT_RGBA8)

## Pone un píxel sólo si su alfa es mayor (acumulación sin perder base).
static func _poner(img: Image, x: int, y: int, c: Color, a: float) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var prev := img.get_pixel(x, y)
	if a >= prev.a:
		img.set_pixel(x, y, Color(c.r, c.g, c.b, a))

## Elipse que se MEZCLA sobre lo ya pintado (a diferencia de _elipse_suave,
## que solo escribe si gana en alfa): para cráteres y maria sobre la
## superficie lunar, que ya es opaca — con _poner nunca se verían.
static func _elipse_tinta(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color, op: float) -> void:
	var y0 := int(max(0.0, floor(cy - ry - 1)))
	var y1 := int(min(img.get_height() - 1, ceil(cy + ry + 1)))
	var x0 := int(max(0.0, floor(cx - rx - 1)))
	var x1 := int(min(img.get_width() - 1, ceil(cx + rx + 1)))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var dx: float = (x - cx) / max(0.5, rx)
			var dy: float = (y - cy) / max(0.5, ry)
			var d := sqrt(dx * dx + dy * dy)
			if d <= 1.0:
				var t: float = 1.0 - d
				img.set_pixel(x, y, img.get_pixel(x, y).lerp(c, op * t * t))

## Elipse rellena con caída radial.
static func _elipse_suave(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color, op: float) -> void:
	var y0 := int(max(0.0, floor(cy - ry - 1)))
	var y1 := int(min(img.get_height() - 1, ceil(cy + ry + 1)))
	var x0 := int(max(0.0, floor(cx - rx - 1)))
	var x1 := int(min(img.get_width() - 1, ceil(cx + rx + 1)))
	for y in range(y0, y1 + 1):
		for x in range(x0, x1 + 1):
			var dx: float = (x - cx) / max(0.5, rx)
			var dy: float = (y - cy) / max(0.5, ry)
			var d := sqrt(dx * dx + dy * dy)
			if d <= 1.0:
				var t: float = 1.0 - d
				_poner(img, x, y, c, op * t * t)

## Cohete clásico rework V5 (20-dic): perfil con punta cónica, hombro,
## cuerpo cilíndrico, aletas barridas naranjas con filo claro, tobera
## oscura con resplandor interior, ventanilla ovalada con aro cálido y
## brillo, líneas de panel y resplandor cálido difuso. El tamaño 36x64
## se mantiene: MITAD_NAVE=32 es la mitad física del sprite.
static func cohete(w := 36, h := 64) -> ImageTexture:
	var img := _img(w, h)
	img.fill(Color(0, 0, 0, 0))
	var cx := w / 2.0
	var crema := PALETA["crema"]
	var sombra := PALETA["sombra"]
	var calido := PALETA["calido"]
	var medio := PALETA["medio"]
	var lit := PALETA["lit"]
	var oscuro := Color(0.04, 0.03, 0.02)
	# resplandor cálido difuso tras el cuerpo
	_elipse_suave(img, cx, h * 0.45, w * 0.62, h * 0.55, calido, 0.16)
	# aletas barridas (detrás del cuerpo): cadena de elipses a lo largo de
	# una curva que sale del cuerpo en t=0.52 y acaba en la cola
	for lado in [-1.0, 1.0]:
		for s in 12:
			var t2 := float(s) / 11.0
			var px: float = cx + lado * (5.2 + 5.8 * t2 * t2)
			var py: float = lerpf(h * 0.52, h - 2.5, t2)
			var r: float = lerpf(2.9, 0.9, t2)
			# raíz clara -> punta oscura: la aleta se lee como pieza, no mancha
			_elipse_suave(img, px, py, r, r * 0.85,
				lit.lerp(calido, t2 * 0.4).lerp(oscuro, t2 * t2 * 0.35),
				1.0 - t2 * 0.35)
		# filo delantero claro de la aleta (el cuerpo lo tapará por dentro)
		for s in 12:
			var t2 := float(s) / 11.0
			_poner(img, int(cx + lado * (5.2 + 5.8 * t2 * t2)),
				int(lerpf(h * 0.52, h - 2.5, t2)), crema, 1.0)
	# cuerpo: perfil por filas (punta cónica -> cuerpo -> cola estrecha)
	var oy: float = h * 0.34
	for y in range(h):
		var t := float(y) / h
		var ancho: float = 0.0
		if t < 0.20:
			# punta cónica: elipse de radio 6.5 en t=0.20, cerrada en 0
			ancho = sqrt(max(0.0, 1.0 - pow((0.20 - t) / 0.20, 2.0))) * 6.5 + 0.8
		elif t < 0.78:
			ancho = 6.5
		else:
			ancho = 6.5 - (t - 0.78) / 0.22 * 3.1  # cola -> tobera
		if ancho < 0.5:
			continue
		for x in range(int(cx - ancho), int(cx + ancho + 1)):
			var edge: float = abs(x - cx) / max(0.5, ancho)
			var dxn: float = (x - cx) / max(0.5, ancho)
			# sombreado: luz desde el centro-izquierda, borde oscuro definido
			var c: Color = crema.lerp(sombra, smoothstep(0.35, 1.05, edge) * 0.7)
			if dxn > 0.62:
				c = c.lerp(sombra, (dxn - 0.62) * 0.55)  # costado derecho en sombra
			elif dxn > -0.55 and dxn < -0.12:
				c = c.lerp(crema, 0.28)  # franja de luz del fuselaje
			if edge > 0.88:
				c = c.lerp(oscuro, 0.45)  # borde del fuselaje
			# punta y cola más cálidas
			if t < 0.20:
				c = c.lerp(calido, 0.5 * (1.0 - t / 0.20))
			if t > 0.86:
				c = c.lerp(calido, (t - 0.86) / 0.14 * 0.55)
			# hombro de la proa y base de la cola: anillos oscuros definidos
			if y >= int(h * 0.19) and y <= int(h * 0.19) + 1:
				c = c.lerp(sombra, 0.55)
			if y >= int(h * 0.77) and y <= int(h * 0.77) + 1:
				c = c.lerp(sombra, 0.5)
			# líneas de panel tras la ventana y a media eslora
			if (y >= int(h * 0.52) and y <= int(h * 0.52) + 1) or \
					(y >= int(h * 0.68) and y <= int(h * 0.68) + 1):
				c = c.lerp(sombra, 0.45)
			# ventanilla ovalada: aro cálido + cristal oscuro con brillo
			var ex: float = (x - cx) / 3.4
			var ey: float = (y - oy) / 2.9
			var de: float = sqrt(ex * ex + ey * ey)
			if de < 1.18:
				c = c.lerp(calido, smoothstep(1.18, 0.95, de) * 0.85)
			if de < 0.95:
				c = c.lerp(oscuro, smoothstep(0.95, 0.45, de))
				if ex < -0.2 and ey < -0.2 and de < 0.72:
					c = crema  # brillo del cristal
			_poner(img, x, y, c, clamp(ancho - abs(x - cx) + 0.5, 0.0, 1.0))
	# tobera: escalón oscuro en la base
	for y in range(h - 5, h):
		var ancho_n := lerpf(3.4, 4.4, float(y - (h - 5)) / 4.0)
		for x in range(int(cx - ancho_n), int(cx + ancho_n) + 1):
			_poner(img, x, y, sombra, 0.95)
	# resplandor interior de la tobera (se mezcla sobre lo ya pintado)
	_elipse_tinta(img, cx, h - 1.5, 3.0, 1.8, Color(1.0, 0.6, 0.2), 0.85)
	# patas de aterrizaje (FASE 9): dos tirantes finos que se abren en V
	# hacia abajo con un pie pequeño. Para aterrizar hay que girar la nave
	# para que las patas queden abajo (inclinación <= ANG_CHOCAR); al chocar
	# la nave queda torcida sobre ellas.
	for lado in [-1.0, 1.0]:
		for s in 12:
			var t2 := float(s) / 11.0
			var px: float = cx + lado * lerpf(3.5, 8.5, t2)
			var py: float = lerpf(h * 0.86, h - 2.5, t2)
			_poner(img, int(px), int(py), lit, 0.95)
			_poner(img, int(px + lado), int(py), lit, 0.4)
		var fx0 := int(cx + lado * 7.5)
		var fx1 := int(cx + lado * 10.0)
		for fx in range(mini(fx0, fx1), maxi(fx0, fx1) + 1):
			_poner(img, fx, h - 2, lit, 0.9)
			_poner(img, fx, h - 1, medio, 0.7)
	return ImageTexture.create_from_image(img)

## Llama vertical V5: 3 capas (exterior naranja, dorada y nucleo
## blanco) con caida suave; en juego se escala, parpadea y se mezcla
## aditiva. 24x72: la base queda en la tobera con offset (0, 36).
static func llama(w := 24, h := 72) -> ImageTexture:
	var img := _img(w, h)
	img.fill(Color(0, 0, 0, 0))
	var cx := w / 2.0
	var blanco := PALETA["blanco"]
	var oro := Color(1.0, 0.72, 0.25)
	var rojo := Color(0.92, 0.28, 0.05)
	for y in range(h):
		var t := float(y) / h
		var ancho: float = pow(1.0 - t, 1.05) * (w / 2.0 - 0.5)
		if ancho < 0.4:
			continue
		var c: Color = blanco.lerp(oro, smoothstep(0.05, 0.55, t))
		c = c.lerp(rojo, smoothstep(0.55, 1.0, t) * 0.6)
		var alfa: float = pow(1.0 - t, 1.35)
		for x in range(int(cx - ancho), int(cx + ancho + 1)):
			var dx: float = abs(x - cx) / max(0.5, ancho)
			_poner(img, x, y, c, alfa * (1.0 - dx * dx * 0.75))
		# nucleo blanco-dorado, mas estrecho y de caida lenta
		var ancho_n: float = pow(1.0 - t, 0.9) * 3.4
		if ancho_n >= 0.5:
			var cn: Color = blanco.lerp(oro, smoothstep(0.0, 0.5, t) * 0.7)
			for x in range(int(cx - ancho_n), int(cx + ancho_n + 1)):
				var dnx: float = abs(x - cx) / max(0.5, ancho_n)
				var prev := img.get_pixel(x, y)
				img.set_pixel(x, y, prev.lerp(cn,
					pow(1.0 - t, 0.9) * (1.0 - dnx * dnx * 0.6) * 0.95))
	return ImageTexture.create_from_image(img)

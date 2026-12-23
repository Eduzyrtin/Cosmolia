extends SceneTree
## Los códigos QR de la foto: que se escriban bien, que se lean de vuelta y que
## aguanten lo que les pasa a las fotos por el camino.
## Uso: godot --headless --path . --script tests/test_qr.gd [-- CARPETA]
## Con CARPETA deja ahí los códigos en PNG, para probarlos con otro lector.

var _fallos := 0

func _check(cond: bool, nombre: String) -> void:
	print("OK   " if cond else "FALLO ", nombre)
	_fallos += 0 if cond else 1

func _foto(q: Dictionary, tam: Vector2i, m: float, donde: Vector2) -> Image:
	var img := Image.create(tam.x, tam.y, false, Image.FORMAT_RGB8)
	img.fill(Color("#2a1608"))
	for i in 400:  # estrellas
		img.fill_rect(Rect2i(randi() % tam.x, randi() % tam.y, 2, 2), Color("#ffe0aa"))
	var n: int = q["lado"]
	img.fill_rect(Rect2i(Vector2i(donde), Vector2i.ONE * int(m * (n + 8))), Color("#fff0d2"))
	for y in n:
		for x in n:
			if q["osc"][y * n + x] == 1:
				var a := (donde + Vector2(x + 4, y + 4) * m).round()
				var b := (donde + Vector2(x + 5, y + 5) * m).round()
				img.fill_rect(Rect2i(Vector2i(a), Vector2i(b - a)), Color("#1f1005"))
	return img

func _jpeg(img: Image, calidad: float) -> Image:
	var j := Image.new()
	j.load_jpg_from_buffer(img.save_jpg_to_buffer(calidad))
	return j

func _initialize() -> void:
	seed(3)
	var args := OS.get_cmdline_user_args()
	var letras := "ABCDEFGHIJKLMNOPQRSTUVWXYZ234567"
	var bien := true
	for largo: int in [1, 8, 25, 40, 90, 150, 260, 333, 480, 620, 900, 1500]:
		var t := "COSMOLIA32:"
		for i in largo:
			t += letras[randi() % 32]
		var q := Qr.escribir(t)
		var img := _foto(q, Vector2i(700, 700), 5.0, Vector2(31, 47)) if q["lado"] < 125 else null
		bien = bien and img != null and Qr.leer(img) == t
		if not args.is_empty():
			img.save_png("%s/qr_%d.png" % [args[0], largo])
			FileAccess.open("%s/qr_%d.txt" % [args[0], largo], FileAccess.WRITE).store_string(t)
	_check(bien, "lo escrito se lee igual, de 12 a 1511 letras")
	_check(Qr.escribir("minúsculas").is_empty() and Qr.escribir("A".repeat(3000)).is_empty(), "lo que no puede ir no se escribe")
	var t := "COSMOLIA32:"
	for i in 470:
		t += letras[randi() % 32]
	var q := Qr.escribir(t)
	var foto := _foto(q, Vector2i(2400, 1080), 5.0, Vector2(1960, 640))
	_check(Qr.leer(_jpeg(foto, 0.85)) == t, "en una foto apaisada guardada como JPEG")
	var chica := foto.duplicate() as Image
	chica.resize(1600, 720, Image.INTERPOLATE_BILINEAR)
	_check(Qr.leer(_jpeg(chica, 0.70)) == t, "encogida a 1600 y muy comprimida, como hacen los chats")
	var grande := foto.duplicate() as Image
	grande.resize(3240, 1458, Image.INTERPOLATE_CUBIC)
	_check(Qr.leer(_jpeg(grande, 0.8)) == t, "y agrandada en una captura")
	var rota := foto.duplicate() as Image
	rota.fill_rect(Rect2i(2100, 800, 26, 26), Color("#fff0d2"))
	_check(Qr.leer(rota) == t, "con una mancha encima se corrige sola")
	rota.fill_rect(Rect2i(2060, 760, 150, 150), Color("#fff0d2"))
	_check(Qr.leer(rota) == "", "con una mancha enorme, no se inventa nada")
	var nada := Image.create(1280, 720, false, Image.FORMAT_RGB8)
	_check(Qr.leer(nada) == "" and Qr.leer(null) == "", "sin código, nada")
	var antes := Time.get_ticks_msec()
	Qr.escribir(t)
	var hace := Time.get_ticks_msec() - antes
	antes = Time.get_ticks_msec()
	Qr.leer(_foto(q, Vector2i(3040, 1440), 5.0, Vector2(2500, 900)))
	print("escribir: %d ms, leer: %d ms" % [hace, Time.get_ticks_msec() - antes])
	print("FALLOS: %d" % _fallos)
	quit(mini(_fallos, 1))

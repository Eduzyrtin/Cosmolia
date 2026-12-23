class_name Album
extends RefCounted
## Una foto de la última llegada a cada mundo, que se guarda sola y se mira en
## el cuaderno. Van en user://album, en el aparato, y de ahí no salen si no lo
## pide quien juega.

const LADO := 640

static var carpeta := "user://album"   # las pruebas usan otra
static var _vistas := {}               # n -> textura ya leída

static func ruta(n: int) -> String:
	return "%s/%02d.jpg" % [carpeta, n]

static func hay(n: int) -> bool:
	return FileAccess.file_exists(ruta(n))

static func cuantas() -> int:
	return range(Nivel.LISTA.size()).filter(hay).size()

static func leer(n: int) -> Texture2D:
	if not _vistas.has(n):
		var img := Image.new()
		if not hay(n) or img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(ruta(n))) != OK:
			return null
		_vistas[n] = ImageTexture.create_from_image(img)
	return _vistas[n]

static func guardar(img: Image, n: int) -> bool:
	if img == null or img.is_empty():
		return false
	DirAccess.make_dir_recursive_absolute(carpeta)
	_vistas.erase(n)
	return img.save_jpg(ruta(n), 0.88) == OK

## Saca el mundo sin nada de lo que lleva encima: lo pinta otra vez, aparte, en
## un visor que comparte su lienzo, y recorta un cuadro alrededor de `centro`
## (píxeles de pantalla). La pantalla no parpadea.
static func retratar(nodo: Node, centro: Vector2) -> Image:
	if DisplayServer.get_name() == "headless":
		return null
	var v := nodo.get_viewport()
	var vp := v.get_visible_rect().size
	var otro := SubViewport.new()
	otro.world_2d = v.world_2d
	otro.size = Vector2i(vp)
	otro.disable_3d = true
	otro.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	nodo.add_child(otro)
	await nodo.get_tree().process_frame
	await RenderingServer.frame_post_draw
	if not is_instance_valid(otro):
		return null
	var img := otro.get_texture().get_image()
	otro.queue_free()
	if img == null or img.is_empty():
		return null
	var lado := minf(vp.x, vp.y) * 0.54
	var p := (centro - Vector2(lado * 0.5, lado * 0.60)).clamp(Vector2.ZERO, vp - Vector2.ONE * lado)
	img = img.get_region(Rect2i(Vector2i(p), Vector2i.ONE * int(lado)))
	img.convert(Image.FORMAT_RGB8)
	img.resize(LADO, LADO, Image.INTERPOLATE_LANCZOS)
	return img

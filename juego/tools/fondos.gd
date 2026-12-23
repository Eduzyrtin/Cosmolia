extends SceneTree
## Pinta las láminas del fondo de pantalla de Android (tools/fondo): cada mundo
## visto de pie, con el suelo siempre a la misma altura y sin la nave, que la
## mueve el propio fondo. Necesita ventana (o pantalla virtual) grande:
##   godot --path . --resolution 1080x4700 --script tools/fondos.gd
## Después hay que ejecutar tools/fondo/hacer.sh.

const CARPETA := "res://tools/fondo/laminas"
const TAM := Vector2i(1080, 2340)
const SUELO := 0.70          # por encima de los iconos de abajo; Fondo.java lo sabe también
const ALTO := 40.0

func _initialize() -> void:
	Ajustes.fichero = "user://ajustes_prueba_fondos.cfg"
	Records.fichero = "user://records_prueba_fondos.cfg"
	Fluidez.fija = 0
	_todo()

func _todo() -> void:
	await process_frame
	Ajustes.abierto = true
	Momento.fijo = {"hora": 23.0, "estacion": Momento.VERANO, "fecha": 0}
	DirAccess.make_dir_recursive_absolute(CARPETA)
	for i in Naves.LISTA.size():
		var img: Image = (Naves.LISTA[i]["tex"] as Texture2D).get_image()
		if img.is_compressed():
			img.decompress()
		img.clear_mipmaps()
		img.save_png("%s/nave_%d.png" % [CARPETA, i])
	for i in Nivel.LISTA.size():
		Nivel.n = i
		Nivel.elegido = Encargo.LIBRE
		Nivel.nueva_partida(1234 + i)
		Nivel.obstaculos.clear()
		Nivel.hallazgo = null
		Nivel.astros.resize(2)
		var m := Mundo.new()
		root.add_child(m)
		m.trayectoria.visible = false
		m.trayectoria.marca.visible = false
		var meta := Nivel.destino()
		var a := meta.zonas[0].x + 0.16
		var u := Vector2.from_angle(a)
		var p := meta.centro(0.0) + u * (meta.radio + ALTO)
		for k in 40:
			for x in m.find_children("*", "Fugaces", true, false):
				x.visible = false
			m.actualizar(p, Vector2.ZERO, a + PI / 2.0, 0.0)
			await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var vp := root.get_visible_rect().size
		var suelo := m.a_pixeles(meta.centro(0.0) + u * meta.radio) * (float(img.get_height()) / vp.y)
		var y := roundi(suelo.y - TAM.y * SUELO)
		print("%s: el suelo a %d de %d, se corta desde %d" % [Nivel.nombre(), suelo.y, img.get_height(), y])
		img = img.get_region(Rect2i(roundi(suelo.x) - TAM.x / 2, clampi(y, 0, img.get_height() - TAM.y), TAM.x, TAM.y))
		img.convert(Image.FORMAT_RGB8)
		img.save_jpg("%s/mundo_%d.jpg" % [CARPETA, i], 0.92)
		m.queue_free()
		await process_frame
	quit()

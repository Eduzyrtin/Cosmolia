class_name Foto
extends RefCounted
## Guarda una imagen donde se espera encontrarla en cada sistema: en Android, en
## la galería y con el menú de compartir; en la web, se descarga; en un
## ordenador, en Imágenes/Cosmolia, y se abre la carpeta. Nada sale del aparato
## si no lo manda quien juega.

static var carpeta := ""   # las pruebas usan otra, y no abren nada

static func comparte() -> bool:
	return OS.has_feature("android")

## Devuelve qué ha pasado, para enseñarlo; `bien` dice si se ha guardado.
static func guardar(img: Image, titulo: String) -> Dictionary:
	var nombre := "cosmolia-%s.png" % Time.get_datetime_string_from_system().replace(":", "").replace("T", "-")
	var ok := false
	var texto := ""
	if OS.has_feature("web"):
		JavaScriptBridge.download_buffer(img.save_png_to_buffer(), nombre, "image/png")
		ok = true
		texto = Idioma.t("Imagen descargada")
	elif OS.has_feature("android"):
		ok = _android(img, nombre, titulo)
		texto = Idioma.t("Guardada en la galería")
	else:
		var donde := carpeta
		if donde == "":
			donde = OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
			donde = "user://fotos" if donde == "" else donde.path_join("Cosmolia")
		DirAccess.make_dir_recursive_absolute(donde)
		var ruta := ProjectSettings.globalize_path(donde.path_join(nombre))
		ok = img.save_png(ruta) == OK
		texto = Idioma.t("Guardada en %s") % ruta.get_base_dir()
		if ok and carpeta == "":
			OS.shell_show_in_file_manager(ruta)
	return {"bien": ok, "texto": texto if ok else Idioma.t("No se ha podido guardar")}

## Una imagen de fuera, o nada si no se entiende.
static func abrir(ruta: String) -> Image:
	var b := FileAccess.get_file_as_bytes(ruta)
	if b.size() < 100 or b.size() > 40000000:
		return null
	var img := Image.new()
	var mal := ERR_FILE_UNRECOGNIZED
	if b[0] == 0x89 and b[1] == 0x50:
		mal = img.load_png_from_buffer(b)
	elif b[0] == 0xff and b[1] == 0xd8:
		mal = img.load_jpg_from_buffer(b)
	elif b.slice(8, 12).get_string_from_ascii() == "WEBP":
		mal = img.load_webp_from_buffer(b)
	return img if mal == OK else null

## Con las clases del sistema: la mete en la galería y abre «compartir».
static func _android(img: Image, nombre: String, titulo: String) -> bool:
	var ruta := "user://" + nombre
	if img.save_png(ruta) != OK or not Engine.has_singleton("AndroidRuntime"):
		return false
	var actividad: Variant = Engine.get_singleton("AndroidRuntime").getActivity()
	var galeria: Variant = JavaClassWrapper.wrap("android.provider.MediaStore$Images$Media")
	var sitio: Variant = galeria.insertImage(actividad.getContentResolver(), ProjectSettings.globalize_path(ruta), nombre.get_basename(), titulo)  # la galería la pasa a JPEG
	DirAccess.remove_absolute(ruta)
	if sitio == null or str(sitio) == "":
		return false
	var intent: Variant = JavaClassWrapper.wrap("android.content.Intent")
	var manda: Variant = intent.Intent("android.intent.action.SEND")
	manda.setType("image/jpeg")
	manda.putExtra("android.intent.extra.STREAM", JavaClassWrapper.wrap("android.net.Uri").parse(str(sitio)))
	manda.putExtra("android.intent.extra.TEXT", titulo)
	manda.addFlags(1)  # quien la reciba la puede leer
	actividad.startActivity(intent.createChooser(manda, "Cosmolia"))
	return true

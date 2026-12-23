class_name Fondo
extends RefCounted
## El fondo de pantalla animado de Android. Lo dibuja tools/fondo, aparte del
## juego y sin su motor, para no gastar batería; aquí solo se le deja escrito qué
## mundos se han pisado y con qué nave, y se abre la pantalla de Android para
## ponerlo.

const FICHERO := "user://fondo.txt"   # Fondo.java lee este mismo
const SERVICIO := "com.sanabria.cosmolia.fondo.Fondo"

static func hay() -> bool:
	return OS.has_feature("android") and Engine.has_singleton("AndroidRuntime")

static func texto() -> String:
	var l := PackedStringArray()
	for i in Nivel.LISTA.size():
		if Records.estrellas(Nivel.LISTA[i]["nombre"]) > 0:
			l.append(str(i))
	return "nave=%d\nmundos=%s\n" % [Ajustes.nave, ",".join(l) if not l.is_empty() else "0"]

## Al volver al menú, por si hay un mundo nuevo o se ha cambiado de nave.
static func apuntar(donde := FICHERO) -> void:
	if FileAccess.get_file_as_string(donde) == texto() if FileAccess.file_exists(donde) else false:
		return
	var c := FileAccess.open(donde, FileAccess.WRITE)
	if c != null:
		c.store_string(texto())

## La pantalla de Android que lo enseña y pregunta si se pone.
static func elegir() -> void:
	apuntar()
	var actividad: Variant = Engine.get_singleton("AndroidRuntime").getActivity()
	var sitio: Variant = JavaClassWrapper.wrap("android.content.ComponentName").ComponentName(actividad.getPackageName(), SERVICIO)
	var intent: Variant = JavaClassWrapper.wrap("android.content.Intent").Intent("android.service.wallpaper.CHANGE_LIVE_WALLPAPER")
	intent.putExtra("android.service.wallpaper.extra.LIVE_WALLPAPER_COMPONENT", sitio)
	actividad.startActivity(intent)

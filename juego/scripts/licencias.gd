class_name Licencias
extends RefCounted
## Las licencias del juego y de lo que lleva dentro. La suya y las de las letras
## están en assets/licencias; las del motor las da el propio Godot, así que van
## siempre con la versión con la que se exporta.

const CODIGO := "github.com/Eduzyrtin/Cosmolia"
const LISTA: Array[String] = ["COSMOLIA", "GODOT ENGINE", "GODOT ENGINE: THIRD PARTY", "JETBRAINS MONO", "DEJAVU SANS"]

static func texto(cual: int) -> String:
	match cual:
		0: return "Copyright (C) 2026 Eduardo Sanabria Gago\n\nSource code: https://%s\n\n%s" % [CODIGO, _fichero("COSMOLIA")]
		1: return Engine.get_license_text()
		2: return _componentes()
		3: return _fichero("JETBRAINS_MONO")
	return _fichero("DEJAVU_SANS")

static func _fichero(nombre: String) -> String:
	return FileAccess.get_file_as_string("res://assets/licencias/%s.txt" % nombre)

## Quién hizo cada pieza y con qué licencia; detrás, las licencias enteras.
static func _componentes() -> String:
	var t := PackedStringArray()
	for pieza: Dictionary in Engine.get_copyright_info():
		t.append(pieza["name"])
		for parte: Dictionary in pieza["parts"]:
			for quien: String in parte["copyright"]:
				t.append("© " + quien)
			t.append("License: %s\n" % parte["license"])
	# lo que Gradle mete además en el APK
	t.append("AndroidX, Kotlin Standard Library (Android)")
	t.append("© The Android Open Source Project\n© JetBrains s.r.o. and Kotlin Programming Language contributors")
	t.append("License: Apache-2.0\n")
	var todas := Engine.get_license_info()
	for nombre: String in todas:
		t.append("%s\n\n%s\n" % [nombre, todas[nombre]])
	return "\n".join(t)

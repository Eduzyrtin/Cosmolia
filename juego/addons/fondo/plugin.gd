@tool
extends EditorPlugin
## Mete en el APK el fondo de pantalla animado, que hace tools/fondo/hacer.sh.
## Sin él, se exporta igual, pero sin fondo.

var _exporta: Exporta

func _enter_tree() -> void:
	_exporta = Exporta.new()
	add_export_plugin(_exporta)

func _exit_tree() -> void:
	remove_export_plugin(_exporta)

class Exporta extends EditorExportPlugin:
	const FICHERO := "res://addons/fondo/fondo.aar"

	func _get_name() -> String:
		return "FondoCosmolia"

	func _supports_platform(p: EditorExportPlatform) -> bool:
		return p is EditorExportPlatformAndroid

	func _get_android_libraries(_p: EditorExportPlatform, _depura: bool) -> PackedStringArray:
		if not FileAccess.file_exists(FICHERO):
			push_error("Falta fondo.aar: hay que ejecutar tools/fondo/hacer.sh")
			return []
		return [FICHERO]

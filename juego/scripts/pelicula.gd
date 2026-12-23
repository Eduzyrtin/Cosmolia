class_name Pelicula
extends RefCounted
## Acabado fílmico: viñeta y grano cálido, dos rectángulos con shader a
## pantalla completa. Van entre el mundo (capa 0) y el HUD (capa 2): por
## encima del HUD apagaban los datos de las esquinas.

const CAPA := 1

## Con una gama clara la viñeta aclara las esquinas en vez de oscurecerlas.
static func repintar(capa: CanvasLayer) -> void:
	var m := (capa.get_child(0) as ColorRect).material as ShaderMaterial
	var c := UiEstilo.SOMBRA
	m.set_shader_parameter("color", Vector3(c.r, c.g, c.b) if UiEstilo.de_dia else Vector3.ZERO)

static func capa() -> CanvasLayer:
	var c := CanvasLayer.new()
	c.layer = CAPA
	for nombre: String in ["vineta", "grano"]:
		var r := ColorRect.new()
		r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sm := ShaderMaterial.new()
		sm.shader = load("res://shaders/%s.gdshader" % nombre)
		r.material = sm
		c.add_child(r)
	repintar(c)
	c.add_child(Vigia.new())
	return c

## Quita la viñeta o el grano si el aparato va justo (Fluidez).
class Vigia extends Node:
	var _van := -1
	func _process(_dt: float) -> void:
		if _van == Fluidez.cambios:
			return
		_van = Fluidez.cambios
		(get_parent().get_child(0) as CanvasItem).visible = Fluidez.vineta()
		(get_parent().get_child(1) as CanvasItem).visible = Fluidez.grano()

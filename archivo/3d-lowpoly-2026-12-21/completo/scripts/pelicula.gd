class_name Pelicula
extends RefCounted
## V6 acabado fílmico: viñeta + grano cálido como dos ColorRect shader
## a pantalla completa en un CanvasLayer por encima de todo (HUD,
## botones y overlay de fin). Coste mínimo: dos rectángulos, sin
## postprocesado de la escena ni texturas. Los rectángulos ignoran el
## ratón/táctil para no tapar botones.

static func capa() -> CanvasLayer:
	var capa := CanvasLayer.new()
	capa.layer = 6  # por encima del overlay de fin (5) y del HUD (2)
	capa.follow_viewport_enabled = false
	var vineta := ColorRect.new()
	vineta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vineta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vineta.color = Color.WHITE
	var sm_v := ShaderMaterial.new()
	sm_v.shader = load("res://shaders/vineta.gdshader")
	vineta.material = sm_v
	capa.add_child(vineta)
	var grano := ColorRect.new()
	grano.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	grano.color = Color.WHITE
	var sm_g := ShaderMaterial.new()
	sm_g.shader = load("res://shaders/grano.gdshader")
	grano.material = sm_g
	capa.add_child(grano)
	return capa

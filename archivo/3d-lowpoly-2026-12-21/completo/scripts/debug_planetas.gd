extends Node3D
## DEBUG temporal: Tierra + Luna con los shaders nuevos, de cerca.
## Borrar al acabar.

func _ready() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.008, 0.006)
	add_child(WorldEnvironment.new())
	(get_child(get_child_count() - 1) as WorldEnvironment).environment = env
	var luz := DirectionalLight3D.new()
	luz.light_color = Color(1.0, 0.88, 0.7)
	luz.light_energy = 1.35
	luz.shadow_enabled = false
	add_child(luz)
	luz.look_at(Vector3(-0.55, -0.75, -0.45), Vector3.UP)
	# Tierra con los mismos parámetros que fondo_3d.gd
	var tierra := MeshInstance3D.new()
	var esfera := SphereMesh.new()
	esfera.radius = 3840.0
	esfera.height = 7680.0
	esfera.radial_segments = 48
	esfera.rings = 24
	tierra.mesh = esfera
	var sm := ShaderMaterial.new()
	sm.shader = load("res://shaders/tierra_3d.gdshader")
	sm.set_shader_parameter("c_mar", Texturas.PALETA["sombra"].lerp(Texturas.PALETA["medio"], 0.45))
	sm.set_shader_parameter("c_arena", Texturas.PALETA["crema"])
	sm.set_shader_parameter("c_tierra", Texturas.PALETA["calido"])
	sm.set_shader_parameter("c_veg", Texturas.PALETA["lit"])
	sm.set_shader_parameter("c_polar", Texturas.PALETA["blanco"])
	tierra.material_override = sm
	add_child(tierra)
	# Luna a la vista, a la derecha y algo por encima del cap
	var luna := MeshInstance3D.new()
	var es_luna := SphereMesh.new()
	es_luna.radius = 512.0
	es_luna.height = 1024.0
	es_luna.radial_segments = 32
	es_luna.rings = 16
	luna.mesh = es_luna
	luna.position = Vector3(500.0, 4300.0, 0.0)
	var ml := ShaderMaterial.new()
	ml.shader = load("res://shaders/luna_3d.gdshader")
	ml.set_shader_parameter("c_alta", Texturas.PALETA["calido"])
	ml.set_shader_parameter("c_crema", Texturas.PALETA["crema"])
	ml.set_shader_parameter("c_maria", Texturas.PALETA["medio"].lerp(Texturas.PALETA["sombra"], 0.5))
	ml.set_shader_parameter("c_crater", Texturas.PALETA["sombra"])
	ml.set_shader_parameter("offset", Vector3(31.0, 57.0, 83.0))
	luna.material_override = ml
	add_child(luna)
	var cam := Camera3D.new()
	cam.position = Vector3(0.0, 4100.0, 870.0)
	cam.fov = 50.0
	cam.near = 0.5
	cam.far = 50000.0
	add_child(cam)
	cam.look_at(Vector3(100.0, 4050.0, 0.0), Vector3.UP)
	cam.make_current()

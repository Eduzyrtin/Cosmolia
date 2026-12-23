class_name Cohete
extends Node3D
## Cohete 3D (Ruta B): nodo visual + física. La física sigue siendo
## la 2D de FisicaCohete (Vector2); aquí solo se presenta en 3D:
## posición = (pos.x, -pos.y, 0), rotation.z = -angulo (el morro
## local +Y apunta en pantalla hacia el «arriba»). Eslora 64
## unidades: MITAD_NAVE = 32 sigue siendo la mitad física.
## El mundo gira en torno a la nave (_mundo en mision.gd), así que
## la nave queda neta derecha y centrada en pantalla.

var fisica := FisicaCohete.new()

var _llama: MeshInstance3D
var _llama_inv: MeshInstance3D
var _llama_mat: ShaderMaterial
var _llama_inv_mat: ShaderMaterial
var _resplandor: MeshInstance3D
var _resplandor_inv: MeshInstance3D
var _resplandor_mat: StandardMaterial3D
var _resplandor_inv_mat: StandardMaterial3D
var _humo: GPUParticles3D
var _polvo: GPUParticles3D

func _ready() -> void:
	_construir_cuerpo()
	_construir_llama()
	_construir_resplandores()
	_construir_particulas()

func _material(albedo: Color, rugosidad := 0.6, metalico := 0.15) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = albedo
	m.roughness = rugosidad
	m.metallic = metalico
	return m

func _mi(mesh: Mesh, mat: Material, pos: Vector3, rot_z := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation.z = rot_z
	add_child(mi)
	return mi

func _cilindro(r_arriba: float, r_abajo: float, alto: float, seg := 24) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = r_arriba
	c.bottom_radius = r_abajo
	c.height = alto
	c.radial_segments = seg
	return c

## Cilindro entre dos puntos (eje local Y sobre la dirección).
func _cilindro_entre(a: Vector3, b: Vector3, r: float, mat: Material) -> MeshInstance3D:
	var d := b - a
	var mi := _mi(_cilindro(r, r, d.length()), mat, (a + b) * 0.5,
		-atan2(d.x, d.y))
	return mi

## Prisma de polígono 2D extruido en Z (para las aletas).
func _malla_prisma(pts2d: PackedVector2Array, mitad_z: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := pts2d.size()
	# caras frontales (z = +mitad) y traseras (z = -mitad)
	for i in n:
		var a := pts2d[i]
		var b := pts2d[(i + 1) % n]
		st.add_vertex(Vector3(a.x, a.y, mitad_z))
		st.add_vertex(Vector3(b.x, b.y, mitad_z))
		st.add_vertex(Vector3(a.x, a.y, -mitad_z))
		st.add_vertex(Vector3(b.x, b.y, -mitad_z))
		st.add_vertex(Vector3(b.x, b.y, mitad_z))
		st.add_vertex(Vector3(a.x, a.y, -mitad_z))
	# laterales
	for i in n:
		var a := pts2d[i]
		var b := pts2d[(i + 1) % n]
		st.add_vertex(Vector3(a.x, a.y, -mitad_z))
		st.add_vertex(Vector3(b.x, b.y, -mitad_z))
		st.add_vertex(Vector3(b.x, b.y, mitad_z))
		st.add_vertex(Vector3(a.x, a.y, -mitad_z))
		st.add_vertex(Vector3(b.x, b.y, mitad_z))
		st.add_vertex(Vector3(a.x, a.y, mitad_z))
	st.generate_normals()
	return st.commit()

func _construir_cuerpo() -> void:
	var crema := _material(Texturas.PALETA["crema"], 0.5, 0.15)
	var calido := _material(Texturas.PALETA["calido"], 0.55, 0.2)
	var sombra := _material(Texturas.PALETA["sombra"], 0.7, 0.1)
	var oscuro := _material(Color(0.04, 0.03, 0.02), 0.8, 0.05)
	var lit := _material(Texturas.PALETA["lit"], 0.5, 0.3)
	# fuselaje: cilindro de diámetro 13 (como el sprite de 36 px de
	# ancho visual) y morro cónico
	_mi(_cilindro(6.5, 6.5, 40.0), crema, Vector3(0, 0, 0))
	_mi(_cilindro(0.8, 6.5, 16.0), calido, Vector3(0, 26, 0))  # morro
	_mi(_cilindro(6.5, 3.4, 12.0), crema, Vector3(0, -26, 0))  # cola
	# anillos oscuros de hombro y base de cola
	_mi(_cilindro(6.6, 6.6, 2.0), sombra, Vector3(0, 12, 0))
	_mi(_cilindro(5.2, 5.2, 2.0), sombra, Vector3(0, -14, 0))
	# ventanilla: esfera aplanada en el frente (z+), cristal oscuro
	var vent := _mi(SphereMesh.new(), oscuro, Vector3(0, 10, 5.6))
	vent.mesh.radius = 3.2
	vent.mesh.height = 6.4
	vent.mesh.radial_segments = 16
	vent.mesh.rings = 8
	vent.scale = Vector3(1.0, 1.2, 0.45)
	# tobera oscura + resplandor interior emisivo
	_mi(_cilindro(4.4, 3.4, 6.0), sombra, Vector3(0, -34, 0))
	var emision := StandardMaterial3D.new()
	emision.albedo_color = Color(1.0, 0.6, 0.2)
	emision.emission_enabled = true
	emision.emission = Color(1.0, 0.55, 0.15)
	emision.emission_energy_multiplier = 2.0
	_mi(_cilindro(3.0, 3.0, 1.0, 16), emision, Vector3(0, -37, 0))
	# aletas barridas (izquierda y derecha, espejo en x)
	for lado in [-1.0, 1.0]:
		var pts := PackedVector2Array([
			Vector2(lado * 5.5, 8.0), Vector2(lado * 5.5, -28.0),
			Vector2(lado * 11.0, -30.0), Vector2(lado * 10.5, -18.0)])
		_mi(_malla_prisma(pts, 0.6), calido, Vector3.ZERO)
	# patas de aterrizaje: tirantes en V + pies (como en el sprite)
	for lado in [-1.0, 1.0]:
		_cilindro_entre(Vector3(lado * 3.5, -22, 0), Vector3(lado * 8.5, -31, 0), 0.7, lit)
		var pie := _mi(BoxMesh.new(), lit, Vector3(lado * 8.5, -31.5, 0))
		pie.mesh.size = Vector3(4.0, 1.2, 4.0)

func _construir_llama() -> void:
	var cone := _cilindro(4.0, 0.3, 72.0, 12)
	_llama_mat = ShaderMaterial.new()
	_llama_mat.shader = load("res://shaders/llama_3d.gdshader")
	_llama = _mi(cone, _llama_mat, Vector3(0, -73, 0))
	_llama.visible = false
	_llama_inv_mat = ShaderMaterial.new()
	_llama_inv_mat.shader = load("res://shaders/llama_3d.gdshader")
	_llama_inv = _mi(cone, _llama_inv_mat, Vector3(0, 70, 0), PI)
	_llama_inv.visible = false

func _construir_resplandores() -> void:
	var q := QuadMesh.new()
	q.size = Vector2.ONE * 70.0
	_resplandor_mat = StandardMaterial3D.new()
	_resplandor_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_resplandor_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_resplandor_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_resplandor_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_resplandor_mat.albedo_texture = Texturas.chispa_tex()
	_resplandor_mat.albedo_color = Color(1.0, 0.62, 0.22, 0.0)
	_resplandor = _mi(q, _resplandor_mat, Vector3(0, -37, 0))
	_resplandor_inv_mat = _resplandor_mat.duplicate() as StandardMaterial3D
	_resplandor_inv = _mi(q, _resplandor_inv_mat, Vector3(0, 34, 0))

func _rampa_dorada() -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([
		Color(1.0, 0.88, 0.55, 0.85),
		Color(1.0, 0.68, 0.28, 0.45),
		Color(1.0, 0.45, 0.12, 0.0)])
	return g

func _curva_crecer(p_ini: float, p_fin: float) -> CurveTexture:
	var c := Curve.new()
	c.add_point(Vector2(0.0, p_ini))
	c.add_point(Vector2(1.0, p_fin))
	var ct := CurveTexture.new()
	ct.curve = c
	return ct

func _material_particulas() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.albedo_texture = Texturas.chispa_tex()
	return m

func _construir_particulas() -> void:
	var draw := QuadMesh.new()
	draw.size = Vector2.ONE
	draw.material = _material_particulas()
	# humo de la tobera: partículas rápidas que se quedan en el mundo
	_humo = GPUParticles3D.new()
	_humo.amount = 90
	_humo.lifetime = 1.1
	_humo.local_coords = false
	_humo.draw_pass_1 = draw
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(4, 2, 4)
	pm.direction = Vector3(0, -1, 0)
	pm.spread = 22.0
	pm.initial_velocity_min = 90.0
	pm.initial_velocity_max = 230.0
	pm.gravity = Vector3(0, -10, 0)
	pm.damping_min = 20.0
	pm.damping_max = 50.0
	pm.scale_min = 0.18
	pm.scale_max = 0.45
	pm.scale_curve = _curva_crecer(0.7, 1.5)
	pm.color_ramp = GradientTexture2D.new()
	pm.color_ramp.gradient = _rampa_dorada()
	_humo.process_material = pm
	_humo.position = Vector3(0, -34, 0)
	_humo.emitting = false
	add_child(_humo)
	# estela dorada de polvo: reguero de la trayectoria
	_polvo = GPUParticles3D.new()
	_polvo.amount = 420
	_polvo.lifetime = 3.4
	_polvo.local_coords = false
	_polvo.draw_pass_1 = draw
	var pm2 := ParticleProcessMaterial.new()
	pm2.lifetime_randomness = 0.35
	pm2.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm2.emission_box_extents = Vector3(3, 2, 3)
	pm2.direction = Vector3(0, -1, 0)
	pm2.spread = 28.0
	pm2.initial_velocity_min = 18.0
	pm2.initial_velocity_max = 80.0
	pm2.gravity = Vector3.ZERO
	pm2.damping_min = 1.0
	pm2.damping_max = 2.2
	pm2.scale_min = 0.18
	pm2.scale_max = 0.85
	pm2.hue_variation_min = -0.02
	pm2.hue_variation_max = 0.03
	pm2.color = Color(1.0, 0.8, 0.45, 1.0)
	pm2.color_ramp = GradientTexture2D.new()
	pm2.color_ramp.gradient = _rampa_dorada()
	pm2.scale_curve = _curva_crecer(0.65, 1.25)
	_polvo.process_material = pm2
	_polvo.position = Vector3(0, -32, 0)
	_polvo.emitting = false
	add_child(_polvo)

func _physics_process(_dt: float) -> void:
	var giro := 0.0
	if Entrada.izq:
		giro -= 1.0
	if Entrada.der:
		giro += 1.0
	fisica.paso(get_physics_process_delta_time(), Entrada.empuje, giro, Entrada.abajo)
	# el punto de física es el CENTRO de la nave en el plano XY
	# (y_up = -y_física); la rotación cancela la del mundo _mundo.
	position = Vector3(fisica.pos.x, -fisica.pos.y, 0.0)
	rotation.z = -fisica.angulo
	var nivel := 1.0 if (Entrada.empuje and fisica.quemando) else 0.0
	var nivel_inv := 1.0 if (Entrada.abajo and fisica.quemando) else 0.0
	var t := Time.get_ticks_msec() * 0.001
	var parp: float = 1.0 + 0.10 * sin(t * 21.7) + 0.06 * sin(t * 34.3 + 2.1)
	_llama.visible = nivel > 0.0
	_llama_inv.visible = nivel_inv > 0.0
	_llama_mat.set_shader_parameter("flicker", parp)
	_llama_mat.set_shader_parameter("nivel", nivel)
	_llama_inv_mat.set_shader_parameter("flicker", parp)
	_llama_inv_mat.set_shader_parameter("nivel", nivel_inv)
	_llama.scale = Vector3(1.05 + 0.08 * parp, (0.55 + 0.65 * nivel) * parp, 1.05 + 0.08 * parp)
	_llama_inv.scale = Vector3(1.05 + 0.08 * parp, (0.55 + 0.65 * nivel_inv) * parp, 1.05 + 0.08 * parp)
	_resplandor_mat.albedo_color.a = 0.5 * parp * nivel
	_resplandor_inv_mat.albedo_color.a = 0.5 * parp * nivel_inv
	_humo.emitting = nivel > 0.0
	_polvo.emitting = nivel > 0.0

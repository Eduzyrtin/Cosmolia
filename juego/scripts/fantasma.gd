class_name Fantasma
extends RefCounted
## Un vuelo grabado: dónde estaba la nave en cada momento del reloj del vuelo.
## Se guarda el mejor de cada destino, con la semilla del sorteo: para volar a
## su lado hace falta que todo esté en el mismo sitio.

const CADA := 0.1     # segundos entre muestras
const CAMPOS := 4     # x, y, ángulo, motor (1, 0 o -1)
const TOPE := 9000    # muestras: quince minutos

static var carpeta := "user://fantasmas"  # las pruebas usan otra

var semilla := 0
var nave := 0
var datos := PackedFloat32Array()

var _ant := PackedFloat32Array()
var _t_ant := 0.0

func duracion() -> float:
	return maxf(datos.size() / CAMPOS - 1, 0) * CADA

## Apunta el momento actual del vuelo.
func apuntar(f: FisicaCohete) -> void:
	var ahora := PackedFloat32Array([f.pos.x, f.pos.y, f.angulo,
		0.0 if not f.quemando else (1.0 if f.adelante else -1.0)])
	if datos.is_empty():
		datos.append_array(ahora)
		_ant = ahora
	while (datos.size() / CAMPOS) * CADA <= f.t and datos.size() < TOPE * CAMPOS:
		var k := inverse_lerp(_t_ant, f.t, (datos.size() / CAMPOS) * CADA) if f.t > _t_ant else 1.0
		for i in 3:
			datos.append(lerpf(_ant[i], ahora[i], clampf(k, 0.0, 1.0)))
		datos.append(ahora[3])
	_ant = ahora
	_t_ant = f.t

## (x, y, ángulo, motor) en un momento del vuelo; al acabar, donde se quedó.
func en(t: float) -> Vector4:
	var n := datos.size() / CAMPOS
	var p := clampf(t / CADA, 0.0, n - 1.0)
	var i := mini(int(p), n - 2)
	var a := i * CAMPOS
	var b := a + CAMPOS
	var k := p - i
	var v := Vector4(lerpf(datos[a], datos[b], k), lerpf(datos[a + 1], datos[b + 1], k),
		lerp_angle(datos[a + 2], datos[b + 2], k), datos[a + 3])
	if t > duracion():
		# sigue posada, aunque el astro se mueva
		var astro := FisicaCohete.astro_en(Vector2(v.x, v.y), duracion())
		var q := Vector2(v.x, v.y) + astro.centro(t) - astro.centro(duracion())
		v = Vector4(q.x, q.y, v.z, 0.0)
	return v

static func _fichero(clave: String) -> String:
	return "%s/%s.dat" % [carpeta, clave.validate_filename().replace(" ", "_")]

## Del reto del día solo se guarda el último: los de otros días ya no sirven.
func guardar(clave: String) -> void:
	DirAccess.make_dir_recursive_absolute(carpeta)
	if clave.begins_with("RETO"):
		for viejo in DirAccess.get_files_at(carpeta):
			if viejo.begins_with("RETO"):
				DirAccess.remove_absolute("%s/%s" % [carpeta, viejo])
	var c := FileAccess.open(_fichero(clave), FileAccess.WRITE)
	if c != null:
		c.store_var({"version": Nivel.VERSION, "semilla": semilla, "nave": nave, "datos": datos})

## El vuelo guardado, o nada si no hay o es de otra versión de los destinos.
static func cargar(clave: String) -> Fantasma:
	if not FileAccess.file_exists(_fichero(clave)):
		return null
	var c := FileAccess.open(_fichero(clave), FileAccess.READ)
	var v: Variant = c.get_var() if c != null else null
	if not v is Dictionary or v.get("version", 0) != Nivel.VERSION \
			or not v.get("datos") is PackedFloat32Array or v["datos"].size() < CAMPOS * 2:
		return null
	var f := Fantasma.new()
	f.semilla = v["semilla"]
	f.nave = clampi(v["nave"], 0, Naves.LISTA.size() - 1)
	f.datos = v["datos"]
	return f

static func hay(clave: String) -> bool:
	return cargar(clave) != null

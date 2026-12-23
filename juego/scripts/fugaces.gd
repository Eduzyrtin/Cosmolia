class_name Fugaces
extends Node2D
## Estrellas fugaces cada pocos segundos y, de vez en cuando, una lluvia de
## ellas o un cometa que cruza despacio. Coordenadas del cielo lejano.

var _rnd := RandomNumberGenerator.new()
var _vivas: Array[Dictionary] = []   # {p, v, t, dura, cola, ancho}
var _falta := 2.5
var _cometa := 14.0
var _lluvia := false                 # las Perseidas: muchas más, y todas del mismo sitio
var _radiante := Vector2(-260, -620)

func _ready() -> void:
	_rnd.randomize()
	_lluvia = Fiesta.clave() == "perseidas"

func _process(dt: float) -> void:
	_falta -= dt
	_cometa -= dt
	if _falta <= 0.0 and _lluvia:
		_falta = _rnd.randf_range(0.25, 1.3)
		var sale := _radiante - (get_parent() as Node2D).position + Vector2.from_angle(_rnd.randf_range(0.0, PI)) * _rnd.randf_range(90, 760)
		var hacia := (sale - _radiante + (get_parent() as Node2D).position).normalized() * _rnd.randf_range(520, 900)
		_vivas.append({"p": sale, "v": hacia, "t": 0.0, "dura": _rnd.randf_range(0.4, 0.9), "cola": _rnd.randf_range(90, 220), "ancho": _rnd.randf_range(0.8, 2.0)})
	elif _falta <= 0.0:
		_falta = _rnd.randf_range(2.0, 7.0)
		var v := Vector2.from_angle(_rnd.randf_range(0.25, 0.9)) * _rnd.randf_range(620, 1050)
		if _rnd.randf() < 0.5:
			v.x = -v.x
		for i in (_rnd.randi_range(4, 7) if _rnd.randf() < 0.10 else 1):
			_lanzar(v.rotated(_rnd.randf_range(-0.05, 0.05)), _rnd.randf_range(0.45, 0.9),
				_rnd.randf_range(90, 190), _rnd.randf_range(0.9, 1.8), -0.22 * i)
	if _cometa <= 0.0:
		_cometa = _rnd.randf_range(30.0, 60.0)
		_lanzar(Vector2.from_angle(_rnd.randf() * TAU) * 34.0, 20.0, 150.0, 3.2, 0.0)
	for i in range(_vivas.size() - 1, -1, -1):
		var f := _vivas[i]
		f["t"] += dt
		if f["t"] > f["dura"]:
			_vivas.remove_at(i)
	queue_redraw()

func _lanzar(v: Vector2, dura: float, cola: float, ancho: float, t: float) -> void:
	# que cruce por algún sitio de la pantalla, se haya movido lo que se haya
	# movido la capa del cielo en que está
	var medio := Vector2.from_angle(_rnd.randf() * TAU) * _rnd.randf_range(60, 460) - (get_parent() as Node2D).position
	_vivas.append({"p": medio - v * dura * 0.5, "v": v, "t": t, "dura": dura, "cola": cola, "ancho": ancho})

func _draw() -> void:
	for f in _vivas:
		var t: float = f["t"]
		if t < 0.0:
			continue
		var k: float = t / f["dura"]
		var op := smoothstep(0.0, 0.18, k) * (1.0 - smoothstep(0.65, 1.0, k))
		var v: Vector2 = f["v"]
		var u := v.normalized()
		var p: Vector2 = f["p"] + v * t
		var w := u.orthogonal() * float(f["ancho"])
		var cola: Vector2 = p - u * float(f["cola"]) * minf(k * 4.0, 1.0)
		var claro := Color("#fff6e0", op)
		draw_polygon(PackedVector2Array([p + w, p - w, cola]),
			PackedColorArray([claro, claro, Color("#ffbe63", 0.0)]))
		draw_circle(p, float(f["ancho"]), claro, true, -1.0, true)

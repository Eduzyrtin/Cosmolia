class_name AgujeroDibujo
extends Node2D
## Un agujero negro: el disco oscuro es lo que se traga la nave; el remolino de
## gas de alrededor es solo dibujo. En metros desde su centro.

var _astro: Astro

func _init(astro: Astro) -> void:
	_astro = astro
	var m := Mallas.pieza(Mallas.cuadro(), Mallas.material("agujero"))
	m.scale = Vector2.ONE * astro.radio * 7.0
	add_child(m)

func ver(radio: float) -> void:
	scale = Vector2.ONE * radio / _astro.radio

func animar(_t: float) -> void:
	pass

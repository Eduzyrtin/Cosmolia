class_name Iconos
extends RefCounted
## Los iconos del menú, de trazo, en un cuadro de -1 a 1.

const G := 0.15

static func pintar(c: CanvasItem, cual: String, k: Color) -> void:
	match cual:
		"medalla":
			c.draw_arc(Vector2(0, 0.28), 0.58, 0.0, TAU, 40, k, G, true)
			_linea(c, [Vector2(-0.30, -0.22), Vector2(-0.62, -0.92), Vector2(-0.10, -0.92), Vector2(0.10, -0.42)], k)
			_linea(c, [Vector2(0.30, -0.22), Vector2(0.62, -0.92), Vector2(0.26, -0.92)], k)
			UiEstilo.estrella(c, Vector2(0, 0.30), 0.62, true)
		"cuaderno":
			_linea(c, [Vector2(-0.62, -0.86), Vector2(0.68, -0.86), Vector2(0.68, 0.86), Vector2(-0.62, 0.86), Vector2(-0.62, -0.86)], k)
			for i in 4:
				var y := -0.58 + 0.39 * i
				c.draw_line(Vector2(-0.86, y), Vector2(-0.44, y), k, G, true)
			for i in 2:
				c.draw_line(Vector2(-0.12, -0.30 + 0.42 * i), Vector2(0.38, -0.30 + 0.42 * i), k, G * 0.85, true)
		"ojo":
			for s: float in [-1.0, 1.0]:
				var pts := PackedVector2Array()
				for i in 25:
					var x := lerpf(-0.95, 0.95, i / 24.0)
					pts.append(Vector2(x, s * 0.58 * (1.0 - x * x / 0.9025)))
				c.draw_polyline(pts, k, G, true)
			c.draw_arc(Vector2.ZERO, 0.14, 0.0, TAU, 20, k, 0.26, true)  # un círculo relleno tan pequeño no se pinta
		"duda":
			c.draw_arc(Vector2.ZERO, 0.90, 0.0, TAU, 44, k, G, true)
			c.draw_arc(Vector2(0, -0.20), 0.29, -PI * 0.95, PI * 0.35, 18, k, G, true)
			_linea(c, [Vector2(0.14, 0.03), Vector2(0, 0.14), Vector2(0, 0.28)], k)
			c.draw_arc(Vector2(0, 0.52), 0.05, 0.0, TAU, 12, k, 0.11, true)
		"rueda":
			c.draw_arc(Vector2.ZERO, 0.60, 0.0, TAU, 40, k, G, true)
			c.draw_arc(Vector2.ZERO, 0.22, 0.0, TAU, 24, k, G * 0.9, true)
			for i in 8:
				var u := Vector2.from_angle(TAU * i / 8.0)
				c.draw_line(u * 0.62, u * 0.94, k, G * 1.7, true)
		"salir":
			_linea(c, [Vector2(0.10, -0.86), Vector2(-0.70, -0.86), Vector2(-0.70, 0.86), Vector2(0.10, 0.86)], k)
			c.draw_line(Vector2(-0.22, 0), Vector2(0.80, 0), k, G, true)
			_linea(c, [Vector2(0.46, -0.38), Vector2(0.84, 0), Vector2(0.46, 0.38)], k)

static func _linea(c: CanvasItem, pts: Array, k: Color) -> void:
	c.draw_polyline(PackedVector2Array(pts), k, G, true)

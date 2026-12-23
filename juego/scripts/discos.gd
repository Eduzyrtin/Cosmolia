class_name Discos
extends RefCounted
## Un destino en pequeño, con sus colores: al elegirlo y en el final.

static func pintar(b: CanvasItem, i: int, lado: float, donde := Vector2.ZERO) -> void:
	var d := Nivel.LISTA[i]
	var g := Estilos.gama(i)
	if g.is_empty():
		g = ["#0d0703", "#3a1f0a", "#a8662a", "#ffcf7d", "#fff0d2"]
	var claro := Color(String(g[3]))
	var sombra := Color(String(g[2]))
	var c := donde + Vector2(lado, lado) * 0.5
	var r := lado * clampf(0.13 + 0.00023 * float(d["radio"]), 0.15, 0.32)
	if d.get("cola", false):
		for k in 8:
			b.draw_circle(c + Vector2(1.0, -0.55) * r * 0.42 * k, r * (1.0 - k * 0.10), Color(claro, 0.13), true, -1.0, true)
	if d.get("caracter", "") == Caracter.LATIDO:  # los dos haces, y una onda
		for m: float in [-1.0, 1.0]:
			var u := Vector2.from_angle(-0.9) * m
			var v := Vector2(-u.y, u.x)
			b.draw_polygon(PackedVector2Array([c - v * r * 0.22, c + v * r * 0.22, c + u * r * 2.5 + v * r * 0.5, c + u * r * 2.5 - v * r * 0.5]),
				PackedColorArray([Color(claro, 0.9), Color(claro, 0.9), Color(claro, 0.0), Color(claro, 0.0)]))
		b.draw_arc(c, r * 1.42, 0.0, TAU, 48, Color(claro, 0.55), r * 0.08, true)
	var hoyo := false
	for o: Dictionary in d.get("otras", []):
		hoyo = hoyo or o.get("agujero", false)
	if hoyo:
		b.draw_circle(c, r, Color(0.0, 0.0, 0.0), true, -1.0, true)
		b.draw_arc(c, r * 1.05, 0.0, TAU, 48, claro, r * 0.16, true)
		b.draw_arc(c, r * 1.42, 0.3, 2.9, 32, Color(claro, 0.5), r * 0.08, true)
	else:
		b.draw_circle(c, r, sombra, true, -1.0, true)
		b.draw_circle(c + Vector2(-r, -r) * 0.13, r * 0.82, claro, true, -1.0, true)
		b.draw_circle(c + Vector2(-0.30, 0.10) * r, r * 0.20, Color(sombra, 0.55), true, -1.0, true)
		b.draw_circle(c + Vector2(0.22, -0.34) * r, r * 0.14, Color(sombra, 0.45), true, -1.0, true)
	if d.has("anillo"):
		b.draw_set_transform(c, -0.35, Vector2(1.0, 0.30))
		b.draw_arc(Vector2.ZERO, r * 1.55, -0.55, PI + 0.55, 48, claro, r * 0.17, true)
		b.draw_set_transform(Vector2.ZERO)
	var piedras := 5 if d.get("asteroides", 0) > 0 else 0
	for k in piedras:
		b.draw_circle(c + Vector2.from_angle(TAU * k / piedras + 0.6) * r * (1.35 + 0.22 * (k % 2)),
			lado * (0.018 + 0.009 * (k % 3)), sombra.lerp(claro, 0.4), true, -1.0, true)
	if not hoyo:
		var n := 0
		for o: Dictionary in d.get("otras", []):
			b.draw_circle(c + Vector2.from_angle(-0.7 + 1.1 * n) * r * 1.5, r * 0.22, claro.lerp(sombra, 0.35), true, -1.0, true)
			n += 1

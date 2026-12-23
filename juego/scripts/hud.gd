class_name Hud
extends CanvasLayer
## HUD de los bocetos 09 y 11: ALT y VEL arriba, combustible en doce puntos y
## T/W abajo, texto dorado sin cajas. Junto a la Luna, VEL y T/W dejan sitio a
## lo que decide el alunizaje: caída, velocidad de lado e inclinación. Una
## etiqueta discreta acompaña a la Luna y a la Tierra cuando están lejos.

const CAPA := 2
const D_ALUNIZAJE := 3000.0  # altura sobre una luna desde la que se detalla
const D_ATERRIZAJE := 1500.0 # y sobre la Tierra, a la vuelta

var _lienzo: Control
var _pausa: Button
var _avance: Button
var puede_avanzar := false   # se ofrece el avance rápido
var avanza := false
var sin_botones := false     # en el juego para dos la pausa es de los dos
var _f: FisicaCohete
var _mundo: Mundo
var _u := 1.0
var _vp := Vector2.ZERO
var _aviso := ""
var _aviso_t := 0.0
var _alerta := ""
var _guia := PackedStringArray()   # del tutorial: rótulo, consejo y signo del mando
var callado := false         # en pausa no se ven los avisos, ni se les pasa el rato
var _latido := 0.0
var _ocupado: Array[Rect2] = []   # lo que ya tiene letras: ahí no se pone otra etiqueta

func _init() -> void:
	layer = CAPA
	_lienzo = Control.new()
	_lienzo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lienzo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lienzo.draw.connect(_pintar)
	add_child(_lienzo)

func _process(dt: float) -> void:
	if not callado:
		_aviso_t = maxf(0.0, _aviso_t - dt)
	_latido = fmod(_latido + dt * 9.0, TAU)
	var vp := _lienzo.get_viewport_rect().size
	if vp != _vp:
		_vp = vp
		_u = UiEstilo.escala(vp)
		_poner_pausa()

## Botón de pausa para ratón y táctil, bajo la velocidad.
func _poner_pausa() -> void:
	if sin_botones:
		return
	if _pausa != null:
		_pausa.queue_free()
	_pausa = UiEstilo.opcion(Idioma.t("PAUSA"), 12.0 * _u)
	_pausa.focus_mode = Control.FOCUS_NONE
	_pausa.add_theme_color_override("font_color", UiEstilo.TENUE)
	_pausa.pressed.connect(func() -> void: Entrada.pulsar_pausa())
	_pausa.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_pausa.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_pausa.offset_right = -20.0 * _u
	_pausa.offset_top = 80.0 * _u
	_pausa.custom_minimum_size = Vector2(72, 44) * _u
	_pausa.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_pausa)
	if _avance != null:
		_avance.queue_free()
	_avance = UiEstilo.opcion("", 15.0 * _u)
	_avance.focus_mode = Control.FOCUS_NONE
	_avance.pressed.connect(func() -> void: Entrada.pulsar_avance())
	_avance.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_avance.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_avance.offset_right = -20.0 * _u
	_avance.offset_top = 124.0 * _u
	_avance.custom_minimum_size = Vector2(130, 48) * _u
	_avance.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	add_child(_avance)
	_ver_avance()

## Bajo la pausa: solo sale cuando se puede usar.
func _ver_avance() -> void:
	_avance.visible = puede_avanzar or avanza
	var tecla := "  (%s)" % Mando.boton("avanza") if Mando.usando else ("" if DisplayServer.is_touchscreen_available() else "  (F)")
	_avance.text = "▶▶ ×%d" % Cohete.AVANCE if avanza else "▶▶ %s%s" % [Idioma.t("AVANZAR"), tecla]

func aviso(texto: String, durar: float) -> void:
	_aviso = texto
	_aviso_t = durar

## Aviso urgente que late mientras haga falta; vacío = ninguno.
func alerta(texto: String) -> void:
	_alerta = texto

## Lo que enseña el tutorial: se queda hasta que se cambia; sin nada, se quita.
func guia(rotulo := "", texto := "", signo := "") -> void:
	_guia = PackedStringArray() if rotulo == "" else PackedStringArray([rotulo, texto, signo])

func actualizar(f: FisicaCohete, mundo: Mundo) -> void:
	_f = f
	_mundo = mundo
	if _avance != null:
		_ver_avance()
	_lienzo.queue_redraw()

## Con la coma decimal del idioma: «012,4», «1,4», «340».
static func coma(v: float, dec: int, enteros := 0) -> String:
	var s := String.num(absf(v), dec)
	if dec > 0:
		s = s.pad_decimals(dec)
	return Idioma.decimal(s.pad_zeros(enteros))

func _texto(p: Vector2, t: String, tam: float, color := UiEstilo.DATO,
		lado := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	var fu := UiEstilo.fuente(400)
	var px := int(round(tam * _u))
	if lado != HORIZONTAL_ALIGNMENT_LEFT:
		var w := fu.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
		p.x -= w if lado == HORIZONTAL_ALIGNMENT_RIGHT else w * 0.5
	_lienzo.draw_string_outline(fu, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px,
		int(6.0 * _u), Color(UiEstilo.SOMBRA, 0.60 * color.a))
	_lienzo.draw_string(fu, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)

func _pintar() -> void:
	if _f == null:
		return
	const DER := HORIZONTAL_ALIGNMENT_RIGHT
	var u := _u
	_reservar()
	var izq := 28.0 * u
	var der := _vp.x - 28.0 * u
	var arriba := 44.0 * u
	var abajo := _vp.y - 26.0 * u
	var aqui := _f.astro()
	var sobre := _f.altura(aqui)
	if aqui.agujero:
		_texto(Vector2(izq, arriba), "%s %s m" % [aqui.titulo(), coma(maxf(sobre, 0.0), 0, 3)], 17,
			UiEstilo.PELIGRO if _f.cae_al_pozo() else UiEstilo.TEXTO)
		_texto(Vector2(der, arriba), Idioma.t("VEL %s m/s") % coma(_f.vel.length(), 0, 3), 17, UiEstilo.DATO, DER)
		_texto(Vector2(der, abajo), "T/W %s" % coma(_f.relacion_empuje_peso(), 1), 17,
			UiEstilo.DATO if _f.relacion_empuje_peso() > 1.0 else UiEstilo.PELIGRO, DER)
	elif sobre < D_ALUNIZAJE if aqui.es_luna() else (_f.vuelta and sobre < D_ATERRIZAJE):
		_texto(Vector2(izq, arriba), "%s %s m" % [aqui.titulo(), coma(maxf(sobre, 0.0), 0, 3)], 17)
		var arr := _f.desde().normalized()
		var vel := _f.vel_rel()
		_limite(Vector2(der, arriba), Idioma.t("CAÍDA %s m/s"), maxf(-vel.dot(arr), 0.0), _tope_caida())
		_limite(Vector2(der, arriba + 24.0 * u), Idioma.t("DE LADO %s m/s"), absf(vel.cross(arr)), FisicaCohete.v_chocar_x)
		var incl := rad_to_deg(absf(Vector2(sin(_f.angulo), -cos(_f.angulo)).angle_to(arr)))
		_limite(Vector2(der, abajo), Idioma.t("INCLIN %s°"), incl, rad_to_deg(FisicaCohete.LADEO_PATAS))
	else:
		_texto(Vector2(izq, arriba), Idioma.t("ALT %s km") % coma(maxf(_f.h, 0.0) / 1000.0, 1, 3), 17)
		_texto(Vector2(der, arriba), Idioma.t("VEL %s m/s") % coma(_f.vel.length(), 0, 3), 17, UiEstilo.DATO, DER)
		_texto(Vector2(der, abajo), "T/W %s" % coma(minf(_f.relacion_empuje_peso(), 99.9), 1), 17, UiEstilo.DATO, DER)
	var e := _f.encargo
	if e != null and e.tipo != Encargo.LIBRE:
		_texto(Vector2(izq, arriba + 24.0 * u), e.resumen(_f), 13, UiEstilo.PELIGRO if e.apura(_f) else UiEstilo.DATO)
	_apuntes(Vector2(izq, arriba + (48.0 if e != null and e.tipo != Encargo.LIBRE else 24.0) * u))
	# combustible: doce puntos
	var quedan := _f.combustible / FisicaCohete.M_COMB_INI
	var color := UiEstilo.PELIGRO if quedan < 0.17 else UiEstilo.DATO
	var paseo := FisicaCohete.paseo
	if paseo:
		_texto(Vector2(izq, abajo), Idioma.t("PASEO"), 13, UiEstilo.TENUE)
	else:
		_texto(Vector2(izq, _vp.y - 48.0 * u), Idioma.t("COMBUSTIBLE"), 12, UiEstilo.TENUE if quedan >= 0.17 else color)
	for i in 0 if paseo else 12:
		_lienzo.draw_circle(Vector2(izq + (5.0 + i * 16.0) * u, _vp.y - 32.0 * u), 5.0 * u,
			color if i < ceili(quedan * 12.0) else UiEstilo.APAGADO, true, -1.0, true)
	_zonas(aqui, sobre)
	_baliza(aqui, sobre)
	_hallazgo()
	for i in Nivel.astros.size():
		var a := Nivel.astros[i]
		var sitio := _mundo.astros_px[i]
		if a.agujero:
			sitio.z *= 3.2   # por fuera del remolino
		elif a.anillo != Vector2.ZERO:
			sitio.z *= 1.0 + 0.8 * (1.0 - smoothstep(25.0, 60.0, sitio.z / _u))
		var recoge := e != null and e.tipo == Encargo.CORREO and e.estado == Encargo.PENDIENTE \
			and i > 1 and not a.agujero and not a in _f.visitadas
		_etiqueta_astro(a.titulo() + ("  ·  " + Encargo.nombre(e.tipo) if recoge else ""), sitio, _f.altura(a))
	if callado:
		return
	# en apaisado, con el paracaídas abierto los avisos suben para no taparlo
	var sube := 0.17 * _vp.y * _f.paracaidas if _vp.x > _vp.y else 0.0
	if _alerta != "":
		_texto(Vector2(_vp.x * 0.5, _vp.y * 0.31 - sube), _alerta, 26,
			Color(UiEstilo.PELIGRO, 1.0 if Ajustes.calma else 0.78 + 0.22 * sin(_latido)), HORIZONTAL_ALIGNMENT_CENTER)
	if _aviso_t > 0.0:
		var y := _vp.y * 0.385 - sube
		for linea in UiEstilo.partir(_aviso, 15.0 * u, _vp.x - 24.0 * u).split("\n"):
			_texto(Vector2(_vp.x * 0.5, y), linea, 15, Color(UiEstilo.DATO, minf(_aviso_t, 0.92)), HORIZONTAL_ALIGNMENT_CENTER)
			y += 26.0 * u
	elif not _guia.is_empty():
		_pintar_guia()

## Lo que va en el centro manda sobre las etiquetas de los astros.
func _reservar() -> void:
	_ocupado.clear()
	if callado:
		return
	var sube := 0.17 * _vp.y * _f.paracaidas if _vp.x > _vp.y else 0.0
	if _alerta != "":
		_ocupado.append(Rect2(_vp.x * 0.5 - 0.31 * 26.0 * _u * _alerta.length(), _vp.y * 0.31 - sube - 24.0 * _u, 0.62 * 26.0 * _u * _alerta.length(), 32.0 * _u))
	if _aviso_t > 0.0 or not _guia.is_empty():
		var alto := _vp.y * (0.385 if _aviso_t > 0.0 else (0.19 if _vp.x > _vp.y else 0.22)) - (sube if _aviso_t > 0.0 else 0.0) - 18.0 * _u
		var texto := UiEstilo.partir(_aviso, 15.0 * _u, _vp.x - 24.0 * _u) if _aviso_t > 0.0 else _guia[1]
		var largo := 0
		for linea in texto.split("\n"):
			largo = maxi(largo, linea.length())
		var ancho := minf(_vp.x, 0.62 * (15.0 if _aviso_t > 0.0 else 18.0) * _u * largo)
		_ocupado.append(Rect2((_vp.x - ancho) * 0.5, alto, ancho, (texto.count("\n") + 1) * 26.0 * _u + (4.0 if _aviso_t > 0.0 else 100.0) * _u))

## Bajo la altura: por dónde va el viaje largo y qué tiempo hace.
func _apuntes(p: Vector2) -> void:
	var lineas: Array[Array] = []
	if Viaje.activo:
		lineas.append([Idioma.t("MUNDO %d  ·  %d PUNTOS") % [Viaje.etapa + 1, Viaje.puntos], UiEstilo.DATO])
	var c := _f.clima
	if c != null and _f.fin == "":
		var sopla := c.kmh(_f.h, _f.t) if not _f.vuelta else 0.0
		if absf(sopla) >= 5.0:
			lineas.append([("%s ▶ %d km/h" if sopla > 0.0 else "◀ %s %d km/h") % [Idioma.t("VIENTO"), roundi(absf(sopla))], UiEstilo.DATO])
		if c.a_ciegas(_f.t):
			lineas.append([Idioma.t("TORMENTA SOLAR  %d s") % ceili(c.tormenta + Clima.T_TORMENTA - _f.t), UiEstilo.PELIGRO])
		if not c.estrellas.is_empty() and (_f.astro() != _f.destino() or c.cazadas > 0):
			lineas.append([Idioma.t("ESTRELLAS CAZADAS: %d") % c.cazadas, UiEstilo.DATO])
	for l in lineas:
		_texto(p, l[0], 13, l[1])
		p.y += 22.0 * _u

## El paso del tutorial y, latiendo, el mando que hay que tocar.
func _pintar_guia() -> void:
	const CENTRO := HORIZONTAL_ALIGNMENT_CENTER
	var y := _vp.y * (0.19 if _vp.x > _vp.y else 0.22)
	_texto(Vector2(_vp.x * 0.5, y), _guia[0], 13, UiEstilo.TENUE, CENTRO)
	y += 30.0 * _u
	var ancho := _vp.x * (0.62 if _vp.x > _vp.y else 0.94)
	var texto := UiEstilo.partir(_guia[1], 18.0 * _u, ancho)
	if texto.count("\n") > _guia[1].count("\n"):  # si hay que partirlo, sin sus propios cortes
		texto = UiEstilo.partir(_guia[1].replace("\n", " "), 18.0 * _u, ancho)
	for linea in texto.split("\n"):
		_texto(Vector2(_vp.x * 0.5, y), linea, 18, UiEstilo.TEXTO, CENTRO)
		y += 29.0 * _u
	if _guia[2] != "":
		_texto(Vector2(_vp.x * 0.5, y + 22.0 * _u), _guia[2], 40, Color(UiEstilo.TEXTO, 0.70 + 0.30 * sin(_latido)), CENTRO)

## «×3» sobre cada zona con premio de la luna que se tiene cerca. Se enciende
## la zona en que acabaría la nave si no hiciera nada.
func _zonas(aqui: Astro, sobre: float) -> void:
	if _f.vuelta or _f.fin != "" or not aqui.es_luna() or FisicaCohete.paseo or _vp == Vector2.ZERO:
		return
	var a := 1.0 - smoothstep(D_ALUNIZAJE * 0.5, D_ALUNIZAJE * 0.8, sobre)
	if a <= 0.0:
		return
	var tr := _mundo.trayectoria
	var va := aqui.zona_en(tr.toque - aqui.centro(_f.t)) if tr.toca == aqui and tr.ve_toque() else (
		aqui.zona_en(_f.desde()) if sobre < 5.0 else -1)
	var nave := _mundo.a_pixeles(_f.pos)
	for i in aqui.zonas.size():
		var z := aqui.zonas[i]
		var u := Vector2.from_angle(z.x)
		var suelo := _mundo.a_pixeles(aqui.centro(_f.t) + u * aqui.radio)
		var p := suelo + u.rotated(-_f.angulo) * 46.0 * _u + Vector2(0, 7.0 * _u)
		if p.distance_to(nave) < 62.0 * _u:  # al posarse, a un lado de la nave
			p.x = nave.x + 74.0 * _u
		if not Rect2(Vector2.ZERO, _vp).has_point(p):
			continue
		_texto(p, "×%d" % int(z.z), 21.0 if i == va else 15.0,
			Color(UiEstilo.TEXTO if i == va else UiEstilo.DATO, a), HORIZONTAL_ALIGNMENT_CENTER)

## Lo raro que se ve a un lado: «?» mientras no se sepa qué es.
func _hallazgo() -> void:
	var s := _mundo.hallazgo_px()
	if s == Vector3.ZERO or _f.fin != "":
		return
	var h := Nivel.hallazgo
	var que := Hallazgo.nombre(h.clave) if h.visto or Records.hallazgo(h.clave) else "?"
	var metros := h.centro(_f.t).distance_to(_f.pos)
	var p := Vector2(clampf(s.x, 90.0 * _u, _vp.x - 90.0 * _u), s.y + s.z + 20.0 * _u)
	if p.y > _vp.y - 70.0 * _u:
		p.y = s.y - s.z - 12.0 * _u
	_texto(p, que if h.visto else "%s  %d m" % [que, roundi(metros / 10.0) * 10], 13, UiEstilo.TEXTO, HORIZONTAL_ALIGNMENT_CENTER)

## Con carga frágil hay que tocar más despacio de lo que aguanta la nave.
func _tope_caida() -> float:
	var e := _f.encargo
	var fragil := e != null and e.tipo == Encargo.CARGA and e.estado < Encargo.CUMPLIDO
	return minf(FisicaCohete.tope_caida(_f.astro()), Encargo.aguanta()) if fragil else FisicaCohete.tope_caida(_f.astro())

## El sitio de la misión; si no cabe en pantalla, una flecha en el borde.
func _baliza(aqui: Astro, sobre: float) -> void:
	var e := _f.encargo
	if e == null or not e.con_baliza() or e.estado != Encargo.PENDIENTE or _f.vuelta \
			or _f.fin != "" or aqui != _f.destino() or _vp == Vector2.ZERO:
		return
	var a := 1.0 - smoothstep(0.55, 0.85, sobre / (aqui.campo - aqui.radio))
	if a <= 0.0:
		return
	var dir := Vector2.from_angle(e.ang)
	var p := _mundo.a_pixeles(aqui.centro(_f.t) + dir * aqui.radio) + dir.rotated(-_f.angulo) * 66.0 * _u
	var margen := Vector2(118.0, 132.0) * _u
	var q := p.clamp(margen, _vp - margen)
	var que := "SOS" if e.tipo == Encargo.RESCATE else Idioma.t("CRISTALES")
	var nave := _mundo.a_pixeles(_f.pos)
	if q.distance_to(p) > 24.0 * _u:
		var hacia := p - nave
		que = ("%s ▶" if hacia.x > 0.0 else "◀ %s") % que if sobre < 600.0 or absf(hacia.x) > absf(hacia.y) \
			else ("%s ▼" if hacia.y > 0.0 else "%s ▲") % que
	if sobre < 1500.0:
		que += "  %d m" % roundi(absf(e.distancia(_f)))
	var hueco := (36.0 + 4.6 * que.length()) * _u
	if absf(q.x - nave.x) < hueco and absf(q.y - nave.y) < 50.0 * _u:  # al posarse, a un lado de la nave
		q.x = nave.x + (hueco if q.x > nave.x else -hueco)
	_texto(q, que, 15, Color(UiEstilo.TEXTO, a), HORIZONTAL_ALIGNMENT_CENTER)

## Dato con límite de alunizaje: por encima, la nave se rompe al tocar; cambia
## de color y lleva «!».
func _limite(p: Vector2, formato: String, valor: float, tope: float) -> void:
	var mal := FisicaCohete.pasa(valor, tope)
	_texto(p, ("! " if mal else "") + formato % coma(valor, 0, 3),
		17, UiEstilo.PELIGRO if mal else UiEstilo.DATO, HORIZONTAL_ALIGNMENT_RIGHT)

## «LUNA 7,9 km» bajo el disco; se apaga cuando el astro ya se ve grande.
func _etiqueta_astro(nombre: String, sitio: Vector3, altura: float) -> void:
	var a := 1.0 - smoothstep(125.0, 185.0, sitio.z / _vp[_vp.min_axis_index()] * 720.0)
	if a <= 0.0:
		return
	var p := Vector2(sitio.x, sitio.y + sitio.z + 22.0 * _u)
	if p.y > _vp.y - 70.0 * _u:
		p.y = sitio.y - sitio.z - 12.0 * _u
	p.x = clampf(p.x, 90.0 * _u, _vp.x - 90.0 * _u)
	var texto := "%s %s km" % [nombre, coma(altura / 1000.0, 1)]
	var ancho := UiEstilo.fuente(400).get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, int(round(12.0 * _u))).x
	var sitio_suyo := Rect2(p.x - ancho * 0.5, p.y - 13.0 * _u, ancho, 17.0 * _u)
	if _ocupado.any(func(r: Rect2) -> bool: return r.intersects(sitio_suyo)):
		return
	_ocupado.append(sitio_suyo)
	_texto(p, texto, 12,
		Color(UiEstilo.TENUE, UiEstilo.TENUE.a * a), HORIZONTAL_ALIGNMENT_CENTER)

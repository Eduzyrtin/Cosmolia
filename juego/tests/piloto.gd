extends RefCounted
## Piloto automático de las pruebas de misiones: vuela con los mandos del juego
## (empujar y girar) a un astro, se posa donde se le diga, se pone en órbita y
## vuelve a la Tierra. No comete errores: sirve para saber si algo se puede
## hacer, no si cuesta lo justo (eso lo mira test_pilotos.gd).

const DT := 1.0 / 60.0

var f: FisicaCohete
var toca_a := 9.0       # m/s a los que quiere tocar suelo
var sesgo := 0.0        # rad que se desvía al salir: para probar otro camino
var t_posada := {}      # reloj del vuelo al posarse la primera vez en cada astro

var _n := 0
var _empuje := false
var _giro := 0.0
var _resto := 0.0       # impulso pedido y aún no dado
var _err := 0.0
var _llega := false
var _tapa := false      # la línea acaba antes en otro sitio

func _init(fisica: FisicaCohete) -> void:
	f = fisica

func _dar() -> void:
	f.paso(DT, _empuje, _giro)
	_n += 1

## Gira hacia una dirección; devuelve lo que falta.
func _mirar(dir: Vector2) -> float:
	var falta := wrapf(dir.angle() + PI / 2.0 - f.angulo - f.omega * 0.15, -PI, PI)
	_giro = signf(falta) if absf(falta) > 0.05 else 0.0
	return absf(falta)

## Pide una aceleración: gira hacia ella y enciende el motor el rato que toque.
func _acelerar(a: Vector2) -> void:
	var falta := _mirar(a if a.length() > 3.0 else f.desde())
	_resto = clampf(_resto + a.length() * DT, 0.0, FisicaCohete.empuje_max * 0.12)
	_empuje = falta < 0.45 and _resto > (0.0 if _empuje else FisicaCohete.empuje_max * 0.05)
	if _empuje:
		_resto -= FisicaCohete.empuje_max * DT

func _esquivar() -> bool:
	var peligro := f.amenaza(7.0, 30.0)
	if peligro == null or f.en_plataforma or (f.astro().es_luna() and f.altura() < 200.0):
		return false
	var relativa := f.vel - peligro.vel(f.t)
	var lado := relativa.orthogonal().normalized()
	if lado.dot(peligro.centro(f.t) - f.pos) > 0.0:
		lado = -lado
	_empuje = _mirar(lado + relativa.normalized() * 0.4) < 0.5
	return true

## Cómo de lejos pasaría de `meta` sin motor, y hacia qué lado.
func _mirar_linea(meta: Astro) -> void:
	var p := f.pos
	var v := f.vel
	var t := f.t
	var cerca := INF
	_err = 0.0
	_llega = false
	_tapa = false
	for i in 180:
		v += FisicaCohete.gravedad_vec(p, t) * 0.5
		p += v * 0.5
		t += 0.5
		var hacia := meta.centro(t) - p
		if hacia.length() < cerca:
			cerca = hacia.length()
			_err = (p - f.pos).angle_to(meta.centro(t) - f.pos)
		if cerca < meta.radio + minf(450.0, meta.campo * 0.45):
			_llega = true
			return
		var m := FisicaCohete.astro_en(p, t)
		if p.distance_to(m.centro(t)) < m.radio:
			_tapa = m != Nivel.astros[0]
			return

var _rumbo := 0.0
var _huye := false
var _suelto := false

func _viajar(meta: Astro) -> void:
	if _n % 6 == 0:
		_mirar_linea(meta)
	var aqui := f.astro()
	var arriba := f.desde().normalized()
	if f.en_plataforma or f.altura() < 60.0:
		_rumbo = sesgo
		_suelto = false
		_mirar(arriba)
		_empuje = true
		return
	if aqui.agujero and not _llega:
		_empuje = _mirar(arriba * 1.4 + f.vel_rel().normalized()) < 0.5
		return
	if _esquivar():
		_suelto = false
		return
	if _n % 6 == 0:
		_rumbo = clampf(_rumbo + clampf(_err, -0.05, 0.05), -0.9, 0.9)
	var hacia := (meta.centro(f.t) - f.pos).normalized()
	if aqui == Nivel.astros[0] and f.h < 3000.0:
		hacia = (hacia + arriba).normalized()
	elif aqui.es_luna() and hacia.dot(arriba) < 0.5:
		hacia = (hacia * 0.5 + arriba).normalized()  # primero, salir por encima
	if _llega:
		_suelto = true
	elif _suelto and absf(_err) > 0.003:
		_suelto = false
	_empuje = _mirar(hacia.rotated(_rumbo)) < 0.6 and not _suelto

## Vuela a `meta` y se posa a `ang` rad de su centro (INF: donde caiga).
func posarse(meta: Astro, ang := INF, tope := 420.0) -> bool:
	var fin := f.t + tope
	var pasos := 0
	while f.fin == "" and f.t < fin and pasos < 60 * 700:
		pasos += 1
		if f.en_plataforma and f.astro() == meta and pasos > 60:
			break
		if f.astro() == meta and not (f.en_plataforma and pasos < 60 and ang == INF):
			_bajar(meta, ang)
		else:
			_viajar(meta)
		_dar()
	var bien := f.fin == "aterrizado" or (f.en_plataforma and f.astro() == meta)
	if bien and not t_posada.has(meta):
		t_posada[meta] = f.t
	return bien

func _bajar(meta: Astro, ang: float) -> void:
	if _esquivar():
		return
	var arriba := f.desde().normalized()
	var der := -arriba.orthogonal()  # hacia donde crece el ángulo
	if der.dot(Vector2(-arriba.y, arriba.x)) < 0.0:
		der = -der
	var vel := f.vel_rel()
	var alt := f.altura()
	var falta := 0.0 if ang == INF else angle_difference(f.desde().angle(), ang) * (meta.radio + alt)
	var v_lado := clampf(falta * 0.12, -45.0, 45.0)
	var v_baja := toca_a + sqrt(11.0 * maxf(alt - 8.0, 0.0))
	if absf(falta) > 45.0:  # a un lado: baja solo hasta cierta altura
		v_baja = clampf((alt - 90.0 - minf(absf(falta), 600.0) * 0.25) * 0.4, -14.0, v_baja)
	if alt < 14.0 and absf(falta) <= 60.0:
		v_lado = 0.0
	var quiere := der * v_lado - arriba * v_baja
	var a := (quiere - vel) * 1.1
	a += arriba * (meta.g * meta.radio / f.desde().length() - vel.dot(der) * vel.dot(der) / f.desde().length())
	if alt < 14.0 and absf(falta) <= 60.0:
		_mirar(arriba)
		_empuje = -vel.dot(arriba) > toca_a
		return
	if f.en_plataforma:
		_mirar(arriba)
		_empuje = true
		return
	# si solo hay que dejarse caer, sin motor y ya de pie
	if a.dot(arriba) < 0.0 and absf(vel.dot(der) - v_lado) < 12.0:
		_mirar(arriba)
		_empuje = false
		return
	_acelerar(a)

## Se queda dando vueltas al destino hasta que se suelte el satélite.
func orbitar(meta: Astro, tope := 420.0) -> bool:
	var fin := f.t + tope
	while f.fin == "" and f.t < fin and f.encargo.estado == Encargo.PENDIENTE:
		if f.astro() != meta:
			_viajar(meta)
		elif f.en_orbita_lunar():
			_empuje = false
			_giro = 0.0
			if _esquivar():
				pass
		elif not _esquivar():
			var arriba := f.desde().normalized()
			var lado := arriba.orthogonal()
			if lado.dot(f.vel_rel()) < 0.0:
				lado = -lado
			var r := f.desde().length()
			var quiere := lado * sqrt(meta.mu()) + arriba * clampf((meta.campo * 0.5 - r) * 0.1, -25.0, 25.0)
			_acelerar((quiere - f.vel_rel()) * 1.2)
		_dar()
	return f.encargo.estado == Encargo.HECHO

func volver(tope := 700.0) -> bool:
	f.volver()
	return _regresar(f.astro(), tope)

func _regresar(de: Astro, tope: float) -> bool:
	var fin := f.t + tope
	while f.fin == "" and f.t < fin:
		var arriba := f.desde().normalized()
		var alt := f.altura()
		if _esquivar():
			pass
		elif f.en_campo_lunar() and f.astro() != de:
			# otro astro en el camino: apartarse si va a dar con él
			var a := f.astro()
			var estorba := f._v2_en(a.campo) < 400.0 or f._da_vueltas() \
				or (f.vel_rel().dot(arriba) < 0.0 and f._alcanza(a.radio * (4.0 if a.agujero else 1.3)))
			_huye = _huye or f._da_vueltas()  # si lo ha atrapado, motor hasta salir
			_empuje = _mirar(arriba * 1.3 + f.vel_rel().normalized()) < 0.5 and (estorba or _huye)
		elif f.en_campo_lunar():
			var morro := arriba
			if alt > 80.0:
				morro = (arriba + (-f.pos).normalized() * 0.5).normalized()
			_mirar(morro)
			_empuje = f._v2_en(f.astro().campo) < 400.0
		elif f.h > 2500.0 and not f._alcanza(FisicaCohete.R_JUEGO_T + 1500.0):
			_empuje = _mirar(-f.vel) < 0.4  # daría vueltas a la Tierra: frenar hasta caer
		else:
			_mirar(arriba)
			_empuje = alt < 400.0 and -f.vel.dot(arriba) > toca_a + 3.0 + sqrt(16.0 * maxf(alt - 12.0, 0.0))
		_dar()
	return f.fin == "aterrizado"

## Hace la misión entera. Si no queda donde debe, salta y lo vuelve a probar.
func cumplir() -> bool:
	var e := f.encargo
	var meta := Nivel.destino()
	if e.tipo == Encargo.CORREO:
		var quedan := Encargo.paradas()
		quedan.sort_custom(func(a: Astro, b: Astro) -> bool: return a.dist < b.dist)
		for p in quedan:
			if not posarse(p):
				return false
	elif e.tipo == Encargo.SATELITE and not orbitar(meta):
		return false
	for intento in 4:
		if not posarse(meta, e.ang if e.con_baliza() else INF):
			return false
		if e.estado != Encargo.PENDIENTE:
			break
		f.seguir()
	if e.de_vuelta():
		return e.estado == Encargo.HECHO and volver() and e.estado == Encargo.CUMPLIDO
	return e.estado == Encargo.CUMPLIDO

## Salta de un mundo a otro gastando poco, como quien se lo piensa antes: prueba
## rumbos y duraciones del empuje, se queda con el más corto que llega, y corrige
## una vez si por el camino se ha desviado. Para el viaje largo.
func saltar(meta: Astro, tope := 400.0) -> bool:
	var fin := f.t + tope
	while f.fin == "" and f.altura() < 45.0:
		_mirar(f.desde().normalized())
		_empuje = true
		_dar()
	var plan := _planear(meta)
	var hasta := f.t + plan.y
	while f.fin == "" and f.t < fin and f.astro() != meta:
		if _esquivar():
			_dar()
			plan = _planear(meta)
			hasta = f.t + plan.y
			continue
		var falta := _mirar(Vector2.from_angle(plan.x))
		_empuje = f.t < hasta and falta < 0.35
		if f.t < hasta and falta >= 0.35:
			hasta += DT
		_dar()
		if f.t >= hasta and _n % 90 == 0:
			_mirar_linea(meta)
			if not _llega:
				plan = _planear(meta)
				hasta = f.t + plan.y
	return posarse(meta, INF, maxf(fin - f.t, 1.0))

## (rumbo, segundos de motor) del salto más corto que llega a `meta`.
func _planear(meta: Astro) -> Vector2:
	var mejor := Vector2(f.desde().angle(), 0.5)
	var nota := INF
	for i in 48:
		var rumbo := TAU * i / 48.0
		for j in 26:
			var dura := 0.3 * j
			if dura >= nota:
				break
			var lejos := _pasa_a(meta, rumbo, dura)
			if lejos < 0.0:
				if dura < nota:
					nota = dura
					mejor = Vector2(rumbo, dura)
				break
	return mejor

## Metros por los que no llega; negativo si llega.
func _pasa_a(meta: Astro, rumbo: float, dura: float) -> float:
	const PASO := 0.3
	var p := f.pos
	var v := f.vel
	var t := 0.0
	var empuja := Vector2.from_angle(rumbo) * FisicaCohete.empuje_max
	var cerca := INF
	for i in 260:
		var a := FisicaCohete.gravedad_vec(p, f.t + t)
		if t < dura:
			a += empuja * minf(1.0, (dura - t) / PASO)
		v += a * PASO
		p += v * PASO
		t += PASO
		cerca = minf(cerca, p.distance_to(meta.centro(f.t + t)) - meta.radio - 350.0)
		if cerca < 0.0:
			return cerca
		for l in Nivel.astros:
			if p.distance_to(l.centro(f.t + t)) < l.radio + 40.0:
				return maxf(cerca, 1.0)
	return maxf(cerca, 1.0)

class_name FisicaCohete
extends RefCounted
## FASE 10 — modelo de vuelo 2D REAL: la Tierra y la Luna son discos
## circulares verdaderos y su hitbox ES el círculo dibujado. La física vive
## en el plano centrado en la Tierra (coords Godot, y hacia abajo):
##   pos = posición del CENTRO de la nave respecto al centro terrestre (0,0).
##         En la plataforma de lanzamiento: pos = (0, -(R_JUEGO_T+MITAD_NAVE))
##         (el punto superior del círculo terrestre, «arriba» = -y).
##   vel = velocidad (m/s).
##   Gravedad newtoniana de los DOS astros, ley del inverso del cuadrado:
##         Tierra: g = G0·(R_JUEGO_T/d)² hacia (0,0); en la superficie = G0.
##         Luna:   g = G_LUNA·(R_JUEGO_L/d)² hacia su centro; en su
##                 superficie = G_LUNA. Entre ambos pozos no hay corte:
##         existe un punto de equilibrio donde se cancelan.
##   Contacto: |pos| <= R_JUEGO_T+MITAD_NAVE ⇔ los pies tocan el círculo
##         dibujado de la Tierra; |pos-C_L| <= R_JUEGO_L+MITAD_NAVE ⇔ toca
##         el disco lunar. Hitbox = círculo dibujado, de verdad.
##   Órbita real: con velocidad tangencial suficiente, la gravedad radial
##         curva la trayectoria en una órbita Kepler (testeado en test_fisica).
##   Empuje: 100 % relativo a la nave (ACOPLAMIENTO_V=1): el vector de
##         empuje es EMPUJE_MAX·G0·(sin angulo, -cos angulo) en el mundo;
##         como el mundo gira en torno a la nave, en pantalla siempre sale
##         hacia el «arriba» de pantalla (pedido del propietario).
##   D      = ½·ρ·v²·CdA, ρ = e^(-alt/H_ATM)   arrastre solo en atmósfera baja
##   Integración semi-implícita a dt fijo (acumulado fuera).

const G0 := 11.0              # gravedad terrestre superficial (m/s²). Subida
                              # de 9.81 (20-dic, pedido: pozos más agresivos);
                              # el empuje es EMPUJE_MAX·G0, así que T/W y el
                              # despegue no cambian, solo tira más a igual altitud
const R_TIERRA := 6371000.0  # radio real (referencia; el juego usa R_JUEGO_T)
const G_LUNA := 5.2           # gravedad lunar: el propietario la pedía
                              # «insuficiente» (1,62 = G0/6). Subida de 4.0 a
                              # 5.2 (20-dic): neto lunar en superficie ≈ 4.05
                              # m/s² y su pozo alcanza ~528 m sobre la superficie
const H_ATM := 500.0         # altura de escala de la atmósfera (m)
const H_META := 8000.0       # altitud de la superficie lunar (meta del juego):
                              # duplicada (pedido 20-dic) para que el espacio
                              # entre astros sea mayor y los pozos se separen
# FASE 9 (histórico): el modelo 1D tenía dos pozos separados por espacio sin
# gravedad; en FASE 10 (mundo 2D real) esos cortes ya no existen: la gravedad
# es la suma newtoniana de los dos astros. Las constantes se conservan.
const H_SIN_G_A := 2200.0    # (sin uso en FASE 10)
const H_SIN_G_B := 2800.0    # (sin uso en FASE 10)
const R_JUEGO_T := 3840.0    # radio de la TIERRA: coincide con el radio visual
                              # (D_TIERRA_PX/2), así la hitbox ES el círculo
                              # dibujado: orbitable y rodeable de verdad.
                              # Duplicado (pedido 20-dic): 1920 → 3840 m.
const R_JUEGO_L := 512.0     # radio de la LUNA = ZONA_LUNA (visual=hitbox).
                              # Cuadruplicado (pedido 20-dic): 128 → 512 m.
const M_SECO := 320.0
const M_COMB_INI := 680.0
const EMPUJE_MAX := 3.0        # relación empuje/peso contra la gravedad terrestre
const ISP := 300.0
const CD_A := 0.35
const A_GIRO := 1.1           # aceleración angular (rad/s²)
const V_GIRO_MAX := 1.3       # velocidad angular máxima (rad/s)
const K_FRENADO_AERO := 0.3   # freno aéreo del giro (1/s)
const ACOPLAMIENTO_V := 1.0   # FASE 10: el empuje es siempre 100 % relativo a
                              # la nave (vector empuje = eje de la nave en el
                              # mundo); el valor 1.0 conserva el nombre histórico
                              # de la constante de la FASE 9.
const V_CHOCAR := 180.0        # velocidad radial máxima de aterrizaje suave
const V_CHOCAR_X := 15.0       # velocidad tangencial máxima al tocar (m/s)
                               # (antes 5: con empuje binario y giro
                               # inercial era casi imposible de cumplir;
                               # 6.1 m/s ya era un choque en la práctica)
const ANG_CHOCAR := 0.45      # inclinación máxima al tocar (rad, ≈26°): las
                              # patas han de apuntar al centro del astro (radial)
const ZONA_LUNA := 512.0      # alias del radio lunar (R_JUEGO_L)
const MITAD_NAVE := 32.0      # mitad de la altura visual del cohete (64 px):
                              # el punto de física es el CENTRO de la nave
const R_CAPTURA := 320.0      # (histórico FASE 9: radio de captura lunar; en
                              # FASE 10 la gravedad newtoniana lo hace sola)

var pos := Vector2.ZERO       # posición del centro de la nave (mundo)
var vel := Vector2.ZERO       # velocidad (m/s)
var h := 0.0                  # altitud de los PIES sobre la superficie
                              # terrestre (= |pos| - R_JUEGO_T - MITAD_NAVE);
                              # se recalcula en cada paso (HUD/radar/minimapa)
var masa := M_SECO + M_COMB_INI
var combustible := M_COMB_INI
var angulo := 0.0             # orientación sin límite: puede dar vueltas 360°
var omega := 0.0              # velocidad angular (rad/s), con inercia
var quemando := false
var en_plataforma := true
var fin := ""
var motivo_fin := ""
var vh_impacto := 0.0         # componente radial de la velocidad al tocar
var vx_impacto := 0.0         # componente tangencial al tocar
var angulo_impacto := 0.0     # ángulo entre el morro y el «arriba» local

func _init() -> void:
	reset()

func reset() -> void:
	pos = Vector2(0.0, -(R_JUEGO_T + MITAD_NAVE))
	vel = Vector2.ZERO
	h = 0.0
	masa = M_SECO + M_COMB_INI
	combustible = M_COMB_INI
	angulo = 0.0
	omega = 0.0
	quemando = false
	en_plataforma = true
	fin = ""
	motivo_fin = ""
	vh_impacto = 0.0
	vx_impacto = 0.0
	angulo_impacto = 0.0

## Centro del disco lunar en coords de mundo (Tierra en el origen). La Luna
## queda a H_META de altitud sobre la plataforma: su superficie (polo más
## cercano a la Tierra) está a H_META del punto de lanzamiento.
static func centro_luna() -> Vector2:
	return Vector2(Luna.x_obj, -(R_JUEGO_T + MITAD_NAVE + H_META + R_JUEGO_L))

## Gravedad TOTAL (vector de aceleración, m/s²) en un punto del plano:
## suma de los dos pozos newtonianos, cada uno hacia el centro de su astro.
func gravedad_vec(p: Vector2) -> Vector2:
	# tipos explícitos: max()/abs() devuelven Variant y «:=» sobre Variant
	# es error de parseo en 4.8 (warnings treated as error)
	var d_t: float = max(p.length(), 1.0)
	var g_t := G0 * pow(R_JUEGO_T / d_t, 2.0)
	var a: Vector2 = -p / d_t * g_t  # hacia el centro de la Tierra
	var c_l := centro_luna()
	var dm: float = max((p - c_l).length(), 1.0)
	var g_m := G_LUNA * pow(R_JUEGO_L / dm, 2.0)
	a += (c_l - p) / dm * g_m  # hacia el centro de la Luna
	return a

func densidad_rel(alt: float) -> float:
	# atmósfera solo cerca del suelo: decae exponencialmente (en el espacio
	# ya es despreciable, no hace falta cortarla a mano)
	return exp(-max(alt, 0.0) / H_ATM)

func relacion_empuje_peso() -> float:
	## T / (m·g_local): >1 para despegar.
	var g := gravedad_vec(pos).length()
	if g <= 0.0:
		return INF
	return (EMPUJE_MAX * masa * G0) / (masa * g)

## Un paso de integración. `giro` en [-1, 1]; `inverso` = empuje en contra
## del eje de la nave (flecha ↓): thrust con signo, también gasta combustible.
func paso(dt: float, empuje: bool, giro: float, inverso := false) -> void:
	if fin != "":
		return
	# Giro de 360° con inercia: mientras se mantiene el control, la velocidad
	# angular se acumula hasta un tope; al soltar, se frena hasta pararse.
	if giro != 0.0:
		omega = clamp(omega + giro * A_GIRO * dt, -V_GIRO_MAX, V_GIRO_MAX)
	# Freno aéreo: donde hay atmósfera el aire frena el giro despacio; en el
	# espacio la inercia es real y el giro se mantiene hasta corregirlo.
	omega -= omega * min(K_FRENADO_AERO * densidad_rel(h) * dt, 1.0)
	angulo += omega * dt
	# Quemar combustible: ↑ y ↓ se cancelan entre sí; el eje del thrust es
	# +1 con empuje normal y -1 con empuje inverso (flecha ↓)
	var eje_empuje := (1.0 if empuje else 0.0) - (1.0 if inverso else 0.0)
	quemando = eje_empuje != 0.0 and combustible > 0.0
	if quemando:
		var mdot := (EMPUJE_MAX * masa * G0) / (ISP * G0)  # = EMPUJE_MAX·masa/ISP
		combustible = max(0.0, combustible - mdot * dt)
		masa = M_SECO + combustible
	# Despegue de la plataforma: sólo el empuje normal lanza hacia afuera
	if en_plataforma:
		if eje_empuje > 0.0 and EMPUJE_MAX * G0 > gravedad_vec(pos).length():
			en_plataforma = false
		else:
			vel = Vector2.ZERO
			return
	# Gravedad total de los dos astros (vector, en el mundo)
	var g := gravedad_vec(pos)
	var rho := densidad_rel(h)
	var vmag := vel.length()
	# Arrastre opuesto a la velocidad (sólo donde hay atmósfera)
	var a_drag := Vector2.ZERO
	if vmag > 1e-6 and rho > 0.0:
		var d := 0.5 * rho * vmag * vmag * CD_A / masa
		a_drag = -d * vel / vmag
	# Empuje a lo largo del eje del cohete: dirección de mundo (sin a, -cos a).
	# Con el mundo girando en torno a la nave, en pantalla sale siempre hacia
	# el arriba de pantalla (pedido del propietario: empuje relativo a pantalla).
	var a_empuje := EMPUJE_MAX * G0 * eje_empuje if quemando else 0.0
	var a_thrust := Vector2(sin(angulo), -cos(angulo)) * a_empuje
	vel += (g + a_drag + a_thrust) * dt
	pos += vel * dt
	h = pos.length() - (R_JUEGO_T + MITAD_NAVE)
	# Contacto REAL con el disco lunar: entra en el círculo de radio
	# R_JUEGO_L+MITAD_NAVE centrado en la Luna ⇔ los pies tocan su superficie.
	# Pasar de lado NO acaba la partida: el pozo lunar curva la trayectoria y
	# la nave puede entrar en el disco en un paso siguiente (o caer a la Tierra).
	if fin == "":
		var c_l := centro_luna()
		var hacia_luna := pos - c_l
		if hacia_luna.length() <= R_JUEGO_L + MITAD_NAVE:
			tocar_suelo(hacia_luna if hacia_luna.length() > 1e-6 else Vector2(0.0, -1.0))
	# Tocar de nuevo la Tierra tras volar: aterrizar o chocar según la
	# suavidad del contacto (puede volver a aterrizar y despegar de nuevo)
	if h <= 0.0 and not en_plataforma and fin == "":
		var u: Vector2 = pos / max(pos.length(), 1e-6)  # «arriba» local = radial exterior
		if u == Vector2.ZERO:
			u = Vector2(0.0, -1.0)
		pos = u * (R_JUEGO_T + MITAD_NAVE)  # pies sobre el círculo dibujado
		var radial: float = vel.dot(u)        # >0 se aleja, <0 cae
		var tangencial: float = abs(vel.x * u.y - vel.y * u.x)
		vh_impacto = abs(radial)
		vx_impacto = tangencial
		angulo_impacto = acos(clamp(Vector2(sin(angulo), -cos(angulo)).dot(u), -1.0, 1.0))
		angulo = atan2(pos.x, -pos.y)  # patas hacia el centro de la Tierra
		omega = 0.0
		if abs(vh_impacto) <= V_CHOCAR and abs(vx_impacto) <= V_CHOCAR_X and abs(angulo_impacto) <= ANG_CHOCAR:
			# La Tierra NO es condición de victoria (sólo la Luna lo es):
			# aterrizar suavemente permite SEGUIR JUGANDO (despegar de nuevo
			# desde donde se haya aterrizado, venga de donde venga).
			vel = Vector2.ZERO
			en_plataforma = true
		else:
			fin = "chocado"
			motivo_fin = "cayó de nuevo a la Tierra"

func tocar_suelo(local_up := Vector2(0.0, -1.0)) -> void:
	## Contacto con la Luna: se juzga contra el «arriba» local radial (la
	## dirección que se aleja del centro del disco). Aterrizar con las patas
	## hacia el centro funciona venga de donde venga.
	var c_l := centro_luna()
	var u: Vector2 = pos - c_l
	if u.length() < 1e-6:
		u = Vector2(0.0, -1.0)
	u = u.normalized()
	pos = c_l + u * (R_JUEGO_L + MITAD_NAVE)  # pies sobre el disco lunar
	var radial: float = vel.dot(u)
	vh_impacto = abs(radial)
	vx_impacto = abs(vel.x * u.y - vel.y * u.x)
	# El morro de la nave (dirección -y local, rotada) vs el arriba local
	var u_nave := Vector2(sin(angulo), -cos(angulo))
	angulo_impacto = acos(clamp(u_nave.dot(local_up.normalized()), -1.0, 1.0))
	angulo = atan2(pos.x - c_l.x, -(pos.y - c_l.y))  # patas hacia el centro
	omega = 0.0
	vel = Vector2.ZERO
	en_plataforma = true
	# El contacto sólo ocurre dentro del disco lunar (ver paso()): aquí basta
	# con juzgar la suavidad: velocidad radial/tangencial lenta y nave derecha
	# (patas al centro; inclinación ≤ ANG_CHOCAR) = aterrizado.
	if abs(vh_impacto) <= V_CHOCAR and abs(vx_impacto) <= V_CHOCAR_X and abs(angulo_impacto) <= ANG_CHOCAR:
		fin = "aterrizado"
	else:
		fin = "chocado"
		if abs(vh_impacto) > V_CHOCAR:
			motivo_fin = "contra la Luna: %.1f m/s radiales" % vh_impacto
		elif abs(vx_impacto) > V_CHOCAR_X:
			motivo_fin = "deriva tangencial %.1f m/s" % vx_impacto
		else:
			motivo_fin = "inclinación excesiva: %.0f° al tocar" % rad_to_deg(abs(angulo_impacto))

## Altura de mundo comprimida (eje logarítmico, boceto 02). Desde FASE 10 la
## física 2D ya no la usa (el mundo es real), pero se conserva: la documenta
## y la prueban los tests.
static func mapa_altura(alt: float, hcomp := 25000.0) -> float:
	return hcomp * log(1.0 + max(0.0, alt) / hcomp)

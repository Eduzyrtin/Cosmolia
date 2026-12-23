class_name Caracter
extends RefCounted
## Lo que cada mundo tiene de suyo al acercarse y al tocar suelo (la clave
## `caracter` de Nivel.LISTA). Solo reglas: las usan la física y la línea de
## puntos, que así acierta también con esto; caracter_dibujo.gd lo pinta.
## La Luna no tiene nada, para aprender en ella; lo de Korvoth es su gravedad,
## y lo de Ulterion, el agujero negro de al lado.

const HIELO := "hielo"      # Kelvar-9: apenas hay roce
const GOMA := "goma"        # Nymbra: se rebota mucho
const AIRE := "aire"        # Zephyra: tiene atmósfera
const POLVO := "polvo"      # Vagar-7: amortigua el golpe
const VIENTO := "viento"    # Anulys: sopla de lado junto al suelo
const IMAN := "iman"        # Lyssara: las zonas con premio atraen
const GEISER := "geiser"    # Vyrm-88: chorros que empujan hacia arriba
const LATIDO := "latido"    # Kardya-12: su gravedad sube y baja
const JARDIN := "jardin"    # el último mundo: un poco de aire

## Al entrar en su campo, y en una palabra al elegir destino.
const TEXTO := {
	HIELO: "El suelo es de hielo: llega sin velocidad de lado, o resbalarás",
	GOMA: "El suelo es elástico: si tocas fuerte, rebotas",
	AIRE: "Aquí hay aire: frena la caída, pero no del todo",
	POLVO: "El suelo es polvo hondo: perdona los golpes",
	VIENTO: "Junto al suelo sopla viento: corrige la deriva",
	IMAN: "Las zonas con premio son imanes: tiran de ti",
	GEISER: "Los géiseres empujan hacia arriba: úsalos para frenar",
	LATIDO: "Su gravedad late: frena cuando afloje",
	JARDIN: "Aquí se respira. No hay prisa",
}
const CORTO := {HIELO: "suelo helado", GOMA: "suelo elástico", AIRE: "con aire", POLVO: "polvo hondo",
	VIENTO: "viento en el suelo", IMAN: "zonas magnéticas", GEISER: "géiseres", LATIDO: "gravedad que late", JARDIN: "un jardín"}

const TECHO := 1500.0       # m sobre el suelo a partir de los que ya no se nota nada
const H_AIRE := 320.0       # altura de escala de su aire
const ROCE_AIRE := {AIRE: 0.0020, JARDIN: 0.0030}  # frenada por (m/s)²
const FUERZA_VIENTO := 2.4  # m/s² junto al suelo
const H_VIENTO := 260.0
const FUERZA_IMAN := 3.8
const ALCANCE_IMAN := 420.0 # m por el suelo, y de altura
const CADA_GEISER := 9.0    # s entre el principio de un chorro y el del siguiente
const T_GEISER := 3.5       # y lo que dura
const FUERZA_GEISER := 17.0
const ALTO_GEISER := 280.0
const ANCHO_GEISER := 42.0  # m a cada lado
const N_GEISERES := 5
const CADA_LATIDO := 5.0    # s entre dos latidos
const FUERZA_LATIDO := 0.40 # lo que sube y baja, respecto a su gravedad
const COLCHON := 5.0        # m/s de más que perdona el polvo

## Aceleración que da el sitio a quien está en `p` con velocidad `v`.
static func empuja(a: Astro, p: Vector2, v: Vector2, t: float) -> Vector2:
	if a.caracter == "":
		return Vector2.ZERO
	var d := p - a.centro(t)
	var r := d.length()
	var alt := maxf(r - a.radio - FisicaCohete.MITAD_NAVE, 0.0)
	if alt > TECHO:
		return Vector2.ZERO
	var arriba := d / maxf(r, 1.0)
	var lado := Vector2(-arriba.y, arriba.x)  # hacia donde crece el ángulo
	match a.caracter:
		AIRE, JARDIN:
			var va := v - a.vel(t)
			return -va * minf(va.length() * float(ROCE_AIRE[a.caracter]) * exp(-alt / H_AIRE), 3.0)
		VIENTO:
			return lado * (a.sopla * FUERZA_VIENTO * exp(-alt / H_VIENTO))
		IMAN:
			var falta := INF
			for z in a.zonas:
				var x := angle_difference(d.angle(), z.x) * a.radio
				falta = x if absf(x) < absf(falta) else falta
			if absf(falta) > ALCANCE_IMAN or alt > ALCANCE_IMAN:
				return Vector2.ZERO
			var cerca := 1.0 - alt / ALCANCE_IMAN
			# tira del que se aparta y frena al que pasa: si no, oscilaría
			return lado * (FUERZA_IMAN * clampf(falta / 70.0, -1.0, 1.0) - (v - a.vel(t)).dot(lado) * 0.35) * cerca
		GEISER:
			for i in a.geiseres.size():
				var x := absf(angle_difference(d.angle(), a.geiseres[i])) * a.radio / ANCHO_GEISER
				if x < 1.0 and alt < ALTO_GEISER:
					return arriba * (FUERZA_GEISER * chorro(i, t) * (1.0 - x * x) * (1.0 - alt / ALTO_GEISER))
		LATIDO:
			return -arriba * (a.g * FUERZA_LATIDO * latido(t) * (1.0 - smoothstep(TECHO * 0.5, TECHO, alt)))
	return Vector2.ZERO

## De -1, cuando menos atrae, a 1, cuando más. De media, nada.
static func latido(t: float) -> float:
	return sin(TAU * t / CADA_LATIDO)

## Lo abierto que está un géiser, de 0 a 1. Van por turnos.
static func chorro(i: int, t: float) -> float:
	var f := fposmod(t + i * CADA_GEISER * 0.41, CADA_GEISER)
	return smoothstep(0.0, 0.4, f) * (1.0 - smoothstep(T_GEISER - 0.7, T_GEISER, f))

static func rebote(a: Astro) -> float:
	match a.caracter:
		GOMA: return 0.52
		POLVO: return 0.0
	return FisicaCohete.REBOTE

static func roce(a: Astro) -> float:
	return 0.10 if a.caracter == HIELO else FisicaCohete.ROCE

## Los sitios de los géiseres: repartidos, y lejos de las zonas con premio.
static func colocar_geiseres(a: Astro) -> void:
	var rnd := RandomNumberGenerator.new()  # aparte, para no cambiar el resto del sorteo
	rnd.seed = hash(a.crateres)
	var gira := rnd.randf() * TAU
	for i in N_GEISERES:
		var ang := wrapf(gira + TAU * (i + rnd.randf_range(-0.2, 0.2)) / N_GEISERES, -PI, PI)
		var libre := true
		for z in a.zonas:
			libre = libre and absf(angle_difference(ang, z.x)) * a.radio > z.y * 0.5 + ANCHO_GEISER
		if libre:
			a.geiseres.append(ang)

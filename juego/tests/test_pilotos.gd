extends SceneTree
## ¿Cuesta lo justo ganar? Pilotos imperfectos juegan muchas partidas:
## reaccionan tarde, apuntan mal y calculan mal la velocidad. Sirve para ajustar
## la dificultad con números y para que un cambio de física no la cambie sin
## querer. En el primer destino juegan todos; en los demás, el normal.
## Con menos pistas, lo que la línea no enseña lo calculan a ojo: con la
## gravedad de la Tierra mal medida y sin contar con las lunas.
## Uso: godot --headless --path . --script tests/test_pilotos.gd [-- PARTIDAS [DESTINO]]

const DT := 1.0 / 60.0
const TOPE := 400.0  # segundos por partida

## nombre: [retraso, cada cuánto decide, error de puntería (rad), error al
## calcular la velocidad, giros: 2 siempre, 1 solo hasta la Luna, 0 nunca]
const PILOTOS := {
	"normal": [0.25, 0.15, 0.06, 0.15, 2],
	"torpe": [0.45, 0.25, 0.14, 0.35, 2],
	"torpe confiado": [0.45, 0.25, 0.14, 0.35, 1],  # junto a la Luna se fía de la ayuda
	"solo apunta": [0.35, 0.20, 0.10, 0.25, 1],
	"nunca gira": [0.35, 0.20, 0.10, 0.25, 0],
	"a fondo": [0.35, 0.20, 0.10, -1.0, 0],  # no suelta el motor
}

const TODAS := Ajustes.TODAS
const JUSTAS := Ajustes.JUSTAS
const NINGUNA := Ajustes.NINGUNA

## [destino, piloto, fácil, pistas, % de éxito mínimo y máximo, nave (la clásica si
## no se dice) y si hay clima: viento, tormenta y lluvia a la vez]
const CASOS: Array[Array] = [
	[0, "normal", false, TODAS, 60, 92], [0, "torpe", false, TODAS, 8, 45], [0, "solo apunta", false, TODAS, 0, 10],
	[0, "nunca gira", false, TODAS, 0, 10], [0, "a fondo", false, TODAS, 0, 10],
	[0, "normal", true, TODAS, 90, 100], [0, "torpe confiado", true, TODAS, 40, 95], [0, "a fondo", true, TODAS, 0, 10],
	[0, "normal", false, JUSTAS, 45, 90], [0, "normal", false, NINGUNA, 20, 95],
	[0, "normal", true, JUSTAS, 80, 100], [0, "torpe confiado", true, JUSTAS, 30, 90],
	[1, "normal", false, JUSTAS, 35, 90], [2, "normal", false, JUSTAS, 35, 85], [3, "normal", false, JUSTAS, 35, 95],
	[4, "normal", false, JUSTAS, 25, 85], [5, "normal", false, JUSTAS, 25, 85], [6, "normal", false, JUSTAS, 25, 90],
	[0, "normal", false, JUSTAS, 45, 90, 1], [0, "normal", false, JUSTAS, 60, 97, 2], [0, "normal", false, JUSTAS, 40, 88, 3],
	[0, "normal", false, JUSTAS, 60, 97, 4], [0, "torpe", false, TODAS, 10, 55, 4], [0, "normal", false, JUSTAS, 45, 92, 0, true],
	[7, "normal", false, JUSTAS, 25, 90], [8, "normal", false, JUSTAS, 15, 75], [9, "normal", false, JUSTAS, 15, 80],
	[10, "normal", false, JUSTAS, 45, 97],
]

func _initialize() -> void:
	TranslationServer.set_locale("es")  # los textos se miran en español
	Idioma.aplicar()
	var args := OS.get_cmdline_user_args()
	var partidas := int(args[0]) if not args.is_empty() else 120
	var fallos := 0
	for caso in CASOS:
		if args.size() > 1 and int(args[1]) != caso[0]:
			continue
		var nave: int = caso[6] if caso.size() > 6 else 0
		FisicaCohete.equipar(Naves.LISTA[nave])
		FisicaCohete.dificultad(caso[2])
		var fines := {}
		var tiempos := 0.0
		var sobra := 0.0
		var ganadas := 0
		var golpes: Array[float] = []
		var estrellas := [0, 0, 0, 0]
		for i in partidas:
			var r := _jugar(caso[0], PILOTOS[caso[1]], i, caso[3], caso.size() > 7)
			fines[r[0]] = fines.get(r[0], 0) + 1
			if r[0] == "gana":
				ganadas += 1
				tiempos += r[1]
				sobra += r[2]
				golpes.append(r[3])
				estrellas[r[4]] += 1
		var pct := 100.0 * ganadas / partidas
		var bien: bool = pct >= caso[4] and pct <= caso[5]
		golpes.sort()
		fallos += 0 if bien else 1
		print("%s %-11s %s%-13s %-6s %-8s %-14s gana %3.0f %%  (%.0f s, combustible %.0f %%, toca a %.0f m/s, estrellas 1/2/3: %s)  %s" % [
			"OK   " if bien else "FALLO", Naves.LISTA[nave]["nombre"], "con clima " if caso.size() > 7 else "", Nivel.datos()["nombre"], "fácil" if caso[2] else "normal", Ajustes.PISTAS[caso[3]].to_lower(), caso[1],
			pct, tiempos / maxi(ganadas, 1), 100.0 * sobra / maxi(ganadas, 1),
			golpes[ganadas / 2] if ganadas > 0 else 0.0, estrellas.slice(1), fines])
	print("--- %s ---" % ("SIN FALLOS" if fallos == 0 else "%d FALLOS" % fallos))
	quit(1 if fallos > 0 else 0)

func _jugar(destino: int, p: Array, semilla: int, pistas: int, clima := false) -> Array:
	var rnd := RandomNumberGenerator.new()
	rnd.seed = 1000 + semilla
	Nivel.preparar(destino, rnd)
	var luna := Nivel.destino()
	var campo := luna.campo - luna.radio - luna.borde  # altura a la que manda la Luna
	var f := FisicaCohete.new()
	if clima:
		f.clima = Clima.new()
		f.clima.viento = rnd.randf_range(2.5, 4.5) * (1.0 if rnd.randf() < 0.5 else -1.0)
		f.clima.tormenta = rnd.randf_range(14.0, 26.0)
		f.clima.lluvia = 12.0
	var mira := rnd.randfn(0.0, p[2])
	var ojo := 1.0 + rnd.randf_range(-p[3], p[3])
	var prisa := rnd.randf_range(0.3, 0.65)
	var margen := rnd.randf_range(0.2, 1.0)
	var ve: float = [0.0, Trayectoria.JUSTO * 0.8, INF][pistas]  # al final ya casi no se ve
	var tanteo := maxf(1.0 + rnd.randfn(0.0, 0.25), 0.3)
	var retraso := int(p[0] / DT)
	var cada := int(p[1] / DT)
	var memoria: Array = []
	var empuje := false
	var giro := 0.0
	var subiendo := true
	var corta_en := INF
	var t := 0.0
	var n := 0
	while f.fin == "" and t < TOPE:
		memoria.append([f.pos, f.vel, f.angulo, f.omega, f.t])
		if n % cada == 0:
			var m: Array = memoria[maxi(0, memoria.size() - 1 - retraso)]
			var vista := 0.0 if clima and f.clima.a_ciegas(f.t) else ve
			var fuera: Vector2 = m[0] - luna.centro(m[4])
			var vel: Vector2 = m[1] - luna.vel(m[4])  # la que enseña el HUD
			var arriba := fuera.normalized()
			var alt := fuera.length() - luna.radio - FisicaCohete.MITAD_NAVE
			var v_cae := -vel.dot(arriba)
			var morro := arriba
			var peligro := f.amenaza() if p[4] > 0 and pistas > 0 else null
			var mas_giro := 1.0
			if alt > campo and peligro != null:
				# el aro naranja: se aparta de costado, hacia donde ya pasa más lejos
				var hacia := peligro.centro(f.t) - f.pos
				var relativa := f.vel - peligro.vel(f.t)
				var lado := relativa.orthogonal().normalized()
				if lado.dot(hacia) > 0.0:
					lado = -lado
				morro = (lado + relativa.normalized() * 0.5).normalized()
				empuje = absf(Vector2(sin(m[2]), -cos(m[2])).angle_to(morro)) < 0.7
				mas_giro = 0.5
			elif f.astro().agujero and _desvio(f, luna, vista, tanteo) != 0.0:
				# el agujero lo desvía: motor hacia fuera y hacia delante
				morro = (f.desde().normalized() * 1.3 + f.vel.normalized()).normalized()
				empuje = absf(Vector2(sin(m[2]), -cos(m[2])).angle_to(morro)) < 0.6
				mas_giro = 0.5
			elif alt > campo:
				# viaje: apuntar a la Luna y cortar cuando la inercia ya basta
				morro = (-arriba).rotated(mira)
				var corrige := _desvio(f, luna, vista, tanteo)
				if subiendo and f.h > 60.0:  # ve la línea y la lleva hacia la Luna
					mira = clampf(mira + signf(corrige) * minf(absf(corrige), 0.05), -0.9, 0.9)
				if not subiendo and (v_cae < 40.0 or (absf(corrige) > 0.004 and t > corta_en + 3.0)):
					subiendo = true  # la línea ya no llega: vuelve a empujar
					corta_en = INF
				if subiendo:
					if (corrige == 0.0 or v_cae > 700.0) and corta_en == INF:
						corta_en = t + margen
					if t >= corta_en:
						subiendo = false
				empuje = subiendo
				mas_giro = 0.5
			else:
				# llegada: el motor contra la marcha, y de pie al final
				subiendo = false
				corta_en = INF
				var lado := vel.dot(arriba.orthogonal())
				var ladeo := clampf(arriba.angle_to(-vel), -1.0, 1.0) if vel.length() > 40.0 and v_cae > 0.0 \
					else clampf(lado * 0.02, -0.5, 0.5)
				morro = arriba.rotated(ladeo + rnd.randfn(0.0, p[2]))
				var v_obj := 12.0 * minf(FisicaCohete.aguante, 1.0) ** 2 + sqrt(2.0 * (FisicaCohete.empuje_max - luna.g) * prisa * maxf(alt, 0.0))
				empuje = (v_cae * ojo > v_obj or absf(lado) * ojo > 10.0 + alt * 0.06) \
					and absf(Vector2(sin(m[2]), -cos(m[2])).angle_to(morro)) < 0.6
			# gira a toques: empieza si se ve torcida y suelta al enderezarse
			var err := wrapf(atan2(morro.x, -morro.y) - m[2] - m[3] * 0.4, -PI, PI)
			if absf(err) > 0.35 * mas_giro:
				giro = signf(err)
			elif absf(err) < 0.17 * mas_giro or signf(err) != giro:
				giro = 0.0
			if p[4] == 0 or alt < 15.0 or (alt < campo and p[4] == 1):
				giro = 0.0
		f.paso(DT, empuje or p[3] < 0.0, giro)
		n += 1
		t += DT
	var como := "gana" if f.fin == "aterrizado" else (
		"se queda en el aire" if f.fin == "" else f.motivo_fin.split(":")[0])
	return [como, t, f.combustible / FisicaCohete.M_COMB_INI, f.golpe, f.nota]

## Lo que se ve en la línea de puntos: 0 si acaba en la Luna; si no, hacia qué
## lado y cuánto (rad vistos desde la Tierra) se desvía de ella.
## Más allá de `vista` segundos la cuenta es a ojo.
func _desvio(f: FisicaCohete, luna: Astro, vista: float, tanteo: float) -> float:
	var p := f.pos
	var v := f.vel
	var t := f.t
	var cerca := INF
	var a := 0.0
	for i in 156:  # lo mismo que dura la línea del juego
		if t - f.t < vista:
			v += FisicaCohete.gravedad_vec(p, t) * 0.5
		else:
			v -= p * (FisicaCohete.G0 * FisicaCohete.R_JUEGO_T / p.length_squared() * tanteo * 0.5)
		p += v * 0.5
		t += 0.5
		var c := luna.centro(t)
		var d := p.distance_to(c)
		if d < luna.radio + Trayectoria.LLEGA:
			return 0.0
		if d < cerca:
			cerca = d
			a = p.angle_to(c)
		var m := FisicaCohete.astro_en(p, t)
		if p.distance_to(m.centro(t)) < m.radio:
			break
	return a if a != 0.0 else 0.001

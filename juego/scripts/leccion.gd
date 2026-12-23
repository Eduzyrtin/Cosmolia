class_name Leccion
extends RefCounted
## Un consejo para quien lleva varios vuelos seguidos sin llegar al mismo mundo:
## una frase con lo que ha pasado esta vez («frenaste 1,4 segundos tarde»). Mira
## cómo ha ido la bajada, apuntada diez veces por segundo.

const SEGUIDOS := 3         # fracasos seguidos hasta que habla
const CADA := 0.1
const TOPE := 900           # apuntes: los últimos noventa segundos
const POCO := 0.35          # s de retraso que ya no se cuentan

class Apunte:
	var t := 0.0
	var alto := 0.0
	var cae := 0.0          # m/s hacia el suelo
	var motor := 0.0        # qué parte del empuje va hacia arriba (-1..1)
	var quema := false

var _l: Array[Apunte] = []
var _de: Astro              # el astro del que son
var _lado := 0.0
var _ladeo := 0.0

func apuntar(f: FisicaCohete) -> void:
	if f.fin != "":
		return
	var a := f.astro()
	if a != _de or f.en_plataforma:
		_l.clear()
		_de = a
	var arriba := f.desde().normalized()
	var v := f.vel_rel()
	_lado = absf(v.cross(arriba))
	var morro := Vector2(sin(f.angulo), -cos(f.angulo))
	_ladeo = absf(morro.angle_to(arriba))
	if not _l.is_empty() and f.t < _l[-1].t + CADA:
		return
	var x := Apunte.new()
	x.t = f.t
	x.alto = f.altura(a)
	x.cae = -v.dot(arriba)
	x.quema = f.quemando
	x.motor = morro.dot(arriba) * (1.0 if f.adelante else -1.0) if f.quemando else 0.0
	_l.append(x)
	if _l.size() > TOPE:
		_l.pop_front()

## La frase de este final, o nada si no hay qué decir.
func decir(f: FisicaCohete) -> String:
	match f.fin:
		"tragado":
			return Idioma.t("Pasa más lejos de %s, o mucho más deprisa") % f.astro().titulo()
		"perdido":
			return Idioma.t("Suelta el motor antes: en el vacío se sigue igual sin gastar")
		"chocado":
			if not f.tocando:
				return Idioma.t("Apártate de lado en cuanto lo veas venir: frenar no basta")
			if FisicaCohete.pasa(f.golpe, FisicaCohete.tope_caida(f.astro())):
				return _deprisa(f)
			if FisicaCohete.pasa(_lado, FisicaCohete.v_chocar_x):
				return Idioma.t("Antes de bajar, inclínate contra la marcha y empuja hasta quitar la velocidad de lado")
			return Idioma.t("Llegaste con la nave inclinada %d°: enderézala antes de bajar") % roundi(rad_to_deg(_ladeo))
	return ""

func _deprisa(f: FisicaCohete) -> String:
	if f.vuelta and not f.astro().es_luna():
		return Idioma.t("Entra sin prisa en el aire: el paracaídas tarda un poco en abrirse")
	if f.combustible <= 0.0:
		return Idioma.t("No te quedó combustible para frenar: gasta menos al salir")
	# el último momento en que, empujando sin parar, aún se habría llegado despacio
	var frena := maxf(FisicaCohete.empuje_max - f.astro().g, 1.0)
	var aun := -1
	for i in _l.size():
		if _l[i].cae > 0.0 and (_l[i].cae * _l[i].cae - pow(FisicaCohete.v_suave, 2.0)) / (2.0 * frena) <= _l[i].alto:
			aun = i
	if aun < 0:
		return Idioma.t("Llegabas demasiado deprisa: empieza a frenar mucho antes")
	var antes := 0   # apuntes frenando justo antes: iba bien, y lo dejó
	for i in range(maxi(aun - 60, 0), aun):
		antes += int(_l[i].motor > 0.75 and _l[i].cae > 0.0)
	if antes > 4:
		return Idioma.t("Soltaste el motor demasiado pronto: sigue frenando hasta tocar")
	var empieza := -1
	var torcido := 0
	var quema := 0
	for i in range(aun, _l.size()):
		quema += int(_l[i].quema)
		torcido += int(_l[i].quema and _l[i].motor < 0.75)
		if empieza < 0 and _l[i].motor > 0.3:
			empieza = i
	if quema > 0 and torcido * 2 > quema:
		return Idioma.t("Empujaste con la nave torcida: gira primero hasta tener el suelo debajo")
	if empieza < 0:
		return Idioma.t("No llegaste a frenar: tenías que empezar a unos %d m del suelo") % (roundi(maxf(_l[aun].alto, 10.0) / 10.0) * 10)
	var tarde := _l[empieza].t - _l[aun].t
	if tarde > POCO:
		return Idioma.t("Frenaste %s segundos tarde") % Idioma.decimal("%.1f" % tarde)
	if (_l.size() - aun) - quema > 5:
		return Idioma.t("Soltaste el motor demasiado pronto: sigue frenando hasta tocar")
	return Idioma.t("Por muy poco: empieza a frenar medio segundo antes")

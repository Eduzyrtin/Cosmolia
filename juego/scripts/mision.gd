extends Node2D
## La misión: une física, mundo pintado, HUD, sonido y estados (juego, pausa,
## fin). La física es el plano 2D de FisicaCohete; mundo.gd decide cómo se ve.
##
## Cuánto se le dice al jugador lo deciden las pistas (Ajustes.pistas): con
## NINGUNA solo se avisa de que no queda combustible; con JUSTAS, también del
## peligro; con TODAS, además, de cuándo soltar el motor. Jugar con menos
## multiplica los puntos, y cuenta la mayor ayuda usada en la partida.
##
## Encima puede llevar una misión (Encargo), ser el reto del día (Reto) y volar
## con el fantasma del mejor vuelo (Fantasma), que obliga a repetir su sorteo.
## Con Tutorial.activo es el vuelo de prácticas: guía paso a paso y no puntúa.
## Lo que pasa se queda: la bandera, el cráter y la carga (Recuerdos), y una foto
## de cada llegada (Album).
## De paseo (Ajustes.paseando) no hay puntos, ni récords, ni logros.
## Con Viaje.activo es una etapa del viaje largo: sale de donde acabó la anterior.

const EMPEZAR := "empezar"   # para _ir_a: repetir desde el principio
const FOTO := 2.2            # segundos entre posarse y la foto del álbum: con la bandera ya puesta
const CADA_ALERTA := 0.55  # segundos entre pitidos mientras dura el peligro

var _cohete: Cohete
var _mundo: Mundo
var _hud: Hud
var _overlay: CanvasLayer
var _estado := "juego"  # juego | pausa | fin | repite
var _ayuda := 0         # la mayor ayuda (Ajustes.pistas) usada en la partida
var _t_ida := 0.0       # segundos de vuelo hasta alunizar
var _paradas := 0       # lunas de paso ya celebradas
var _leyendo := -1.0    # hasta cuándo esperan los consejos: hay algo mejor que leer
var _dichos := {}       # consejos que ya han salido en esta partida
var _repostajes := 0
var _primera: Button    # la opción que se elegirá en la pantalla final
var _pita_en := 0.0
var _quemaba := false
var _abierto := false   # el paracaídas ya ha sonado
var _clave := ""        # con qué nombre se guardan el récord y el fantasma
var _vuelo := Fantasma.new()   # este, por si acaba siendo el mejor
var _rollo := Repeticion.new()  # los últimos segundos, para verlos despacio
var _moviola: Moviola
var _despedida: Final
var _logros := Logros.new()
var _leccion := Leccion.new()    # cómo ha ido la bajada, por si hay que dar un consejo
var _tutor: Tutorial    # quien guía en el vuelo de prácticas
var _mandos: Mandos     # los táctiles, si los hay

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Entrada.soltar()
	var reto := not Reto.actual.is_empty()
	_clave = Reto.clave(Reto.actual["dia"]) if reto else str(Nivel.datos()["nombre"])
	var postal := not Postal.actual.is_empty()
	var rival: Fantasma = Postal.actual["fantasma"] if postal else Fantasma.cargar(_clave_vuelo()) if (reto or Ajustes.fantasma) and not Tutorial.activo and not Viaje.activo and not Ajustes.paseando() else null
	Nivel.nueva_partida(rival.semilla if rival != null else 0)
	_vuelo.semilla = Nivel.semilla
	_vuelo.nave = Ajustes.nave
	_mundo = Mundo.new()
	add_child(_mundo)
	if rival != null and rival.semilla == Nivel.semilla:
		_mundo.poner_fantasma(rival)
	_cohete = Cohete.new()
	# la raíz sigue viva en pausa (HUD y teclas); la nave no
	_cohete.process_mode = Node.PROCESS_MODE_PAUSABLE
	_mundo.poner_nave(_cohete)
	add_child(Pelicula.capa())
	_hud = Hud.new()
	add_child(_hud)
	_ayuda = Ajustes.pistas
	_cohete.fisica.bono = Ajustes.PISTAS_BONO[_ayuda]
	_cohete.fisica.encargo = Nivel.encargo
	_cohete.fisica.llenar(Reto.DEPOSITO if Reto.tiene("deposito") else 1.0)
	_cohete.fisica.sin_inverso = Reto.tiene("inverso")
	if Viaje.activo:
		_cohete.fisica.repuesto = Viaje.da_luna()
		if not Viaje.salida.is_empty():
			_cohete.fisica.colocar(Viaje.salida)
	_poner_clima(reto)
	Sonido.tono(Nivel.n)
	Sonido.agachar(1.0)
	var tactil := DisplayServer.is_touchscreen_available()
	const LINEAS: Array[String] = ["Sin pistas: guíate por los números",
		"La línea de puntos enseña los próximos segundos", "Lleva la línea de puntos hasta el destino"]
	var lineas := PackedStringArray([Nivel.nombre(), Idioma.t(Nivel.datos()["texto"])])
	var que := Nivel.encargo.tipo
	if reto:
		lineas[0] = "%s: %s" % [Idioma.t("RETO DEL DÍA"), lineas[0]]
		var c := Reto.CONDICIONES[Reto.actual["condicion"]]
		if c["clave"] != "":
			lineas[1] = "%s: %s" % [Idioma.t(c["nombre"]), Idioma.t(c["texto"])]
	elif not Paisaje.en_la_tierra():
		lineas[0] = "%s  →  %s" % [Nivel.astros[0].titulo(), lineas[0]]
	if postal:
		lineas[0] = "%s: %s" % [Idioma.t("POSTAL"), lineas[0]]
		lineas[1] = Idioma.t("La nave transparente es la de quien te la mandó: tardó %s s") % Hud.coma(Postal.actual["segundos"], 1)
	if Viaje.activo:
		lineas[0] = "%s: %s" % [Idioma.t("MUNDO %d") % (Viaje.etapa + 1), lineas[0]]
		lineas[1] = Idioma.t("cada luna de paso da un %d %% de depósito, una sola vez") % roundi(100.0 * Viaje.da_luna())
	if que != Encargo.LIBRE:
		lineas.append("%s: %s" % [Encargo.nombre(que), Encargo.texto(que)])
	if _cohete.fisica.clima != null and _cohete.fisica.clima.viento != 0.0:
		lineas.append(Idioma.t("Hoy hace viento: inclínate un poco contra él al despegar"))
	if Nivel.de_noche():
		lineas.append(Idioma.t("Es de noche: guíate por tu foco y por las luces del suelo"))
	if Viaje.etapa == 0 or not Viaje.activo:
		lineas.append(UiEstilo.controles())
	lineas.append(Idioma.t("De paseo: ni puntos ni choques, y el combustible no se acaba") if Ajustes.paseando() else Idioma.t(LINEAS[Ajustes.pistas]))
	if Tutorial.activo:
		_tutor = Tutorial.new()
	else:
		_hud.aviso("\n".join(lineas), 5.5 if que == Encargo.LIBRE else 7.5)
	if tactil:
		_mandos = Mandos.new()
		add_child(_mandos)
	_refrescar(0.0)

## El tiempo que hace. Quien aún no ha llegado a ningún sitio ya tiene bastante.
func _poner_clima(reto: bool) -> void:
	var c := Nivel.clima
	if reto or c == null or not (Viaje.activo or not Postal.actual.is_empty() or Progreso.estrellas() > 0):
		return
	if Ajustes.pistas == Ajustes.NINGUNA:
		c.tormenta = INF  # no hay nada que apagar
	if c.hay():
		_cohete.fisica.clima = c
		_mundo.poner_clima(c)

func _exit_tree() -> void:
	Sonido.callar()
	Pasajero.calma()
	if _estado != "fin" and _estado != "repite" and _cohete != null and _cohete.fisica.t > Diario.MINIMO:
		_anotar()  # se deja a medias

func _anotar() -> void:
	Diario.apuntar(Diario.de(_cohete.fisica, Diario.modo(), _ayuda))

## El botón Atrás de Android: pausa, o sigue si ya lo estaba; con el resultado
## en pantalla, vuelve al menú.
func _notification(que: int) -> void:
	if que == NOTIFICATION_WM_GO_BACK_REQUEST:
		_atras.call_deferred()  # durante el aviso no se pueden cambiar los nodos

func _atras() -> void:
	if _estado == "repite":
		_moviola.cerrar()
	elif _estado != "fin":
		Entrada.pulsar_pausa()
	elif is_instance_valid(_despedida):
		_despedida.cerrar()
	elif _overlay != null:
		_ir_a("res://scenes/menu.tscn")

func _process(dt: float) -> void:
	if Entrada.consume_reintentar():
		_ir_a(EMPEZAR)
		return
	if Entrada.consume_atras() and _estado != "juego":  # en el mando de consola
		_atras()
		return
	if Entrada.consume_suelto() and _estado == "juego":
		_pausar(true)
	if _estado == "repite":  # el mundo lo mueve la moviola
		if Entrada.consume_pausa():
			_moviola.cerrar()
		return
	if Entrada.consume_pausa() and _estado != "fin":
		_pausar(_estado == "juego")
	if Entrada.consume_avance() and _estado == "juego" and _tutor == null:
		_cohete.avanza = not _cohete.avanza and _cohete.fisica.puede_avanzar()
	_refrescar(0.0 if get_tree().paused else dt)
	if _estado == "juego" and _cohete.fisica.fin != "":
		_estado = "fin"
		_cohete.apagar()
		_anotar()
		Sonido.callar()
		_hud.alerta("")
		_hud.aviso("", 0.0)
		_hud.guia()
		if _mandos != null:
			_mandos.senalar([])
		# un momento para ver la explosión, o la bandera, antes del resultado
		var espera := 1.1
		if _cohete.fisica.fin == "aterrizado":
			espera = 0.8
			if not _cohete.fisica.vuelta:
				espera = 2.6
				_t_ida = _cohete.fisica.t
				_celebrar(_cohete.fisica)
				_retratar()
		else:
			_dejar_crater(_cohete.fisica)
			Sonido.ambiente(0.0, 0.3, 0.0, 0.25)
		get_tree().create_timer(espera).timeout.connect(_final if _cohete.fisica.fin == "aterrizado" and Nivel.n == Nivel.SECRETO and not _cohete.fisica.vuelta else _fin)

## La bandera, que se queda para otros vuelos.
func _celebrar(f: FisicaCohete) -> void:
	_mundo.celebrar(f.astro(), f.desde())
	Pasajero.contento = f.nota == 3
	if not Tutorial.activo:
		Banderas.clavar(f.astro(), f.desde())
	if f.encargo.tipo == Encargo.CARGA and f.encargo.estado == Encargo.CUMPLIDO and f.astro() == Nivel.destino():
		Recuerdos.dejar(f.astro(), f.desde(), Recuerdos.CARGA, 1.0)
		_mundo.recordar(f.astro())
	if Nivel.de_noche() and f.astro() == Nivel.destino():
		Records.apuntar_noche(Nivel.datos()["nombre"])

## Donde se choca queda un hoyo, tanto más grande cuanto más fuerte.
func _dejar_crater(f: FisicaCohete) -> void:
	if f.fin != "chocado" or not f.tocando or not f.astro().es_luna() or Tutorial.activo:
		return
	Recuerdos.dejar(f.astro(), f.desde(), Recuerdos.CRATER, clampf(6.0 + f.golpe * 0.14, 8.0, 22.0))
	_mundo.recordar(f.astro())

## La foto para el álbum: se saca sola.
func _retratar() -> void:
	if Tutorial.activo:
		return
	var n := Nivel.n
	await get_tree().create_timer(FOTO).timeout
	if _estado != "fin" or not is_inside_tree():
		return
	var img := await Album.retratar(self, _mundo.a_pixeles(_cohete.fisica.pos))
	if img != null:
		Album.guardar(img, n)

## El último mundo tiene su despedida antes del resultado.
func _final() -> void:
	var f := Final.new()
	_hud.visible = false
	Sonido.ambiente(0.2, 1.0, 0.0, 1.0)
	f.acabado.connect(_fin)
	_despedida = f
	add_child(f)
	if _mandos != null:
		_mandos.mostrar(false)

func _refrescar(dt: float) -> void:
	var f := _cohete.fisica
	var v := _cohete.vista()
	var pos := Vector2(v.x, v.y)
	_mundo.actualizar(pos, f.vel, v.z, _cohete.t_vista)
	if dt > 0.0:
		_mundo.soltar_estela(dt, pos, f.vel_rel(), v.z, _cohete.sentido, f.altura())
		_mundo.trayectoria.actualizar(dt, f)
		_vuelo.apuntar(f)
		_rollo.apuntar(f)
		_leccion.apuntar(f)
		_polvo(f)
		if _estado == "juego":
			if _tutor != null:
				_ensenar(f)
			else:
				_consejos(dt, f)
			_sonar(f)
	if dt > 0.0 and _estado == "juego" and _tutor == null and not Ajustes.paseando():
		_logrado(_logros.mirar(f))
	if _estado == "juego" and Ajustes.pasajero > 0:
		Pasajero.sentir(f, dt)
	_hud.puede_avanzar = _estado == "juego" and _tutor == null and f.puede_avanzar()
	_hud.avanza = _cohete.avanza
	_hud.actualizar(f, _mundo)

func _sonar(f: FisicaCohete) -> void:
	Sonido.vuelo(1.0 if f.quemando else 0.0, FisicaCohete.densidad_rel(f.h), f.vel.length())
	if f.quemando and not _quemaba:
		Sonido.vibrar(45, 0.35)
	if Mando.usando and Ajustes.vibracion:
		Mando.ronronear(Mando.cual, f.quemando)
	_quemaba = f.quemando
	if f.paracaidas > 0.0 and not _abierto:
		Sonido.tocar("paracaidas")
	_abierto = f.paracaidas > 0.0
	# música: el suelo, casi nada en medio del vacío, y vuelve a crecer al
	# acercarse a donde se va, con un pulso al final
	var lejos := smoothstep(900.0, 6000.0, f.h)
	var cerca := 0.0
	if f.astro() == f.destino() and not f.vuelta:
		cerca = 1.0 - smoothstep(600.0, maxf(f.astro().campo - f.astro().radio, 1800.0), f.altura())
	var vacio := lejos * (1.0 - cerca)
	var pulso := 0.0
	if f.astro() == f.destino() and not f.en_plataforma and (f.vuelta or f.en_campo_lunar()):
		pulso = 1.0 - smoothstep(500.0, 3200.0, f.altura())
	elif f.astro().agujero:
		var a := f.astro()
		pulso = 1.0 - smoothstep(FisicaCohete.sin_retorno(a), a.campo, f.desde().length())
	Sonido.ambiente(maxf(1.0 - lejos, 0.9 * cerca), minf(lejos, 0.5 * vacio + 0.6 * cerca) * (1.0 - 0.45 * pulso), pulso, lerpf(1.0, 0.16, vacio))
	Sonido.agachar(0.6 if f.quemando else 1.0)

func _polvo(f: FisicaCohete) -> void:
	if f.polvo <= 3.0:
		return
	var arriba := f.desde().normalized()
	var explota := f.fin == "chocado"
	_mundo.levantar_polvo(f.pos if explota else f.pos - arriba * FisicaCohete.MITAD_NAVE,
		arriba, f.polvo, explota)
	if explota:
		Sonido.tocar("choque")
		Sonido.vibrar(450, 1.0)
	else:
		var fuerza := clampf(f.polvo / 35.0, 0.12, 1.0)
		Sonido.tocar("golpe", fuerza, 1.25 - 0.35 * fuerza)
		Sonido.vibrar(int(40.0 + 140.0 * fuerza), 0.25 + 0.6 * fuerza)
	f.polvo = 0.0

## El consejo del tutorial: el paso, qué hacer y el mando, que en una táctil
## late en su sitio y con teclado sale bajo el texto.
func _ensenar(f: FisicaCohete) -> void:
	const MANDO := {"izq": 0, "der": 1, "arriba": 3}
	const TECLA := {"izq": "←", "der": "→", "arriba": "↑"}
	var toca := _mandos != null and _mandos.visible
	var antes := _tutor.paso
	_tutor.mirar(f, _mundo.trayectoria)
	var signos := PackedStringArray()
	var cuales: Array[int] = []
	for pide in _tutor.mandos:
		signos.append(Mandos.SIGNOS[MANDO[pide]] if toca or (Mando.usando and pide != "arriba") else (Mando.boton("empuja") if Mando.usando else str(TECLA[pide])))
		cuales.append(MANDO[pide])
	_hud.guia(Idioma.t("PASO %d DE %d  ·  %s") % [_tutor.paso + 1, Tutorial.PASOS.size(), Idioma.t(Tutorial.PASOS[_tutor.paso])],
		_tutor.texto.replace("%s", "" if signos.is_empty() else signos[0]), "" if toca else "  ".join(signos))
	if _mandos != null:
		_mandos.senalar(cuales)
	_hud.alerta(Idioma.t("SIN COMBUSTIBLE") if f.combustible <= 0.0 else "")
	if _tutor.paso > antes:
		Sonido.tocar("estrella", 0.5, 1.0 + 0.12 * _tutor.paso)

## Lo que va pasando con la misión.
func _contar(f: FisicaCohete) -> void:
	var e := f.encargo
	var que := e.novedad
	e.novedad = ""
	match que:
		"satelite":
			_mundo.obstaculos.suelto = e.satelite
			Sonido.tocar("deposito")
			_hud.aviso(Idioma.t("Satélite en órbita\nAhora pósate en %s") % f.destino().titulo(), 4.0)
		"a bordo":
			Sonido.tocar("deposito")
		"fallido":
			if f.fin == "":
				Sonido.tocar("perdida")
				_hud.aviso(Idioma.t("MISIÓN FALLIDA: %s\nEl viaje sigue") % e.motivo, 4.0)

## Lo que un jugador nuevo necesita saber, justo cuando le hace falta.
func _consejos(dt: float, f: FisicaCohete) -> void:
	var tr := _mundo.trayectoria
	var alerta := ""
	_contar_clima(f)
	var ciega := f.clima != null and f.clima.a_ciegas(f.t)
	var avisa := Ajustes.pistas != Ajustes.NINGUNA and not ciega
	var amenaza := f.amenaza() if avisa and not f.en_plataforma else null
	if _mundo.obstaculos != null:
		_mundo.obstaculos.amenaza = amenaza
	if amenaza != null:
		alerta = Idioma.t("¡ESQUIVA!")
	elif avisa and f.cae_al_pozo():
		alerta = Idioma.t("¡SAL DE AQUÍ!")
	elif avisa and f.freno() > 0.55 and f.combustible > 0.0 and not FisicaCohete.paseo:
		alerta = Idioma.t("¡FRENA!")
	var urge := alerta != ""
	if not urge and f.combustible <= 0.0 and not f.en_plataforma:
		alerta = Idioma.t("SIN COMBUSTIBLE")
	_hud.alerta(alerta)
	_pita_en -= dt
	if urge and _pita_en <= 0.0:
		_pita_en = CADA_ALERTA
		Sonido.tocar("alerta", 0.6, 1.19 if amenaza != null else 1.0)
	_contar(f)
	_mirar_hallazgo(f)
	if f.repostajes > _repostajes:
		_repostajes = f.repostajes
		Sonido.tocar("deposito")
		if f.visitadas.size() > _paradas:
			_paradas = f.visitadas.size()
			_celebrar(f)
			if FisicaCohete.paseo:
				_hud.aviso(Idioma.t("Has pisado %s") % f.astro().titulo(), 3.0)
				return
			_hud.aviso((Idioma.t("Has pisado %s: +100 puntos") % f.astro().titulo()) + "\n"
				+ (Idioma.t("Depósito lleno") if f.repuesto < 0.0 else Idioma.t("Depósito al %d %%") % floori(100.0 * f.combustible / FisicaCohete.M_COMB_INI))
				+ ("  ·  " + Idioma.t("correo a bordo") if f.encargo.tipo == Encargo.CORREO else ""), 3.5)
		elif not FisicaCohete.paseo:
			_hud.aviso(Idioma.t("Depósito lleno"), 2.5)
	if not avisa:
		return
	var aqui := f.astro()
	if f.vuelta:
		_consejos_vuelta(f)
	elif aqui.agujero:
		_una_vez("agujero", Idioma.t("%s es un agujero negro: no hay dónde posarse.\nEmpuja hacia fuera, o pasa deprisa") % aqui.titulo())
	elif aqui == f.destino():
		# lo que ese mundo tiene de suyo o, si no tiene nada, lo de las zonas
		var ademas := Idioma.t("×2, ×3 y ×5 son zonas que multiplican los puntos") if not FisicaCohete.paseo else ""
		if aqui.caracter != "":
			ademas = Idioma.t(Caracter.TEXTO[aqui.caracter])
		_una_vez("campo", ("%s %s\n%s" % [Idioma.t("%s ya te atrae.") % aqui.titulo(),
			Idioma.t("Empuja para frenar") if FisicaCohete.facil else Idioma.t("Gira hasta tener el suelo debajo y frena"),
			ademas]).strip_edges(), 5.5)
		if f.encargo.tipo == Encargo.SATELITE and f.encargo.estado == Encargo.PENDIENTE:
			_una_vez("soltar", Idioma.t("Pasa de lado y frena lo justo para dar vueltas a %s\nsin tocarla. Suelta el motor 3 segundos") % aqui.titulo())
		elif f.en_orbita_lunar():
			_una_vez("orbita", Idioma.t("Estás en órbita. Empuja en contra de la marcha\npara bajar"))
	elif aqui == f.origen:
		pass  # acaba de salir de ahí
	elif FisicaCohete.paseo:
		pass  # lo demás va de combustible y de puntos
	elif aqui.es_luna() and Viaje.activo:
		if not f.en_plataforma:
			_una_vez("escala", Idioma.t("%s te atrae: pósate ahí para repostar,\no sigue si te sobra combustible") % aqui.titulo())
	elif aqui.es_luna():
		if not f.en_plataforma:
			_una_vez("escala", Idioma.t("%s te desvía: corrige el rumbo, o pósate ahí\npara llenar el depósito y sumar 100 puntos") % aqui.titulo())
	elif f.quemando and tr.llega and Ajustes.pistas == Ajustes.TODAS:
		_una_vez("llegas", Idioma.t("Ya llegas: suelta el motor"))
	elif tr.toca == aqui and not f.quemando and not Viaje.activo and f.h > 300.0 and f.caida_libre() > 0.0:
		_una_vez("caes", Paisaje.texto("La Tierra te atrae: vuelve a empujar\no pósate para llenar el depósito", "%s te atrae: vuelve a empujar\no pósate para llenar el depósito"))

func _consejos_vuelta(f: FisicaCohete) -> void:
	if f.en_plataforma:
		return
	if not f.en_campo_lunar():
		_una_vez("cae a casa", Paisaje.texto("La Tierra te atrae: déjate caer, o empuja hacia ella\nsi te sobra combustible. El aire frenará la caída",
			"%s te atrae: déjate caer, o empuja hacia allí\nsi te sobra combustible. El aire frenará la caída"))
	if f.paracaidas > 0.0:
		_una_vez("paracaidas", Idioma.t("Paracaídas abierto. Frena un poco al llegar al suelo"))

func _una_vez(clave: String, texto: String, durar := 4.0) -> void:
	if not _dichos.has(clave) and _cohete.fisica.t > _leyendo:
		_dichos[clave] = true
		_hud.aviso(texto, durar)

## Lo raro que hay a veces por el camino: al verlo, pica; al acercarse, queda
## en el cuaderno.
func _mirar_hallazgo(f: FisicaCohete) -> void:
	var h := Nivel.hallazgo
	if h == null:
		return
	if h.mirar(f):
		var nuevo := Records.apuntar_hallazgo(h.clave)
		var texto := Hallazgo.nombre(h.clave)
		for d in Hallazgo.LISTA:
			if d["clave"] == h.clave:
				texto += "\n" + Idioma.t(d["texto"])
		if nuevo:
			texto += "  ·  " + Idioma.t("en el cuaderno, %d de %d") % [Hallazgo.cuantos(), Hallazgo.LISTA.size()]
			Sonido.tocar("estrella", 0.8, 0.75)
			var quien := Pasajero.de(h.clave)
			if quien > 0:
				Ajustes.pasajero = quien
				Ajustes.guardar()
				texto += "\n%s: %s" % [Idioma.t("Alguien se ha colado a bordo"), Idioma.t(Pasajero.LISTA[quien]["nombre"])]
		Sonido.tocar("deposito", 0.6, 1.3)
		_hud.aviso(texto, 5.0)
		_leyendo = f.t + 4.0
	elif not h.visto and _mundo.hallazgo_px() != Vector3.ZERO and not Records.hallazgo(h.clave):
		_una_vez("hallazgo", Idioma.t("¿Qué es eso?\nPasa cerca para verlo"), 3.0)

## Lo que trae el tiempo.
func _contar_clima(f: FisicaCohete) -> void:
	if f.clima == null:
		return
	for que in f.clima.novedades:
		match que:
			"tormenta":
				_hud.aviso(Idioma.t("¡TORMENTA SOLAR!\nLa línea y los avisos se apagan %d segundos") % int(Clima.T_TORMENTA), 4.0)
				_mundo.destellar(0.35)
				Sonido.tocar("alerta", 0.5, 0.7)
			"despejado":
				_hud.aviso(Idioma.t("La tormenta ha pasado"), 2.0)
			"lluvia":
				_hud.aviso(Idioma.t("¡LLUVIA DE ESTRELLAS!\nCada una que caces suma %d puntos") % Clima.PREMIO, 4.0)
				Sonido.tocar("estrella", 0.5, 0.75)
			"cazada":
				Sonido.tocar("estrella", 0.7, 1.0 + 0.09 * f.clima.cazadas)
				Sonido.vibrar(30, 0.3)
	f.clima.novedades.clear()

## Un logro en pleno vuelo; los del final salen con el resultado.
func _logrado(claves: PackedStringArray) -> void:
	for clave in claves:
		_hud.aviso("%s\n%s" % [Idioma.t("LOGRO CONSEGUIDO"), Logros.nombre(clave)], 3.5)
		Sonido.tocar("estrella", 0.9, 1.8)

## Cambia de escena sin dejar el árbol en pausa. Vacío = repetir la misión.
func _ir_a(escena: String) -> void:
	get_tree().paused = false
	if escena == EMPEZAR:
		if Viaje.activo:
			Viaje.empezar()  # el viaje largo no se repite por etapas
		escena = ""
	if escena == "":
		get_tree().reload_current_scene()
	else:
		get_tree().change_scene_to_file(escena)

func _siguiente() -> void:
	Nivel.n = Nivel.siguiente()
	Nivel.elegido = Encargo.LIBRE
	_ir_a("")

## Otro intento de la misión sin acabar el viaje.
func _seguir() -> void:
	_reanudar()
	_cohete.fisica.seguir()
	_hud.aviso(Idioma.t("Despega y %s") % _que_falta(), 4.0)

func _reanudar() -> void:
	_cerrar_overlay()
	_hud.visible = true
	Entrada.soltar()
	_cohete.reanudar()
	_estado = "juego"

func _que_falta() -> String:
	var f := _cohete.fisica
	match f.encargo.tipo:
		Encargo.CORREO: return Idioma.t("recoge el correo que falta")
		Encargo.SATELITE: return Idioma.t("pon el satélite en órbita")
	var d := f.encargo.distancia(f)
	return (Idioma.t("pósate más cerca: la baliza está a %d m, hacia la %s") if f.encargo.tipo == Encargo.RESCATE
		else Idioma.t("pósate más cerca: los cristales están a %d m, hacia la %s")) % [
		roundi(absf(d)), Idioma.t("derecha") if d > 0.0 else Idioma.t("izquierda")]

## Sigue la misma partida, ahora hacia el planeta de salida.
func _volver() -> void:
	_reanudar()
	_cohete.fisica.volver()
	var de := _cohete.fisica.astro().titulo()
	_hud.aviso(Idioma.t("VUELTA A LA TIERRA\nDespega con lo que queda en el depósito\ny sal del campo de %s") % de if Paisaje.en_la_tierra()
		else Idioma.t("VUELTA A %s\nDespega con lo que queda en el depósito\ny sal del campo de %s") % [Nivel.astros[0].titulo(), de], 5.0)

func _pausar(si: bool) -> void:
	_estado = "pausa" if si else "juego"
	get_tree().paused = si
	_hud.callado = si
	_hud.visible = not si
	if not si:
		_cerrar_overlay()
		return
	Sonido.callar()
	Sonido.agachar(0.4)
	_cohete.avanza = false
	var caja := _abrir_overlay()
	var u := UiEstilo.escala(get_viewport_rect().size)
	caja.add_child(UiEstilo.etiqueta(Idioma.t("PAUSA"), 40.0 * u, UiEstilo.TEXTO, 300))
	UiEstilo.aire(caja, 6.0 * u)
	_opcion(caja, Idioma.t("CONTINUAR"), func() -> void: Entrada.pulsar_pausa()).grab_focus()
	_opcion(caja, Idioma.t("EMPEZAR DE NUEVO") if Viaje.activo else Idioma.t("REINTENTAR"), _ir_a.bind(EMPEZAR))
	var menu := _opcion(caja, Idioma.t("MENÚ"), _ir_a.bind("res://scenes/menu.tscn"))
	UiEstilo.aire(caja, 10.0 * u)
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", int(8.0 * u))
	caja.add_child(fila)
	if not Reto.tiene("pistas") and not Tutorial.activo:
		_conmutar(fila, func() -> String: return Idioma.t("PISTAS: %s") % Idioma.t(Ajustes.PISTAS[Ajustes.pistas]), func() -> void:
			Ajustes.pistas = (Ajustes.pistas + 1) % Ajustes.PISTAS.size()
			# para los puntos vale la mayor ayuda que se haya tenido
			_ayuda = maxi(_ayuda, Ajustes.pistas)
			_cohete.fisica.bono = Ajustes.PISTAS_BONO[_ayuda])
	_conmutar(fila, func() -> String: return Idioma.t("SONIDO: %s") % Idioma.si_no(Ajustes.sonido),
		func() -> void: Ajustes.sonido = not Ajustes.sonido)
	_conmutar(fila, func() -> String: return Idioma.t("MÚSICA: %s") % Idioma.si_no(Ajustes.musica),
		func() -> void: Ajustes.musica = not Ajustes.musica)
	menu.focus_neighbor_bottom = fila.get_child(0).get_path()
	for b: Control in fila.get_children():
		b.focus_neighbor_top = menu.get_path()

## Opción que cambia un ajuste y lo guarda.
func _conmutar(caja: Control, texto: Callable, cambia: Callable) -> void:
	var u := UiEstilo.escala(get_viewport_rect().size)
	var b := Valor.new(texto.call(), 17.0 * u, 150.0 * u)
	b.pressed.connect(Sonido.tocar.bind("toque"))
	b.pressed.connect(func() -> void:
		cambia.call()
		Ajustes.guardar()
		b.poner(texto.call()))
	caja.add_child(b)

func _fin() -> void:
	var f := _cohete.fisica
	var e := f.encargo
	var bien := f.fin == "aterrizado"
	Sonido.ambiente(0.35, 0.8 if bien else 0.45, 0.0, 1.0 if bien else 0.5)
	Sonido.agachar(1.0)
	var vp := get_viewport_rect().size
	var caja := _abrir_overlay()
	var u := UiEstilo.escala(vp)
	if vp.y < vp.x * 1.6:  # apaisado, o una tableta de pie: anda justo de alto
		caja.add_theme_constant_override("separation", int(6.0 * u))
	const TITULOS: Array[String] = ["HAS CHOCADO", "HAS LLEGADO", "BUEN ATERRIZAJE", "ATERRIZAJE PERFECTO"]
	const EN_LA_LUNA: Array[String] = ["HAS CHOCADO", "HAS LLEGADO", "BUEN ALUNIZAJE", "ALUNIZAJE PERFECTO"]
	var titulo := (EN_LA_LUNA if Nivel.n == 0 else TITULOS)[f.nota if bien else 0]
	if f.fin == "perdido":
		titulo = "A LA DERIVA"
	elif f.fin == "tragado":
		titulo = "TRAGADO"
	elif bien and f.vuelta:
		titulo = "MISIÓN CUMPLIDA" if e.de_vuelta() and e.estado == Encargo.CUMPLIDO else "DE VUELTA EN CASA"
	if Tutorial.activo and bien:
		titulo = "TU PRIMER ATERRIZAJE"
	elif Ajustes.paseando() and bien:
		titulo = "HAS LLEGADO"
	caja.add_child(_linea(Idioma.t(titulo), 40.0 * u, UiEstilo.TEXTO if bien else UiEstilo.PELIGRO, 300))
	if vp.y > vp.x:
		caja.set_meta("alto", 0.86)  # arriba, en la esquina, va REPETICIÓN
	_ofrecer_repeticion(f, u)
	if Viaje.activo:
		_fin_viaje(caja, f, u)
		return
	if Ajustes.paseando():
		_fin_paseo(caja, f, u)
		return
	if Tutorial.activo:
		_fin_tutorial(caja, f, u)
		return
	if not Postal.actual.is_empty():
		_fin_postal(caja, f, u)
		return
	if bien:
		caja.add_child(UiEstilo.estrellas(f.nota, 44.0 * u))
		for i in f.nota:
			get_tree().create_timer(0.15 + 0.28 * i).timeout.connect(
				Sonido.tocar.bind("estrella", 0.8, [1.0, 1.26, 1.5][i]))
	elif f.fin != "chocado":
		Sonido.tocar("perdida")
	if not bien:
		caja.add_child(_linea(f.motivo_fin, 18.0 * u, UiEstilo.DATO))
	if not bien and Diario.seguidos(Nivel.n) >= Leccion.SEGUIDOS:
		caja.add_child(_linea(_leccion.decir(f), 18.0 * u, UiEstilo.TEXTO))
	var antes := Progreso.estrellas()
	var contadas := Historias.cuantas(Nivel.n)
	var llegadas := Records.apuntar_llegada() if bien and not f.vuelta else 0
	var secreto := not Progreso.final_abierto()
	if e.estado == Encargo.CUMPLIDO:
		if Reto.actual.is_empty():
			Records.apuntar_encargo(Nivel.datos()["nombre"], e.tipo)
		else:
			Records.apuntar_reto(Reto.actual["dia"])
	if bien:
		_puntuar(caja, f, u)
		UiEstilo.aire(caja, 2.0 * u)
		_datos(caja, f, u)
	if e.tipo != Encargo.LIBRE:
		_contar_encargo(caja, f, u)
	if bien:
		_contar_logros(caja, f, u)
		_premiar(caja, antes, u, secreto and Progreso.final_abierto(), contadas, Progreso.aparece(llegadas))
	UiEstilo.aire(caja, 8.0 * u)
	var primera: Button = null
	var ida := _fila(caja, u)
	if bien and not f.vuelta:
		if e.tipo != Encargo.LIBRE and e.estado == Encargo.PENDIENTE:
			primera = _opcion(ida, Idioma.t("DESPEGAR OTRA VEZ"), _seguir)
		var vuelve := _opcion(ida, Paisaje.texto("VOLVER A LA TIERRA", "VOLVER A %s"), _volver)
		primera = vuelve if primera == null else primera
		var pide := Idioma.t("volver: puntos ×2  ·  pide un %d %% de combustible") % ceili(100.0 * FisicaCohete.para_volver(f.astro()))
		if e.de_vuelta() and e.estado == Encargo.HECHO:
			pide = Idioma.t("volver cumple la misión  ·  te llevas un bidón: +%d %%") % int(100.0 * Encargo.BIDON)
		caja.add_child(_linea(pide, 14.0 * u))
	if bien and Reto.actual.is_empty() and Nivel.siguiente() >= 0:
		var b := _opcion(ida, Idioma.t("SIGUIENTE: %s") % Nivel.nombre(Nivel.siguiente()), _siguiente)
		primera = b if primera == null else primera
	var fila := _fila(caja, u)
	if not Reto.actual.is_empty() and bien:
		var copia := _opcion(fila, Idioma.t("COPIAR RESULTADO"), Callable(), 17.0)
		copia.pressed.connect(func() -> void:
			DisplayServer.clipboard_set(Reto.resultado(f))
			copia.text = Idioma.t("COPIADO"))
	var repetir := _opcion(fila, Idioma.t("REINTENTAR"), _ir_a.bind(""), 17.0 if bien else 22.0)
	primera = repetir if primera == null else primera
	# el foco llega un poco después: quien frena con espacio no debe
	# elegir sin querer al tocar suelo
	_primera = primera
	get_tree().create_timer(0.8).timeout.connect(_enfocar)
	_opcion(fila, Idioma.t("MENÚ"), _ir_a.bind("res://scenes/menu.tscn"), 17.0 if bien else 22.0)

## Cómo ha sido la llegada, en tres cifras, y lo que falta para la estrella que no
## se ha ganado.
func _datos(caja: VBoxContainer, f: FisicaCohete, u: float) -> void:
	var fila := HBoxContainer.new()
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", int(34.0 * u))
	caja.add_child(fila)
	for d: Array in [["TOQUE", "%d m/s" % roundi(f.golpe)], ["DEPÓSITO", "%d %%" % floori(100.0 * f.combustible / FisicaCohete.M_COMB_INI)],
			["VUELO", "%s s" % Hud.coma(f.t, 1)]]:
		var par := VBoxContainer.new()
		par.add_theme_constant_override("separation", 0)
		par.add_child(UiEstilo.etiqueta(Idioma.t(d[0]), 12.5 * u))
		par.add_child(UiEstilo.etiqueta(d[1], 18.0 * u, UiEstilo.DATO, 500))
		fila.add_child(par)
	var falta := ""
	if f.vuelta:
		falta = Idioma.t("ida y vuelta con un solo depósito") if f.repostajes == 0 else Idioma.t("ida y vuelta")
	elif FisicaCohete.pasa(f.golpe, FisicaCohete.v_suave):
		falta = Idioma.t("otra estrella si tocas a %d m/s o menos") % int(FisicaCohete.v_suave)
	elif f.combustible < FisicaCohete.COMB_ESTRELLA * FisicaCohete.M_COMB_INI:
		falta = Idioma.t("otra estrella si te queda un %d %% de combustible") % int(100.0 * FisicaCohete.COMB_ESTRELLA)
	if falta != "":
		caja.add_child(_linea(falta, 14.0 * u))

## Los que se acaban de conseguir.
func _contar_logros(caja: VBoxContainer, f: FisicaCohete, u: float) -> void:
	var nombres := PackedStringArray()
	for clave in _logros.al_llegar(f, _ayuda):
		nombres.append(Logros.nombre(clave))
	if nombres.is_empty():
		return
	var rotulo := Idioma.t("LOGRO CONSEGUIDO") if nombres.size() == 1 else Idioma.t("%d LOGROS CONSEGUIDOS") % nombres.size()
	caja.add_child(_linea(rotulo + "  ·  " + "  ·  ".join(nombres), 15.0 * u, UiEstilo.TEXTO, 500))

## En la esquina, para no alargar la columna del resultado.
func _ofrecer_repeticion(f: FisicaCohete, u: float) -> void:
	if not _rollo.hay() or not f.fin in ["aterrizado", "chocado"]:
		return
	var b := UiEstilo.opcion("▶ " + Idioma.t("REPETICIÓN"), 15.0 * u)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.offset_left = 4.0 * u
	b.offset_top = 0.0 * u
	b.custom_minimum_size.y = 42.0 * u
	b.pressed.connect(Sonido.tocar.bind("toque"))
	b.pressed.connect(_repetir)
	_overlay.add_child(b)
	_hud.visible = false  # sus datos ya no cambian, y la esquina hace falta

## Los últimos segundos despacio, y de ahí la foto.
func _repetir() -> void:
	var f := _cohete.fisica
	var datos := PackedStringArray([Nivel.nombre() if not f.vuelta else Nivel.astros[0].titulo()])
	if Viaje.activo:
		datos.append("%s: %s" % [Idioma.t("VIAJE LARGO"), Idioma.t("MUNDO %d") % (Viaje.etapa + 1)])
	if f.fin == "chocado":
		datos.append(f.motivo_fin)
	else:
		datos.append(Idioma.t("tocaste a %d m/s") % roundi(f.golpe))
		if f.puntos > 0:
			datos.append(Idioma.t("%d PUNTOS") % f.puntos)
	_estado = "repite"
	_overlay.visible = false
	_moviola = Moviola.new(_mundo, _cohete, _rollo, "  ·  ".join(datos), f.nota)
	if Postal.se_puede(f):
		_moviola.postal = Postal.mensaje.bind(_vuelo, f)
	_moviola.cerrada.connect(func() -> void:
		_moviola = null
		_estado = "fin"
		_overlay.visible = true
		if is_instance_valid(_primera):
			_primera.grab_focus())
	add_child(_moviola)

## Contra una postal: quién ha llegado antes. En un destino que aún no se ha
## abierto no cuenta para nada más.
func _fin_postal(caja: VBoxContainer, f: FisicaCohete, u: float) -> void:
	var p := Postal.actual
	var fila: BoxContainer
	if f.fin == "aterrizado":
		caja.add_child(UiEstilo.estrellas(f.nota, 44.0 * u))
		for i in f.nota:
			get_tree().create_timer(0.15 + 0.28 * i).timeout.connect(
				Sonido.tocar.bind("estrella", 0.8, [1.0, 1.26, 1.5][i]))
		var saca := float(p["segundos"]) - f.t
		var como := Idioma.t("HAS LLEGADO ANTES, POR %s SEGUNDOS") if saca > 0.05 else (Idioma.t("LLEGÓ ANTES LA POSTAL, POR %s SEGUNDOS") if saca < -0.05 else Idioma.t("HABÉIS LLEGADO A LA VEZ"))
		caja.add_child(_linea(como.replace("%s", Hud.coma(absf(saca), 1)), 19.0 * u, UiEstilo.TEXTO, 500))
		caja.add_child(_linea("%s  ·  %s" % [Idioma.t("tú: %s s y %d puntos") % [Hud.coma(f.t, 1), f.puntos],
			Idioma.t("la postal: %s s y %d puntos") % [Hud.coma(p["segundos"], 1), p["puntos"]]], 16.0 * u, UiEstilo.DATO))
		if Progreso.abierto("destino", Nivel.n):
			var antes := Progreso.estrellas()
			var contadas := Historias.cuantas(Nivel.n)
			Records.apuntar_llegada()
			_puntuar(caja, f, u)
			_contar_logros(caja, f, u)
			_premiar(caja, antes, u, false, contadas)
		var copia := _opcion(caja, Idioma.t("RESPONDER CON TU POSTAL"), Callable())
		copia.pressed.connect(func() -> void:
			DisplayServer.clipboard_set(Postal.mensaje(_vuelo, f))
			copia.text = Idioma.t("COPIADA: PÉGALA EN UN MENSAJE"))
	else:
		if f.fin != "chocado":
			Sonido.tocar("perdida")
		caja.add_child(_linea(f.motivo_fin, 17.0 * u, UiEstilo.DATO))
	fila = _fila(caja, u)
	_primera = _opcion(fila, Idioma.t("REINTENTAR"), _ir_a.bind(""))
	_opcion(fila, Idioma.t("MENÚ"), _ir_a.bind("res://scenes/menu.tscn"))
	get_tree().create_timer(0.8).timeout.connect(_enfocar)

## Al acabar una etapa del viaje largo: se sigue, o hasta aquí se ha llegado.
func _fin_viaje(caja: VBoxContainer, f: FisicaCohete, u: float) -> void:
	var fila: BoxContainer
	if f.fin == "aterrizado":
		var mejora := Viaje.llegar(f)
		caja.add_child(UiEstilo.estrellas(f.nota, 44.0 * u))
		for i in f.nota:
			get_tree().create_timer(0.15 + 0.28 * i).timeout.connect(
				Sonido.tocar.bind("estrella", 0.8, [1.0, 1.26, 1.5][i]))
		caja.add_child(_linea("%s  ·  %s" % [Idioma.t("tocaste a %d m/s") % roundi(f.golpe),
			Idioma.t("combustible %d %%") % floori(100.0 * f.combustible / FisicaCohete.M_COMB_INI)], 17.0 * u, UiEstilo.DATO))
		_cuenta_viaje(caja, mejora, u)
		_contar_logros(caja, f, u)
		_primera = _opcion(caja, Idioma.t("SEGUIR: %s") % Nivel.nombre(Viaje.siguiente()), func() -> void:
			Viaje.seguir()
			_ir_a(""))
		caja.add_child(_linea(Idioma.t("sales con el combustible que te queda"), 14.0 * u))
		fila = _fila(caja, u)
	else:
		if f.fin != "chocado":
			Sonido.tocar("perdida")
		caja.add_child(_linea(f.motivo_fin, 17.0 * u, UiEstilo.DATO))
		_cuenta_viaje(caja, Viaje.mundos > 0 and Records.viaje() != Viaje.mejor, u)
		fila = _fila(caja, u)
		_primera = _opcion(fila, Idioma.t("EMPEZAR DE NUEVO"), _ir_a.bind(EMPEZAR))
	_opcion(fila, Idioma.t("MENÚ"), _ir_a.bind("res://scenes/menu.tscn"))
	get_tree().create_timer(0.8).timeout.connect(_enfocar)

func _cuenta_viaje(caja: VBoxContainer, mejora: bool, u: float) -> void:
	var n := Viaje.mundos
	var linea := "%s  ·  %s" % [(Idioma.t("%d mundo") if n == 1 else Idioma.t("%d mundos")) % n, Idioma.t("%d PUNTOS") % Viaje.puntos]
	caja.add_child(_linea(linea + ("  ·  " + Idioma.t("¡RÉCORD!") if mejora else ""), 22.0 * u, UiEstilo.TEXTO, 500))
	var antes := Records.viaje()
	if not mejora and not antes.is_empty():
		caja.add_child(_linea((Idioma.t("tu mejor viaje: %d mundo") if antes["mundos"] == 1 else Idioma.t("tu mejor viaje: %d mundos")) % antes["mundos"], 14.0 * u))

## De paseo no hay nada que contar: se sigue por ahí, o se deja.
func _fin_paseo(caja: VBoxContainer, f: FisicaCohete, u: float) -> void:
	var fila: BoxContainer
	if f.fin == "aterrizado":
		caja.add_child(_linea(Nivel.nombre(), 20.0 * u, UiEstilo.DATO))
		_primera = _opcion(caja, Idioma.t("SEGUIR VOLANDO"), func() -> void:
			_reanudar()
			_cohete.fisica.seguir()
			_hud.aviso(Idioma.t("Despega cuando quieras"), 3.0))
		fila = _fila(caja, u)
		_opcion(fila, Idioma.t("OTRO PASEO"), _ir_a.bind(""))
	else:
		Sonido.tocar("perdida")
		caja.add_child(_linea(f.motivo_fin, 17.0 * u, UiEstilo.DATO))
		fila = _fila(caja, u)
		_primera = _opcion(fila, Idioma.t("OTRO PASEO"), _ir_a.bind(""))
	_opcion(fila, Idioma.t("MENÚ"), _ir_a.bind("res://scenes/menu.tscn"))
	get_tree().create_timer(0.8).timeout.connect(_enfocar)

## El final del vuelo de prácticas: sin puntos ni récord.
func _fin_tutorial(caja: VBoxContainer, f: FisicaCohete, u: float) -> void:
	var fila: Control
	if f.fin == "aterrizado":
		Ajustes.aprendido = true
		Ajustes.guardar()
		Sonido.tocar("estrella", 0.9, 1.5)
		caja.add_child(_linea("%s  ·  %s" % [Idioma.t("tocaste a %d m/s") % roundi(f.golpe),
			Idioma.t("vuelo %s s") % Hud.coma(f.t, 1)], 17.0 * u, UiEstilo.DATO))
		caja.add_child(_linea(Idioma.t("Ya sabes despegar, apuntar, frenar y posarte.\nLa Luna está diez veces más lejos: se hace igual."), 17.0 * u, UiEstilo.DATO))
		_primera = _opcion(caja, Idioma.t("IR A LA LUNA"), func() -> void:
			Tutorial.acabar()
			Nivel.n = 0
			Nivel.elegido = Encargo.LIBRE
			_ir_a(""))
		fila = _fila(caja, u)
		_opcion(fila, Idioma.t("REPETIR"), _ir_a.bind(""))
	else:
		if f.fin != "chocado":
			Sonido.tocar("perdida")
		caja.add_child(_linea(f.motivo_fin, 17.0 * u, UiEstilo.DATO))
		caja.add_child(_linea(Idioma.t("A todo el mundo le pasa al principio"), 17.0 * u))
		fila = _fila(caja, u)
		_primera = _opcion(fila, Idioma.t("REINTENTAR"), _ir_a.bind(""))
	_opcion(fila, Idioma.t("MENÚ"), _ir_a.bind("res://scenes/menu.tscn"))
	get_tree().create_timer(0.8).timeout.connect(_enfocar)

## Opciones una al lado de otra o, si no caben a lo ancho, una debajo de otra.
func _fila(caja: VBoxContainer, u: float) -> BoxContainer:
	var fila := BoxContainer.new()
	fila.minimum_size_changed.connect(func() -> void:
		if not fila.vertical and fila.get_combined_minimum_size().x > get_viewport_rect().size.x * 0.97:
			fila.add_theme_constant_override("separation", int(4.0 * u))
			fila.vertical = true)
	fila.alignment = BoxContainer.ALIGNMENT_CENTER
	fila.add_theme_constant_override("separation", int(24.0 * u))
	caja.add_child(fila)
	return fila

## Cómo ha quedado la misión.
func _contar_encargo(caja: VBoxContainer, f: FisicaCohete, u: float) -> void:
	var e := f.encargo
	var nombre := Encargo.nombre(e.tipo)
	if e.estado == Encargo.CUMPLIDO:
		caja.add_child(_linea("%s  ·  %s +%d" % [Idioma.t("MISIÓN CUMPLIDA"), nombre, Encargo.PREMIOS[e.tipo]], 17.0 * u, UiEstilo.TEXTO, 500))
	elif e.estado == Encargo.FALLIDO:
		caja.add_child(_linea("%s  ·  %s" % [Idioma.t("MISIÓN FALLIDA"), e.motivo], 16.0 * u, UiEstilo.PELIGRO))
	elif f.fin == "aterrizado" and not f.vuelta:
		caja.add_child(_linea("%s: %s" % [nombre, Paisaje.texto("a bordo, ahora a la Tierra", "a bordo, ahora a %s") if e.estado == Encargo.HECHO
			else Idioma.t("aún puedes, %s") % _que_falta()], 16.0 * u, UiEstilo.TEXTO))

## Una sola noticia, la mejor: el mundo secreto, lo que se ha abierto, la frase que
## se haya ganado de la historia de este mundo (tenía `contadas`), lo que aparece
## en el menú o lo que falta para lo siguiente. La frase, si no cabe, espera en
## el cuaderno, que lo señala.
func _premiar(caja: VBoxContainer, antes: int, u: float, abre_final := false, contadas := 3, aparece := "") -> void:
	var hay := Progreso.estrellas()
	var nuevos := Progreso.nuevos(antes, hay)
	var sigue := Progreso.siguiente()
	if abre_final or not nuevos.is_empty():
		caja.add_child(_linea(Idioma.t("HA APARECIDO UN MUNDO QUE NO ESTABA EN EL MAPA") if abre_final
			else Idioma.t("¡DESBLOQUEADO: %s!") % "  ·  ".join(nuevos), 17.0 * u, UiEstilo.TEXTO, 500))
		get_tree().create_timer(1.1).timeout.connect(Sonido.tocar.bind("estrella", 0.9, 2.0))
	elif aparece != "":
		caja.add_child(_linea(Idioma.t("NUEVO EN EL MENÚ: %s") % Idioma.t(aparece), 15.0 * u, UiEstilo.TEXTO, 500))
	elif Historias.cuantas(Nivel.n) > contadas:
		caja.add_child(_linea(Historias.frase(Nivel.n, contadas), 16.0 * u, UiEstilo.TEXTO, 300))
	elif sigue != "":
		caja.add_child(_linea("%s  ·  %s" % [Idioma.t("tienes %d estrellas") % hay, sigue], 14.0 * u))

func _clave_vuelo() -> String:
	return Records.clave(_clave) if Reto.actual.is_empty() else _clave

## Los puntos, de dónde salen y el récord del destino.
func _puntuar(caja: VBoxContainer, f: FisicaCohete, u: float) -> void:
	var antes := Records.de(_clave)
	var mejora := Records.apuntar(_clave, f.puntos, f.nota, _t_ida)
	if mejora or not Fantasma.hay(_clave_vuelo()):
		_vuelo.guardar(_clave_vuelo())
	var linea := Idioma.t("%d PUNTOS") % f.puntos
	if mejora:
		linea += "  ·  " + Idioma.t("¡RÉCORD!")
	elif not antes.is_empty():
		linea += "  ·  " + Idioma.t("récord %d") % antes["puntos"]
	caja.add_child(_linea(linea, 26.0 * u, UiEstilo.TEXTO, 500))
	var por := PackedStringArray()
	if f.visitadas.size() > 0:
		por.append((Idioma.t("%d parada") if f.visitadas.size() == 1 else Idioma.t("%d paradas")) % f.visitadas.size())
	if f.premio > 1:
		por.append(Idioma.t("zona ×%d") % f.premio)
	if f.clima != null and f.clima.cazadas > 0:
		por.append(Idioma.t("estrellas cazadas +%d") % (f.clima.cazadas * Clima.PREMIO))
	if f.bono > 1.0:
		por.append(Idioma.t("menos pistas ×%s") % Hud.coma(f.bono, 0 if f.bono == 2.0 else 1))
	if f.vuelta:
		por.append(Idioma.t("vuelta ×2"))
	if f.encargo.estado == Encargo.CUMPLIDO:
		por.append(Idioma.t("misión +%d") % Encargo.PREMIOS[f.encargo.tipo])
	if not por.is_empty():
		caja.add_child(_linea("  ·  ".join(por), 14.0 * u))

## Un texto del final, partido si no cabe a lo ancho.
func _linea(texto: String, tam: float, color := UiEstilo.TENUE, peso := 400) -> Label:
	var vp := get_viewport_rect().size
	var cabe := vp.x * (0.70 if vp.x > vp.y * 1.3 else 0.90)
	return UiEstilo.etiqueta(UiEstilo.partir(texto, tam, cabe), tam, color, peso)

func _enfocar() -> void:
	if is_instance_valid(_primera) and _overlay != null:
		_primera.grab_focus()

func _abrir_overlay() -> VBoxContainer:
	_overlay = CanvasLayer.new()
	_overlay.layer = 5
	add_child(_overlay)
	if _mandos != null:
		_mandos.mostrar(false)
	return UiEstilo.columna(_overlay, 0.62, 10.0 * UiEstilo.escala(get_viewport_rect().size))

func _cerrar_overlay() -> void:
	if _overlay != null:
		_overlay.queue_free()
		_overlay = null
		if _mandos != null:
			_mandos.mostrar(true)

func _opcion(caja: Control, texto: String, accion: Callable, tam := 22.0) -> Button:
	var b := UiEstilo.opcion(texto, tam * UiEstilo.escala(get_viewport_rect().size))
	b.pressed.connect(Sonido.tocar.bind("toque"))
	if accion.is_valid():
		b.pressed.connect(accion)
	caja.add_child(b)
	return b

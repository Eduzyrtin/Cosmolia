extends Node
## Sonido.gd — autoload: todo lo que suena y vibra. Los ficheros de
## assets/snd/ los sintetiza tools/generar_sonidos.py.
##
## Tres ciclos siguen al vuelo: motor, motor en el vacío y viento. Donde no hay
## aire no hay viento, y del motor solo queda el temblor que llega por el
## casco. Sin efectos de bus: la versión web no los admite.
##
## La música son cuatro capas de una misma pieza (tools/generar_musica.py) que
## suenan siempre a la vez; ambiente() decide cuánto se oye cada una. Cada mundo
## la toca en su tono y con su propio instrumento. En medio del vacío queda casi
## en silencio, y crece al acercarse a algo.

const CICLOS := {
	"motor": preload("res://assets/snd/motor.wav"),
	"motor_vacio": preload("res://assets/snd/motor_vacio.wav"),
	"viento": preload("res://assets/snd/viento.wav"),
}
const SUELTOS := {
	"golpe": preload("res://assets/snd/golpe.wav"),
	"choque": preload("res://assets/snd/choque.wav"),
	"paracaidas": preload("res://assets/snd/paracaidas.wav"),
	"alerta": preload("res://assets/snd/alerta.wav"),
	"estrella": preload("res://assets/snd/estrella.wav"),
	"toque": preload("res://assets/snd/toque.wav"),
	"deposito": preload("res://assets/snd/deposito.wav"),
	"perdida": preload("res://assets/snd/perdida.wav"),
}
const CAPAS := {
	"base": preload("res://assets/mus/base.ogg"),
	"tierra": preload("res://assets/mus/tierra.ogg"),
	"espacio": preload("res://assets/mus/espacio.ogg"),
	"pulso": preload("res://assets/mus/pulso.ogg"),
}
const TONOS: Array[int] = [0, -2, 2, -4, -1, 3, -3, 1, 4, -5, 0, -1]  # semitonos, por destino
const VOZ := "res://assets/mus/voz_%d.ogg"  # la capa «tierra» de cada mundo; la de la Tierra es la suya
const VOCES := 8
const RAPIDEZ := 9.0     # con qué prisa cambian de volumen los ciclos
const CALMA := 0.9       # y las capas de música

var _ciclos := {}        # nombre -> reproductor
var _quiere := {}        # nombre -> volumen al que va (0..1)
var _va := {}            # nombre -> volumen que tiene
var _voces: Array[AudioStreamPlayer] = []
var _sig := 0
var _musica := {}        # nombre -> reproductor
var _mezcla := {}        # nombre -> volumen al que va
var _suena := {}         # nombre -> volumen que tiene
var _tono := 1.0
var _quiere_tono := 1.0
var _voz := 0            # de qué mundo es la que está puesta en «tierra»
var _quiere_voz := 0
var _agacha := 1.0       # lo que cede la música al motor y a la pausa
var _quiere_agacha := 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	Ajustes.cargar()
	for nombre: String in CICLOS:
		var r := AudioStreamPlayer.new()
		r.stream = CICLOS[nombre]
		add_child(r)
		_ciclos[nombre] = r
		_quiere[nombre] = 0.0
		_va[nombre] = 0.0
	for i in VOCES:
		var r := AudioStreamPlayer.new()
		add_child(r)
		_voces.append(r)
	for nombre: String in CAPAS:
		var r := AudioStreamPlayer.new()
		r.stream = CAPAS[nombre]
		(r.stream as AudioStreamOggVorbis).loop = true
		add_child(r)
		_musica[nombre] = r
		_mezcla[nombre] = 0.0
		_suena[nombre] = 0.0

func _process(dt: float) -> void:
	for nombre: String in _ciclos:
		var r: AudioStreamPlayer = _ciclos[nombre]
		var v: float = lerpf(_va[nombre], _quiere[nombre], 1.0 - exp(-dt * RAPIDEZ))
		_va[nombre] = v
		if v > 0.004:
			r.volume_db = linear_to_db(v)
			if not r.playing:
				r.play(randf() * 2.0)
		elif r.playing:
			r.stop()
	_tocar_musica(dt)

func _tocar_musica(dt: float) -> void:
	var k := 1.0 - exp(-dt * CALMA)
	_tono = lerpf(_tono, _quiere_tono, k * 1.5)
	_agacha = lerpf(_agacha, _quiere_agacha, 1.0 - exp(-dt * 3.0))
	var algo := false
	var cambia := _voz != _quiere_voz
	if cambia:  # se apaga la de antes y entra la nueva por el mismo compás
		_suena["tierra"] = lerpf(_suena["tierra"], 0.0, 1.0 - exp(-dt * 6.0))
		if _suena["tierra"] < 0.03:
			_poner_voz()
	for nombre: String in _musica:
		if cambia and nombre == "tierra":
			continue
		var v: float = lerpf(_suena[nombre], _mezcla[nombre] if Ajustes.musica else 0.0, k if Ajustes.musica else 1.0 - exp(-dt * 5.0))
		_suena[nombre] = v
		algo = algo or v > 0.004
	for nombre: String in _musica:
		var r: AudioStreamPlayer = _musica[nombre]
		# arrancan y paran todas a la vez, para no perder el compás
		if algo != r.playing:
			if algo:
				r.volume_db = -80.0
				r.play()
			else:
				r.stop()
		r.volume_db = linear_to_db(maxf(_suena[nombre] * _agacha, 0.0001))
		r.pitch_scale = _tono

func _poner_voz() -> void:
	_voz = _quiere_voz
	var r: AudioStreamPlayer = _musica["tierra"]
	var suyo: AudioStreamOggVorbis = CAPAS["tierra"] if _voz == 0 else load(VOZ % _voz)
	suyo.loop = true
	r.stream = suyo
	var base: AudioStreamPlayer = _musica["base"]
	if base.playing:
		r.volume_db = -80.0
		r.play(base.get_playback_position())

## Mezcla de la música, de 0 a 1: `tierra` en el suelo, `espacio` lejos de
## todo, `pulso` al alunizar. Todo a cero la apaga poco a poco.
func ambiente(tierra: float, espacio: float, pulso := 0.0, base := 1.0) -> void:
	_mezcla["base"] = base
	_mezcla["tierra"] = tierra
	_mezcla["espacio"] = espacio
	_mezcla["pulso"] = pulso

func tono(destino: int) -> void:
	_quiere_tono = pow(2.0, TONOS[destino % TONOS.size()] / 12.0)
	_quiere_voz = destino if destino < Nivel.LISTA.size() else 0

## La música baja mientras haya otra cosa que oír, o en pausa.
func agachar(cuanto: float) -> void:
	_quiere_agacha = cuanto

## `motor` 0..1; `aire` = densidad en la nave (1 en el suelo, 0 en el vacío);
## `rapidez` en m/s respecto al aire.
func vuelo(motor: float, aire: float, rapidez: float) -> void:
	if not Ajustes.sonido:
		callar()
		return
	var fuera := clampf(aire * 1.6, 0.0, 1.0)
	_quiere["motor"] = motor * 0.80 * sqrt(fuera)
	_quiere["motor_vacio"] = motor * 0.62 * (1.0 - 0.5 * fuera)
	_quiere["viento"] = 0.55 * clampf(sqrt(aire) * (rapidez - 15.0) / 160.0, 0.0, 1.0)
	(_ciclos["viento"] as AudioStreamPlayer).pitch_scale = clampf(0.8 + rapidez / 500.0, 0.8, 1.5)

func callar() -> void:
	for nombre: String in _quiere:
		_quiere[nombre] = 0.0

func tocar(nombre: String, volumen := 1.0, agudo := 1.0) -> void:
	if not Ajustes.sonido:
		return
	var r := _voces[_sig]
	_sig = (_sig + 1) % VOCES
	r.stream = SUELTOS[nombre]
	r.volume_db = linear_to_db(clampf(volumen, 0.01, 1.0))
	r.pitch_scale = agudo
	r.play()

## Vibración del móvil, o del mando si se juega con uno; donde no hay motor no
## hace nada.
func vibrar(ms: int, fuerza: float) -> void:
	if Ajustes.vibracion and Mando.usando:
		Mando.temblar(Mando.cual, fuerza, ms)
	elif Ajustes.vibracion and DisplayServer.is_touchscreen_available():
		Input.vibrate_handheld(ms, clampf(fuerza, 0.05, 1.0))

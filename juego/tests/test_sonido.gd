extends SceneTree
## Lo que sale por el mezclador en cada momento del vuelo: motor y viento en el
## aire, motor sordo en el vacío, silencio al apagarlo y mudo al quitar el
## sonido; y la música: que sus capas vayan a la par, se mezclen y se apaguen
## solas, sin contar con el ajuste del sonido. Mide el volumen, no juzga cómo suena. Va en tiempo real (unos 40 s).
## Uso: godot --headless --path . --script tests/test_sonido.gd

var _fallos := 0
var _oido: AudioEffectCapture

func _initialize() -> void:
	TranslationServer.set_locale("es")  # los textos se miran en español
	Idioma.aplicar()
	_todo()

func _check(cond: bool, nombre: String) -> void:
	print("OK   " if cond else "FALLO ", nombre)
	_fallos += 0 if cond else 1

## Volumen medio (dB) y pico de lo que suene en `s` segundos.
func _medir(s: float) -> Vector2:
	_oido.clear_buffer()
	var suma := 0.0
	var pico := 0.0
	var n := 0
	var t := 0.0
	while t < s:
		await create_timer(0.05).timeout
		t += 0.05
		for v in _oido.get_buffer(_oido.get_frames_available()):
			suma += v.x * v.x
			pico = maxf(pico, absf(v.x))
			n += 1
	return Vector2(linear_to_db(maxf(sqrt(suma / maxi(n, 1)), 1e-6)), pico)

func _todo() -> void:
	await process_frame
	var so: Node = root.get_node("Sonido")
	Ajustes.sonido = true
	Ajustes.musica = false
	_oido = AudioEffectCapture.new()
	_oido.buffer_length = 1.0
	AudioServer.add_bus_effect(0, _oido)
	for nombre: String in so.CICLOS:
		var w: AudioStreamWAV = so.CICLOS[nombre]
		_check(w.loop_mode == AudioStreamWAV.LOOP_FORWARD and w.loop_end > w.mix_rate * 4, "«%s» se repite sin fin" % nombre)
	so.vuelo(0.0, 1.0, 0.0)
	var nada: Vector2 = await _medir(0.6)
	_check(nada.x < -70.0, "en la plataforma, silencio (%.0f dB)" % nada.x)
	so.vuelo(1.0, 1.0, 40.0)
	await create_timer(0.8).timeout
	var suelo: Vector2 = await _medir(2.0)
	_check(suelo.x > -30.0 and suelo.y < 1.0, "motor en el aire: %.0f dB, pico %.2f" % [suelo.x, suelo.y])
	so.vuelo(0.0, 0.3, 300.0)
	await create_timer(0.8).timeout
	var viento: Vector2 = await _medir(2.0)
	_check(viento.x > -40.0, "cayendo sin motor, viento: %.0f dB" % viento.x)
	so.vuelo(1.0, 0.0, 300.0)
	await create_timer(0.8).timeout
	var vacio: Vector2 = await _medir(2.0)
	_check(vacio.x > -36.0 and vacio.x < suelo.x - 1.0, "motor en el vacío, más sordo: %.0f dB" % vacio.x)
	so.vuelo(0.0, 0.0, 300.0)
	await create_timer(1.2).timeout
	var espacio: Vector2 = await _medir(0.8)
	_check(espacio.x < -70.0, "motor apagado en el espacio, silencio (%.0f dB)" % espacio.x)
	for nombre: String in so.SUELTOS:
		so.tocar(nombre)
		var v: Vector2 = await _medir(0.5)
		_check(v.x > -45.0 and v.y < 1.0, "«%s» suena (%.0f dB, pico %.2f)" % [nombre, v.x, v.y])
		await create_timer(0.3).timeout
	Ajustes.sonido = false
	await create_timer(2.0).timeout  # lo que ya sonaba, termina
	so.vuelo(1.0, 1.0, 40.0)
	so.tocar("choque")
	await create_timer(0.4).timeout
	var mudo: Vector2 = await _medir(0.6)
	_check(mudo.x < -70.0, "con el sonido quitado, el juego queda mudo (%.0f dB)" % mudo.x)
	Ajustes.musica = true
	so.ambiente(1.0, 0.0)
	await create_timer(4.0).timeout
	var suelo_m: Vector2 = await _medir(4.0)
	_check(suelo_m.x > -40.0 and suelo_m.y < 0.9, "sin sonido pero con música, suena la del suelo (%.0f dB, pico %.2f)" % [suelo_m.x, suelo_m.y])
	so.ambiente(0.0, 1.0, 1.0)
	await create_timer(4.0).timeout
	var alunizar: Vector2 = await _medir(4.0)
	_check(alunizar.x > -40.0 and alunizar.y < 0.9, "y la del alunizaje (%.0f dB, pico %.2f)" % [alunizar.x, alunizar.y])
	_check(so._suena["pulso"] > 0.9 and so._suena["tierra"] < 0.1, "la mezcla cambia con el vuelo")
	so.agachar(0.4)
	await create_timer(1.5).timeout
	var baja: Vector2 = await _medir(4.0)
	_check(baja.x < alunizar.x - 4.0, "en pausa la música baja (%.0f dB)" % baja.x)
	so.agachar(1.0)
	var sitios: Array[float] = []
	for nombre: String in so._musica:
		sitios.append((so._musica[nombre] as AudioStreamPlayer).get_playback_position())
	_check(sitios.max() - sitios.min() < 0.05, "las cuatro capas van a la par (%.3f s de diferencia)" % (sitios.max() - sitios.min()))
	so.ambiente(1.0, 0.0)
	for n in range(1, 12):
		so.tono(n)
		await create_timer(2.6).timeout
		var suya: Vector2 = await _medir(1.6)
		var base: AudioStreamPlayer = so._musica["base"]
		var voz: AudioStreamPlayer = so._musica["tierra"]
		var va := absf(base.get_playback_position() - voz.get_playback_position())
		_check(so._voz == n and voz.playing and va < 0.06 and suya.x > -40.0 and suya.y < 0.95, "la voz de %s entra a compás (%.3f s; %.0f dB, pico %.2f)" % [Nivel.LISTA[n]["nombre"], va, suya.x, suya.y])
	Ajustes.musica = false
	await create_timer(1.6).timeout
	var fin: Vector2 = await _medir(0.6)
	_check(fin.x < -70.0 and not so._musica["base"].playing, "al quitar la música, silencio (%.0f dB)" % fin.x)
	Ajustes.sonido = true
	Ajustes.musica = true
	so.callar()
	print("--- %s ---" % ("SIN FALLOS" if _fallos == 0 else "%d FALLOS" % _fallos))
	quit(1 if _fallos > 0 else 0)

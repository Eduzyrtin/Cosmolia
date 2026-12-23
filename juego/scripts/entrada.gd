extends Node
## Entrada.gd — autoload que unifica teclado, táctil y mando en cuatro acciones:
## empuje, girar_izq, girar_der, empuje inverso (más pausa, reintentar y
## avance rápido).
## El teclado se sondea cada frame; el táctil llega por botones en pantalla.
## OJO (bug de Android arreglado): el estado táctil se guarda aparte y se
## OR con el teclado; antes _process pisaba cada frame las variables con el
## estado del teclado (vacío en móvil) y los botones táctiles no valían.

var empuje := false
var izq := false
var der := false
var abajo := false          # empuje inverso: flecha ↓ / tecla ↓

var _tecla := {
	"empuje": false, "izq": false, "der": false, "abajo": false,
}
var _pausa := false
var _reintentar := false
var _avance := false
var _atras := false
var _suelto := false         # el mando con que se jugaba se ha desenchufado

func _ready() -> void:
	# que Esc/R y los botones sigan llegando con el árbol pausado
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.joy_connection_changed.connect(func(d: int, si: bool) -> void:
		if not si:
			_suelto = _suelto or (Mando.usando and Mando.cual == d)
			Mando.quitar(d))

func _process(_dt: float) -> void:
	empuje = _tecla["empuje"] or _t_empuje()
	izq = _tecla["izq"] or _t_izq()
	der = _tecla["der"] or _t_der()
	abajo = _tecla["abajo"] or _t_abajo()
	for d in Mando.todos():
		empuje = empuje or Mando.empuja(d)
		abajo = abajo or Mando.frena(d)
		izq = izq or Mando.gira(d) < 0.0
		der = der or Mando.gira(d) > 0.0

## Con qué se está jugando: los rótulos y los mandos en pantalla dependen de ello.
func _input(event: InputEvent) -> void:
	if (event is InputEventJoypadButton and event.pressed) or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5):
		Mando.tocar(event.device)
	elif event is InputEventScreenTouch or event is InputEventKey or (event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION):
		Mando.usando = false

func _t_empuje() -> bool:
	return (
		Input.is_physical_key_pressed(KEY_W)
		or Input.is_physical_key_pressed(KEY_UP)
		or Input.is_physical_key_pressed(KEY_SPACE)
	)
func _t_izq() -> bool:
	return Input.is_physical_key_pressed(KEY_A) or Input.is_physical_key_pressed(KEY_LEFT)
func _t_der() -> bool:
	return Input.is_physical_key_pressed(KEY_D) or Input.is_physical_key_pressed(KEY_RIGHT)
func _t_abajo() -> bool:
	return Input.is_physical_key_pressed(KEY_DOWN)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_ESCAPE:
				_pausa = true
			KEY_R:
				_reintentar = true
			KEY_F, KEY_TAB:
				_avance = true
	elif event is InputEventJoypadButton and event.pressed:
		match event.button_index:
			JOY_BUTTON_START:
				_pausa = true
			JOY_BUTTON_RIGHT_SHOULDER:
				_avance = true
			JOY_BUTTON_B:
				_atras = true

## Botón de pausa en pantalla (HUD): mismo flanco que Esc.
func pulsar_pausa() -> void:
	_pausa = true

## Botón de avance rápido del HUD: mismo flanco que F o el tabulador.
func pulsar_avance() -> void:
	_avance = true

func consume_avance() -> bool:
	var v := _avance
	_avance = false
	return v

## El botón de volver del mando.
func consume_atras() -> bool:
	var v := _atras
	_atras = false
	return v

func consume_suelto() -> bool:
	var v := _suelto
	_suelto = false
	return v

## Consume el flanco de pausa (true solo en el frame de la pulsación).
func consume_pausa() -> bool:
	var v := _pausa
	_pausa = false
	return v

## Consume el flanco de reintentar.
func consume_reintentar() -> bool:
	var v := _reintentar
	_reintentar = false
	return v

## Suelta los mandos táctiles y olvida pulsaciones pendientes: si la escena
## cambia con un botón apretado, su button_up no llega nunca.
func soltar() -> void:
	for k: String in _tecla:
		_tecla[k] = false
	_pausa = false
	_reintentar = false
	_avance = false
	_atras = false
	_suelto = false

## Llamado por los botones táctiles (Android).
func set_empuje(valor: bool) -> void:
	_tecla["empuje"] = valor
func set_izq(valor: bool) -> void:
	_tecla["izq"] = valor
func set_der(valor: bool) -> void:
	_tecla["der"] = valor
func set_abajo(valor: bool) -> void:
	_tecla["abajo"] = valor
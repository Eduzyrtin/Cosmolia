extends Node
## Entrada.gd — autoload que unifica teclado y táctil en cuatro acciones:
## empuje, girar_izq, girar_der, empuje inverso (más pausa y reintentar).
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

func _ready() -> void:
	# que Esc/R y los botones sigan llegando con el árbol pausado
	process_mode = Node.PROCESS_MODE_ALWAYS

func _process(_dt: float) -> void:
	empuje = _tecla["empuje"] or _t_empuje()
	izq = _tecla["izq"] or _t_izq()
	der = _tecla["der"] or _t_der()
	abajo = _tecla["abajo"] or _t_abajo()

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

## Botón de pausa en pantalla (HUD): mismo flanco que Esc.
func pulsar_pausa() -> void:
	_pausa = true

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

## Llamado por los botones táctiles (Android).
func set_empuje(valor: bool) -> void:
	_tecla["empuje"] = valor
func set_izq(valor: bool) -> void:
	_tecla["izq"] = valor
func set_der(valor: bool) -> void:
	_tecla["der"] = valor
func set_abajo(valor: bool) -> void:
	_tecla["abajo"] = valor
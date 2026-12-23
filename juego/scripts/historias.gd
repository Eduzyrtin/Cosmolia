class_name Historias
extends RefCounted
## Lo que cuenta cada mundo: tres frases, una por cada estrella que se gana en
## él. Todas juntas son una sola historia, la de quien pasó antes por aquí y fue
## dejando las cosas raras que se encuentran por el camino (Hallazgo). Se leen
## en el cuaderno, y cada una sale también al ganarla.

## En el orden de Nivel.LISTA.
const LISTA: Array[Array] = [
	["En el polvo hay huellas. No son tuyas.", "Van en línea recta hasta el sitio con mejores vistas.", "Allí hay dos sillas plegables. Una sigue cerrada."],
	["Bajo el hielo brilla una luz, siempre a la misma hora.", "Es una linterna. La dejaron encendida para no perderse.", "En el mango hay un nombre, rayado a propósito."],
	["Aquí un salto dura medio minuto.", "Quien pasó antes contó los suyos en una piedra: 412.", "Al lado pone: el 413, para quien venga."],
	["Todo pesa tanto que hasta las sombras se hunden.", "Hay una maleta medio enterrada, con ropa de verano.", "Y un billete de ida, con el destino en blanco."],
	["El viento repite una canción que no es suya.", "La aprendió de una caja de música colgada de una cuerda.", "Si esperas hasta el final, se oye a alguien reír."],
	["Este mundo no da vueltas a nada. Va a algún sitio.", "En el suelo hay flechas pintadas, corrigiendo el rumbo.", "La última te señala a ti."],
	["El anillo fue una luna que se acercó demasiado.", "Una de las rocas está gastada, como un banco de parque.", "Desde ahí se ve pasar una tetera, cada once años."],
	["Una noche al año, las tres lunas se ponen en fila.", "Alguien tendió una cuerda de una a otra, para la ropa.", "Queda un calcetín. Es de tu talla."],
	["El cometa pasa cada vez más cerca de casa.", "En su cola viajan cartas sin abrir.", "Todas empiezan igual: no me esperéis para cenar."],
	["Junto al agujero negro, los relojes van despacio.", "Hay una puerta en medio de la nada. Por este lado se abre.", "Dentro, la cena sigue caliente. Hay dos platos."],
	["Alguien plantó este jardín y salió a buscarte.", "Las huellas de la Luna llegan hasta aquí, y van a tu nave.", "La segunda silla está abierta. Siéntate."],
	["Aquí hasta las piedras tienen pulso.", "Alguien lo apuntó en la arena, golpe a golpe, toda una noche.", "Al final pone: con esto ya somos dos."],
]

## Cuántas frases de un mundo se han ganado ya.
static func cuantas(mundo: int) -> int:
	return clampi(Records.estrellas(Nivel.LISTA[mundo]["nombre"]), 0, 3)

static func todas() -> int:
	var n := 0
	for i in LISTA.size():
		n += cuantas(i)
	return n

static func frase(mundo: int, cual: int) -> String:
	return Idioma.t(LISTA[mundo][cual])

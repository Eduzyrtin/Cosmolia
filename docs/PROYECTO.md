# Cosmolia: cómo está hecho (Godot 4.8)

Documentación interna. La presentación del juego está en el [README](../README.md) y lo de
Google Play, en [PLAY_STORE.md](PLAY_STORE.md). Las rutas y las órdenes son desde `juego/`.

Juego de físicas: despegar, lanzarse en arco hacia una luna,
posarse en ella usando la gravedad y, si queda combustible, volver. Con un
vuelo de prácticas guiado y en nueve idiomas.
Doce mundos, uno de ellos secreto, con sus misiones, un reto distinto cada día, dos
dificultades y un modo de paseo,
tres niveles de pistas, un hangar que se va abriendo con estrellas, récords,
el fantasma del mejor vuelo, música, sonido y vibración. Además, un viaje largo
de mundo en mundo, una segunda vuelta de noche, veinte logros, clima, cosas raras por el camino, banderas que
se quedan donde uno se posa, cinco naves que vuelan distinto y la
repetición del aterrizaje, que se guarda como imagen. Se sale de un planeta
distinto para cada destino, y los mundos recuerdan lo que pasó en ellos.
También se juega con mando de consola y entre dos en la misma pantalla.
Estética pintada de los bocetos 08, 09 y 11: dorados cálidos sobre negro,
polvo de estrellas, mar de nubes, siluetas y planetas redondos. Cada destino
lo repinta todo con su propia gama: mundo, nave, estela y textos. En el hangar
se puede fijar una para todos. Solo el peligro va en un color que contrasta.

## Ejecutar

```
godot --path .                              # con ventana (PC)
godot --path . --headless --quit-after 60   # arranca sin ventana y sale
```

## Pruebas

```
godot --headless --path . --script tests/test_fisica.gd   # gravedad, choques, destinos, zonas, obstáculos y vuelta
godot --headless --path . --script tests/test_pilotos.gd  # dificultad: pilotos torpes juegan muchas partidas
godot --headless --path . --script tests/test_sonido.gd   # qué sale por el mezclador en cada fase, y la música (tiempo real)
godot --headless --path . --script tests/test_juego.gd    # teclado, táctil y pausa
godot --headless --path . --script tests/test_interfaz.gd # menús, hangar, pistas, avance rápido, récords, lo cerrado, misión, fantasma y reto
godot --headless --path . --script tests/test_idiomas.gd  # traducciones completas, idioma según el aparato y que todo quepa en cada pantalla
godot --headless --fixed-fps 60 --path . --script tests/test_tutorial.gd  # alumnos rápidos y lentos aprenden a posarse haciendo lo que dice el vuelo de prácticas
godot --headless --path . --script tests/test_misiones.gd [-- PARTIDAS [DIAS]]  # reglas de las misiones, desbloqueos y fantasmas; un piloto las cumple todas y los próximos retos
godot --headless --fixed-fps 60 --path . --script tests/test_novedades.gd  # naves, clima, viaje largo, logros y repetición
godot --headless --fixed-fps 60 --path . --script tests/test_mundos.gd  # lo que tiene de suyo cada mundo, cosas raras, banderas, paseo, final y menú
godot --headless --fixed-fps 60 --path . --script tests/test_paisajes.gd  # planetas de salida, hora, recuerdos, pasajeros, álbum, noche y accesibilidad
godot --headless --fixed-fps 60 --path . --script tests/test_extras.gd  # postales, diario, fluidez, historias, el menú que se descubre, planeta propio, gestos y contemplar
godot --headless --fixed-fps 60 --path . --script tests/test_ronda.gd  # mando de consola, dos naves, consejos, días señalados, postal en la foto y fondo
godot --headless --path . --script tests/test_qr.gd       # el código de la foto: escribirlo y leerlo de una imagen encogida, comprimida o manchada
godot --headless --path . --script tests/test_mandos.gd   # varios dedos a la vez, y con una sola mano
godot --headless --path . --script tests/test_escala.gd   # tamaño y sitio de los astros en pantalla
godot --headless --fixed-fps 60 --path . --script tests/test_partida.gd  # un piloto automático juega los doce destinos, ida y vuelta
```

Con ventana (o pantalla virtual), capturas para comparar con los bocetos:

```
godot --path . --resolution 1280x720 --script tools/capturar.gd -- CARPETA [tactil] [destino=N] [mision=N] [estilo=N] [idioma=en] [hora=13] [estacion=N] [fecha=1225] [grande=1] [daltonismo=1] [mano=N] [cerrado=1]
```

## Controles

- Teclado: W / ↑ / espacio = empuje · A·D o ←·→ = girar · F = avance
  rápido · Esc = pausa · R = reintentar.
- Táctil (Android): mandos en pantalla, varios a la vez (solo si hay pantalla
  táctil). Atrás hace lo mismo que Esc: pausa, cierra la pantalla abierta o,
  desde el menú, sale. Con el resultado en pantalla, va al menú.
- Mando de consola (`scripts/mando.gd`): gatillo derecho = empuje · izquierdo =
  empuje inverso · palanca o cruceta = girar · botón superior derecho = avance
  rápido · Start = pausa. Los textos usan los nombres del mando que haya, los
  botones de la pantalla se esconden al usarlo, y si se desconecta, pausa. El
  juego sale también en el menú de Android TV (solo arm64).

## Vuelo de prácticas

A quien aún no ha volado, JUGAR le ofrece aprender; después sigue en CÓMO
JUGAR. Es un viaje de un minuto a una luna pequeña y cercana, en cinco pasos:
despegar, girar, apuntar, frenar y posarse. No es un guion:
`scripts/tutorial.gd` mira cómo va la nave y dice qué toca y con qué mando
(en una táctil, el mando late). Aprende lo que tarda cada cual en soltar para
avisarle antes. La nave aguanta como en fácil, y no da puntos ni estrellas.

## Idiomas

Inglés, español, francés, alemán, italiano, portugués (de Portugal), catalán,
euskera y gallego. De serie sale el del aparato; si no está, el que se habla en
su país, y si tampoco, inglés (`scripts/idioma.gd`). Se cambia en la bola del
mundo del menú.

Los textos se escriben en español en el código, dentro de `Idioma.t("…")`, y
esa frase es la clave en `scripts/textos.gd`: si se cambia una, hay que cambiar
también su clave y sus ocho traducciones. `test_idiomas.gd` avisa de lo que
falte, sobre o no quepa. Los nombres guardados en récords no se traducen.

## Destinos

`Nivel.LISTA`, en `scripts/nivel.gd`. Los dos primeros están abiertos; los
demás, con las estrellas que se indican.

| | Destino | ★ | Lo suyo | Gravedad | Al llegar | De paso | Misiones |
|---|---|---|---|---|---|---|---|
| 0 | La Luna | | el viaje de siempre | 9 | | Selia | carga, muestra, satélite |
| 1 | Kelvar-9 | | cinturón de asteroides | 8 | hielo: se resbala | Orix | correo, rescate, carga |
| 2 | Nymbra | 2 | enano; satélites al salir | 6 | goma: se rebota | | satélite, rescate |
| 3 | Korvoth | 4 | atrae mucho más | 14 | | Brakka, que gira a su alrededor | correo, muestra |
| 4 | Zephyra | 7 | Morvane se cruza y desvía | 9,5 | aire que frena | Morvane | correo, carga |
| 5 | Vagar-7 | 10 | se mueve; asteroides | 8,5 | polvo: aguanta 5 m/s más | | rescate, carga |
| 6 | Anulys | 13 | gigante con un anillo de rocas | 11 | viento de lado | | satélite, muestra |
| 7 | Lyssara | 17 | saltar de luna en luna | 8 | las zonas son imanes | Ixa, Ondra y Sylph | correo, rescate |
| 8 | Vyrm-88 | 21 | cometa pequeño y rápido | 5,5 | géiseres que empujan | | muestra, carga |
| 9 | Ulterion | 24 | al otro lado de un agujero negro | 10 | | Vorax, que se traga la nave | rescate, carga |
| 11 | Kardya-12 | 27 | una estrella muerta que aún late | 10 | su gravedad sube y baja un 40 % cada 5 s | Systol | muestra, correo, satélite |
| 10 | Cosmolia | | secreto | 8,5 | un jardín con algo de aire | | |

Lo de «al llegar» son las reglas de `scripts/caracter.gd`: las usan la física y
la línea de puntos. `caracter_dibujo.gd` lo pinta.

Cosmolia (`Nivel.SECRETO`) se enseña al tener alguna estrella en todos los
demás (o con TODO ABIERTO), y siempre es el último del mapa. Al posarse sale la despedida, `scripts/final.gd`, y luego el resultado
de siempre. No entra en el reto del día ni en el viaje largo, que usan
`Nivel.del_mapa()`. Lo guardado (diario, álbum, postales) va por el número del
mundo: los nuevos se añaden al final de `LISTA`, y el orden en que se ven lo da
`Nivel.visibles()`.

## Planetas de salida

A la Luna se va desde la Tierra; a cada uno de los demás, desde su propio
planeta (`Paisaje.LISTA`, en `scripts/paisaje.gd`). Todos pesan y miden lo
mismo: solo cambia el dibujo, que también crece en el mundo al que se llega. El
reto usa el del destino que toque; el viaje largo y las prácticas, la Tierra.

| Hacia | Se sale de | Qué hay |
|---|---|---|
| Kelvar-9 | Frigga | agujas de hielo, aurora y nieve |
| Nymbra | Mycena | setas gigantes, esporas y medusas |
| Korvoth | Ignar | volcanes, columnas, lava y ascuas |
| Zephyra | Aeris | plantas globo y mantas que vuelan |
| Vagar-7 | Sahren | arcos y costillas de piedra, arena |
| Anulys | Typhon | helechos vela doblados por el viento |
| Lyssara | Magnys | prismas que flotan y líneas de campo |
| Vyrm-88 | Hydrax | zarcillos y medusas |
| Ulterion | Kronax | obeliscos con luces |
| Kardya-12 | Noctris | cumbres como el trazo de un púlsar, y uno que barre el cielo |
| Cosmolia | Edenya | jardín de flores, mariposas y rayos de luz |

La Tierra cambia con la hora y la estación del aparato (`momento.gd`): amanece,
nieva o caen hojas. El hemisferio sale del país. Las tiras de `assets/tex/` las
pinta `tools/generar_floras.gd` (necesita ventana; con `-- nombre`, solo esa).

## Lo que queda

`scripts/recuerdos.gd`: las huellas de quien plantó cada bandera, un cráter donde
se chocó y la carga entregada (cajas, tienda y caseta). Hasta ocho de cada
clase por mundo, en `records.cfg`. `scripts/album.gd`: a los dos segundos de
posarse se hace sola una foto, una por mundo, que se mira en CUADERNO → ÁLBUM.
Va en `user://album/` y no sale del aparato si no se comparte.

## Pasajeros

`scripts/pasajero.gd`: con la puerta, la tetera, las medusas y la sonda se cuela
alguien, que se asoma por la ventanilla y baja al posarse. Es solo compañía; se
elige en el hangar. Tiene gestos según va el vuelo (`sentir`): se esconde,
tiembla, brilla, saluda a lo que pasa cerca o se duerme en la calma.

## Planeta propio

HANGAR → TU PLANETA, desde que se ha llegado a algún mundo además de La Luna:
nombre, flora, color, cielo y lo que vuela, a elegir entre lo ya visto. Con él
puesto, se sale de ahí en vez de la Tierra en los viajes a La Luna. Solo cambia
el dibujo (`Paisaje.propio()`; se guarda en `Ajustes.mio`).

## Historias

`scripts/historias.gd`: tres frases por mundo, una por cada estrella que se
tenga en él. Sale al ganarla y se relee en CUADERNO → HISTORIAS.

## Menú que se descubre

Al empezar solo está JUGAR; lo demás aparece con las primeras llegadas
(`Progreso.SALE`), y lleva un punto hasta que se mira. Quien ya jugaba, o con
TODO ABIERTO, lo tiene todo.

## Contemplar

El ojo del menú (`scripts/contemplar.gd`): la nave va sola de mundo en mundo,
con la música y sin nada escrito encima. No es un vuelo de verdad ni cuenta
para nada. Se sale tocando o con cualquier tecla.

## De noche

Después del final (o con TODO ABIERTO), la luna de la esquina de ELIGE DESTINO.
Los mismos mundos y las mismas reglas, pero solo se ve lo que alumbran el
foco, la llama y las luces del suelo (`shaders/oscuridad.gdshader`). Ni en el
reto, ni en el viaje largo, ni en las prácticas.

## Créditos y licencias

AJUSTES → ACERCA DE → LICENCIAS (`licencias.gd`; el texto largo lo enseña `lector.gd`).
- La GPL del juego y las de las dos letras están en `assets/licencias/`. Godot no
  exporta los `.txt` por su cuenta: van en `include_filter` de cada preset.
- `COSMOLIA.txt` es una copia de `LICENSE`; `test_interfaz.gd` avisa si dejan de ser iguales.
- Las de Godot y sus componentes las da el propio motor: al cambiar de versión se ponen al día solas.
- Si se mete algo más de otros (una letra, un sonido, una biblioteca), se añade ahí y en el README.
- La versión que se ve sale de `application/config/version` en `project.godot`: se cambia a la vez que `version/name` del preset de Android.

## Accesibilidad

En AJUSTES: textos un tercio más grandes (lo que no quepa se encoge entero),
sin destellos ni temblores, el peligro en azul o ámbar para daltonismo y, en una
táctil, los mandos en cruz para una sola mano.

## Cosas raras

`scripts/hallazgo.gd`: ocho, que salen en la mitad de los vuelos, a un lado del
camino. No chocan ni puntúan. Pasar a menos de 430 m las apunta en el CUADERNO del
menú. Salen antes las que faltan. Las pinta `hallazgo_dibujo.gd`.

## Banderas

`scripts/banderas.gd`: dibujo y tela se eligen en el hangar. Al posarse queda
clavada, y se ve en los vuelos siguientes, hasta doce por mundo. Se guardan
según el lado que mira a la Tierra, porque los mundos cambian de sitio.

## Paseo

La tercera DIFICULTAD (`Ajustes.paseo`). El combustible no se acaba, la nave no
se rompe y los obstáculos no la tocan; un agujero negro sí se la traga. Sin
misiones, clima, puntos, récords ni logros. El reto y el viaje largo no lo usan.

## Naves

`Naves.LISTA`, en `scripts/naves.gd`; `FisicaCohete.equipar()` pone los
números. En el reto del día y en las prácticas todas vuelan como la clásica.

| | Motor (m/s²) | Depósito (s) | Giro | Aire | Aguante |
|---|---|---|---|---|---|
| Clásica | 30 | 55 | ×1 | ×1 | ×1 |
| Sonda | 37 | 43 | ×1,2 | ×1 | ×0,9 |
| Tres etapas | 25 | 80 | ×0,7 | ×1,3 | ×1 |
| Lápiz | 32 | 54 | ×1,35 | ×0,3 | ×0,85 |
| Farolillo | 26 | 56 | ×0,8 | ×1,6 | ×1,25 |

## Clima

`scripts/clima.gd`, con su propio sorteo a partir de la semilla del vuelo:
viento al salir de la Tierra, tormenta solar (8 s sin línea de puntos, con
aviso) o lluvia de estrellas (25 puntos por cada una que se caza). Sale cuando
ya se ha ganado alguna estrella; ni en el reto del día ni en las prácticas.

## Viaje largo

`scripts/viaje.gd`. De mundo en mundo con el depósito con que se salió: solo
reposta posarse en las lunas de paso, una vez cada una y menos en cada etapa
(del 75 % al 30 %). El récord es a cuántos mundos se llega; luego, los puntos.

## Logros

Veinte, en `scripts/logros.gd`. No dan estrellas ni abren nada.

## Fondo de pantalla

Solo en Android: AJUSTES → FONDO DE PANTALLA. No es Godot, que gastaría batería
de más: es un servicio pequeño en Java (`tools/fondo/`) que pinta láminas ya
hechas de los mundos y la nave. Al encender la pantalla la nave se posa (unos
13 s), titilan un poco las estrellas y se queda quieto; sin verse no hace nada,
y con el ahorro de batería no se mueve. Enseña los mundos ya pisados, que lee de
`user://fondo.txt` (`scripts/fondo.gd`).

`tools/fondos.gd` pinta las láminas y `sh tools/fondo/hacer.sh` compila
`addons/fondo/fondo.aar`, que el complemento mete en el APK. Ni las láminas ni el
`.aar` están en git: hay que hacerlos antes de exportar.

```
godot --path . --resolution 1080x4700 --script tools/fondos.gd
```

## Días señalados

`scripts/fiesta.gd`: un adorno en el cielo y una frase en el menú en Navidad,
Nochevieja, las Perseidas y las Gemínidas, y los aniversarios del primer viaje
al espacio, el Sputnik y el alunizaje. Sale de la fecha del aparato; no da nada.

## Dos naves

`scripts/duelo.gd`, `pareja.gd`: dos visores con el mismo sorteo, cada uno con su
nave; quien choca vuelve a salir y gana quien se posa antes. W·A·S·D contra las
flechas, dos mandos o los dedos; en una tableta de pie, una enfrente de la otra.
Las dos vuelan como la clásica. No cuenta para récords ni para el diario. No se
ofrece en pantallas pequeñas.

## Repetición

`repeticion.gd` guarda los últimos 9 s del vuelo; `moviola.gd` los enseña a
cámara lenta y hace la foto, con las posturas de la nave. `foto.gd` la guarda:
en Android, en la galería y con el menú de compartir; en la web se descarga; en
el ordenador, en Imágenes/Cosmolia.

## Misiones

Se eligen con el destino; sin ninguna es un viaje libre. Las reglas están en
`scripts/encargo.gd`. Si al posarse aún no está cumplida, se puede despegar
otra vez e intentarlo.

| | Qué hay que hacer | Normal | Fácil | Puntos |
|---|---|---|---|---|
| Carga frágil | tocar suave, también en las paradas | 14 m/s | 22 m/s | +200 |
| Satélite | 3 s en órbita del destino sin motor, y posarse | | | +200 |
| Correo | posarse en las lunas de paso y luego en el destino | | | +200 |
| Rescate | posarse junto a la baliza a tiempo y volver a la Tierra | a 90 m, 160 s | a 130 m, 210 s | +400 |
| Muestra | posarse junto a los cristales y volver a la Tierra | a 90 m | a 130 m | +400 |

En las dos últimas, la vuelta sale con un bidón: un 25 % más de depósito.

## Reto del día

Un destino, una misión y una condición que salen de la fecha del aparato
(`scripts/reto.gd`), con el mismo sorteo para todos. Siempre en normal, y
aunque el destino esté cerrado. Los destinos salen barajados, todos antes de repetir ninguno.
Condiciones: ninguna, depósito al 85 %, sin pistas, sin empuje inverso o 40
asteroides más. Cada día tiene su récord y su fantasma, y se cuenta la racha.
No hay servidor: para compararse, el resultado se copia como texto.

## Estrellas y desbloqueos

Hasta tres por destino (las de la dificultad en que se tengan más), una por
cada misión distinta y otra por cada reto cumplido. No se guardan aparte: se
cuentan de los récords. `Progreso.PREMIOS` dice qué abre cada cantidad:
destinos, naves, llamas, estelas y colores. AJUSTES → TODO ABIERTO lo abre
todo. En el hangar se puede probar lo cerrado, pero no se queda puesto.

## Fantasma

Al mejorar los puntos de un destino se guarda el vuelo
(`user://fantasmas/`, `scripts/fantasma.gd`): sitio, giro y motor diez veces
por segundo. Con FANTASMA: SÍ se repite aquel sorteo y el vuelo se ve al
lado, transparente. Si cambia el sorteo de `nivel.gd` o la gravedad, hay que subir
`Nivel.VERSION` para descartar los guardados.

## Postales

`scripts/postal.gd`: un vuelo entero en un texto de unas 400 letras, sin servidor.
Se copia en REPETICIÓN → COPIAR POSTAL y se pega en CUADERNO → POSTALES. Quien la
recibe vuela en el mismo sitio y dificultad, al lado de ese fantasma, aunque
tenga el destino cerrado; no da récords ni estrellas. No lleva nada de quien la
manda, y lo que llega se comprueba entero antes de usarlo. Las de otra
`Nivel.VERSION` no valen.

La foto de la repetición la lleva también, en un código QR (`scripts/qr.gd`), y se
lee en POSTALES → DESDE UNA FOTO. El lector solo entiende imágenes derechas, no
fotos hechas a una pantalla: para eso vale la cámara del móvil, que da el texto.

## Diario

`scripts/diario.gd`: los últimos 200 vuelos (mundo, tiempo, cómo acabó y contra
qué), en `user://diario.dat`. No sale del aparato si no se copia en CUADERNO →
DIARIO. Lo copiado es un resumen para ajustar la dificultad con datos de verdad.

## Consejo

`scripts/leccion.gd`: al tercer fracaso seguido en un mundo, el resultado lleva una
frase sobre lo que pasó: cuánto tarde se frenó, si se empujó torcido, si sobró
velocidad de lado… Sale de repasar el vuelo, no de una lista al azar.

## Fluidez

`scripts/fluidez.gd` mide lo que tardan los fotogramas y, si no llega, quita
adornos en tres pasos (grano, polvo, estrellas y viñeta); nunca nada que haga
falta para volar. Si no sirve de nada, los devuelve y no insiste en una semana.

## Pistas

Se eligen al escoger destino o en la pausa (`Ajustes.pistas`). Con menos se
ganan más puntos; cuenta la mayor ayuda que se haya usado en la partida.

| | Línea | Avisos | Puntos |
|---|---|---|---|
| NINGUNA | no | solo «sin combustible» | ×2 |
| JUSTAS (de serie) | los próximos 14 s, desvaneciéndose | peligro | ×1,5 |
| TODAS | entera, 78 s, y dónde caerá | peligro y cuándo soltar el motor | ×1 |

## Reglas de la física

Las constantes están al principio de `scripts/fisica.gd`; después de tocarlas,
`test_pilotos.gd` dice si la dificultad sigue en su sitio: en La Luna, un
piloto normal gana unas 8 de cada 10 partidas, uno torpe 1 o 2, y sin girar
no se gana. Lo que la línea no enseña, los pilotos lo calculan a ojo, pero sin
despistarse: a una persona, jugar con menos pistas le costará más que a ellos. Los destinos (`scripts/nivel.gd`) cambian el tamaño, la gravedad,
la distancia y lo que hay por el camino; los números de abajo son los de La Luna.

- **Gravedad:** manda un astro cada vez (como en Kerbal Space Program o Angry
  Birds Space). Hasta dónde atrae cada uno sale de su masa y de lo lejos que
  está, con la esfera de influencia de Kerbal (`Nivel.alcance`): 5 km la Luna,
  8,4 km Vorax, que pesa más que la Tierra. Dentro tira solo ese astro;
  fuera, solo la Tierra. Una luna que se mueve arrastra su campo consigo.
  Decae como 1/d: se nota todo el viaje, siempre se vuelve a caer y la órbita
  va a la misma velocidad a cualquier altura (232 m/s en la Tierra, 68 en la
  Luna).
- **Distancia:** la Luna está a 20 km (`H_META`) y a un lado distinto cada vez.
- **Trayectoria:** la línea de puntos es por donde iría la nave sin motor. La
  marca del final lleva el color de peligro si ese golpe la rompe.
- **Choques:** los astros son el círculo dibujado y la nave choca con su
  silueta. Aguanta 35 m/s de caída y 20 de lado (60 y 45 en fácil). Las patas la enderezan hasta
  32° de inclinación; más torcida, vuelca y se pierde.
- **Ganar:** quedar quieta y de pie en la Luna. Estrellas: posarse, tocar a 18
  m/s o menos y guardar el 30 % del combustible.
- **Puntos:** 100 por estrella más el % de combustible, por la zona en que se
  posa (×2, ×3 o ×5, más estrechas cuanto más lejos del lado que mira a la
  Tierra) y por jugar con menos pistas. Cada luna de paso que se pisa suma
  100. Volver a la Tierra los dobla. Se guarda la mejor partida de cada
  destino, aparte para fácil y normal (`user://records.cfg`).
- **Vuelta:** con lo que quede en el depósito (17 % en La Luna, 25 % en la
  pesada). El paracaídas se abre solo a 3000 m; falta frenar un poco al final.
- **Repostar:** a la ida, posarse en la Tierra o en la luna de paso llena el
  depósito y se puede volver a salir. A la vuelta no.
- **Obstáculos:** tocar un asteroide o un satélite acaba la partida. El que va a
  dar lleva un aro naranja hasta 6 s antes.
- **Giro:** se para al soltar. En normal, orientar la nave es cosa del jugador;
  en fácil se coloca sola cuando va a caer.
- **A la deriva:** sin combustible y en órbita, o a más de 40 km, la partida
  acaba. Alrededor de la Tierra se espera minuto y medio, por si se cruza una luna.
- **Avance rápido:** el tiempo corre ×5 mientras se planea sin motor. Se quita
  solo al tocar un mando, al cambiar de campo, si hay algo en el camino o a
  menos de diez segundos del suelo.

## Arquitectura

- `scripts/fisica.gd` (`FisicaCohete`): modelo puro de vuelo, sin nodos.
- `scripts/nivel.gd` (`Nivel`): la lista de destinos y el montaje del elegido.
  `astro.gd` y `cuerpo.gd`: los astros y los obstáculos, con su movimiento.
- `scripts/encargo.gd`, `reto.gd`, `progreso.gd`, `fantasma.gd`: la misión, el
  reto del día, lo que se abre con estrellas y el vuelo grabado. Sin nodos.
- `scripts/escala.gd` (`Escala`): de qué tamaño y dónde se ve cada astro. A
  menos de 140 m todo va 1:1; al alejarse, el disco encoge hasta caber entero.
- `scripts/mision.gd`: une física, mundo, HUD y estados (juego, pausa, fin).
- `scripts/mundo.gd`: coloca las capas. La nave va siempre derecha y es el
  mundo, cielo incluido, el que gira. No hay cámara ni nodos 3D.
  - `cielo_lejano.gd`: estrellas, polvo, galaxias que giran, nebulosas y
    planetas de adorno, en capas que se mueven a distinto ritmo y distintas
    en cada destino. `fugaces.gd`: estrellas fugaces y algún cometa.
  - `tierra_dibujo.gd`, `luna_dibujo.gd`, `agujero_dibujo.gd`: los astros, en
    metros reales. En la Tierra hay pájaros (`pajaros.gd`), luciérnagas y
    ráfagas, y la llama ilumina las nubes; en las lunas, relieve, rocas, una
    base y la bandera al posarse.
  - `trayectoria.gd`: la línea de puntos, su marca y el borde del campo lunar.
  - `obstaculos_dibujo.gd`: asteroides y satélites, vistos con una lente
    (`Escala.obstaculo`) para verlos venir desde 2600 m.
  - `shaders/gama.gdshader`: lo repinta todo con la gama que toque
    (`estilos.gd`); `ui_estilo.gd` da a los textos los mismos colores.
  - `estela.gd`: el reguero de polvo dorado, el polvo al tocar y la explosión.
  - `mallas.gd`: mallas y MultiMesh comunes.
- `scripts/cohete.gd`: la nave (física y dibujo) y el avance rápido.
  `naves.gd`: las naves, con cómo vuela cada una, y las llamas y estelas del hangar.
- `scripts/hud.gd`, `ui_estilo.gd`, `menu.gd`: texto suelto, sin paneles. En el
  menú, lo que no es volar son iconos (`iconos.gd`); `discos.gd` pinta los destinos.
  Cada ajuste es un `Valor` (`valor.gd`): rótulo pequeño y lo que hay puesto; su
  explicación sale en una sola línea, solo mientras se mira. Las letras no llevan
  sombra: las separa del fondo un velo (`UiEstilo.columna`, `sombreado`).
- `scripts/mandos.gd`: mandos táctiles, un dedo por mando.
- `scripts/pelicula.gd`: viñeta y grano, entre el mundo y el HUD.
- `scripts/entrada.gd` (autoload): unifica teclado y táctil.
- `scripts/sonido.gd` (autoload): motor, viento, golpes, avisos y vibración, y
  la música: cuatro capas de una misma pieza que suenan a la vez y se mezclan
  según el vuelo (suelo, espacio, alunizaje), en un tono y con un instrumento
  por destino. En medio del vacío casi calla.
- `scripts/ajustes.gd`: lo que se elige, en `user://ajustes.cfg`.
  `records.gd`: la mejor partida de cada destino.
- `tools/generar_sonidos.py` sintetiza `assets/snd/` y
  `tools/generar_musica.py`, `assets/mus/` (necesita numpy y ffmpeg; con
  nombres detrás, solo esas capas). Después,
  `--import`.
- `tools/generar_texturas.gd`: pinta `assets/tex/` con las recetas de
  `../bocetos/generar_estilo.py`; con `-- naves`, solo las naves. Necesita
  ventana; después, `--import`.
- La versión 3D low-poly anterior está en `../archivo/3d-lowpoly-2026-12-21/`.

## Icono, README y ficha de Google Play

`tools/ficha.sh` (ImageMagick) hace el icono y las capas del de Android, las imágenes de
`docs/media/` y las de `fastlane/`. Antes, las capturas en inglés:

```
C="--script tools/capturar.gd -- ../capturas/ficha"      # y cada carpeta, con su tamaño
godot --path . --resolution 1080x1680 $C/p0 tactil destino=0 hora=18 idioma=en 00-menu
godot --path . --resolution 1080x1680 $C/p2 tactil destino=2 idioma=en 03-150m
godot --path . --resolution 1080x1680 $C/p3 tactil destino=3 idioma=en 03-150m
godot --path . --resolution 1080x1680 $C/p6 tactil destino=6 idioma=en 13-gana
godot --path . --resolution 1080x1680 $C/q9 tactil destino=9 idioma=en 10-luna-40m
godot --path . --resolution 1920x1080 $C/l0 tactil destino=0 hora=18 idioma=en 00-menu 09-luna-250m
godot --path . --resolution 1920x1080 $C/l7 tactil destino=7 idioma=en 03-150m
godot --path . --resolution 1280x720 $C/g0 destino=0 hora=18 idioma=en 00-menu 02-despegue
godot --path . --resolution 1280x720 $C/g3 destino=3 idioma=en 10-luna-40m
godot --path . --resolution 1280x720 $C/g7 destino=7 idioma=en 07-10000m 13-gana
sh tools/ficha.sh icono && sh tools/ficha.sh media ../capturas/ficha && sh tools/ficha.sh play ../capturas/ficha
```

## Compilación (exports)

Todo se genera en `builds/`. Hace falta:

- Plantillas de exportación de Godot 4.8.stable
- JDK 17 (Temurin)
- Android SDK: platforms 34 y 36, build-tools 34.0.0 y 36.1.0, y platform-tools

Android se compila con Gradle, por el fondo de pantalla. La primera vez hace falta
`--install-android-build-template` (crea `android/`, que no está en git), y antes
de exportar, las láminas y el `.aar` (véase Fondo de pantalla).

```sh
export ANDROID_HOME=~/Android/Sdk JAVA_HOME=/usr/lib/jvm/temurin-17   # donde los tengas
export GRADLE_USER_HOME=/tmp/gradle GRADLE_OPTS=-Dorg.gradle.daemon=false   # si no, deja una carpeta «?» aquí y un proceso encendido
godot --headless --path . --export-debug   "Android" builds/cosmolia-android-debug.apk
godot --headless --path . --export-release "Android Play" builds/cosmolia-play.aab   # sin firmar
godot --headless --path . --export-release "Windows" builds/cosmolia-windows.exe
godot --headless --path . --export-release "Linux"   builds/cosmolia-linux.x86_64
```

Notas:

- En Godot 4.8 la plataforma Windows se llama **`Windows Desktop`** dentro de
  `export_presets.cfg` (con `platform="Windows"` el preset se descarta en silencio).
- Android: APK *debug* firmado con el certificado debug estándar de Godot,
  `minSdk 24` (Android 7+), solo `arm64-v8a`. Se instala habilitando
  «Orígenes desconocidos». Es la de probar: para GitHub y Google Play hace falta
  una *release* firmada (véase PLAY_STORE.md).
- APK de GitHub: sale del mismo AAB de `Android Play` con `bundletool build-apks --mode=universal`,
  y el `universal.apk` se firma con `apksigner` y la clave de subida. Se publica como `Cosmolia.apk`.
- `Android Play` es el AAB de Google Play: release, con R8 (`gradle_build/minification`) y sin
  firmar, que se firma aparte. Con R8, lo que se llame por su nombre desde GDScript y no sea de
  Android ni de Godot necesita su regla en `proguard-rules.pro`; hoy no hay nada así.
- En Android gira con el aparato y respeta el bloqueo de giro (`window/handheld/orientation=6`);
  sin eso, Godot lo deja fijo en apaisado.
- `hacer.sh` pone también en la plantilla `enableSplit = false`: el AAB lleva siempre los nueve
  idiomas, o el selector de Android no podría cambiar a uno que no esté en el aparato.
- El paquete es `com.sanabria.cosmolia` (hasta el 23-12-2026, `org.casa.cosmolia`).
  El selector de idioma por app de Android 13 sale de
  `tools/fondo/res/xml/locales_config.xml`, que entra en el APK con el `.aar`;
  `hacer.sh` lo apunta en el manifiesto de la plantilla, que tiene que estar ya instalada.
- Windows y Linux: PCK embebido (fichero único). El `.idsig` de `builds/` es
  un subproducto normal del exportador Android (puede ignorarse o borrarse).
- `project.godot` activa `textures/vram_compression/import_etc2_astc` (exigido
  por Godot para exportar a Android) y usa `assets/icon.png` como icono.
- Fuente embebida `assets/fonts/DejaVuSans.ttf` vía tema `assets/theme_font.tres`
  (ajuste `theme/custom` en `project.godot`): da las flechas ←↑→↓ en todos los
  sistemas; sin ella Windows pinta cuadros.
- Export Web: preset `Web` con `variant/thread_support=false` (plantilla
  *nothreads*, funciona en cualquier navegador sin COOP/COEP). Salida: `builds/web/`.
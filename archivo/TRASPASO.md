> **HECHO el 21-12-2026 por el Claude del servidor.** El juego ya está en 2D
> pintado y publicado en test-opencode (versión 20261221-213950). Cómo está
> montado, en `juego/README.md`. Sin commit todavía. Lo que sigue es el
> traspaso original; cambió al hacerlo: la escala separa tamaño y hueco (con
> `g0` = 140 px), el suelo queda fijo mientras la nave sube y los mandos
> táctiles atienden a varios dedos.

# Traspaso: Cosmolia al estilo de los bocetos (21-12-2026)

Trabajo empezado por Claude en el PC de Windows (con la carpeta montada como
`V:\cosmolia`) y parado a mitad por el propietario para que lo continúe el
Claude del servidor. Aquí está todo lo necesario: no hay más contexto fuera.

## Qué ha pedido el propietario

1. «Puedes hacer que este juego tenga este estilo, porque la verdad es que las
   cosas no van bien. Revísalo todo, planifícalo, lo que consideres.» Adjuntó
   dos imágenes: son `bocetos/boceto-09-mundo-estilo.png` (apaisado, con HUD) y
   el estudio vertical `bocetos/boceto-08-estilo.png`.
2. «Lo único. Quiero que los planetas sean redondos y eso.»
3. Parar en el PC, pasarlo todo al servidor y que se continúe allí.

No ha pedido commits, push ni publicar builds. Todo lo que sigue bajo
«Diseño» son decisiones mías a partir de esas frases, no órdenes suyas.

## Estado de los archivos

- **El juego está exactamente como estaba.** No se ha modificado ni borrado
  ningún archivo que ya existiera, y no hay ningún commit nuevo.
- `archivo/3d-lowpoly-2026-12-21/completo/`: copia de scripts, shaders, scenes,
  tests, tools, assets y project.godot antes de empezar (115 archivos,
  comparada con el original). **Gran parte del 3D no está en git** (último
  commit: 3c01da7, anterior a la migración), así que esta copia y los archivos
  actuales son lo único que hay de ese trabajo.
- Nuevo y **probado**: `juego/tools/generar_texturas.gd` y las 6 texturas que
  genera en `juego/assets/tex/`: `nubes_atlas`, `flora_lejos`, `flora_cerca`,
  `flora_alta`, `cohete`, `suave` (.png). Falta importarlas
  (`godot --headless --path juego --import`). Solo hay que regenerarlas si se
  quiere cambiar algo; la herramienta necesita ventana, no vale `--headless`.
- Nuevo y **sin probar, ni siquiera compilado**: 9 shaders en `juego/shaders/`:
  `cielo_pintado`, `polvo`, `motas`, `tierra_pintada`, `luna_pintada`,
  `nubes_atlas`, `flora_tira`, `llama_pintada`, `estela`.
- Nada de lo nuevo está conectado todavía a ninguna escena.

## Diagnóstico

Comprobado ejecutando el juego en Godot 4.8 (Compatibility):

- `tests/test_fisica.gd` y `tests/test_juego.gd` pasan sin fallos. El problema
  es la capa visual, no la física.
- La migración a 3D low-poly sustituyó la pintura por mallas: planeta
  facetado, nubes de bolas, conos de montaña y un resplandor naranja plano.
- La viñeta (`pelicula.gd`, capa 6) va por encima del HUD (capa 2) y apaga los
  datos de las esquinas. Debe ir entre el mundo y el HUD.
- La Luna no se ve en casi todo el viaje: a 0,4 km sigue fuera de pantalla.
- Cerca de la Luna (h = 7600 m, ángulo 3,14) desaparecen las estrellas.
- En el PC (RTX 5080, sin vsync): 2,1 s para cargar la misión y unos 6 ms por
  fotograma en vuelo (10 ms junto a la Luna).

Visto en el código, sin perfilar:

- `fondo_3d.gd::_actualizar_mm_cielo` recoloca 24.500 estrellas en GDScript en
  cada fotograma. Es la causa probable de los 6 ms.
- `Luna.nueva_partida()` pinta dos texturas píxel a píxel en cada partida, y R
  recarga la escena. Causa probable de buena parte de los 2,1 s.
- `UiEstilo.fuente(peso)` guarda en caché la primera fuente e ignora el peso en
  las llamadas siguientes.

## Diseño propuesto

Volver a 2D (`Node2D`, sin cámara ni nodos 3D) con las recetas de
`bocetos/generar_estilo.py`, dejando `fisica.gd` como está.

**Se conserva**: la nave derecha en pantalla y el mundo (cielo incluido)
girando a su alrededor; `mision.get("_cohete").fisica`, que usan los tests; los
controles de teclado y táctiles; la hitbox igual al círculo dibujado.

**project.godot**: `viewport/hdr_2d=false`, para que las mezclas de alfa salgan
en sRGB como en los SVG.

**Escala de los astros** (lo que hace que se vean redondos). Cada astro se
escala de forma uniforme respecto a la nave, sin cambiar su dirección. Con
`g` = altura sobre su superficie, `d` = distancia a su centro, `R` = su radio y
`E` = distancia de la nave al borde de la pantalla en esa dirección:

- `g <= g0` (≈ 0,36 × lado menor, unos 260 px): `s = 1`. Lo dibujado coincide
  con la hitbox.
- Lejos: `s_lejos = ajuste * E / (d + R)`, para que el disco quepa en pantalla.
- En medio: `s = exp(smoothstep(0, 1, x) * ln(s_lejos))`, con
  `x = ln(g/g0) / ln(g1/g0)`; `g1` ≈ 3500 para la Luna y ≈ 8000 para la Tierra.
- `E` con una elipse suave, no con el rectángulo, para que no dé saltos al girar.

En el despegue la Luna queda como un disco de unos 30 px arriba, como en el
boceto 09, y crece hasta 1:1. La Tierra pasa de campo en silueta a planeta
crema redondo. Son cálculos sobre papel: hay que verlos en pantalla.

**Posición de la nave**: en el suelo, baja (suelo a un 10 % del borde inferior
en apaisado y a un 15 % en vertical); sube hacia el centro en los primeros
~450 m. Aplicarlo solo si la nave está derecha respecto al astro cercano.

**Capas, de atrás adelante**: `cielo_pintado` a pantalla completa → cielo lejano
→ halos y Luna → Tierra (disco, nubes, siluetas) → estela → cohete → viñeta y
grano → HUD.

- *Cielo lejano*: un nodo que gira con el mundo sobre el centro de la pantalla
  y se desplaza ~0,045 × posición. Un MultiMesh con `polvo` (campo, banda
  diagonal, galaxias, cúmulos), nebulosas con `suave.png`, agujero negro,
  púlsar y planeta con anillo. Generarlo una vez y mover solo el nodo.
  Ojo: el planeta con anillo se quitó antes «a petición del propietario»
  (comentario en `fondo_3d.gd`), pero sale en la imagen que ha mandado ahora.
- *Motas*: MultiMesh con `motas`, para dar sensación de velocidad.
- *Nubes*: MultiMesh con `nubes_atlas` (4×4 celdas de 512×320: 0-7 banco, 8-11
  torres, 12-15 polvo lunar). Banco a unos 110-170 px sobre el suelo, torres a
  300-900, sin tapar la vertical de despegue. Polvo lunar en el borde de la Luna.
- *Siluetas*: malla en anillo de radio R con `flora_tira`, repitiendo la textura
  ~12 veces (2048 px por tesela; activar `texture_repeat`). La línea de suelo
  está en y=180 en `flora_lejos` y en y=176 en `flora_cerca`, de 192.
  `flora_alta` son dos matas de 512×720 para enmarcar, una a la izquierda de la
  plataforma.
- *Estela*: MultiMesh en coordenadas del mundo a 1:1 con `estela`. Los datos por
  instancia pueden ser half-float en Compatibility, por eso el nacimiento va en
  módulo 32 s y hay que apagar por CPU las motas caducadas (nacimiento < 0) o
  reaparecerían.
- *Cohete*: `cohete.png` a 1/6 (40×64 px, de -32 a +32 = `MITAD_NAVE`), halo con
  `suave.png` y `llama_pintada` en un cuadro de 60×130.

**HUD**: como en el boceto 09, texto suelto color `#ffcf7d` sin cajas: ALT arriba
a la izquierda, VEL arriba a la derecha, combustible con 12 puntos abajo a la
izquierda y T/W abajo a la derecha. Cerca de la Luna, velocidad radial y
tangencial e inclinación, como en el boceto 11. Radar y minimapa se sustituyen
por una etiqueta discreta junto a la Luna («LUNA 7,9 km») y una flecha en el
borde cuando queda fuera de pantalla; lo mismo para la Tierra.

**Menú, pausa y final**: el mismo mundo de fondo y tipografía limpia, sin paneles.

## Lo que falta

1. Importar las texturas y compilar los shaders.
2. Mundo 2D, estela, cohete, HUD, menú, botones táctiles y pantallas de fin.
3. Quitar de `Luna` la generación de texturas (basta con la semilla).
4. Retirar de `juego/` los scripts y shaders 3D que queden sin uso (ya están en
   `archivo/`) y actualizar `juego/README.md`.
5. Pasar los dos tests y añadir uno para la escala: 1 cerca del suelo y radio
   aparente siempre creciente al acercarse.
6. Capturas en apaisado y vertical de: suelo, 150 m, 1500 m girada, mitad del
   viaje, Luna cerca y alunizaje. Compararlas con los bocetos 08, 09 y 11.
7. Jugar una partida completa hasta alunizar y volver a medir carga y fotograma.

Para las capturas usé una escena que instancia `mision.tscn` y, para cada caso,
pone `_cohete.fisica` con `en_plataforma = false`,
`pos = Vector2(0, -(3840 + 32 + h))`, `vel = Vector2.ZERO`, `h` y `angulo`,
espera 40 fotogramas y guarda la imagen del viewport.

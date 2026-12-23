# Google Play: Cosmolia

Paquete `com.sanabria.cosmolia` · móvil y tableta · ficha en [`fastlane/metadata/android/`](../fastlane/metadata/android)
(formato estándar, ver §8 de `HERRAMIENTAS/GUIA_PROYECTOS.md`). Idiomas: los 9 del juego; `en-US` es el predeterminado.

- **Precio**: de pago en Google Play, en formato donación (como ShaderVulkan). En GitHub (Releases) es gratuita.

## Estado en Play Console

- **23-dic-2026**: ficha subida por la API en borrador (`play.ps1 ficha` e `imagenes -App Cosmolia`): los 9 idiomas, icono, gráfico y las 8
  capturas.
- **23-dic-2026**: AAB de la 1.0 (versionCode 1) probado en el emulador (Android 17), firmado y publicado en **pruebas internas**.
- La página de privacidad está publicada desde el 23-dic-2026.
- **23-dic-2026**: formularios de la consola, precio (de pago) y los 173 países de ShaderVulkan y Cathode, puestos. La 1.0 se
  envió a revisión y ese mismo día quedó **publicada en producción**. También está en GitHub (Releases).
- **Falta**: probarla en un móvil. La publicación gestionada está desactivada: cada versión sale sola al aprobarla Google.

## Qué subir y dónde (Play Console › Crecimiento › Presencia en la tienda › Ficha principal)

1. **Idiomas**: Gestionar idiomas → añade `es-ES`, `fr-FR`, `de-DE`, `it-IT`, `pt-PT`, `ca`, `eu-ES`, `gl-ES`. Pega en cada uno
   `title.txt`, `short_description.txt` y `full_description.txt` de su carpeta. El título no se traduce.
2. **Icono**: `en-US/images/icon.png`.
3. **Gráfico de funciones** (obligatorio): `en-US/images/featureGraphic.png` (vale para todos los idiomas).
4. **Capturas de teléfono**: las 8 de `en-US/images/phoneScreenshots/` (seis de 1080×1920 y dos apaisadas de 1920×1080).
5. **Novedades** de cada versión: `<idioma>/changelogs/<versionCode>.txt`.

Las imágenes se rehacen con `juego/tools/ficha.sh` (cómo, en [PROYECTO.md](PROYECTO.md)).

## Reglas de la ficha

- Sin enlaces a pagos externos ni «gratis en GitHub».
- Nada de «jugadores en línea»: las postales y el reto del día no usan servidor.
- El mundo doce es una sorpresa: no se dice cuál es ni qué hay en él.

## Antes de publicar (lo que Play pedirá)

- **AAB de release**: preset `Android Play`, que lo deja sin firmar en `juego/builds/cosmolia-play.aab` (cómo, en [PROYECTO.md](PROYECTO.md)).
  `play.ps1 aab -App Cosmolia -Canal interno` lo firma con la clave de subida y lo sube; con `-Compilar`, antes lo exporta.
  Al subir otra versión: `version/code` y `version/name` en los dos presets de Android, `config/version` en `project.godot` y su `changelogs/<versionCode>.txt`.
- **Política de privacidad (URL)**: https://eduzyrtin.github.io/privacy/cosmolia (repo público `Eduzyrtin/privacy`).
- **Seguridad de los datos**: sin permiso de internet, sin cuentas, sin anuncios. «No se recogen datos». Lo que se comparte lo
  comparte quien juega con el menú de Android.
- **Permisos**: solo `VIBRATE`. El servicio del fondo de pantalla lleva `BIND_WALLPAPER`, que solo puede usar el sistema.
- **Clasificación de contenido**: sin violencia, sin compras dentro, sin contacto con otras personas. **Anuncios**: ninguno.
- **Categoría**: Juegos › Arcade. App de pago, con prueba gratuita de 15 minutos.
- **Solo `arm64-v8a`**: los móviles de 32 bits no la verán en la tienda.

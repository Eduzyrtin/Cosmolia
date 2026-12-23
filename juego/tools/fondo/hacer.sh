#!/bin/sh
# Hace addons/fondo/fondo.aar: el fondo de pantalla de Android (Java, sin nada de
# Godot) y sus láminas (tools/fondos.gd las pinta en tools/fondo/laminas).
# Hacen falta ANDROID_HOME y JAVA_HOME. Hay que repetirlo solo si algo de eso cambia.
set -e
cd "$(dirname "$0")"
T=$(mktemp -d)
mkdir "$T/clases" "$T/aar"
"$JAVA_HOME/bin/javac" -encoding UTF-8 -nowarn -source 11 -target 11 -d "$T/clases" \
	-cp "$ANDROID_HOME/platforms/android-36/android.jar" $(find src -name '*.java') 2>&1 | grep -v '^warning\|^1 warning\|^[0-9] warnings' || true
"$JAVA_HOME/bin/jar" cf "$T/aar/classes.jar" -C "$T/clases" .
unzip -l "$T/aar/classes.jar" | grep -q Fondo.class
cp AndroidManifest.xml "$T/aar/"
cp -r res "$T/aar/res"
mkdir -p "$T/aar/assets/fondo"
cp laminas/* "$T/aar/assets/fondo/"
: > "$T/aar/R.txt"
"$JAVA_HOME/bin/jar" cMf ../../addons/fondo/fondo.aar -C "$T/aar" .
rm -r "$T"
echo "fondo.aar: $(du -h ../../addons/fondo/fondo.aar | cut -f1)"
# El selector de idioma de Android 13: el atributo tiene que ir en el manifiesto de la
# plantilla (de una biblioteca no se hereda). La lista es res/xml/locales_config.xml.
M=../../android/build/src/main/AndroidManifest.xml
if [ ! -f $M ]; then
	echo "Falta la plantilla de Android: instálala y repite, o no saldrá el selector de idioma" >&2
elif ! grep -q localeConfig $M; then
	sed -i 's|android:label="@string/godot_project_name_string"|&\n        android:localeConfig="@xml/locales_config"|' $M
	grep -q localeConfig $M
fi
# El AAB de Google Play, con todos los idiomas dentro: partido por idiomas, al móvil solo llega
# el suyo, y con otro elegido en ese selector el juego seguiría en el de antes.
G=../../android/build/build.gradle
if [ -f $G ] && ! grep -q enableSplit $G; then
	sed -i 's|^    assetPacks = \[":assetPackInstallTime"\]$|&\n\n    bundle {\n        language {\n            enableSplit = false\n        }\n    }|' $G
	grep -q enableSplit $G
fi

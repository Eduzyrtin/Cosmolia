#!/bin/sh
# Las imágenes del README (docs/media) y de la ficha de Google Play (fastlane), y
# el icono. Necesita ImageMagick y unas capturas en inglés hechas con capturar.gd:
#   sh tools/ficha.sh icono            assets/icon.png y las capas del de Android
#   sh tools/ficha.sh media CARPETA    hero.gif y shot-*.png
#   sh tools/ficha.sh play CARPETA     icono, gráfico y capturas de la ficha
# En docs/PROYECTO.md están las capturas que hacen falta.
set -e
cd "$(dirname "$0")/.."
FUENTE=assets/fonts/JetBrainsMono.ttf
MEDIA=../docs/media
PLAY=../fastlane/metadata/android/en-US/images
ORO='#ffcf7d'; CREMA='#fff1d6'
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT

# estrellas LADO CUANTAS: puntos sueltos, siempre los mismos
estrellas() {
	awk -v l="$1" -v n="$2" 'BEGIN{srand(7); for(i=0;i<n;i++){x=rand()*l;y=rand()*l;r=l*(0.0012+rand()*rand()*0.0045);
		printf "fill rgba(255,226,170,%.2f) circle %.1f,%.1f %.1f,%.1f\n",0.35+rand()*0.6,x,y,x+r,y}}'
}

icono() {
	# cielo, con el resplandor saliendo del planeta
	convert -size 1024x1024 radial-gradient:'#b8702a'-'#0c0603' -virtual-pixel edge -distort SRT '512,512 1.25 0 512,820' \
		-draw "$(estrellas 1024 90)" "$T/cielo.png"
	# el planeta, abajo, con su luz y sus cráteres
	convert -size 1024x1024 xc:none -fill '#ffdf9a' -draw 'circle 512,1230 512,690' -blur 0x34 "$T/luz.png"
	convert -size 1024x1024 xc:none -fill '#f6c874' -draw 'circle 512,1230 512,712' \
		-fill '#dfa552' -draw 'ellipse 330,860 62,26 0,360' -draw 'ellipse 660,810 44,17 0,360' -draw 'ellipse 560,940 90,34 0,360' \
		-draw 'ellipse 800,930 54,24 0,360' -draw 'ellipse 180,960 40,18 0,360' "$T/planeta.png"
	convert "$T/cielo.png" "$T/luz.png" -composite "$T/planeta.png" -composite "$T/fondo.png"
	# la nave clásica, con su llama
	convert -size 1024x1024 xc:none -fill '#ff9a3c' -draw 'ellipse 512,690 62,150 0,360' -blur 0x26 "$T/llama1.png"
	convert -size 1024x1024 xc:none -fill '#fff0c4' -draw 'ellipse 512,650 28,100 0,360' -blur 0x9 "$T/llama2.png"
	convert assets/tex/cohete.png -trim +repage -filter Lanczos -resize x430 "$T/nave.png"
	convert -size 1024x1024 xc:none "$T/llama1.png" -composite "$T/llama2.png" -composite \
		"$T/nave.png" -gravity north -geometry +0+190 -composite -background none -virtual-pixel none -distort SRT '512,480 1 16' "$T/primero.png"
	convert "$T/fondo.png" "$T/primero.png" -composite -resize 512x512 -depth 8 PNG24:assets/icon.png
	# Android recorta los bordes de las capas: la nave, más pequeña
	mkdir -p assets/icono
	convert "$T/fondo.png" -resize 432x432 -depth 8 PNG24:assets/icono/icono_fondo.png
	convert "$T/primero.png" -virtual-pixel none -distort SRT '512,480 0.74 0 512,490' -resize 432x432 -depth 8 PNG32:assets/icono/icono_nave.png
}

# cuadro CAPTURA TÍTULO N DE_CUÁNTOS: 720×405 y una barra con el paso
cuadro() {
	convert "$1" -resize 720x405! +repage \( -size 720x40 xc:'#120a05' \) -append +repage \
		-fill "$ORO" -font $FUENTE -pointsize 17 -gravity southwest -annotate +16+11 "> $2" \
		-gravity southeast -annotate +16+11 "$(printf %02d/%02d "$3" "$4")" \
		-fill "$ORO" -draw "rectangle 0,405 $((720 * $3 / $4)),407" "$T/g$3.png"
}

media() {
	mkdir -p $MEDIA
	cuadro "$1/g0/00-menu.png" "Ready to fly" 1 5
	cuadro "$1/g0/02-despegue.png" "Take off" 2 5
	cuadro "$1/g7/07-10000m.png" "Let gravity do the work" 3 5
	cuadro "$1/g3/10-luna-40m.png" "Brake in time" 4 5
	cuadro "$1/g7/13-gana.png" "Land. Then do it better" 5 5
	convert -delay 220 "$T"/g?.png -loop 0 +dither -colors 56 -layers optimize $MEDIA/hero.gif
	for p in takeoff:p2/03-150m landing:q9/10-luna-40m result:p6/13-gana worlds:p0/00-menu-destinos; do
		convert "$1/${p#*:}.png" -resize 540x -depth 8 PNG24:$MEDIA/shot-${p%%:*}.png
	done
}

# telefono CAPTURA(1080×1680) FICHERO TÍTULO: 1080×1920 con el título arriba
telefono() {
	convert -size 1080x240 xc:'#0d0704' "$1" -append -fill "$CREMA" -font $FUENTE -pointsize 54 -gravity north -annotate +0+88 "$3" \
		-fill "$ORO" -draw 'rectangle 0,237 1080,239' -depth 8 PNG24:$PLAY/phoneScreenshots/$2.png
}

play() {
	mkdir -p $PLAY/phoneScreenshots
	convert assets/icon.png PNG32:$PLAY/icon.png
	telefono "$1/p0/00-menu.png" 01-menu 'Take off. Aim. Brake. Land.'
	telefono "$1/p2/03-150m.png" 02-takeoff 'Every trip, a new sky'
	telefono "$1/q9/10-luna-40m.png" 03-landing 'Every world, its own rules'
	telefono "$1/p6/13-gana.png" 04-result 'Can you do it better?'
	telefono "$1/p0/00-menu-destinos.png" 05-worlds 'Twelve worlds to reach'
	telefono "$1/p3/03-150m.png" 06-volcano 'Volcanoes, ice, giant ferns'
	convert "$1/l7/03-150m.png" -depth 8 PNG24:$PLAY/phoneScreenshots/07-landscape.png
	convert "$1/l0/09-luna-250m.png" -depth 8 PNG24:$PLAY/phoneScreenshots/08-moon.png
	COLOR=$(convert "$1/l0/00-menu.png" -crop 200x4+860+600 -resize 1x1! -format "%[pixel:p{0,0}]" info:)
	# el gráfico: el despegue, con el nombre a la izquierda
	convert "$1/l0/00-menu.png" -crop 1920x500+0+580 +repage -resize 1024x -gravity south -background "$COLOR" -extent 1024x500 "$T/abajo.png"
	convert -size 1024x320 gradient:"#120903-$COLOR" "$T/cielo.png"
	convert "$T/cielo.png" -gravity north -background "$COLOR" -extent 1024x500 -gravity none -draw "$(estrellas 480 34)" -draw "translate 500,-60 $(estrellas 480 34)" "$T/cielo.png"
	convert -size 1024x234 xc:black -size 1024x70 gradient:black-white -size 1024x196 xc:white -append "$T/corte.png"
	convert "$T/abajo.png" "$T/corte.png" -alpha off -compose CopyOpacity -composite "$T/abajo.png"
	convert "$T/cielo.png" "$T/abajo.png" -composite \
		-fill "$CREMA" -font $FUENTE -gravity north -pointsize 92 -kerning 14 -annotate +7+62 'COSMOLIA' \
		-fill "$ORO" -pointsize 28 -kerning 1 -annotate +0+186 'Take off. Aim. Brake. Land.' -depth 8 PNG24:$PLAY/featureGraphic.png
}

"$@"

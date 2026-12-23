#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Genera los assets pintados del juego (assets/tex/*.png) con Pillow.

Estilo de los bocetos: dorados cálidos sobre negro, nubes de cúmulos suaves
con núcleo crema, estrellas con halo, flora en silueta, degradados pintados.
El desenfoque gaussiano real aquí es lo que el juego no puede hacer en
tiempo de ejecución: las texturas salen suaves y pintadas.

Uso:  python3 tools/generar_assets.py
"""
import math
import os
import random

from PIL import Image, ImageChops, ImageDraw, ImageFilter

AQUI = os.path.dirname(os.path.abspath(__file__))
TEX = os.path.join(os.path.dirname(AQUI), "assets", "tex")
random.seed(11)

SOMBRA = ["#150b04", "#1f1005", "#2a1607"]
MEDIOS = ["#452408", "#59300e", "#6d3c13"]
LIT = ["#8f521b", "#a86423", "#c07c2e"]
CALIDO = ["#d99438", "#eeb055", "#ffc97e"]
CREMA = ["#ffe0aa", "#ffefc8", "#fff7e2"]
CHISPAS = ["#fff6e0", "#ffdf9e", "#ffbe63", "#ff9d3d", "#e5761d"]
PESOS = [3, 4, 3, 2, 1]
SILUETA = "#0a0503"


def nueva(w, h):
    return Image.new("RGBA", (w, h), (0, 0, 0, 0))


def hexa(c):
    c = c.lstrip("#")
    return tuple(int(c[i:i + 2], 16) for i in (0, 2, 4))


def poner(img, x, y, color, alpha, radio=None):
    """Pinta un punto suave (círculo con alfa) con wrap horizontal/vertical."""
    d = ImageDraw.Draw(img)
    r = radio if radio else 1.0
    color = hexa(color) if isinstance(color, str) else color
    fill = color + (alpha,)
    xs = [x]
    ys = [y]
    w, h = img.size
    if x < r + 2:
        xs.append(x + w)
    if x > w - r - 2:
        xs.append(x - w)
    if y < r + 2:
        ys.append(y + h)
    if y > h - r - 2:
        ys.append(y - h)
    for px in xs:
        for py in ys:
            d.ellipse([px - r, py - r, px + r, py + r], fill=fill)


# ---------------- estrellas ----------------
def estrellas(w=512, h=512, semilla=7):
    """Campo estelar suave: cada estrella es un núcleo redondo (radio >= 1.2 px)
    sobre un halo difuso, nunca un píxel duro ni un anillo de contorno."""
    rnd = random.Random(semilla)
    base = nueva(w, h)
    glow = nueva(w, h)
    # campo uniforme: núcleo suave + halo de todos
    for _ in range(650):
        x, y = rnd.uniform(0, w), rnd.uniform(0, h)
        r = 1.2 + pow(rnd.random(), 3.0) * 2.4
        color = rnd.choices(CHISPAS, weights=PESOS)[0]
        alpha = int(140 + 115 * rnd.random())
        poner(base, x, y, color, alpha, r)
        poner(glow, x, y, color, 46, r * 3.0)
    # cúmulos globulares
    for _ in range(4):
        cx, cy = rnd.uniform(0, w), rnd.uniform(0, h)
        cr = rnd.uniform(30, 70)
        for _ in range(110):
            x = cx + rnd.gauss(0, cr * 0.5)
            y = cy + rnd.gauss(0, cr * 0.5)
            r = 1.2 + rnd.random() * 1.6
            poner(base, x % w, y % h, rnd.choices(CHISPAS, weights=PESOS)[0],
                  int(150 + 105 * rnd.random()), r)
        dg = ImageDraw.Draw(glow)
        dg.ellipse([cx - cr, cy - cr, cx + cr, cy + cr], fill=hexa(CALIDO[0]) + (26,))
    # estrellas destacadas: halo difuso generoso (sin anillos duros)
    for _ in range(6):
        x, y = rnd.uniform(0, w), rnd.uniform(0, h)
        r = rnd.uniform(2.2, 4.0)
        poner(base, x, y, CREMA[1], 255, r)
        poner(glow, x, y, CREMA[0], 90, r * 4.0)
    base = base.filter(ImageFilter.GaussianBlur(0.9))
    glow = glow.filter(ImageFilter.GaussianBlur(3.0))
    out = Image.alpha_composite(glow, base)
    return out


# ---------------- nubes ----------------
def nubes(w=1024, h=384, semilla=3):
    rnd = random.Random(semilla)
    base = nueva(w, h)
    glow = nueva(w, h)
    centros = [0.13, 0.40, 0.66, 0.91]
    for c in centros:
        cx = c * w + rnd.uniform(-30, 30)
        cy = h * rnd.uniform(0.30, 0.62)
        rx = rnd.uniform(48, 88)
        ry = rnd.uniform(30, 50)
        # subbase cálida translúcida (con wrap horizontal: sin costuras al
        # teselar la capa)
        for ox in (-w, 0, w):
            ImageDraw.Draw(glow).ellipse([cx - rx * 1.4 + ox, cy - ry * 1.5,
                                          cx + rx * 1.4 + ox, cy + ry * 1.5],
                                         fill=hexa(CALIDO[0]) + (26,))
        n = rnd.randint(24, 34)
        for i in range(n):
            t = (i + 0.5) / n
            # posición dentro del cúmulo: bulto redondo con ruido
            px = cx + (t - 0.5) * rx * 1.7 + rnd.gauss(0, rx * 0.14)
            py = cy - math.sin(PI * t) * ry * 0.8 + rnd.gauss(0, ry * 0.26)
            r = rnd.uniform(7, 22) * (0.5 + 0.5 * math.sin(PI * t))
            alto = (cy + ry - py) / (2 * ry)  # 0 abajo, 1 arriba
            if alto > 0.72:
                color = rnd.choices(CREMA, weights=[4, 3, 2])[0]
            elif alto > 0.45:
                color = rnd.choices(CALIDO, weights=[3, 4, 3])[0]
            elif alto > 0.22:
                color = rnd.choices(LIT, weights=[3, 4, 3])[0]
            else:
                color = rnd.choices(MEDIOS + SOMBRA, weights=[3, 3, 3, 2, 2, 2])[0]
            poner(base, px, py, color, 235, r)
        # discos nítidos crema (como los bocetos), con wrap horizontal
        for _ in range(rnd.randint(3, 6)):
            px = cx + rnd.gauss(0, rx * 0.5)
            py = cy - rnd.uniform(0.2, 1.0) * ry
            r = rnd.uniform(3.5, 9)
            for ox in (-w, 0, w):
                ImageDraw.Draw(base).ellipse([px - r + ox, py - r, px + r + ox, py + r],
                                             fill=hexa(rnd.choice(CREMA + ["#fff7e2"])) + (235,))
    base = base.filter(ImageFilter.GaussianBlur(3.0))
    glow = glow.filter(ImageFilter.GaussianBlur(9.0))
    return Image.alpha_composite(glow, base)


PI = math.pi


# ---------------- flora ----------------
def trazo(d, x, y0, y1, g0, g1, color, inclin=0.0):
    """Trazo cónico de grosor g0 (base) a g1 (punta). Pasos adaptativos: el
    separación entre círculos nunca supera su radio, así el trazo es continuo
    y no una matriz de puntos suelta (nada de píxel art)."""
    dist = abs(y1 - y0)
    pasos = max(6, int(math.ceil(dist / max(0.7, min(g0, g1) * 0.8))))
    for s in range(pasos + 1):
        t = s / float(pasos)
        px = x + inclin * t * t
        py = y0 + (y1 - y0) * t
        r = g0 + (g1 - g0) * t
        d.ellipse([px - r, py - r, px + r, py + r], fill=hexa(color) + (255,))


def flora(w=1024, h=320, semilla=5):
    rnd = random.Random(semilla)
    img = nueva(w, h)
    d = ImageDraw.Draw(img)
    # bultos del suelo
    for _ in range(40):
        x = rnd.uniform(-20, w + 20)
        rx = rnd.uniform(20, 80)
        ry = rnd.uniform(6, 26)
        d.ellipse([x - rx, h - ry * 0.7, x + rx, h + ry], fill=hexa(SILUETA) + (255,))
    # juncos finos, algunos altísimos (radio mínimo 1.5: sin píxel duro)
    for _ in range(130):
        x = rnd.uniform(4, w - 4)
        alto = rnd.uniform(0.12, 1.02) * h
        inclin = rnd.gauss(0, h * 0.05)
        trazo(d, x, h - 2, h - alto, rnd.uniform(1.5, 2.8), 0.9, SILUETA, inclin)
    # tallos de maíz con hojas
    for _ in range(16):
        x = rnd.uniform(4, w - 4)
        alto = rnd.uniform(0.3, 0.85) * h
        trazo(d, x, h - 2, h - alto, 2.6, 1.0, SILUETA, rnd.gauss(0, 4))
        hojas = rnd.randint(4, 7)
        for j in range(hojas):
            t = rnd.uniform(0.25, 0.95)
            ly = h - alto * t
            lado = 1 if rnd.random() < 0.5 else -1
            largo = alto * rnd.uniform(0.08, 0.2)
            nl = max(8, int(largo / 0.8))
            for s in range(nl + 1):
                tt = s / float(nl)
                r = 2.6 - 1.7 * tt  # trazo cónico suave, no matriz de puntos
                px = x + lado * largo * tt
                py = ly - largo * 0.5 * tt * tt
                d.ellipse([px - r, py - r, px + r, py + r], fill=hexa(SILUETA) + (255,))
    # arbolitos de copa en capas
    for _ in range(7):
        x = rnd.uniform(10, w - 10)
        alto = rnd.uniform(0.35, 0.8) * h
        top = h - alto
        trazo(d, x, h - 2, top + alto * 0.45, 3.0, 1.6, SILUETA, 0)
        capas = rnd.randint(4, 6)
        for c in range(capas):
            t = c / (capas - 1.0)
            ly = top + alto * 0.5 * t
            ancho = alto * 0.30 * (1.0 - t * 0.75)
            for lado in (-1, 1):
                nc = max(8, int(ancho / 1.2))
                for s in range(nc + 1):
                    tt = s / float(nc)
                    px = x + lado * ancho * tt
                    py = ly - alto * 0.06 * tt
                    r = 3.4 - 2.0 * tt
                    d.ellipse([px - r, py - r, px + r, py + r], fill=hexa(SILUETA) + (255,))
    # arbustos redondos
    for _ in range(10):
        x = rnd.uniform(4, w - 4)
        r = rnd.uniform(8, 22)
        for b in range(rnd.randint(3, 6)):
            bx = x + rnd.gauss(0, r * 0.5)
            by = h - rnd.uniform(0.0, 0.35) * h + rnd.gauss(0, r * 0.2)
            br = r * rnd.uniform(0.5, 1.0)
            d.ellipse([bx - br, by - br, bx + br, by + br], fill=hexa(SILUETA) + (255,))
    # borde suave pintado: silueta con caída difusa, nada de escalones
    return img.filter(ImageFilter.GaussianBlur(1.8))


# ---------------- cielo ----------------
def cielo(w=64, h=512):
    img = Image.new("RGB", (w, h))
    stops = [(0.0, "#050302"), (0.42, "#140a05"), (0.68, "#2a1607"),
             (0.84, "#452408"), (1.0, "#6d3c13")]
    px = img.load()
    for y in range(h):
        t = y / (h - 1.0)
        for i in range(len(stops) - 1):
            t0, c0 = stops[i]
            t1, c1 = stops[i + 1]
            if t0 <= t <= t1:
                u = (t - t0) / (t1 - t0)
                u = u * u * (3 - 2 * u)  # smoothstep
                a, b = hexa(c0), hexa(c1)
                col = tuple(int(a[k] + (b[k] - a[k]) * u) for k in range(3))
                for x in range(w):
                    px[x, y] = col
                break
    img = img.convert("RGBA")
    # manchas de nebulosa suaves
    glow = nueva(w, h)
    rnd = random.Random(11)
    for _ in range(5):
        cx, cy = rnd.uniform(0, w), rnd.uniform(h * 0.1, h * 0.85)
        rx, ry = rnd.uniform(w * 0.5, w * 1.4), rnd.uniform(8, 30)
        ImageDraw.Draw(glow).ellipse([cx - rx, cy - ry, cx + rx, cy + ry],
                                     fill=hexa(CALIDO[0]) + (rnd.randint(18, 34),))
    glow = glow.filter(ImageFilter.GaussianBlur(10))
    return Image.alpha_composite(glow, img)


# ---------------- discos ----------------
def disco(w, base, sombra, crateres=0, halo_w=0.10, halo_al=46):
    """Disco pintado píxel a píxel: sombreado radial (centro claro → borde
    más oscuro), borde antialiased con smoothstep y halo exterior gaussiano
    continuo con el disco (sin borde duro ni cuadro)."""
    img = nueva(w, w)
    px = img.load()
    c = w / 2.0
    # margen para que el halo gaussiano se apague antes de llegar al borde de
    # la textura (sin margen queda recortado en cuadro en los medios de lado)
    r = w / 2.0 - 2.0 - int(0.26 * (w / 2.0))
    b_rgb, s_rgb = hexa(base), hexa(sombra)
    halo_rgb = hexa(CALIDO[0])
    for y in range(w):
        dy = (y - c) / r
        for x in range(w):
            dx = (x - c) / r
            d = math.sqrt(dx * dx + dy * dy)
            if d <= 1.0:
                t = d * d * (3.0 - 2.0 * d)  # smoothstep radial
                col = tuple(int(b_rgb[k] + (s_rgb[k] - b_rgb[k]) * t) for k in range(3))
                al = min(1.0, (1.0 - d) * r / 1.5)  # borde antialiased
            elif halo_w > 0.0:
                al = halo_al * math.exp(-pow((d - 1.0) / halo_w, 2.0)) / 255.0
                col = halo_rgb
            else:
                continue
            px[x, y] = col + (int(255 * al),)
    # cráteres tenues, recortados al disco
    mask = Image.new("L", (w, w), 0)
    ImageDraw.Draw(mask).ellipse([c - r, c - r, c + r, c + r], fill=255)
    rnd = random.Random(4)
    for i in range(crateres):
        a = rnd.uniform(0, 2 * math.pi)
        dd = rnd.uniform(0, r * 0.6)
        kx, ky = c + math.cos(a) * dd, c + math.sin(a) * dd
        kr = rnd.uniform(w * 0.06, w * 0.14)
        cap = nueva(w, w)
        ImageDraw.Draw(cap).ellipse([kx - kr, ky - kr, kx + kr, ky + kr],
                                    fill=hexa(sombra) + (90,))
        cap = cap.filter(ImageFilter.GaussianBlur(kr * 0.5))
        cap.putalpha(ImageChops.multiply(cap.split()[3], mask))
        img = Image.alpha_composite(img, cap)
    return img


def _mancha(w, c, r, sombra, al):
    """Capa con una mancha difusa desplazada abajo-derecha del centro."""
    cap = nueva(w, w)
    ImageDraw.Draw(cap).ellipse([c - r * 0.5, c - r * 0.5, c + r * 1.6, c + r * 1.6],
                                fill=hexa(sombra) + (al,))
    return cap


def planeta(w=256):
    img = nueva(w, w)
    glow = nueva(w, w)
    c = w / 2.0
    R = w * 0.24
    rot = -0.22
    cr, sr = math.cos(rot), math.sin(rot)

    def capa_anillo(frente):
        """Anillo suave: trazo continuo (joint curve) en capa propia, con blur,
        en vez de la cadena de puntos que parecía píxel art."""
        cap = nueva(w, w)
        dd = ImageDraw.Draw(cap)
        run = []
        for s in range(361):
            a = 2 * math.pi * (s % 360) / 360.0
            if (math.sin(a) > 0) == frente:
                ex, ey = math.cos(a) * R * 1.55, math.sin(a) * R * 0.37
                run.append((c + ex * cr - ey * sr, c + ex * sr + ey * cr))
            elif run:
                if len(run) > 1:
                    col = hexa(CREMA[0]) + (200,) if frente else hexa(CALIDO[0]) + (120,)
                    dd.line(run, fill=col, width=4, joint="curve")
                run = []
        return cap.filter(ImageFilter.GaussianBlur(1.2))

    img = Image.alpha_composite(img, capa_anillo(False))
    disc = disco(int(R * 2) + 6, "#f5d9a8", "#c9a878")
    capa = nueva(w, w)
    capa.paste(disc, (int(c - disc.width / 2), int(c - disc.height / 2)), disc)
    img = Image.alpha_composite(img, capa)
    img = Image.alpha_composite(img, capa_anillo(True))
    img = img.filter(ImageFilter.GaussianBlur(0.6))
    glow = nueva(w, w)
    gr = w / 2.0 - 52  # margen > 3*blur: el halo no toca los bordes
    ImageDraw.Draw(glow).ellipse([c - gr, c - gr, c + gr, c + gr],
                                 fill=hexa(CALIDO[0]) + (40,))
    glow = glow.filter(ImageFilter.GaussianBlur(w * 0.06))
    return Image.alpha_composite(glow, img)


def chispa(s=64):
    img = nueva(s, s)
    d = ImageDraw.Draw(img)
    c = s / 2.0
    # de mayor a menor con alfa creciente hacia el centro: el.draw de PIL
    # sobrescribe, así que el último círculo (el centro) manda con alfa pleno
    for i in range(16):
        t = i / 15.0
        r = c * (1.0 - t)
        al = int(255 * t * t)
        d.ellipse([c - r, c - r, c + r, c + r], fill=(255, 247, 226, al))
    return img.filter(ImageFilter.GaussianBlur(1.5))


def suelo(w=64, h=256):
    """Suelo del despegue: horizonte cálido que se hunde en negro, con borde
    superior suave (alfa en rampa) para no dejar costura con el cielo."""
    img = nueva(w, h)
    d = ImageDraw.Draw(img)
    stops = [(0.0, "#6d3c13"), (0.35, "#452408"), (1.0, "#150b04")]
    px = img.load()
    for y in range(h):
        t = y / (h - 1.0)
        for i in range(len(stops) - 1):
            t0, c0 = stops[i]
            t1, c1 = stops[i + 1]
            if t0 <= t <= t1:
                u = (t - t0) / (t1 - t0)
                a, b = hexa(c0), hexa(c1)
                col = tuple(int(a[k] + (b[k] - a[k]) * u) for k in range(3))
                al = min(255, int(255 * (y / 40.0)))  # rampa de alfa arriba
                for x in range(w):
                    px[x, y] = col + (al,)
                break
    # cintas de reflejo cálidas cerca del horizonte
    rnd = random.Random(5)
    for _ in range(8):
        y = rnd.uniform(6, h * 0.3)
        x0 = rnd.uniform(-20, w * 0.5)
        largo = rnd.uniform(8, w * 0.9)
        al = rnd.randint(16, 40)
        d.rectangle([x0, y, x0 + largo, y + rnd.uniform(0.8, 2.0)],
                    fill=hexa(CALIDO[rnd.randint(0, 2)]) + (al,))
    return img.filter(ImageFilter.GaussianBlur(0.6))


def planeta_silueta(w=128):
    """Planeta lejano en silueta casi negra con anillo fino brillante,
    partido en dos (por detrás y por delante) como detalle del cielo."""
    img = nueva(w, w)
    px = img.load()
    c = w / 2.0
    r = w * 0.17
    sil = hexa(SILUETA)
    for y in range(w):
        dy = (y - c) / r
        for x in range(w):
            dx = (x - c) / r
            d = math.sqrt(dx * dx + dy * dy)
            if d <= 1.0:
                al = min(1.0, (1.0 - d) * r / 1.2)
                px[x, y] = sil + (int(255 * al),)
    img = img.filter(ImageFilter.GaussianBlur(0.8))
    d = ImageDraw.Draw(img)
    rot = -0.22
    cr, sr = math.cos(rot), math.sin(rot)

    def anillo(frente, draw):
        run = []
        for s in range(361):
            a = 2 * math.pi * (s % 360) / 360.0
            if (math.sin(a) > 0) == frente:
                ex, ey = math.cos(a) * r * 2.7, math.sin(a) * r * 0.45
                run.append((c + ex * cr - ey * sr, c + ex * sr + ey * cr))
            elif run:
                if len(run) > 1:
                    draw.line(run, fill=hexa(CREMA[0]) + (255,), width=2,
                              joint="curve")
                run = []
        if len(run) > 1:
            draw.line(run, fill=hexa(CREMA[0]) + (255,), width=2, joint="curve")

    capa = nueva(w, w)
    anillo(False, ImageDraw.Draw(capa))
    img = Image.alpha_composite(img, capa)
    capa = nueva(w, w)
    anillo(True, ImageDraw.Draw(capa))
    img = Image.alpha_composite(img, capa)
    return img.filter(ImageFilter.GaussianBlur(0.5))


def circulo(s=64):
    """Círculo para las nubes cúmulo: DISCO OPACO con núcleo plano hasta
    d=0.45 y borde suave en el último 55 % del radio. Con caída radial
    completa cada puff era un degradado y al solaparse todo se lavaba en
    borrón; en el boceto los discos se distinguen unos de otros (con
    borde apenas suave). El desenfoque mínimo no borra la identidad del
    disco. Nada de píxel art."""
    img = nueva(s, s)
    px = img.load()
    c = s / 2.0
    for y in range(s):
        for x in range(s):
            dx = (x - c) / c
            dy = (y - c) / c
            d = math.sqrt(dx * dx + dy * dy)
            if d <= 0.45:
                a = 1.0
            else:
                a = max(0.0, 1.0 - (d - 0.45) / 0.55) ** 1.1
            px[x, y] = (255, 250, 240, int(255 * a))
    return img.filter(ImageFilter.GaussianBlur(0.6))


def main():
    os.makedirs(TEX, exist_ok=True)
    trabajos = [
        ("estrellas_densa.png", estrellas(512, 512, 7)),
        ("estrellas_suelta.png", estrellas(512, 512, 21)),
        ("nubes.png", nubes(1024, 384, 3)),
        ("flora.png", flora(1024, 320, 5)),
        ("cielo.png", cielo(64, 512)),
        ("planeta.png", planeta(256)),
        ("luna.png", disco(192, "#f7ecc8", "#d9c49a", 3, 0.16)),
        ("tierra.png", disco(256, "#eec089", "#a86423")),
        ("planeta_silueta.png", planeta_silueta(128)),
        ("chispa.png", chispa(64)),
        ("circulo.png", circulo(64)),
        ("suelo.png", suelo(64, 256)),
    ]
    for nombre, img in trabajos:
        ruta = os.path.join(TEX, nombre)
        img.save(ruta)
        print("OK", nombre, img.size)


if __name__ == "__main__":
    main()
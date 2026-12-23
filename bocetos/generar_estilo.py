#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Genera los bocetos SVG aproximando el estilo de referencia:
dorados cálidos sobre negro casi absoluto, polvo de estrellas denso,
cúmulos volumétricos orgánicos (desplazados con ruido fractal), siluetas
casi negras en primer plano, reflejos en el agua, viñeta y grano.

Iteración 3: nubes orgánicas (feDisplacementMap), más cantidad (polvo,
galaxias, grano interno), más brillo (núcleos blancos y halos).

Uso:   python3 generar_estilo.py
Sale:  boceto-08..11 .svg (+ .png vía resvg)
"""
import math
import os
import random

AQUI = os.path.dirname(os.path.abspath(__file__))
random.seed(11)

# ---------------- paleta cálida ----------------
CIELO_TOPO = "#050302"
CIELO_MEDIO = "#140a05"
CIELO_CALIDO = "#2b1608"
R_SOMBRAS = ["#150b04", "#1f1005", "#2a1607"]
R_MEDIOS = ["#452408", "#59300e", "#6d3c13"]
R_LIT = ["#8f521b", "#a86423", "#c07c2e"]
R_CALIENTE = ["#d99438", "#eeb055", "#ffc97e"]
R_CREMA = ["#ffe0aa", "#ffefc8", "#fff7e2"]
CHISPAS = ["#fff6e0", "#ffdf9e", "#ffbe63", "#ff9d3d", "#e5761d"]
SILUETA = "#0a0503"
TINTA = "#ffe9c4"
ROSAS = ["#8f4a42", "#a4524a", "#b96a5c"]  # acento contenido para flora/nebulosas
PESOS_CHISPA = [3, 4, 3, 2, 1]
# paleta "polvo lunar" (más gris cálida, para la superficie de la Luna)
L_SOMBRAS = ["#171009", "#211810", "#2b2015"]
L_MEDIOS = ["#3a2c1e", "#4a3826", "#5c4830"]
L_LIT = ["#7a6448", "#94805f", "#b09a78"]
L_CALIENTE = ["#c4ac8c", "#d8c4a4", "#e8d8bc"]
L_CREMA = ["#f4ead4", "#fff7e2", "#ffffff"]


def n1(x):
    return f"{x:.1f}"


def chispa(x, y, r, color, op=1.0):
    return (
        f'<circle cx="{n1(x)}" cy="{n1(y)}" r="{n1(max(0.2, r))}" '
        f'fill="{color}" opacity="{op:.2f}"/>'
    )


def banda_polvo(x0, y0, x1, y1, n, ancho, semilla=0):
    """Cinta diagonal de polvo dorado: cúmulos + dispersión gaussiana."""
    rnd = random.Random(1000 + semilla)
    dx, dy = x1 - x0, y1 - y0
    largo = math.hypot(dx, dy) or 1
    px, py = -dy / largo, dx / largo
    cumulos = [(rnd.random(), rnd.gauss(0, 0.26)) for _ in range(9)]
    fuera = []
    for _ in range(n):
        t = rnd.random() ** 0.9
        cx = x0 + dx * t
        cy = y0 + dy * t
        off = rnd.gauss(0, 1)
        tc, oc = min(cumulos, key=lambda c: abs(c[0] - t))
        off = off * 0.45 + oc * (0.9 - 0.5 * rnd.random())
        disp = off * ancho
        x = cx + px * disp
        y = cy + py * disp
        if rnd.random() < 0.06:
            x += rnd.gauss(0, ancho * 1.7)
            y += rnd.gauss(0, ancho * 1.7)
        r = 0.45 + (rnd.random() ** 2.6) * 2.3
        color = rnd.choices(CHISPAS, weights=PESOS_CHISPA)[0]
        op = 0.5 + 0.5 * rnd.random()
        fuera.append(chispa(x, y, r, color, op))
        if rnd.random() < 0.10:  # chispa grande con halo (más brillo)
            fuera.append(chispa(x, y, r * 3.4, color, 0.12))
            fuera.append(chispa(x, y, r * 1.7, "#fff6e0", 0.28))
    return "".join(fuera)


def campo_estrellas(w, h, n, y0f, y1f, semilla=1):
    rnd = random.Random(500 + semilla)
    fuera = []
    for _ in range(n):
        x = rnd.uniform(0, w)
        y = rnd.uniform(h * y0f, h * y1f)
        r = 0.4 + (rnd.random() ** 3) * 1.5
        color = rnd.choices(CHISPAS, weights=PESOS_CHISPA)[0]
        op = 0.25 + 0.6 * rnd.random()
        fuera.append(chispa(x, y, r, color, op))
        if rnd.random() < 0.05:
            fuera.append(chispa(x, y, r * 4, color, 0.10))
    return "".join(fuera)


def galaxia(cx, cy, R, brazos=2, n=420, semilla=0, angulo=0.0):
    """Galaxia espiral de polvo: bulbo central + brazos logarítmicos."""
    rnd = random.Random(semilla)
    fuera = []
    for _ in range(int(n * 0.22)):  # bulbo
        r = abs(rnd.gauss(0, R * 0.16))
        a = rnd.uniform(0, 2 * math.pi)
        x = cx + math.cos(a) * r * 1.5
        y = cy + math.sin(a) * r * 0.5
        color = rnd.choices(CHISPAS[:2] + R_CREMA, weights=[3, 3, 2, 2, 1])[0]
        fuera.append(chispa(x, y, 0.5 + rnd.random() * 1.4, color, 0.5 + 0.5 * rnd.random()))
    for b in range(brazos):
        off = b * 2 * math.pi / brazos
        for i in range(int(n * 0.78) // brazos):
            t = rnd.random() ** 0.85
            theta = off + t * 3.8
            rr = R * (0.10 + 0.95 * t)
            x = cx + math.cos(theta) * rr * 1.5 + rnd.gauss(0, R * 0.055)
            y = cy + math.sin(theta) * rr * 0.42 + rnd.gauss(0, R * 0.05)
            r = 0.4 + (rnd.random() ** 2.4) * 1.8
            color = rnd.choices(CHISPAS, weights=PESOS_CHISPA)[0]
            fuera.append(chispa(x, y, r, color, 0.4 + 0.6 * rnd.random()))
    fuera.append(f'<ellipse cx="{n1(cx)}" cy="{n1(cy)}" rx="{n1(R * 0.5)}" ry="{n1(R * 0.16)}" fill="#ffe0aa" opacity="0.16" filter="url(#suave12)"/>')
    return f'<g transform="rotate({angulo} {n1(cx)} {n1(cy)})">{"".join(fuera)}</g>'


def nebulosa(cx, cy, rx, ry, color, op, semilla=0):
    rnd = random.Random(semilla)
    fuera = []
    for _ in range(6):
        x = cx + rnd.gauss(0, rx * 0.3)
        y = cy + rnd.gauss(0, ry * 0.3)
        fuera.append(
            f'<ellipse cx="{n1(x)}" cy="{n1(y)}" rx="{n1(rx * rnd.uniform(0.5, 1.0))}" '
            f'ry="{n1(ry * rnd.uniform(0.5, 1.0))}" fill="{color}" opacity="{op * rnd.uniform(0.5, 1.0):.2f}" filter="url(#suave12)"/>'
        )
    return "".join(fuera)


def masa(cx, cy, R, aplast=0.62, semilla=0, ramps=None):
    """Masa volumétrica orgánica: lóbulos irregulares de círculos pequeños,
    tono según altura, grano interno brillante y resplandor interior; el grupo
    entero se deforma con ruido fractal (filtro 'nube') para romper el círculo."""
    rnd = random.Random(semilla)
    som, med, lit, cal, cre = ramps or (R_SOMBRAS, R_MEDIOS, R_LIT, R_CALIENTE, R_CREMA)
    fuera = []
    lobulos = [(0.0, 0.0, 1.0)]
    for _ in range(rnd.randint(3, 5)):
        a = rnd.uniform(0, 2 * math.pi)
        d = rnd.uniform(0.30, 0.72)
        lobulos.append((math.cos(a) * d, math.sin(a) * d, rnd.uniform(0.32, 0.60)))
    for lx, ly, lr in lobulos:
        nx = cx + lx * R * 1.05
        ny = cy + ly * R * aplast * 0.95
        nR = R * lr
        n_base = int(16 + nR * 1.15)
        for _ in range(n_base):
            a = rnd.uniform(0, 2 * math.pi)
            rr = nR * (0.04 + 0.96 * rnd.random() ** 0.62)
            x = nx + math.cos(a) * rr * 1.22
            y = ny + math.sin(a) * rr * aplast
            h = (cy - y) / max(1e-6, R * aplast)
            t = min(1.0, max(0.0, 0.5 + 0.62 * h + rnd.gauss(0, 0.18)))
            if t < 0.24:
                col = rnd.choices(som)[0]
            elif t < 0.52:
                col = rnd.choices(med)[0]
            elif t < 0.78:
                col = rnd.choices(lit)[0]
            elif t < 0.92:
                col = rnd.choices(cal)[0]
            else:
                col = rnd.choices(cre)[0]
            r = nR * (0.055 + 0.125 * rnd.random())
            x += rnd.gauss(0, r * 0.35)
            y += rnd.gauss(0, r * 0.35)
            fuera.append(chispa(x, y, r, col, 1.0))
    # brotes de coliflor en el perímetro: bordes orgánicos sin marblear
    for _ in range(rnd.randint(7, 10)):
        a = rnd.uniform(0, 2 * math.pi)
        rr = R * (0.92 + 0.18 * rnd.random())
        bx = cx + math.cos(a) * rr * 1.22
        by = cy + math.sin(a) * rr * aplast
        h = (cy - by) / max(1e-6, R * aplast)
        col = rnd.choices(cal + cre, weights=[3, 2, 2, 1, 1, 1])[0] if h > -0.2 else rnd.choices(som + med, weights=[2, 1, 1, 1, 1, 1])[0]
        for _ in range(rnd.randint(4, 8)):
            br = nR * (0.04 + 0.07 * rnd.random())
            fuera.append(chispa(bx + rnd.gauss(0, br * 1.6), by + rnd.gauss(0, br * 1.6), br, col, 0.95))
    # grano interno fino (detalle de cantidad, como la referencia)
    for _ in range(int(R * 0.55)):
        x = cx + rnd.gauss(0, R * 0.60)
        y = cy - abs(rnd.gauss(0, R * 0.34)) - R * 0.08
        r = 0.5 + rnd.random() * 1.5
        col = rnd.choices(CHISPAS[:3], weights=[2, 2, 1])[0]
        fuera.append(chispa(x, y, r, col, 0.35 + 0.5 * rnd.random()))
    # resplandor interior cálido (translucidez)
    fuera.append(
        f'<ellipse cx="{n1(cx)}" cy="{n1(cy - R * aplast * 0.30)}" rx="{n1(R * 0.62)}" '
        f'ry="{n1(R * aplast * 0.42)}" fill="{cal[1]}" opacity="0.30" filter="url(#suave6)"/>'
    )
    fuera.append(
        f'<ellipse cx="{n1(cx)}" cy="{n1(cy - R * aplast * 0.45)}" rx="{n1(R * 0.34)}" '
        f'ry="{n1(R * aplast * 0.26)}" fill="{cre[0]}" opacity="0.35" filter="url(#suave6)"/>'
    )
    return f'<g filter="url(#nube)">{"".join(fuera)}</g>'


def banco_nubes(cx, cy, ancho, alto, n_masas=7, semilla=3, aplast=0.62, ramps=None):
    rnd = random.Random(semilla)
    fuera = []
    fuera.append(
        f'<ellipse cx="{n1(cx)}" cy="{n1(cy)}" rx="{n1(ancho * 0.72)}" '
        f'ry="{n1(alto * 1.2)}" fill="#d99438" opacity="0.16" filter="url(#suave12)"/>'
    )
    for i in range(n_masas):
        t = (i + 0.5) / n_masas
        x = cx + (t - 0.5) * ancho + rnd.gauss(0, ancho * 0.05)
        arco = math.sin(math.pi * t)
        y = cy - arco * alto * 0.30 + rnd.gauss(0, alto * 0.14)
        R = alto * (0.50 + 0.55 * rnd.random()) * (0.55 + 0.45 * arco)
        fuera.append(masa(x, y, R, aplast=aplast, semilla=semilla * 97 + i * 13 + 1, ramps=ramps))
    return "".join(fuera)


def tallo_maiz(x, y_base, alto, grosor=2.4, semilla=0):
    """Tallo de maíz en silueta: tronco cónico + hojas cónicas rellenas."""
    rnd = random.Random(int(x * 3 + y_base))
    x2 = x + rnd.gauss(0, alto * 0.05)
    fuera = [
        f'<path d="M {n1(x - grosor)},{n1(y_base)} '
        f'Q {n1(x - grosor * 0.4)},{n1(y_base - alto * 0.5)} {n1(x2 - 0.7)},{n1(y_base - alto)} '
        f'L {n1(x2 + 0.7)},{n1(y_base - alto)} '
        f'Q {n1(x + grosor * 0.4)},{n1(y_base - alto * 0.5)} {n1(x + grosor)},{n1(y_base)} Z" '
        f'fill="{SILUETA}"/>'
    ]
    for _ in range(rnd.randint(5, 8)):
        yy = y_base - alto * rnd.uniform(0.25, 0.92)
        lado = rnd.choice((-1, 1))
        largo = alto * rnd.uniform(0.09, 0.22)
        sag = rnd.uniform(0.12, 0.32) * largo
        fuera.append(
            f'<path d="M {n1(x)},{n1(yy)} '
            f'Q {n1(x + lado * largo * 0.55)},{n1(yy - sag)} {n1(x + lado * largo)},{n1(yy - largo * 0.55)} '
            f'Q {n1(x + lado * largo * 0.50)},{n1(yy + sag * 0.45)} {n1(x + lado * 1.4)},{n1(yy + grosor * 0.9)} Z" '
            f'fill="{SILUETA}"/>'
        )
    if rnd.random() < 0.30:
        fuera.append(
            f'<path d="M {n1(x + grosor * 0.9)},{n1(y_base)} '
            f'Q {n1(x + grosor * 0.2)},{n1(y_base - alto * 0.5)} {n1(x2)},{n1(y_base - alto)}" '
            f'stroke="#c07c2e" stroke-width="0.8" fill="none" opacity="0.30"/>'
        )
    return "".join(fuera)


def juncos(y, w, n, hmin, hmax, semilla=0):
    rnd = random.Random(semilla)
    fuera = []
    for _ in range(n):
        x = rnd.uniform(0, w)
        h = rnd.uniform(hmin, hmax)
        lean = rnd.gauss(0, h * 0.12)
        fuera.append(
            f'<path d="M {n1(x)},{n1(y)} q {n1(lean)},{n1(-h * 0.5)} {n1(lean * 1.6)},{n1(-h)}" '
            f'stroke="{SILUETA}" stroke-width="{n1(rnd.uniform(0.8, 1.8))}" fill="none"/>'
        )
    return "".join(fuera)


def suelo_campo(y, w, n, semilla=0):
    rnd = random.Random(semilla)
    fuera = [f'<rect x="0" y="{n1(y)}" width="{w}" height="400" fill="{SILUETA}"/>']
    for _ in range(n):
        x = rnd.uniform(-20, w + 20)
        rx = rnd.uniform(18, 70)
        ry = rnd.uniform(6, 20)
        fuera.append(f'<ellipse cx="{n1(x)}" cy="{n1(y + 4)}" rx="{n1(rx)}" ry="{n1(ry)}" fill="{SILUETA}"/>')
    return f'<g filter="url(#desenfoque)">{"".join(fuera)}</g>'


def banda_reflejo(y0, y1, w, n=70, semilla=9):
    rnd = random.Random(semilla)
    fuera = [f'<rect x="0" y="{n1(y0)}" width="{w}" height="{n1(y1 - y0)}" fill="#0c0602" opacity="0.88"/>']
    for _ in range(10):
        x = rnd.uniform(0, w)
        y = rnd.uniform(y0, y1)
        fuera.append(
            f'<ellipse cx="{n1(x)}" cy="{n1(y)}" rx="{n1(rnd.uniform(30, 120))}" '
            f'ry="{n1(rnd.uniform(4, 12))}" fill="#d99438" opacity="{rnd.uniform(0.05, 0.10):.2f}" filter="url(#suave6)"/>'
        )
    colores = ["#d99438", "#eeb055", "#ffc97e", "#fff6e0"]
    pesos = [4, 3, 2, 1]
    for _ in range(n):
        y = rnd.uniform(y0, y1)
        x = rnd.uniform(-40, w)
        largo = rnd.uniform(6, 110)
        op = 0.05 + 0.30 * rnd.random()
        color = rnd.choices(colores, weights=pesos)[0]
        fuera.append(
            f'<rect x="{n1(x)}" y="{n1(y)}" width="{n1(largo)}" '
            f'height="{n1(rnd.uniform(0.8, 2.4))}" fill="{color}" opacity="{op:.2f}"/>'
        )
    return "".join(fuera)


def arbol(x, y_base, alto, semilla=0):
    """Árbol en silueta: tronco + copa de elipses, rima cálida ocasional."""
    rnd = random.Random(semilla)
    fuera = []
    tronco = alto * 0.42
    fuera.append(
        f'<path d="M {n1(x - alto * 0.03)},{n1(y_base)} L {n1(x - alto * 0.015)},{n1(y_base - tronco)} '
        f'L {n1(x + alto * 0.015)},{n1(y_base - tronco)} L {n1(x + alto * 0.03)},{n1(y_base)} Z" fill="{SILUETA}"/>'
    )
    cy = y_base - tronco - alto * 0.26
    for _ in range(rnd.randint(4, 7)):
        dx = rnd.gauss(0, alto * 0.10)
        dy = rnd.gauss(0, alto * 0.07)
        rx = alto * rnd.uniform(0.10, 0.20)
        fuera.append(f'<ellipse cx="{n1(x + dx)}" cy="{n1(cy + dy)}" rx="{n1(rx)}" ry="{n1(rx * rnd.uniform(0.6, 0.9))}" fill="{SILUETA}"/>')
    if rnd.random() < 0.35:
        fuera.append(f'<ellipse cx="{n1(x - alto * 0.06)}" cy="{n1(cy - alto * 0.06)}" rx="{n1(alto * 0.10)}" ry="{n1(alto * 0.07)}" fill="#c07c2e" opacity="0.22" filter="url(#suave6)"/>')
    return "".join(fuera)


def arbusto(x, y_base, r, semilla=0):
    rnd = random.Random(semilla)
    fuera = []
    for _ in range(rnd.randint(3, 5)):
        ry = r * rnd.uniform(0.4, 0.8)
        fuera.append(f'<ellipse cx="{n1(x + rnd.gauss(0, r * 0.5))}" cy="{n1(y_base - ry * 0.4)}" rx="{n1(ry * 1.3)}" ry="{n1(ry)}" fill="{SILUETA}"/>')
    return "".join(fuera)


def flores(x, y_base, w, n, semilla=0):
    """Racimos de flor en acento rosado/crema: un poco de color contenido."""
    rnd = random.Random(semilla)
    fuera = []
    for _ in range(n):
        cx = x + rnd.gauss(0, w * 0.18)
        cy = y_base + rnd.gauss(0, 6)
        color = rnd.choices(ROSAS + R_CREMA[:1], weights=[3, 2, 1, 1])[0]
        fuera.append(chispa(cx, cy, rnd.uniform(1.6, 3.0), color, 0.9))
    return "".join(fuera)


def cumulo_estrellas(cx, cy, r, n, semilla=0):
    """Cúmulo globular denso: detalle celeste sin robar protagonismo."""
    rnd = random.Random(semilla)
    fuera = []
    for _ in range(n):
        x = cx + rnd.gauss(0, r * 0.5)
        y = cy + rnd.gauss(0, r * 0.5)
        color = rnd.choices(CHISPAS, weights=PESOS_CHISPA)[0]
        fuera.append(chispa(x, y, 0.4 + rnd.random() * 1.2, color, 0.5 + 0.5 * rnd.random()))
    fuera.append(f'<circle cx="{n1(cx)}" cy="{n1(cy)}" r="{n1(r * 1.4)}" fill="url(#halo)" opacity="0.10" filter="url(#suave6)"/>')
    return "".join(fuera)


def agujero_negro(cx, cy, r, semilla=0):
    """Agujero negro pequeño: disco de acreción cálido + horizonte de sucesos."""
    fuera = []
    fuera.append(f'<ellipse cx="{n1(cx)}" cy="{n1(cy)}" rx="{n1(r * 2.6)}" ry="{n1(r * 0.8)}" fill="none" stroke="#ffdf9e" stroke-width="{n1(r * 0.35)}" opacity="0.45" filter="url(#suave6)" transform="rotate(-14 {n1(cx)} {n1(cy)})"/>')
    fuera.append(f'<ellipse cx="{n1(cx)}" cy="{n1(cy)}" rx="{n1(r * 2.6)}" ry="{n1(r * 0.8)}" fill="none" stroke="#fff7e2" stroke-width="{n1(r * 0.14)}" opacity="0.8" transform="rotate(-14 {n1(cx)} {n1(cy)})"/>')
    fuera.append(f'<circle cx="{n1(cx)}" cy="{n1(cy)}" r="{n1(r * 1.6)}" fill="url(#halo)" opacity="0.35" filter="url(#suave6)"/>')
    fuera.append(f'<circle cx="{n1(cx)}" cy="{n1(cy)}" r="{n1(r * 0.85)}" fill="#020101"/>')
    return "".join(fuera)


def pulsar(cx, cy, r, semilla=0):
    """Pulsar: núcleo brillante, haces y anillos de onda."""
    rnd = random.Random(semilla)
    ang = rnd.uniform(-30, 30)
    fuera = [f'<g transform="rotate({ang:.0f} {n1(cx)} {n1(cy)})">']
    fuera.append(f'<path d="M {n1(cx)},{n1(cy)} L {n1(cx - r * 0.5)},{n1(cy - r * 7)} L {n1(cx + r * 0.5)},{n1(cy - r * 7)} Z" fill="#ffdf9e" opacity="0.10"/>')
    fuera.append(f'<path d="M {n1(cx)},{n1(cy)} L {n1(cx - r * 0.5)},{n1(cy + r * 7)} L {n1(cx + r * 0.5)},{n1(cy + r * 7)} Z" fill="#ffdf9e" opacity="0.08"/>')
    fuera.append(f'<circle cx="{n1(cx)}" cy="{n1(cy)}" r="{n1(r * 3)}" fill="url(#halo)" opacity="0.5"/>')
    fuera.append(f'<circle cx="{n1(cx)}" cy="{n1(cy)}" r="{n1(r * 2.2)}" fill="none" stroke="#ffcf7d" stroke-width="0.8" opacity="0.35"/>')
    fuera.append(f'<circle cx="{n1(cx)}" cy="{n1(cy)}" r="{n1(r * 3.6)}" fill="none" stroke="#ffcf7d" stroke-width="0.6" opacity="0.2"/>')
    fuera.append(chispa(cx, cy, r, "#fff7e2", 1.0))
    fuera.append("</g>")
    return "".join(fuera)


DEFS = """
<defs>
  <linearGradient id="cielo" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0" stop-color="#050302"/>
    <stop offset="0.45" stop-color="#140a05"/>
    <stop offset="0.78" stop-color="#2b1608"/>
    <stop offset="1" stop-color="#3a1d0a"/>
  </linearGradient>
  <radialGradient id="halo">
    <stop offset="0" stop-color="#ffe0aa" stop-opacity="0.95"/>
    <stop offset="1" stop-color="#ffe0aa" stop-opacity="0"/>
  </radialGradient>
  <radialGradient id="vin" cx="0.5" cy="0.42" r="0.85">
    <stop offset="0" stop-color="#000000" stop-opacity="0"/>
    <stop offset="0.60" stop-color="#000000" stop-opacity="0"/>
    <stop offset="1" stop-color="#000000" stop-opacity="0.62"/>
  </radialGradient>
  <filter id="desenfoque" x="-40%" y="-40%" width="180%" height="180%">
    <feGaussianBlur stdDeviation="2.2"/>
  </filter>
  <filter id="suave6" x="-60%" y="-60%" width="220%" height="220%">
    <feGaussianBlur stdDeviation="6"/>
  </filter>
  <filter id="suave12" x="-80%" y="-80%" width="260%" height="260%">
    <feGaussianBlur stdDeviation="12"/>
  </filter>
  <filter id="nube" x="-35%" y="-35%" width="170%" height="170%">
    <feGaussianBlur stdDeviation="2.6"/>
  </filter>
  <filter id="grano">
    <feTurbulence type="fractalNoise" baseFrequency="0.8" numOctaves="2" seed="7"/>
    <feColorMatrix type="matrix" values="0 0 0 0 1  0 0 0 0 0.82  0 0 0 0 0.55  0 0 0 0.05 0"/>
  </filter>
</defs>
"""


def cabecera(w, h):
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {w} {h}" '
        f'font-family="DejaVu Sans, sans-serif">' + DEFS
    )


# ---------------- boceto 08: estudio de estilo (vertical) ----------------
def boceto_08():
    W, H = 900, 1400
    fuera = [cabecera(W, H)]
    fuera.append(f'<rect width="{W}" height="{H}" fill="url(#cielo)"/>')
    # galaxias de fondo + nebulosas: más vida en el cielo
    fuera.append(galaxia(W * 0.30, H * 0.10, 300, brazos=2, n=520, semilla=41, angulo=-14))
    fuera.append(galaxia(W * 0.82, H * 0.30, 110, brazos=2, n=220, semilla=42, angulo=24))
    fuera.append(nebulosa(W * 0.70, H * 0.16, 150, 60, "#d99438", 0.07, semilla=43))
    fuera.append(nebulosa(W * 0.18, H * 0.34, 120, 50, "#eeb055", 0.06, semilla=44))
    fuera.append(campo_estrellas(W, H, 900, 0.0, 0.5, semilla=1))
    # detalles celestes pequeños: cúmulos globulares, agujero negro, pulsar
    fuera.append(cumulo_estrellas(W * 0.62, H * 0.075, 26, 90, semilla=45))
    fuera.append(cumulo_estrellas(W * 0.10, H * 0.52, 20, 60, semilla=46))
    fuera.append(agujero_negro(W * 0.90, H * 0.60, 9, semilla=47))
    fuera.append(pulsar(W * 0.47, H * 0.055, 3, semilla=48))
    fuera.append(nebulosa(W * 0.58, H * 0.10, 110, 44, "#a4524a", 0.06, semilla=49))
    # cinta galáctica principal + una segunda más fina cruzándola
    fuera.append(banda_polvo(W * 0.08, H * 0.015, W * 0.80, H * 0.50, 900, W * 0.070, semilla=2))
    fuera.append(banda_polvo(W * 0.55, H * 0.02, W * 0.95, H * 0.42, 380, W * 0.045, semilla=12))
    # resplandor cálido central detrás de los cúmulos
    fuera.append(f'<ellipse cx="{W * 0.52}" cy="{H * 0.40}" rx="{W * 0.52}" ry="{H * 0.26}" fill="url(#halo)" opacity="0.22" filter="url(#suave12)"/>')
    # torre de cúmulos orgánica anclada al horizonte
    fuera.append(masa(W * 0.50, H * 0.285, 150, semilla=101))
    fuera.append(masa(W * 0.335, H * 0.415, 100, semilla=102))
    fuera.append(masa(W * 0.665, H * 0.435, 92, semilla=103))
    fuera.append(masa(W * 0.475, H * 0.545, 62, semilla=104))
    fuera.append(masa(W * 0.545, H * 0.615, 46, semilla=105))
    # banco de nubes en el horizonte
    fuera.append(banco_nubes(W * 0.5, H * 0.665, W * 1.05, 88, n_masas=9, semilla=4))
    # resplandor de horizonte
    fuera.append(f'<ellipse cx="{W * 0.5}" cy="{H * 0.70}" rx="{W * 0.62}" ry="{H * 0.070}" fill="url(#halo)" opacity="0.55" filter="url(#suave12)"/>')
    # polvo suspendido sobre los cúmulos
    fuera.append(campo_estrellas(W, H, 160, 0.20, 0.62, semilla=7))
    # campo de maíz en silueta
    rnd = random.Random(21)
    # arbolitos del fondo recortados contra el resplandor del horizonte
    for i in range(10):
        x = rnd.uniform(0, W)
        fuera.append(arbol(x, H * 0.795 + rnd.uniform(-4, 6), rnd.uniform(50, 130), semilla=900 + i))
    for i in range(120):
        x = rnd.uniform(0, W)
        fuera.append(tallo_maiz(x, H * 0.80 + rnd.uniform(-6, 10), rnd.uniform(40, 110), 1.8, semilla=i))
    fuera.append(suelo_campo(H * 0.815, W, 40, semilla=22))
    fuera.append(juncos(H * 0.822, W, 150, 26, 90, semilla=23))
    for i in range(46):
        x = rnd.uniform(0, W)
        fuera.append(tallo_maiz(x, H * 0.845 + rnd.uniform(-8, 12), rnd.uniform(110, 260), 2.6, semilla=200 + i))
    for i in range(16):
        x = rnd.uniform(-10, W * 0.16)
        fuera.append(tallo_maiz(x, H * 0.86 + rnd.uniform(-10, 10), rnd.uniform(300, 620), 3.0, semilla=400 + i))
    # arbustos y flores con acento rosado contenido
    for i in range(14):
        x = rnd.uniform(0, W)
        fuera.append(arbusto(x, H * 0.838 + rnd.uniform(-4, 6), rnd.uniform(10, 26), semilla=950 + i))
    for i in range(5):
        x = rnd.uniform(0, W)
        fuera.append(flores(x, H * 0.852 + rnd.uniform(-4, 8), 90, 26, semilla=970 + i))
    # suelo + agua reflejada
    fuera.append(f'<rect x="0" y="{H * 0.845}" width="{W}" height="{H * 0.06}" fill="#120803" opacity="0.9"/>')
    fuera.append(banda_reflejo(H * 0.905, H, W, n=90, semilla=9))
    # viñeta y grano
    fuera.append(f'<rect width="{W}" height="{H}" fill="url(#vin)"/>')
    fuera.append(f'<rect width="{W}" height="{H}" filter="url(#grano)"/>')
    fuera.append("</svg>")
    return "".join(fuera)


# ---------------- boceto 09: viewport del juego en el estilo ----------------
def boceto_09():
    W, H = 1280, 720
    fuera = [cabecera(W, H)]
    fuera.append(f'<rect width="{W}" height="{H}" fill="url(#cielo)"/>')
    fuera.append(galaxia(W * 0.30, H * 0.10, 260, brazos=2, n=420, semilla=51, angulo=-12))
    fuera.append(nebulosa(W * 0.72, H * 0.20, 140, 55, "#d99438", 0.06, semilla=52))
    fuera.append(campo_estrellas(W, H, 300, 0.0, 0.42, semilla=5))
    fuera.append(banda_polvo(W * 0.05, 0.0, W * 0.62, H * 0.42, 460, W * 0.065, semilla=6))
    # planeta con anillo arriba a la izquierda
    px, py, pr = W * 0.155, H * 0.16, 62
    fuera.append(f'<ellipse cx="{px}" cy="{py}" rx="{pr * 2.1}" ry="{pr * 0.52}" fill="none" stroke="#eeb055" stroke-width="9" opacity="0.35" transform="rotate(-18 {px} {py})" filter="url(#suave6)"/>')
    fuera.append(f'<circle cx="{px}" cy="{py}" r="{pr}" fill="url(#halo)" opacity="0.55" filter="url(#suave6)"/>')
    fuera.append(f'<circle cx="{px}" cy="{py}" r="{pr * 0.82}" fill="#f4d9a8" opacity="0.92"/>')
    fuera.append(f'<circle cx="{px - 18}" cy="{py - 12}" r="{pr * 0.30}" fill="#fff7e2" opacity="0.8"/>')
    fuera.append(f'<path d="M {px - pr * 2.1},{py} A {pr * 2.1} {pr * 0.52} 0 0 0 {px + pr * 2.1},{py}" fill="none" stroke="#ffdf9e" stroke-width="5" opacity="0.55" transform="rotate(-18 {px} {py})"/>')
    # luna arriba a la derecha
    mx, my = W * 0.87, H * 0.14
    fuera.append(f'<circle cx="{mx}" cy="{my}" r="86" fill="url(#halo)" opacity="0.4" filter="url(#suave6)"/>')
    fuera.append(f'<circle cx="{mx}" cy="{my}" r="34" fill="#ffefc8" opacity="0.9"/>')
    fuera.append(f'<circle cx="{mx - 10}" cy="{my - 8}" r="7" fill="#d9b98a" opacity="0.7"/>')
    fuera.append(f'<circle cx="{mx + 8}" cy="{my + 10}" r="5" fill="#d9b98a" opacity="0.6"/>')
    # cohete
    rx, ry = W * 0.615, H * 0.40
    fuera.append(f'<g transform="rotate(9 {n1(rx)} {n1(ry)})">')
    fuera.append(f'<ellipse cx="{n1(rx)}" cy="{n1(ry)}" rx="58" ry="86" fill="url(#halo)" opacity="0.34" filter="url(#suave6)"/>')
    fuera.append(f'<path d="M {n1(rx - 7)},{n1(ry + 26)} L {n1(rx)},{n1(ry + 92)} L {n1(rx + 7)},{n1(ry + 26)} Z" fill="#ff9d3d" opacity="0.85" filter="url(#desenfoque)"/>')
    fuera.append(f'<path d="M {n1(rx - 4)},{n1(ry + 26)} L {n1(rx)},{n1(ry + 66)} L {n1(rx + 4)},{n1(ry + 26)} Z" fill="#ffc97e"/>')
    fuera.append(f'<path d="M {n1(rx - 2)},{n1(ry + 26)} L {n1(rx)},{n1(ry + 46)} L {n1(rx + 2)},{n1(ry + 26)} Z" fill="#fff7e2"/>')
    fuera.append(f'<path d="M {n1(rx - 8)},{n1(ry + 26)} L {n1(rx - 8)},{n1(ry - 14)} Q {n1(rx)},{n1(ry - 40)} {n1(rx + 8)},{n1(ry - 14)} L {n1(rx + 8)},{n1(ry + 26)} Z" fill="#e8dcc8"/>')
    fuera.append(f'<circle cx="{n1(rx)}" cy="{n1(ry - 6)}" r="4.6" fill="#2a1607"/>')
    fuera.append(f'<path d="M {n1(rx - 8)},{n1(ry + 12)} L {n1(rx - 16)},{n1(ry + 30)} L {n1(rx - 8)},{n1(ry + 24)} Z" fill="#c07c2e"/>')
    fuera.append(f'<path d="M {n1(rx + 8)},{n1(ry + 12)} L {n1(rx + 16)},{n1(ry + 30)} L {n1(rx + 8)},{n1(ry + 24)} Z" fill="#c07c2e"/>')
    fuera.append("</g>")
    # estela de polvo dorado
    fuera.append(banda_polvo(rx - 14, ry + 60, W * 0.42, H * 0.74, 320, 24, semilla=8))
    # mar de nubes
    fuera.append(banco_nubes(W * 0.5, H * 0.80, W * 1.1, 72, n_masas=10, semilla=12))
    fuera.append(banco_nubes(W * 0.62, H * 0.74, W * 0.5, 44, n_masas=5, semilla=13))
    # resplandor de horizonte
    fuera.append(f'<ellipse cx="{W * 0.5}" cy="{H * 0.86}" rx="{W * 0.6}" ry="{H * 0.05}" fill="url(#halo)" opacity="0.5" filter="url(#suave12)"/>')
    # campo en silueta
    rnd = random.Random(31)
    for i in range(6):
        x = rnd.uniform(0, W)
        fuera.append(arbol(x, H * 0.945, rnd.uniform(26, 60), semilla=980 + i))
    fuera.append(cumulo_estrellas(W * 0.45, H * 0.06, 22, 70, semilla=981))
    fuera.append(agujero_negro(W * 0.30, H * 0.52, 7, semilla=982))
    fuera.append(suelo_campo(H * 0.955, W, 30, semilla=32))
    fuera.append(juncos(H * 0.952, W, 100, 14, 46, semilla=33))
    for i in range(70):
        x = rnd.uniform(0, W)
        fuera.append(tallo_maiz(x, H * 0.965, rnd.uniform(24, 70), 1.6, semilla=600 + i))
    # HUD cálido
    hud = "#ffcf7d"
    fuera.append(f'<text x="28" y="44" fill="{hud}" opacity="0.85" font-family="DejaVu Sans Mono, monospace" font-size="17">ALT 012,4 km</text>')
    fuera.append(f'<text x="{W - 28}" y="44" fill="{hud}" opacity="0.85" font-family="DejaVu Sans Mono, monospace" font-size="17" text-anchor="end">VEL 340 m/s</text>')
    fuera.append(f'<text x="{W - 28}" y="{H - 26}" fill="{hud}" opacity="0.85" font-family="DejaVu Sans Mono, monospace" font-size="17" text-anchor="end">T/W 1,4</text>')
    for i in range(12):
        encendida = i < 8
        color = "#ffcf7d" if encendida else "#452408"
        fuera.append(chispa(30 + i * 16, H - 32, 5, color, 0.9 if encendida else 0.7))
    fuera.append(f'<text x="30" y="{H - 46}" fill="{hud}" opacity="0.7" font-family="DejaVu Sans Mono, monospace" font-size="12">COMBUSTIBLE</text>')
    # viñeta y grano
    fuera.append(f'<rect width="{W}" height="{H}" fill="url(#vin)"/>')
    fuera.append(f'<rect width="{W}" height="{H}" filter="url(#grano)"/>')
    fuera.append("</svg>")
    return "".join(fuera)


# ---------------- boceto 10: paleta y técnicas ----------------
def boceto_10():
    W, H = 1280, 640
    fuera = [cabecera(W, H)]
    fuera.append(f'<rect width="{W}" height="{H}" fill="#0d0703"/>')
    fuera.append(f'<rect width="{W}" height="{H}" filter="url(#grano)"/>')
    fuera.append(f'<text x="40" y="56" fill="{TINTA}" font-size="26" font-weight="bold">Boceto 10 — Paleta cálida y técnicas</text>')
    fuera.append(f'<text x="40" y="84" fill="#c07c2e" font-size="15">Lo que define el estilo de referencia, y cómo reproducirlo en Godot.</text>')
    filas = [
        ("Negro cálido", ["#050302", "#140a05", "#2b1608", "#3a1d0a"]),
        ("Sombras/medios", R_SOMBRAS + R_MEDIOS[:1]),
        ("Luz media", R_LIT),
        ("Cálido", R_CALIENTE),
        ("Crema", R_CREMA),
        ("Chispas", CHISPAS),
    ]
    y = 130
    for nombre, colores in filas:
        fuera.append(f'<text x="40" y="{y + 34}" fill="#8f521b" font-size="14">{nombre}</text>')
        for i, c in enumerate(colores):
            x = 220 + i * 96
            fuera.append(f'<rect x="{x}" y="{y}" width="84" height="52" rx="8" fill="{c}" stroke="#2a1607"/>')
            fuera.append(f'<text x="{x + 42}" y="{y + 74}" fill="#6d3c13" font-size="11" text-anchor="middle">{c}</text>')
        y += 78
    tx = 800
    tech = [
        "Polvo dorado: cientos de puntos con",
        "tamaño/opacidad aleatorios",
        "(GPUParticles en Godot).",
        "",
        "Bloom: halo radial aditivo detrás",
        "de cada fuente de luz.",
        "",
        "Cúmulos: masas de círculos con",
        "ruido fractal (desplazamiento) para",
        "romper el círculo; tono vertical.",
        "",
        "Grano: feTurbulence superpuesto.",
        "",
        "Siluetas: primer plano casi negro",
        "con rima cálida en los cantos.",
        "",
        "Reflejo: franja inferior tachonada.",
    ]
    yy = 130
    for linea in tech:
        if linea:
            fuera.append(f'<text x="{tx}" y="{yy + 14}" fill="#a86423" font-size="14" font-family="DejaVu Sans Mono, monospace">{linea}</text>')
        yy += 24
    fuera.append(f'<rect width="{W}" height="{H}" fill="url(#vin)"/>')
    fuera.append("</svg>")
    return "".join(fuera)


# ---------------- boceto 11: in-game, aterrizaje lunar ----------------
def boceto_11():
    W, H = 1280, 720
    ramps = (L_SOMBRAS, L_MEDIOS, L_LIT, L_CALIENTE, L_CREMA)
    fuera = [cabecera(W, H)]
    fuera.append(f'<rect width="{W}" height="{H}" fill="#040302"/>')
    # cielo: polvo denso + galaxia + cúmulos de estrellas
    fuera.append(galaxia(W * 0.62, H * 0.16, 240, brazos=2, n=460, semilla=61, angulo=10))
    fuera.append(nebulosa(W * 0.25, H * 0.22, 150, 60, "#d99438", 0.06, semilla=62))
    fuera.append(nebulosa(W * 0.80, H * 0.42, 90, 36, "#a4524a", 0.05, semilla=64))
    fuera.append(cumulo_estrellas(W * 0.30, H * 0.55, 18, 50, semilla=65))
    fuera.append(campo_estrellas(W, H, 380, 0.0, 0.55, semilla=6))
    fuera.append(banda_polvo(W * 0.30, H * 0.02, W * 0.98, H * 0.44, 420, W * 0.06, semilla=63))
    # la Tierra colgada en el negro, cálida
    ex, ey, er = W * 0.16, H * 0.24, 54
    fuera.append(f'<circle cx="{ex}" cy="{ey}" r="{er * 2.2}" fill="url(#halo)" opacity="0.45" filter="url(#suave6)"/>')
    fuera.append(f'<circle cx="{ex}" cy="{ey}" r="{er}" fill="#f4d9a8" opacity="0.95"/>')
    fuera.append(f'<circle cx="{ex - 14}" cy="{ey - 10}" r="{er * 0.34}" fill="#fff7e2" opacity="0.85"/>')
    fuera.append(f'<circle cx="{ex + 16}" cy="{ey + 14}" r="{er * 0.22}" fill="#d9b98a" opacity="0.6"/>')
    # superficie lunar: masas planas en paleta de polvo
    fuera.append(banco_nubes(W * 0.5, H * 0.86, W * 1.2, 60, n_masas=11, semilla=71, aplast=0.30, ramps=ramps))
    fuera.append(f'<rect x="0" y="{H * 0.90}" width="{W}" height="{H * 0.10}" fill="{L_SOMBRAS[0]}"/>')
    # plataforma de aterrizaje: faldón + luces
    px, py = W * 0.60, H * 0.865
    fuera.append(f'<path d="M {n1(px - 90)},{n1(py + 16)} L {n1(px - 60)},{n1(py)} L {n1(px + 60)},{n1(py)} L {n1(px + 90)},{n1(py + 16)} Z" fill="{L_MEDIOS[1]}" opacity="0.9"/>')
    for i in range(9):
        x = px - 80 + i * 20
        fuera.append(chispa(x, py - 4, 2.6, "#ffdf9e", 0.9))
        fuera.append(chispa(x, py - 4, 7, "#ffcf7d", 0.16))
    # módulo lunar en silueta clara con llama de frenada
    mx, my = W * 0.60, H * 0.70
    fuera.append(f'<g>')
    fuera.append(f'<ellipse cx="{n1(mx)}" cy="{n1(my + 34)}" rx="26" ry="40" fill="url(#halo)" opacity="0.30" filter="url(#suave6)"/>')
    fuera.append(f'<path d="M {n1(mx - 5)},{n1(my + 26)} L {n1(mx)},{n1(my + 62)} L {n1(mx + 5)},{n1(my + 26)} Z" fill="#ffc97e" opacity="0.9" filter="url(#desenfoque)"/>')
    fuera.append(f'<path d="M {n1(mx - 2.5)},{n1(my + 26)} L {n1(mx)},{n1(my + 44)} L {n1(mx + 2.5)},{n1(my + 26)} Z" fill="#fff7e2"/>')
    fuera.append(f'<path d="M {n1(mx - 12)},{n1(my + 22)} L {n1(mx - 8)},{n1(my - 6)} L {n1(mx + 8)},{n1(my - 6)} L {n1(mx + 12)},{n1(my + 22)} Z" fill="#e8dcc8"/>')
    fuera.append(f'<rect x="{n1(mx - 6)}" y="{n1(my - 20)}" width="12" height="14" fill="#d8c4a4"/>')
    fuera.append(f'<circle cx="{n1(mx)}" cy="{n1(my - 13)}" r="3.4" fill="#2a1607"/>')
    # patas
    fuera.append(f'<path d="M {n1(mx - 12)},{n1(my + 20)} L {n1(mx - 22)},{n1(my + 30)} M {n1(mx + 12)},{n1(my + 20)} L {n1(mx + 22)},{n1(my + 30)}" stroke="#e8dcc8" stroke-width="2.4" fill="none"/>')
    fuera.append("</g>")
    # HUD cálido
    hud = "#ffcf7d"
    fuera.append(f'<text x="28" y="44" fill="{hud}" opacity="0.85" font-family="DejaVu Sans Mono, monospace" font-size="17">ALT 000,4 km</text>')
    fuera.append(f'<text x="{W - 28}" y="44" fill="{hud}" opacity="0.85" font-family="DejaVu Sans Mono, monospace" font-size="17" text-anchor="end">V/S 3,2 m/s</text>')
    fuera.append(f'<text x="{W - 28}" y="{H - 26}" fill="{hud}" opacity="0.85" font-family="DejaVu Sans Mono, monospace" font-size="17" text-anchor="end">INCLIN 4°</text>')
    for i in range(12):
        encendida = i < 5
        color = "#ffcf7d" if encendida else "#452408"
        fuera.append(chispa(30 + i * 16, H - 32, 5, color, 0.9 if encendida else 0.7))
    fuera.append(f'<text x="30" y="{H - 46}" fill="{hud}" opacity="0.7" font-family="DejaVu Sans Mono, monospace" font-size="12">COMBUSTIBLE</text>')
    # viñeta y grano
    fuera.append(f'<rect width="{W}" height="{H}" fill="url(#vin)"/>')
    fuera.append(f'<rect width="{W}" height="{H}" filter="url(#grano)"/>')
    fuera.append("</svg>")
    return "".join(fuera)


def main():
    archivos = {
        "boceto-08-estilo.svg": boceto_08(),
        "boceto-09-mundo-estilo.svg": boceto_09(),
        "boceto-10-paleta-calida.svg": boceto_10(),
        "boceto-11-aterrizaje.svg": boceto_11(),
    }
    for nombre, contenido in archivos.items():
        ruta = os.path.join(AQUI, nombre)
        with open(ruta, "w", encoding="utf-8") as fh:
            fh.write(contenido)
        print("escrito", ruta, len(contenido), "bytes")


if __name__ == "__main__":
    main()
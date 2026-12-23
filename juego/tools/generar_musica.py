#!/usr/bin/env python3
"""Compone y sintetiza la música de assets/mus/ (no hay grabaciones). Necesita
numpy y ffmpeg con libvorbis.
Uso: python3 tools/generar_musica.py [capa…]   y después   godot --headless --path . --import

Son cuatro capas de la misma pieza, igual de largas, que suenan a la vez;
scripts/sonido.gd decide cuánto se oye cada una:
  base     acordes largos y bajo: casi siempre
  tierra   arpegio y melodía de caja de música: en el suelo y al llegar
  voz_N    lo mismo en el mundo N de Nivel.LISTA, con su propio instrumento
  espacio  campanas sueltas y un coro alto: lejos de todo
  pulso    un latido sobre La, que cabe en todos los acordes: al alunizar
Todo se escribe en un búfer circular (lo que se sale por el final vuelve por el
principio, eco incluido), así que el ciclo empalma solo."""
import subprocess
import sys
from pathlib import Path
import numpy as np

HZ = 32000
CARPETA = Path(__file__).resolve().parent.parent / "assets" / "mus"
az = np.random.default_rng(5)

NEGRA = 60 / 66
COMPAS = 4 * NEGRA
COMPASES = 16
N = int(round(HZ * COMPAS * COMPASES))
NOTAS = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def hz(nombre):
    """«F#4» -> frecuencia, con La4 = 440."""
    s = NOTAS[nombre[0]] + (1 if "#" in nombre else 0) + 12 * (int(nombre[-1]) + 1)
    return 440.0 * 2 ** ((s - 69) / 12)


# Re mayor, dos compases por acorde: [bajo, voces]
ACORDES = [
    ("D2", ["A3", "D4", "E4", "F#4"]),    # Re con novena
    ("B1", ["A3", "D4", "F#4", "B3"]),    # Si menor 7
    ("G2", ["B3", "D4", "F#4", "A3"]),    # Sol mayor 7
    ("A1", ["A3", "B3", "E4", "D4"]),     # La suspendido
    ("F#2", ["A3", "C#4", "E4", "F#4"]),  # Fa# menor 7
    ("B1", ["B3", "C#4", "D4", "F#4"]),   # Si menor con novena
    ("E2", ["B3", "D4", "F#4", "G3"]),    # Mi menor con novena
    ("A1", ["B3", "D4", "E4", "G3"]),     # La con novena, sin tercera: vuelve a Re
]
# [negra en que entra, nota, cuánto se oye]
MELODIA = [
    (0, "F#5", 1.0), (2, "E5", .8), (4, "D5", .9), (7, "A4", .6),
    (8, "B4", .8), (10, "D5", .8), (12, "F#5", 1.0), (14, "E5", .7),
    (16, "D5", .9), (18, "B4", .7), (20, "A4", .8),
    (24, "E5", .9), (26, "D5", .7), (28, "B4", .8), (30, "A4", .6),
    (32, "C#5", .8), (34, "E5", .8), (36, "A5", 1.0),
    (40, "F#5", .9), (42, "D5", .7), (44, "C#5", .8), (46, "B4", .7),
    (48, "G4", .7), (50, "B4", .8), (52, "D5", .8), (54, "F#5", .9),
    (56, "E5", 1.0),
]
CAMPANAS = [
    (1, "A5", .8), (5.5, "E6", .5), (9, "F#5", .8), (13.5, "D6", .5), (17, "B5", .8), (21, "F#6", .45),
    (25, "E5", .7), (28.5, "B5", .6), (33, "C#6", .7), (37.5, "A5", .6), (41, "D6", .6), (45, "F#5", .8),
    (49, "G5", .7), (52.5, "D6", .5), (57, "B5", .7), (61, "E6", .45),
]


def lienzo():
    return np.zeros((2, N))


def poner(l, en, x, pan=0.0):
    """Suma x (mono) desde la negra `en`, dando la vuelta por el final."""
    i = (int(round(en * NEGRA * HZ)) + np.arange(x.size)) % N
    a = (pan + 1) * np.pi / 4
    np.add.at(l[0], i, x * np.cos(a) * 1.414)
    np.add.at(l[1], i, x * np.sin(a) * 1.414)


def colchon(f, dura, ataque, suelta, brillo, desafina):
    """Nota larga y blanda: pocos armónicos, que se abren y se cierran."""
    t = np.arange(int((dura + suelta) * HZ)) / HZ
    env = np.minimum(1, t / ataque) ** 1.5 * np.clip((dura + suelta - t) / suelta, 0, 1) ** 1.5
    abre = 0.55 + 0.45 * np.sin(np.pi * np.clip(t / (dura + suelta), 0, 1))
    x = np.zeros(t.size)
    f = f * 2 ** (desafina / 1200)
    fase = 2 * np.pi * f * (t + 0.0011 * np.sin(2 * np.pi * 0.23 * t + az.random() * 6))
    for k in range(1, 9):
        if f * k > 7000:
            break
        x += np.sin(k * fase + az.random() * 6.28) * k ** -brillo * abre ** (0.8 * k)
    return x * env


def punteo(f, fuerza, cae, armonicos):
    t = np.arange(int(min(6.0 / cae, 6.0) * HZ)) / HZ
    x = sum(a * np.sin(2 * np.pi * f * k * t) * np.exp(-t * cae * c) for k, a, c in armonicos if f * k < 14000)
    return x * fuerza * np.minimum(1, t / 0.004) * np.clip((t[-1] - t) / 0.05, 0, 1)


KALIMBA = [(1, 1.0, 1.0), (2, 0.16, 1.6), (3.01, 0.10, 2.5), (5.42, 0.07, 7.0)]
CAJA = [(1, 1.0, 1.0), (2, 0.30, 1.3), (4.02, 0.16, 2.6), (6.3, 0.05, 5.0)]
VIDRIO = [(1, 1.0, 1.0), (2.76, 0.22, 1.7), (5.40, 0.08, 3.0)]


def filtro(x, desde, hasta):
    f = np.maximum(np.fft.rfftfreq(N, 1 / HZ), 0.1)
    g = 1 / np.sqrt(1 + (desde / f) ** 4) / np.sqrt(1 + (f / hasta) ** 4)
    return np.fft.irfft(np.fft.rfft(x) * g, N)


def eco(l, segundos, mezcla, hasta=4200):
    """Reverberación por convolución circular con ruido que se apaga."""
    t = np.arange(N) / HZ
    sal = lienzo()
    for c in range(2):
        r = az.standard_normal(N) * np.exp(-6.9 * t / segundos) * np.minimum(1, t / 0.02)
        r = filtro(r, 220, hasta)
        r /= np.sqrt(np.sum(r ** 2))
        moj = np.fft.irfft(np.fft.rfft(l[c]) * np.fft.rfft(r), N)
        sal[c] = l[c] * (1 - mezcla * 0.5) + moj * mezcla * 1.3
    return sal


def guardar(nombre, l, rms_db, q):
    if sys.argv[1:] and nombre not in sys.argv[1:]:
        return
    l = np.array([filtro(l[c], 34, 11000) for c in range(2)])
    l *= 10 ** (rms_db / 20) / np.sqrt(np.mean(l ** 2))
    pico = np.max(np.abs(l))
    if pico > 0.7:  # aplasta solo las puntas
        l = np.where(np.abs(l) > 0.5, np.sign(l) * (0.5 + 0.35 * np.tanh((np.abs(l) - 0.5) / 0.35)), l)
    # el empalme: lo que salta del final al principio frente a lo normal
    salto = np.max(np.abs(l[:, 0] - l[:, -1])) / np.max(np.abs(np.diff(l)))
    datos = (l.T * 32767).astype("<i2").tobytes()
    sal = CARPETA / f"{nombre}.ogg"
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "s16le", "-ar", str(HZ), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", str(q), str(sal)], input=datos, check=True)
    print(f"{nombre:8s} {N / HZ:.2f} s  pico {np.max(np.abs(l)):.2f}  media {rms_db} dB  empalme {salto:.2f}  {sal.stat().st_size // 1024} KB")


CARPETA.mkdir(parents=True, exist_ok=True)

# --- base ---
l = lienzo()
for i, (bajo, voces) in enumerate(ACORDES):
    for j, v in enumerate(voces):
        for lado in (-1, 1):
            poner(l, i * 8 - 0.6, colchon(hz(v), 8 * NEGRA, 2.4, 3.2, 2.1, lado * 4.5) * (1.0 - 0.10 * j), lado * (0.35 + 0.15 * j))
    # el bajo lleva algo de octava alta para que se oiga en un móvil
    poner(l, i * 8, (colchon(hz(bajo), 7.4 * NEGRA, 0.5, 1.8, 1.7, 0) + 0.45 * colchon(hz(bajo) * 2, 7.4 * NEGRA, 0.7, 1.8, 2.0, 0)) * 1.25)
guardar("base", eco(l, 3.0, 0.45), -22, 1.5)

# --- tierra ---
l = lienzo()
DIBUJO = [0, 2, 1, 3, 2, 4, 3, 1]
for i, (bajo, voces) in enumerate(ACORDES):
    f = sorted(hz(v) for v in voces)
    f = [f[0] / 2] + f + [f[1] * 2]
    for c in range(16):
        k = DIBUJO[c % 8] + (1 if c % 16 in (13, 15) else 0)
        fuerza = (0.62 if c % 4 == 0 else 0.42) * (0.92 + 0.16 * az.random())
        poner(l, i * 8 + c * 0.5 + az.normal(0, 0.006), punteo(f[min(k, len(f) - 1)], fuerza, 2.4, KALIMBA), -0.45 + 0.18 * (c % 6))
for en, v, k in MELODIA:
    poner(l, en + az.normal(0, 0.008), punteo(hz(v), 0.80 * k, 1.5, CAJA), 0.15)
    poner(l, en + 1.5, punteo(hz(v), 0.17 * k, 1.8, CAJA), -0.5)  # respuesta lejana
guardar("tierra", eco(l, 2.2, 0.38), -23, 2)

# --- espacio ---
l = lienzo()
for en, v, k in CAMPANAS:
    for e in range(4):
        poner(l, en + e * 1.5, punteo(hz(v), k * 0.45 ** e, 0.8, VIDRIO), (0.6 if e % 2 else -0.4) * (0.6 + 0.2 * e))
for i, (bajo, voces) in enumerate(ACORDES):
    for j, v in enumerate(voces[1:3]):
        for lado in (-1, 1):
            poner(l, i * 8 - 1, colchon(hz(v) * 2, 8 * NEGRA, 3.4, 4.0, 3.0, lado * 7) * 0.20, lado * 0.7)
guardar("espacio", eco(l, 5.5, 0.62, 5200), -23, 2)

# --- pulso ---
l = lienzo()
t = np.arange(int(0.5 * HZ)) / HZ
latido = np.sin(2 * np.pi * np.cumsum(52 + 58 * np.exp(-t * 38)) / HZ) * np.exp(-t * 11)
for c in range(COMPASES * 4):
    if c % 2 == 0:
        poner(l, c, latido * 1.5)
        poner(l, c + 0.36, latido * 0.9)
for c in range(COMPASES * 8):
    poner(l, c * 0.5, punteo(hz("A2") * (2 if c % 8 in (3, 6) else 1), 0.42 if c % 4 == 0 else 0.26, 6.0, KALIMBA), 0.3 if c % 2 else -0.3)
guardar("pulso", eco(l, 1.4, 0.22), -24, 1.5)

# --- las voces de los demás mundos ---


def tiempo(s):
    return np.arange(int(s * HZ)) / HZ


def cuerda(f, fuerza, dura, brillo=0.5):
    """Cuerda pulsada (Karplus-Strong): un trozo de ruido que da vueltas y se gasta."""
    n = int(round(HZ / f))
    trozo = az.uniform(-1, 1, n)
    for _ in range(int(1 + 6 * (1 - brillo))):
        trozo = 0.5 * (trozo + np.roll(trozo, 1))
    x = np.empty(int(dura * f) * n)
    gasta = 0.001 ** (1 / (dura * f))
    for i in range(x.size // n):
        x[i * n:(i + 1) * n] = trozo
        trozo = gasta * 0.5 * (trozo + np.roll(trozo, 1))
    x /= np.max(np.abs(x)) + 1e-9
    t = np.arange(x.size) / HZ
    return x * fuerza * np.minimum(1, t / 0.002) * np.clip((t[-1] - t) / 0.08, 0, 1)


def flauta(f, fuerza, dura, soplo=0.10, vibra=5.2):
    """Seno con algo de aire; el vibrato llega tarde."""
    t = tiempo(dura + 0.35)
    env = np.minimum(1, t / 0.09) * np.clip((dura + 0.35 - t) / 0.35, 0, 1) ** 1.4
    fase = 2 * np.pi * f * (t + np.clip(t - 0.35, 0, 0.5) * 0.0011 * np.sin(2 * np.pi * vibra * t))
    aire = np.convolve(az.standard_normal(t.size), np.hanning(24) / 12, "same") * np.sin(fase * 1.003)
    return (np.sin(fase) + 0.16 * np.sin(2 * fase) + 0.05 * np.sin(3 * fase) + soplo * aire * (1 + 3 * np.exp(-t * 22))) * env * fuerza


def cana(f, fuerza, dura, tuerce=0.0):
    """Lengüeta blanda: armónicos impares y un tono que se retuerce."""
    t = tiempo(dura + 0.2)
    env = np.minimum(1, t / 0.03) * np.clip((dura + 0.2 - t) / 0.2, 0, 1) * (0.45 + 0.55 * np.exp(-t * 2.4))
    fase = 2 * np.pi * np.cumsum(f * (1 + tuerce * np.sin(2 * np.pi * 3.1 * t) * np.exp(-t * 1.6))) / HZ
    return sum(np.sin(k * fase) * k ** -1.7 for k in (1, 3, 5, 7) if f * k < 9000) * env * fuerza


def campana_fm(f, fuerza, cae, razon, indice):
    t = tiempo(min(5.0 / cae, 5.0))
    mod = indice * np.exp(-t * cae * 1.8) * np.sin(2 * np.pi * f * razon * t)
    return np.sin(2 * np.pi * f * t + mod) * np.exp(-t * cae) * fuerza * np.minimum(1, t / 0.004) * np.clip((t[-1] - t) / 0.05, 0, 1)


def madera(f, fuerza):
    """Marimba que empieza un poco alta, como una gota."""
    t = tiempo(1.1)
    fase = 2 * np.pi * np.cumsum(f * (1 + 0.35 * np.exp(-t * 60))) / HZ
    return (np.sin(fase) * np.exp(-t * 6) + 0.25 * np.sin(3.93 * fase) * np.exp(-t * 22)) * fuerza


def arpegio(l, dibujo, toca, cada=0.5, octava=1.0, abre=0.5):
    """El dibujo son índices en las voces del acorde; -1 calla."""
    for i, (bajo, voces) in enumerate(ACORDES):
        f = sorted(hz(v) for v in voces)
        f = [f[0] / 2] + f + [f[1] * 2, f[2] * 2]
        for c in range(int(8 / cada)):
            k = dibujo[c % len(dibujo)]
            if k >= 0:
                poner(l, i * 8 + c * cada + az.normal(0, 0.007), toca(f[k] * octava, 0.5 if c % 4 == 0 else 0.34), abre * np.sin(c * 1.9))


def melodia(l, toca, octava=1.0, una_de=1, eco_en=0.0, pan=0.1):
    for j, (en, v, k) in enumerate(MELODIA):
        if j % una_de == 0:
            sigue = MELODIA[(j + una_de) % len(MELODIA)][0]
            dura = min(((sigue - en) % 64) * NEGRA, 2.4)
            poner(l, en, toca(hz(v) * octava, 0.8 * k, dura), pan)
            if eco_en:
                poner(l, en + eco_en, toca(hz(v) * octava, 0.2 * k, dura), -4 * pan)


def hielo(l):       # copas de cristal frotadas y carámbanos
    melodia(l, lambda f, a, d: colchon(f, d, 0.35, 1.6, 3.2, 3) * a * 0.55, 1.0)
    arpegio(l, [4, -1, 6, -1, 5, -1, -1, 3], lambda f, a: punteo(f, a, 1.3, VIDRIO), 0.5, 2.0, 0.8)


def setas(l):       # gotas de madera
    arpegio(l, [0, 2, 4, 2, -1, 3, 1, 5, 0, 3, -1, 4, 2, -1, 5, 3], lambda f, a: madera(f, a * 1.3), 0.5, 1.0, 0.7)
    melodia(l, lambda f, a, d: madera(f, a * 0.9), 1.0, 1, 0.75, 0.15)


def volcan(l):      # gongs graves y cuerdas roncas
    for i, (bajo, voces) in enumerate(ACORDES):
        poner(l, i * 8, campana_fm(hz(bajo) * 2, 1.0, 0.9, 1.41, 3.0), -0.3)
        poner(l, i * 8 + 4, campana_fm(hz(voces[0]), 0.5, 1.2, 1.41, 2.2), 0.4)
    arpegio(l, [0, 0, -1, 1, 0, -1, 2, 1], lambda f, a: cuerda(f, a * 0.8, 1.2, 0.2), 0.5, 1.0, 0.4)
    melodia(l, lambda f, a, d: colchon(f, d, 0.12, 0.5, 1.35, 4) * a * 0.22, 0.5, 2)


def globos(l):      # una flauta que flota
    melodia(l, lambda f, a, d: flauta(f, a * 0.8, d), 1.0, 1, 1.5, 0.12)
    arpegio(l, [1, -1, 3, -1, 4, -1, 2, -1], lambda f, a: punteo(f, a * 0.8, 2.0, KALIMBA), 0.5, 1.0, 0.8)


def arcos(l):       # un laúd en el desierto
    arpegio(l, [0, -1, -1, 2, -1, 3, -1, -1, 1, -1, 4, 3, -1, -1, 2, -1], lambda f, a: cuerda(f, a, 1.8, 0.45), 0.5, 1.0, 0.4)
    melodia(l, lambda f, a, d: cuerda(f, a * 1.1, 1.6, 0.7), 0.5, 1, 0.25, 0.2)


def velas(l):       # cañas y viento
    arpegio(l, [1, 2, 3, 4, 5, 4, 3, 2], lambda f, a: flauta(f, a * 0.55, 0.22, 0.45), 0.5, 1.0, 0.8)
    melodia(l, lambda f, a, d: flauta(f, a * 0.55, d, 0.32, 6.0), 1.0, 2, 1.0, 0.2)


def prismas(l):     # metal afinado
    arpegio(l, [3, 5, 1, 4, -1, 6, 2, -1], lambda f, a: campana_fm(f, a * 0.8, 2.6, 3.5, 1.6), 0.5, 1.0, 0.8)
    melodia(l, lambda f, a, d: campana_fm(f, a * 0.8, 1.4, 2.0, 1.1), 1.0, 1, 1.5, 0.1)


def zarcillos(l):   # un oboe con hipo
    arpegio(l, [0, -1, 1, 0, -1, 2, -1, 1], lambda f, a: cana(f, a * 0.8, 0.16, 0.05), 0.5, 1.0, 0.6)
    melodia(l, lambda f, a, d: cana(f, a * 0.6, min(d, 1.0), 0.035), 0.5, 1, 0.75, 0.15)


def obeliscos(l):   # una máquina que cuenta
    def pitido(f, a):
        t = tiempo(0.28)
        x = sum(np.sin(2 * np.pi * f * k * t) / k for k in (1, 3, 5) if f * k < 6000)
        return x * a * 0.55 * np.exp(-t * 9) * np.minimum(1, t / 0.003) * np.clip((t[-1] - t) / 0.03, 0, 1)
    arpegio(l, [1, 3, 5, 3, 2, 4, 6, 4, 1, 3, 5, 6, 4, 2, 3, -1], pitido, 0.25, 1.0, 0.9)
    melodia(l, lambda f, a, d: campana_fm(f, a * 0.9, 1.0, 1.0, 0.8), 0.5, 2, 0.0, 0.05)


def jardin(l):      # arpa, flauta y caja de música, todas juntas
    arpegio(l, [0, 1, 2, 3, 4, 5, 6, 5, 4, 3, 2, 1, 3, 5, 4, 2], lambda f, a: cuerda(f, a * 0.75, 1.8, 0.75), 0.5, 1.0, 0.7)
    melodia(l, lambda f, a, d: flauta(f, a * 0.5, d, 0.08), 1.0, 1, 0.0, 0.25)
    melodia(l, lambda f, a, d: punteo(f, a * 0.6, 1.5, CAJA), 2.0, 2, 1.5, -0.2)


def latido(l):      # un corazón grave y campanas de cristal muy separadas
    arpegio(l, [0, 0, -1, -1], lambda f, a: madera(f, a * 1.3), 0.5, 0.5, 0.1)
    melodia(l, lambda f, a, d: campana_fm(f, a * 0.8, 0.8, 1.41, 0.7), 1.0, 1, 1.0, 0.25)
    arpegio(l, [-1, -1, -1, -1, 5, -1, 3, -1], lambda f, a: flauta(f, a * 0.35, 0.9, 0.05), 0.5, 1.0, 0.8)


for n, voz in enumerate([hielo, setas, volcan, globos, arcos, velas, prismas, zarcillos, obeliscos, jardin, latido], 1):
    if sys.argv[1:] and f"voz_{n}" not in sys.argv[1:]:
        continue
    az = np.random.default_rng(100 + n)
    l = lienzo()
    voz(l)
    guardar(f"voz_{n}", eco(l, 2.6 if n in (1, 5, 7, 11) else 2.0, 0.42 if n in (1, 5, 7, 11) else 0.34), -23, 1)

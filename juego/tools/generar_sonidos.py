#!/usr/bin/env python3
"""Sintetiza los sonidos de assets/snd/ (no hay grabaciones: todo es ruido y
ondas con semilla fija). Necesita numpy.
Uso: python3 tools/generar_sonidos.py   y después   godot --headless --path . --import
Los ciclos (motor, motor_vacio, viento) se construyen en frecuencia, así que
empalman sin chasquido, y llevan la marca de bucle dentro del WAV."""
import struct
import sys
from pathlib import Path
import numpy as np

HZ = 32000
CARPETA = Path(__file__).resolve().parent.parent / "assets" / "snd"
az = np.random.default_rng(12)


def tiempo(s):
    return np.arange(int(HZ * s)) / HZ


def ruido(n, forma):
    """Ruido periódico de n muestras con el espectro que diga forma(f)."""
    f = np.fft.rfftfreq(n, 1 / HZ)
    e = forma(np.maximum(f, 1.0)) * np.exp(2j * np.pi * az.random(f.size))
    e[0] = 0
    x = np.fft.irfft(e, n)
    return x / np.sqrt(np.mean(x ** 2))


def vaiven(n, ciclos, hondo):
    """Variación lenta de volumen que también empalma: ciclos enteros."""
    k = np.arange(n) / n * 2 * np.pi
    x = sum(np.sin(k * c + az.random() * 6.28) for c in ciclos) / len(ciclos)
    return 1.0 + hondo * x


def baja(f, corte, orden):
    return 1 / np.sqrt(1 + (f / corte) ** (2 * orden))


def sube(f, corte, orden):
    return 1 / np.sqrt(1 + (corte / f) ** (2 * orden))


def banda(f, centro, ancho):
    return np.exp(-0.5 * (np.log2(f / centro) / ancho) ** 2)


def guardar(nombre, x, pico, bucle=False):
    x = np.clip(np.tanh(x / np.max(np.abs(x)) * 1.15) / np.tanh(1.15) * pico, -1, 1)
    if not bucle:
        n = min(int(HZ * 0.004), x.size // 4)
        x[-n * 4:] *= np.linspace(1, 0, n * 4)
        x[:n // 4] *= np.linspace(0, 1, n // 4)
    d = (x * 32767).astype("<i2").tobytes()
    trozos = b"fmt " + struct.pack("<IHHIIHH", 16, 1, 1, HZ, HZ * 2, 2, 16)
    if bucle:
        trozos += b"smpl" + struct.pack("<I9I6I", 60, 0, 0, 10 ** 9 // HZ, 60, 0, 0, 0, 1, 0,
                                        0, 0, 0, x.size - 1, 0, 0)
    trozos += b"data" + struct.pack("<I", len(d)) + d
    (CARPETA / f"{nombre}.wav").write_bytes(b"RIFF" + struct.pack("<I", 4 + len(trozos)) + b"WAVE" + trozos)
    rms = 20 * np.log10(np.sqrt(np.mean(x ** 2)))
    print(f"{nombre:12s} {x.size / HZ:5.2f} s  pico {np.max(np.abs(x)):.2f}  media {rms:6.1f} dB")


CARPETA.mkdir(parents=True, exist_ok=True)

# --- ciclos ---
n = HZ * 5
grave = ruido(n, lambda f: f ** -0.5 * sube(f, 38, 3) * baja(f, 260, 2))
soplo = ruido(n, lambda f: f ** -0.35 * sube(f, 180, 2) * baja(f, 1700, 2))
chasca = np.zeros(n)
for i in az.integers(0, n, 420):
    chasca[i] = az.normal() * 1.0
chasca = np.fft.irfft(np.fft.rfft(chasca) * banda(np.maximum(np.fft.rfftfreq(n, 1 / HZ), 1.0), 700, 0.9), n)
chasca /= np.sqrt(np.mean(chasca ** 2))
guardar("motor", grave * vaiven(n, [7, 11, 19, 31], 0.35) + 0.42 * soplo * vaiven(n, [13, 23, 37], 0.3)
        + 0.18 * chasca, 0.85, True)
# hasta 350 Hz: el altavoz de un móvil no da nada por debajo de unos 300
guardar("motor_vacio", ruido(n, lambda f: f ** -0.45 * sube(f, 40, 3) * baja(f, 350, 3))
        * vaiven(n, [7, 13, 21], 0.25), 0.80, True)
n = HZ * 7
guardar("viento", ruido(n, lambda f: banda(f, 420, 0.55)) * vaiven(n, [1, 2, 5], 0.45)
        + 0.55 * ruido(n, lambda f: banda(f, 950, 0.4)) * vaiven(n, [2, 3, 7], 0.6)
        + 0.15 * ruido(n, lambda f: banda(f, 2600, 0.6)), 0.70, True)

# --- golpes ---
t = tiempo(0.7)
cae = np.sin(2 * np.pi * np.cumsum(42 + 70 * np.exp(-t * 22)) / HZ) * np.exp(-t * 9)
polvo = ruido(t.size, lambda f: f ** -0.4 * baja(f, 900, 1.5)) * np.exp(-t * 16)
chapa = sum(np.sin(2 * np.pi * f * t) * np.exp(-t * d) for f, d in [(311, 24), (523, 30), (787, 38)])
guardar("golpe", cae + 0.25 * polvo + 0.05 * chapa, 0.90)

t = tiempo(2.6)
lento = ruido(t.size, lambda f: f ** -0.6 * sube(f, 30, 2) * baja(f, 240, 1.5)) * np.exp(-t * 1.9)
vivo = ruido(t.size, lambda f: f ** -0.3 * baja(f, 2600, 1.5)) * np.exp(-t * 7)
hondo = np.sin(2 * np.pi * np.cumsum(34 + 80 * np.exp(-t * 9)) / HZ) * np.exp(-t * 3)
resto = np.zeros(t.size)
for i in range(60):
    a = int(HZ * (0.15 + 1.5 * az.random() ** 1.5))
    m = tiempo(0.05)
    resto[a:a + m.size] += az.normal() * np.sin(2 * np.pi * az.uniform(300, 1500) * m) * np.exp(-m * 90)
guardar("choque", 0.8 * lento + 0.6 * vivo + 1.3 * hondo + 0.12 * resto, 0.95)

t = tiempo(0.55)
guardar("paracaidas", ruido(t.size, lambda f: f ** -0.2 * banda(f, 380, 1.0))
        * (np.exp(-((t - 0.09) / 0.045) ** 2) + 0.35 * np.exp(-((t - 0.24) / 0.09) ** 2)), 0.75)

# --- avisos: notas redondas, con poco armónico ---
def nota(f, t, cae, armonicos=((1, 1.0), (2, 0.28), (3, 0.08))):
    return sum(a * np.sin(2 * np.pi * f * k * t) * np.exp(-t * cae * (0.7 + 0.3 * k)) for k, a in armonicos)


t = tiempo(0.20)
guardar("alerta", nota(659.3, t, 6) * np.minimum(1, t / 0.006) * np.clip((0.20 - t) / 0.05, 0, 1), 0.55)
t = tiempo(1.6)
guardar("estrella", nota(784.0, t, 3.2, ((1, 1.0), (2.0, 0.35), (2.76, 0.22), (5.4, 0.10)))
        * np.minimum(1, t / 0.003), 0.55)
t = tiempo(0.06)
guardar("toque", nota(990, t, 60) * np.minimum(1, t / 0.002), 0.35)
t = tiempo(0.9)
f = 220 * 2 ** (1.0 * t / 0.9)
guardar("deposito", np.sin(2 * np.pi * np.cumsum(f) / HZ) * (0.6 + 0.4 * np.sin(2 * np.pi * 11 * t))
        * np.minimum(1, t / 0.05) * np.clip((0.9 - t) / 0.25, 0, 1), 0.45)
t = tiempo(1.8)
x = np.zeros(t.size)
for i, f in enumerate((329.6, 261.6, 196.0)):
    a = int(HZ * 0.32 * i)
    x[a:] += nota(f, t[:t.size - a], 2.6)
guardar("perdida", x, 0.50)

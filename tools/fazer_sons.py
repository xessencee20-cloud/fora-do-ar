#!/usr/bin/env python3
"""Cria todos os sons do jogo por cálculo (nada gravado por terceiros). Uso: python3 tools/fazer_sons.py"""
import os, wave
import numpy as np

SR = 44100
SAIDA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sons")
rng = np.random.default_rng(7)


def t(d): return np.arange(int(SR * d)) / SR
def env(x, a, k): return np.minimum(x / max(a, 1e-4), 1.0) * np.exp(-x * k)
def ruido(n): return rng.uniform(-1, 1, n)


def filtro(x, lo, hi):
    f = np.fft.rfft(x); fr = np.fft.rfftfreq(len(x), 1 / SR)
    g = 1 / (1 + (fr / hi) ** 6) * (1 - 1 / (1 + (fr / max(lo, 1)) ** 6))
    return np.fft.irfft(f * g, len(x))


def tom(x, f0, f1, k):
    f = f1 + (f0 - f1) * np.exp(-x * k)
    return np.sin(2 * np.pi * np.cumsum(f) / SR)


def varre(x, f0, f1, larg, n=40):
    """ruído com o miolo indo de f0 a f1: vento de movimento"""
    s = ruido(len(x)); out = np.zeros(len(x)); j = len(x) // n + 1
    jan = np.hanning(j * 2)
    for i in range(n + 1):
        c = f0 + (f1 - f0) * i / n
        a, b = (i - 1) * j, (i + 1) * j
        ia, ib = max(a, 0), min(b, len(x))
        if ib - ia < 64: continue
        out[ia:ib] += filtro(s[ia:ib], c / larg, c * larg) * jan[ia - a:ia - a + ib - ia]
    return out


def grava(nome, x, pico=0.9, volta=False):
    x = np.tanh(x / (np.max(np.abs(x)) + 1e-9) * 1.4)
    x = x / np.max(np.abs(x)) * pico
    if not volta:
        n = min(300, len(x) // 4); x[-n:] *= np.linspace(1, 0, n)
    with wave.open(os.path.join(SAIDA, nome + ".wav"), "wb") as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())


os.makedirs(SAIDA, exist_ok=True)
x = t(0.16); grava("prepara", varre(x, 500, 1400, 1.5) * np.sin(np.pi * x / 0.16) ** 2, 0.35)
x = t(0.26); grava("golpe", varre(x, 2200, 350, 1.7) * env(x, 0.02, 11), 0.6)
for i in range(3):
    x = t(0.42); f = [1, 0.9, 1.12][i]
    s = tom(x, 210 * f, 52 * f, 26) * env(x, 0.001, 11) * 1.3            # peso
    s += filtro(ruido(len(x)), 250, 2600 * f) * env(x, 0.001, 42) * 1.0  # tapa
    s += tom(x, 900 * f, 300 * f, 40) * env(x, 0.001, 38) * 0.35         # borracha de brinquedo
    grava(f"impacto_{i}", s, 0.95)
for i in range(4):
    x = t(0.11); f = [1, 1.1, 0.92, 1.05][i]
    grava(f"passo_{i}", tom(x, 150 * f, 70, 50) * env(x, 0.001, 45) + filtro(ruido(len(x)), 500, 3000 * f) * env(x, 0.001, 75) * 0.5, 0.35)
x = t(0.22); grava("pulo", tom(x, 240, 560, 9) * env(x, 0.008, 14) * 0.6 + varre(x, 700, 1800, 1.5) * env(x, 0.02, 15), 0.45)
x = t(0.45); grava("jato", (filtro(ruido(len(x)), 300, 3800) * env(x, 0.01, 8) + tom(x, 120, 320, 7) * env(x, 0.01, 10) * 0.5), 0.5)
x = t(0.28); grava("pouso", tom(x, 130, 45, 24) * env(x, 0.001, 16) + filtro(ruido(len(x)), 120, 1100) * env(x, 0.001, 30) * 0.7, 0.7)
x = t(0.34); grava("quique", tom(x, 320, 90, 18) * env(x, 0.001, 13) + filtro(ruido(len(x)), 200, 1800) * env(x, 0.001, 36) * 0.5, 0.75)
x = t(0.16); grava("pegar", filtro(ruido(len(x)), 700, 4200) * env(x, 0.004, 32) + tom(x, 300, 420, 20) * env(x, 0.004, 24) * 0.6, 0.5)
x = t(0.34); grava("arremesso", varre(x, 400, 2600, 1.6) * np.sin(np.pi * np.minimum(x / 0.34, 1)) ** 1.3, 0.65)
x = t(0.6); grava("sumiu", tom(x, 900, 160, 5) * env(x, 0.004, 6) * 0.5 + filtro(ruido(len(x)), 300, 5200) * env(x, 0.004, 8), 0.7)
x = t(0.10); grava("pronto", (np.sin(2 * np.pi * 1320 * x) + 0.5 * np.sin(2 * np.pi * 1980 * x)) * env(x, 0.002, 45), 0.25)
x = t(0.5); grava("escapou", tom(x, 300, 980, 6) * env(x, 0.006, 8) + 0.4 * tom(x, 450, 1470, 6) * env(x, 0.006, 9), 0.45)
x = t(0.3); grava("madeira", sum(np.sin(2 * np.pi * f * x) * env(x, 0.001, k) for f, k in [(190, 18), (410, 30), (730, 44)]) + filtro(ruido(len(x)), 400, 3000) * env(x, 0.001, 60), 0.7)
# motor da cadeira: laço exato de 1 s, só harmônicos inteiros
x = t(1.0); s = sum(np.sin(2 * np.pi * 58 * h * x + h) / h ** 1.2 for h in range(1, 14)) + 0.25 * np.sin(2 * np.pi * 696 * x) * (1 + 0.3 * np.sin(2 * np.pi * 8 * x))
grava("motor", s, 0.4, True)
# ambiente do estúdio vazio: zumbido de transformador, ar parado e um chiado de TV ao longe (laço de 12 s)
x = t(12.0); w = ruido(len(x)); ar = filtro(w, 40, 260) * 2.2; chi = filtro(ruido(len(x)), 2500, 7000) * .10 * (1 + .5 * np.sin(2 * np.pi * x / 6))
z = sum(np.sin(2 * np.pi * 60 * h * x + h * 1.3) * a for h, a in ((1, .5), (2, .8), (3, .25), (4, .35), (6, .12))) * .10 * (1 + .25 * np.sin(2 * np.pi * x / 4)) + ar * (1 + .4 * np.sin(2 * np.pi * x / 12)) + chi
grava("ambiente", z, 0.5, True)
print("sons:", len(os.listdir(SAIDA)))

# ---- sinais da Luz Vermelha: três desenhos de som bem diferentes, para não depender de cor nem de imagem
def sino(x, f, k): return sum(np.sin(2 * np.pi * f * m * x) * np.exp(-x * k * (1 + .5 * i)) * a for i, (m, a) in enumerate([(1, 1), (2.01, .4), (3.02, .18)]))


x = t(0.50); s = sino(x, 523.25, 8); b = int(SR * .12); s[b:] += sino(x[:-b], 783.99, 7) * 1.1; grava("sinal_vai", s, 0.7)           # sobe: pode ir
x = t(0.90); s = np.zeros(len(x)); q = 0.0; d = .20
while q < .86:                                                                                                                        # tique que acelera: vai abrir
    a = int(q * SR); z = x[:len(x) - a]; s[a:] += np.sign(np.sin(2 * np.pi * (880 + 500 * q) * z)) * env(z, .001, 60) * .6 + filtro(ruido(len(z)), 1800, 6000) * env(z, .001, 90) * .5; q += d; d = max(.055, d * .82)
grava("sinal_atencao", s, 0.6)
x = t(0.75); s = np.tanh(sum(np.sin(2 * np.pi * f * x + .5 * np.sin(2 * np.pi * 5 * x)) for f in (116.5, 155.6, 233.1, 117.6)) * 1.5) * env(x, .006, 3.2) + filtro(ruido(len(x)), 80, 900) * env(x, .001, 18); grava("sinal_para", s, 0.85)   # buzina grave: parou
x = t(0.70); s = filtro(ruido(len(x)), 2500, 9000) * env(x, .001, 45); b = int(SR * .07); s[b:] += filtro(ruido(len(x) - b), 1500, 7000) * env(x[:-b], .001, 60) * .8
b = int(SR * .14); z = x[:-b]; s[b:] += np.sin(2 * np.pi * np.cumsum(340 - 190 * z / z[-1] + 14 * np.sin(2 * np.pi * 7 * z)) / SR) * env(z, .02, 4) * .9; grava("flagrado", s, 0.75)                        # foto e trombone murcho
x = t(1.10); s = np.zeros(len(x))
for i, f in enumerate((523.25, 659.25, 783.99, 1046.5)): b = int(SR * .09 * i); s[b:] += sino(x[:len(x) - b], f, 4.5 if i == 3 else 9)
grava("chegada", s, 0.75)
x = t(0.34); grava("derrapa", varre(x, 1500, 600, 1.4) * env(x, .015, 7) + filtro(ruido(len(x)), 120, 500) * env(x, .01, 12) * .5, 0.4)

#!/usr/bin/env python3
"""Voz do Vovô: as 9 sílabas de "batatinha frita, um, dois, três" e a risada, afinadas numa melodia nossa.
Uso: python3 tools/fazer_voz.py PASTA_DO_ESPEAKNG_LOADER (só a ferramenta; no jogo entra apenas o som pronto)"""
import ctypes as C, os, sys, wave
import numpy as np
P = os.path.join(sys.argv[1], "espeakng_loader")
L = C.CDLL(os.path.join(P, "libespeak-ng.so")); SR0 = L.espeak_Initialize(2, 0, P.encode(), 0); SR = 44100
buf = []
CB = C.CFUNCTYPE(C.c_int, C.POINTER(C.c_short), C.c_int, C.c_void_p)
@CB
def cb(w, n, e):
    if n > 0: buf.append(np.ctypeslib.as_array(w, (n,)).astype(float).copy())
    return 0
L.espeak_SetSynthCallback(cb); print("voz", L.espeak_SetVoiceByName(b"pt-br"), SR0)
def fala(txt, vel, tom):
    buf.clear()
    for k, v in [(1, vel), (3, tom), (4, 0)]: L.espeak_SetParameter(k, v, 0)  # velocidade, tom, variação do tom
    b = txt.encode(); L.espeak_Synth(b, len(b) + 1, 0, 1, 0, 1 | 0x100, None, None); L.espeak_Synchronize()
    x = np.concatenate(buf); k = np.where(np.abs(x) > 300)[0]; return x[max(0, k[0] - 60):k[-1] + 200] / 32768
def f0(x):
    n = len(x) // 2; j = x[max(0, n - 1100):n + 1100]; j = j - j.mean(); a = np.correlate(j, j, "full")[len(j) - 1:]
    lo, hi = int(SR0 / 260), int(SR0 / 60); return SR0 / (lo + np.argmax(a[lo:hi]))
def grave(x, k): return np.interp(np.arange(0, len(x) - 1, k * SR0 / SR), np.arange(len(x)), x)
def banda(x, lo, hi):
    F = np.fft.rfft(x); f = np.fft.rfftfreq(len(x), 1 / SR); return np.fft.irfft(F / (1 + (f / hi) ** 6) * (1 - 1 / (1 + (f / lo) ** 4)), len(x))
rng = np.random.default_rng(3)
def sala(x, d=0.9, q=0.16):
    t = np.arange(int(SR * d)) / SR; h = rng.normal(size=len(t)) * np.exp(-t * 5.5); h[:int(SR * .018)] = 0; h = banda(h, 200, 3200); h /= np.sqrt((h ** 2).sum())
    n = len(x) + len(h); y = np.fft.irfft(np.fft.rfft(x, n) * np.fft.rfft(h, n), n); s = np.zeros(n); s[:len(x)] = x; return s + y * q * 2.4
def grava(nome, x, pico):
    x = np.tanh(x / np.abs(x).max() * 1.8); x = banda(x, 95, 5200); x = sala(x); x[-800:] *= np.linspace(1, 0, 800); x *= pico / np.abs(x).max()
    w = wave.open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "assets", "sons", nome + ".wav"), "wb")
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes((x * 32767).astype("<i2").tobytes()); w.close()
nota = lambda s: 98.0 * 2 ** (s / 12)
MEL = [0, 0, 5, 3, 7, 5, 3, 3, 10]  # semitons
TXT = ["bá", "tá", "ti", "nhá", "fri", "tá", "um", "dois", "três"]
for i, s in enumerate(MEL):
    x = min((fala(TXT[i], 120 if i < 8 else 85, q) for q in range(20, 100, 6)), key=lambda v: abs(nota(s) / f0(v) - 0.86))  # já canta perto da nota; o resto engrossa a voz
    k = nota(s) / f0(x)
    y = grave(x, k); g = grave(x, k * 0.5)[:len(y)]  # uma oitava abaixo, baixinho: tamanho de gigante
    y = y + 0.30 * np.pad(g, (0, len(y) - len(g))); n = int(SR * (0.34 if i < 8 else 0.62))
    if len(y) > n: y = y[:n] * np.minimum(1, (n - np.arange(n)) / (SR * .06))
    grava("canto_%d" % i, y, 0.62); print(TXT[i], "%.0f Hz x %.2f -> %.0f Hz, %.2f s" % (f0(x), k, nota(s), len(y) / SR))
ri = np.concatenate([np.pad(grave(fala("rá", 170, 30), .78 - j * .03)[:int(SR * .19)] * (1 - j * .1), (0, int(SR * .03))) for j in range(5)])
grava("vovo_ri", ri, 0.6)
grava("vovo_ei", grave(fala("êpa!", 130, 45), .85), 0.62)

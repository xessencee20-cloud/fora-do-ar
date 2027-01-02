#!/usr/bin/env python3
"""Pico (dB) e volume RMS (dB) por segundo do que tests/Volume.tscn gravou. Uso: medir_som.py arquivo.raw [taxa]"""
import sys, numpy as np
x = np.fromfile(sys.argv[1], "<f4").reshape(-1, 2); sr = int(float(sys.argv[2])) if len(sys.argv) > 2 else 44100; db = lambda v: 20 * np.log10(max(v, 1e-6))
print("pico geral %.1f dB  rms geral %.1f dB  amostras estouradas %d" % (db(np.abs(x).max()), db(np.sqrt((x ** 2).mean())), (np.abs(x) > 1).sum()))
for i in range(0, len(x) - sr // 2, sr):
    s = x[i:i + sr]; print("%3d s  pico %6.1f  rms %6.1f  %s" % (i // sr, db(np.abs(s).max()), db(np.sqrt((s ** 2).mean())), "#" * int(max(0, db(np.sqrt((s ** 2).mean())) + 50))))

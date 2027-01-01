#!/usr/bin/env python3
"""Desenha o ícone do jogo: uma TV torta, chiando. Uso: python3 tools/fazer_icone.py"""
import os
import numpy as np
from PIL import Image, ImageDraw
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
N = 1024
im = Image.new("RGBA", (N, N), (0, 0, 0, 0)); d = ImageDraw.Draw(im)
d.rounded_rectangle((24, 24, N - 24, N - 24), 210, fill=(24, 27, 36, 255))
tv = Image.new("RGBA", (N, N), (0, 0, 0, 0)); t = ImageDraw.Draw(tv)
amarelo, creme, preto = (255, 198, 46, 255), (244, 239, 228, 255), (20, 22, 30, 255)
for x in (330, 694):                                             # antenas
    t.line((512, 340, x, 150), fill=creme, width=30); t.ellipse((x - 34, 116, x + 34, 184), fill=creme)
t.polygon([(300, 800), (360, 800), (330, 890), (270, 890)], fill=creme); t.polygon([(664, 800), (724, 800), (754, 890), (694, 890)], fill=creme)
t.rounded_rectangle((170, 320, 854, 810), 96, fill=amarelo)
t.rounded_rectangle((226, 376, 690, 754), 70, fill=preto)
rng = np.random.default_rng(4); ch = Image.fromarray(rng.choice([35, 90, 170, 235], (13, 16)).astype("uint8")).resize((464, 378), 0)
m = Image.new("L", (N, N), 0); ImageDraw.Draw(m).rounded_rectangle((240, 390, 676, 740), 58, fill=255)
e = Image.new("RGBA", (N, N)); e.paste(ch.convert("RGBA"), (226, 376)); tv.paste(e, (0, 0), m)
t.rectangle((240, 520, 676, 610), fill=(255, 77, 77, 255))       # faixa vermelha: saiu do ar
t.ellipse((722, 400, 810, 488), fill=preto); t.ellipse((722, 520, 810, 608), fill=preto)
for y in (652, 688, 724): t.rounded_rectangle((722, y, 810, y + 18), 9, fill=preto)
im.alpha_composite(tv.rotate(7, Image.BICUBIC, center=(512, 560)))
im.resize((256, 256), Image.LANCZOS).save(os.path.join(R, "icone.png"))
im.resize((256, 256), Image.LANCZOS).save(os.path.join(R, "installer", "fora_do_ar.ico"), sizes=[(s, s) for s in (16, 24, 32, 48, 64, 128, 256)])

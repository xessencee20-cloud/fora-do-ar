#!/usr/bin/env python3
"""Pinturas gastas do chão do Estúdio 7 (desenho próprio): o selo do meio, setas e números de posição. Saída: assets/materiais/marca_*.png"""
import numpy as np, cv2, os
from PIL import Image, ImageDraw, ImageFont
import scipy.ndimage as nd
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets"); rng = np.random.default_rng(7)
FONTE = f"{A}/fonts/Montserrat.ttf"


def gasto(m, quanto, s=2048):
    """descasca a tinta: manchas grandes de desgaste e riscos finos"""
    n = sum(cv2.resize(rng.normal(size=(k, k)).astype(np.float32), (s, s), interpolation=cv2.INTER_CUBIC) * p for k, p in ((6, .5), (24, .5), (110, .55), (420, .5), (1000, .35)))
    n = (n - n.mean()) / n.std(); r = np.zeros((s, s), np.uint8)
    for _ in range(170):
        x, y = rng.integers(0, s, 2); a = rng.uniform(0, 6.3); l = rng.uniform(60, 420); cv2.line(r, (int(x), int(y)), (int(x + np.cos(a) * l), int(y + np.sin(a) * l)), 255, int(rng.integers(1, 4)), cv2.LINE_AA)
    return np.clip((n + quanto) * 2.2, 0, 1) * (1 - r / 255. * .75) * m


def texto_em_arco(d, im, txt, raio, c, fonte, cor, ini, passo):
    for i, ch in enumerate(txt):
        a = ini + i * passo; t = Image.new("L", (260, 260)); ImageDraw.Draw(t).text((130, 130), ch, font=fonte, fill=255, anchor="mm"); t = t.rotate(-np.degrees(a), resample=Image.BICUBIC)
        im.paste(cor, (int(c + np.sin(a) * raio) - 130, int(c - np.cos(a) * raio) - 130), t)


S = 2048; im = Image.new("L", (S, S)); d = ImageDraw.Draw(im); c = S // 2


def f(t):
    q = ImageFont.truetype(FONTE, t); q.set_variation_by_axes([900]); return q


d.ellipse([40, 40, S - 40, S - 40], outline=255, width=34); d.ellipse([330, 330, S - 330, S - 330], outline=255, width=20)
texto_em_arco(d, im, "ESTÚDIO 7  •  FORA DO AR  •  ", 795, c, f(185), 255, 0, 2 * np.pi / 29)
d.text((c, c - 10), "7", font=f(980), fill=255, anchor="mm")
for k in range(4):  # mira de câmera nos quatro lados do 7
    a = np.pi / 4 + k * np.pi / 2; x, y = c + np.sin(a) * 590, c - np.cos(a) * 590; d.line([x - 40, y, x + 40, y], fill=255, width=16); d.line([x, y - 40, x, y + 40], fill=255, width=16)
al = gasto(np.array(im) / 255., 1.15); cor = np.zeros((S, S, 4), np.uint8); cor[..., :3] = (208, 226, 236); cor[..., 3] = al * 225; cv2.imwrite(f"{A}/materiais/marca_selo.png", cv2.resize(cor, (1024, 1024), interpolation=cv2.INTER_AREA))
im = Image.new("L", (S, S)); d = ImageDraw.Draw(im)
for i in range(3): y = 300 + i * 560; d.polygon([(c, y), (c + 620, y + 480), (c + 620, y + 800), (c, y + 320), (c - 620, y + 800), (c - 620, y + 480)], fill=255)
al = gasto(np.array(im) / 255., .75); cor[..., :3] = (30, 168, 232); cor[..., 3] = al * 205; cv2.imwrite(f"{A}/materiais/marca_seta.png", cv2.resize(cor, (512, 512), interpolation=cv2.INTER_AREA))
# arrastado de sapato e rodinha: escuro, para quebrar o piso liso
r = np.zeros((1024, 1024), np.float32)
for _ in range(60):
    x, y = rng.uniform(150, 874, 2); a = rng.uniform(0, 6.3); R = rng.uniform(60, 420); q = rng.uniform(.25, 1.1); t = np.zeros_like(r); cv2.ellipse(t, (int(x), int(y)), (int(R), int(R * .6)), np.degrees(a), 0, np.degrees(q), 1, int(rng.integers(2, 13)), cv2.LINE_AA); r = np.maximum(r, t * rng.uniform(.2, .75))
r *= np.clip(1.15 - np.hypot(*np.mgrid[-1:1:1024j, -1:1:1024j]) * 1.1, 0, 1); n = cv2.resize(rng.normal(size=(300, 300)).astype(np.float32), (1024, 1024)); cor = np.zeros((1024, 1024, 4), np.uint8); cor[..., :3] = (14, 15, 18); cor[..., 3] = np.clip(r * (.7 + n * .5), 0, 1) * 190; cv2.imwrite(f"{A}/materiais/marca_risco.png", cv2.resize(cor, (512, 512), interpolation=cv2.INTER_AREA))

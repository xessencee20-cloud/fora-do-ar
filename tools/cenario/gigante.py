#!/usr/bin/env python3
"""O Vovô: gigante original da Luz Vermelha, esculpido por fórmula (distância com sinal + marching cubes) e barba em mechas.
Peças separadas para animar por código: base, tronco, cabeca, barba, sobrancelhas, palpebras, olhos, bracos, antebracos, chinelo.
Medidas em unidades do modelo (9,4 de altura), frente = +Z. Saída: assets/gigante/vovo.glb"""
import os, sys, json, struct
import numpy as np, trimesh
from skimage import measure

AQUI = os.path.dirname(os.path.abspath(__file__)); rng = np.random.default_rng(4)
nz = lambda v: v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9)
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))


def elip(p, c, r):
    q = (p - c) / r; k0 = np.linalg.norm(q, axis=-1); k1 = np.linalg.norm(q / r, axis=-1); return k0 * (k0 - 1) / np.maximum(k1, 1e-6)
def caps(p, a, b, ra, rb=None):
    a, b = np.array(a, float), np.array(b, float); rb = ra if rb is None else rb; ab = b - a; h = np.clip(((p - a) @ ab) / (ab @ ab), 0, 1); return np.linalg.norm(p - a - h[..., None] * ab, axis=-1) - (ra + (rb - ra) * h)
def caixa(p, c, t, r=.05):
    q = np.abs(p - c) - (np.array(t) - r); return np.linalg.norm(np.maximum(q, 0), axis=-1) + np.minimum(q.max(-1), 0) - r
def une(a, b, k=.3): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def tira(a, b, k=.1): return -une(-a, b, k)
def corta(a, b, k=.1): return -une(-a, -b, k)


def malha(f, lo, hi, v):
    """malha lisa da fórmula f dentro da caixa; normal tirada da própria fórmula"""
    ax = [np.arange(l, h + v, v, dtype=np.float32) for l, h in zip(lo, hi)]; g = np.stack(np.meshgrid(*ax, indexing="ij"), -1)
    d = np.concatenate([f(g[i:i + 24].astype(np.float32)) for i in range(0, len(g), 24)]); V, T, _, _ = measure.marching_cubes(d, 0, spacing=(v,) * 3); V = V + np.array(lo)
    e = v * .8; N = np.stack([f(V + np.eye(3)[k] * e) - f(V - np.eye(3)[k] * e) for k in range(3)], -1)
    return V, nz(N), T


PECAS = {}  # nome -> lista de (V, N, T, material, uv, tom)


def poe(nome, m, mat, uv=None, tom=None): PECAS.setdefault(nome, []).append((*m, mat, uv, tom))


# ---------------------------------------------------------------- corpo
def corpo(p):
    d = elip(p, [0, 3.75, .28], [2.55, 2.1, 2.35]); d = une(d, elip(p, [0, 5.15, -.05], [2.05, 1.35, 1.55]), .9)
    for s in (-1, 1): d = une(d, elip(p, [s * 1.75, 5.55, -.05], [.85, .75, .85]), .6)
    return d


def dobras(p):  # pregas da camisa na barriga e nas costas
    a = np.arctan2(p[..., 0], p[..., 2]); return .028 * np.sin(a * 13 + p[..., 1] * 2.1) * sm(3.6, 2.5, p[..., 1]) + .02 * np.sin(p[..., 1] * 9 + np.abs(p[..., 0]) * 3) * sm(4.6, 5.6, p[..., 1])


camisa = lambda p: np.maximum(corpo(p) + dobras(p), 2.45 - p[..., 1] + .10 * np.cos(np.arctan2(p[..., 0], p[..., 2])))
poe("tronco", malha(camisa, [-3.2, 2.1, -2.6], [3.2, 6.9, 3.2], .065), "camisa")
# colarinho aberto
gola = lambda p: np.maximum(np.maximum(np.abs(elip(p, [0, 6.05, .12], [1.22, .62, 1.12])) - .09, p[..., 1] - 6.45), 5.72 - p[..., 1])
poe("tronco", malha(gola, [-1.6, 5.5, -1.3], [1.6, 6.6, 1.5], .045), "camisa")


# suspensórios: fita que acompanha o corpo; cruza nas costas
def fita(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; frente = sm(-.3, .3, z); meio = np.where(z > 0, 1.12 - .10 * (y - 3), (y - 3.9) * .62)
    a = np.minimum(np.abs(x - meio), np.abs(x + meio)); return np.maximum(np.maximum(np.abs(corpo(p) - .05) - .05, a - .20), 2.5 - y)


poe("tronco", malha(fita, [-3.1, 2.3, -2.7], [3.1, 6.9, 3.2], .05), "couro")
for s in (-1, 1): poe("tronco", malha(lambda p: caixa(p, [s * 1.17, 2.95, 2.32 + .0], [.27, .20, .10], .05), [s * 1.17 - .4, 2.6, 2.0], [s * 1.17 + .4, 3.3, 2.7], .035), "metal")


def perna(p):
    d = elip(p, [0, 2.35, .02], [2.42, 1.25, 2.12])
    for s in (-1, 1): d = une(d, caps(p, [s * 1.12, 2.0, 0], [s * 1.18, .62, .05], .98, .80), .5)
    d = d + .03 * np.sin(p[..., 1] * 7 + np.sin(p[..., 0] * 3) * 1.3) * sm(1.5, .7, p[..., 1])
    return np.maximum(np.maximum(d, p[..., 1] - 2.78 + .12 * np.cos(np.arctan2(p[..., 0], p[..., 2]))), .50 - p[..., 1])


poe("base", malha(perna, [-2.9, .3, -2.4], [2.9, 3.1, 2.5], .065), "jeans")
# remendo no traseiro e a cueca de bolinhas aparecendo em cima da calça
poe("base", malha(lambda p: np.maximum(np.abs(perna(p) - .03) - .035, caixa(p, [.95, 1.95, -2.0], [.48, .44, .8], .08)), [.3, 1.3, -2.5], [1.6, 2.6, -1.0], .04), "remendo")
poe("base", malha(lambda p: np.maximum(np.maximum(elip(p, [0, 2.75, .02], [2.47, 1.0, 2.20]), np.abs(p[..., 1] - 2.80 + .12 * np.cos(np.arctan2(p[..., 0], p[..., 2]))) - .24), -elip(p, [0, 2.75, .02], [2.3, 1.4, 2.0])), [-2.8, 2.3, -2.5], [2.8, 3.4, 2.5], .05), "cueca")


def pe(p, s):
    d = une(elip(p, [s * 1.18, .42, .30], [.52, .46, .80]), elip(p, [s * 1.22, .34, 1.05], [.62, .30, .62]), .3); d = une(d, caps(p, [s * 1.18, .4, 0], [s * 1.18, 1.1, 0], .42), .3)
    for i in range(5): d = une(d, elip(p, [s * (.80 + i * .205), .33, 1.68 - abs(i - .6) * .075], [.155 if i else .21, .17 if i else .2, .25]), .07)
    return np.maximum(d, .20 - p[..., 1])


def sola(p, c=(0, 0, 0)):  # chinelo de dedo
    q = p - np.array(c); x, y, z = q[..., 0], q[..., 1], q[..., 2]; w = .62 + .12 * np.sin((z + .9) * 1.5) + .05 * sm(.3, 1.2, z); forma = np.maximum(np.sqrt((x / w) ** 2 + (np.maximum(np.abs(z - .1) - .85, 0) / .62) ** 2) - 1, 0) ; d = np.sqrt((x / w) ** 2 + (np.maximum(np.abs(z - .1) - .85, 0) / .62) ** 2) - 1; d = d * .5
    return np.maximum(d, np.abs(y - .11) - .10)


def tira_chinelo(p, c=(0, 0, 0), alto=.62):
    q = p - np.array(c); d = 9.
    for s in (-1, 1):
        for i in range(8):
            t0, t1 = i / 8, (i + 1) / 8; P = lambda t: [s * .60 * np.sin(t * 1.57) ** .8, .2 + alto * np.sin(t * np.pi) ** .8 * (.9 if t < .5 else 1.0) * (1 - .15 * t), 1.25 - 1.35 * t]; d = np.minimum(d, caps(q, P(t0), P(t1), .085))
    return d


for s in (-1, 1):
    poe("base", malha(lambda p: pe(p, s), [s * 1.2 - 1.0, .1, -.8], [s * 1.2 + 1.0, 1.1, 2.2], .045), "pele")
    poe("base", malha(lambda p: sola(p, (s * 1.2, 0, .45)), [s * 1.2 - 1, -.05, -1.3], [s * 1.2 + 1, .35, 2.4], .045), "chinelo")
    poe("base", malha(lambda p: tira_chinelo(p, (s * 1.2, 0, .40), .55), [s * 1.2 - 1, .1, -.6], [s * 1.2 + 1, 1.1, 2.0], .045), "tira")
poe("chinelo", malha(lambda p: sola(p), [-1, -.05, -1.6], [1, .35, 1.9], .045), "chinelo"); poe("chinelo", malha(lambda p: tira_chinelo(p, (0, 0, 0), .42), [-1, .1, -.6], [1, 1.1, 1.8], .045), "tira")


# ---------------------------------------------------------------- cabeça (origem do giro no pescoço: y = 6,2)
def cranio(p):
    x, y, z = p[..., 0], p[..., 1], p[..., 2]; d = elip(p, [0, 7.75, .02], [1.72, 1.66, 1.68]); d = une(d, elip(p, [0, 7.0, .25], [1.62, 1.05, 1.45]), .7)
    for s in (-1, 1):
        d = une(d, elip(p, [s * .98, 7.12, 1.22], [.66, .56, .52]), .28)                                  # bochecha
        d = une(d, elip(p, [s * 1.74, 7.42, -.05], [.26, .52, .36]), .12); d = tira(d, elip(p, [s * 1.98, 7.44, .10], [.16, .30, .20]), .08)  # orelha
        d = tira(d, elip(p, [s * .66, 7.78, 1.78], [.46, .40, .46]), .16)                                  # órbita
        d = une(d, caps(p, [s * .28, 8.12, 1.62], [s * 1.12, 8.10, 1.30], .17, .13), .22)                  # osso da sobrancelha
        d = une(d, elip(p, [s * .66, 7.38, 1.52], [.44, .09, .14]), .10)                                   # bolsa embaixo do olho
    d = une(d, caps(p, [0, 7.85, 1.68], [0, 7.35, 1.98], .20, .30), .22); d = une(d, elip(p, [0, 7.26, 2.10], [.46, .42, .44]), .16)
    for s in (-1, 1): d = une(d, elip(p, [s * .38, 7.18, 1.92], [.24, .22, .26]), .10)                     # asas do nariz
    d = tira(d, elip(p, [0, 6.62, 1.72], [.52, .17, .45]), .08)                                            # boca
    d = d + .022 * np.sin(y * 19 + .6 * np.cos(x * 2.2)) * sm(8.25, 8.4, y) * sm(9.0, 8.7, y) * sm(.9, 1.3, z)   # rugas da testa
    d = une(d, caps(p, [0, 6.3, -.1], [0, 5.5, -.15], .95), .3); return d


poe("cabeca", malha(cranio, [-2.3, 5.5, -2.0], [2.3, 9.6, 2.8], .05), "pele")
poe("cabeca", malha(lambda p: elip(p, [0, 6.60, 1.45], [.50, .20, .42]), [-.7, 6.2, .8], [.7, 7.0, 2.1], .04), "boca")
for s, L in ((-1, "d"), (1, "e")):
    c = np.array([s * .66, 7.76, 1.30]); poe("olho_" + L, malha(lambda p: elip(p, c, [.46, .46, .46]), c - .6, c + .6, .035), "olho")
    poe("palpebra_" + L, malha(lambda p: np.maximum(np.abs(elip(p, c, [.49, .49, .49])) - .035, -(p[..., 1] - c[1]) - .0), c - .65, c + .65, .03), "pele")


# ---------------------------------------------------------------- braços (ombro em ±2,35; 5,55) e antebraços (cotovelo 1,75 abaixo)
for s, L in ((-1, "d"), (1, "e")):
    poe("braco_" + L, malha(lambda p: np.maximum(une(caps(p, [0, 0, 0], [0, -1.75, 0], .80, .66), elip(p, [0, -1.5, 0], [.78, .22, .78]), .08) + .02 * np.sin(p[..., 1] * 11 + p[..., 0] * 3), -1.86 - p[..., 1]), [-1, -2.1, -1], [1, 1, 1], .05), "camisa")
    def mao(p, s=s):
        d = caps(p, [0, 0, 0], [0, -1.55, 0], .56, .40); d = une(d, elip(p, [0, -2.0, .03], [.50, .52, .30]), .25)
        for i in range(4): x = -.36 + i * .24; d = une(d, une(caps(p, [x, -2.35, .03], [x * 1.12, -2.72, .10], .145), caps(p, [x * 1.12, -2.72, .10], [x * 1.15, -2.98 + .05 * abs(i - 1.5), .22], .135, .12), .05), .07)
        return une(d, caps(p, [-s * .42, -1.95, .10], [-s * .74, -2.35, .28], .17, .15), .12)
    poe("antebraco_" + L, malha(mao, [-1.1, -3.3, -.8], [1.1, .7, .8], .045), "pele")


# ---------------------------------------------------------------- pelos: mechas como as dos bonecos
AN = 7


def mechas(lista, nome, mat="barba"):
    """lista de (pontos do caminho (n,3), normal (n,3), largura, altura)"""
    V, N, T, U, C = [], [], [], [], []; n0 = 0
    for P, NN, larg, alt in lista:
        n = len(P); t = np.linspace(0, 1, n); Tg = nz(np.gradient(P, axis=0)); Na = nz(NN - Tg * (NN * Tg).sum(1, keepdims=True)); S = np.cross(Tg, Na)
        perf = (.45 + .55 * sm(0, .3, t)) * np.sqrt(np.clip(1 - np.clip((t - .45) / .55, 0, 1) ** 2.2, .002, 1)); w, h = larg * perf * .5, alt * perf
        a = np.linspace(np.pi, 0, AN - 1); sx, sy = np.r_[np.cos(a), 0], np.r_[np.sin(a) ** .8, -.35]
        X = P[:, None] + S[:, None] * (w[:, None] * sx)[..., None] + Na[:, None] * (h[:, None] * sy)[..., None]; R = nz(S[:, None] * (sx * np.maximum(h, .02)[:, None])[..., None] + Na[:, None] * ((sy + .15) * np.maximum(w, .03)[:, None])[..., None]); R = nz(R + NN[:, None] * .2)
        q = rng.uniform(0, 1, 3); comp = np.linalg.norm(np.diff(P, axis=0), axis=1).sum(); uv = np.stack([np.broadcast_to((sx * .5 + .5) * larg * 1.5 + q[0], (n, AN)), np.broadcast_to((t * comp * .5 + q[1])[:, None], (n, AN))], -1)
        oc = (.45 + .55 * sm(0, .4, t))[:, None] * np.r_[.62 + .38 * np.sin(a), .35]; c = np.stack([np.full((n, AN), q[2]), oc, np.broadcast_to(t[:, None], (n, AN)), np.ones((n, AN))], -1)
        I = np.arange(n * AN).reshape(n, AN) + n0; A, B = I[:-1], I[1:]; A2, B2 = np.roll(A, -1, 1), np.roll(B, -1, 1); F = np.concatenate([np.stack([A, A2, B], -1).reshape(-1, 3), np.stack([A2, B2, B], -1).reshape(-1, 3)])
        x = X.reshape(-1, 3); f0 = F - n0; fn = np.cross(x[f0[:, 1]] - x[f0[:, 0]], x[f0[:, 2]] - x[f0[:, 0]])
        if (fn * R.reshape(-1, 3)[f0[:, 0]]).sum() < 0: F = F[:, ::-1]
        V.append(x); N.append(R.reshape(-1, 3)); T.append(F); U.append(uv.reshape(-1, 2)); C.append(c.reshape(-1, 4)); n0 += n * AN
    poe(nome, (np.concatenate(V), np.concatenate(N), np.concatenate(T)), mat, np.concatenate(U), np.concatenate(C))


def no_cranio(p):  # leva o ponto para a superfície da cabeça
    for _ in range(6):
        d = cranio(p); g = nz(np.stack([cranio(p + np.eye(3)[k] * .02) - cranio(p - np.eye(3)[k] * .02) for k in range(3)], -1)); p = p - g * d[:, None]
    return p, g


# barba: nasce no queixo e nas bochechas, desce sobre a barriga, ondulada
L = []
for cam in range(4):
    n = 30 - cam * 3
    for i in range(n):
        a = (i + .5 + .5 * (cam % 2)) / n * 2 - 1 + rng.normal(0, .02); an = a * 1.75; y0 = 6.42 + cam * .17 + .55 * abs(a) ** 2.2
        p0 = np.array([[np.sin(an) * 1.5, y0, .25 + np.cos(an) * 1.35]]); p0, g0 = no_cranio(p0); p0, g0 = p0[0], g0[0]
        if p0[2] < -.35: continue
        comp = (2.9 - 1.5 * abs(a) ** 1.5) * rng.uniform(.85, 1.1) * (1 - .10 * cam); t = np.linspace(0, 1, 13)[:, None]; fora = nz(np.array([np.sin(an), .0, np.cos(an)]))
        q = p0 + t * comp * np.array([-.16 * np.sin(an) * 1.0, -1, 0]) + fora * (.16 * cam + .62 * np.sin(np.clip(t * 1.25, 0, 1) * np.pi * .55)) * (.35 + .65 * sm(0, .5, t)) + fora * .25 * t ** 2
        fa = rng.uniform(0, 6.3); q = q + np.cross(fora, [0, 1, 0]) * np.sin(t * 7.5 + fa) * .11 * sm(.1, .6, t) + fora * np.cos(t * 7.5 + fa) * .06 * t
        L.append((q, np.broadcast_to(fora, (13, 3)), rng.uniform(.42, .62), .20))
mechas(L, "barba")
# bigode: dois leques que saem de baixo do nariz
L = []
for s in (-1, 1):
    for i in range(7):
        t = np.linspace(0, 1, 11)[:, None]; ab = i / 6; ini = np.array([s * .06, 6.98 - ab * .10, 2.12 - ab * .05]); q = ini + np.concatenate([s * (1.55 - .25 * ab) * t, (-.10 - .55 * ab) * t + .30 * np.sin(t * np.pi) * (1 - ab) - .25 * t ** 2 * 0 + .34 * t ** 3 * (1 - ab), -.75 * t ** 1.7 + .12 * np.sin(t * np.pi)], 1)
        L.append((q, np.broadcast_to(nz(np.array([s * .25, .15, 1.0])), (11, 3)), .34, .17))
mechas(L, "cabeca")
# sobrancelhas grossas, cada uma uma peça
for s, k in ((-1, "d"), (1, "e")):
    L = []
    for i in range(9):
        t = np.linspace(0, 1, 7)[:, None]; u = i / 8; ini = np.array([s * (.22 + u * .78), 8.13 + .10 * np.sin(u * np.pi), 1.84 - u * .36]); q = ini + np.concatenate([s * (.30 + .22 * u) * t, (.34 - .26 * u) * t - .14 * t ** 2, .16 * np.sin(t * np.pi) - .16 * t * u], 1); L.append((q, np.broadcast_to(nz(np.array([s * .2 * u, .25, 1.0])), (7, 3)), .25, .13))
    mechas(L, "sobrancelha_" + k)
# coroa de cabelo dos lados e atrás, careca em cima, três fios teimosos
L = []
for cam in range(4):
    for i in range(34):
        a = np.radians(68 + (i + .5 * (cam % 2)) / 33 * 224); y0 = 7.05 + cam * .36 + rng.normal(0, .03); p0, g0 = no_cranio(np.array([[np.sin(a) * 1.75, y0, np.cos(a) * 1.7]])); p0, g0 = p0[0], g0[0]; t = np.linspace(0, 1, 9)[:, None]
        q = p0 + t * rng.uniform(.75, 1.0) * np.array([np.sin(a) * .10, -1, np.cos(a) * .10]) + g0 * (.02 + .30 * t ** 1.3 * rng.uniform(.7, 1.3)) + np.cross(g0, [0, 1, 0]) * np.sin(t * 5 + rng.uniform(0, 6)) * .07; L.append((q, np.broadcast_to(g0, (9, 3)), rng.uniform(.34, .46), .15))
for x, c in ((-.16, .55), (.0, .75), (.17, .6)): t = np.linspace(0, 1, 9)[:, None]; L.append((np.array([x, 9.36, -.05]) + np.concatenate([x * 1.6 * t + .12 * np.sin(t * 4), c * t, -.35 * t ** 2], 1), np.broadcast_to([0., 0, 1], (9, 3)), .07, .05))
mechas(L, "cabeca")

# ---------------------------------------------------------------- sombra de contato e arquivo
GIRO = {"base": (0, 0, 0), "tronco": (0, 2.5, 0), "cabeca": (0, 6.2, 0), "barba": (0, 6.75, 1.0), "olho_e": (.66, 7.76, 1.30), "olho_d": (-.66, 7.76, 1.30), "palpebra_e": (.66, 7.76, 1.30), "palpebra_d": (-.66, 7.76, 1.30), "sobrancelha_e": (.66, 8.12, 1.6), "sobrancelha_d": (-.66, 8.12, 1.6)}
corpo_todo = trimesh.util.concatenate([trimesh.Trimesh(v, t, process=False) for n in ("base", "tronco", "cabeca") for v, _, t, m, _, _ in PECAS[n] if m in ("camisa", "jeans", "pele")]); ray = trimesh.ray.ray_pyembree.RayMeshIntersector(corpo_todo)
cena = trimesh.Scene(); tot = 0
for nome, ps in PECAS.items():
    for i, (v, n, t, mat, uv, tom) in enumerate(ps):
        if tom is None:
            ao = np.ones(len(v))
            if nome in ("base", "tronco", "cabeca"):
                oc = np.zeros(len(v)); w = np.zeros(len(v))
                for _ in range(20): d = nz(rng.normal(size=3)); dd = d * np.sign(n @ d)[:, None]; co = (n * dd).sum(1); hit = ray.intersects_location(v + n * .03, dd, multiple_hits=False); dist = np.full(len(v), 9.); dist[hit[1]] = np.linalg.norm(hit[0] - v[hit[1]], axis=1); oc += co * (1 - sm(0, 1.6, dist)); w += co
                ao = 1 - oc / w
            tom = np.stack([ao, ao, ao, np.ones_like(ao)], 1)
        o = np.array(GIRO.get(nome, (0, 0, 0)), float)
        m = trimesh.Trimesh(v - o, t, vertex_normals=n, process=False); m.visual = trimesh.visual.TextureVisuals(uv=uv if uv is not None else np.stack([v[:, 0] * .2, v[:, 1] * .2], 1), material=trimesh.visual.material.PBRMaterial(name=mat))
        m.vertex_attributes["color"] = (np.clip(tom, 0, 1) * 255).astype(np.uint8); tot += len(t)
        cena.add_geometry(m, node_name=f"{nome}-{i}", geom_name=f"{nome}-{i}", transform=trimesh.transformations.translation_matrix(o))
b = cena.export(file_type="glb")
n_ = struct.unpack("<I", b[12:16])[0]; j = json.loads(b[20:20 + n_]); bina = b[20 + n_:]  # a cor precisa do nome oficial para o Godot ler
for me in j["meshes"]:
    at = me["primitives"][0]["attributes"]; at["COLOR_0"] = at.pop("_color"); j["accessors"][at["COLOR_0"]]["normalized"] = True
js = json.dumps(j, separators=(",", ":")).encode(); js += b" " * (-len(js) % 4); b = b"glTF" + struct.pack("<III", 2, 20 + len(js) + len(bina), len(js)) + b"JSON" + js + bina
open(os.path.join(AQUI, "../../assets/gigante/vovo.glb"), "wb").write(b); print("triângulos", tot, "MB", len(b) / 1e6, {k: sum(len(x[2]) for x in v) for k, v in PECAS.items()})

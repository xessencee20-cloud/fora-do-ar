#!/usr/bin/env python3
"""Cria os materiais do cenário por cálculo: cor, relevo e ORM (sombra, aspereza, metal). Repetem sem emenda.
Uso: python3 tools/cenario/materiais.py"""
import os
import numpy as np, cv2
import scipy.ndimage as nd
N = 1024; OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "assets", "materiais"); os.makedirs(OUT, exist_ok=True)
r = np.random.default_rng(11); Y, X = np.mgrid[0:N, 0:N] / N
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))


def ruido(beta, lo=1, hi=512, ax=1., ay=1.):
    """ruído que repete: beta alto = nuvens grandes. ax/ay esticam (veio de madeira, escorrido)"""
    fx, fy = np.fft.fftfreq(N) * N * ax, np.fft.fftfreq(N) * N * ay; k = np.hypot(*np.meshgrid(fx, fy)); k[0, 0] = 1
    a = np.where((k >= lo) & (k <= hi), k ** -beta, 0); z = np.fft.ifft2(np.fft.fft2(r.normal(size=(N, N))) * a).real
    z -= z.mean(); return z / z.std()


u = lambda z: 0.5 + 0.5 * np.tanh(z * .8)
G = lambda a, s: nd.gaussian_filter(a, s, mode="wrap")
def mix(a, b, t): t = np.asarray(t)[..., None]; return np.asarray(a, float) * (1 - t) + np.asarray(b, float) * t
def cor(h): return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)], float) / 255


def riscos(n, comp, larg=1, dirx=None):
    im = np.zeros((N * 3, N * 3), np.float32)
    for _ in range(n):
        p = r.uniform(N, 2 * N, 2); a = r.uniform(0, np.pi) if dirx is None else dirx + r.normal(0, .12); L = r.exponential(comp); c = r.normal(0, .15)
        q = np.array([p + np.array([np.cos(a + c * t), np.sin(a + c * t)]) * L * t for t in np.linspace(0, 1, 9)])
        cv2.polylines(im, [(q * 8).astype(np.int32)], False, float(r.uniform(.25, 1)), larg, cv2.LINE_AA, 3)
    return np.clip(sum(im[i * N:(i + 1) * N, j * N:(j + 1) * N] for i in range(3) for j in range(3)), 0, 1)


def grava(nome, c, h, asp, met=0., forca=1.0, ao=1.0):
    h = h.astype(float); gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * forca * 8; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * forca * 8
    n = np.stack([-gx, gy, np.ones_like(gx)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
    cav = np.clip(1 - np.clip(G(h, 14) - h, 0, 1) * 1.6 * ao - np.clip(G(h, 4) - h, 0, 1) * 1.8 * ao, 0, 1)
    f = lambda n_, a: cv2.imwrite(f"{OUT}/{nome}_{n_}", (np.clip(a, 0, 1)[..., ::-1] * 255).round().astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 95])
    f("cor.webp", c); f("relevo.png", n * .5 + .5); f("orm.webp", np.stack([cav, np.broadcast_to(asp, h.shape), np.broadcast_to(met, h.shape)], -1)); print(nome)


# --- concreto pintado de estúdio: tinta cinza gasta, rachaduras, manchas
a, b, c = ruido(1.6, 1, 40), ruido(1.1, 8, 300), ruido(.4, 60); gasto = sm(.35, .75, a * .55 + b * .5 + c * .12)
v = np.abs(ruido(1.5, 2, 90)); rach = sm(.035, .0, v) * sm(.2, .9, ruido(1.8, 1, 12)); ri = riscos(160, 90)
h = .5 + b * .02 + c * .012 - gasto * .05 - rach * .25 - ri * .02; mancha = sm(.5, 1.6, ruido(1.9, 1, 20))
k = mix(mix(cor("55575b") * (1 + .0), cor("74706a"), gasto * .5), cor("1d1c1b"), rach * .85); k *= (1 + b * .05 + c * .035)[..., None]; k = mix(k, k * cor("7a6a58") * 1.7, mancha * .25); k = mix(k, cor("a09a90"), ri * .25)
grava("concreto", k, h, np.clip(.46 + gasto * .34 - mancha * .16 + c * .03, .15, .95), 0, 2.2)
# --- tábuas do palco, pintadas de preto, arranhadas até a madeira
T = 8; t = X * T; it = np.floor(t).astype(int); fr = t - it; des = r.uniform(0, 1, T)[it % T]; cabo = ((Y + des) % 1); vao = np.minimum(np.minimum(fr, 1 - fr) / T * N, np.minimum(cabo, 1 - cabo) * N)
veio = ruido(1.1, 2, 400, ax=.055, ay=1.); gr = ruido(.6, 30, 512, ax=.04, ay=1.); tom = r.uniform(-1, 1, T)[it % T]
fresta = sm(3.2, .8, vao); ri = np.clip(riscos(420, 150) + riscos(60, 300, 2), 0, 1); gasto = np.clip(sm(1.35, 2.3, ruido(1.1, 3, 80) + gr * .35 + tom * .25) + ri * .8 + sm(8, 2, vao) * .35 * u(ruido(1, 10)), 0, 1)
mad = mix(cor("7a5230"), cor("3d2616"), u(veio + gr * .5)); tinta = cor("1a1b1f") * (1 + tom * .10 + ruido(1, 6, 200) * .06)[..., None]; k = mix(tinta, mad, gasto * .8); k = mix(k, [.01, .01, .01], fresta)
grava("palco", k, .5 + gr * .018 + veio * .01 - gasto * .05 - fresta * .5 + tom * .01, np.clip(.38 + gasto * .32 + gr * .03, .2, .9), 0, 2.0)
# --- compensado cru
veio = ruido(1.1, 2, 400, ax=1., ay=.055); gr = ruido(.6, 30, 512, ax=1., ay=.04)
k = mix(cor("b98d5c"), cor("8a6038"), u(veio * .8 + gr * .4)); no = sum(np.exp(-(((X - p[0] + .5) % 1 - .5) ** 2 * 900 + ((Y - p[1] + .5) % 1 - .5) ** 2 * 260)) for p in r.uniform(0, 1, (7, 2))); k = mix(k, cor("4e2e16"), np.clip(no, 0, 1) * .8); k *= (1 - sm(.6, 1.7, ruido(1.7, 1, 30)) * .25)[..., None]
grava("compensado", k, .5 + gr * .02 + veio * .012 + no * .05, .74 + gr * .03, 0, 1.6)
# --- tijolo pintado, descascando
L, A = 4, 12; fy = Y * A; iy = np.floor(fy).astype(int); fx = X * L + (iy % 2) * .5; ix = np.floor(fx).astype(int); dx = np.minimum(fx - ix, 1 - fx + ix) / L * N; dy = np.minimum(fy - iy, 1 - fy + iy) / A * N; ond = ruido(1.1, 10, 200) * 1.3
d = np.minimum(dx, dy) + ond; bl = sm(3, 8, d); tom = r.uniform(-1, 1, (A, L))[iy % A, ix % L]; c = ruido(.7, 20); tin = sm(-.25, .05, ruido(1.5, 2, 150) + bl * .25 - .1)
br = mix(cor("5a3a31"), cor("774c3c"), u(tom + c * .5)); k = mix(cor("6c665e"), br, bl); k = mix(k, cor("39454b") * (1 + tom * .08 + c * .04)[..., None], tin); esc = sm(.4, 1.6, ruido(1.5, 1, 100, ax=.18, ay=1)); k *= (1 - esc * .35)[..., None]
grava("tijolo", k, .25 + bl * .35 + tom * .03 * bl + c * .02 + tin * .03, np.clip(.85 - tin * .28 + c * .03, .3, 1), 0, 1.6)
# --- metal pintado: textura neutra, a cor vem do objeto
c = ruido(.3, 90); ri = riscos(240, 120); k = np.ones((N, N, 3)) * (.80 + ruido(1.6, 1, 60) * .035 + c * .012)[..., None]; k = mix(k, [.55] * 3, ri * .3)
grava("pintado", k, .5 + c * .010 + ruido(1.2, 8, 120) * .006 - ri * .03, np.clip(.40 + ruido(1.5, 2, 80) * .06 + ri * .2, .2, .9), 0, 1.5)
# --- metal enferrujado
a = ruido(1.4, 2, 200); c = ruido(.5, 30); f = sm(-.3, .9, a + c * .25); k = mix(mix(cor("5c5a58"), cor("83817c"), u(ruido(1.2, 4))), mix(cor("6d3415"), cor("a85a22"), u(c + a * .4)), f); k = mix(k, cor("2c1409"), sm(.9, 2, a))
grava("ferrugem", k, .5 + f * .05 + c * .03 * f, .38 + f * .5, 1 - f, 1.8)
# --- veludo
c = ruido(.2, 120); w = ruido(1.3, 3, 60, ax=.3, ay=1); k = np.ones((N, N, 3)) * (.72 + w * .09 + c * .05)[..., None]; grava("veludo", k, .5 + c * .02 + w * .02, .93, 0, 1.2)
# --- espuma acústica: pirâmides
q = 8; p = np.maximum(np.abs((X * q) % 1 - .5), np.abs((Y * q) % 1 - .5)) * 2; c = ruido(.3, 60); k = mix(cor("3b3c42"), cor("15161a"), p ** 1.5) * (1 + c * .07)[..., None]; k = mix(k, cor("6d675e"), sm(.9, .3, p) * .22 * u(ruido(1.3, 2, 80)))
grava("espuma", k, (1 - p) * .9 + c * .01, .95, 0, 2.4, 1.2)
# --- papel de parede da sala de mentira: losangos dourados sobre verde-petróleo
q = 6; lx, ly = (X * q) % 1 - .5, (Y * q) % 1 - .5; l1 = np.abs(np.abs(lx) + np.abs(ly) - .5); l2 = np.abs(np.abs(lx) + np.abs(ly) - .28); ouro = np.maximum(sm(.035, .018, l1), sm(.02, .008, l2) * .8); ouro = np.maximum(ouro, sm(.07, .05, np.hypot(lx, ly)))
c = ruido(.4, 60); umid = sm(.5, 1.7, ruido(1.7, 1, 30)); desb = u(ruido(1.5, 1, 30)); k = mix(cor("1f5a5c"), cor("2f7471"), desb); k = mix(k, cor("d3a24a"), ouro * .9 * sm(-1.4, -.4, ruido(1.3, 3, 120))); k *= (1 + c * .03)[..., None]; k = mix(k, k * cor("8a7350") * 1.4, umid * .55)
grava("papel", k, .5 + ouro * .05 + c * .01, np.clip(.62 - ouro * .22, 0, 1), ouro * .55, 1.4)
# --- estofado: trama grossa
q = 64; tr = np.sin(X * q * 2 * np.pi) * np.sin(Y * q * 2 * np.pi); c = ruido(.3, 40); k = np.ones((N, N, 3)) * (.74 + tr * .10 + c * .05 + ruido(1.5, 1, 40) * .05)[..., None]; grava("estofado", k, .5 + tr * .06 + c * .02, .90, 0, 1.0)
# --- sujeira geral (r manchas grandes, g pó fino, b escorrido) para quebrar a repetição
z = np.stack([u(ruido(1.7, 1, 120)), u(ruido(.9, 4)), u(ruido(1.4, 2, 300, ax=.08, ay=1) * 1.2)], -1); cv2.imwrite(f"{OUT}/sujeira.webp", (z[..., ::-1] * 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 95])

#!/usr/bin/env python3
"""Mechas de cabelo em 3D. Cada mecha nasce no couro pintado, segue o sentido do penteado sobre a cabeça e solta a ponta.
Uso: python3 cabelo.py pasta nome...   Entrada: pasta/<nome>_{v,n,u,b,w,i}.bin (tools/bonecos/extrair.gd) e a pintura em assets/bonecos.
Saída: pasta/<nome>_cab_*.bin, que tools/bonecos/vestir.gd transforma em assets/bonecos/<nome>_cabelo.res"""
import sys, os
import numpy as np, cv2, trimesh

D = sys.argv[1]; AQUI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/bonecos")
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((np.asarray(x, float) - a) / (b - a), 0, 1))
nz = lambda v: v / (np.linalg.norm(v, axis=-1, keepdims=True) + 1e-9)
AN = 7  # pontos em volta da mecha


class Cabeca:
    def __init__(s, n):
        L = lambda k, t, c: np.fromfile(f"{D}/{n}_{k}.bin", t).reshape(-1, c)
        s.V, s.N, s.U, B, W, T = L("v", "f4", 3).astype(float), L("n", "f4", 3).astype(float), L("u", "f4", 2), L("b", "i4", 4), L("w", "f4", 4), L("i", "i4", 3)
        osso = B[np.arange(len(s.V)), W.argmax(1)]; s.T = T[np.isin(osso[T[:, 0]], (4, 5))]
        s.ray = trimesh.ray.ray_pyembree.RayMeshIntersector(trimesh.Trimesh(s.V, s.T, process=False))
        im = cv2.imread(f"{AQUI}/{n}_cor.webp"); s.im = cv2.GaussianBlur(im, (0, 0), 1.2).astype(np.float32)
        s.cy = 1.13

    def olha(s, p):
        """ponto da cabeça na direção de p, normal macia, cor e se acertou"""
        o = np.stack([np.zeros(len(p)), np.minimum(p[:, 1], s.cy), np.zeros(len(p))], 1); d = nz(p - o)
        loc, ri, ti = s.ray.intersects_location(o + d * 1.5, -d, multiple_hits=False)
        q = p.copy(); n = d.copy(); c = np.zeros((len(p), 3)); ok = np.zeros(len(p), bool); ok[ri] = True; q[ri] = loc
        tv = s.T[ti]; b = trimesh.triangles.points_to_barycentric(s.V[tv], loc); b = np.nan_to_num(b)
        n[ri] = nz((s.N[tv] * b[..., None]).sum(1) * .45 + d[ri] * .55)
        uv = (s.U[tv] * b[..., None]).sum(1) * 2048
        c[ri] = cv2.remap(s.im, uv[:, 0].astype(np.float32).reshape(-1, 1), uv[:, 1].astype(np.float32).reshape(-1, 1), cv2.INTER_LINEAR).reshape(-1, 3)
        return q, n, c, ok


def pele(c):
    l = cv2.cvtColor(np.clip(c, 0, 255).astype(np.uint8).reshape(-1, 1, 3), cv2.COLOR_BGR2LAB).reshape(-1, 3).astype(float)
    return sm(95, 118, l[:, 0]) * sm(128, 133, l[:, 1])


def ruivo(c):
    h = cv2.cvtColor(np.clip(c, 0, 255).astype(np.uint8).reshape(-1, 1, 3), cv2.COLOR_BGR2HSV).reshape(-1, 3).astype(float)
    return sm(120, 150, h[:, 1]) * ((h[:, 0] < 14) | (h[:, 0] > 174))


def espalhar(dirs, dist, rng):
    """pontos bem distribuídos: descarta quem cai perto demais de outro"""
    fica = []
    for i in range(len(dirs)):
        if all(np.linalg.norm(dirs[i] - dirs[j]) > max(dist[i], dist[j]) for j in fica[-600:]): fica.append(i)
    return np.array(fica, int)


# ---- penteados: sentido do cabelo em cada ponto p (n,3). x = esquerda do boneco, y = cima, z = frente
def f_buiu(p, t, e):  # topete jogado para o lado, a partir da risca
    topo = sm(1.20, 1.34, p[:, 1]); tras = sm(.02, -.14, p[:, 2]); fr = sm(.05, .18, p[:, 2])
    a = np.stack([-1.0 * np.ones(len(p)), .45 * fr, -.35 - .45 * fr], 1)
    b = np.stack([-.20 * np.ones(len(p)) - p[:, 0] * .5, -np.ones(len(p)), -.55 * (1 - tras)], 1)
    k = (topo * (1 - .75 * tras))[:, None]
    return a * k + b * (1 - k)


def f_windust(p, t, e):
    tras = sm(-.02, -.20, p[:, 2]); baixo = sm(1.34, 1.12, p[:, 1])
    a = np.stack([p[:, 0] * .9 + .10, .25 * sm(.05, .2, p[:, 2]), -np.ones(len(p))], 1)
    b = np.stack([-p[:, 0] * .5, -np.ones(len(p)), -.35 * (1 - tras)], 1)
    k = np.maximum(tras * sm(1.44, 1.30, p[:, 1]), baixo * .55)[:, None]
    return a * (1 - k) + b * k


def f_remix(p, t, e):  # curto, penteado de lado, para cima na frente
    topo = sm(1.22, 1.36, p[:, 1]); tras = sm(.0, -.14, p[:, 2]); fr = sm(.06, .18, p[:, 2])
    a = np.stack([-1.0 * np.ones(len(p)), .9 * fr, .25 - .7 * fr], 1)
    b = np.stack([-p[:, 0] * .4 - .2, -np.ones(len(p)), -.45 * (1 - tras)], 1)
    k = (topo * (1 - .85 * tras))[:, None]
    return a * k + b * (1 - k)


def f_cacho(volta):
    def f(p, t, e):  # cai do redemoinho para fora e enrola sobre si mesmo
        fora = np.stack([p[:, 0], -np.abs(p[:, 1] - 1.13) * .2 - .35 * np.hypot(p[:, 0], p[:, 2]), p[:, 2]], 1)
        n = nz(p - [0, 1.13, 0]); f0 = nz(fora - n * (fora * n).sum(1, keepdims=True)); l = np.cross(n, f0)
        a = e["fase"] + e["mao"] * volta * t
        return f0 * np.cos(a)[:, None] + l * np.sin(a)[:, None]
    return f


def f_longo(onda, risca):
    def f(p, t, e):
        alto = sm(1.22, 1.42, p[:, 1]); s = np.sign(p[:, 0] - risca)
        a = np.stack([s * 1.0, -.1 * np.ones(len(p)), -.28 * np.ones(len(p)) - .25 * sm(.05, .2, p[:, 2])], 1)
        b = np.stack([s * .06, -np.ones(len(p)), -.10 * sm(.05, .2, p[:, 2])], 1)
        d = a * alto[:, None] + b * (1 - alto)[:, None]
        n = nz(np.stack([p[:, 0], 0 * p[:, 0], p[:, 2]], 1)); l = np.cross(n, [0, 1, 0])
        w = onda * np.sin(e["fase"] + t * e["nondas"] * 2 * np.pi) * sm(.15, .5, t)
        return nz(d) + l * w[:, None]
    return f


CAB = {
 # dist: distância entre mechas · comp, larg, alt: comprimento, largura e altura em unidades de 1,5 de altura · solta: quanto a ponta levanta
 "buiu":    dict(f=f_buiu, dist=.050, comp=(.15, .21), larg=(.046, .066), alt=.026, solta=.030, flex=1.0, seed=3),
 "windust": dict(f=f_windust, dist=.044, comp=(.17, .24), larg=(.036, .052), alt=.019, solta=.016, flex=.8, seed=4),
 "remix":   dict(f=f_remix, dist=.039, comp=(.085, .125), larg=(.030, .044), alt=.018, solta=.016, flex=.8, seed=6),
 "essency": dict(f=f_cacho(4.6), dist=.052, comp=(.15, .21), larg=(.028, .037), alt=.025, solta=.026, flex=.9, seed=5),
 "fainho":  dict(f=f_cacho(4.4), dist=.054, comp=(.16, .22), larg=(.032, .042), alt=.026, solta=.024, flex=1.1, seed=7),
 "juju":    dict(f=f_longo(.16, 0.0), dist=.050, larg=(.050, .074), alt=.020, solta=.022, flex=1.0, seed=8, longo=True, ondas=(1.0, 1.5), fim=.80, mola=.004),
 "nynxy":   dict(f=f_longo(.10, 0.10), dist=.056, larg=(.046, .062), alt=.028, solta=.030, flex=1.0, seed=9, longo=True, ondas=(2.6, 3.4), fim=.82, mola=.026),
}


def fazer(nome):
    c = CAB[nome]; rng = np.random.default_rng(c["seed"]); H = Cabeca(nome); longo = c.get("longo", False)
    cab = (lambda k: ruivo(k)) if nome == "nynxy" else (lambda k: 1 - pele(k))
    d = nz(rng.normal(size=(26000, 3))); d = d[d[:, 1] > (-.15 if longo else -.75)]
    p, n, cor, ok = H.olha(np.array([0, H.cy, 0]) + d * .1 if longo else np.array([0, H.cy, 0]) + d * .1)
    # abaixo do centro o raio é horizontal: refaz com a altura certa
    y = H.cy + np.where(d[:, 1] < 0, d[:, 1] * .36, 0); baixo = d[:, 1] < 0
    p2, n2, cor2, ok2 = H.olha(np.stack([d[:, 0], y, d[:, 2]], 1)); p[baixo], n[baixo], cor[baixo], ok[baixo] = p2[baixo], n2[baixo], cor2[baixo], ok2[baixo]
    # só onde a pintura é cabelo, com folga da linha do rosto
    viz = [H.olha(p + o) for o in (np.array([0, -.012, .004]), np.array([.01, 0, 0]), np.array([-.01, 0, 0]))]
    m = ok & (cab(cor) > .6) & np.all([cab(v[2]) > .5 for v in viz], 0)
    x, y_, z = p.T
    if nome in ("buiu", "windust", "remix"):
        lado = np.abs(x) > .22
        m &= ~(lado & (y_ < {"buiu": 1.27, "windust": 1.20, "remix": 1.27}[nome]) & (z > -.14))  # laterais raspadas continuam raspadas
        m &= y_ > np.where(z < -.05, .97, 1.10)
        m &= ~((z > .17) & (y_ < 1.30))
    if nome == "essency": m &= (y_ > np.where(z > .12, 1.20, np.where(z > -.06, 1.16, .97)))
    if nome == "fainho":
        m &= (np.abs(x) < .255) & (y_ > np.where(z > .02, 1.19, .95)); m &= ~((np.abs(z - .0) < .062) & (y_ > 1.0) & (np.abs(x) > .0))
    if longo: m &= (y_ > 1.08) & ~((z > .12) & (y_ < 1.28))
    if nome == "nynxy": m &= z < .10  # a franja e a trança pintadas aparecem
    p, n = p[m], n[m]
    baixo_ = sm(1.15, .95, p[:, 1]) * (not longo)
    dist = c["dist"] * (1 - .28 * baixo_) * rng.uniform(.85, 1.1, len(p))
    q = espalhar(p, dist, rng); p, n, baixo_ = p[q], n[q], baixo_[q]; K = len(p)
    e = dict(fase=rng.uniform(0, 2 * np.pi, K), mao=rng.choice([-1., 1.], K), nondas=rng.uniform(*c.get("ondas", (1, 1)), K))
    larg = rng.uniform(*c["larg"], K) * (1 - .25 * baixo_)
    comp = np.ones(K) * .95 if longo else rng.uniform(*c["comp"], K) * (1 - .45 * baixo_)
    fim = c.get("fim", 0) + rng.uniform(-.035, .035, K) + .03 * sm(.0, .18, p[:, 2])
    S = 18 if longo else 9; M = 38 if longo else S
    # ---- caminho em passos pequenos, sem invadir o rosto nem a pele raspada
    P = np.zeros((K, M + 1, 3)); NN = np.zeros_like(P); pos = p.copy(); dirp = None; vale = np.ones(K, bool); anda = np.zeros((K, M + 1))
    for i in range(M + 1):
        t = np.full(K, i / M); s, nn, cc, ok = H.olha(pos)
        if longo:  # passou da barra do cabelo: desce reto
            no = ok & (pos[:, 1] > .87); s = np.where(no[:, None], s, pos); hn = nz(np.stack([pos[:, 0], 0 * pos[:, 0], pos[:, 2]], 1)); nn = np.where(no[:, None], nn, hn)
            vale &= ~((s[:, 2] > .10) & (np.abs(s[:, 0]) < .235) & (s[:, 1] < 1.30) & (s[:, 1] > .84))
        if nome == "fainho": vale &= ~((np.abs(s[:, 2] + .005) < .050) & (s[:, 1] > .95)) & (np.abs(s[:, 0]) < .285)
        P[:, i], NN[:, i] = s, nn
        f = c["f"](s, t, e); f = nz(f - nn * (f * nn).sum(1, keepdims=True))
        if dirp is not None: f = nz(f * (.75 if not longo else .5) + dirp * (.25 if not longo else .5))
        passo = comp / M * (1 if longo else np.where(ok & (cab(cc) < .5) & (i > 1), .30, 1.0)); dirp = f; pos = s + f * passo[:, None]
        if i < M: anda[:, i + 1] = anda[:, i] + passo
    if longo:  # corta na altura certa e redistribui os pontos
        for k in range(K):
            j = np.argmax(P[k, :, 1] < fim[k]) if (P[k, :, 1] < fim[k]).any() else M; comp[k] = anda[k, j]
            q = np.linspace(0, j, S + 1); P[k, :S + 1] = np.stack([np.interp(q, np.arange(M + 1), P[k, :, d]) for d in range(3)], 1); NN[k, :S + 1] = np.stack([np.interp(q, np.arange(M + 1), NN[k, :, d]) for d in range(3)], 1)
        P, NN = P[:, :S + 1], nz(NN[:, :S + 1]); vale &= comp > .2
    P, NN, comp, larg, baixo_ = P[vale], NN[vale], comp[vale], larg[vale], baixo_[vale]; e = {k: v[vale] for k, v in e.items()}; K = len(P)
    for _ in range(2): NN[:, 1:-1] = nz(NN[:, 1:-1] * .5 + (NN[:, :-2] + NN[:, 2:]) * .25)
    t = np.linspace(0, 1, S + 1)[None]; sorte = rng.uniform(.6, 1.35, (K, 1))
    if longo:
        ergue = -.012 + .024 * sm(0, .15, t) * sorte + (c["solta"] * sm(.45, 1.0, t)) * sorte
        # cacho: a mecha dá voltas em torno do próprio caminho, mais abertas embaixo
        g = e["fase"][:, None] + t * e["nondas"][:, None] * 2 * np.pi * (comp[:, None] / .6); r = c["mola"] * sm(.18, .6, t) * (1 - .35 * sm(.85, 1, t))
        Tc = nz(np.gradient(P, axis=1)); P = P + np.cross(Tc, NN) * (r * np.cos(g))[..., None] + NN * (r * (np.sin(g) + .6))[..., None]
    else:
        ergue = -.010 + (.010 + c["alt"] * .25) * sm(0, .3, t) + c["solta"] * (1 - .6 * baixo_[:, None]) * sorte * sm(.25, 1.0, t) ** 1.3
    P = P + NN * ergue[..., None]
    # ---- seção
    Tg = np.gradient(P, axis=1); Tg = nz(Tg); N_ = nz(NN - Tg * (NN * Tg).sum(-1, keepdims=True)); Sd = np.cross(Tg, N_)
    if longo: perfil = sm(0, .10, t) * .35 + .65 * sm(0, .30, t); perfil = perfil * np.sqrt(np.clip(1 - np.clip((t - .62) / .38, 0, 1) ** 2.4, .004, 1))
    else: perfil = (.45 + .55 * sm(0, .35, t)) * np.sqrt(np.clip(1 - np.clip((t - .35) / .65, 0, 1) ** 2.2, .0009, 1))
    w = larg[:, None] * perfil * .5 * (1.25 if longo else 1.15); h = c["alt"] * rng.uniform(.8, 1.2, (K, 1)) * perfil
    ang = np.linspace(np.pi, 0, AN - 1); sx = np.r_[np.cos(ang), 0.0]; sy = np.r_[np.sin(ang) ** .8, -.35]
    X = P[:, :, None] + Sd[:, :, None] * (w[..., None] * sx)[..., None] + N_[:, :, None] * (h[..., None] * sy)[..., None]
    # normal da elipse + leve inclinação para a ponta
    wn, hn = np.maximum(w, .004), np.maximum(h, .003); nr = Sd[:, :, None] * (sx * hn[..., None])[..., None] + N_[:, :, None] * ((sy + .15) * wn[..., None])[..., None]; nr = nz(nr)
    nr = nz(nr + NN[:, :, None] * .25)
    # ---- dados por vértice
    v_ = t * comp[:, None]; uv = np.stack([np.broadcast_to((sx * .5 + .5), (K, S + 1, AN)) * np.broadcast_to(larg[:, None, None], (K, S + 1, AN)) * 9 + rng.uniform(0, 1, (K, 1, 1)), np.broadcast_to(v_[..., None], (K, S + 1, AN)) * 3 + rng.uniform(0, 1, (K, 1, 1))], -1)
    if longo: fl = sm(1.18, .78, P[:, :, 1]) ** 1.1 * (.8 + .4 * rng.uniform(0, 1, (K, 1)))
    else: fl = t ** 1.8 * (1 - .65 * baixo_[:, None]) * rng.uniform(.75, 1.25, (K, 1))
    flex = np.broadcast_to((fl * c["flex"])[..., None], (K, S + 1, AN)); fase = np.broadcast_to(rng.uniform(0, 1, (K, 1, 1)), (K, S + 1, AN))
    oc = np.broadcast_to(((.42 + .58 * sm(0, .45 if not longo else .12, t)))[..., None], (K, S + 1, AN)) * (np.r_[.62 + .38 * np.sin(ang), .35])
    tom = np.broadcast_to(rng.uniform(0, 1, (K, 1, 1)), (K, S + 1, AN)); ponta = np.broadcast_to(t[..., None], (K, S + 1, AN))
    cor = np.stack([tom, oc, ponta, np.ones_like(tom)], -1)
    if nome == "windust":  # haste dos óculos: duas mechas viram uma barra chata da armação até a orelha
        for k, s_ in enumerate((-1, 1)):
            z_ = np.linspace(.205, -.045, S + 1); a_, na, _, _ = H.olha(np.stack([np.full(S + 1, s_ * .3), 1.083 - .10 * np.clip((.03 - z_) / .07, 0, 1) ** 2 * .35, z_], 1)); a_ = a_ + na * .006
            T_ = nz(np.gradient(a_, axis=0)); na = nz(na - T_ * (na * T_).sum(1, keepdims=True)); sd = np.cross(T_, na); q = np.linspace(0, 2 * np.pi, AN + 1)[:-1] + np.pi / AN
            quad = np.stack([np.sign(np.cos(q)) * np.abs(np.cos(q)) ** .5 * .0085, np.sign(np.sin(q)) * np.abs(np.sin(q)) ** .5 * .0055], 1) 
            X[k] = a_[:, None] + sd[:, None] * quad[None, :, :1] + na[:, None] * quad[None, :, 1:]; nr[k] = nz(sd[:, None] * quad[None, :, :1] / .0085 + na[:, None] * quad[None, :, 1:] / .0055)
            flex = flex.copy(); flex[k] = 0; cor[k] = (.35, 1, 0, 0)
    idx = np.arange(K * (S + 1) * AN).reshape(K, S + 1, AN); a = idx[:, :-1]; b = idx[:, 1:]; a2, b2 = np.roll(a, -1, 2), np.roll(b, -1, 2)
    T = np.concatenate([np.stack([a, a2, b], -1).reshape(-1, 3), np.stack([a2, b2, b], -1).reshape(-1, 3)])
    fn = np.cross(X.reshape(-1, 3)[T[:, 1]] - X.reshape(-1, 3)[T[:, 0]], X.reshape(-1, 3)[T[:, 2]] - X.reshape(-1, 3)[T[:, 0]])
    # o Godot quer a face no sentido horário; confere mecha por mecha
    dono = T[:, 0] // ((S + 1) * AN); voto = np.bincount(dono, (fn * nr.reshape(-1, 3)[T[:, 0]]).sum(1), K); vira = voto[dono] > 0; T[vira] = T[vira][:, ::-1]
    tan = np.concatenate([np.broadcast_to(Sd[:, :, None], X.shape), np.ones(X.shape[:3] + (1,))], -1)
    for k, a_, ty in (("v", X, "f4"), ("n", nr, "f4"), ("t", tan, "f4"), ("u", uv, "f4"), ("r", np.stack([flex, fase], -1), "f4"), ("c", cor, "f4"), ("i", T, "i4")):
        np.ascontiguousarray(a_).astype(ty).tofile(f"{D}/{nome}_cab_{k}.bin")
    print(nome, K, "mechas", len(T), "triângulos", "y", X[..., 1].min().round(2), X[..., 1].max().round(2))


for nome in sys.argv[2:]: fazer(nome)

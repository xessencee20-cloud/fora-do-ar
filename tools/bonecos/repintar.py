#!/usr/bin/env python3
"""Passo 2: repinta os bonecos. A pintura original é uma foto de frente e outra de costas; aqui as laterais
ganham cabelo e pele de verdade, e cada boneco recebe relevo, aspereza, metal, sombra de contato e máscara de pele.
Uso: python3 repintar.py pasta nome...   (pasta = saída de tirar.gd + os .jpg originais)"""
import sys, json
import numpy as np, cv2, numba as nb, trimesh
import scipy.ndimage as nd
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

D = sys.argv[1]; N = 2048; FW, FH = 960, 1626
FACES = {  # olhos, desvio, boca, desvio (de FaceFx.gd do Show do Buiu), em fração do atlas antigo de 3360 x 1626
 "buiu": [(.07545,.28413,.13393,.11439),(.78467,-.27798),(.11071,.39207,.0625,.08303),(.7494,-.20756)],
 "windust": [(.08125,.26568,.12589,.11439),(.77887,-.25953),(.11071,.38469,.0625,.08303),(.7494,-.20018)],
 "essency": [(.08214,.23616,.12143,.11439),(.77798,-.23001),(.11161,.33764,.0625,.08303),(.74851,-.15314)],
 "juju": [(.07991,.24723,.13095,.11439),(.78021,-.24108),(.10982,.35055,.0625,.08303),(.7503,-.16605)],
 "nynxy": [(.07991,.19004,.1256,.11439),(.78021,-.18389),(.11161,.29244,.0625,.08303),(.74851,-.10793)],
 "remix": [(.07857,.23616,.12857,.11439),(.78155,-.23001),(.11161,.33764,.0625,.08303),(.74851,-.15314)],
 "fainho": [(.08259,.32749,.12083,.11439),(.77753,-.32134),(.11205,.42251,.0625,.08303),(.74807,-.23801)]}
sm = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1))
rng = np.random.default_rng(5)
AM = np.array([(30, 26, 26), (58, 52, 50), (150, 60, 225), (150, 146, 144), (20, 18, 18), (60, 190, 255)], float)  # cores da cadeira no atlas antigo
AMN = [((26, 23, 22), .58, 0), ((46, 40, 38), .42, .2), ((150, 40, 222), .26, .35), ((176, 170, 166), .28, 1), ((15, 14, 14), .88, 0), ((40, 170, 255), .4, 0)]  # cor, aspereza, metal novos


def amostra(im, x, y):
    return cv2.remap(im, x.astype(np.float32).reshape(-1, 1), y.astype(np.float32).reshape(-1, 1), cv2.INTER_LINEAR, borderMode=cv2.BORDER_REPLICATE).reshape(len(x), -1)


def remap(im, x, y):  # cv2.remap só aceita 32767 linhas por vez
    return np.concatenate([amostra(im, x[i:i + 30000], y[i:i + 30000]) for i in range(0, len(x), 30000)]) if len(x) else np.zeros((0, 3), np.float32)


def pele(c):  # c: BGR float 0..255, (n,3)
    l = cv2.cvtColor(np.clip(c, 0, 255).astype(np.uint8).reshape(-1, 1, 3), cv2.COLOR_BGR2LAB).reshape(-1, 3).astype(float)
    return sm(100, 122, l[:, 0]) * sm(129, 133, l[:, 1]) * sm(131, 136, l[:, 2]) * (1 - sm(163, 170, l[:, 1]))


@nb.njit(cache=True)
def pintar_tri(uv, tri, tid, bar):
    for t in range(len(tri)):
        a, b, c = uv[tri[t, 0]], uv[tri[t, 1]], uv[tri[t, 2]]
        d = (b[0]-a[0])*(c[1]-a[1])-(c[0]-a[0])*(b[1]-a[1])
        if abs(d) < 1e-9: continue
        for y in range(max(0, int(min(a[1], b[1], c[1])-1)), min(tid.shape[0]-1, int(max(a[1], b[1], c[1])+1))+1):
            for x in range(max(0, int(min(a[0], b[0], c[0])-1)), min(tid.shape[1]-1, int(max(a[0], b[0], c[0])+1))+1):
                px, py = x+.5, y+.5
                v = ((px-a[0])*(c[1]-a[1])-(c[0]-a[0])*(py-a[1]))/d; w = ((b[0]-a[0])*(py-a[1])-(px-a[0])*(b[1]-a[1]))/d
                u = 1-v-w
                if min(u, v, w) > -.02:
                    tid[y, x] = t; bar[y, x, 0] = u; bar[y, x, 1] = v; bar[y, x, 2] = w


def costurar(src, ok, H, W, P=64, O=24):
    """textura nova a partir de pedaços reais do cabelo da frente, costurados pelo corte de menor diferença"""
    out = np.zeros((H, W, 3), np.float32); S = P - O
    i_ = nd.distance_transform_edt(~ok, return_distances=False, return_indices=True); pad = src.astype(np.float32)[i_[0], i_[1]]; cheio = cv2.boxFilter(ok.astype(np.float32), -1, (P, P), anchor=(0, 0), borderType=cv2.BORDER_CONSTANT) > .93
    cheio[len(src) - P + 1:] = False; cheio[:, src.shape[1] - P + 1:] = False; Y, X = np.nonzero(cheio)
    for j, y in enumerate(range(0, H - O, S)):
        alvo = y / H * src.shape[0]
        for i, x in enumerate(range(0, W - O, S)):
            p = np.abs(Y - alvo); q = np.argsort(p)[:6000]; q = rng.choice(q, min(300, len(q)), replace=False); best, bd = None, 1e18
            h, w = min(P, H - y), min(P, W - x); ref = out[y:y + h, x:x + w]
            for k in q:
                c = pad[Y[k]:Y[k] + h, X[k]:X[k] + w]; e = 0
                if i: e += ((c[:, :O] - ref[:, :O]) ** 2).mean()
                if j: e += ((c[:O] - ref[:O]) ** 2).mean()
                if e < bd: best, bd = c, e
                if not i and not j: break
            m = np.ones((h, w), np.float32)
            for eixo, usa in ((1, i), (0, j)):
                if not usa: continue
                e = ((best - ref) ** 2).sum(-1); e = e[:, :O] if eixo else e[:O].T
                a = e.copy()
                for r in range(1, len(a)):
                    L = np.r_[1e9, a[r-1, :-1]]; R = np.r_[a[r-1, 1:], 1e9]; a[r] += np.minimum(np.minimum(L, R), a[r-1])
                c = int(a[-1].argmin()); mm = np.ones((len(a), O), np.float32)
                for r in range(len(a) - 1, -1, -1):
                    lo, hi = max(0, c - 1), min(O, c + 2); c = lo + int(a[r, lo:hi].argmin()); mm[r, :c] = 0
                if eixo: m[:, :O] *= mm
                else: m[:O] *= mm.T
            m = cv2.GaussianBlur(m, (0, 0), 1.6)[..., None]
            if not i and not j: m[:] = 1
            out[y:y + h, x:x + w] = ref * (1 - m) + best * m
    return out


def desdobrar(V, w_, T, resto, larg, alt, parte):
    """cada região olha para um de 6 lados e é projetada nele; depois as peças são encaixadas"""
    TR = T[resto]; E = w_[TR]; nv = w_.max() + 1; fn = np.cross(V[TR[:, 1]] - V[TR[:, 0]], V[TR[:, 2]] - V[TR[:, 0]])
    Tt = w_[T]; fa = np.cross(V[T[:, 1]] - V[T[:, 0]], V[T[:, 2]] - V[T[:, 0]]); vn = np.zeros((nv, 3))
    for k in range(3): np.add.at(vn, Tt[:, k], fa)
    g = coo_matrix((np.ones(len(Tt) * 6), (np.r_[Tt[:, 0], Tt[:, 1], Tt[:, 2], Tt[:, 1], Tt[:, 2], Tt[:, 0]], np.r_[Tt[:, 1], Tt[:, 2], Tt[:, 0], Tt[:, 0], Tt[:, 1], Tt[:, 2]])), shape=(nv, nv)).tocsr()
    for _ in range(4): vn = vn / (np.linalg.norm(vn, axis=1, keepdims=True) + 1e-15); vn = vn + g @ vn * .5
    vn /= np.linalg.norm(vn, axis=1, keepdims=True) + 1e-15; f = vn[E].mean(1) * (1 if (fa * vn[Tt[:, 0]]).sum() > 0 else -1)
    ar = np.sort(np.stack([E, np.roll(E, -1, 1)], -1), -1).reshape(-1, 2); dono = np.repeat(np.arange(len(E)), 3); o = np.lexsort((ar[:, 1], ar[:, 0])); m = (ar[o][1:] == ar[o][:-1]).all(1)
    a, b = dono[o][1:][m], dono[o][:-1][m]; viz = coo_matrix((np.ones(len(a) * 2), (np.r_[a, b], np.r_[b, a])), shape=(len(E),) * 2).tocsr()
    nota = np.concatenate([f, -f], 1) * [1, .85, 1, 1, .85, 1]
    for _ in range(12): nota = nota * .5 + (viz @ nota) / np.maximum(np.asarray(viz.sum(1)), 1) * .5
    lab = nota.argmax(1)
    for _ in range(25):  # junta ilhas pequenas ao vizinho
        q = (lab[a] == lab[b]) & (parte[a] == parte[b]); _, c = connected_components(coo_matrix((np.ones(q.sum()), (a[q], b[q])), shape=(len(E),) * 2), False); tam = np.bincount(c); peq = tam[c] < 250
        if not peq.any(): break
        voto = np.zeros((len(E), 6)); mp = parte[a] == parte[b]; np.add.at(voto, (a, lab[b]), ~peq[b] * mp * 1.); np.add.at(voto, (b, lab[a]), ~peq[a] * mp * 1.); pode = peq & (voto.sum(1) > 0)
        if not pode.any(): break
        lab[pode] = voto[pode].argmax(1)
    q = (lab[a] == lab[b]) & (parte[a] == parte[b]); nc, c = connected_components(coo_matrix((np.ones(q.sum()), (a[q], b[q])), shape=(len(E),) * 2), False)
    P = V[TR]; uv = np.zeros((len(E), 3, 2)); k = lab % 3; sg = np.where(lab < 3, 1, -1)[:, None]
    for e, (h, w) in {0: (2, 1), 1: (0, 2), 2: (0, 1)}.items():
        r = k == e; uv[r, :, 0] = P[r][:, :, h] * sg[r] * (-1 if e == 0 else 1); uv[r, :, 1] = -P[r][:, :, w] if e != 1 else P[r][:, :, 2] * sg[r]
    cx = np.array([[uv[c == i].reshape(-1, 2).min(0), uv[c == i].reshape(-1, 2).max(0)] for i in range(nc)]); tam = cx[:, 1] - cx[:, 0]
    dens = 1400.
    while True:  # prateleiras, das mais altas para as mais baixas
        wh = np.ceil(tam * dens) + 8; pos = np.zeros((nc, 2)); ceu = np.zeros(int(larg)); cabe = True
        for i in np.argsort(-wh[:, 1]):
            w, h = wh[i].astype(int)
            if w > larg: cabe = False; break
            jan = np.lib.stride_tricks.sliding_window_view(ceu, w).max(1); x = int(jan.argmin()); pos[i] = (x, jan[x]); ceu[x:x + w] = jan[x] + h
            if ceu.max() > alt: cabe = False; break
        if cabe: break
        dens *= .97
    return (uv - cx[c][:, None, 0]) * dens + pos[c][:, None] + 4, dens


def fazer(n):
    L = lambda k, t, c: np.fromfile(f"{D}/{n}_{k}.bin", t).reshape(-1, c)
    V, NO, U, B, WW, T = L("v", "f4", 3), L("n", "f4", 3), L("u", "f4", 2), L("b", "i4", 4), L("w", "f4", 4), L("i", "i4", 3)
    velho = cv2.imread(f"{D}/{n}.jpg").astype(np.float32); HO, WO = velho.shape[:2]
    px = U * [WO, HO]; tile = np.minimum(px[:, 0] // 960, 3).astype(int); tt = tile[T[:, 0]]
    f0 = (tile == 0) & (NO[:, 2] > .92) & (np.abs(V[:, 0]) < .4)
    if n == "essency": f0 &= V[:, 1] > .95
    ax, ay = np.polyfit(V[f0, 0], px[f0, 0], 1), np.polyfit(V[f0, 1], px[f0, 1], 1)
    # cabeça ou corpo, por pedaço solto da malha
    _, w_ = np.unique(np.round(V, 4), axis=0, return_inverse=True); w_ = w_.ravel()
    E = w_[T]; _, comp = connected_components(coo_matrix((np.ones(len(T) * 2), (np.r_[E[:, 0], E[:, 1]], np.r_[E[:, 1], E[:, 2]])), shape=(w_.max() + 1,) * 2), False)
    ct = comp[E[:, 0]]; cab = np.isin(ct, [c for c in np.unique(ct[tt == 2]) if (V[T[ct == c]][:, :, 1].mean() > .8)])
    osso = B[np.arange(len(V)), WW.argmax(1)][T[:, 0]]; cab &= np.isin(osso, (4, 5)) | (tt >= 2)
    # braço, mão, tronco e cada perna em peças separadas, para nenhuma ficar por cima da outra
    parte = np.select([cab, np.isin(osso, (7, 8)), osso == 9, np.isin(osso, (11, 12)), osso == 13, np.isin(osso, (14, 15, 16)), np.isin(osso, (17, 18, 19))], [1, 2, 3, 4, 5, 6, 7], 0)
    longo = n in ("juju", "nynxy"); amostras = (tt == 3) & (not longo)
    frente = (tt == 0) & (NO[T].mean(1)[:, 2] > .5) & ~amostras
    resto = ~frente & ~amostras
    # ---- novo atlas: frente no lugar de sempre, resto desdobrado sem esticar
    nu = np.zeros((len(T), 3, 2)); nu[frente] = px[T[frente]]
    sw = 3360 * .0 + 2880
    cel = np.array([[700 + 40 * i, 1700] for i in range(6)])
    if amostras.any():
        q = px[T[amostras]].mean(1); nu[amostras] = (cel[((remap(velho, q[:, 0], q[:, 1])[:, None] - AM) ** 2).sum(-1).argmin(1)] + 20)[:, None]
    nu[resto], dens = desdobrar(V, w_, T, resto, N - FW - 10, N - 8, parte[resto])
    nu[resto] += [FW + 6, 4]
    # vértices novos (separa onde a costura mudou)
    chave = np.concatenate([T.reshape(-1, 1), np.round(nu.reshape(-1, 2) * 8)], 1).astype(np.int64)
    _, prim, NT = np.unique(chave, axis=0, return_index=True, return_inverse=True); NT = NT.reshape(-1, 3); ov = T.reshape(-1)[prim]; UV = nu.reshape(-1, 2)[prim]
    tid = np.full((N, N), -1, np.int32); bar = np.zeros((N, N, 3), np.float32); pintar_tri(UV, NT, tid, bar)
    yy, xx = np.nonzero(tid >= 0); t = tid[yy, xx]; b = bar[yy, xx].astype(np.float64); TT = ov[NT[t]]
    p = (V[TT] * b[..., None]).sum(1); nn = (NO[TT] * b[..., None]).sum(1); nn /= np.linalg.norm(nn, axis=1, keepdims=True) + 1e-9; opx = (px[TT] * b[..., None]).sum(1)
    cor = remap(velho, opx[:, 0] - .5, opx[:, 1] - .5); eh_cab, eh_am = cab[t], amostras[t]; tl = tt[t]
    fx0, fy = np.polyval(ax, p[:, 0]), np.polyval(ay, p[:, 1])
    # ---- cabeça: ângulo em volta do eixo, 0 = nariz, pi = nuca
    hv = np.unique(T[cab]); ys = np.arange(.6, 1.56, .01); hw, zc, hz = [np.zeros(len(ys)) for _ in range(3)]
    for i, y in enumerate(ys):
        q = V[hv][np.abs(V[hv, 1] - y) < .012]
        if len(q) > 8: hw[i] = np.percentile(np.abs(q[:, 0]), 98); zc[i] = (q[:, 2].min() + q[:, 2].max()) / 2; hz[i] = (q[:, 2].max() - q[:, 2].min()) / 2
    bom = hw > .02; I = lambda a, y: np.interp(y, ys[bom], nd.gaussian_filter1d(a[bom], 3))
    phi = np.arctan2(np.abs(p[:, 0]) / np.maximum(I(hw, p[:, 1]), .03), (p[:, 2] - I(zc, p[:, 1])) / np.maximum(I(hz, p[:, 1]), .03)); lado = np.sign(p[:, 0]); R = (I(hw, p[:, 1]) + I(hz, p[:, 1])) / 2
    ruido = lambda s, e: remap(cv2.GaussianBlur(rng.normal(0, 1, (512, 512)).astype(np.float32), (0, 0), s, borderType=cv2.BORDER_REFLECT) * s * 3.5, (p[:, 2] * e * 700 + 256) % 510, (p[:, 1] * e * 700) % 510)[:, 0]
    cabelo = np.zeros(len(p))
    if longo:
        fr_ = velho[:, :FW]; lab = cv2.cvtColor(fr_.astype(np.uint8), cv2.COLOR_BGR2LAB).astype(int); hsv = cv2.cvtColor(fr_.astype(np.uint8), cv2.COLOR_BGR2HSV).astype(int)
        H_ = ((hsv[..., 1] > 128) & ((hsv[..., 0] < 16) | (hsv[..., 0] > 174)) & (hsv[..., 2] > 60)) if n == "nynxy" else ((lab[..., 0] < 92) & (lab[..., 2] > 122) & (lab[..., 2] < 142) & (lab[..., 0] > 18))
        X_, Y_ = np.meshgrid(np.arange(FW), np.arange(HO)); xm, ym = (X_ - ax[1]) / ax[0], (Y_ - ay[1]) / ay[0]
        larg = np.interp(ym, ys[bom], hw[bom]); H_ &= (np.abs(xm) < larg * .97) & (ym > .84) & (ym < 1.49); H_ = nd.binary_opening(nd.binary_closing(H_, iterations=2), iterations=3)
        y0, y1 = np.nonzero(H_.any(1))[0][[0, -1]]; fol = costurar(fr_[y0:y1], H_[y0:y1], 900, 1500)
        med = np.median(fr_[H_], 0); env = cv2.GaussianBlur(fol, (0, 0), 60); fol = np.clip(fol * (.45 + .55 * np.clip(med * 1.05 / np.maximum(env, 8), .5, 1.8)), 0, 255)
        s = lado * (np.pi - phi) * R * 900 + 750; v_ = (1.5 - p[:, 1]) / (1.5 - .70) * 890
        folha = remap(fol.astype(np.float32), s % 1499, np.clip(v_, 0, 898))
        ehc = np.where(tl == 0, 1 - sm(.15, .5, pele(cor)), 1.) * eh_cab; w = ehc * np.where(tl == 0, sm(np.radians(50), np.radians(68), phi), 1.)
        cor = cor * (1 - w[:, None]) + folha * w[:, None] * (1.0 - .22 * sm(.95, .72, p[:, 1]) * sm(2.0, 2.8, phi))[:, None]; cabelo = ehc
    elif n != "fainho":
        pf, pb = np.radians(50), np.radians(128); X = lambda a, s_: np.polyval(ax, s_ * I(hw, p[:, 1]) * np.sin(a))
        # fios: continua a foto de costas em volta da cabeça em vez de esticar a borda
        arco = np.clip(pb - phi, 0, None) * R; xb = lado * (I(hw, p[:, 1]) * np.sin(np.minimum(np.pi - phi, np.pi - pb)) - arco)
        ccab = remap(velho, np.polyval(ax, xb) + 1920, np.maximum(fy, np.polyval(ay, 1.44)))
        # pele, armação dos óculos e barba: cor da linha na borda do rosto
        vz = cv2.GaussianBlur(velho, (0, 0), 2.2) if n in ('windust', 'essency') else cv2.GaussianBlur(np.where(nd.binary_dilation(pele(velho.reshape(-1, 3)).reshape(HO, WO) < .8, iterations=5)[..., None], np.median(cor[(pele(cor) > .8) & eh_cab & frente[t]], 0), velho).astype(np.float32), (0, 0), 3, sigmaY=26)
        cpel = sum(remap(vz, X(pf * k, lado), fy) for k in (.90, .95, 1.)) / 3
        # até que altura a borda da frente ainda é cabelo, em cada lado
        topo = {}
        for s_ in (-1, 1):
            yl = np.arange(1.46, .9, -.004); c = remap(velho, np.polyval(ax, s_ * np.interp(yl, ys[bom], hw[bom]) * np.sin(pf)), np.polyval(ay, yl)); k = pele(c) > .45
            r = np.convolve(k, np.ones(6), "valid"); topo[s_] = yl[np.argmax(r >= 5)] if (r >= 5).any() else .95
        yt = np.where(lado > 0, topo[1], topo[-1]); yo = {"buiu": 1.05, "windust": 1.05, "remix": 1.10, "essency": 1.07}[n]
        # contorno do cabelo: desce da têmpora até a orelha e passa por trás dela
        ph = np.interp(0, [0], [0]) + np.radians(52) + (np.radians(84) - np.radians(52)) * sm(0, 1, (yt - p[:, 1]) / np.maximum(yt - yo - .03, .03)) + np.radians(24) * sm(yo + .03, yo - .06, p[:, 1])
        fio = ruido(1.1, 1.3) * .5 + ruido(4, 1.) * .5; mc = sm(-.13, .16, phi - ph + fio * .05); mc = np.maximum(mc, sm(-.012, .02, p[:, 1] - yt + fio * .006))
        # orelha é pele: o que salta para fora da linha da cabeça
        gy, gp = np.meshgrid(np.arange(.8, 1.3, .01), np.radians(np.arange(50, 131, 3)), indexing="ij"); q = V[hv]; qp = np.arctan2(np.abs(q[:, 0]) / np.maximum(I(hw, q[:, 1]), .03), (q[:, 2] - I(zc, q[:, 1])) / np.maximum(I(hz, q[:, 1]), .03)); qr = np.hypot(q[:, 0], q[:, 2] - I(zc, q[:, 1]))
        acc = np.zeros(gy.shape); iy = np.round((q[:, 1] - .8) / .01).astype(int); ip = np.round((np.degrees(qp) - 50) / 3).astype(int); ok = (iy >= 0) & (iy < gy.shape[0]) & (ip >= 0) & (ip < gy.shape[1]); np.maximum.at(acc, (iy[ok], ip[ok]), qr[ok])
        sal = acc - nd.minimum_filter1d(nd.median_filter(acc, (9, 1)), 15, axis=1); sal = nd.gaussian_filter(nd.grey_opening(acc - nd.grey_opening(acc, (19, 11)), (2, 2)), .8)
        or_ = remap(sal.astype(np.float32), (np.degrees(phi) - 50) / 3, (p[:, 1] - .8) / .01)[:, 0] * (phi > np.radians(66)) * (phi < np.radians(122)) * (p[:, 1] < yo + .07) * (p[:, 1] > yo - .17)
        or_ = sm(.006, .016, or_)
        mp_ = np.median(cor[(pele(cor) > .8) & eh_cab & frente[t]], 0)
        nuca = pele(ccab); mc = mc * (1 - or_); cpel = cpel * (1 - or_[:, None]) + (mp_ * .97) * or_[:, None]
        # abaixo da orelha, a pele do rosto encontra a da nuca
        cl = ccab * mc[:, None] + cpel * (1 - mc[:, None]); falha = (1 - mc) * sm(-.55, -.1, phi - ph) * (1 - or_) * (p[:, 1] > yo - .05)
        escuro = np.median(ccab[(nuca < .2) & eh_cab], 0) if ((nuca < .2) & eh_cab).any() else np.array([30, 30, 35.])
        cl = cl * (1 - .30 * falha[:, None]) + escuro * .30 * falha[:, None]  # degradê de máquina perto do contorno
        w = sm(pf, pf + .20, phi) * sm(pb + .10, pb - .05, phi) * eh_cab; cor = cor * (1 - w[:, None]) + cl * w[:, None]
        cabelo = eh_cab * (1 - sm(.2, .6, pele(cor)))
    else: cabelo = eh_cab * (1 - sm(.2, .6, pele(cor)))
    # ---- calça vista de lado: tira os riscos da borda esticada e põe a trama do próprio tecido
    HF = velho / np.maximum(cv2.GaussianBlur(velho, (0, 0), 14), 6); LF = cv2.GaussianBlur(velho, (0, 0), 9)
    pt = parte[t]; pn = np.isin(pt, (6, 7)) & (p[:, 1] > .2) & ~eh_am; w = pn * sm(.62, .30, np.abs(nn[:, 2])) * (1 - sm(.3, .6, pele(cor)))
    if pn.any():
        cxp = np.where(pt == 6, np.median(p[pn & (pt == 6), 0]), np.median(p[pn & (pt == 7), 0]))
        novo = remap(LF, opx[:, 0], opx[:, 1]) * np.clip(remap(HF.astype(np.float32), np.polyval(ax, cxp + np.clip(p[:, 2], -.07, .07)), fy), .6, 1.5)
        cor = cor * (1 - w[:, None]) + novo * w[:, None]
    # ---- materiais
    F = FACES[n]; ex, ey, ew, eh = np.array(F[0]) * [WO, HO, WO, HO]
    pl = pele(cor) * ~eh_am; olho = np.zeros(len(p)); naf = frente[t] & eh_cab
    for cx in (.24, .76): olho = np.maximum(olho, naf * sm(1.05, .85, ((opx[:, 0] - ex - ew * cx) / (ew * .155)) ** 2 + ((opx[:, 1] - ey - eh * .5) / (eh * .36)) ** 2))
    pl *= 1 - olho; roupa = np.clip(1 - pl - olho - cabelo, 0, 1) * ~eh_am; sapato = roupa * sm(.13, .09, p[:, 1]) * (n != "essency"); roupa = roupa - sapato
    asp = pl * .50 + olho * .07 + cabelo * .58 + roupa * .88 + sapato * .52; met = np.zeros(len(p))
    # sombra de contato, por raios
    g = trimesh.Trimesh(V, T, process=False); rm = trimesh.ray.ray_pyembree.RayMeshIntersector(g); uq = np.unique(T); ao = np.ones(len(V)); K = 40
    d = rng.normal(size=(K, 3)); d /= np.linalg.norm(d, axis=1, keepdims=True); oc = np.zeros(len(uq)); tot = np.zeros(len(uq))
    for k in range(K):
        dd = d[k] * np.sign(NO[uq] @ d[k])[:, None]; co_ = (NO[uq] * dd).sum(1); tr = rm.intersects_location(V[uq] + NO[uq] * .004, dd, multiple_hits=False); dist = np.full(len(uq), 9.); dist[tr[1]] = np.linalg.norm(tr[0] - V[uq][tr[1]], axis=1)
        oc += co_ * (1 - sm(.0, .30, dist)); tot += co_
    ao[uq] = 1 - oc / tot; aop = (ao[TT] * b).sum(1)
    # ---- grava nas imagens e estende as bordas
    def img(v_, c=1):
        o = np.zeros((N, N, c), np.float32); o[yy, xx] = v_.reshape(-1, c); return o
    ok = tid >= 0; i2 = nd.distance_transform_edt(~ok, return_distances=False, return_indices=True); enche = lambda o: o[i2[0], i2[1]]
    C = enche(img(cor, 3)); M = {k: enche(img(v_))[..., 0] for k, v_ in dict(pl=pl, ol=olho, ca=cabelo, ro=roupa, sa=sapato, asp=asp, met=met, ao=aop).items()}
    lum = cv2.cvtColor(np.clip(C, 0, 255).astype(np.uint8), cv2.COLOR_BGR2GRAY).astype(np.float32) / 255; G = lambda s: cv2.GaussianBlur(lum, (0, 0), s)
    fino, medio = G(.8) - G(5), G(2.0) - G(14)
    tec = enche(img(np.sin(p[:, 0] * 900 + p[:, 2] * 900) * np.sin(p[:, 1] * 900)))[..., 0]
    alt = M["ca"] * (fino * 9 + medio * 7) * (.55 if longo else 1.) + M["ro"] * (fino * 6 + medio * 6 + tec * .16) + M["sa"] * (fino * 4 + medio * 3) + M["pl"] * fino * .7
    gx, gy = cv2.Sobel(alt, cv2.CV_32F, 1, 0, ksize=3) / 8, cv2.Sobel(alt, cv2.CV_32F, 0, 1, ksize=3) / 8
    borda = np.zeros((N, N), bool); q_ = tid >= 0; borda[:, 1:] |= q_[:, 1:] != q_[:, :-1]; borda[1:] |= q_[1:] != q_[:-1]
    k_ = np.clip((nd.distance_transform_edt(~borda) - 1.5) / 5, 0, 1); gx, gy = gx * k_, gy * k_  # sem risco na emenda
    n_ = np.stack([-gx, gy * 1., np.ones_like(gx) * .5], -1); n_ /= np.linalg.norm(n_, axis=-1, keepdims=True)
    asp2 = np.clip(M["asp"] - M["ca"] * medio * 1.2, .04, 1)
    # recortes da piscada e da boca
    r = {}
    for k, o_, (qx, qy) in ((0, 1, (10, 1640)), (2, 3, (490, 1640))):
        rx, ry, rw, rh = np.array(F[k]) * [WO, HO, WO, HO]; dx, dy = np.array(F[o_]) * [WO, HO]; w2, h2 = int(rw), int(rh)
        yy2, xx2 = np.mgrid[0:h2, 0:w2]; C[qy:qy + h2, qx:qx + w2] = remap(velho, (xx2 + rx + dx).ravel(), (yy2 + ry + dy).ravel()).reshape(h2, w2, 3)
        r[k] = [rx / N, ry / N, rw / N, rh / N, (qx - rx) / N, (qy - ry) / N]
    if amostras.any():
        for i, (qx, qy) in enumerate(cel):
            z = np.s_[qy:qy + 40, qx:qx + 40]; C[z], asp2[z], M["met"][z] = AMN[i]; M["ao"][z] = 1; M["pl"][z] = 0; n_[z] = (0, 0, 1)
    cv2.imwrite(f"{D}/{n}_cor.png", np.clip(C, 0, 255).astype(np.uint8))
    cv2.imwrite(f"{D}/{n}_relevo.png", ((n_[..., ::-1] * .5 + .5) * 255).round().astype(np.uint8))
    azul = .5 + .5 * M["met"] - .5 * M["pl"]  # 0 pele, 0,5 comum, 1 metal
    cv2.imwrite(f"{D}/{n}_orm.png", (np.dstack([azul, asp2, M["ao"]]) * 255).clip(0, 255).astype(np.uint8))
    # rodas: cilindros soltos da cadeira, com o centro guardado para girar no shader
    roda = np.zeros((len(ov), 2), np.float32)
    if n == "essency":
        for c in np.unique(ct[amostras]):
            q = np.unique(T[(ct == c)]); e = np.ptp(V[q], axis=0); m = (V[q].max(0) + V[q].min(0)) / 2
            if abs(e[1] - e[2]) < .012 and e[1] > .05 and e[0] < .12 and m[1] < .2: roda[np.isin(ov, q)] = [m[1], m[2] + 2]
        print("  vértices de roda", int((roda[:, 1] > 0).sum()))
    for k, a_ in dict(v=V[ov], n=NO[ov], u=UV / N, b=B[ov], w=WW[ov], i=NT, r=roda).items(): a_.astype("i4" if k in "bi" else "f4").tofile(f"{D}/{n}_novo_{k}.bin")
    json.dump(dict(olhos=r[0], boca=r[2]), open(f"{D}/{n}_rosto.json", "w"))
    print(n, "verts", len(ov), "densidade", round(dens))


for nome in sys.argv[2:]: fazer(nome)

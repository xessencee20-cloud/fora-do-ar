#!/usr/bin/env python3
"""Passo 7: abertura de cada olho, boca e tom da pálpebra, guardados em <nome>_rosto.json (frações do atlas de 2048).
As elipses foram marcadas à mão sobre a pintura; a folha de conferência sai em /tmp/olhos.jpg."""
import cv2, json, numpy as np, os
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../assets/bonecos"); N = 2048
# pixels a partir de (200, topo do recorte "olhos" - 90): olho de tela esquerdo e direito (x, y, rx, ry); boca (x, y, meia largura)
M = {"buiu": [(149, 182, 62, 57), (411, 182, 62, 57), (280, 314, 86)], "windust": [(143, 189, 62, 56), (412, 189, 62, 56), (283, 340, 80)],
     "essency": [(157, 180, 56, 46), (405, 180, 57, 46), (279, 314, 80)], "juju": [(161, 177, 59, 54), (400, 177, 59, 54), (281, 312, 62)],
     "nynxy": [(174, 181, 55, 52), (384, 181, 55, 52), (280, 312, 66)], "remix": [(156, 185, 55, 46), (404, 185, 55, 46), (283, 314, 80)],
     "fainho": [(171, 181, 53, 48), (388, 181, 53, 48), (279, 300, 58)]}
T = []
for n, m in M.items():
    im = cv2.imread(f"{A}/{n}_cor.webp"); d = json.load(open(f"{A}/{n}_rosto.json")); y0 = int(d["olhos"][1] * N) - 90; v = im.copy()
    for k in ("cilio",): d.pop(k, None)
    for i, k in enumerate(("olho_e", "olho_d")):
        x, y, rx, ry = m[i]; x += 200; y += y0; d[k] = [x / N, y / N, rx / N, ry / N]; cv2.ellipse(v, (x, y), (rx, ry), 0, 0, 360, (0, 255, 0), 2)
        # tom da pálpebra: pele entre o olho e a sobrancelha, e embaixo do olho
        cima = im[y - int(ry * 1.42):y - int(ry * 1.22), x - rx // 3:x + rx // 3].reshape(-1, 3); baixo = im[y + int(ry * 1.25):y + int(ry * 1.5), x - rx // 2:x + rx // 2].reshape(-1, 3)
        cima = cima[cima.mean(1) > 105] if (cima.mean(1) > 105).sum() > 20 else baixo; baixo = baixo[baixo.mean(1) > 105] if (baixo.mean(1) > 105).sum() > 20 else cima
        d["palpebra_" + k[-1]] = ["%02x%02x%02x" % tuple(int(q) for q in np.median(c, 0)[::-1]) for c in (cima, baixo)]
    bx, by, bw = m[2]; d["boca_c"] = [(bx + 200) / N, (by + y0) / N, bw / N]; cv2.circle(v, (bx + 200, by + y0), 5, (255, 255, 0), -1); cv2.line(v, (bx + 200 - bw, by + y0), (bx + 200 + bw, by + y0), (255, 255, 0), 1)
    json.dump(d, open(f"{A}/{n}_rosto.json", "w")); T.append(cv2.resize(v[y0:y0 + 440, 200:760], (420, 330))); print(n, d["palpebra_e"], d["palpebra_d"])
T.append(T[0] * 0); cv2.imwrite("/tmp/olhos.jpg", np.vstack([np.hstack(T[:4]), np.hstack(T[4:])]))

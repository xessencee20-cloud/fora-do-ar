#!/usr/bin/env python3
"""Modela as peças do estúdio no Blender (bpy) e exporta em assets/cenario/*.glb.
Medidas em metros. Cor de vértice: R = quina gasta, G = sombra de contato. UV em metros.
Os nomes dos materiais são os de scripts/mundo/Materiais.gd. Uso: python3 tools/cenario/modelos.py [peça...]"""
import os, sys, math, random
import bpy, bmesh
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."); SAIDA = os.path.join(RAIZ, "assets", "cenario"); os.makedirs(SAIDA, exist_ok=True)
FONTE = "/tmp/Montserrat-Peso.ttf"  # o Blender só lê o peso padrão da fonte variável; aqui sai uma cópia no peso 800
if not os.path.exists(FONTE):
    from fontTools.ttLib import TTFont
    from fontTools.varLib.instancer import instantiateVariableFont
    instantiateVariableFont(TTFont(os.path.join(RAIZ, "assets", "fonts", "Montserrat.ttf")), {"wght": 800}).save(FONTE)
PEC = []  # objetos da peça atual
pi = math.pi


def mat(n):
    return bpy.data.materials.get(n) or bpy.data.materials.new(n)


def pronto(ob, m, ch=.006, seg=2, ang=35, liso=True):
    """chanfra as quinas, marca o chanfro para o desgaste e guarda"""
    bpy.context.view_layer.objects.active = ob; ob.select_set(True)
    ob.data.materials.clear(); ob.data.materials.append(mat(m)); ob.data.materials.append(mat("_quina"))
    if ch > 0:
        b = ob.modifiers.new("b", "BEVEL"); b.width = ch; b.segments = seg; b.limit_method = "ANGLE"; b.angle_limit = math.radians(ang); b.material = 1; b.harden_normals = False; b.use_clamp_overlap = True
    if liso:
        for p in ob.data.polygons: p.use_smooth = True
    dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg)); ob.modifiers.clear(); ob.data = me
    me.transform(ob.matrix_world); ob.matrix_world = Matrix(); q = me.color_attributes.new("Color", "BYTE_COLOR", "CORNER")
    for p in me.polygons:
        e = 1. if p.material_index == 1 else 0.
        for l in p.loop_indices: q.data[l].color = (e, 1, 1, 1)
        p.material_index = 0
    me.materials.clear(); me.materials.append(mat(m)); ob.select_set(False); PEC.append(ob); return ob


def novo(me, pos=(0, 0, 0), rot=(0, 0, 0), esc=(1, 1, 1)):
    ob = bpy.data.objects.new("p", me); bpy.context.collection.objects.link(ob); ob.location = pos; ob.rotation_euler = rot; ob.scale = esc; bpy.context.view_layer.update(); return ob


def caixa(m, t, pos=(0, 0, 0), rot=(0, 0, 0), ch=.006, **k):
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1); bmesh.ops.scale(bm, vec=t, verts=bm.verts); me = bpy.data.meshes.new("c"); bm.to_mesh(me); bm.free(); return pronto(novo(me, pos, rot), m, ch, **k)


def cil(m, r, h, pos=(0, 0, 0), rot=(0, 0, 0), n=24, ch=.005, r2=None, **k):
    bm = bmesh.new(); bmesh.ops.create_cone(bm, cap_ends=True, segments=n, radius1=r, radius2=r if r2 is None else r2, depth=h); me = bpy.data.meshes.new("c"); bm.to_mesh(me); bm.free(); return pronto(novo(me, pos, rot), m, ch, **k)


def torno(m, perfil, pos=(0, 0, 0), rot=(0, 0, 0), n=32, ch=0, **k):
    """perfil: lista de (raio, altura), de baixo para cima"""
    v, f = [], []
    for (r, z) in perfil:
        for i in range(n): a = 2 * pi * i / n; v.append((r * math.cos(a), r * math.sin(a), z))
    for j in range(len(perfil) - 1):
        for i in range(n): a, b = j * n + i, j * n + (i + 1) % n; f.append((a, b, b + n, a + n))
    if perfil[0][0] > 1e-4: f.append(tuple(range(n))[::-1])
    if perfil[-1][0] > 1e-4: f.append(tuple(range(len(v) - n, len(v))))
    me = bpy.data.meshes.new("t"); me.from_pydata(v, [], f); me.validate(); return pronto(novo(me, pos, rot), m, ch, **k)


def tubo(m, pts, r=.02, n=10, suave=True, ciclo=False):
    cu = bpy.data.curves.new("c", "CURVE"); cu.dimensions = "3D"; cu.bevel_depth = r; cu.bevel_resolution = max(1, n // 4); cu.resolution_u = 6; cu.use_fill_caps = True
    s = cu.splines.new("NURBS" if suave else "POLY"); s.points.add(len(pts) - 1); s.use_endpoint_u = True; s.order_u = 3; s.use_cyclic_u = ciclo
    for p, q in zip(s.points, pts): p.co = (*q, 1)
    ob = novo(cu); me = bpy.data.meshes.new_from_object(ob); bpy.data.objects.remove(ob); return pronto(novo(me), m, 0)


def chapa(m, contorno, esp, furos=(), pos=(0, 0, 0), rot=(0, 0, 0), ch=.004):
    """placa recortada no plano xz, com furos"""
    cu = bpy.data.curves.new("c", "CURVE"); cu.dimensions = "2D"; cu.fill_mode = "BOTH"; cu.extrude = esp / 2
    for c in [contorno, *furos]:
        s = cu.splines.new("POLY"); s.points.add(len(c) - 1); s.use_cyclic_u = True
        for p, q in zip(s.points, c): p.co = (q[0], q[1], 0, 1)
    ob = novo(cu, pos, (pi / 2 + rot[0], rot[1], rot[2])); dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(ob.evaluated_get(dg)); o2 = novo(me); o2.matrix_world = ob.matrix_world; bpy.data.objects.remove(ob); return pronto(o2, m, ch, seg=1)


def texto(m, s, alt, esp, pos=(0, 0, 0), rot=(0, 0, 0), ch=.004, contorno=0):
    cu = bpy.data.curves.new("t", "FONT"); cu.body = s; cu.font = bpy.data.fonts.load(FONTE, check_existing=True); cu.size = alt * 1.4; cu.align_x = "CENTER"; cu.align_y = "CENTER"; cu.extrude = esp / 2; cu.offset = contorno; cu.resolution_u = 4
    ob = novo(cu, pos, (pi / 2 + rot[0], rot[1], rot[2])); me = bpy.data.meshes.new_from_object(ob); o2 = novo(me); o2.matrix_world = ob.matrix_world; bpy.data.objects.remove(ob); return pronto(o2, m, ch, seg=1)


def ret(x0, z0, x1, z1): return [(x0, z0), (x1, z0), (x1, z1), (x0, z1)]
def circ(x, z, r, n=32): return [(x + r * math.cos(2 * pi * i / n), z + r * math.sin(2 * pi * i / n)) for i in range(n)]
def arred(x0, z0, x1, z1, r, n=6):
    o = []
    for cx, cz, a in ((x1 - r, z1 - r, 0), (x0 + r, z1 - r, 90), (x0 + r, z0 + r, 180), (x1 - r, z0 + r, 270)): o += [(cx + r * math.cos(math.radians(a + 90 * i / n)), cz + r * math.sin(math.radians(a + 90 * i / n))) for i in range(n + 1)]
    return o


def girar(obs, rot, pivo=(0, 0, 0), mover=(0, 0, 0)):
    from mathutils import Euler
    M = Matrix.Translation(Vector(pivo) + Vector(mover)) @ Euler(rot).to_matrix().to_4x4() @ Matrix.Translation(-Vector(pivo))
    for o in obs: o.data.transform(M)


def fechar(nome, chao=True, ao=True):
    """junta por material, calcula sombra de contato por raios, UV em metros e exporta"""
    global PEC
    bpy.ops.object.select_all(action="DESELECT")
    for o in PEC: o.select_set(True)
    bpy.context.view_layer.objects.active = PEC[0]; bpy.ops.object.join(); ob = bpy.context.view_layer.objects.active; ob.name = nome; me = ob.data; me.name = nome
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.triangulate(bm, faces=bm.faces); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    me.set_sharp_from_angle(angle=math.radians(32))
    try: w = ob.modifiers.new("w", "WEIGHTED_NORMAL"); w.keep_sharp = True; bpy.ops.object.modifier_apply(modifier="w")
    except Exception as e: print("sem normal ponderada", e)
    uv = me.uv_layers[0] if me.uv_layers else me.uv_layers.new(name="UVMap"); vs = me.vertices
    for p in me.polygons:
        n = p.normal; a = max(range(3), key=lambda i: abs(n[i]))
        for l in p.loop_indices:
            c = vs[me.loops[l].vertex_index].co; uv.data[l].uv = (c.y, c.z) if a == 0 else ((c.x, c.z) if a == 1 else (c.x, c.y))
    if ao:
        V = [v.co.copy() for v in vs]; F = [tuple(p.vertices) for p in me.polygons]
        if chao: k = len(V); V += [Vector((-20, -20, 0)), Vector((20, -20, 0)), Vector((20, 20, 0)), Vector((-20, 20, 0))]; F += [(k, k + 1, k + 2), (k, k + 2, k + 3)]
        t = BVHTree.FromPolygons(V, F); rnd = random.Random(3); D = []
        while len(D) < 26:
            d = Vector([rnd.gauss(0, 1) for _ in range(3)]).normalized(); D.append(d)
        cor = me.color_attributes["Color"]; R = .55; memo = {}
        for i, l in enumerate(me.loops):
            n = me.corner_normals[i].vector; key = (l.vertex_index, round(n.x, 1), round(n.y, 1), round(n.z, 1))
            if key not in memo:
                o = vs[l.vertex_index].co + n * .004; s = w_ = 0
                for d in D:
                    c = d.dot(n)
                    if c < 0: d = -d; c = -c
                    h = t.ray_cast(o, d, R)[3]; w_ += c; s += c * (1 if h is None else (h / R) ** .6)
                memo[key] = s / max(w_, 1e-6)
            c = cor.data[i].color; cor.data[i].color = (c[0], memo[key] ** 1.2, 1, 1)
    me.color_attributes.active_color_index = 0; me.color_attributes.render_color_index = 0
    for o in bpy.data.objects: o.select_set(o == ob)
    bpy.ops.export_scene.gltf(filepath=f"{SAIDA}/{nome}.glb", export_format="GLB", use_selection=True, export_yup=True, export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_materials="EXPORT", export_normals=True, export_tangents=False, export_animations=False)
    print(f"{nome}: {len(me.polygons)} triângulos, {[round(x, 2) for x in ob.dimensions]}"); PEC = []; bpy.ops.wm.read_factory_settings(use_empty=True)


# ======================= peças =======================

def refletor():  # canhão de luz de estúdio, aponta para -y, pendurado em z=0
    a = len(PEC)
    torno("metal_preto", [(.0, -.20), (.115, -.20), (.125, -.17), (.125, -.02), (.135, 0), (.135, .15), (.15, .16), (.15, .19), (.128, .19), (.122, .13)], (0, 0, -.42), (pi / 2, 0, 0))
    for i in range(6): torno("metal_preto", [(.124, 0), (.139, .004), (.139, .010), (.124, .014)], (0, .03 + i * .028, -.42), (pi / 2, 0, 0))
    torno("vidro_luz", [(0, .035), (.05, .032), (.09, .02), (.121, 0), (.121, -.01)], (0, -.125, -.42), (pi / 2, 0, 0), n=32)
    for s, r in ((1, 0), (-1, 0)):  # abas
        caixa("metal_preto", (.30, .006, .17), (0, -.255, -.42 + s * .215), (s * -.55, 0, 0), .002); caixa("metal_preto", (.17, .006, .26), (s * .215, -.255, -.42), (0, 0, s * .55), .002)
    girar(PEC[a:], (.0, 0, 0), (0, 0, -.42))
    for s in (1, -1): caixa("metal_cinza", (.012, .045, .40), (s * .172, .02, -.27)); cil("plastico_preto", .032, .04, (s * .20, .02, -.42), (0, pi / 2, 0), 12)
    caixa("metal_cinza", (.356, .045, .012), (0, .02, -.065)); cil("metal_cinza", .014, .10, (0, .02, -.02)); caixa("metal_cinza", (.05, .07, .09), (0, .02, .04)); tubo("borracha", [(0, .2, -.42), (.05, .32, -.40), (.1, .26, -.15), (.03, .08, .05)], .008)
    fechar("refletor", False)


def trelica():  # 3 m, ao longo de x, centrada
    L, q = 3., .14
    for y in (-q, q):
        for z in (-q, q): cil("aluminio", .024, L, (0, y, z), (0, pi / 2, 0), 12, .003)
    n = 8; d = L / n
    for i in range(n):
        x = -L / 2 + d * i
        for s in (-1, 1):
            a, b = (q, -q) if (i + (s > 0)) % 2 else (-q, q)
            tubo("aluminio", [(x, s * q, a), (x + d, s * q, b)], .011, 8, False); tubo("aluminio", [(x, a, s * q), (x + d, b, s * q)], .011, 8, False)
    for x in (-L / 2 + .01, L / 2 - .01): caixa("aluminio", (.014, .36, .05), (x, 0, q)); caixa("aluminio", (.014, .36, .05), (x, 0, -q)); caixa("aluminio", (.014, .05, .36), (x, q, 0)); caixa("aluminio", (.014, .05, .36), (x, -q, 0))
    fechar("trelica", False, False)


def camera():  # cabeça da câmera que vigia, olha para -y, centro em 0
    caixa("metal_cinza", (.34, .62, .36), (0, .10, 0), ch=.03, seg=4); caixa("plastico_preto", (.36, .30, .10), (0, .10, .20), ch=.02, seg=3); caixa("plastico_preto", (.30, .02, .28), (0, .415, 0), ch=.008)
    for i in range(7): caixa("plastico_preto", (.012, .30, .012), (.172, .12, -.10 + i * .03), ch=.002); caixa("plastico_preto", (.012, .30, .012), (-.172, .12, -.10 + i * .03), ch=.002)
    torno("plastico_preto", [(.15, 0), (.15, .05), (.135, .055), (.135, .12), (.155, .125), (.155, .19), (.14, .20), (.14, .25), (.175, .27), (.175, .34), (.155, .34), (.148, .24)], (0, -.19, 0), (pi / 2, 0, 0), 40)
    for z in (.065, .14, .29): torno("latao" if z == .14 else "metal_cinza", [(.136, 0), (.158 if z < .2 else .178, .003), (.158 if z < .2 else .178, .009), (.136, .012)], (0, -.19 - z, 0), (pi / 2, 0, 0), 40)
    torno("vidro_olho", [(0, .050), (.05, .045), (.10, .028), (.145, 0), (.145, -.01)], (0, -.425, 0), (pi / 2, 0, 0), 40)
    caixa("metal_preto", (.44, .30, .006), (0, -.60, .215), (.18, 0, 0), .002); caixa("metal_preto", (.006, .30, .36), (.215, -.58, 0), (0, 0, -.06), .002); caixa("metal_preto", (.006, .30, .36), (-.215, -.58, 0), (0, 0, .06), .002)
    caixa("plastico_preto", (.20, .24, .15), (-.06, .16, .34), (.0, 0, .0), .015, seg=3); caixa("tela_mini", (.15, .004, .10), (-.06, .283, .345), ch=0); cil("metal_cinza", .012, .10, (-.06, .16, .26)); caixa("plastico_preto", (.07, .10, .07), (.11, -.02, .285), ch=.01); caixa("luz_vermelha", (.05, .03, .045), (.11, -.075, .285), ch=.01)
    tubo("metal_cinza", [(.17, .30, -.05), (.30, .42, -.10), (.34, .62, -.12)], .012); cil("borracha", .02, .13, (.34, .66, -.125), (pi / 2, 0, 0), 12); tubo("metal_cinza", [(-.17, .30, -.05), (-.30, .42, -.10), (-.34, .62, -.12)], .012); cil("borracha", .02, .13, (-.34, .66, -.125), (pi / 2, 0, 0), 12)
    caixa("metal_preto", (.20, .36, .05), (0, .10, -.205)); cil("metal_cinza", .07, .10, (0, .10, -.27)); texto("branco", "7", .10, .004, (.176, .32, .09), (0, 0, pi / 2), 0)
    fechar("camera", False)


def pedestal():
    torno("metal_cinza", [(.0, .10), (.34, .10), (.36, .14), (.33, .20), (.12, .26), (.105, .30), (.105, .85), (.085, .86), (.085, 1.22), (.12, 1.24), (.12, 1.28), (0, 1.28)], n=40)
    for i in range(3):
        a = 2 * pi * i / 3 + .5; x, y = .30 * math.cos(a), .30 * math.sin(a); torno("borracha", [(.075, -.03), (.085, -.02), (.085, .02), (.075, .03)], (x, y, .085), (pi / 2, 0, a), 24); caixa("metal_preto", (.14, .09, .06), (x, y, .15), (0, 0, a), .01)
    torno("borracha", [(.29, -.012), (.302, 0), (.29, .012), (.278, 0), (.29, -.012)], (0, 0, .95), n=40); [tubo("metal_cinza", [(0, 0, .93), (.29 * math.cos(a), .29 * math.sin(a), .95)], .009, 8, False) for a in (0, pi / 2, pi, 3 * pi / 2)]
    tubo("borracha", [(.3, .1, .12), (.6, .25, .012), (.9, 0, .012), (1.25, .2, .012), (1.3, .6, .012), (1.0, .75, .012), (.8, .5, .03), (1.1, .35, .012), (1.6, .5, .012)], .012)
    fechar("pedestal")


def tv(nome, l, a, p, mad):
    c = "madeira" if mad else "plastico_bege"; caixa(c, (l, p * .45, a), (0, -p * .22, a / 2), ch=.025, seg=3)
    o = caixa("plastico_preto", (l * .86, p * .55, a * .82), (0, p * .25, a / 2), ch=.05, seg=3); tx = l * (.70 if not mad else .68); x0 = -l / 2 + l * .05; zs = a * .12
    chapa("plastico_preto", arred(x0 - .012, zs - .012, x0 + tx + .012, a * .90 + .012, .05), .025, [arred(x0 + .018, zs + .018, x0 + tx - .018, a * .90 - .018, .045)], (0, -p * .45 - .006, 0))
    # tubo abaulado
    nx, nz = 14, 10; v = []; f = []
    for j in range(nz + 1):
        for i in range(nx + 1): u_, w = i / nx * 2 - 1, j / nz * 2 - 1; v.append((x0 + tx / 2 + u_ * tx / 2 * (1 - .03 * w * w), -p * .45 + .012 - .03 * (1 - u_ * u_ * .55 - w * w * .45), zs + (a * .90 - zs) * (.5 + w * .5 * (1 - .03 * u_ * u_))))
    for j in range(nz):
        for i in range(nx): k = j * (nx + 1) + i; f.append((k, k + 1, k + nx + 2, k + nx + 1))
    me = bpy.data.meshes.new("t"); me.from_pydata(v, [], f); ob = pronto(novo(me), "tela", 0); lu = ob.data.uv_layers.new(name="UVMap")
    xs = x0 + tx + .03 + (l / 2 - .03 - (x0 + tx + .03)) / 2
    for z in (.78, .60): cil("plastico_preto", l * .045, .03, (xs, -p * .45 - .012, a * z), (pi / 2, 0, 0), 20); caixa("branco", (.004, .004, l * .035), (xs, -p * .45 - .029, a * z + l * .02), ch=0)
    for i in range(6): caixa("plastico_preto", (l * .12, .006, .006), (xs, -p * .45, a * (.16 + i * .045)), ch=0)
    for s in (-1, 1): caixa("plastico_preto", (.05, p * .5, .02), (s * l * .35, 0, -.006))
    if mad: cil("metal_cinza", .03, .03, (0, .05, a + .012)); [tubo("aluminio", [(0, .05, a + .02), (s * .22, .08, a + .42)], .004, 6, False) for s in (-1, 1)]
    fechar(nome)


def sofa():
    L = 1.9
    caixa("estofado", (L, .80, .22), (0, 0, .24), ch=.04, seg=3)
    for i in (-1, 0, 1): caixa("estofado", (.545, .62, .17), (i * .55, -.07, .43), ch=.055, seg=4); caixa("estofado", (.545, .20, .46), (i * .55, .29, .66), (-.20, 0, 0), .07, seg=4)
    caixa("estofado", (L, .16, .62), (0, .40, .50), (-.10, 0, 0), .05, seg=3)
    for s in (-1, 1): caixa("estofado", (.20, .84, .42), (s * (L / 2 - .02), 0, .40), ch=.05, seg=3); cil("estofado", .125, .86, (s * (L / 2 - .02), 0, .62), (pi / 2, 0, 0), 24, .03, seg=3); [cil("madeira", .028, .14, (s * .85, y, .07), n=12, r2=.036) for y in (-.33, .33)]
    fechar("sofa")


def caixa_estrada():  # caixa de transporte de equipamento
    l, p, a = 1.1, .62, .66; caixa("compensado_preto", (l - .02, p - .02, a - .12), (0, 0, a / 2 + .05), ch=.002)
    for x in (-1, 1):
        for y in (-1, 1): caixa("aluminio", (.035, .035, a - .12), (x * (l / 2 - .015), y * (p / 2 - .015), a / 2 + .05), ch=.006)
    for z in (.115, .46, a - .02):
        for y in (-1, 1): caixa("aluminio", (l, .03, .032), (0, y * (p / 2 - .012), z), ch=.006)
        for x in (-1, 1): caixa("aluminio", (.03, p, .032), (x * (l / 2 - .012), 0, z), ch=.006)
    for x in (-1, 1):
        for y in (-1, 1):
            for z in (.12, a - .025): caixa("metal_cinza", (.075, .075, .07), (x * (l / 2 - .028), y * (p / 2 - .028), z), ch=.02, seg=3)
            cil("borracha", .05, .035, (x * (l / 2 - .13), y * (p / 2 - .12), .05), (pi / 2, 0, 0), 20); caixa("metal_cinza", (.07, .055, .05), (x * (l / 2 - .13), y * (p / 2 - .12), .085))
    for x in (-.28, .28): caixa("metal_preto", (.13, .012, .10), (x, -p / 2, .30)); caixa("metal_cinza", (.09, .014, .03), (x, -p / 2 - .006, .31)); caixa("metal_cinza", (.10, .02, .09), (x, -p / 2, .46), ch=.008)
    texto("branco", "ESTÚDIO 7", .085, .003, (0, -p / 2 - .0, .385), ch=0); fechar("caixa_estrada")


def painel(nome, L=3., H=3., furo=None, frente="papel"):
    """parede de mentira: frente bonita, atrás a armação de sarrafo"""
    fu = [furo] if furo else []; chapa(frente, ret(-L / 2, 0, L / 2, H), .02, fu, ch=.003); s = .045
    def sar(x0, z0, x1, z1): d = math.hypot(x1 - x0, z1 - z0); caixa("compensado", (d, .07, s), ((x0 + x1) / 2, .045, (z0 + z1) / 2), (0, -math.atan2(z1 - z0, x1 - x0), 0), .003)
    for x in (-L / 2 + .025, L / 2 - .025): sar(x, 0, x, H)
    for z in (.025, H - .025): sar(-L / 2, z, L / 2, z)
    if not furo or "porta" not in nome:
        for z in ((1., 2.) if not furo else (.75, 2.35)): sar(-L / 2, z, L / 2, z)
    for x in (-.5, .5): sar(x * L * .62, 0, x * L * .62, H) if furo else sar(x, 0, x, H)
    for x in (-L * .36, L * .36): tubo("compensado", [(x, .06, H * .66), (x, 1.05, .05)], .024, 8, False); caixa("compensado", (.07, 1.05, .04), (x, .55, .025)); caixa("saco", (.34, .26, .12), (x, .95, .10), ch=.045, seg=3)
    if furo and "janela" in nome:
        xs, zs = [q[0] for q in furo], [q[1] for q in furo]; x0, x1, z0, z1 = min(xs), max(xs), min(zs), max(zs)
        for a, b, c, d in ((x0 - .05, z0 - .05, x1 + .05, z0), (x0 - .05, z1, x1 + .05, z1 + .05), (x0 - .05, z0, x0, z1), (x1, z0, x1 + .05, z1)): caixa("branco", (c - a, .07, d - b), ((a + c) / 2, -.02, (b + d) / 2), ch=.006)
        caixa("branco", (x1 - x0 + .24, .14, .04), ((x0 + x1) / 2, -.06, z0 - .06), ch=.008)
    caixa("branco" if frente == "papel" else "metal_preto", (L, .03, .14), (0, -.022, .07), ch=.008) if not (furo and "porta" in nome) else [caixa("branco", (L / 2 - .5, .03, .14), (q * (L / 4 + .25), -.022, .07), ch=.008) for q in (-1, 1)]
    fechar(nome)


def letra(ch_):  # letra gigante de lâmpadas
    texto("metal_vermelho", ch_, 1.75, .22, (0, 0, .62), ch=.012, contorno=.012); ob = PEC[-1]; zs = [v.co.z for v in ob.data.vertices]; dz = -min(zs); ob.data.transform(Matrix.Translation((0, 0, dz)))
    texto("creme", ch_, 1.75, .02, (0, -.108, .62 + dz), ch=.003, contorno=-.030)
    # lâmpadas pelo miolo da letra
    from PIL import Image, ImageDraw, ImageFont
    f = ImageFont.truetype(FONTE, 644); im = Image.new("L", (1000, 1000)); d = ImageDraw.Draw(im); d.text((500, 500), ch_, 255, f, anchor="mm")
    import scipy.ndimage as nd
    bb = ob.data.vertices; x0, x1 = min(v.co.x for v in bb), max(v.co.x for v in bb); z0, z1 = 0, max(v.co.z for v in bb); bx = im.getbbox(); m = np.asarray(im.crop(bx)) > 127; m = np.pad(m, 2); D = nd.distance_transform_edt(m); cr = (D >= nd.maximum_filter(D, 9) - .6) & (D > D.max() * .55); P = np.argwhere(cr)[:, ::-1]; pt = []
    for q in P[np.lexsort((P[:, 0], P[:, 1]))]:
        if all((q[0] - r[0]) ** 2 + (q[1] - r[1]) ** 2 > 52 ** 2 for r in pt): pt.append(q)
    for q in pt:
        x = x0 + (x1 - x0) * q[0] / m.shape[1]; z = z1 - (z1 - z0) * q[1] / m.shape[0]; torno("lampada", [(0, .036), (.016, .032), (.024, .02), (.02, .006), (.012, 0)], (x, -.118, z), (pi / 2, 0, 0), 10); torno("latao", [(.017, 0), (.017, .008), (.012, .010)], (x, -.116, z), (pi / 2, 0, 0), 10)
    caixa("metal_preto", (min(x1 - x0, .8), .34, .05), (0, .02, -.0 + .025)); fechar("letra_" + {"Ç": "C2"}.get(ch_, ch_))


def no_ar():
    caixa("metal_preto", (1.9, .22, .62), ch=.03, seg=3); chapa("aluminio", arred(-.92, -.28, .92, .28, .06), .03, [arred(-.86, -.22, .86, .22, .04)], (0, -.115, 0)); caixa("acrilico_vermelho", (1.72, .02, .44), (0, -.108, 0), ch=0); texto("letreiro", "NO AR", .27, .012, (0, -.122, 0), ch=0)
    for s in (-1, 1): cil("metal_cinza", .018, .5, (s * .7, 0, .5)); cil("metal_preto", .05, .03, (s * .7, 0, .32))
    fechar("no_ar", False)


def cortina():  # 4 m x 5 m, franzida
    L, H, nx, nz = 4., 5., 150, 26; v, f = [], []; rnd = np.random.default_rng(2); fa = rnd.uniform(0, 6, 5)
    for j in range(nz + 1):
        t = j / nz; ab = .6 + .4 * (1 - t) ** .5
        for i in range(nx + 1): x = i / nx; o = math.sin(x * 2 * pi * 13 + .8 * math.sin(x * 9 + fa[0])) * .10 + math.sin(x * 2 * pi * 29 + fa[1]) * .025 + math.sin(x * 5 + t * 2 + fa[2]) * .05 * (1 - t); v.append((x * L - L / 2 + .02 * math.sin(x * 80 + t * 3), o * ab, t * H + .03 * math.sin(x * 16 + fa[3]) * (1 - t)))
    for j in range(nz):
        for i in range(nx): k = j * (nx + 1) + i; f.append((k, k + 1, k + nx + 2, k + nx + 1))
    me = bpy.data.meshes.new("c"); me.from_pydata(v, [], f); pronto(novo(me), "veludo", 0); cil("latao", .03, L + .2, (0, 0, H + .05), (0, pi / 2, 0), 12); [torno("latao", [(.045, -.006), (.05, 0), (.045, .006), (.038, 0), (.045, -.006)], (-L / 2 + .15 + i * (L - .3) / 13, 0, H + .05), (0, pi / 2, 0), 12) for i in range(14)]
    fechar("cortina")


def arquibancada():  # 3 degraus, 4 m
    for i in range(3):
        y, z = i * .9, .35 * (i + 1); caixa("palco", (4, .92, .05), (0, y, z), ch=.006); caixa("metal_preto", (4, .03, .35), (0, y - .45, z - .17), ch=.004)
        for x in (-1.95, 0, 1.95): caixa("metal_cinza", (.05, .05, z), (x, y + .40, z / 2)); caixa("metal_cinza", (.05, .05, z), (x, y - .40, z / 2))
        for k in range(6):
            x = -1.6 + k * .64
            if (i * 7 + k * 3) % 11 == 4: continue
            t = (.0 if (i + k) % 5 else .9); torno("plastico_laranja", [(0, 0), (.20, 0), (.235, .03), (.24, .05), (.20, .035), (0, .025)], (x, y + .02, z + .42), n=24); caixa("plastico_laranja", (.44, .035, .34), (x, y + .24, z + .66), (-.20 - t * .2, 0, 0), .03, seg=3); [tubo("metal_cinza", [(x + s * .17, y - .12, z + .02), (x + s * .15, y - .05, z + .41), (x + s * .15, y + .22, z + .42), (x + s * .16, y + .28, z + .75)], .011, 8) for s in (-1, 1)]; [tubo("metal_cinza", [(x + s * .17, y + .28, z + .02), (x + s * .15, y + .16, z + .41)], .011, 8, False) for s in (-1, 1)]
    fechar("arquibancada")


def tripe():
    cil("metal_preto", .018, 1.3, (0, 0, .95), n=12); cil("metal_cinza", .013, 1.0, (0, 0, 2.0), n=12); cil("plastico_preto", .032, .07, (0, 0, 1.58), n=12); cil("plastico_preto", .035, .08, (0, 0, .62), n=12)
    for i in range(3): a = 2 * pi * i / 3; tubo("metal_preto", [(.03 * math.cos(a), .03 * math.sin(a), .62), (.55 * math.cos(a), .55 * math.sin(a), .03)], .013, 8, False); tubo("metal_preto", [(0, 0, .34), (.28 * math.cos(a), .28 * math.sin(a), .33)], .008, 6, False); cil("borracha", .022, .04, (.55 * math.cos(a), .55 * math.sin(a), .025), n=10)
    fechar("tripe")


def rolo():
    for k in range(7): R = .23 + .012 * (k % 3); tubo("borracha", [(R * math.cos(2 * pi * i / 14), R * math.sin(2 * pi * i / 14) + .01 * k % .02, .014 + k * .018 + .006 * math.sin(i * 1.7 + k)) for i in range(15)], .013)
    tubo("borracha", [(.24, 0, .1), (.4, .1, .014), (.7, -.1, .014), (1.0, .15, .014)], .013); fechar("rolo")


def cadeira_diretor():
    for s in (-1, 1): tubo("madeira", [(s * .27, -.22, .02), (-s * .27, -.22, .48)], .014, 8, False); tubo("madeira", [(s * .27, .22, .02), (-s * .27, .22, .48)], .014, 8, False); caixa("madeira", (.045, .56, .03), (s * .28, 0, .02)); caixa("madeira", (.045, .52, .03), (s * .28, 0, .49)); [caixa("madeira", (.03, .03, .24), (s * .28, y, .60)) for y in (-.2, .2)]; caixa("madeira", (.06, .56, .025), (s * .28, 0, .72)); caixa("madeira", (.03, .03, .40), (s * .28, .24, .88))
    caixa("lona", (.56, .44, .012), (0, 0, .485), ch=.003); caixa("lona", (.58, .014, .22), (0, .255, .95), ch=.003); texto("branco", "DIRETOR", .05, .002, (0, .264, .95), (0, 0, pi), 0); fechar("cadeira_diretor")


def caixote():  # caixa de madeira que se agarra (mesma medida da Arena)
    s = .74; caixa("compensado", (s - .05, s - .05, s - .05), ch=.002)
    for a in (-1, 1):
        for b in (-1, 1): e = s / 2 - .04; caixa("madeira_clara", (.08, .08, s), (a * e, b * e, 0), ch=.007); caixa("madeira_clara", (s - .16, .035, .08), (0, a * (s / 2 - .018), b * e), ch=.006); caixa("madeira_clara", (.035, s - .16, .08), (a * (s / 2 - .018), 0, b * e), ch=.006)
    for a in (-1, 1): caixa("madeira_clara", (.80, .03, .08), (0, a * (s / 2 - .016), 0), (0, a * pi / 4, 0), .006); caixa("madeira_clara", (.03, .80, .08), (a * (s / 2 - .016), 0, 0), (a * pi / 4, 0, 0), .006)
    fechar("caixote", False)


def duto():  # 3 m de duto de ar, ao longo de x
    cil("galvanizado", .32, 3, rot=(0, pi / 2, 0), n=32, ch=0)
    for i in range(7): torno("galvanizado", [(.32, -.02), (.34, 0), (.32, .02)], (-1.5 + i * .5, 0, 0), (0, pi / 2, 0), 32)
    for x in (-1, 1): [tubo("metal_cinza", [(x, s * .33, 0), (x, s * .33, 1.4)], .008, 6, False) for s in (-1, 1)]
    fechar("duto", False, False)


def portao():  # portão de enrolar, 4 x 4
    for i in range(32): caixa("metal_portao", (4, .05, .118), (0, 0, .07 + i * .125), ch=.018)
    for s in (-1, 1): caixa("metal_amarelo", (.16, .22, 4.1), (s * 2.06, -.02, 2.05), ch=.012); [caixa("metal_preto", (.165, .225, .18), (s * 2.06, -.02, .3 + i * .55), (0, .6, 0), 0) for i in range(0)]
    caixa("metal_cinza", (4.4, .5, .5), (0, .05, 4.3), ch=.03); caixa("metal_cinza", (.5, .08, .12), (0, -.06, .9)); texto("branco", "CARGA 7", .42, .006, (0, -.03, 2.3), ch=0); fechar("portao")


def planta():
    torno("ceramica", [(.0, 0), (.15, 0), (.17, .02), (.21, .34), (.23, .35), (.23, .40), (.20, .40), (.19, .35), (0, .34)], n=32); rnd = random.Random(4)
    for i in range(16):
        a = i * 2.4; L = rnd.uniform(.5, .95); inc = rnd.uniform(.25, 1.0); v, f = [], []; n = 9
        for k in range(n + 1): t = k / n; r_ = L * t * math.sin(inc + t * .9); z = .36 + L * t * math.cos(inc + t * .9) * 1.15; w = .075 * math.sin(pi * min(1, t * 1.02 + .06)) ** .7; v += [(r_, -w, z + w * .35), (r_, 0, z), (r_, w, z + w * .35)]
        for k in range(n): b = k * 3; f += [(b, b + 1, b + 4, b + 3), (b + 1, b + 2, b + 5, b + 4)]
        me = bpy.data.meshes.new("f"); me.from_pydata(v, [], f); pronto(novo(me, rot=(0, 0, a)), "folha", 0)
    fechar("planta")


def abajur():
    torno("latao", [(0, 0), (.15, 0), (.16, .02), (.05, .05), (.018, .10), (.018, 1.35), (.03, 1.36), (.03, 1.42), (0, 1.42)], n=24); torno("cupula", [(.24, 1.28), (.15, 1.62), (.145, 1.62), (.235, 1.28)], n=32); torno("lampada", [(0, 1.52), (.03, 1.50), (.04, 1.46), (.02, 1.42)], n=12); fechar("abajur")


def microfone():  # boom: vara de 3 m com protetor de vento na ponta
    tubo("metal_preto", [(0, 0, 0), (0, -3, .4)], .014, 8, False); torno("pelucia", [(0, -.22), (.035, -.20), (.05, -.12), (.05, .12), (.035, .20), (0, .22)], (0, -3.1, .30), (pi / 2 - .1, 0, 0), 20); fechar("microfone", False)


TODAS = dict(refletor=refletor, trelica=trelica, camera=camera, pedestal=pedestal, tv_grande=lambda: tv("tv_grande", 1.0, .82, .62, True), tv_media=lambda: tv("tv_media", .78, .62, .55, False), tv_pequena=lambda: tv("tv_pequena", .52, .42, .42, False), sofa=sofa, caixa_estrada=caixa_estrada,
    painel_liso=lambda: painel("painel_liso"), painel_janela=lambda: painel("painel_janela", furo=ret(-.7, 1.0, .7, 2.1)), painel_porta=lambda: painel("painel_porta", furo=[(-.5, 0), (-.5, 2.15), (.5, 2.15), (.5, 0)][::-1]), painel_escuro=lambda: painel("painel_escuro", 2.4, 2.2, None, "espuma"),
    no_ar=no_ar, cortina=cortina, arquibancada=arquibancada, tripe=tripe, rolo=rolo, cadeira_diretor=cadeira_diretor, caixote=caixote, duto=duto, portao=portao, planta=planta, abajur=abajur, microfone=microfone, **{"letra_" + c: (lambda c=c: letra(c)) for c in "FORADO"})
if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for k in sys.argv[1:] or TODAS:
        try: TODAS[k]()
        except Exception as e:
            import traceback; traceback.print_exc(); print("FALHOU", k, e); PEC.clear(); bpy.ops.wm.read_factory_settings(use_empty=True)

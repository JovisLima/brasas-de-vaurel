"""NPCs da vila: do .fbx do Tripo (com esqueleto "mixamorig:") ao .glb do jogo, já com as animações.

Os movimentos são capturas da Universal Animation Library 1 e 2 (Quaternius, CC0), passados para o corpo de cada
um: a pose sai no mundo, com braço, palma e pé alinhados entre os dois descansos, e a bola do pé fica presa no
chão enquanto pisa (IK de dois ossos), então ninguém patina. A velocidade em que o pé não escorrega sai na linha
"PASSO" (alturas do corpo por segundo) e vai para a tabela PASSO de scripts/vida_npc.gd.

Uso (Python com bpy, ou o Python do Blender):
  (na pasta: <nome>.fbx do Tripo, ou o npc_<nome>.glb antigo do Meshy, só com esqueleto)
  python npcs.py <pasta> <ual1.glb> <ual2.glb> <pasta de saída> nome [nome...]
"""
import json
import math
import os
import sys

import bpy
import numpy as np
from mathutils import Matrix, Quaternion, Vector

FPS = 30
M = "mixamorig:"
# nome no jogo: (biblioteca, clipe, laço, "anda" = pé com velocidade constante / "para" = pé fixo / "livre")
CLIPES = {
    "idle": (1, "Idle_Loop", True, "para"),
    "walk": (1, "Walk_Loop", True, "anda"),
    "run": (1, "Jog_Fwd_Loop", True, "anda"),
    "attack": (1, "Sword_Attack", False, "livre", (0.17, 1.25, 1.3)),  # (começo, fim, ritmo) do trecho usado
    "punch": (1, "Punch_Cross", False, "livre", (0.05, 0.85, 1.0)),
    "death": (1, "Death01", False, "livre"),
    "levantar": (2, "LayToIdle", False, "livre"),
    "apanhar": (1, "Hit_Chest", False, "para"),
    "falar": (1, "Idle_Talking_Loop", True, "para"),
    "bracos": (2, "Idle_FoldArms_Loop", True, "para"),
    "sim": (2, "Yes", False, "para"),
    "nao": (2, "Idle_No_Loop", True, "para"),
    "mexer_mesa": (1, "Interact", False, "para"),
}
# só dos moradores (rotina de moradores.gd)
OFICIOS = {
    "sentar": (1, "Sitting_Idle_Loop", True, "livre"),
    "sentar_falar": (1, "Sitting_Talking_Loop", True, "livre"),
    "dancar": (1, "Dance_Loop", True, "livre"),
    "carregar": (2, "Walk_Carry_Loop", True, "anda"),
    "rachar": (2, "TreeChopping_Loop", True, "livre"),
    "consertar": (1, "Fixing_Kneeling", True, "livre"),
}
# jeito de cada um: abre = graus que os braços abrem para não entrar no corpo; curva = tronco para a frente (graus);
# cabeca = graus que o rosto levanta (quem olhava para o chão); balanco = quanto do balanço dos braços fica; andar = clipe do andar
JEITO = {
    "ivo": {"abre": 15, "andar": "Walk_Loop"},
    "nena": {"abre": 5, "andar": "Walk_Formal_Loop"},
    "tobias": {"abre": 9},
    "ilda": {"abre": 15, "curva": 5},
    "fia": {"abre": 15, "curva": 3},
    "quim": {"abre": 5},
    "tito": {"abre": 14},
    "bia": {"abre": 8, "andar": "Walk_Formal_Loop"},
    "pipa": {"abre": 12, "cabeca": 10},
    "vigia_recruta": {"abre": 8, "cabeca": 8},
    "vigia_veterano": {"abre": 16, "cabeca": 8, "andar": "Walk_Loop"},
    "vigia_guarda_sino": {"abre": 12, "cabeca": 5, "andar": "Walk_Loop"},
    "odete": {"abre": 14, "curva": 4},
    "barqueiro": {"abre": 15, "andar": "Walk_Loop"},
    "bento": {"abre": 15, "cabeca": 9, "andar": "Walk_Loop"},
    "lia": {"abre": 8, "cabeca": 6},
    "zeca": {"abre": 16, "andar": "Walk_Loop"},
    "rosa": {"abre": 8, "cabeca": 8, "andar": "Walk_Formal_Loop"},
    "joca": {"abre": 8},
    "voz_crianca": {"abre": 10},
}
PASSADA_CORRIDA = 0.62
NO_AR = 3  # quadros, antes e depois de pisar, em que o pé acerta a velocidade com o chão
MORADORES = ["odete", "bento", "lia", "zeca", "rosa", "joca"]
DEDOS = ["Thumb", "Index", "Middle", "Ring", "Pinky"]


def nomes_fonte(lib):
    """osso mixamo (sem prefixo) -> osso da biblioteca."""
    if lib == 1:
        n = {"Hips": "DEF-hips", "Spine": "DEF-spine.001", "Spine1": "DEF-spine.002", "Spine2": "DEF-spine.003",
             "Neck": "DEF-neck", "Head": "DEF-head"}
        lado = {"Shoulder": "DEF-shoulder", "Arm": "DEF-upper_arm", "ForeArm": "DEF-forearm", "Hand": "DEF-hand",
                "UpLeg": "DEF-thigh", "Leg": "DEF-shin", "Foot": "DEF-foot", "ToeBase": "DEF-toe"}
        suf, dedo = {"Left": ".L", "Right": ".R"}, "DEF-%s.0%d"
        fino = {"Thumb": "thumb", "Index": "f_index", "Middle": "f_middle", "Ring": "f_ring", "Pinky": "f_pinky"}
    else:
        n = {"Hips": "pelvis", "Spine": "spine_01", "Spine1": "spine_02", "Spine2": "spine_03", "Neck": "neck_01", "Head": "Head"}
        lado = {"Shoulder": "clavicle", "Arm": "upperarm", "ForeArm": "lowerarm", "Hand": "hand",
                "UpLeg": "thigh", "Leg": "calf", "Foot": "foot", "ToeBase": "ball"}
        suf, dedo = {"Left": "_l", "Right": "_r"}, "%s_0%d"
        fino = {d: d.lower() for d in DEDOS}
    for l, s in suf.items():
        for a, b in lado.items():
            n[l + a] = b + s
        for d in DEDOS:
            for k in (1, 2, 3):
                n["%sHand%s%d" % (l, d, k)] = dedo % (fino[d], k) + s
    return n


def importar_ual(caminho):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=caminho)
    novos = [o for o in bpy.data.objects if o not in antes]
    arm = next(o for o in novos if o.type == "ARMATURE")
    for o in novos:
        if o.type == "MESH":
            bpy.data.objects.remove(o)
    return arm


def giro_min(a, b):
    return a.normalized().rotation_difference(b.normalized())


def quadro(d, lado):
    y = d.normalized()
    z = (lado - y * lado.dot(y)).normalized()
    return Matrix((y.cross(z), y, z)).transposed().to_quaternion()


def amostrar(arm, acao, trecho=None):
    """[{osso: (posição, giro)}] no mundo, a 30 quadros por segundo."""
    arm.animation_data_create()
    for t in arm.animation_data.nla_tracks:
        t.mute = True
    arm.animation_data.action = acao
    if hasattr(arm.animation_data, "action_slot") and acao.slots:
        arm.animation_data.action_slot = acao.slots[0]
    cena = bpy.context.scene
    ini, fim = acao.frame_range
    dur = (fim - ini) / cena.render.fps
    if trecho:
        ini, fim = ini + trecho[0] * cena.render.fps, ini + min(trecho[1], dur) * cena.render.fps
        dur = (fim - ini) / cena.render.fps / trecho[2]
    n = max(1, round(dur * FPS))
    r = []
    for k in range(n + 1):
        f = ini + (fim - ini) * k / n
        cena.frame_set(int(f), subframe=f - int(f))
        r.append({b.name: ((arm.matrix_world @ b.matrix).translation.copy(), (arm.matrix_world @ b.matrix).to_quaternion()) for b in arm.pose.bones})
    return r


class Alvo:
    def __init__(self, arm):
        self.arm = arm
        self.ossos = [b.name[len(M):] for b in arm.data.bones if b.name.startswith(M)]
        self.pos = {b: arm.data.bones[M + b].head_local.copy() for b in self.ossos}
        self.rot = {b: arm.data.bones[M + b].matrix_local.to_quaternion() for b in self.ossos}
        self.pai = {}
        for b in self.ossos:
            p = arm.data.bones[M + b].parent
            self.pai[b] = p.name[len(M):] if p else None


def lado_palma(pos, l):
    """Vetor do mindinho para o indicador (define o giro da palma)."""
    return pos[l + "HandIndex1"] - pos[l + "HandPinky1"]


def alinhar(al, fp):
    """Correção de descanso de cada osso do alvo: leva o descanso dele ao da biblioteca (fp = posições do descanso dela)."""
    a = {b: Quaternion() for b in al.ossos}
    yaw = {}
    for l in ("Left", "Right"):
        tem_dedos = l + "HandPinky1" in al.pos and l + "HandIndex1" in al.pos
        dir_t = lambda x, y: al.pos[y] - al.pos[x]
        dir_f = lambda x, y: fp[y] - fp[x]
        meio = "HandMiddle1" if l + "HandMiddle1" in al.pos else "HandIndex1"
        q_arm = giro_min(dir_t(l + "Arm", l + "ForeArm"), dir_f(l + "Arm", l + "ForeArm"))
        q_fore = giro_min(q_arm @ dir_t(l + "ForeArm", l + "Hand"), dir_f(l + "ForeArm", l + "Hand")) @ q_arm
        q_hand = q_fore
        if l + meio in al.pos:
            q_hand = giro_min(q_fore @ dir_t(l + "Hand", l + meio), dir_f(l + "Hand", l + meio)) @ q_fore
        if tem_dedos:
            # giro da palma que falta: a mão leva tudo; o antebraço e o braço levam uma parte, como num braço de verdade
            eixo = dir_f(l + "Hand", l + meio).normalized()
            u = q_hand @ lado_palma(al.pos, l)
            v = lado_palma(fp, l)
            u -= eixo * u.dot(eixo)
            v -= eixo * v.dot(eixo)
            ang = math.atan2(u.cross(v).dot(eixo), u.dot(v))
            q_hand = Quaternion(eixo, ang) @ q_hand
            q_fore = Quaternion(dir_f(l + "ForeArm", l + "Hand").normalized(), ang * 0.55) @ q_fore
            q_arm = Quaternion(dir_f(l + "Arm", l + "ForeArm").normalized(), ang * 0.15) @ q_arm
        a[l + "Arm"], a[l + "ForeArm"], a[l + "Hand"] = q_arm, q_fore, q_hand
        for d in DEDOS:
            q = q_hand
            for k in (1, 2, 3):
                b = "%sHand%s%d" % (l, d, k)
                if b not in al.pos:
                    break
                prox = "%sHand%s%d" % (l, d, k + 1)
                if k < 3 and prox in al.pos:
                    q = giro_min(q @ dir_t(b, prox), dir_f(b, prox)) @ q
                a[b] = q
        # perna: o bico do pé vira só em volta do eixo vertical (a sola continua no chão)
        t = dir_t(l + "Foot", l + "ToeBase")
        f = dir_f(l + "Foot", l + "ToeBase")
        g = math.atan2(f.y, f.x) - math.atan2(t.y, t.x)
        g = (g + math.pi) % (2 * math.pi) - math.pi
        gq = Quaternion((0, 0, 1), g * 0.75)
        yaw[l] = gq
        q_up = giro_min(gq @ dir_t(l + "UpLeg", l + "Leg"), dir_f(l + "UpLeg", l + "Leg")) @ gq
        q_leg = giro_min(gq @ dir_t(l + "Leg", l + "Foot"), dir_f(l + "Leg", l + "Foot")) @ gq
        a[l + "UpLeg"], a[l + "Leg"], a[l + "Foot"], a[l + "ToeBase"] = q_up, q_leg, gq, gq
    return a


def suave(x):
    x = min(max(x, 0.0), 1.0)
    return x * x * (3 - 2 * x)


def ik(raiz, alvo, l1, l2, polo):
    para = alvo - raiz
    d = min(max(para.length, 0.02), (l1 + l2) * 0.9985)
    e = para.normalized()
    a = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
    h = math.sqrt(max(l1 * l1 - a * a, 0.0))
    p = polo - e * polo.dot(e)
    return raiz + e * a + p.normalized() * h, raiz + e * d


def passar(al, nome, quadros, descanso, nomes, modo, laco, jeito):
    """Quadros do alvo: [{osso: giro no mundo}, posição do quadril] e a velocidade do passo."""
    fp = {b: descanso[nomes[b]][0] for b in nomes if nomes[b] in descanso}
    fr = {b: descanso[nomes[b]][1] for b in nomes if nomes[b] in descanso}
    corr = alinhar(al, fp)
    perna_t = (al.pos["LeftUpLeg"] - al.pos["LeftLeg"]).length + (al.pos["LeftLeg"] - al.pos["LeftFoot"]).length
    perna_f = (fp["LeftUpLeg"] - fp["LeftLeg"]).length + (fp["LeftLeg"] - fp["LeftFoot"]).length
    raz = perna_t / perna_f
    n = len(quadros)
    curva = math.radians(jeito.get("curva", 0))
    abre = math.radians(jeito.get("abre", 0))
    cabeca = math.radians(jeito.get("cabeca", 0))
    rots, quadril = [], []
    for q in quadros:
        g = {}
        for b in al.ossos:
            if b in nomes and nomes[b] in q:
                d = q[nomes[b]][1] @ fr[b].inverted()
                g[b] = d @ corr[b] @ al.rot[b]
        if curva and nome not in ("death", "levantar"):
            for b, f in (("Spine", 0.4), ("Spine1", 0.7), ("Spine2", 1.0), ("Neck", 0.5), ("Head", 0.1)):
                g[b] = Quaternion((1, 0, 0), curva * f) @ g[b]
        if cabeca and nome not in ("death", "levantar"):
            for b, f in (("Neck", 0.4), ("Head", 1.0)):
                g[b] = Quaternion((1, 0, 0), -cabeca * f) @ g[b]
        for l, s in (("Left", 1), ("Right", -1)):
            # quanto mais o braço está para baixo, mais ele abre (corpo largo não atravessa o braço)
            dir_b = (g[l + "Arm"] @ al.rot[l + "Arm"].inverted()) @ (al.pos[l + "ForeArm"] - al.pos[l + "Arm"])
            baixo = max(0.0, -dir_b.normalized().z)
            aq = Quaternion((0, 1, 0), -s * abre * baixo)
            for b in al.ossos:
                if b in g and b.startswith(l) and ("Arm" in b or "Hand" in b):
                    g[b] = aq @ g[b]
        rots.append(g)
        quadril.append(al.pos["Hips"] + (q[nomes["Hips"]][0] - fp["Hips"]) * raz)

    def cadeia(k):
        p = {"Hips": quadril[k]}
        for b in al.ossos:
            if b == "Hips":
                continue
            pai = al.pai[b]
            if b not in rots[k]:
                rots[k][b] = rots[k][pai] @ al.rot[pai].inverted() @ al.rot[b]
            p[b] = p[pai] + (rots[k][pai] @ al.rot[pai].inverted()) @ (al.pos[b] - al.pos[pai])
        return p

    poses = [cadeia(k) for k in range(n)]
    vel = 0.0
    if modo in ("anda", "para"):
        bola = {}
        pisa = {}
        for l in ("Left", "Right"):
            alt = [q[nomes[l + "ToeBase"]][0].z for q in quadros]
            baixo = min(alt)
            pisa[l] = [h < baixo + 0.022 for h in alt]
            bola[l] = [poses[k][l + "ToeBase"].copy() for k in range(n)]
            if nome == "run":
                # trote de gente da vila: passada mais curta que a da biblioteca (que corre a uns 5 m/s)
                for b in bola[l]:
                    b.y *= PASSADA_CORRIDA
        if modo == "anda":
            # velocidade do chão: mediana da bola do pé enquanto pisa (o clipe anda no lugar, para -Y)
            v = sorted((bola[l][k + 1].y - bola[l][k].y) * FPS for l in bola for k in range(n - 1) if pisa[l][k] and pisa[l][k + 1])
            vel = v[len(v) // 2]
        for l in ("Left", "Right"):
            m = n - 1 if laco else n
            peso, alvo = [0.0] * n, [None] * n  # peso no chão (x, y)
            desce = [0.0] * n  # peso na altura: só enquanto pisa
            for k in range(m):
                if not pisa[l][k]:
                    continue
                # trecho de apoio (dá a volta no laço)
                ini = k
                while ini > k - m and pisa[l][(ini - 1) % m] and (laco or ini > 0):
                    ini -= 1
                fim = k
                while fim < k + m and pisa[l][(fim + 1) % m] and (laco or fim < m - 1):
                    fim += 1
                ts = range(ini, fim + 1) if fim - ini < m else range(m)
                cx = sum(bola[l][i % m].x for i in ts) / len(ts)
                cy = sum(bola[l][i % m].y - vel * i / FPS for i in ts) / len(ts)
                base = k if k in ts else k + m
                alvo[k] = Vector((cx, cy + vel * base / FPS, al.pos[l + "ToeBase"].z))
                beira = min(base - ini, fim - base) + 1 if fim - ini < m else 9
                peso[k] = desce[k] = suave(beira / 3.0)
            if modo == "anda":
                # o pé já chega na velocidade do chão: o acerto acontece no ar, logo antes de pisar e logo depois de sair
                pisados = [k for k in range(m) if pisa[l][k]]
                for k in range(m):
                    if pisa[l][k]:
                        peso[k] = 1.0
                        continue
                    d, perto = min(((min((k - i) % m, (i - k) % m), i) for i in pisados))
                    if d <= NO_AR:
                        passos = d if (k - perto) % m == d else -d
                        alvo[k] = alvo[perto] + Vector((0, vel * passos / FPS, 0))
                        peso[k] = suave(1.0 - d / (NO_AR + 1.0))
            if laco:
                peso[n - 1], alvo[n - 1], desce[n - 1] = peso[0], alvo[0], desce[0]
            for k in range(n):
                q = quadros[k]
                giro_pe = rots[k][l + "Foot"] @ al.rot[l + "Foot"].inverted()
                b = bola[l][k].copy()
                b.z = max(al.pos[l + "ToeBase"].z * 0.9, al.pos[l + "ToeBase"].z + (q[nomes[l + "ToeBase"]][0].z - fp[l + "ToeBase"].z) * raz)
                if alvo[k] is not None:
                    b = Vector((*b.xy.lerp(alvo[k].xy, peso[k]), b.z + (alvo[k].z - b.z) * desce[k]))
                torn = b + giro_pe @ (al.pos[l + "Foot"] - al.pos[l + "ToeBase"])
                raiz = poses[k][l + "UpLeg"]
                l1 = (al.pos[l + "Leg"] - al.pos[l + "UpLeg"]).length
                l2 = (al.pos[l + "Foot"] - al.pos[l + "Leg"]).length
                # para onde o joelho já aponta
                polo = poses[k][l + "Leg"] - (raiz + poses[k][l + "Foot"]) * 0.5 + Vector((0, -0.04, 0))
                jo, tn = ik(raiz, torn, l1, l2, polo)
                for o, de, para in ((l + "UpLeg", poses[k][l + "Leg"] - raiz, jo - raiz), (l + "Leg", poses[k][l + "Foot"] - poses[k][l + "Leg"], tn - jo)):
                    rots[k][o] = giro_min(de, para) @ rots[k][o]
        poses = [cadeia(k) for k in range(n)]
    elif nome not in ("death", "levantar"):
        # sem IK: só não deixa o pé afundar nem boiar
        folga = min(min(p[l + "ToeBase"].z - al.pos[l + "ToeBase"].z for l in ("Left", "Right")) for p in poses)
        for q in quadril:
            q.z -= folga
    if nome == "death" or nome == "levantar":
        pass
    return rots, quadril, vel


def gravar(al, nome, rots, quadril, laco):
    arm = al.arm
    acao = bpy.data.actions.new(nome)
    arm.animation_data_create()
    arm.animation_data.action = acao
    n = len(rots)
    ant = {}
    for k in range(n):
        for b in al.ossos:
            pb = arm.pose.bones[M + b]
            pai = al.pai[b]
            if pai is None:
                loc = al.rot[b].inverted() @ rots[k][b]
                pb.location = al.rot[b].inverted() @ (quadril[k] - al.pos[b])
                pb.keyframe_insert("location", frame=k)
            else:
                desc = al.rot[pai].inverted() @ al.rot[b]
                loc = desc.inverted() @ (rots[k][pai].inverted() @ rots[k][b])
            loc.normalize()
            if b in ant and ant[b].dot(loc) < 0:
                loc.negate()
            ant[b] = loc.copy()
            pb.rotation_mode = "QUATERNION"
            pb.rotation_quaternion = loc
            pb.keyframe_insert("rotation_quaternion", frame=k)
    acao.use_fake_user = True
    return acao


def ajeitar_pesos(malha, passadas=6):
    """Pesos sem buraco nem degrau: vértice solto copia o vizinho mais perto, os degraus entre vizinhos são alisados
    (dobra em vez de rasgar) e rosto e chapéu ficam rígidos (olho e boca não esticam)."""
    gr = malha.vertex_groups.get(M + "Head")
    vs = malha.data.vertices
    w = np.zeros((len(vs), len(malha.vertex_groups)))
    for v in vs:
        for g in v.groups:
            w[v.index, g.group] = g.weight
    pos = np.array([v.co for v in vs])
    com = w.sum(1) > 0.05
    for i in np.flatnonzero(~com):
        w[i] = w[com][np.argmin(((pos[com] - pos[i]) ** 2).sum(1))]
    w /= w.sum(1, keepdims=True)
    rigido = w[:, gr.index] > 0.72 if gr is not None else np.zeros(len(vs), bool)
    w[rigido] = 0.0
    if gr is not None:
        w[rigido, gr.index] = 1.0
    # vértices repetidos no mesmo lugar (emendas da textura) contam como um só, senão a roupa abre na emenda
    _, junto = np.unique(np.round(pos / np.ptp(pos, axis=0).max(), 5), axis=0, return_inverse=True)
    junto = junto.ravel()
    n = junto.max() + 1
    vezes = np.bincount(junto, minlength=n)[:, None]
    media = np.zeros((n, w.shape[1]))
    np.add.at(media, junto, w)
    w = media / vezes
    rigido = np.bincount(junto, weights=rigido, minlength=n) > 0
    ar = np.unique(np.sort(junto[np.array([e.vertices for e in malha.data.edges])], axis=1), axis=0)
    ar = ar[ar[:, 0] != ar[:, 1]]
    grau = np.bincount(ar.ravel(), minlength=n)[:, None] + 1e-9
    for _ in range(passadas):
        soma = np.zeros_like(w)
        np.add.at(soma, ar[:, 0], w[ar[:, 1]])
        np.add.at(soma, ar[:, 1], w[ar[:, 0]])
        novo = 0.5 * w + 0.5 * soma / grau
        solto = grau[:, 0] < 0.5
        w = np.where((rigido | solto)[:, None], w, novo)
    # no jogo cada vértice segue até 4 ossos
    corte = np.sort(w, axis=1)[:, -4][:, None]
    w = np.where((w >= corte) & (w > 0.005), w, 0.0)
    w /= w.sum(1, keepdims=True)
    w = w[junto]
    for g in malha.vertex_groups:
        g.remove(range(len(vs)))
    for i, k in zip(*np.nonzero(w)):
        malha.vertex_groups[int(k)].add([int(i)], float(w[i, k]), "REPLACE")


def nomes_do_mixamo(arm):
    """Ossos do Meshy com os nomes do Mixamo; a coluna dele vem de cabeça para baixo (Spine2 junto do quadril)."""
    ossos = arm.data.bones
    coluna = sorted((b for b in ossos if b.name.startswith("Spine")), key=lambda b: len(b.parent_recursive))
    novos = {b.name: M + n for b, n in zip(coluna, ("Spine", "Spine1", "Spine2"))}
    novos.update({b.name: M + b.name for b in ossos if b.name not in novos})
    for velho in list(novos):
        ossos[velho].name = "tmp_" + velho  # sem choque entre Spine e Spine2
    for velho, novo in novos.items():
        ossos["tmp_" + velho].name = novo


def fazer(nome, pasta, ual, saida):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    fontes = {k: importar_ual(c) for k, c in ual.items()}
    acoes = {k: {} for k in ual}
    antes = set()
    for k, c in ual.items():
        # as ações importadas vêm com o nome do clipe (+ "_Armature" ou ".001" em algumas versões)
        for tr in fontes[k].animation_data.nla_tracks:
            for s in tr.strips:
                acoes[k][tr.name] = s.action
    velho = not os.path.exists(os.path.join(pasta, nome + ".fbx"))
    if velho:
        # modelo antigo do Meshy (.glb com esqueleto e sem clipes): ganha os mesmos movimentos
        bpy.ops.object.select_all(action="DESELECT")
        bpy.ops.import_scene.gltf(filepath=os.path.join(pasta, "npc_%s.glb" % nome))
        nomes_do_mixamo(next(o for o in bpy.context.selected_objects if o.type == "ARMATURE"))
    else:
        bpy.ops.import_scene.fbx(filepath=os.path.join(pasta, nome + ".fbx"))
    bpy.context.scene.render.fps = FPS  # o .fbx troca para 24
    arm = next(o for o in bpy.context.selected_objects if o.type == "ARMATURE")
    malha = max((o for o in bpy.context.selected_objects if o.type == "MESH"), key=lambda o: len(o.vertex_groups))
    if velho:
        # em pé na origem e com 1 de altura, como os do Tripo
        pts = [malha.matrix_world @ v.co for v in malha.data.vertices]
        baixo, cima = min(p.z for p in pts), max(p.z for p in pts)
        q = arm.matrix_world @ arm.data.bones[M + "Hips"].head_local
        giro = Matrix.Scale(1.0 / (cima - baixo), 4) @ Matrix.Translation((-q.x, -q.y, -baixo))
    else:
        giro = Matrix.Rotation(-math.pi / 2, 4, "Z")  # o Tripo olha para +X; o jogo quer -Y no Blender (+Z no glb)
    mw, aw = malha.matrix_world.copy(), arm.matrix_world.copy()
    malha.parent = None
    malha.data.transform(giro @ mw)
    malha.matrix_world = Matrix()
    arm.data.transform(giro @ aw)
    arm.matrix_world = Matrix()
    malha.parent = arm
    ajeitar_pesos(malha)
    al = Alvo(arm)
    if arm.animation_data:
        arm.animation_data_clear()
    descanso = {k: {b.name: ((f.matrix_world @ b.matrix_local).translation, (f.matrix_world @ b.matrix_local).to_quaternion()) for b in f.data.bones} for k, f in fontes.items()}
    jeito = JEITO.get(nome, {})
    lista = dict(CLIPES)
    if nome in MORADORES:
        lista.update(OFICIOS)
    if "andar" in jeito:
        lista["walk"] = (1, jeito["andar"], True, "anda")
    feitas, passo = [], {}
    for clipe, (lib, de, laco, modo, *trecho) in lista.items():
        rots, quadril, vel = passar(al, clipe, amostrar(fontes[lib], acoes[lib][de], *trecho), descanso[lib], nomes_fonte(lib), modo, laco, jeito)
        feitas.append(gravar(al, clipe, rots, quadril, laco))
        if modo == "anda":
            passo[clipe] = round(vel, 3)
    alto = max(v.co.z for v in malha.data.vertices) - min(v.co.z for v in malha.data.vertices)
    print("PASSO", nome, json.dumps({k: round(v / alto, 3) for k, v in passo.items()}))
    for f in fontes.values():
        bpy.data.objects.remove(f)
    for a in list(bpy.data.actions):
        if a not in feitas:
            bpy.data.actions.remove(a)
    arm.animation_data.action = None
    for a in feitas:
        t = arm.animation_data.nla_tracks.new()
        t.name = a.name
        t.strips.new(a.name, 0, a)
    for pb in arm.pose.bones:
        pb.matrix_basis = Matrix()
    arm.name, malha.name = "Esqueleto", "npc_" + nome
    os.makedirs(saida, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=os.path.join(saida, "npc_%s.blend" % nome))
    bpy.ops.export_scene.gltf(filepath=os.path.join(saida, "npc_%s.glb" % nome), export_format="GLB", export_image_format="JPEG", export_image_quality=90,
        export_animation_mode="NLA_TRACKS", export_force_sampling=True, export_optimize_animation_size=True, export_yup=True, export_def_bones=False)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    pasta, u1, u2, saida = args[:4]
    for nome in args[4:]:
        fazer(nome, pasta, {1: u1, 2: u2}, saida)

"""Adapta ao jogo as animações que o usuário fez para o boneco dele: corta o trecho que interessa, acerta o ritmo, põe os pés
no chão (dois dos clipes da harpa são no ar) e tira o avanço, porque no jogo quem anda é o personagem. Em ESPERAS faz também
as poses que respiram em laço, que não existiam como clipe: com a harpa na mão e firme atrás do escudo.

Uso: python3 tools/blender/anim_usuario.py -- <conjunto> <pasta com os clipes .glb> <saida.glb>
Depois: python3 tools/separar_animacoes.py <saida.glb> assets/modelos/personagens/golpes/<conjunto>.glb <clipes>
Precisa do módulo bpy (Blender 5). A pasta tem um arquivo por clipe, com os nomes de "de" abaixo (CREDITOS.md de golpes/).
"""
import math
import sys

import bpy
from mathutils import Matrix, Quaternion, Vector

FPS = 30
QUADRIL = "cadera"
COLUNA = "columna"
PERNAS = ["muslo", "pierna", "pie", "dedos_pie"]

## saída: clipe de origem, [segundo na saída, segundo na origem] e
##   "pes": os pés ficam plantados na posição da espera, o quadril quase parado (vale "giro" do giro do clipe);
##   "desloca": [para a esquerda, para a frente] em metros, para o meio dos pés cair embaixo do personagem;
##   "laco": o fim encosta no começo.
CONJUNTOS = {"bardo": {
    "harpa_acorde_c": {"de": "harpa_c", "ritmo": [[0, 1.05], [0.13, 1.2], [0.23, 1.31], [0.34, 1.43], [0.62, 1.68]], "pes": True, "giro": 0.35},
    "harpa_acorde_d": {"de": "harpa_d", "ritmo": [[0, 0.7], [0.12, 0.82], [0.2, 0.92], [0.32, 1.07], [0.45, 1.2], [0.7, 1.42]], "pes": True, "giro": 0.35},
    "harpa_acorde_e": {"de": "harpa_e", "ritmo": [[0, 0.4], [0.15, 0.62], [0.34, 0.98], [0.42, 1.1], [0.53, 1.29], [0.62, 1.42], [0.86, 1.66]], "desloca": [0.14, -0.34]},
    "harpa_toca": {"de": "harpa_feitico", "ritmo": [[0, 0.34], [1.6, 1.94]], "desloca": [-0.03, 0.35]},
    "harpa_refrao": {"de": "harpa_d", "ritmo": [[0, 0.1], [0.34, 0.5], [0.56, 0.84], [0.72, 1.04], [0.86, 1.2], [1.35, 1.53]], "pes": True, "giro": 0.45},
    "harpa_guarda": {"de": "harpa_guardar", "ritmo": [[0, 0.06], [0.3, 0.6], [0.4, 0.72], [0.62, 1.05]]},
}, "feiticos": {
    "feitico_segura": {"de": "feitico_posicao", "ritmo": [[0, 0], [0.8333, 0.8333]], "laco": True},
    "feitico_solta": {"de": "feitico_correndo", "ritmo": [[0, 0], [1.5333, 1.5333]]},
}, "escudo": {}}
## conjunto: [clipe do laço, clipe de origem, segundo da pose]. No bardo é também a pose em que os pés ficam plantados.
ESPERAS = {"bardo": ["harpa_espera", "harpa_feitico", 0.0], "escudo": ["escudo_firme", "escudo_bloqueio", 0.9]}
ESPERA = 3.2  # segundos do laço de respirar


def importar(arquivo):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=arquivo)
    novos = [o for o in bpy.data.objects if o not in antes]
    return [o for o in novos if o.type == "ARMATURE"][0], novos


def ler(arm, t):
    """Pose do clipe no segundo t: osso -> matriz no espaço do esqueleto."""
    f = arm.animation_data.action.frame_range[0] + t * FPS
    bpy.context.scene.frame_set(math.floor(f), subframe=f - math.floor(f))
    return {b.name: b.matrix.copy() for b in arm.pose.bones}


def ritmo(marcas, t):
    """Segundo da origem no segundo t da saída: curva sem tranco entre as marcas (Fritsch-Carlson)."""
    n = len(marcas)
    d = [(marcas[i + 1][1] - marcas[i][1]) / (marcas[i + 1][0] - marcas[i][0]) for i in range(n - 1)]
    m = [d[0]] + [0.0 if d[i - 1] * d[i] <= 0 else 2 * d[i - 1] * d[i] / (d[i - 1] + d[i]) for i in range(1, n - 1)] + [d[-1]]
    i = 0
    while i < n - 2 and t > marcas[i + 1][0]:
        i += 1
    h = marcas[i + 1][0] - marcas[i][0]
    s = min(max((t - marcas[i][0]) / h, 0.0), 1.0)
    return ((2 * s ** 3 - 3 * s ** 2 + 1) * marcas[i][1] + (s ** 3 - 2 * s ** 2 + s) * h * m[i]
            + (-2 * s ** 3 + 3 * s ** 2) * marcas[i + 1][1] + (s ** 3 - s ** 2) * h * m[i + 1])


class Corpo:
    def __init__(self, arm):
        self.arm = arm
        self.rest = {b.name: b.matrix_local.copy() for b in arm.data.bones}
        self.pai = {b.name: b.parent.name if b.parent else None for b in arm.data.bones}
        self.ordem = [b.name for b in arm.data.bones]  # os pais vêm antes

    def locais(self, pose):
        r = {}
        for n in self.ordem:
            p = self.pai[n]
            r[n] = (pose[p].inverted() @ pose[n]) if p else pose[n].copy()
        return r

    def globais(self, loc):
        r = {}
        for n in self.ordem:
            p = self.pai[n]
            r[n] = r[p] @ loc[n] if p else loc[n].copy()
        return r

    def descer(self, pose, loc, de):
        """Refaz os filhos de `de` depois de mudar a matriz dele."""
        mudou = {de}
        for n in self.ordem:
            if self.pai[n] in mudou:
                pose[n] = pose[self.pai[n]] @ loc[n]
                mudou.add(n)


def giro_de(m):
    return m.to_quaternion().normalized()


def com_giro(m, q):
    return Matrix.Translation(m.to_translation()) @ q.to_matrix().to_4x4()


def perna(corpo, pose, lado, alvo, q_pe, joelho):
    """Leva o tornozelo ao `alvo` dobrando o joelho para `joelho` (vetor), sem torcer a coxa."""
    coxa, canela, pe, dedos = [n + lado for n in PERNAS]
    loc = corpo.locais(pose)
    a = pose[coxa].to_translation()
    l1 = (pose[canela].to_translation() - a).length
    l2 = (pose[pe].to_translation() - pose[canela].to_translation()).length
    v = alvo - a
    d = min(max(v.length, 0.05), l1 + l2 - 0.002)
    u = v.normalized()
    x = (l1 * l1 - l2 * l2 + d * d) / (2 * d)
    h = math.sqrt(max(l1 * l1 - x * x, 0.0))
    fora = (joelho - u * joelho.dot(u)).normalized()
    j = a + u * x + fora * h
    fim = a + u * d
    for osso, filho, de, para in [(coxa, canela, a, j), (canela, pe, j, fim)]:
        atual = pose[filho].to_translation() - pose[osso].to_translation()
        q = atual.rotation_difference(para - de) @ giro_de(pose[osso])
        pose[osso] = Matrix.Translation(de) @ q.to_matrix().to_4x4()
        corpo.descer(pose, loc, osso)
    pose[pe] = com_giro(pose[pe], q_pe)
    corpo.descer(pose, loc, pe)


def plantar(corpo, pose, base, giro):
    """Pés e quadril da espera; o tronco continua virado para onde o clipe manda."""
    loc = corpo.locais(pose)
    tronco = giro_de(pose[COLUNA])
    q = giro_de(base[QUADRIL]).slerp(giro_de(pose[QUADRIL]), giro)
    p = base[QUADRIL].to_translation()
    dif = pose[QUADRIL].to_translation() - p
    p = p + Vector((dif.x * 0.25, dif.y * 0.25, max(min(dif.z, 0.0) * 0.4, -0.08) - 0.015))
    pose[QUADRIL] = Matrix.Translation(p) @ q.to_matrix().to_4x4()
    corpo.descer(pose, loc, QUADRIL)
    pose[COLUNA] = com_giro(pose[COLUNA], tronco)
    corpo.descer(pose, loc, COLUNA)
    for lado in [".L", ".R"]:
        joelho = base["pierna" + lado].to_translation() - (base["muslo" + lado].to_translation() + base["pie" + lado].to_translation()) * 0.5
        if joelho.length < 0.03:
            joelho = Vector((0, -1, 0))
        perna(corpo, pose, lado, base["pie" + lado].to_translation(), giro_de(base["pie" + lado]), joelho + Vector((0, -0.05, 0)))


def gravar(arm, nome, quadros):
    """Cria a ação `nome` com uma pose por quadro."""
    acao = bpy.data.actions.new(nome)
    acao.use_fake_user = True
    arm.animation_data.action = acao
    corpo = Corpo(arm)
    ant = {}
    for i, pose in enumerate(quadros):
        loc = corpo.locais(pose)
        for n in corpo.ordem:
            p = corpo.pai[n]
            descanso = (corpo.rest[p].inverted() @ corpo.rest[n]) if p else corpo.rest[n]
            b = descanso.inverted() @ loc[n]
            pb = arm.pose.bones[n]
            pb.rotation_mode = "QUATERNION"
            q = b.to_quaternion().normalized()
            if n in ant and ant[n].dot(q) < 0:
                q.negate()
            ant[n] = q
            pb.rotation_quaternion = q
            pb.keyframe_insert("rotation_quaternion", frame=i)
            if n == QUADRIL:
                pb.location = b.to_translation()
                pb.keyframe_insert("location", frame=i)


def espera(corpo, base):
    """Respira, balança o peso, e as mãos sobem e descem um pouco."""
    quadros = []
    n = round(ESPERA * FPS)
    for i in range(n + 1):
        u = math.tau * i / n
        pose = {k: m.copy() for k, m in base.items()}
        loc = corpo.locais(pose)
        sobe = Matrix.Translation(Vector((0.012 * math.sin(u), 0, 0.007 * math.sin(u * 2 - 0.6) - 0.012)))
        pose[QUADRIL] = sobe @ pose[QUADRIL]
        corpo.descer(pose, loc, QUADRIL)
        for osso, graus, fase in [("columna2", 1.1, 0.0), ("pecho", 1.2, 0.35), ("cabeza", -1.6, 0.5), ("brazo.L", 1.6, 0.8), ("brazo.R", 1.2, 0.9)]:
            loc = corpo.locais(pose)
            q = Quaternion((1, 0, 0), math.radians(graus) * math.sin(u * 2 - fase))
            pose[osso] = com_giro(pose[osso], q @ giro_de(pose[osso]))
            corpo.descer(pose, loc, osso)
        for lado in [".L", ".R"]:
            joelho = base["pierna" + lado].to_translation() - (base["muslo" + lado].to_translation() + base["pie" + lado].to_translation()) * 0.5
            perna(corpo, pose, lado, base["pie" + lado].to_translation(), giro_de(base["pie" + lado]), joelho + Vector((0, -0.05, 0)))
        quadros.append(pose)
    return quadros


def main():
    conjunto, pasta, saida = sys.argv[sys.argv.index("--") + 1:][:3]
    clipes = CONJUNTOS[conjunto]
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.render.fps = FPS
    fontes = {}
    laco = ESPERAS.get(conjunto)
    for f in sorted({c["de"] for c in clipes.values()} | ({laco[1]} if laco else set())):
        fontes[f], _ = importar("%s/%s.glb" % (pasta, f))
    alvo = fontes[laco[1] if laco else sorted(fontes)[0]]
    base = ler(alvo, laco[2] if laco else 0.0)
    corpo = Corpo(alvo)
    feitos = {}
    for nome, c in clipes.items():
        dur = c["ritmo"][-1][0]
        n = round(dur * FPS)
        quadros = []
        for i in range(n + 1):
            pose = ler(fontes[c["de"]], ritmo(c["ritmo"], min(i / FPS, dur)))
            if c.get("pes"):
                plantar(corpo, pose, base, c["giro"])
            if "desloca" in c:
                ir = Matrix.Translation(Vector((c["desloca"][0], -c["desloca"][1], 0)))
                pose = {k: ir @ m for k, m in pose.items()}
            quadros.append(pose)
        if c.get("laco"):
            quadros[-1] = {k: m.copy() for k, m in quadros[0].items()}
        feitos[nome] = quadros
    if laco:
        feitos[laco[0]] = espera(corpo, base)

    velhas = list(bpy.data.actions)
    for nome, quadros in feitos.items():
        gravar(alvo, nome, quadros)
    alvo.animation_data.action = None
    for a in velhas:
        bpy.data.actions.remove(a)
    bpy.ops.object.select_all(action="DESELECT")
    for o in list(bpy.data.objects):
        dono = o
        while dono.parent:
            dono = dono.parent
        if dono is not alvo and o is not alvo and alvo.parent is not dono:
            continue
        o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=saida, use_selection=True, export_animation_mode="ACTIONS", export_force_sampling=True,
            export_frame_range=False, export_optimize_animation_size=False, export_materials="NONE")
    print("feito:", saida, sorted(feitos))


main()

# O Silêncio (chefe): o dragão de sombra, em pé no ar com as asas dobradas como um manto. 19,6 m por unidade do arquivo; avança a 1,6 m/s.
# Aqui: o esqueleto (a pose do chefe de juntas_silencio.py), o manto e o sino. Os pesos são de pele macia e saem prontos da
# oficina, dentro do .glb (corpo_silencio.py): pesos_prontos lê o que veio e devolve igual, para o clipe se refazer sem reassar.
import numpy as np

_SIL = {}  # num canto só dele, como a Mãe-Lodo: juntas, giro e girar são nomes de outros também
exec(compile(open(os.path.join(_aqui, "chefes", "juntas_silencio.py"), encoding="utf-8").read(), "juntas_silencio.py", "exec"), _SIL)
M_SIL = 19.6
V_SIL = 1.6 / M_SIL
OSSOS_SIL = {n: (pai, Vector([float(v) for v in a]), Vector([float(v) for v in b])) for n, pai, a, b in _SIL["repouso_silencio"]()[1]}


def rig_silencio_novo(m, g):
    return criar_armadura([{"nome": "raiz", "cabeca": (0, 0, 0), "cauda": (0, 0.1, 0), "deforma": False}] +
                          [{"nome": n, "pai": pai, "cabeca": a, "cauda": b} for n, (pai, a, b) in OSSOS_SIL.items()])


# ---------------------------------------------------------------- pesos que já vêm no arquivo

def pesos_prontos(m):
    """Os pesos do .glb, antes de o esqueleto dele sair: (nomes, [[(grupo, peso), ...] de cada ponto])."""
    if not m.vertex_groups:
        raise SystemExit("o .glb veio sem pesos: assar de novo com tools/blender/chefes/corpo_silencio.py")
    return [g.name for g in m.vertex_groups], [[(g.group, g.weight) for g in v.groups] for v in m.data.vertices]


def devolver_pesos(m, arm, prontos):
    nomes, pesos = prontos
    grupos = [m.vertex_groups.new(name=n) for n in nomes]
    for i, lista in enumerate(pesos):
        for g, w in lista:
            grupos[g].add([i], w, 'REPLACE')
    faltam = [n for n in nomes if n not in arm.data.bones]
    m.parent = arm
    m.modifiers.new("Armature", 'ARMATURE').object = arm
    return "pesos da oficina: %d pontos%s" % (len(pesos), ", SEM OSSO %s" % faltam if faltam else "")


# ---------------------------------------------------------------- o manto
# Para onde cada osso da asa aponta e o lado de fora dela, com o manto fechado (lado "d", a partir do peito em pé). No arquivo
# a asa está aberta; o clipe vai de um para o outro.
MANTO_SIL = {
    "ombro_asa": ((.60, .72, .34), (-.3, .8, -.5)), "asa_a": ((.46, .84, .20), (-.4, .75, -.5)), "asa_b": ((.34, -.42, .84), (.75, .62, 0)), "punho": ((.16, -.80, .25), (1, .1, .1)),
    "dedo1_a": ((.02, -.24, -1), (.95, -.35, 0)), "dedo1_b": ((-.20, -.10, -1), (.95, -.35, 0)),
    "dedo2_a": ((.14, -.02, -1), (1, .05, .1)), "dedo2_b": ((-.04, -.04, -1), (1, .05, 0)),
    "dedo3_a": ((-.04, .26, -1), (.75, .65, .1)), "dedo3_b": ((-.16, .10, -1), (.75, .65, 0)),
    "dedo4": ((-.32, .06, -1), (.25, .95, 0)), "flanco": ((.10, .55, -.8), (.3, .9, 0)),
    "vela1": ((-.10, -.10, -1), (1, -.1, .1)), "vela2": ((-.12, .06, -1), (.9, .35, 0)), "vela3": ((-.26, .06, -1), (.6, .8, 0))}


def osso_da_asa(n, l):
    """asa_a, d -> asa_d_a; dedo4, d -> dedo4_d."""
    partes = n.rsplit("_", 1)
    return f"{partes[0]}_{l}_{partes[1]}" if len(partes) > 1 and partes[1] in ("a", "b") else f"{n}_{l}"


def _quadro_sil(d, fora):
    d = np.array(d, float); d /= np.linalg.norm(d)
    n = np.array(fora, float); n -= d * (n @ d); n /= np.linalg.norm(n)
    return np.stack([d, n, np.cross(d, n)], 1)


def manto_fechado():
    """{osso: quanto ele gira, a partir do peito, da asa aberta do arquivo até o manto fechado}, da raiz da asa para a ponta."""
    T = _SIL["repouso_silencio"]()[0]
    r = {}
    for l, sg in LADOS:
        for n, (d, fora) in MANTO_SIL.items():
            o = osso_da_asa(n, l)
            _, a, b = OSSOS_SIL[o]
            R = _quadro_sil(np.multiply(d, (sg, 1, 1)), np.multiply(fora, (sg, 1, 1))) @ _quadro_sil(b - a, T[o][0] @ np.array((0, 1.0, 0))).T
            r[o] = Matrix(R.tolist()).to_quaternion()
    return r


CRIATURAS["col_silencio"] = {"rig": rig_silencio_novo, "pesos_prontos": True}

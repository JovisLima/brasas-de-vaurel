# Medidas e forma da Mãe-Lodo (chefe), usadas pelo corpo (corpo_mae_lodo.py) e pelo esqueleto (rig_mae_lodo.py).
# Unidade do modelo; +x é o lado "d", -y a frente, z o alto; a origem fica no chão, entre as quatro patas.
import math
import numpy as np

ORIGEM_Y = -.13        # onde a origem do chefe cai no mascote
CABECA_MAIOR = 1.50
FRENTE_SOBE = .040     # as patas da frente crescem isto: o dorso sobe para a cabeça
RABO_CURTO = .80
PATAS_LODO = {"frente": (.1425, -.285), "tras": (.1425, .03)}   # meio do tornozelo no mascote
ABERTA = math.radians(24)   # a boca no arquivo: aberta, para a pintura de dentro sair; os clipes fecham


def suave(x, a, b):
    t = np.clip((np.asarray(x, float) - a) / (np.asarray(b) - a), 0, 1)
    return t * t * (3 - 2 * t)


def macia(x, xs, ys, folga=.02):
    """Liga os pontos (xs, ys) sem quinas."""
    g = np.linspace(xs[0] - .08, xs[-1] + .08, 1500)
    n = max(1, int(folga / (g[1] - g[0])))
    k = np.hanning(2 * n + 3); k /= k.sum()
    return np.interp(x, g, np.convolve(np.pad(np.interp(g, xs, ys), n + 1, mode="edge"), k, "valid"))


# --- o mascote anda torto: a linha do meio dele, vista de cima, da cara (y negativo) à ponta do rabo ---------------
# (a cabeça olha 23,8 graus para o lado: medido casando a cara com o reflexo dela)
_EIXO = np.array([(-.54, .0455), (-.45, .0058), (-.41, -.0118), (-.385, -.0225), (-.355, -.0275), (-.33, -.028), (.0, -.028), (.06, -.027), (.10, -.020), (.14, -.010), (.18, .004), (.22, .026),
                  (.26, .053), (.30, .084), (.33, .112), (.36, .139), (.39, .163), (.42, .180), (.45, .192), (.48, .203), (.52, .216)])
_L = np.linspace(-.54, .54, 1100)
_L = np.stack([_L, macia(_L, _EIXO[:, 0], _EIXO[:, 1])], 1)
_S = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(_L, axis=0).T))])
_S -= np.interp(0, _L[:, 0], _S)
_D = np.gradient(_L, _S, axis=0)


def de_pata(p):
    """Quanto cada ponto (já com o corpo no meio) é de uma pata, de 0 a 1."""
    x, y, z = p.T
    r = np.zeros(len(p))
    for px, py in PATAS_LODO.values():
        r = np.maximum(r, (1 - suave(np.abs(y - (py - .022)), .085, .125)) * suave(np.abs(x), .05, .08) * (1 - suave(z, .14, .215)))
    return r


def endireitar(p):
    v = np.empty((len(p), 2)); ao = np.empty(len(p))
    for i in range(0, len(p), 4096):
        q = p[i:i + 4096, [1, 0]]
        k = ((q[:, None] - _L[None]) ** 2).sum(2).argmin(1)
        d = q - _L[k]
        ao[i:i + 4096] = _S[k] + (d * _D[k]).sum(1)
        v[i:i + 4096] = np.stack([d[:, 1] * _D[k, 0] - d[:, 0] * _D[k, 1], ao[i:i + 4096]], 1)
    r = np.column_stack([v, p[:, 2]])
    y = r[:, 1]
    r[:, 1] = np.where(y > .1, .1 + (y - .1) * RABO_CURTO, y)
    reto = p + [.028, 0, 0]
    g = de_pata(reto)[:, None]   # as patas não acompanham a cabeça nem o rabo
    return r * (1 - g) + reto * g


# --- a pose do chefe: patas da frente mais altas, corcova, pescoço erguido, cabeça maior --------------------------
_Y = np.linspace(.06, -.62, 1400)      # do lombo para a cara
_T = macia(-_Y, [-.06, .0, .18, .24, .30, .345, .385, .40, .60], [0, .13, .15, .42, .62, .55, .05, -.02, -.02], .012)   # quanto a linha do corpo sobe (rad)
_P = _Y[0] - _Y[1]
_CY = np.concatenate([[0], np.cumsum(-np.cos(_T[:-1]) * _P)]) + _Y[0]
_CZ = np.concatenate([[0], np.cumsum(np.sin(_T[:-1]) * _P)])
_M = macia(-_Y, [-.06, .18, .26, .33, .38, .42, .60], [.22, .24, .275, .265, .225, .235, .235], .012)   # altura do meio do corpo no mascote


def _corpo(p):
    i = lambda v: np.interp(-p[:, 1], -_Y, v)
    t, cy, cz, m = i(_T), i(_CY), i(_CZ), i(_M)
    k = 1 + (CABECA_MAIOR - 1) * (1 - suave(p[:, 1], -.405, -.325))
    longe = np.maximum(0, -.375 - p[:, 1]) * (k - 1)      # a cabeça cresce a partir da nuca
    h = (p[:, 2] - m) * k
    frente = p[:, 1] < _Y[0]
    return np.stack([p[:, 0] * k, np.where(frente, cy - np.cos(t) * longe + np.sin(t) * h, p[:, 1]), np.where(frente, cz + np.sin(t) * longe + m + np.cos(t) * h, p[:, 2])], 1)


def _patas(p):
    r = p.copy()
    for n, (x, y) in PATAS_LODO.items():
        for s in (1, -1):
            k = (np.abs(p[:, 0] - s * x) < .095) & (np.abs(p[:, 1] - (y - .022)) < .13) & (p[:, 2] < .24)
            q = p[k]; z = q[:, 2]
            c = 1 + .16 * (1 - suave(z, .05, .09)) + .07 * (1 - suave(z, .13, .19))
            r[k] = np.stack([s * x + (q[:, 0] - s * x) * c, y + (q[:, 1] - y) * c, z * (1 + .12 * (1 - suave(z, .05, .10))) + (FRENTE_SOBE * suave(z, .045, .185) if n == "frente" else 0)], 1)
    return r


def forma(p):
    """Do mascote endireitado para o chefe."""
    g = de_pata(p)[:, None]
    r = _corpo(p) * (1 - g) + _patas(p) * g
    r[:, 2] += .034 * np.exp(-((r[:, 1] + .205) / .085) ** 2) * suave(p[:, 2], .21, .33) * np.exp(-(p[:, 0] / .12) ** 2)   # a corcova
    return r - [0, ORIGEM_Y, 0]


# --- a boca ------------------------------------------------------------------------------------------------------
LABIO_Y, LABIO_Z, LABIO_SOBE = -.4561, .2318, .139     # a linha da boca no mascote endireitado: z = LABIO_Z + LABIO_SOBE * (LABIO_Y - y)
CANTO_Y = -.428                                          # o canto da boca, idem
DOBRA = np.array([.0, -.2620, .3309])                    # eixo do queixo, no chefe: em cima da linha da boca
_F = np.array([-1, .1190]) / math.hypot(1, .1190)        # para onde a boca aponta no chefe (y, z)
CANTO_R = .040                                           # do eixo ao canto da boca


def do_queixo(p, lado=0):
    """Peso do queixo em cada ponto, com a boca fechada: gira em leque em volta da dobradiça. lado: 1 é o lábio de baixo, -1 o de cima."""
    v = p[:, 1:] - DOBRA[1:]
    r = np.hypot(*v.T)
    a = np.arctan2(-(v[:, 1] * -_F[0] + v[:, 0] * _F[1]), v @ _F) + lado * math.radians(1.2)     # 0 na linha da boca, positivo para baixo
    d = np.radians(1 + 27 * (1 - suave(r, CANTO_R * .45, CANTO_R)))
    return suave(a, -d, d) * (1 - suave(a, np.radians(60), np.radians(128))) * (1 - suave(r, .20, .26))


def abrir(p, w, quanto=ABERTA):
    """Baixa o queixo: cada ponto gira em volta da dobradiça conforme o peso dele."""
    a = np.asarray(w) * quanto
    y, z = p[:, 1] - DOBRA[1], p[:, 2] - DOBRA[2]
    return np.stack([p[:, 0], DOBRA[1] + y * np.cos(a) - z * np.sin(a), DOBRA[2] + y * np.sin(a) + z * np.cos(a)], 1)


# --- de que osso é cada ponto (a segunda UV do corpo: número e valor) ---------------------------------------------
# corpo: pelo lugar; pele_queixo: valor = peso do queixo, o resto é do corpo; cabeca e mandibula: presos; bolsa_*: valor = quanto a
# seiva manda, o resto é do corpo; daí em diante, musgo que pende: valor = quanto o ponto está abaixo de onde o fio nasce, em FIO_MAX
PECAS_LODO = ["corpo", "pele_queixo", "cabeca", "mandibula", "bolsa_1", "bolsa_2", "bolsa_3", "barba", "coroa_d", "coroa_e", "gola_d", "gola_e", "flanco_d", "flanco_e", "rabo_a", "rabo_b", "rabo_c"]
FIO_MAX = .30

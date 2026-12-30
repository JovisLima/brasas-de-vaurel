"""Monta os três vídeos curtos de divulgação (15 s, 1080x1920, 60 quadros por segundo), em português e em inglês, com as tomadas
de tests/videos_divulgacao.tscn, o som do jogo e o texto.
  python3 tools/divulgacao/montar.py <pasta das tomadas> <pasta de saída> [chega portao brasa] [pt en] [som] [quadros=0,1.5,3]
Sem nomes, monta todos nas duas línguas. `quadros=` só salva esses instantes em .jpg, para conferir o texto; `som` só o .wav.
Cada corte cai numa batida da música. Precisa de numpy, Pillow e ffmpeg."""
import os
import subprocess
import sys

import numpy as np

sys.dont_write_bytecode = True  # não deixa __pycache__ na pasta do jogo
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import imagem as I
import som as S
from imagem import BRASA, FPS, Texto, Tomada

TITULO = {"pt": "SOLO OU COOP ATÉ 6 JOGADORES", "en": "SOLO OR CO-OP UP TO 6 PLAYERS"}
AVISO = {"pt": "EM DESENVOLVIMENTO PARA PC", "en": "IN DEVELOPMENT FOR PC"}
# um tico mais de cor e contraste, porque a compressão das redes tira os dois, sem fechar as sombras da noite
COR = "scale=out_color_matrix=bt709:out_range=tv,format=yuv444p,eq=contrast=1.06:saturation=1.10:gamma=1.05,format=yuv420p"


class Video:
    """Os cortes, em batidas da música, e o que acontece por cima deles, em segundos."""

    def __init__(self, pasta, nome, batida):
        self.pasta, self.nome, self.batida = pasta, nome, batida
        self.cortes, self.textos, self.golpes, self.claroes, self.ceu = [], [], [], [], []
        self.b = 0.0
        self.titulo = None

    def tomada(self, nome):
        return Tomada(self.pasta, nome)

    def corta(self, tomada, de, batidas, para=None):
        """Põe mais `batidas` da `tomada`, a partir de `de` s dela. Se faltarem quadros no fim, a imagem para por eles no
        instante `para` (a pancada que congela por um piscar). Devolve (hora em que entra, função que põe na linha do tempo um
        instante da tomada, até essa parada)."""
        q0 = round(self.b * self.batida * FPS)
        self.b += batidas
        q1 = round(self.b * self.batida * FPS)
        d0 = round(max(de, 0.0) * FPS)
        falta = max(d0 + q1 - q0 - round(tomada.dur * FPS), 0)
        if falta and para is None:
            print("  %s: faltam %d quadros no fim" % (tomada.nome, falta))
            falta = 0
        kp = round((para or 0.0) * FPS) + 1
        self.cortes.append((q0, q1, tomada, lambda i: d0 + i if d0 + i <= kp else max(kp, d0 + i - falta)))
        return q0 / FPS, lambda t: (q0 - d0) / FPS + t

    @property
    def dura(self):
        return self.cortes[-1][1] / FPS

    def quadro(self, i):
        t = i / FPS
        q0, _q1, tomada, qual = next(c for c in self.cortes if c[0] <= i < c[1])
        im = tomada.em(qual(i - q0) / FPS)
        im = I.aproxima(im, 1.0 + sum(I.baque(t, g, f, 0.11) for g, f in self.golpes))
        I.escurece(im, I.CANTOS)
        I.escurece(im, I.CEU, max([I.suave((t - a) / 0.12 + 1) * (1 - I.suave((t - b) / 0.3)) * k for a, b, k in self.ceu], default=0.0))
        I.clarao(im, sum(I.baque(t, g, f, d) for g, f, d in self.claroes))
        for q in self.textos:
            q.pinta(im, t)
        if self.titulo is not None:
            self._pinta_titulo(im, t)
        return im

    def fecho(self, lingua, batidas, antes=0.05):
        """O mesmo fim nos três: o sino do jogo toca e, com a primeira badalada, vem o nome."""
        q = self.tomada("0_sino")
        toque = q.quando("sino_gongo")
        t0, h = self.corta(q, toque - antes, batidas)
        self.titulo = (h(toque), I.letreiro(), I.letras(TITULO[lingua], I.cabe(TITULO[lingua], 44, 760, 700, 0.05), espaco=0.05, peso=700),
                       I.letras(AVISO[lingua], I.cabe(AVISO[lingua], 34, 700, 600, 0.08), espaco=0.08, peso=600))
        return t0, h(toque), h(q.quando("sino_gongo", 1))

    def _pinta_titulo(self, im, t):
        t0, nome, linha, aviso = self.titulo
        if t < t0:
            return
        k = t - t0
        I.escurece(im, I.FECHO, I.suave(k / 0.3))
        I.cola(im, nome, I.MEIO, 1178, 1.0 + 0.1 * (1 - min(k / 0.35, 1.0)) ** 3 + 0.012 * k, I.suave(k / 0.12))
        I.cola(im, linha, I.MEIO, 1392, 1.0, I.suave((k - 0.75) / 0.35))
        I.cola(im, aviso, I.MEIO, 1456, 1.0, 0.86 * I.suave((k - 1.15) / 0.35))


def companheiros(m, q, h, de, ate, vol=-12):
    """Os golpes de quem luta junto, baixinho, na hora em que cada um acertou."""
    for k, e in enumerate(q.eventos):
        nome = e.get("som", "")[:-4]
        if nome.startswith(("impacto_pesado", "mg_onda_sal", "mg_respingo")) and de <= h(e["t"]) < ate:
            m.toca(S.som(nome), h(e["t"]), vol, 0.45 * (-1) ** k, sala=0.25)


def badaladas(m, toque, outra):
    """O sino do fecho: o grande, uma vez de perto e outra mais longe."""
    m.toca(S.sino(), toque, -2.5, sala=0.35)
    m.toca(S.tom(S.som("sino_gongo"), 0.55), toque, -13, sala=0.3)
    m.toca(S.sino(dura=4.5), outra, -10, sala=0.45)


# ------------------------------------------------------------------ 1: um colosso está vindo

CHEGA = {"pt": (["UM COLOSSO", "ESTÁ VINDO."], ["VOCÊ TEM ATÉ", "O ANOITECER"], ["PARA SALVAR", "O ÚLTIMO SINO."]),
         "en": (["A COLOSSUS", "IS COMING."], ["YOU HAVE UNTIL", "NIGHTFALL"], ["TO SAVE", "THE LAST BELL."])}


def chega(pasta, lingua):
    B = 0.375
    v = Video(pasta, "chega", B)
    m = S.Mesa(15.0)
    uma, duas, tres = CHEGA[lingua]

    # o pé desce ao lado da câmera
    q = v.tomada("1_pe")
    p0, p1 = q.quando("colosso_passo"), q.quando("colosso_passo", 1)
    t, h = v.corta(q, p1 - 4 * B, 5, para=p1)
    m.toca(S.passo(1), max(h(p0), 0.0), -4, -0.2, sala=0.25)
    m.toca(S.trompa(), 0.0, -5, sala=0.35)
    m.toca(S.tom(S.som("colosso_2"), 0.42), 0.12, -8, sala=0.5)
    m.toca(S.passo(2, 1.25), h(p1), 0, 0.25, sala=0.35)
    m.toca(S.entulho(0.9, 16, 3), h(p1) + 0.05, -10, 0.2, sala=0.3)
    m.toca(S.vento(8.4), 0.0, -15, canal="fundo")
    v.textos.append(Texto(uma, [-1.0, -1.0], 4 * B - 0.14))
    v.golpes.append((h(p1), 0.03))

    # de costas, na beira do mar: as lajes sobem da água
    q = v.tomada("1_mar")
    p0 = q.quando("colosso_passo")
    t, h = v.corta(q, p0 - 2 * B, 6)
    m.toca(S.passo(3), h(p0), -3.5, sala=0.4)
    for i, e in enumerate(x["t"] for x in q.eventos if x.get("som", "").startswith("eco_rocha")):
        if h(e) > t - 0.2:
            m.toca(S.faixa(S.tom(S.som("mg_muralha"), 0.8), 60, 2600), h(e) - 0.2, -13, -0.3 + 0.3 * i, sala=0.35)
            m.toca(S.tom(S.som("mg_onda_sal"), 0.7), h(e), -14, 0.3 - 0.3 * i, sala=0.35)
    mar = S.faixa(S.som("amb_chuva"), 200, 2400)[:int(2.6 * S.SR)]
    m.toca(S.rampa(mar, 0.25, 0.4), t - 0.1, -6, canal="fundo")
    texto = t + 0.02

    # a torre sobe
    q = v.tomada("1_torre")
    t, h = v.corta(q, 0.0, 3)
    for k, (nome, vol) in enumerate([("madeira_2", -5), ("madeira_1", -7), ("madeira_3", -8), ("forja", -10), ("madeira_2", -9)]):
        m.toca(S.tom(S.som(nome), 0.8 + 0.07 * k), t + 0.13 + 0.15 * k, vol, 0.25, sala=0.18)
    m.toca(S.som("mg_corte_brasa"), t - 0.2, -10, 0.25, sala=0.2)
    m.toca(S.passo(1), h(q.quando("colosso_passo")), -10, -0.2, sala=0.5)

    # o portão fecha
    q = v.tomada("1_fecha")
    bate = q.quando("portao_bate")
    t, h = v.corta(q, bate - 2 * B, 3)
    range_ = S.faixa(S.tom(S.som("portao_abre"), 0.6), 90, 4200)
    for k in range(3):
        m.toca(range_, h(q.quando("portao_abre")) + 0.17 * k, -7 + k, sala=0.15)
    m.toca(S.tom(S.som("portao_golpe"), 0.72), h(bate), -1.5, sala=0.3)
    m.toca(S.quente(S.grave(110, 45, 0.8, 0.16), 2.2), h(bate), -7)
    v.golpes.append((h(bate), 0.018))
    v.textos.append(Texto(duas, [texto, texto + 2 * B], t + 3 * B - 0.16))

    # os quatro na ponte
    q = v.tomada("1_ponte")
    p0 = q.quando("colosso_passo")
    t, h = v.corta(q, p0 - 3 * B, 5)
    m.toca(S.passo(2), h(p0), -2.5, sala=0.45)
    m.toca(S.som("pano"), t + 0.2, -16, -0.3)
    v.textos.append(Texto(tres, [t + 0.02, t + 2 * B], t + 5 * B - 0.16))
    v.ceu.append((0.0, t + 5 * B - 0.1, 1.0))
    m.toca(S.subida(1.1), t + 5 * B - 1.1, -9)

    # a luta
    q = v.tomada("1_luta")
    soco = q.quando("soco")
    t, h = v.corta(q, soco - B, 4)
    m.toca(S.som("golpe_2"), h(soco) - 0.16, -8, -0.2)
    m.toca(S.pancada(1), h(soco), 0, 0.1, sala=0.3)
    m.toca(S.entulho(1.0, 26, 4), h(soco) + 0.05, -8, sala=0.25)
    m.toca(S.pancada(2, 0.6), h(soco) + 0.7, -7, sala=0.4)
    m.toca(S.tom(S.som("colosso_1"), 0.5), t, -8, sala=0.4)
    companheiros(m, q, h, t, t + 4 * B)
    v.golpes.append((h(soco), 0.035))

    # o golpe supremo e o punho na câmera
    q = v.tomada("1_suprema")
    fogo, punho = q.quando("suprema"), q.quando("soco")
    t, h = v.corta(q, fogo - 2 * B, 4)
    m.toca(S.subida(0.6, 300, 7000, 9), h(fogo) - 0.6, -10)
    m.toca(S.som("mg_explosao_brasa"), h(fogo) - 0.19, -1.5, sala=0.3)
    m.toca(S.som("mg_critico"), h(fogo) - 0.15, -9, sala=0.3)
    m.toca(S.pancada(3), h(punho), 0, sala=0.4)
    m.toca(S.entulho(0.8, 24, 6), h(punho), -9, sala=0.3)
    companheiros(m, q, h, t, h(fogo) - 0.1)
    v.golpes += [(h(fogo), 0.03), (h(punho), 0.05)]
    v.claroes.append((h(fogo), 0.22, 0.05))

    # o sino
    t, toque, outra = v.fecho(lingua, 10)
    v.claroes.append((t, 0.55, 0.07))
    badaladas(m, toque, outra)
    m.toca(S.pancada(1), t, -4, sala=0.6)

    musica = S.som("musica/colosso_eco")
    a = int((18.0 - 22 * B) * S.SR)  # a parte forte da música (18 s) entra com a luta (batida 22)
    vira = 22 * B
    m.toca(S.rampa(musica[a:a + int(vira * S.SR)], 0.01, 0.004), 0.0, 1.5, canal="musica")
    m.toca(S.rampa(musica[a + int(vira * S.SR):a + int((t + 0.5) * S.SR)], 0.002, 0.45), vira, -1.0, canal="musica")
    m.toca(S.rampa(musica[a + int((t - 0.05) * S.SR):a + int((t + 0.35) * S.SR)], 0.02, 0.2), t - 0.05, -9, canal="musica", sala=0.9)
    return v, m


# ------------------------------------------------------------------ 2: quantos golpes o portão aguenta?

PORTAO = {"pt": (["QUANTOS GOLPES", "O PORTÃO AGUENTA?"], ["AGORA É", "COM VOCÊ."],
                 ["ECO-DE-PEDRA", "CARAPAÇU", "O TECELÃO DE CINZA", "MÃE-LODO", "ARAUTO DE FERRUGEM", "SENTINELA DO SINO VELHO", "O SILÊNCIO"]),
          "en": (["HOW MANY HITS", "CAN THE GATE TAKE?"], ["NOW IT'S", "UP TO YOU."],
                 ["STONE ECHO", "CARAPAÇU", "THE ASH WEAVER", "MUDMOTHER", "RUST HERALD", "SENTINEL OF THE OLD BELL", "THE SILENCE"])}


def portao(pasta, lingua):
    B = 60.0 / 130.0
    v = Video(pasta, "portao", B)
    m = S.Mesa(15.0)
    pergunta, voce, nomes = PORTAO[lingua]
    fim = 12 * B
    v.textos.append(Texto(pergunta, [-1.0, -1.0], fim + B - 0.02, tam=62))
    v.ceu.append((0.0, fim + 0.5, 1.0))
    roncos = [("colosso_1", 0.55), ("colosso_3", 0.6), ("monstro_5", 0.7), ("lodo_3", 0.35), ("bruto_1", 0.5), ("colosso_2", 0.5)]
    for i in range(6):
        q = v.tomada("2_%d" % (i + 1))
        bate = q.quando("golpe")
        t, h = v.corta(q, bate - B, 2)
        g = h(bate)
        v.golpes.append((g, 0.02 + 0.004 * i))
        m.toca(S.tom(S.som("golpe_%d" % (i % 3 + 1)), 0.5), g - 0.2, -8)
        m.toca(S.pancada(i), g, -1.5 + 0.25 * i, sala=0.22)
        m.toca(S.tom(S.som("portao_golpe"), 0.7 + 0.04 * (i % 3)), g, -3, sala=0.2)
        m.toca(S.entulho(0.35, 6 + 2 * i, 40 + i), g + 0.04, -12 + i * 0.6, sala=0.2)
        m.toca(S.tom(S.som(roncos[i][0]), roncos[i][1]), t + 0.02, -10, sala=0.35)
        v.textos.append(_conta(i + 1, g, t + 2 * B - 0.02))
        v.textos.append(_nome(nomes[i], t if i else -1.0, t + 2 * B))  # o primeiro já está no quadro que vira capa

    # o sétimo
    q = v.tomada("2_cai")
    bate = q.quando("golpe")
    t, h = v.corta(q, bate - B, 9)
    g = h(bate)
    v.textos.append(_nome(nomes[6], t, g + 1.26))
    v.textos.append(_conta(7, g, g + 1.1))
    v.golpes.append((g, 0.06))  # sem clarão: o relâmpago da tomada já pisca duas vezes logo antes
    m.toca(S.tom(S.som("golpe_1"), 0.4), g - 0.25, -6)
    m.toca(S.subida(0.55, 150, 4000, 13), g - 0.55, -9)
    m.toca(S.pancada(7), g, 2.5, sala=0.5)
    m.toca(S.tom(S.som("mg_explosao_brasa"), 0.7), g - 0.27, -2, sala=0.4)
    m.toca(S.tom(S.entulho(1.5, 60, 50, 0.4, 0.9), 0.62), g + 0.08, -4, sala=0.45)
    m.toca(S.tom(S.entulho(1.1, 34, 51, 0.4, 0.8), 0.6), g + 0.9, -9, sala=0.5)
    m.toca(S.trovao(), g + 0.1, -9, sala=0.5)
    m.toca(S.rampa(S.tom(S.som("silencio_baque"), 0.8), 0, 0.3), g + 1.55, -4, sala=0.4)
    m.toca(S.tom(S.som("colosso_2"), 0.36), g + 2.05, -3, sala=0.6)
    m.toca(S.trompa(46.25, 2.8, 0.8), g + 1.9, -4, sala=0.5)
    for k in (6, 8):
        m.toca(S.quente(S.grave(150, 58, 0.9, 0.16), 3.0), t + k * B, -9, sala=0.4)

    # quem ficou
    q = v.tomada("2_voce")
    raio = 0.7
    t, h = v.corta(q, raio - B, 5)
    m.toca(S.trovao(), h(raio), -4.5, sala=0.3)
    v.textos.append(Texto(voce, [t + 0.03, t + 2 * B], t + 5 * B - 0.16))
    v.ceu.append((t, t + 5 * B - 0.1, 0.8))
    for k in (0, 2, 4):
        m.toca(S.quente(S.grave(150, 58, 0.9, 0.16), 3.0), t + k * B, -5, sala=0.35)

    t, toque, outra = v.fecho(lingua, (15.0 - t) / B - 5)
    badaladas(m, toque, outra)
    v.claroes.append((t, 0.4, 0.07))

    chuva = S.som("amb_chuva")
    m.toca(S.rampa(chuva[:int((t - fim + 0.8) * S.SR)], 0.1, 0.9), fim, -5, canal="fundo")
    # o tambor começa no ponto em que os toques mais fortes dele caem nas pancadas 1, 3, 5 e 7
    tambor = S.som("musica/tambores")[int(1.135 * S.SR):]
    tambor = S.rampa(tambor[:int((fim + B) * S.SR)], 0.004, 0.05)
    m.toca(tambor + 1.6 * S.faixa(tambor, 500, 6000), 0.0, -2.0, canal="musica", sala=0.12)
    return v, m


def _conta(n, de, ate):
    """O número do golpe: maior e mais vermelho a cada um."""
    k = (n - 1) / 6.0
    cor = tuple(tuple(int(a * (1 - k) + b * k) for a, b in zip(c, d)) for c, d in zip(BRASA, ((255, 150, 96), (214, 36, 22))))
    return Texto([str(n)], [de], ate, y=364, tam=178 + 12 * n, cores=cor, baque=0.45 + 0.05 * n)


def _nome(nome, de, ate):
    """O nome do colosso, pequeno, embaixo do número."""
    q = Texto([], [de], ate - 0.16, baque=0.0)  # some antes do corte: o próximo entra no mesmo lugar
    q.linhas = [(I.letras(nome, I.cabe(nome, 44, 760, 750, 0.05), espaco=0.05, peso=750), 618)]
    return q


# ------------------------------------------------------------------ 3: só uma chuvinha de brasa

BRASAS = {"pt": (["TUDO SOB CONTROLE", "NA VILA."], ["SÓ UMA CHUVINHA", "DE BRASA."], ["TODO MUNDO", "COM BALDE."], ["E O COLOSSO NEM", "CHEGOU AINDA."], ["CHEGOU."]),
          "en": (["EVERYTHING'S", "UNDER CONTROL."], ["JUST A LIGHT", "EMBER SHOWER."], ["EVERYBODY", "GRAB A BUCKET."], ["AND THE COLOSSUS", "ISN'T EVEN HERE YET."], ["NEVER MIND."])}


def brasa(pasta, lingua):
    B = 0.3293  # um oitavo do compasso de vila.ogg
    v = Video(pasta, "brasa", B)
    m = S.Mesa(15.0)
    pipa, chuva, balde, nem, veio = BRASAS[lingua]
    abafa = lambda x: S.faixa(x, None, 1500)

    q = v.tomada("3_pipa")
    t, h = v.corta(q, 0.0, 8)
    v.textos.append(Texto(pipa, [-1.0, 2 * B], t + 8 * B - 0.14, tam=88))
    for k, e in enumerate([1.3, 1.7, 2.2, 2.5]):
        m.toca(abafa(S.pancada(k)), e, -12, 0.4 - 0.25 * k, sala=0.5)

    q = v.tomada("3_brasa")
    t, h = v.corta(q, 0.0, 8)
    v.textos.append(Texto(chuva, [t + 0.02, t + 2 * B], t + 8 * B - 0.14, tam=88))
    m.toca(S.tom(S.som("madeira_2"), 0.8), h(0.62), -4, 0.1, sala=0.2)  # a primeira fura o telhado e estoura lá dentro
    for e, vol, lado in [(0.72, -2, 0.1), (1.12, -13, -0.3), (1.45, -6, 0.5), (1.8, -7, -0.5), (2.2, 0, -0.2), (2.4, -12, 0.3)]:
        m.toca(S.pancada(int(e * 10)) if vol > -10 else abafa(S.pancada(int(e * 10))), h(e), vol, lado, sala=0.3)
        if vol > -10:
            m.toca(S.som("mg_corte_brasa"), h(e) - 0.35, vol - 7, lado, sala=0.2)
            v.golpes.append((h(e), 0.012 if vol < -3 else 0.03))

    q = v.tomada("3_balde")
    agua = q.quando("agua")
    t, h = v.corta(q, agua + 0.42 - 8 * B, 8)
    v.textos.append(Texto(balde, [t + 0.02, t + 2 * B], h(agua) + 0.02, tam=88))
    for k in range(9):
        m.toca(S.som("passo_pedra_%d" % (k % 6 + 1)), t + 0.1 + 0.23 * k, -14 + 0.8 * k, 0.5 - 0.06 * k)
    m.toca(S.som("agua"), h(agua) - 0.02, -1, sala=0.15)
    m.toca(S.som("mg_respingo_1"), h(agua) + 0.05, -4, sala=0.15)
    m.toca(S.chiado(1.4, 1800, 9000, 0.05, 0.4, 14), h(agua) + 0.2, -11, sala=0.2)

    q = v.tomada("3_aranha")
    ergue = q.quando("ergue")
    t, h = v.corta(q, 0.0, 10)
    v.textos.append(Texto(nem, [t + 0.02, t + B], h(ergue) - 0.1, tam=80))
    v.textos.append(Texto(veio, [h(ergue) + 0.32], t + 10 * B - 0.14, tam=124, cores=BRASA, baque=0.35))
    v.golpes.append((h(ergue), 0.03))
    v.ceu.append((0.0, t + 10 * B - 0.1, 0.85))
    para = h(ergue) - 0.12
    m.toca(S.pancada(2), h(ergue), 0.5, sala=0.5)
    m.toca(S.tom(S.som("monstro_4"), 0.5), h(ergue) + 0.1, -4, sala=0.6)
    m.toca(S.tom(S.som("monstro_2"), 0.42), h(ergue) + 0.32, -5, 0.2, sala=0.6)
    m.toca(S.trompa(58.27, 2.4), h(ergue) + 0.3, -3, sala=0.4)
    for k in range(5):
        m.toca(S.tom(S.som("madeira_%d" % (k % 3 + 1)), 0.55), h(ergue) + 0.5 + 0.27 * k, -13, (-1) ** k * 0.4, sala=0.4)

    fogo = S.som("amb_fogo")
    m.toca(S.rampa(S.laco(fogo, t + 10 * B + 0.4), 0.02, 0.5), 0.0, -5, canal="fundo")
    t, toque, outra = v.fecho(lingua, 15.0 / B - 34)
    badaladas(m, toque, outra)
    v.claroes.append((t, 0.4, 0.07))
    vila = S.som("musica/vila")[int(0.08 * S.SR):].copy()
    vila[:int(0.62 * S.SR)] *= S.db(6)  # os primeiros toques são quase um sussurro
    m.toca(S.para_disco(vila, para), 0.0, -4, canal="musica")
    return v, m


# ------------------------------------------------------------------ saída

# o YouTube sugere o nome do arquivo como título
ARQUIVO = {"chega": {"pt": "1-um-colosso-esta-vindo", "en": "1-a-colossus-is-coming"},
           "portao": {"pt": "2-quantos-golpes-o-portao-aguenta", "en": "2-how-many-hits-can-the-gate-take"},
           "brasa": {"pt": "3-so-uma-chuvinha-de-brasa", "en": "3-just-a-light-ember-shower"}}


def filma(v, m, sai):
    wav = sai[:-4] + ".wav"
    S.grava(m, wav)
    n = round(v.dura * FPS)
    ff = subprocess.Popen(["ffmpeg", "-v", "error", "-y", "-f", "rawvideo", "-pix_fmt", "rgb24", "-s", "1080x1920", "-r", str(FPS), "-i", "-", "-i", wav,
                           "-vf", COR, "-c:v", "libx264", "-preset", "slow", "-crf", "17", "-aq-mode", "3", "-maxrate", "24M", "-bufsize", "48M",
                           "-profile:v", "high", "-level", "4.2", "-refs", "4", "-g", "60",
                           "-colorspace", "bt709", "-color_primaries", "bt709", "-color_trc", "bt709",
                           # com menos de 320k o AAC passa do pico que a mesa segurou
                           "-c:a", "aac", "-b:a", "320k", "-ar", "48000", "-shortest", "-movflags", "+faststart", sai], stdin=subprocess.PIPE)
    for i in range(n):
        ff.stdin.write(v.quadro(i).tobytes())
    ff.stdin.close()
    if ff.wait() != 0:
        raise SystemExit("o ffmpeg parou em " + sai)
    os.remove(wav)
    print("%s: %d quadros, %.1f MB, %.1f LUFS, pico %.1f dBTP" % (sai, n, os.path.getsize(sai) / 1e6, *S.mede(sai)))


def principal(args):
    pasta, saida, resto = args[0], args[1], args[2:]
    os.makedirs(saida, exist_ok=True)
    videos = [f for f in (chega, portao, brasa) if f.__name__ in resto] or [chega, portao, brasa]
    linguas = [k for k in ("pt", "en") if k in resto] or ["pt", "en"]
    horas = [[float(x) for x in a[8:].split(",")] for a in resto if a.startswith("quadros=")]
    for f in videos:
        for lg in linguas:
            v, m = f(pasta, lg)
            sai = os.path.join(saida, "vaurel-%s-%s.mp4" % (ARQUIVO[f.__name__][lg], lg))
            if horas:
                for t in horas[0]:
                    v.quadro(round(t * FPS)).save(sai[:-4] + "-%05.2f.jpg" % t, quality=92)
                continue
            som = m.fecha()
            if "som" in resto:
                S.grava(som, sai[:-4] + ".wav")
                print(sai[:-4] + ".wav: %.1f LUFS, pico %.1f dBTP" % S.mede(sai[:-4] + ".wav"))
            else:
                filma(v, som, sai)


if __name__ == "__main__":
    principal(sys.argv[1:])

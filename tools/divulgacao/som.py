"""Mesa de som dos vídeos curtos: junta as músicas e os efeitos do jogo e nivela para as redes (-14 LUFS, pico de -1 dBTP).
Só entram sons de domínio público (CC0, ver CREDITOS.md em assets/sons e assets/musica) e os feitos por conta aqui: os que
vieram de geradores (ElevenLabs e Mirelo) ficam de fora até o uso comercial deles estar confirmado. Usado por montar.py."""
import functools
import os
import re
import subprocess
import tempfile

import numpy as np

SR = 48000
RAIZ = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
GERADOS = ("el_", "hab_", "carga", "chiado", "acende", "arco_", "flecha_fogo", "porta_", "bate_porta", "orbe_", "portal_", "trovao",
           "raio_cai", "gelo_brota", "fogo_brota", "agua_onda", "agua_jorro", "terra_brota", "sombra_brota", "colosso_passo",
           "eco_", "sentinela_", "carapacu_", "tecelao_", "arauto_", "mae_lodo_", "silencio_v", "silencio_c", "silencio_f", "silencio_m")


@functools.lru_cache(None)
def som(nome):
    """assets/sons/<nome>.ogg (ou musica/<nome>) em estéreo."""
    if nome.startswith(GERADOS):
        raise SystemExit("som de gerador, com uso comercial por confirmar: " + nome)
    arq = os.path.join(RAIZ, "assets", nome + ".ogg" if "/" in nome else "sons/" + nome + ".ogg")
    r = subprocess.run(["ffmpeg", "-v", "error", "-i", arq, "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"], capture_output=True, check=True)
    return np.frombuffer(r.stdout, np.float32).reshape(-1, 2).astype(np.float64)


def db(v):
    return 10.0 ** (v / 20.0)


def tempo(dura):
    return np.arange(int(dura * SR)) / SR


def dois(x):
    return x if x.ndim == 2 else np.stack([x, x], 1)


def tom(x, k):
    """Mais grave e mais lento (k < 1) ou mais agudo e mais curto (k > 1)."""
    if abs(k - 1.0) < 1e-4:
        return x
    x = dois(x)
    p = np.arange(int((len(x) - 2) / k)) * k
    i = p.astype(int)
    f = (p - i)[:, None]
    return x[i] * (1 - f) + x[i + 1] * f


def faixa(x, de=None, ate=None, ordem=4):
    """Deixa passar só de `de` a `ate` Hz."""
    x = dois(x)
    n = len(x) + SR // 4
    F = np.fft.rfft(x, n, axis=0)
    f = np.fft.rfftfreq(n, 1 / SR)
    g = np.ones_like(f)
    if de:
        g *= 1.0 / np.sqrt(1.0 + (de / np.maximum(f, 1e-3)) ** ordem)
    if ate:
        g *= 1.0 / np.sqrt(1.0 + (f / ate) ** ordem)
    return np.fft.irfft(F * g[:, None], n, axis=0)[:len(x)]


def rampa(x, entra=0.0, sai=0.0):
    x = dois(x).copy()
    a, b = min(int(entra * SR), len(x)), min(int(sai * SR), len(x))
    if a:
        x[:a] *= np.linspace(0, 1, a)[:, None] ** 1.5
    if b:
        x[-b:] *= np.linspace(1, 0, b)[:, None] ** 1.5
    return x


def laco(x, dura, cruza=0.3):
    """Repete um som de fundo até dar `dura` s, uma volta entrando por baixo da outra."""
    n, c = int(dura * SR), int(cruza * SR)
    volta = rampa(x, cruza, cruza) if len(x) > 2 * c else x
    sai = np.zeros((n + len(x), 2))
    for i in range(0, n, len(x) - c):
        sai[i:i + len(x)] += volta
    sai[:c] = x[:c]
    return sai[:n]


def quente(x, k):
    """Satura de leve: o grave ganha harmônicos e continua aparecendo no alto-falante do celular."""
    return np.tanh(x * k) / np.tanh(k)


# ------------------------------------------------------------------ feitos por conta

def dado(semente):
    return np.random.default_rng(semente)


def grave(f0, f1, dura, cai):
    """Nota grave que desce: o corpo de toda pancada."""
    t = tempo(dura)
    f = f1 + (f0 - f1) * np.exp(-t / (cai * 0.45))
    return np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-t / cai) * np.minimum(t / 0.004, 1.0)


def chiado(dura, de, ate, sobe, cai, semente=1):
    """Ruído entre duas frequências, que sobe em `sobe` s e cai em `cai` s."""
    t = tempo(dura)
    x = faixa(dado(semente).normal(0, 0.3, (len(t), 2)), de, ate)
    env = np.minimum(t / max(sobe, 1e-4), 1.0) ** 1.5 * np.exp(-np.maximum(t - sobe, 0) / cai)
    return x * env[:, None] / (np.abs(x).max() + 1e-9)


def vento(dura, semente=17):
    """Vento de descampado: sopro que engorda e afina devagar."""
    t = tempo(dura)
    x = dado(semente).normal(0, 0.3, (len(t), 2))
    k = 0.5 + 0.5 * np.sin(2 * np.pi * t / 5.3 + 1.0) * np.cos(2 * np.pi * t / 3.1)
    x = faixa(x, 160, 420) * (1 - k)[:, None] + faixa(x, 380, 1100) * (0.6 * k)[:, None]
    return rampa(x / np.abs(x).max(), 0.25, 0.8)


def subida(dura, de=200.0, ate=5000.0, semente=5):
    """Vento que cresce até a pancada: o filtro abre enquanto o volume sobe, e para de uma vez."""
    t = tempo(dura)
    k = t / dura
    x = dado(semente).normal(0, 0.3, (len(t), 2))
    sai = np.zeros_like(x)
    cortes = np.geomspace(de, ate, 6)
    for i, c in enumerate(cortes):
        peso = np.exp(-((k * 5 - i) / 0.9) ** 2)
        sai += faixa(x, c * 0.6, c * 1.5) * peso[:, None]
    sai *= (k ** 2.2)[:, None]
    return rampa(sai / np.abs(sai).max(), 0, 0.012)


def sino(f=164.81, dura=6.5):
    """O Sino-Brasa. As vozes de um sino de verdade (a grave, a nota, a terça menor, a quinta, a oitava e as de cima), cada
    uma com uma sombra um fio desafinada, que é o que faz o som ondular enquanto morre."""
    t = tempo(dura)
    d = dado(77)
    x = np.zeros((len(t), 2))
    for razao, amp, cai in [(0.5, 0.42, 4.2), (1.0, 0.72, 3.2), (1.19, 0.6, 2.6), (1.5, 0.34, 1.7), (2.0, 1.0, 2.1), (2.51, 0.42, 1.2),
                            (3.01, 0.6, 1.1), (4.1, 0.5, 0.75), (5.38, 0.34, 0.45), (6.75, 0.24, 0.3), (8.2, 0.16, 0.2)]:
        v = np.sin(2 * np.pi * f * razao * t + d.uniform(0, 6.28))
        s = np.sin(2 * np.pi * (f * razao + d.uniform(0.5, 1.3)) * t + d.uniform(0, 6.28))
        e = amp * np.exp(-t / cai)
        x[:, 0] += (v + 0.42 * s) * e
        x[:, 1] += (v - 0.42 * s) * e
    x *= np.minimum(t / 0.003, 1.0)[:, None]
    x /= np.abs(x).max()
    # o badalo no bronze
    bate = chiado(0.12, 900, 5200, 0.0006, 0.02, 8) * 0.6
    x[:len(bate)] += bate
    g = grave(150, 75, 0.6, 0.12) * 0.35
    x[:len(g)] += g[:, None]
    return rampa(x / np.abs(x).max(), 0, 1.2)


def trompa(f=55.0, dura=2.4, brilho=1.0):
    """Metal grave de aviso: trompas dobradas que abrem no ataque e fecham enquanto o som morre."""
    t = tempo(dura)
    d = dado(91)
    abre = 0.05 + 0.2 * np.exp(-t / 0.05) + 0.16 * np.clip((t - 0.25) / dura, 0, 1) ** 0.7
    x = np.zeros((len(t), 2))
    for razao, amp, lado in [(1.0, 1.0, 0.0), (1.006, 0.7, -0.6), (0.995, 0.7, 0.6), (1.5, 0.5, -0.3), (2.003, 0.55, 0.3)]:
        v = np.zeros(len(t))
        for k in range(1, int(3200 / (f * razao))):
            v += np.sin(2 * np.pi * f * razao * k * t + d.uniform(0, 6.28)) / k ** 0.9 * np.exp(-k * abre / brilho)
        x += v[:, None] * amp * np.array([min(1, 1 - lado), min(1, 1 + lado)])
    x *= (np.minimum(t / 0.03, 1.0) * np.exp(-np.maximum(t - 0.35, 0) / (dura * 0.32)))[:, None]
    x = faixa(quente(x / np.abs(x).max(), 2.2), 85, None)
    return rampa(x / np.abs(x).max(), 0, 0.4)


def trovao(dura=4.0, semente=21):
    """Trovoada: o estalo rasgado e o ronco que rola para longe."""
    t = tempo(dura)
    d = dado(semente)
    ronco = faixa(d.normal(0, 0.3, (len(t), 2)), 32, 190)
    onda = np.zeros(len(t))
    for a, q, l in [(0.05, 1.0, 0.35), (0.5, 0.75, 0.4), (1.05, 0.5, 0.5), (1.8, 0.34, 0.7), (2.6, 0.18, 0.8)]:
        onda += q * np.exp(-np.maximum(t - a, 0) / l) * np.clip((t - a + 0.12) / 0.12, 0, 1)
    ronco *= onda[:, None]
    ronco = quente(ronco / np.abs(ronco).max(), 2.6)
    estalo = faixa(d.normal(0, 0.3, (len(t), 2)), 700, 6500)
    rasga = np.zeros(len(t))
    for i in range(46):
        a = abs(d.normal(0, 0.16))
        rasga += d.uniform(0.2, 1.0) * np.exp(-np.maximum(t - a, 0) / d.uniform(0.004, 0.03)) * (t >= a)
    estalo *= (rasga * np.exp(-t / 0.16))[:, None]
    return rampa(ronco * 0.8 + estalo / np.abs(estalo).max() * 0.55, 0.002, 1.0)


def entulho(dura, quantos, semente=31, baixo=0.45, alto=1.0):
    """Pedra e madeira caindo: muitos pedaços do jogo, cada um num tom, cada vez mais ralos."""
    d = dado(semente)
    sai = np.zeros((int((dura + 1.2) * SR), 2))
    pecas = ["pedra_1", "pedra_2", "pedra_3", "madeira_1", "madeira_2", "madeira_3", "impacto_pesado_1", "impacto_pesado_3"]
    for _ in range(quantos):
        a = dura * d.beta(1.1, 2.6)
        x = tom(som(pecas[d.integers(len(pecas))]), d.uniform(baixo, alto))
        i = int(a * SR)
        x = x[:len(sai) - i]
        l = d.uniform(-0.7, 0.7)
        sai[i:i + len(x)] += x * d.uniform(0.15, 0.6) * (1 - 0.6 * a / dura) * np.array([min(1, 1 - l), min(1, 1 + l)])
    return sai / np.abs(sai).max()


def _camadas(dura, partes):
    x = np.zeros((int(dura * SR), 2))
    for s, q in partes:
        s = dois(s)[:len(x)]
        x[:len(s)] += s * q
    x = faixa(x, 52, None)
    return x / np.abs(x).max()


def passo(semente=1, peso=1.0):
    """Passada de colosso: grave que desce, terra batida e pedra que escorre depois. O corpo fica entre 80 e 400 Hz, que é o
    que um celular ainda toca."""
    return _camadas(1.4, [
        (quente(grave(175 / peso ** 0.5, 58, 0.8, 0.15), 3.2), 0.6), (tom(som("estrondo"), 0.66), 1.0),
        (tom(som("impacto_pesado_1"), 0.55), 0.75), (tom(som("impacto_carne_2"), 0.5), 0.6),
        (faixa(tom(som("pedra_%d" % (semente % 3 + 1)), 0.45), 200, 4200), 0.6), (chiado(1.1, 220, 2200, 0.012, 0.17, semente + 60), 0.4)])


def pancada(semente=1, brilho=1.0):
    """Punho de colosso no portão ou no chão: mais seca e mais cheia que a passada."""
    return _camadas(1.9, [
        (quente(grave(210, 60, 1.0, 0.17), 3.6), 0.62), (som("estrondo"), 1.0), (tom(som("impacto_pesado_%d" % (semente % 3 + 1)), 0.68), 0.95),
        (tom(som("madeira_1"), 0.6), 0.6), (faixa(tom(som("acerto_4"), 0.75), None, 6000), 0.6 * brilho),
        (faixa(tom(som("pedra_%d" % (semente % 3 + 1)), 0.62), 250, 7000), 0.6 * brilho), (chiado(1.4, 200, 3200, 0.004, 0.2, semente + 80), 0.5)])


def para_disco(x, em, dura=0.42):
    """O disco que alguém segura: a música perde a força e o tom em `dura` s a partir de `em` s. Devolve do começo até parar."""
    a = int(em * SR)
    n = int(dura * SR)
    v = (1 - np.arange(n) / n) ** 1.3
    p = a + np.cumsum(v)
    i = np.minimum(p.astype(int), len(x) - 2)
    f = (p - i)[:, None]
    fim = (x[i] * (1 - f) + x[i + 1] * f) * (np.minimum(v * 3, 1.0))[:, None]
    return np.concatenate([x[:a], fim])


# ------------------------------------------------------------------ a mesa

def _sala(dura, abafa, semente=11):
    t = tempo(dura)
    x = dado(semente).normal(0, 1, (len(t), 2)) * np.exp(-6.9 * t / dura)[:, None]
    x = faixa(x, 130, abafa)
    x[:int(0.018 * SR)] *= 0.15
    return x / np.sqrt((x ** 2).sum(0))


class Mesa:
    def __init__(self, dura):
        self.n = int(dura * SR)
        self.musica, self.efeitos, self.fundo, self.sala = (np.zeros((self.n, 2)) for _ in range(4))

    def toca(self, x, t, vol=0.0, lado=0.0, canal="efeitos", sala=0.0):
        """Toca `x` (o nome de um som do jogo ou o próprio som) aos `t` s. `lado`: -1 esquerda a 1 direita; `sala`: quanto ecoa."""
        x = dois(som(x) if isinstance(x, str) else x)
        i = int(round(t * SR))
        if i < 0:
            x, i = x[-i:], 0
        x = x[:max(self.n - i, 0)] * db(vol) * np.array([min(1.0, 1.0 - lado), min(1.0, 1.0 + lado)])
        getattr(self, canal)[i:i + len(x)] += x
        if sala > 0:
            self.sala[i:i + len(x)] += x * sala

    def fecha(self, eco=2.6, abafa=5200, cede=0.45):
        """A soma: a música cede quando um efeito bate, a sala entra por baixo e o conjunto sai no volume das redes."""
        nivel = np.abs(self.efeitos).max(1)
        passo_ = 240
        b = nivel[:len(nivel) // passo_ * passo_].reshape(-1, passo_).max(1)
        env = np.zeros_like(b)
        v = 0.0
        for i, q in enumerate(b):
            v = max(q, v * 0.975)
            env[i] = v
        env = np.interp(np.arange(self.n), np.arange(len(env)) * passo_, env)
        cai = 1.0 - cede * np.clip(env, 0, 1)
        r = _sala(eco, abafa)
        N = self.n + len(r)
        molhado = np.fft.irfft(np.fft.rfft(self.sala, N, axis=0) * np.fft.rfft(r, N, axis=0), N, axis=0)[:self.n]
        x = self.musica * cai[:, None] + self.efeitos + self.fundo + molhado
        x = faixa(x, 38, None)
        return nivela(x)


def limita(x, teto=0.84):
    """Segura os picos sem distorcer: o ganho baixa 4 ms antes do pico e volta devagar."""
    b = 32
    n = len(x) // b * b
    pico = np.abs(x[:n]).max(1).reshape(-1, b).max(1)
    g = np.minimum(1.0, teto / np.maximum(pico, 1e-9))
    k = 6
    g = np.lib.stride_tricks.sliding_window_view(np.pad(g, (k, k), mode="edge"), 2 * k + 1).min(1)
    v = 1.0
    sai = np.empty_like(g)
    for i, q in enumerate(g):
        v = min(q, v + (1.0 - v) * 0.008)
        sai[i] = v
    sai = np.convolve(np.pad(sai, (3, 3), mode="edge"), np.ones(7) / 7, "valid")
    return x * np.interp(np.arange(len(x)), np.arange(len(sai)) * b + b / 2, sai)[:, None]


def grava(x, arq):
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ac", "2", "-ar", str(SR), "-i", "-", "-c:a", "pcm_s24le", arq],
                   input=x.astype(np.float32).tobytes(), check=True)


def mede(arq):
    """[volume geral em LUFS, pico real em dBTP] de um arquivo de som ou de vídeo."""
    r = subprocess.run(["ffmpeg", "-hide_banner", "-nostats", "-i", arq, "-vn", "-af", "ebur128=peak=true", "-f", "null", "-"], capture_output=True, text=True).stderr
    r = r[r.rindex("Summary:"):]
    return float(re.search(r"I:\s+(-?[\d.]+) LUFS", r).group(1)), float(re.search(r"Peak:\s+(-?[\d.]+|-inf) dBFS", r).group(1))


def nivela(x, alvo=-14.0):
    x = x / np.abs(x).max()
    ganho = 0.0
    with tempfile.TemporaryDirectory() as d:
        arq = os.path.join(d, "x.wav")
        for _ in range(5):
            y = limita(x * db(ganho))
            grava(y, arq)
            falta = alvo - mede(arq)[0]
            if abs(falta) < 0.15:
                break
            ganho += falta
    return y

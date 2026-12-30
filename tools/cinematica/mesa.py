"""Peças das trilhas da cinemática (trilha.py) e do mosaico da Irmã Calada (trilha_irma.py): a mesa de mixagem, a leitura
dos sons do jogo e os sinos, graves e estrondos sintetizados."""
import pathlib
import subprocess
import numpy as np

RAIZ = pathlib.Path(__file__).resolve().parents[2]
TAXA = 44100
sorte = np.random.default_rng(7)
mesa = None
sala = None  # o que vai para a reverberação


def abrir(segundos):
    global mesa, sala
    mesa = np.zeros((int(segundos * TAXA), 2), np.float32)
    sala = np.zeros_like(mesa)


def ler(caminho, de=0.0, dura=None, tom=1.0):
    """Trecho em estéreo; tom < 1 toca mais grave e mais lento."""
    cmd = ["ffmpeg", "-v", "error", "-ss", str(de)]
    if dura:
        cmd += ["-t", str(dura)]
    cmd += ["-i", str(RAIZ / "assets" / caminho), "-af", f"asetrate={int(TAXA * tom)},aresample={TAXA}" if tom != 1.0 else "anull",
            "-ac", "2", "-ar", str(TAXA), "-f", "f32le", "-"]
    if tom != 1.0:  # iguala a taxa antes de mudar o tom
        cmd[cmd.index("-af") + 1] = f"aresample={TAXA}," + cmd[cmd.index("-af") + 1]
    return np.frombuffer(subprocess.run(cmd, check=True, capture_output=True).stdout, np.float32).reshape(-1, 2).copy()


def por(som, em, db=0.0, entra=0.0, sai=0.0, eco=0.0):
    if som.ndim == 1:
        som = np.stack([som, som], 1)
    som = som.astype(np.float32) * 10 ** (db / 20)
    n = len(som)
    if entra:
        k = min(n, int(entra * TAXA))
        som[:k] *= (np.linspace(0, 1, k, dtype=np.float32) ** 1.5)[:, None]
    if sai:
        k = min(n, int(sai * TAXA))
        som[-k:] *= (np.linspace(1, 0, k, dtype=np.float32) ** 1.5)[:, None]
    i = int(em * TAXA)
    n = min(n, len(mesa) - i)
    mesa[i:i + n] += som[:n]
    if eco:
        sala[i:i + n] += som[:n] * eco


def tempo(s):
    return np.arange(int(s * TAXA), dtype=np.float32) / TAXA


def filtrar(x, corte, alto=False):
    f = np.fft.rfft(x)
    hz = np.fft.rfftfreq(len(x), 1 / TAXA)
    g = 1 / np.sqrt(1 + (hz / corte) ** 4)
    return np.fft.irfft(f * ((1 - g) if alto else g), len(x)).astype(np.float32)


def sino(base, dura=6.0, rachado=False):
    """Sino grande por soma de parciais; rachado = parciais desafinadas que batem entre si."""
    t = tempo(dura)
    s = np.zeros_like(t)
    for r, a, d in [(0.5, .5, 1.0), (1, 1, .85), (1.19, .7, .6), (1.5, .4, .5), (2, .8, .42), (2.51, .3, .3), (2.67, .28, .28), (3.01, .3, .22), (4.17, .2, .14), (5.43, .14, .09), (6.8, .1, .06)]:
        q = r * (1 + sorte.uniform(-.035, .035)) if rachado else r
        for desvio in (0.0, 0.7 if not rachado else 5.0):
            s += a * .5 * np.exp(-t / (d * dura * .35)) * np.sin(2 * np.pi * (base * q + desvio) * t + sorte.uniform(0, 6))
    batida = filtrar(sorte.standard_normal(len(t)).astype(np.float32), 2500) * np.exp(-t / .02)
    return (s * np.minimum(t / .004, 1) + batida * .6) * .28


def estrondo(dura=3.0, grave=48.0):
    t = tempo(dura)
    corpo = np.sin(2 * np.pi * (grave * t + 26 * (1 - np.exp(-t / .09)) * .09 * 10)) * np.exp(-t / (dura * .22))
    p = filtrar(sorte.standard_normal(len(t)).astype(np.float32), 240) * np.exp(-t / (dura * .18)) * 5
    return np.tanh((corpo * 1.2 + p) * 1.3) * .75


def estilhacos(dura=1.6):
    t = tempo(dura)
    x = filtrar(sorte.standard_normal(len(t)).astype(np.float32), 1800, True) * np.exp(-t / .16)
    for _ in range(40):
        i = int(abs(sorte.normal(0, .5)) * TAXA)
        n = min(len(t) - i, int(.25 * TAXA))
        if n > 0:
            tt = t[:n]
            x[i:i + n] += np.sin(2 * np.pi * sorte.uniform(900, 4200) * tt) * np.exp(-tt / .05) * sorte.uniform(.1, .35)
    return x * .5


def zumbido(dura, notas, corte=300):
    t = tempo(dura)
    s = np.zeros_like(t)
    for n in notas:
        for d in (-.35, .0, .4):
            s += np.sin(2 * np.pi * (n + d) * t) + .4 * np.sin(4 * np.pi * (n + d) * t) + .2 * np.sin(6 * np.pi * (n + d) * t)
    s *= .75 + .25 * np.sin(2 * np.pi * .13 * t)
    s += filtrar(sorte.standard_normal(len(t)).astype(np.float32), corte) * 2
    return s / len(notas) * .09


def subida(dura):
    t = tempo(dura)
    x = filtrar(sorte.standard_normal(len(t)).astype(np.float32), 3000)
    return x * (t / dura) ** 3 * .9


def gravar(saida, some=1.2, alto=-16):
    """Reverberação de vale (ruído que some, por convolução), limite e o arquivo."""
    t = tempo(3.2)
    resposta = np.stack([filtrar(sorte.standard_normal(len(t)).astype(np.float32), 3500) * np.exp(-t / .75) for _ in range(2)], 1) * .02
    n = len(sala) + len(resposta)
    som = mesa.copy()
    for lado in range(2):
        som[:, lado] += np.fft.irfft(np.fft.rfft(sala[:, lado], n) * np.fft.rfft(resposta[:, lado], n), n)[:len(som)].astype(np.float32) * .5
    som = np.tanh(som / max(1.0, np.abs(som).max() / 1.6))
    k = int(some * TAXA)
    som[-k:] *= np.linspace(1, 0, k, dtype=np.float32)[:, None]
    saida.parent.mkdir(parents=True, exist_ok=True)
    subprocess.run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(TAXA), "-ac", "2", "-i", "-", "-af", "loudnorm=I=%s:TP=-1.5:LRA=14" % alto,
                    "-ar", str(TAXA), "-c:a", "libvorbis", "-q:a", "4", str(saida)], input=som.astype(np.float32).tobytes(), check=True)

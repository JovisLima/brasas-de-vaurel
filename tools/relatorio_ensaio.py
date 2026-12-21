#!/usr/bin/env python3
"""Resume os JSONs do ensaio de balanceamento com bots (tests/ensaio_bots.tscn) numa tabela em Markdown.

Uso: python3 tools/relatorio_ensaio.py saida1.json saida2.json ... > resumo.md
"""
import json
import sys

RECURSOS = ["madeira", "pedra", "sal", "brasa", "cinza"]


def carregar(caminho):
    with open(caminho, encoding="utf-8") as f:
        return json.load(f)


def nome(r):
    return "%d jog. · %s · semente %d" % (r["jogadores"], r["dificuldade"], r["semente"])


def resumo_geral(rs):
    linhas = ["| Partida | Resultado | Dia final | Fragmentos | Mortes | Tempo de jogo | Tempo real |",
              "|---|---|---|---|---|---|---|"]
    for r in rs:
        ultimo = r["dias"][-1]["dia"] if r["dias"] else 0
        resultado = r["resultado"] or "interrompida (gravada até o dia %d)" % ultimo
        linhas.append("| %s | %s | %d | %d | %d | %d min | %d min |" % (
            nome(r), resultado, r["dia_final"] or ultimo, r.get("fragmentos", 0), r["mortes"],
            r.get("tempo_jogo_s", 0) // 60, r.get("tempo_real_s", 0) // 60))
    return "\n".join(linhas)


def tabela_dias(r):
    linhas = ["| Dia | Colosso | Evento noite | Inimigos | Pico vivos | Sobraram | Sino mín. | Portões caídos | Mortes | Arma | Ganho no dia (mad/ped/sal/brasa) | Estoque fim (mad/ped/sal/brasa/cinza) |",
              "|---|---|---|---|---|---|---|---|---|---|---|---|"]
    for d in r["dias"]:
        g = d.get("ganho", {})
        e = d.get("estoque_fim", {})
        linhas.append("| %d | %s | %s | %d | %d | %d | %d%% | %d | %d | %s | %s | %s |" % (
            d["dia"], d.get("chefe") or "", d.get("evento_noite") or "", d["inimigos_noite"], d.get("pico_inimigos", 0),
            d.get("sobraram", 0), round(100 * d["sino_min"]), d["portoes_caidos"], d["mortes"], d["arma"],
            "/".join(str(g.get(k, 0)) for k in RECURSOS[:4]),
            "/".join(str(e.get(k, 0)) for k in RECURSOS)))
    return "\n".join(linhas)


def colossos(r):
    if not r["colossos"]:
        return "_nenhum colosso registrado_"
    linhas = ["| Colosso | Noite | Vida | Chegou perto da vila (s) | Caiu em (s) | Dano no Sino | Mortes | Arma do líder |",
              "|---|---|---|---|---|---|---|---|"]
    for c in r["colossos"]:
        caiu = "%.0f" % c["t_morte"] if c.get("t_morte", -1) >= 0 else "não caiu (resta %d)" % c.get("vida_restante", 0)
        linhas.append("| %s | %d | %d | %s | %s | %d | %d | %s |" % (
            c["kind"], c["dia"], c["vida"], "%.0f" % c["t_ate_vila"] if c.get("t_ate_vila", -1) >= 0 else "-",
            caiu, c.get("sino_dano", 0), c.get("mortes", 0), c.get("arma", "")))
    return "\n".join(linhas)


def compras(r):
    por_dia = {}
    for c in r["compras"]:
        por_dia.setdefault(c["dia"], []).append(c["item"])
    linhas = []
    for dia in sorted(por_dia):
        itens = por_dia[dia]
        cont = {}
        for i in itens:
            cont[i] = cont.get(i, 0) + 1
        linhas.append("- Dia %d: %s" % (dia, ", ".join("%s%s" % (k, " ×%d" % v if v > 1 else "") for k, v in cont.items())))
    return "\n".join(linhas) if linhas else "_nenhuma compra_"


def main():
    rs = [carregar(c) for c in sys.argv[1:]]
    print("## Resumo das partidas\n")
    print(resumo_geral(rs))
    for r in rs:
        print("\n## %s\n" % nome(r))
        print("### Dia a dia\n")
        print(tabela_dias(r))
        print("\n### Colossos\n")
        print(colossos(r))
        print("\n### Compras do bot\n")
        print(compras(r))
        if r.get("erros"):
            print("\n### Avisos do bot\n")
            for e in r["erros"][:20]:
                print("- " + e)


if __name__ == "__main__":
    main()

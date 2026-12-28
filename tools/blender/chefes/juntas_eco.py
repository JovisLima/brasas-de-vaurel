# Medidas do Eco-de-Pedra (chefe), usadas pelo corpo (corpo_eco.py) e pelo esqueleto (rig_eco.py).
# Unidade do modelo (11,74 m); +x é o lado "d", -y a frente, z o alto.
# As peças do corpo: cada uma é uma pedra inteira e segue um osso só. A ordem é a marca que vai no arquivo (segunda UV).
PECAS_ECO = ["peito", "ventre", "bacia", "cabeca", "queixo"] + [p + "_" + l for p in ("ombreira", "braco", "antebraco", "mao", "coxa", "canela", "pe") for l in "de"] + [
    "arco_d", "arco_e", "arco_c", "agulha_d1", "agulha_d2", "agulha_d3", "agulha_e1", "agulha_e2"]
OSSO_ECO = {"ventre": "coluna", "bacia": "quadril",
            **{p + "_" + l: o % l for l in "de" for p, o in (("braco", "braco_%s_a"), ("antebraco", "braco_%s_b"), ("coxa", "perna_%s_a"), ("canela", "perna_%s_b"))}}
OSSO_ECO = {p: OSSO_ECO.get(p, p) for p in PECAS_ECO}
# onde cada junta gira (lado "d"; o "e" é o espelho)
JUNTAS_ECO = {"cintura": (0, .0, .45), "costelas": (0, .0, .54), "pescoco": (.005, -.075, .740), "queixo": (.005, -.088, .757),
              "ombro": (.235, .015, .755), "cotovelo": (.320, .008, .512), "pulso": (.387, -.076, .314),
              "quadril": (.090, .0, .385), "joelho": (.132, -.022, .263), "tornozelo": (.158, .004, .092)}
PUNHO_ECO = (.372, -.078, .145)   # onde o punho encosta no chão, com o braço caído
BICO_ECO = (.185, -.150, .015)
CABECA_MAIOR = 1.14
PUNHO_MAIOR = 1.10
GARGANTA = (-.135, .268)   # começo e fim da fenda, medidos ao longo das costas (ver ao_longo em corpo_eco.py)
VERGA = 1.022              # altura em que a verga do arco assenta nos dois pilares
# agulhas de pedra nos ombros: x, y, pé, topo, grossura, para onde tombam, sorteio
AGULHAS_ECO = {"agulha_d1": (.282, .022, .775, 1.045, .038, (.014, .004), 1), "agulha_d2": (.345, .050, .715, .900, .029, (.012, .0), 5),
               "agulha_d3": (.245, .075, .800, .915, .024, (-.006, .008), 9), "agulha_e1": (-.292, .036, .770, .975, .037, (-.016, .006), 13),
               "agulha_e2": (-.350, .010, .700, .835, .026, (-.010, .0), 21)}

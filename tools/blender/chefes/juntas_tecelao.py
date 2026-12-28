# Medidas do Tecelão (chefe), usadas pelo corpo (corpo_tecelao.py) e pelo esqueleto (rig_tecelao.py).
# Unidade do modelo; +x é o lado "d", -y a frente, z o alto. Cada membro: raiz, cotovelo/joelho, punho/tornozelo, ponta.
ERGUE = 0.17   # quanto o corpo sobe em relação ao mascote
MEMBROS_TEC = {
    # os quatro braços: garras compridas à frente da caveira, a agulha dele
    "braco1": [(.05, -.15, .40), (.13, -.27, .56), (.16, -.45, .44), (.12, -.54, .22)],
    "braco2": [(.065, -.13, .365), (.17, -.29, .41), (.27, -.40, .33), (.27, -.48, .12)],
    # as seis patas que sustentam
    "pata1": [(.075, -.10, .40), (.26, -.19, .59), (.42, -.29, .30), (.49, -.34, 0)],
    "pata2": [(.09, -.03, .41), (.32, -.05, .61), (.48, -.02, .31), (.55, .0, 0)],
    "pata3": [(.15, .09, .43), (.30, .24, .61), (.39, .36, .31), (.44, .42, 0)],
}
# caveira: aumenta em volta do pescoço
PESCOCO = (0, -.225, .255)
CABECA_MAIOR = 1.55
# carretéis da coroa: (base, ponta) no mascote; crescem a partir da base
FUSOS_TEC = {1: ((-.112, .06, .425), (-.138, .055, .545)), 2: ((-.046, .058, .46), (-.068, .055, .585)), 3: ((.025, .052, .46), (.028, .063, .615)),
             4: ((.092, .086, .45), (.122, .107, .585)), 5: ((.137, .143, .425), (.162, .165, .54))}
FUSO_MAIOR = 1.5
# o rasgo no casulo, atrás: onde a brasa aparece (ponto fraco)
RASGO = (.012, .47)       # x e z já com o corpo erguido
RASGO_R = (.050, .095)    # meia largura e meia altura


def meio_da_dobra(a, b, c):
    """Direção que corta ao meio a dobra em b: de um lado do plano fica o trecho a-b, do outro o b-c."""
    return ((b - a).normalized() + (c - b).normalized()).normalized()

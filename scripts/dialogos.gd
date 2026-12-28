## Falas dos personagens. Edite à vontade: o jogo lê tudo daqui.
extends RefCounted

## Mestra Ilda Ferroa: uma fala por etapa da temporada (pelo número de fragmentos).
const ILDA := {
	"inicio": "Então você é o novo braço da vila. Escute bem, que eu não repito: esse sino aí é tudo que sobrou do Sino-Mãe. Enquanto ele tocar, a névoa não engole a gente. À noite os Enfumados sobem querendo apagá-lo. De dia você junta madeira e pedra, e na forja a gente transforma isso em coisa que corta.",
	0: "Daqui a pouco o Carapaçu sobe. É um caranguejo do tamanho de um morro, usando uma torre velha de concha. Bater na concha é perder tempo... até ela rachar. Quando rachar, mire na carne.",
	1: "Um fragmento do Sino-Mãe! Eu sabia que você tinha fibra. O Ivo já pode esquentar a forja para as armas raras. O próximo é o Tecelão de Cinza: ele se prende na borda com fios. Corte os fios-âncora primeiro, senão é como bater em fumaça.",
	2: "Dois fragmentos. A névoa está mais alta toda noite, sentiu? A Mãe-Lodo vem aí. Ela se divide quando apanha, mas lama seca não se divide. Fogo, criança: torres-brasa, o pulso do sino, o Martelo-Brasa. Derrube-a e o Ivo acende a forja das lendárias.",
	3: "O Arauto de Ferrugem... era um sineiro como eu, antes da névoa. O sino dele desafinou e ele enlouqueceu junto. Quando ele tocar, venha ao Sino-Brasa e afine o dele ({interact}). Afinado, ele fica frágil.",
	4: "Quatro fragmentos. O Sino-Brasa está reforjado. Agora eu posso te contar: o Sino-Mãe não protegia a vila. Ele prendia alguma coisa. O Silêncio. Na última noite ele vem. Toque o sino quatro vezes ({interact}), e só então ele sente dor.",
}

const ILDA_EXTRA := [
	"Na minha idade, a gente aprende que muro bom é muro que existe. Constrói antes de escurecer.",
	"A Caravana do Sal passa a cada dois dias. O Tobias fala demais, mas vende sal-cristal.",
	"Dizem que nas ruínas do Sino Velho tem um poço que fala. Eu não acredito em poço falante. Mas vá lá ver.",
	"A forja aceita qualquer coisa que você trouxer. Menos desculpa.",
]

## Tobias Quatro-Pés: frases de chegada.
const TOBIAS := [
	"Ah, freguês! Sal-cristal fresquinho, direto das Salinas, colhido por mim mesmo... bom, por um primo. Vai levar?",
	"Quatro pés, dois braços, uma boca e zero descontos! Mas hoje, só hoje, eu troco qualquer coisa.",
	"Atravessei a névoa a noite inteira nessas pernas. Meus joelhos estão a três metros do chão e doendo.",
]

## Trocas da Caravana: [dá, recebe].
const TRADES := [
	[{"madeira": 6}, {"pedra": 3}],
	[{"pedra": 8}, {"sal": 3}],
	[{"brasa": 4}, {"madeira": 8}],
	[{"madeira": 10, "pedra": 4}, {"brasa": 4}],
]
## Contrato de entrega (um por visita): entregar muito de uma coisa em troca de brasa.
const CONTRACT := [{"madeira": 15, "pedra": 10}, {"brasa": 10, "sal": 2}]

## A Voz do Poço: enigmas que falam do próximo colosso (pelo número de fragmentos).
const VOZ := {
	0: "Quem mora numa casa que não é sua... só sai dela quando a casa quebra.",
	1: "A lama que chora vira duas. A lama que seca vira pó.",
	2: "Três linhas seguram a aranha de cinza. Corte a linha, e a aranha cai.",
	3: "O sino torto canta errado. Ensine a ele a nota do seu.",
	4: "O que não tem som teme o som. Quatro vezes, quatro vezes.",
	5: "Agora a névoa dorme. Obrigada por me ouvir.",
}

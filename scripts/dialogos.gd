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

const ILDA_CARAVANA := "A Caravana do Sal passa a cada dois dias. O Tobias fala demais, mas vende sal-cristal."
## No lugar dela, enquanto nenhuma barca foi consertada (o Tobias ainda não vem).
const ILDA_SEM_BARCA := "A Caravana do Sal não encosta onde toda barca está furada. Conserte uma, qualquer uma, que o Tobias volta a passar."
const ILDA_EXTRA := [
	"Na minha idade, a gente aprende que muro bom é muro que existe. Constrói antes de escurecer.",
	ILDA_CARAVANA,
	"Dizem que nas ruínas do Sino Velho tem um poço que fala. Eu não acredito em poço falante. Mas vá lá ver.",
	"A forja aceita qualquer coisa que você trouxer. Menos desculpa.",
]

## Tobias Quatro-Pés: frases de chegada.
const TOBIAS := [
	"Ah, freguês! Sal-cristal fresquinho, direto das Salinas, colhido por mim mesmo... bom, por um primo. Vai levar?",
	"Quatro pés, dois braços, uma boca e zero descontos! Mas hoje, só hoje, eu troco qualquer coisa.",
	"Atravessei a névoa a noite inteira nessas pernas. Meus joelhos estão a três metros do chão e doendo.",
]

## O barqueiro, uma frase por viagem: o sino que toca debaixo da névoa (pistas.gd).
const BARQUEIRO := [
	"Encoste o ouvido no casco quando a água estiver parada. Tem um sino tocando lá embaixo.",
	"Meu avô dizia que a névoa é só o teto. Que embaixo dela ainda tem rua, telhado e gente que perdeu a hora.",
	"O sino de vocês toca, e o de baixo responde. Um pouco atrasado, como quem subiu muita escada.",
	"Uma noite minha vara bateu em pedra onde não tem fundo. Pedra lavrada. Ponta de torre, se quer saber.",
	"Já vi o caminho que desce. Não levo ninguém lá. Ainda não.",
]
## Quando o grupo já comprou o pedaço de bronze do Tobias.
const BARQUEIRO_BRONZE := "Esse bronze que você leva... eu conheço a voz dele. É a mesma que sobe da água de noite. Não venda, não."

## O pedaço de bronze do Tobias (pistas.gd).
const BRONZE_VISTO := "Um caco da boca de um sino, com ondas gravadas e um nome: Alvorém. A quebra é limpa. Outros quatro pedaços caberiam nela."
const BRONZE_TOBIAS := "\"Veio na minha rede, freguês, de um lugar sem fundo. Alvorém? Ando por aqui há trinta anos e nunca vi essa vila em mapa nenhum.\""

## Os cinco pedaços do sino antigo (pistas.gd), na ordem em que cabem na porta do fundo das Fendas Profundas. Cada um traz
## uma parte da frase gravada na boca do sino: juntos, dizem o caminho de "Sob a Névoa".
const PEDACOS := {
	"alvorem": ["Terra do Sino", "Alvorém"],
	"bosque": ["Ilha do Bosque", "chama quem"],
	"cinzas": ["Ilha das Cinzas", "se perdeu:"],
	"gelo": ["Ilha da Geleira", "siga o rio"],
	"charco": ["Ilha do Charco", "debaixo da névoa."],
}

## A cena da porta que não abre, no fim das Fendas Profundas (fim_do_fundo.gd), e a conversa com o barqueiro depois dela.
const FUNDO_CENA := [
	"No fim das Fendas Profundas há uma porta.",
	"Atrás dela, um sino toca.",
	"\"Já vi o caminho que desce. Ele passa por aí.\"",
	"\"Esses que vocês derrubaram não guardavam tesouro. Seguravam a passagem.\"",
	"\"Cada um que cai, a Ferida abre mais um dedo. Já se perguntaram quem vocês estão ajudando?\"",
]
const FUNDO_PORTA := "Cinco vagas no arco, para um sino em cinco pedaços.\nA porta não se abre. Ainda não."
const FUNDO_PORTA_CHEIA := "Os cinco pedaços estão no lugar. A porta treme, e não se abre.\nFalta o rio, e quem saiba descer por ele."
const FUNDO_OI := "Demoraram. Barqueiro espera, é metade do ofício."
const FUNDO_CONVERSA := [
	["O que há atrás da porta?", "Água. Rua, telhado e água. E um sino que responde ao de vocês. Quem puxa a corda, isso eu também queria saber."],
	["Quem eram os guardiões?", "Os que ficaram do lado de cá, segurando. Ninguém agradeceu. Nem vocês."],
	["Então fizemos mal?", "Fizeram barulho. Se foi mal, a gente descobre quando a porta abrir. Agora já não dá para pôr de volta."],
	["Quem riscou o chão?", "Uma mulher que não fala. Desceu antes de vocês, com giz no bolso e sem lanterna. Tocava um sino, lá na vila dela, antes de a névoa levar tudo. Este aqui atrás, se eu conheço a voz dele."],
	["Como ela se abre?", "Com o sino que falta no arco, e com alguém que conheça o rio. Do sino, cuidem vocês."],
]

## Os desenhos a giz da Irmã Calada, um por andar (fundo_andar.gd, tools/desenhos_da_irma.py): cinco sinais da língua da Ordem.
## Só no quinto, que repete os outros quatro, dá para ler a frase.
const FUNDO_DESENHOS := [
	"Uma mão aberta, com a palma virada para quem chega. Embaixo dela, uma figura enorme de braços abertos, de pé sobre um risco vermelho.\n\nO giz é recente. Quem desenhou não deixou uma palavra.",
	"O mesmo giz, a mesma mão firme. Agora a mão tomba de lado, e a figura enorme está caída. Embaixo dela, o risco vermelho se abriu.",
	"Um dedo aponta para a figura enorme, de pé outra vez. Em volta da cabeça dela, em forma de sino, há traços como os de um santo.",
	"Dois punhos fechados numa corrente, e a corrente presa no chão, por cima do risco vermelho. O giz passou muitas vezes no mesmo lugar, com força.",
	"Duas mãos juntas, como as folhas de uma porta. Embaixo, pequenos, os sinais dos outros andares: a palma, a mão que tomba, o dedo, os punhos.\n\nÉ a língua de sinais da Ordem do Pavio Apagado. Um por andar, e só agora a frase está inteira:\n\n\"Não derrubem quem segura a porta.\"\n\nEmbaixo, um sino pequeno e a única palavra que ela deixou: Alvorém.",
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

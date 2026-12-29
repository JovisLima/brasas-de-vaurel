# Arte fosca e composição: onde ajustar

Tudo sai de um arquivo só: **`assets/arte/arte_fosca.tres`**. Na Godot, dê dois cliques nele no
painel FileSystem e o Inspector mostra os grupos abaixo. Os valores valem na próxima vez que a partida
for montada (o jogo lê o arquivo ao abrir e grava as texturas do mapa ao montar o relevo).

O jogo monta o mundo por código (a única cena é `scenes/main.tscn`), então não há material para
mexer cena por cena: os materiais são criados a partir deste arquivo.

## Acabamento global

| Campo | Padrão | O que faz |
|---|---|---|
| Difuso Burley | ligado | Luz difusa Burley (suave, pintada). Desligado volta à luz em faixas (toon) antiga. |
| Rugosidade / Especular | 0,90 / 0,12 | Valor de fora do mapa (menus, prévias, criação de personagem). |
| Rugosidade / Especular personagens | 0,86 / 0,16 | Personagens, monstros e equipamentos (um pouco menos fosco). |
| Borda clara | 0,10 | Brilho de contorno contra a luz nos modelos antigos (Kenney/Quaternius). |

## Quebra de repetição (world_pos.xz)

| Campo | Padrão | O que faz |
|---|---|---|
| Variação escala | 0,035 | Tamanho das manchas de tom presas ao mundo (menor = manchas maiores). |
| Fissura força | 0,14 | Veios escuros em pedras, penhascos, ruínas e no chão de rocha/cinza/sal. |
| Fissura escala | 0,45 | Tamanho dos veios. |
| Rochedo contraste | 0,6 | Contraste da pintura dos rochedos e paredões (1 = inteiro; menor = quinas e frestas mais perto do tom médio, a pedra chama menos atenção). |
| Rochedo relevo | 0,55 | Força do relevo (normal) dos mesmos rochedos. |

A força da variação é por bioma (abaixo). No chão, a quebra de repetição de perto já existia
(`chao.gdshader`, duas leituras misturadas por ruído); agora há também manchas largas de longe.

## Oclusão na base

| Campo | Padrão | O que faz |
|---|---|---|
| Oclusão ativa | ligado | Escurece onde rochas, troncos, construções e miudezas encostam no chão. |
| Oclusão altura | 0,7 m | Até onde o escuro sobe. |
| Oclusão força | 0,42 | Quanto escurece bem no pé. |
| Oclusão cor | marrom-arroxeado | Cor do escuro (pictórico, não preto). |

Funciona pela altura do chão do relevo (textura `fosco_altura`), então serve para MultiMesh e
objetos soltos sem mexer nas colisões. Dentro da Fenda e longe abaixo do chão ela se desliga.

## Composição

| Campo | Padrão | O que faz |
|---|---|---|
| Respiro trilha | 3,0 m | Faixa extra sem árvores/rochas grandes dos dois lados das trilhas. |
| Raio foco | 16 m | Centro de cada região (acampamento, baú, ninho) sem árvores/rochas grandes. |
| Agrupar miúdos | 0,65 | 0 = capim/flores/pedrinhas espalhados; 1 = só em moitas, com clareiras entre elas. |
| Miúdos no pé | 3 | Miudezas do bioma em volta de cada árvore/rocha grande (o conjunto). |
| Densidade miúdos | 0,85 | Multiplica a quantidade de miudezas espalhadas. |

## Biomas

Um item por bioma (vila, campina, bosque, charco, pedreira, salinas, canion, cinzas, gelo):

| Campo | O que faz |
|---|---|
| Rugosidade / Especular | Acabamento do bioma (chão, paredões, enfeites e objetos). Fosco: 0,85–0,95 / 0,08–0,16. |
| Cobertura cor / força | O que assenta nas faces viradas para cima: musgo (bosque, charco), cinza (cinzas), geada (gelo), crosta (salinas), poeira (cânion, pedreira). |
| Variação força | Quanto as manchas de tom mudam os objetos neste bioma. |
| Claridade | Clareia ou escurece os objetos do bioma inteiro. |

As divisas entre biomas são misturadas do mesmo jeito que a cor do chão (`chao.gd`).

## Onde está cada parte no código

- `scripts/arte_fosca.gd`: lê o .tres, grava as texturas do mapa (`assar_mapa`), cria os materiais.
- `scripts/fosco.gdshaderinc`: funções comuns (superfície fosca, quebra de repetição, fissuras, oclusão).
- `scripts/fosco.gdshader` e `fosco_duplo.gdshader`: enfeites em MultiMesh (árvores, rochas, capim, sal).
- `scripts/fosco_camada.gdshader`: passe extra por cima dos objetos soltos do Tripo (casas, muralha,
  torres, ruínas, bancas). O material de baixo continua o mesmo, então piscar/tingir seguem iguais.
- `ArteFosca.perfil(caminho)`: quanto de fissura/cobertura/oclusão cada tipo de peça leva, pelo nome.
- Chão, estradas e paredões (`chao.gdshader`, `estrada.gdshader`, `lajes.gd`) leem os mesmos valores.
- Composição: `main.gd`, `_moita`, `_miudos_no_pe` e os testes de respiro em `_enfeitar_relevo`.

## Iluminação e névoa

A luz do sol/lua, as sombras e a névoa do ambiente não foram mexidas aqui (outra frente cuida
delas). O ajuste de névoa fica no `Environment` montado em `main.gd`.

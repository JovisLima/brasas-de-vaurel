# Brasas de Vaurel

Jogo de sobrevivência coop (1 a 6 jogadores) sobre chapadas num mar de névoa. Feito em **Godot 4.6**.

## Protótipo 0.1 (fase 2 do plano)

- Uma chapada com o **Sino-Brasa** no centro, árvores e rochas.
- **Coleta:** bata em árvores (madeira) e rochas (pedra). Elas voltam a crescer depois de 40 s.
- **Combate:** os **Enfumados** sobem da névoa à noite e atacam você, as construções e o sino. Cada um derrubado vale 1 brasa.
- **Construção:** muro (4 madeira) bloqueia o caminho; torre-brasa (6 pedra + 2 brasa) atira sozinha.
- **Dia e noite:** dia de 75 s, noite de 55 s, ondas maiores a cada noite. Perto do sino, de dia, você se cura.
- **Primeiro colosso:** na noite 3 surge o **Carapaçu**. Derrube-o para vencer o protótipo. Se o sino apagar, você perde.

## Protótipo 0.2: crafting e ofícios

- **Ofícios:** ao começar você escolhe entre **Fundidor** (mais 25% de vida; Q solta uma onda de choque que fere e atordoa) e **Armadilheiro** (torres pela metade do custo; G monta armadilhas de espinhos; Q põe uma armadilha grátis). Dá para trocar no **Altar dos Ofícios**.
- **Forja:** troque material por armas (Machado de Pedra, Martelo-Brasa) e armaduras (Gibão de Casca, Couraça de Pedra). Armas melhores também coletam mais por golpe.
- **Sino-Brasa:** gaste pedra e brasa para subir o sino até o nível 3. No nível 3 ele solta um pulso que fere Enfumados por perto.

Ainda não tem: coop online, salvamento, arte final. Tudo é feito com formas simples geradas por código.

## Controles

| Ação | Tecla |
| --- | --- |
| Mover | WASD ou setas |
| Atacar e coletar | Espaço, J ou clique |
| Habilidade do ofício | Q |
| Usar forja, altar ou sino | E (perto deles) |
| Muro | B |
| Torre-brasa | T |
| Armadilha (Armadilheiro) | G |
| Reiniciar | R |

## Como rodar

1. Baixe o Godot 4.6 em https://godotengine.org/download (versão padrão, não a .NET).
2. Abra o Godot, clique em **Importar** e escolha o arquivo `project.godot` desta pasta.
3. Aperte **F5** para jogar.

## Organização

- `scenes/main.tscn` cena principal (só aponta para o script).
- `scripts/main.gd` mundo, ciclo de dia e noite, ondas, construção.
- `scripts/player.gd`, `enemy.gd`, `bell.gd`, `structure.gd`, `resource_node.gd`, `station.gd`, `menu.gd`, `hud.gd`.
- `scripts/game.gd` autoload com controles, estoque e as tabelas de ofícios, receitas e níveis do sino. Para balancear o jogo, mexa nos números de lá.

## Teste automático

`godot --headless --path . res://tests/smoke_test.tscn` roda o jogo sem tela, passa por ofícios, forja, construção, noites e o colosso, e imprime `SMOKE OK` se tudo funcionou.

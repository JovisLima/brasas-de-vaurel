# Brasas de Vaurel

Jogo de sobrevivência coop (1 a 6 jogadores) sobre chapadas num mar de névoa. Feito em **Godot 4.6**.

## Protótipo 0.1 (fase 2 do plano)

- Uma chapada com o **Sino-Brasa** no centro, árvores e rochas.
- **Coleta:** bata em árvores (madeira) e rochas (pedra). Elas voltam a crescer depois de 40 s.
- **Combate:** os **Enfumados** sobem da névoa à noite e atacam você, as construções e o sino. Cada um derrubado vale 1 brasa.
- **Construção:** muro (4 madeira) bloqueia o caminho; torre-brasa (6 pedra + 2 brasa) atira sozinha.
- **Dia e noite:** dia de 75 s, noite de 55 s, ondas maiores a cada noite. Perto do sino, de dia, você se cura.
- **Primeiro colosso:** na noite 3 surge o **Carapaçu**. Derrube-o para vencer o protótipo. Se o sino apagar, você perde.

Ainda não tem: coop online, salvamento, arte final. Tudo é feito com formas simples geradas por código.

## Controles

| Ação | Tecla |
| --- | --- |
| Mover | WASD ou setas |
| Atacar e coletar | Espaço, J ou clique |
| Muro | B ou 1 |
| Torre-brasa | T ou 2 |
| Reiniciar | R |

## Como rodar

1. Baixe o Godot 4.6 em https://godotengine.org/download (versão padrão, não a .NET).
2. Abra o Godot, clique em **Importar** e escolha o arquivo `project.godot` desta pasta.
3. Aperte **F5** para jogar.

## Organização

- `scenes/main.tscn` cena principal (só aponta para o script).
- `scripts/main.gd` mundo, ciclo de dia e noite, ondas, construção.
- `scripts/player.gd`, `enemy.gd`, `bell.gd`, `structure.gd`, `resource_node.gd`, `hud.gd`.
- `scripts/game.gd` autoload com controles e estoque da vila.

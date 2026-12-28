# Steam (GodotSteam) e envio de erros (Sentry)

Os dois plugins estão em `addons/`, só com os arquivos de Windows e Linux de 64 bits. O jogo abre e funciona igual sem
a Steam, sem a chave do Sentry e até sem a pasta `addons/`.

| | GodotSteam | Sentry |
|---|---|---|
| Versão | 4.24 (GDExtension, Godot 4.4 ou mais nova, SDK 1.65 da Valve) | 2.6.1 (Godot 4.5 ou mais nova) |
| De onde veio | loja oficial da Godot, `godotsteam-4.24-gdextension-plugin-4.4-3.zip` | GitHub da Sentry, `sentry-godot-2.6.1+0806611.zip` |
| sha256 do zip | `d4358888959a03f4df0c71aafbcdca8f34b8cb9d4522aa5c8454f0e9e3debbf7` | `13054d7980b72d4a3feb116c6afcc9034a78323b74f4b46b9bd5f578cb81b6a8` |
| Licença | MIT (a `steam_api64.dll` é da Valve, para ir junto com o jogo) | MIT |
| Código do jogo | `scripts/loja_steam.gd` (`Game.steam`) | `scripts/envio_erros.gd` (`Game.diagnostico.envio`) |

Ficaram de fora do zip o atualizador do GodotSteam no editor (consulta a internet a cada abertura) e os outros sistemas.
Os arquivos `.gdextension` foram encurtados para combinar; ao atualizar, encurtar de novo.

## Ligar a Steam
1. Conta de parceiro em partner.steamgames.com e o jogo criado lá (100 dólares por jogo, pagos pelo dono do jogo).
2. Pôr o App ID em Configurações do Projeto > Steam > Initialization > App ID (`steam/initialization/app_data/app_id`).
3. No painel da Steam, criar as conquistas com o nome de API `CONQ_` + id em maiúsculas (ids em `scripts/conquistas.gd`).
4. Não pôr `steam_appid.txt` no jogo publicado.

Para experimentar antes: Steam aberta e `VaurelTheLastBell.exe -- --steam-teste` (usa o 480, o App ID de testes da Valve).

## Ligar o Sentry
1. Criar o projeto em sentry.io (tipo Godot) e copiar a chave (DSN) para `sentry/options/dsn`. A chave só permite enviar,
   não é segredo.
2. No painel, em Security & Privacy: ligar "Prevent Storing of IP Addresses" e uma regra avançada que apague
   `@userpath`. O SDK manda o caminho do executável, que pode ter o nome do usuário do Windows, e isso não dá para
   limpar no jogo.
3. Com a chave, aparece "Enviar erros pela internet" em Opções > Relatório de erros, desmarcada. `auto_init` tem de
   continuar `false`: o SDK só inicia depois que o jogador marca.
4. Avisar da coleta na política de privacidade do jogo.

Vai: erro com arquivo e linha, sistema, processador, placa de vídeo, memória, tela, idioma e fuso, versão do jogo,
argumentos da linha de comando, caminho do executável e das DLLs, um código aleatório da instalação e a situação da
partida. Nas quedas, também um retrato da memória (minidump). Como toda conexão, o servidor vê o IP.
Não vai: log, console, print da tela, trechos do código, sessões de uso. Do texto dos erros saem nome do personagem,
usuário e pasta do computador e IPs. Cada erro vai uma vez por sessão, no máximo 20.

## Executável
Ao lado do `.exe` precisam ir, e a exportação já põe lá: `libgodotsteam...dll`, `steam_api64.dll`, `libsentry...dll`,
`crashpad_handler.exe` e `crashpad_wer.dll`.

O Sentry exige `debug/settings/gdscript/always_track_call_stacks`; o editor o religa sozinho.

Teste: `godot --headless --path . res://tests/envio_steam_teste.tscn` (`-- mostra=1` imprime o que foi enviado).

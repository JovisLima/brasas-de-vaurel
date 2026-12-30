## Cena principal do protótipo: monta o mapa, controla dia/noite, ondas e o colosso.
extends Node3D

const Util = preload("res://scripts/util.gd")
const Vista = preload("res://scripts/vista.gd")
const Iluminacao = preload("res://scripts/iluminacao.gd")
const PlayerScript = preload("res://scripts/player.gd")
const Combos = preload("res://scripts/combos.gd")
const ArmasDeClasse = preload("res://scripts/armas_de_classe.gd")
const TutorialScript = preload("res://scripts/tutorial.gd")
const VotacaoScript = preload("res://scripts/votacao.gd")
const CaravanaScript = preload("res://scripts/caravana.gd")
const MontariasScript = preload("res://scripts/montarias.gd")
const MasmorraScript = preload("res://scripts/masmorra.gd")
const TempoScript = preload("res://scripts/tempo.gd")
const CeuScript = preload("res://scripts/ceu.gd")
const Elementos = preload("res://scripts/elementos.gd")
const ClimaMapaScript = preload("res://scripts/clima_mapa.gd")
const EfeitosAtivos = preload("res://scripts/efeitos_ativos.gd")
const MelhoriasProntas = preload("res://scripts/melhorias_prontas.gd")
const EspiadaScript = preload("res://scripts/espiada.gd")
const EventosAtivos = preload("res://scripts/eventos_ativos.gd")
const IncendiosScript = preload("res://scripts/incendios.gd")
const BrigadaScript = preload("res://scripts/brigada.gd")
const PlantaVila = preload("res://scripts/planta_vila.gd")
const AjusteVila = preload("res://scripts/ajuste_vila.gd")
const PeixesScript = preload("res://scripts/peixes.gd")
const MissoesScript = preload("res://scripts/missoes.gd")
const RuinasScript = preload("res://scripts/ruinas.gd")
const PiraScript = preload("res://scripts/pira.gd")
const ColetaChaoScript = preload("res://scripts/coleta_chao.gd")
const LobbyScript = preload("res://scripts/lobby.gd")
const MascotesScript = preload("res://scripts/mascotes.gd")
const DiarioScript = preload("res://scripts/diario.gd")
const QuedaSinoScript = preload("res://scripts/queda_sino.gd")
const PaisagemSonoraScript = preload("res://scripts/paisagem_sonora.gd")
const PistasScript = preload("res://scripts/pistas.gd")
const OrdemScript = preload("res://scripts/ordem.gd")
const RastrosScript = preload("res://scripts/rastros.gd")
const ProgressaoScript = preload("res://scripts/progressao.gd")
const DropsScript = preload("res://scripts/drops.gd")
const ConquistasScript = preload("res://scripts/conquistas.gd")
const LojaScript = preload("res://scripts/loja.gd")
const PescaScript = preload("res://scripts/pesca.gd")
const DomaScript = preload("res://scripts/doma.gd")
const DesafioScript = preload("res://scripts/desafio.gd")
const ComunicacaoScript = preload("res://scripts/comunicacao.gd")
const CasasScript = preload("res://scripts/casas.gd")
const ResgatesScript = preload("res://scripts/resgates.gd")
const RuinaAndanteScript = preload("res://scripts/ruina_andante.gd")
const BestiarioScript = preload("res://scripts/bestiario.gd")
const EnemyScript = preload("res://scripts/enemy.gd")
const ResourceScript = preload("res://scripts/resource_node.gd")
const BellScript = preload("res://scripts/bell.gd")
const StructureScript = preload("res://scripts/structure.gd")
const HudScript = preload("res://scripts/hud.gd")
const StationScript = preload("res://scripts/station.gd")
const MenuScript = preload("res://scripts/menu.gd")
const ChestScript = preload("res://scripts/chest.gd")
const BossScript = preload("res://scripts/boss.gd")
const NpcScript = preload("res://scripts/npc.gd")
const Dialogos = preload("res://scripts/dialogos.gd")
const Modelos = preload("res://scripts/modelos.gd")
const Tema = preload("res://scripts/tema.gd")
const MuralhaScript = preload("res://scripts/muralha.gd")
const Tripo = preload("res://scripts/tripo.gd")
const ArteFosca = preload("res://scripts/arte_fosca.gd")
const VigiaScript = preload("res://scripts/vigia.gd")
const Equipamento = preload("res://scripts/equipamento.gd")
const ArmaCaidaScript = preload("res://scripts/arma_caida.gd")
const AnchorScript = preload("res://scripts/anchor.gd")
const DefesaScript = preload("res://scripts/defesa.gd")
const ChaoScript = preload("res://scripts/chao.gd")
const EstradaScript = preload("res://scripts/estrada.gd")
const LajesScript = preload("res://scripts/lajes.gd")
const PedrasScript = preload("res://scripts/pedras.gd")
const DestaquesScript = preload("res://scripts/destaques.gd")
const PortaisScript = preload("res://scripts/portais.gd")
const AvisosObrasScript = preload("res://scripts/avisos_obras.gd")
const MunicaoScript = preload("res://scripts/municao.gd")
const AcampSolidoScript = preload("res://scripts/acampamento_solido.gd")
## Colisão das pedras e caminhos livres (contagens para os testes).
var pedras
var acamp_solido  # acampamento_solido.gd
## Paredões de pedra nos desníveis (lajes.gd), guardados para fotos e testes.
var paredoes
var estradas  # estrada.gd: a faixa 3D das trilhas
const AmbienteScript = preload("res://scripts/ambiente.gd")
const MoradoresScript = preload("res://scripts/moradores.gd")
const MultidaoScript = preload("res://scripts/multidao.gd")
const AbrigoScript = preload("res://scripts/abrigo.gd")
const PatrulhaScript = preload("res://scripts/patrulha.gd")
const FogosVilaScript = preload("res://scripts/fogos_vila.gd")
const VilaVivaScript = preload("res://scripts/vila_viva.gd")
const NaturezaVivaScript = preload("res://scripts/natureza_viva.gd")
const EncontrosScript = preload("res://scripts/encontros.gd")
const BichosVilaScript = preload("res://scripts/bichos_vila.gd")
const FaunaVivaScript = preload("res://scripts/fauna_viva.gd")
const VisualJogadorScript = preload("res://scripts/visual_jogador.gd")
const Visuais = preload("res://scripts/visuais.gd")
const CenasScript = preload("res://scripts/cenas.gd")
const ModoFotoScript = preload("res://scripts/modo_foto.gd")
const Visual = preload("res://scripts/visual.gd")
const VilaArteScript = preload("res://scripts/vila_arte.gd")
const RelevoScript = preload("res://scripts/relevo.gd")
const AlcanceScript = preload("res://scripts/alcance_camera.gd")
const ColetaScript = preload("res://scripts/coleta_cenario.gd")
const GuiadaScript = preload("res://scripts/temporada_guiada.gd")
const MarcaGuiaScript = preload("res://scripts/marca_guia.gd")
const PetsScript = preload("res://scripts/pets.gd")
const VidaMapaScript = preload("res://scripts/vida_mapa.gd")
const ParticulasFixasScript = preload("res://scripts/particulas_fixas.gd")
const LuzesMataScript = preload("res://scripts/luzes_mata.gd")
const LanternasScript = preload("res://scripts/lanternas.gd")
const InimigoTripoScript = preload("res://scripts/inimigo_tripo.gd")
const TravessiaScript = preload("res://scripts/travessia.gd")
const ExploracaoScript = preload("res://scripts/exploracao.gd")
const MarcosScript = preload("res://scripts/marcos.gd")
const CantosScript = preload("res://scripts/cantos.gd")
const TesteDevScript = preload("res://scripts/teste_dev.gd")
const ImpactosScript = preload("res://scripts/impactos.gd")
const Perigo = preload("res://scripts/perigo.gd")
const GolpesTerraScript = preload("res://scripts/golpes_terra.gd")
const Festa = preload("res://scripts/vfx_mundo/festa.gd")
const Obra = preload("res://scripts/vfx_mundo/obra.gd")
const Qualidade = preload("res://scripts/qualidade.gd")
const InventarioScript = preload("res://scripts/inventario.gd")
const CarregandoScript = preload("res://scripts/carregando.gd")
const PreparoMapa = preload("res://scripts/preparo_mapa.gd")
const AqueceVfx = preload("res://scripts/vfx_mundo/aquece.gd")
const MovimentoScript = preload("res://scripts/movimento.gd")

## Muralha em volta da vila: raio, e meia largura dos portões onde saem as trilhas.
const MURO_RAIO := 25.0
const PORTAO_MEIO := 3.4
## Bases de torre ao lado de cada portão: quanto para dentro da muralha e para o lado do eixo (o corredor
## de 7 m de cada lado do eixo fica livre para os colossos).
const BASE_TORRE := Vector2(4.6, 8.5)
## Nome de cada portão, na ordem das AREAS.
const PORTOES_NOMES := ["Portão do Bosque", "Portão da Pedreira", "Portão das Salinas", "Portão da Ruína"]
const VIGIAS := [["Vigia Dora", "skater-feminine"], ["Vigia Bento", "criminal-masculine"], ["Vigia Lia", "cyborg-feminine"], ["Vigia Caio", "skater-masculine"]]

const INTERACT_RANGE := 2.6

const PLATEAU_RADIUS := 38.0
## Névoa que Sobe: começa além da beira do mapa e fecha 17 m a cada noite, até 135 m (as regiões de
## fora ficam pela metade). Quem fica na névoa perde vida; recursos e baús engolidos somem.
const NEVOA_INICIO := 625.0
const NEVOA_PASSO := 17.0
const NEVOA_MIN := 135.0
const NEVOA_DANO := 6.0
## Dia de 6 min, para dar tempo de explorar, e noite de 3 min com quatro levas (escolha do usuário em 29/12/2026; eram 4 min
## e 1 min 30 s): a temporada de 20 noites dura cerca de 3 h. O que rende ou volta sozinho foi esticado junto, para a vila
## ganhar por dia o mesmo de antes. Mudou aqui? Rever Game.PRODUTORAS e PRODUTORAS_NIVEL, resource_node.REGROW_TIME,
## coleta_chao.VOLTA, coleta_cenario.VOLTA, fauna_viva.RENASCE, montarias.RENASCE (tudo pelo ciclo de dia e noite),
## drops.TEMPO_INTERVALO, incendios.VILA_INTERVALO, masmorra.TEMPO (pelo dia), pesca.RECEITAS e pistas.HORA (pela noite).
const DAY_LENGTH := 360.0
const NIGHT_LENGTH := 180.0
const FINAL_NIGHT := 20
## Em que noite cada colosso sobe da névoa (o roteiro fala em dias 4 a 6, 8 a 10, 12 a 14, 16 a 18 e a noite final).
const BOSS_NIGHTS := {4: "carapacu", 8: "tecelao", 10: "eco", 12: "mae_lodo", 16: "arauto", 20: "silencio"}
## Colossos que não trazem fragmento do Sino-Mãe (só a recompensa deles).
const SEM_FRAGMENTO := ["eco"]
## Modo Sem Fim (depois de calar o Silêncio): um colosso a cada tantas noites, em rodízio,
## e inimigos mais fortes a cada noite que passa.
const SEM_FIM_CADA := 3
const SEM_FIM_CHEFES := ["carapacu", "tecelao", "eco", "mae_lodo", "arauto"]
const SEM_FIM_VIDA := 0.12
const SEM_FIM_DANO := 0.06
## Recompensa de cada colosso (além do fragmento do sino).
const BOSS_REWARDS := {
	"carapacu": ["carapaca", "Receita nova com a Nena: Armadura de Carapaça."],
	"mae_lodo": ["resina", "Resina de fundição: as torres-brasa causam +50% de dano."],
	"tecelao": ["gancho", "Gancho de escalada: o rolamento ({dash}) vai mais longe e recarrega mais rápido."],
	"arauto": ["", "O último fragmento! O Sino-Brasa foi reforjado."],
	"eco": ["pedra_eco", "Pedra-Eco: os portões e a muralha levam 30% menos dano."],
}
const OUTER_DIST := 285.0
const OUTER_RADIUS := 32.0
## Ninhos: regiões mais distantes, depois das primeiras, cada uma com um Poço de Névoa. É de um deles
## que cada colosso sobe e atravessa o mapa pelas trilhas até o Sino-Brasa.
const NINHO_DIST := 470.0
## Camadas de colisão: 1 chão e construções; 16 (antigo corrimão, livre); 32 Enfumados; 64 cenário (árvores,
## rochas, ruínas, lagos). Jogadores, vigias e Enfumados batem em tudo; os colossos só no chão e nas construções.
const CAMADA_CORRIMAO := 16
const NINHO_RAIO := 26.0
const NINHOS := [
	{"nome": "Garganta dos Ecos", "de": 0, "giro": 25.0, "bioma": "canion", "recursos": {"pedra": 14, "madeira": 8, "sal": 2}, "guardas": ["bruto_pedra", "lagarto_gola", "lagarto_gola", "abutre", "abutre", "besouro_musgo"], "loot": {"pedra": Vector2i(10, 16), "brasa": Vector2i(4, 8)}},
	{"nome": "Campo de Cinzas", "de": 1, "giro": 25.0, "bioma": "cinzas", "clima": "calor", "recursos": {"pedra": 8, "madeira": 6, "sal": 4}, "guardas": ["escorinha", "escorinha", "salamandra", "morcego_cinza", "morcego_cinza", "lobo_brasa"], "loot": {"brasa": Vector2i(8, 14), "sal": Vector2i(2, 4)}},
	{"nome": "Geleira do Vento", "de": 2, "giro": 25.0, "bioma": "gelo", "clima": "frio", "recursos": {"pedra": 10, "madeira": 8, "sal": 4}, "guardas": ["cuspidor_geada", "tigre_gelo", "rastejante_geada", "rastejante_geada", "fungo_gelo", "cuspidor_geada"], "loot": {"sal": Vector2i(4, 8), "brasa": Vector2i(4, 8)}},
	{"nome": "Charco do Lodo", "de": 3, "giro": 25.0, "bioma": "charco", "recursos": {"madeira": 12, "sal": 6, "pedra": 4}, "guardas": ["jacare_lodo", "sapinho", "sapinho", "mosquito", "mosquito", "peixe_homem"], "loot": {"madeira": Vector2i(10, 16), "brasa": Vector2i(4, 8)}},
]

## Terras separadas pelo mar, no máximo dois biomas cada (índices em `regioes`: 0–3 as áreas de
## AREAS, 4–7 os ninhos de NINHOS). Cada uma tem um chefe que espera numa Arena (ver exploracao.gd).
const TERRAS := [
	{"id": "sino", "nome": "Terra do Sino", "regioes": [3], "chefe": "sentinela"},
	{"id": "bosque", "nome": "Ilha do Bosque", "regioes": [0, 4], "chefe": "eco"},
	{"id": "cinzas", "nome": "Ilha das Cinzas", "regioes": [1, 5], "chefe": "tecelao"},
	{"id": "gelo", "nome": "Ilha da Geleira", "regioes": [2, 6], "chefe": "carapacu"},
	{"id": "charco", "nome": "Ilha do Charco", "regioes": [7], "chefe": "mae_lodo"},
]

## Regiões de fora, ligadas à vila por trilhas de terra. Cada uma tem recursos, um baú e um acampamento.
const AREAS := [
	{"nome": "Bosque Alto", "angulo": 45.0, "bioma": "bosque", "recursos": {"madeira": 22, "pedra": 3}, "guardas": ["besourinho", "besourinho", "aranha_musgo"], "loot": {"madeira": Vector2i(8, 14), "brasa": Vector2i(1, 3)}},
	{"nome": "Pedreira Rachada", "angulo": 135.0, "bioma": "pedreira", "recursos": {"pedra": 16, "madeira": 3}, "guardas": ["enfumado", "tatu_rocha", "bruto_pedra", "besouro_brasa"], "loot": {"pedra": Vector2i(8, 14), "brasa": Vector2i(2, 4)}},
	{"nome": "Salinas", "angulo": 225.0, "bioma": "salinas", "recursos": {"sal": 10, "pedra": 4}, "guardas": ["ferrao_sal", "marujo_sal", "ferrao_sal", "serpente_sal", "caranguejo", "caranguejo"], "loot": {"sal": Vector2i(3, 6), "brasa": Vector2i(2, 5)}},
	{"nome": "Ruína do Sino Velho", "angulo": 315.0, "bioma": "campina", "recursos": {"madeira": 5, "pedra": 5, "sal": 3}, "guardas": ["armadura_oca", "rastejante", "espantalho", "cuspidor"], "loot": {"brasa": Vector2i(6, 12), "sal": Vector2i(1, 4)}},
]

## Frio e calor: quem fica na Geleira do Vento ou no Campo de Cinzas sem o traje certo perde vida.
## Vida por segundo que o frio/calor tira sem traje: CLIMA_DANO na borda do bioma, CLIMA_DANO_FUNDO no meio.
## Sem o traje também não há cura lá dentro: dá para cruzar a borda, não para explorar.
const CLIMA_DANO := 6.0
const CLIMA_DANO_FUNDO := 14.0
## Cada noite deixa os Enfumados (não os colossos) um pouco mais fortes: +5% de vida e de dano.
const FORCA_POR_NOITE := 0.05
## Material que cada colosso deixa para os trajes (por jogador na partida).
const MATERIAL_DO_CHEFE := {"carapacu": "escama", "tecelao": "fio"}
## Dá para forjar o traje (2) e domar a montaria (4) no mesmo colosso.
const MATERIAL_POR_JOGADOR := 6
## Os colossos de um elemento sobem sempre do ninho do seu bioma (Geleira e Campo de Cinzas).
const NINHO_DO_CHEFE := {"carapacu": 2, "tecelao": 1, "eco": 0}

## Terra contínua: um disco grande de chão firme, com a vila no meio e um bioma em volta de cada
## área e ninho, que acaba em penhascos sobre a Névoa Funda.
const MAPA_RAIO := 620.0
const LARGURA_TRILHA := 4.5
## Cada bioma: cor do chão, enfeites grandes (com colisão) e miúdos, e quantos por m².
const BIOMAS := {
	"vila": {"chao": Color(0.33, 0.46, 0.26)},
	"bosque": {"chao": Color(0.2, 0.37, 0.17), "densidade": 0.026,
		"grandes": ["tripo/nat_arvore7b", "tripo/nat_arvore_mata_figueira", "tripo/nat_arvore4b", "tripo/nat_arvore7", "tripo/nat_arvore_mata_inclinada", "tripo/nat_rocha_kit_musgosa", "tripo/nat_arvore_betula", "tripo/nat_arvore7c", "tripo/nat_arvore_abeto", "tripo/nat_rocha_kit_bosque", "tripo/nat_arvore_mata_fina", "tripo/nat_arvore_mata_tronco", "tripo/nat_arvore4b"],
		"miudos": ["tripo/nat_capim", "tripo/nat_capim", "tripo/lg_arbusto", "tripo/nat_campainhas", "tripo/nat_arbusto_samambaia", "tripo/nat_cogumelos", "tripo/nat_capim", "tripo/nat_arbusto_samambaia", "tripo/nat_arbusto_samambaia_larga", "tripo/nat_tronco_musgo", "tripo/nat_campainhas", "tripo/nat_tronco_cogumelos", "tripo/nat_toco_musgo"]},
	"pedreira": {"chao": Color(0.5, 0.47, 0.42), "densidade": 0.006,
		"grandes": [ROCHA, "tripo/rec_rocha_a", "tripo/rec_veio_ferro", "tripo/nat_arvore4b", "tripo/nat_rocha_kit_dente", "tripo/rec_veio_ferro", "tripo/nat_arvore_retorcida", "tripo/nat_rocha_kit_rachada", "tripo/nat_rocha_kit_monte", "tripo/nat_arvore_abeto", "tripo/nat_rocha_kit_agulhas", "tripo/nat_arvore4b"],
		"miudos": ["tripo/nat_pedrinha", "tripo/nat_pedrinha", "tripo/nat_capim_palha", "tripo/pr_drop_minerio", "tripo/nat_rocha_kit_pilha", "tripo/nat_pedrinha", "tripo/nat_capim_palha"]},
	"salinas": {"chao": Color(0.83, 0.81, 0.76), "densidade": 0.003,
		"grandes": ["tripo/rec_sal_rosa", "tripo/rec_sal", "tripo/pai_rocha_salinas", "tripo/nat_arvore3", "tripo/nat_rocha_areia", "tripo/nat_kr_areia", "tripo/nat_arvore_oliveira", "tripo/nat_arvore_palmeira"],
		"miudos": ["tripo/nat_kr_areia_dupla", "tripo/nat_laje_sal", "tripo/nat_laje_sal", "tripo/nat_arbusto_sal", "tripo/nat_seixos_claros", "tripo/nat_tronco_seco", "tripo/nat_laje_sal", "tripo/nat_capim_seco"]},
	"campina": {"chao": Color(0.42, 0.52, 0.29), "densidade": 0.004,
		"grandes": ["tripo/nat_arvore7c", "tripo/nat_arvore7b", "tripo/nat_arvore_betula", "tripo/rec_rocha_a", "tripo/nat_coluna", "tripo/nat_arvore_flor_rosa", "tripo/nat_arvore7c", "tripo/nat_rocha_kit_redonda", "tripo/nat_arvore_flor_rosa", "tripo/nat_arvore_folha_outono", "tripo/nat_arvore4b"],
		"miudos": ["tripo/nat_margaridas", "tripo/nat_capim", "tripo/nat_capim", "tripo/nat_botoes_ouro", "tripo/nat_capim_palha", "tripo/nat_pedrinha", "tripo/lg_arbusto", "tripo/nat_capim", "tripo/nat_margaridas", "tripo/nat_arbusto_samambaia"]},
	"canion": {"chao": Color(0.58, 0.45, 0.35), "densidade": 0.008, "tinta": Color(0.74, 0.58, 0.46, 0.3),
		"grandes": ["tripo/pai_agulha_canion", "tripo/pai_mesa_canion", "tripo/rec_rocha_canion", "tripo/rec_cristal_eco", "tripo/nat_arvore_seca_espinho", "tripo/nat_arvore_seca_josue", "tripo/nat_rocha_areia", "tripo/nat_arvore5", "tripo/nat_arvore_seca_guarda", "tripo/nat_rocha_kit_cogumelo", "tripo/nat_arvore_seca_baoba", "tripo/nat_rocha_kit_canion_a", "tripo/nat_arvore_seca_torta", "tripo/nat_rocha_kit_blocos_areia", "tripo/nat_rocha_kit_torre", "tripo/nat_arvore_seca_prata", "tripo/nat_rocha_kit_canion_b"],
		"miudos": ["tripo/nat_kr_areia_dupla", "tripo/nat_agave", "tripo/nat_cristais_pequenos", "tripo/nat_capim_seco", "tripo/nat_agave", "tripo/nat_arbusto_canion", "tripo/nat_capim_seco", "tripo/nat_tronco_seco"]},
	"cinzas": {"chao": Color(0.23, 0.2, 0.2), "densidade": 0.005, "tinta": Color(0.62, 0.55, 0.53, 0.3),
		"grandes": ["tripo/nat_arvore_queimada", "tripo/nat_arvore_brasa", "tripo/pai_pico_vulcanico", "tripo/rec_obsidiana", "tripo/nat_rocha_kit_basalto", "tripo/nat_rocha_vulcanica", "tripo/nat_kr_lava", "tripo/nat_arvore1", "tripo/nat_arvore_cinza_torta", "tripo/nat_rocha_kit_lava_porosa", "tripo/nat_rocha_kit_lava_escura", "tripo/nat_rocha_kit_enxofre"],
		"miudos": ["tripo/nat_kr_lava_dupla", "tripo/nat_pedra_lava", "tripo/nat_arbusto_cinza", "tripo/nat_capim_seco", "tripo/nat_tronco_queimado", "tripo/nat_kr_lava_dupla", "tripo/nat_arbusto_cinza"]},
	"gelo": {"chao": Color(0.86, 0.9, 0.95), "densidade": 0.012, "tinta": Color(0.88, 0.94, 1.0, 0.6),
		"grandes": ["tripo/nat_arvore2", "tripo/nat_arvore4", "tripo/nat_arvore6", "tripo/nat_pedra_neve", "tripo/rec_bloco_gelo", "tripo/pai_penhasco_gelo", "tripo/nat_rocha_kit_neve", "tripo/nat_kr_neve", "tripo/nat_arvore6", "tripo/nat_arvore2"],
		"miudos": ["tripo/nat_pinheirinho4", "tripo/nat_pinheirinho4", "tripo/nat_pedrinha", "tripo/nat_arbusto_neve", "tripo/nat_galhos_neve_a", "tripo/nat_arbusto_bagas", "tripo/nat_capim_seco", "tripo/nat_pinheirinho4", "tripo/nat_tronco_neve", "tripo/nat_galhos_pinha_neve"]},
	"charco": {"chao": Color(0.27, 0.33, 0.22), "densidade": 0.016, "tinta": Color(0.42, 0.5, 0.36, 0.35),
		"grandes": ["tripo/nat_arvore_brejo_chorao", "tripo/nat_arvore_brejo_mangue", "tripo/nat_arvore_brejo_figueira", "tripo/rec_rocha_musgo", "tripo/nat_arvore_brejo_alta", "tripo/nat_toco_oco", "tripo/nat_arvore_brejo_barbas", "tripo/nat_arvore_brejo_cipreste", "tripo/nat_arvore_brejo_copada", "tripo/nat_arvore_brejo_tronco", "tripo/nat_rocha_kit_musgosa"],
		"miudos": ["tripo/nat_cogumelos", "tripo/nat_samambaia", "tripo/nat_arbusto_samambaia", "tripo/nat_capim", "tripo/lg_arbusto", "tripo/nat_arbusto_samambaia_larga", "tripo/nat_samambaia", "tripo/nat_tronco_cogumelos", "tripo/nat_tronco_musgo", "tripo/nat_toco_musgo"]},
}

## Composição das ondas: [tipo, noite em que começa a aparecer, peso].
## A noite vem em levas: [fração da noite já passada quando chega, fração dos inimigos]. A última traz
## o Bruto Brasa-Negra (a partir da noite ELITE_DESDE, nas noites sem colosso).
const LEVAS := [[0.0, 0.35], [0.25, 0.27], [0.5, 0.22], [0.72, 0.16]]
## A leva a mais da noite de 3 min: 30% mais Enfumados nas noites comuns, e cada leva fica do tamanho das de antes. Nas noites
## de colosso o total não muda: quem manda na duração delas é ele, e a vila já fica sozinha enquanto alguém vai enfrentá-lo.
const LEVA_A_MAIS := 1.3
## Quem junta muitas torres chama a Ordem: da noite 6 em diante (sem colosso), cada leva traz um Pavio para cada tantas de pé,
## no lugar de Enfumados comuns. As torres não enxergam o Pavio, então a noite não acaba só com elas (usuário, 29/12/2026).
const TORRES_POR_PAVIO := 2
const ELITE_DESDE := 3
const WAVE_MIX := [["enfumado", 1, 5], ["rastejante", 1, 2], ["cuspidor", 2, 2], ["bruto", 3, 1], ["pavio", 6, 1], ["vulto", 5, 2], ["asa", 7, 2]]
## Câmera de jogo: mais perto do que antes (era 0, 20, 15) para o personagem ler bem; a roda do mouse aproxima/afasta.
const CAMERA_OFFSET := Vector3(0, 14.5, 11.0)
const ZOOM_MIN := 0.65
const ZOOM_MAX := 1.4
## Recuo da câmera com um colosso por perto (eles têm de 10 a 14 m).
const ZOOM_COLOSSO := 1.75
var zoom_cam := 1.0

## Cor dos rochedos dos penhascos (pedra cinza-quente, como na arte).
const ROCHA_PENHASCO := Color(0.4, 0.36, 0.35)
## Altura do mar de névoa (abaixo do chão mais baixo do mapa).
const MAR_Y := -26.0
const DAY_SKY := Color(0.64, 0.7, 0.76)
const NIGHT_SKY := Color(0.13, 0.14, 0.24)
const DAY_MIST := Color(0.88, 0.9, 0.93, 0.9)
const NIGHT_MIST := Color(0.22, 0.2, 0.3, 0.9)

var rng := RandomNumberGenerator.new()
var player
var bell
var colossus  # o colosso vivo desta noite (se houver)
var _queda_onde := Vector3.ZERO  # onde o último caiu e até quando (ms) a câmera olha
var _queda_ate := 0
## Levas que ainda vão chegar nesta noite: [segundos restantes da noite quando chega, inimigos, traz o elite].
var levas: Array = []
var leva_atual := 0
## A rampa de cada Enfumado que falta sair (rampas_da_leva).
var _fila_rampas: Array = []
var _pavios_na_fila := 0
var saved_lights := []
var ilda
var tobias
var pipa
var quadro
var tutorial
## Evento aleatório do dia ou da noite atual ("" = nenhum). Ver Game.EVENTOS.
var evento := ""
## Bênçãos do Sino escolhidas nesta temporada (ids de Game.BENCAOS).
var bencaos: Array = []
## Modo de dificuldade da temporada (ver Game.DIFICULDADES).
var dificuldade := Game.DIFICULDADE_PADRAO
var votacao
var caravana
## Pets e montarias (Brasaliscos e Cogumelos-Lanterna).
var montarias
## Minigame de domar montaria (deste jogador).
var doma
## Masmorras na névoa (a Fenda e a caverna do Guardião).
var masmorra
## Tempo do dia (nevasca, chuva de cinzas, neblina).
var tempo
## O tempo mudando o mapa: neve, gelo, seca, poças (clima_mapa.gd), queimadas, moradores apagando e peixes.
var clima
var incendios
var brigada
## A chuva apaga as chamas da vila e os vigias as reacendem (fogos_vila.gd); quem mora nela corre para casa (abrigo.gd).
var fogos
var abrigo
var peixes
## Pedidos dos moradores (Quadro de Pedidos).
var missoes
## Ruínas no fundo da Geleira e do Campo de Cinzas.
var ruinas
var pira
## Como cada um se apresenta no coop: nome, título, mascote e aparência da conta (lobby.gd).
var lobby
## Mascotes dos colossos (raros, guardados na conta).
var mascotes
## Diário da temporada (ver diario.gd).
var diario
## Sino do anoitecer e música que sobe com o colosso (ver paisagem_sonora.gd).
var paisagem_sonora
## A Ordem do Pavio Apagado: quem vem com as levas, o duelo da Irmã Calada e a escolha do fim (ver ordem.gd).
var ordem
## O sino do fundo da névoa, a conversa do barqueiro e o pedaço de bronze do Tobias (ver pistas.gd).
var pistas
## Pegadas e marcas no chão (ver rastros.gd).
var rastros
## Nível do personagem, XP e árvore de habilidades (ver progressao.gd).
var progressao
## Brasa e orbes de XP no chão (ver drops.gd).
var drops
## Coleta nos enfeites do mapa (toda árvore, pedra e sal dá o recurso): scripts/coleta_cenario.gd
var coleta
## Galhos e pedrinhas soltos no chão (começo da partida sem recursos).
var coleta_chao
## Primeira temporada guiada (etapas no objetivo da vez): scripts/temporada_guiada.gd
var guiada
## O que os pets (mascotes e companheiros) fazem pelo dono, e a ordem Buscar: scripts/pets.gd
var pets
## Seta que aponta o alvo do tutorial e da temporada guiada: scripts/marca_guia.gd
var marca_guia
## Durante o _decorate: ids da coleta alinhados com os transforms de cada MultiMesh.
var _ids_cen := {}
## Conquistas e títulos da conta (ver conquistas.gd).
var conquistas
## Loja de cosméticos (ver loja.gd).
var loja
## Pesca e culinária (pontos de pesca e Fogueira da Vila).
var pesca
## Desafio da Semana (regras especiais e placar local).
var desafio
## Emotes e marcas no mapa.
var comunicacao
## Casas dos jogadores (móveis e baú pessoal).
var casas
var resgates
## O andarilho raro (Ruína Andante).
var ruina_andante
## Mercadores que pegam as armas quando um portão cai.
var defesa
## Som de fundo (vila, pássaros, vento, grilos).
var ambiente
## Moradores comuns que andam pela vila de dia.
var moradores
## Ninguém da vila atravessa construção nem passa por dentro de outra pessoa (multidao.gd).
var multidao
## Portões que abrem de manhã e fecham à noite, e a ronda dos vigias do lado de fora (patrulha.gd).
var patrulha
## Mundo mais vivo: festa/medo/conserto na vila, arbustos e água que reagem, encontros no caminho e bichos pequenos.
var vila_viva
var natureza
var encontros
var bichos_vila
## Bichos de enfeite soltos pelo mapa, no mar, nos lagos e no céu (fauna_viva.gd).
var fauna_viva
## Onde há flores no mapa (para as borboletas).
var flores := PackedVector3Array()
const FLORES := ["flores", "margaridas", "campainhas", "botoes_ouro"]
## Tela de carregamento (só enquanto o mundo é montado; null nos testes).
var carregando
## Entre o começo e o fim do _ready: o mundo ainda está pela metade.
var montando := true
## Uma cena (abertura/final) está com a câmera.
var camera_cena := false:
	set(v):
		camera_cena = v
		if v:
			_abrir_vista()
var cenas
## A quebra do Sino-Brasa no fim da temporada perdida (queda_sino.gd).
var queda
## O que só esta cena sabe do fim (pontos do Desafio, recorde do Sem Fim), para o resumo que abre no lobby.
var linha_do_fim := ""
## Modo foto com a câmera livre.
var camera_foto := false:
	set(v):
		camera_foto = v
		if v:
			_abrir_vista()
var modo_foto
## Menu de teste do desenvolvedor (F1). Ver teste_dev.gd.
var teste_dev
## Pedregulhos do Eco-de-Pedra e a Chuva de Brasas (impactos.gd).
var impactos
## Golpe próprio de cada terra, dos veteranos e dos grandes (golpes_terra.gd).
var golpes_terra
## Cenário da vila no estilo da arte (praça, casas, torres da muralha, estrada do portão principal).
var vila_arte
var bestiario
var sem_fim := false
var sem_fim_chefes := 0
## Combos entre ofícios feitos nesta partida.
var combos_feitos := 0
## Névoa que Sobe: tudo além deste raio (a partir do centro da vila) foi engolido pela névoa.
var raio_nevoa := NEVOA_INICIO
var nevoa_parede: MeshInstance3D
var nevoa_tampa: MeshInstance3D
var _sufoco := 0.0
var _clima_t := 0.0
var _ultimo_evento := ""
var voz
var ilda_heard := -1
var contract_done := false
var blessing_day := -1
var camera: Camera3D
## A ida da câmera até o que pode melhorar (espiada.gd).
var espiada
var sun: DirectionalLight3D
## A lua (luz direcional do lado oposto ao sol, só de noite). Ver scripts/iluminacao.gd.
var lua: DirectionalLight3D
## 0 = dia, 1 = noite (vai aos poucos; decide quem faz sombra, sol ou lua)
var _noite_luz := 0.0
var env: Environment
var mist_mat: StandardMaterial3D
var mist_node: MeshInstance3D
var hud
var menu
var forge
var altar
var is_night := false
var phase_left := DAY_LENGTH
var day := 1
var spawn_queue := 0
var spawn_timer := 0.0
## Quantos Enfumados por noite em relação à conta base (pedido de 10/12: o triplo).
const MULT_INIMIGOS := 3.0
## Ensaio de balanceamento com bots (21/12, docs/ensaio_balanceamento.md):
## Enfumados por noite e vida dos colossos crescem com o número de jogadores no coop.
const ENFUMADOS_COOP := 0.4
## Fração dos Enfumados nas noites de colosso (menos a do Silêncio, que tem a regra dela).
const ENFUMADOS_NOITE_COLOSSO := 0.75
const COLOSSO_COOP := 0.5
## Do 4º jogador em diante cada um pesa mais (ensaio, rodada 4: com 6 o Sino nunca caía e os colossos
## caíam em 1,5–3 min, enquanto o grupo de 3 já estava no ponto).
## Rodada 6: com 6 o Sino ainda ficava a 99%; subiram de 0,8 e 0,6.
const COLOSSO_COOP_GRANDE := 1.0
const ENFUMADOS_COOP_GRANDE := 0.9
## Na Noite sem Fim os colossos já vêm com 1,5x: com +50% por jogador o grupo de 3 perdia nas noites 8 e 10
## (rodada 5, Tecelão e Eco com 4.800–5.400 de vida).
const COLOSSO_COOP_SEM_FIM := 0.3
## Rodada 6: o grupo de 3 da Noite sem Fim ainda perdia nas noites 10 e 12 pelos Enfumados (180–210 na noite,
## dois portões caídos) enquanto cuidava do colosso. Até o 3º jogador cada um soma +20% (era +40%).
const ENFUMADOS_COOP_SEM_FIM := 0.2


## Multiplicador do coop: `ate3` por jogador a mais até o 3º, `depois` por jogador do 4º em diante.
func fator_coop(ate3: float, depois: float) -> float:
	var n := jogadores_na_partida()
	return 1.0 + ate3 * float(mini(n, 3) - 1) + depois * float(maxi(0, n - 3))
## Na Noite sem Fim o Silêncio já vem com 1,75x de vida: com +35% por jogador o coop de 3 perdia na noite 20.
const SILENCIO_COOP_SEM_FIM := 0.25
## Sozinho o Silêncio chegava à vila com ~900 de vida e derrubava o Sino (cada golpe tira 20%): na Chama Firme
## o bot perdeu a noite 20 em 2 de 3 sementes depois dos golpes novos (PR 158). 2.600 -> ~1.900.
const SILENCIO_SOLO := 0.73
## Com o triplo de Enfumados a brasa triplicou: os comuns deixam só uma parte (sorteada), elites e colossos não mudam.
## Era metade; com a leva a mais (LEVA_A_MAIS) caiu para 0,4 e a noite rende a mesma brasa de antes.
const BRASA_COMUNS := 0.4
## Força dos Enfumados por noite depois da noite 10. Foi 0,08 no 1º ajuste; com a corrida mais lenta
## (PR 131) o solo da Noite sem Fim perdia nas noites 10–13, então voltou a 0,05.
const FORCA_DEPOIS_10 := 0.05
var state := "playing"  # playing, lost, won
var plateaus: Array = []  # regiões (biomas): [{"centro": Vector3, "raio": float, "nome": String, "bioma": String}]
## Chapadas de fora (as 4 primeiras e os 4 ninhos), com centro, raio, recursos, guardas e baú.
var regioes: Array = []
## Pontas das trilhas de terra (para não pôr pedras no caminho).
var pontas: Array[Vector3] = []
## Trilhas de terra, como pares [início, fim] (para o mapa e para não pôr nada em cima).
var pontes: Array = []
## Lagos, como pares [centro, raio].
var lagos: Array = []
## Corpo de cada lago (barra a entrada; congelado vira piso, ver clima_mapa.gd).
var corpos_lagos: Array = []
## Relevo do chão (morros, penhascos, rampas). Ver relevo.gd.
var relevo
## Movimento no mapa (vulcão, folhas, vaga-lumes, pássaros). Ver vida_mapa.gd.
var vida_mapa
## Barcas e Pedras-Portal para as ilhas do outro lado do mar. Ver travessia.gd.
var travessia
## Pilares de Brasa, peças do artefato, Portais do Guardião, Arenas e acampamentos de cada terra.
var exploracao
var destaques
## O que os portais fazem perto do jogador: acordar, zumbir e a travessia (portais.gd).
var portais
## Setas e martelos em cima das construções que podem melhorar ou pedem conserto (avisos_obras.gd).
var avisos_obras
## Munição das torres-brasa: receitas do Ivo e tela da torre (municao.gd).
var municao
## A construção ou formação grande de cada bioma, visível de longe (ver marcos.gd).
var marcos
## Conjuntos de cenário com chão próprio: poças com junco, lava, gelo à mostra (ver cantos.gd).
var cantos
## Ninho de onde sobe o colosso desta noite (índice em NINHOS).
var ninho_atual := -1
var chests: Array = []
var guards: Array = []  # [{"area": int, "tipo": String, "no": Node}]
## O mundo está montado e o sino ainda não tocou: o tempo fica parado enquanto os convidados terminam de montar o deles.
var preparo := false
## Baú da Vila: o estoque da partida inteira (um só, compartilhado no coop), ao lado da forja.
var bau_vila
## Terrenos parados da Serraria e da Pedreira: {"serraria": Station, "pedreira": Station}.
var lotes := {}
## Inventário (I) e a tela do Baú da Vila.
var inventario
## Bagagem: o que o anfitrião escolheu levar no lobby (ids de Game.ITENS_INICIAIS).
var escolhidos: Array = []
var muralha_nivel := 1
## Nível das torres-brasa e das produtoras (Serraria e Pedreira), para todas de uma vez.
var torres_nivel := 1
var produtoras_nivel := 1
var ivo
var nena
## Nível das oficinas do Ivo (armas) e da Nena (armaduras), e do treino dos vigias.
var oficinas := {"ivo": 1, "nena": 1}
var vigias_nivel := 1

# ---- coop online (ver rede.gd)
## Semente do mundo: o convidado monta o mesmo mundo do anfitrião a partir dela.
var semente := 0
## No convidado: já montou o mundo e está trocando fotografias com o anfitrião.
var pronto_na_rede := false
## Outros jogadores. No anfitrião: os convidados (por id de rede). No convidado: os demais, inclusive o anfitrião (id 1).
var remotos := {}
## Só no convidado: cópias do que o anfitrião simula, pelo id que ele mandou.
var inimigos_rede := {}
## Rugidos que chegaram antes da primeira foto do chefe (impactos.gd): {id: quando, em ms}.
var rugidos_rede := {}
## Quem morreu há pouco (id -> até quando, em ms). Vai na foto: a última vida que o convidado viu quase nunca é zero, e sem
## isso o inimigo só sumia da tela dele, sem cair.
var _mortos := {}
var estruturas_rede := {}
var armas_rede := {}
var ancoras_rede := {}
## Ação de um convidado sendo executada agora pelo anfitrião (para menus e avisos irem para ele).
var ator_rede = null
var peer_rede := 0
## Menus abertos para convidados: as ações de cada opção ficam aqui, no anfitrião.
var menus_remotos := {}
## No convidado: texto do colosso que o anfitrião mandou para o HUD.
var boss_texto := ""
## Coop (convidado): dados do colosso vindos do anfitrião (ver boss.boss_info).
var boss_info := {}
var _foto_anterior := {}
var ultima_foto_lenta := {}
## Convidado: a próxima foto lenta traz de uma vez a vila que já estava de pé (acabou de entrar, ou o sino tocou depois de o
## anfitrião retomar um salvamento). Até lá nada do que aparece é obra nova (Obra.em_jogo).
var esperando_vila := false


func _ready() -> void:
	if Game.partida.is_empty() and get_tree().current_scene == self:
		_abrir_no_lobby()
		return
	get_tree().set_auto_accept_quit(false)
	Rede.main = self
	Game.main_ref = self
	carregando = CarregandoScript.abrir(self)
	ArteFosca.aplicar_globais()
	desafio = DesafioScript.new()
	desafio.main = self
	add_child(desafio)
	if not Rede.cliente():
		desafio.ativar(Game.desafio_semana)
	semente = _semente_da_partida()
	rng.seed = semente
	Game.reset()
	ProgressaoScript.abrir_partida(Rede.partida if Rede.cliente() else String(Game.partida.get("id", "")))
	Fx.world = self
	_build_environment()
	coleta = ColetaScript.new()
	coleta.name = "ColetaCenario"
	coleta.main = self
	add_child(coleta)
	_build_world()
	_carregou(0.315, "Levantando a vila...")

	dificuldade = String(Game.partida.get("dificuldade", Save.account.get("dificuldade", Game.DIFICULDADE_PADRAO)))
	if not Game.DIFICULDADES.has(dificuldade) or not dificuldade_liberada(dificuldade) or desafio.ativo:
		dificuldade = Game.DIFICULDADE_PADRAO  # o desafio é sempre em Chama Firme, para ser igual para todos
	bell = BellScript.new()
	add_child(bell)
	bell.destroyed.connect(_on_bell_destroyed)
	bell.max_health = bell.vida_maxima()
	bell.health = bell.max_health

	forge = StationScript.new()
	forge.kind = "forja"
	add_child(forge)
	forge.global_position = PlantaVila.FORJA
	forge.rotation.y = -0.4
	bau_vila = StationScript.new()
	bau_vila.kind = "bau_vila"
	add_child(bau_vila)
	bau_vila.global_position = PlantaVila.BAU_VILA
	bau_vila.rotation.y = -0.35
	altar = StationScript.new()
	altar.kind = "altar"
	add_child(altar)
	altar.global_position = PlantaVila.ALTAR
	for k in PlantaVila.PRODUTORAS:
		var lote = StationScript.new()
		lote.kind = "lote_" + k
		add_child(lote)
		lote.global_position = PlantaVila.PRODUTORAS[k]
		lote.rotation.y = PlantaVila.giro_produtora(k)
		lotes[k] = lote
	ivo = NpcScript.new()
	ivo.kind = "ivo"
	add_child(ivo)
	ivo.global_position = PlantaVila.IVO
	ivo.rotation.y = PlantaVila.giro_de_quem_atende(PlantaVila.IVO)
	nena = NpcScript.new()
	nena.kind = "nena"
	add_child(nena)
	nena.global_position = PlantaVila.NENA
	nena.rotation.y = PlantaVila.giro_de_quem_atende(PlantaVila.NENA)  # com o curtume atrás (npc.gd)
	set_oficina("ivo", 1)
	set_oficina("nena", 1)
	_carregou(0.345)

	ilda = NpcScript.new()
	ilda.kind = "ilda"
	add_child(ilda)
	ilda.global_position = PlantaVila.ILDA
	ilda.rotation.y = PlantaVila.giro_de_quem_atende(PlantaVila.ILDA)
	voz = NpcScript.new()
	voz.kind = "voz"
	add_child(voz)
	var ruins_a := deg_to_rad(315.0)
	voz.global_position = Vector3(cos(ruins_a), 0, sin(ruins_a)) * OUTER_DIST + Vector3(3.0, 0, 3.0)
	tobias = NpcScript.new()
	tobias.kind = "tobias"
	add_child(tobias)
	tobias.max_health = CaravanaScript.VIDA
	caravana = CaravanaScript.new()
	caravana.main = self
	add_child(caravana)
	pipa = NpcScript.new()
	pipa.kind = "pipa"
	add_child(pipa)
	pipa.global_position = PlantaVila.PIPA
	pipa.rotation.y = PlantaVila.giro_de_quem_atende(PlantaVila.PIPA)
	quadro = NpcScript.new()
	quadro.kind = "quadro"
	add_child(quadro)
	quadro.global_position = PlantaVila.QUADRO_RENOME
	_enfeitar_vila(Save.nivel_renome())
	tutorial = TutorialScript.new()
	tutorial.main = self
	add_child(tutorial)
	votacao = VotacaoScript.new()
	votacao.main = self
	add_child(votacao)
	_update_caravan()
	montarias = MontariasScript.new()
	montarias.main = self
	add_child(montarias)
	if not Rede.cliente():
		montarias.povoar()
	masmorra = MasmorraScript.new()
	masmorra.main = self
	add_child(masmorra)
	tempo = TempoScript.new()
	tempo.main = self
	add_child(tempo)
	missoes = MissoesScript.new()
	missoes.main = self
	add_child(missoes)
	ruinas = RuinasScript.new()
	ruinas.main = self
	add_child(ruinas)
	pira = PiraScript.new()
	pira.main = self
	add_child(pira)
	add_child(travessia)
	travessia.montar()
	_carregou(0.37, "", 0.45)
	exploracao = ExploracaoScript.new()
	exploracao.main = self
	add_child(exploracao)
	exploracao.montar()
	_carregou(0.455)
	marcos = MarcosScript.new()
	marcos.main = self
	add_child(marcos)
	marcos.montar()
	_carregou(0.485, "Chamando os moradores...")
	lobby = LobbyScript.new()
	lobby.main = self
	add_child(lobby)
	mascotes = MascotesScript.new()
	mascotes.main = self
	add_child(mascotes)
	diario = DiarioScript.new()
	diario.main = self
	add_child(diario)
	paisagem_sonora = PaisagemSonoraScript.new()
	paisagem_sonora.main = self
	add_child(paisagem_sonora)
	pistas = PistasScript.new()
	pistas.main = self
	add_child(pistas)
	ordem = OrdemScript.new()
	ordem.main = self
	add_child(ordem)
	rastros = RastrosScript.new()
	rastros.main = self
	add_child(rastros)
	progressao = ProgressaoScript.new()
	progressao.main = self
	add_child(progressao)
	drops = DropsScript.new()
	drops.main = self
	add_child(drops)
	guiada = GuiadaScript.new()
	guiada.main = self
	add_child(guiada)
	pets = PetsScript.new()
	pets.main = self
	add_child(pets)
	marca_guia = MarcaGuiaScript.new()
	marca_guia.main = self
	add_child(marca_guia)
	conquistas = ConquistasScript.new()
	conquistas.main = self
	add_child(conquistas)
	loja = LojaScript.new()
	loja.main = self
	add_child(loja)
	pesca = PescaScript.new()
	pesca.main = self
	add_child(pesca)
	casas = CasasScript.new()
	casas.main = self
	add_child(casas)
	resgates = ResgatesScript.new()
	resgates.main = self
	add_child(resgates)
	ruina_andante = RuinaAndanteScript.new()
	ruina_andante.main = self
	add_child(ruina_andante)
	defesa = DefesaScript.new()
	defesa.main = self
	add_child(defesa)
	ambiente = AmbienteScript.new()
	ambiente.main = self
	add_child(ambiente)
	bestiario = BestiarioScript.new()
	bestiario.main = self
	add_child(bestiario)
	comunicacao = ComunicacaoScript.new()
	comunicacao.main = self
	add_child(comunicacao)

	multidao = MultidaoScript.new()
	multidao.main = self
	add_child(multidao)
	_carregou(0.5, "Erguendo a muralha...")
	_build_walls()
	vila_arte = VilaArteScript.new()
	vila_arte.name = "VilaArte"
	vila_arte.main = self
	add_child(vila_arte)
	vila_arte.montar()
	_carregou(0.53, "Plantando o bosque...")
	_scatter_resources()
	_carregou(0.56, "Espalhando pedras e flores...", 0.655)
	natureza = NaturezaVivaScript.new()
	natureza.main = self
	add_child(natureza)
	natureza.montar()
	_decorate()
	_carregou(0.66)
	_assentar(self)
	coleta.fixar_transforms()
	cantos = CantosScript.new()
	cantos.montar(self)
	# antes das pedras: elas saem de cima do que está em destaque
	destaques = DestaquesScript.new()
	destaques.name = "Destaques"
	destaques.main = self
	add_child(destaques)
	destaques.montar()
	portais = PortaisScript.new()
	portais.name = "Portais"
	portais.main = self
	add_child(portais)
	portais.abrir_vista()
	municao = MunicaoScript.new()
	municao.name = "Municao"
	municao.main = self
	add_child(municao)
	avisos_obras = AvisosObrasScript.new()
	avisos_obras.name = "AvisosObras"
	avisos_obras.main = self
	add_child(avisos_obras)
	_carregou(0.67, "", 0.81)
	pedras = PedrasScript.new()
	pedras.montar(self)
	Modelos.acertar_trocas(get_tree())
	acamp_solido = AcampSolidoScript.new()
	acamp_solido.montar(self)
	_carregou(0.815, "Soltando os bichos...")
	coleta_chao = ColetaChaoScript.new()
	coleta_chao.name = "ColetaChao"
	coleta_chao.main = self
	add_child(coleta_chao)
	coleta_chao.montar()
	vida_mapa = VidaMapaScript.new()
	vida_mapa.main = self
	add_child(vida_mapa)
	vida_mapa.montar()
	add_child(ParticulasFixasScript.new())
	var luzes_mata := LuzesMataScript.new()
	luzes_mata.main = self
	add_child(luzes_mata)
	luzes_mata.montar()
	var lanternas := LanternasScript.new()
	lanternas.main = self
	add_child(lanternas)
	lanternas.montar()
	clima = ClimaMapaScript.new()
	clima.main = self
	add_child(clima)
	clima.montar()
	incendios = IncendiosScript.new()
	incendios.main = self
	add_child(incendios)
	brigada = BrigadaScript.new()
	brigada.main = self
	add_child(brigada)
	peixes = PeixesScript.new()
	peixes.main = self
	add_child(peixes)
	peixes.montar()
	if Visual.ligado and DisplayServer.get_name() != "headless":
		var grama = load("res://scripts/grama.gd").new()
		grama.main = self
		add_child(grama)
	_carregou(0.82, "Acendendo as fogueiras...")
	bell.sombra_da_luz(self)
	encontros = EncontrosScript.new()
	encontros.main = self
	add_child(encontros)
	encontros.montar()
	patrulha = PatrulhaScript.new()
	patrulha.main = self
	add_child(patrulha)
	patrulha.montar()
	fogos = FogosVilaScript.new()
	fogos.main = self
	add_child(fogos)
	abrigo = AbrigoScript.new()
	abrigo.main = self
	add_child(abrigo)
	abrigo.montar()
	moradores = MoradoresScript.new()
	moradores.main = self
	add_child(moradores)
	moradores.montar()
	vila_viva = VilaVivaScript.new()
	vila_viva.main = self
	add_child(vila_viva)
	vila_viva.montar()
	bichos_vila = BichosVilaScript.new()
	bichos_vila.main = self
	add_child(bichos_vila)
	bichos_vila.montar()
	fauna_viva = FaunaVivaScript.new()
	fauna_viva.main = self
	add_child(fauna_viva)
	fauna_viva.montar()
	_carregou(0.85, "", 0.935)
	_populate_camps()
	if Rede.cliente():
		# no convidado, quem simula os Enfumados é o anfitrião
		for e in get_tree().get_nodes_in_group("enemies"):
			e.remove_from_group("enemies")
			e.remove_from_group("hittable")
			e.queue_free()
		guards.clear()

	_carregou(0.94, "Vestindo o viajante...")
	player = PlayerScript.new()
	player.main = self
	player.personagem = VisualJogadorScript.codigo_da_conta()
	add_child(player)
	player.spawn_point = Vector3(0, 1, 6)
	player.global_position = player.spawn_point
	if casas.casa_de(1) != null and not Rede.cliente():
		casas._mudou(1)
		player.global_position = Vector3(0, 1, 6)

	camera = Camera3D.new()
	camera.fov = 50.0
	add_child(camera)
	alcance = AlcanceScript.new()
	alcance.main = self
	camera.global_position = player.global_position + CAMERA_OFFSET
	camera.look_at(player.global_position)

	hud = HudScript.new()
	add_child(hud)
	espiada = EspiadaScript.new()
	espiada.main = self
	add_child(espiada)
	doma = DomaScript.new()
	doma.main = self
	add_child(doma)
	hud.ganhos.main = self
	hud.minimapa.main = self
	_apply_cosmetic()
	menu = MenuScript.new()
	add_child(menu)
	inventario = InventarioScript.new()
	inventario.main = self
	add_child(inventario)
	cenas = CenasScript.new()
	cenas.main = self
	add_child(cenas)
	queda = QuedaSinoScript.new()
	queda.main = self
	add_child(queda)
	modo_foto = ModoFotoScript.new()
	modo_foto.main = self
	add_child(modo_foto)
	impactos = ImpactosScript.new()
	impactos.main = self
	add_child(impactos)
	golpes_terra = GolpesTerraScript.new()
	golpes_terra.main = self
	add_child(golpes_terra)
	teste_dev = TesteDevScript.new()
	teste_dev.main = self
	add_child(teste_dev)
	Qualidade.aplicar(self)
	Game.diagnostico.estado_do_jogo = _estado_para_relatorio
	Game.diagnostico.avisar = _aviso_do_relatorio
	if Rede.cliente():
		_entrar_como_convidado()
	elif Rede.host():
		# quem conectou enquanto este computador montava o mundo
		Rede.chamar_todos(semente, ProgressaoScript.partida_id)
	if not Game.partida.is_empty():
		_enter_preparo()  # o sino toca quando a sala inteira estiver no mundo (ver _esperar_sala)
	_carregou(0.96, "", 0.97)
	if carregando != null:
		AqueceVfx.tudo(carregando, player.global_position, _andou)
	var movimento := MovimentoScript.new()
	movimento.name = "MovimentoMenus"
	add_child(movimento)
	movimento.ligar()
	PreparoMapa.soltar()
	montando = false


## O jogo abre no lobby (cena_lobby.gd). Esta cena só monta o mundo quando ele mandou uma partida (Game.partida) ou
## quando está dentro de outra cena, nos testes.
func _abrir_no_lobby() -> void:
	set_process(false)
	set_process_unhandled_input(false)
	get_tree().change_scene_to_file.call_deferred(Game.CENA_LOBBY)


## A cena no ar é o lobby? (cena_lobby.gd responde que sim)
func no_lobby() -> bool:
	return false


## O mundo é sorteado por quem começa a partida, no lobby; o do desafio é o mesmo para todos na semana.
func _semente_da_partida() -> int:
	if Rede.cliente() and Rede.semente != 0:
		return Rede.semente
	if desafio.ativo:
		return DesafioScript.semente_de(desafio.semana)
	var guardada := int(Game.partida.get("semente", 0))
	return guardada if guardada != 0 else randi()


## Avança a tela de carregamento, quando há uma. As frações vieram de medir a montagem. `ate` é onde termina a etapa que
## começa aqui: o que demora dentro dela diz quanto já fez com _andou(), para a barra nunca ficar parada.
var _etapa := Vector2.ZERO
## Para medir (tests/montagem.tscn): com uma lista aqui, cada etapa anota [fração, ms, texto].
static var medidas = null
func _carregou(fracao: float, texto: String = "", ate: float = 0.0) -> void:
	if medidas != null:
		medidas.append([fracao, Time.get_ticks_msec(), texto])
	_etapa = Vector2(fracao, maxf(ate, fracao))
	PreparoMapa.seguir()
	if carregando != null:
		carregando.passo(fracao, texto)


## Quanto da etapa atual já foi (0 a 1).
func _andou(parte: float) -> void:
	if ensaiando:
		andamento = lerpf(_etapa.x, _etapa.y, parte)
		return
	PreparoMapa.seguir()
	if carregando != null:
		carregando.passo(lerpf(_etapa.x, _etapa.y, parte))


# ---------------------------------------------------------------- mundo

func _build_environment() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = DAY_SKY
	# céu pintado (scripts/ceu.gd): um para cada clima, com as cores da hora do dia
	ceu_pintado = CeuScript.new(ShaderMaterial.new())
	var ceu_sky := Sky.new()
	ceu_sky.sky_material = ceu_pintado.mat
	ceu_sky.radiance_size = Sky.RADIANCE_SIZE_32
	env.sky = ceu_sky
	env.background_mode = Environment.BG_SKY
	env.fog_sky_affect = 0.35
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.74, 0.82)
	env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 0.95
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.08
	env.fog_enabled = true
	env.fog_light_color = DAY_SKY
	env.fog_density = 0.0025
	env.fog_height = -20.0
	env.fog_height_density = 0.15
	if Visual.ligado and bool(Game.settings.get("pos", true)):
		# brilho nas brasas e no que tem luz própria, sombra de contato nos cantos e cores mais quentes
		env.glow_enabled = true
		env.glow_intensity = 0.5
		env.glow_strength = 0.9
		env.glow_bloom = 0.0
		env.glow_hdr_threshold = 1.1
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		env.ssao_enabled = true
		env.ssao_radius = 1.4
		env.ssao_intensity = 1.6
		env.ssao_light_affect = 0.15
		env.adjustment_saturation = 0.97
		env.adjustment_contrast = 1.1
		env.adjustment_color_correction = _correcao_de_cor()
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	# sol da esquerda, lua da direita; sombra com penumbra (nítida no pé, macia longe do chão)
	var ceu: Array = Iluminacao.montar_ceu(self)
	sun = ceu[0]
	lua = ceu[1]

	# o mar de névoa (Névoa Funda) em volta e abaixo da terra
	var mist := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(MAPA_RAIO * 4.0, MAPA_RAIO * 4.0)
	mist.mesh = plane
	mist_mat = StandardMaterial3D.new()
	mist_mat.albedo_color = DAY_MIST
	mist_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mist_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	# o plano usa a névoa pintada (scripts/nevoa.gdshader); mist_mat guarda a cor da hora (outros leem)
	mist.material_override = _material_nevoa(0, DAY_MIST)
	mist.position = Vector3(0, MAR_Y, 0)
	add_child(mist)
	mist_node = mist
	_montar_nevoa_que_sobe()


## Liga ou desliga na hora o brilho, a sombra de contato e a curva de cor (Opções).
## Serve também para descobrir se algum desses efeitos dá problema na placa de vídeo.
func _aplicar_pos() -> void:
	if env == null:
		return
	var on := Visual.ligado and bool(Game.settings.get("pos", true))
	env.glow_enabled = on
	env.ssao_enabled = on
	env.adjustment_color_correction = _correcao_de_cor() if on else null
	if on:
		env.glow_intensity = 0.5
		env.glow_strength = 0.9
		env.glow_bloom = 0.0
		env.glow_hdr_threshold = 1.1
		env.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		env.ssao_radius = 1.4
		env.ssao_intensity = 1.6
		env.ssao_light_affect = 0.15


## Curva de cor do visual estilizado: sombras puxadas para o lilás e luzes para o âmbar,
## como na arte de Vaurel.
func _correcao_de_cor() -> GradientTexture1D:
	var g := Gradient.new()
	g.set_color(0, Color(0.05, 0.03, 0.09))
	g.add_point(0.35, Color(0.33, 0.29, 0.36))
	g.add_point(0.7, Color(0.74, 0.7, 0.64))
	g.set_color(g.get_point_count() - 1, Color(1.0, 0.97, 0.9))
	var t := GradientTexture1D.new()
	t.gradient = g
	t.width = 256
	return t


## Material da névoa pintada: 0 mar de névoa, 1 parede, 2 tampa. A cor acompanha a hora em
## _atualizar_nevoa_pintada (antes era uma cor fixa clara, que de noite virava faixa cinza no horizonte).
var _nevoas_pintadas: Array = []


func _material_nevoa(forma: int, cor: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://scripts/nevoa.gdshader")
	m.set_shader_parameter("forma", forma)
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("longe_inicio", MAPA_RAIO * 1.05)
	m.set_shader_parameter("longe_fim", MAPA_RAIO * 1.85)
	m.set_meta("alfa", cor.a)
	m.set_meta("claro", 0.0 if forma == 0 else 0.06)
	_nevoas_pintadas.append(m)
	return m


func _atualizar_nevoa_pintada() -> void:
	var base: Color = mist_mat.albedo_color
	for m in _nevoas_pintadas:
		var c := base.lightened(float(m.get_meta("claro")))
		c.a = float(m.get_meta("alfa"))
		m.set_shader_parameter("cor", c)
		m.set_shader_parameter("cor_longe", env.background_color)


func _montar_nevoa_que_sobe() -> void:
	var mat := _material_nevoa(1, Color(0.8, 0.82, 0.88, 0.6))
	# parede de névoa no limite
	var cil := CylinderMesh.new()
	cil.top_radius = 1.0
	cil.bottom_radius = 1.0
	cil.height = 90.0
	cil.cap_top = false
	cil.cap_bottom = false
	cil.radial_segments = 96
	nevoa_parede = MeshInstance3D.new()
	nevoa_parede.mesh = cil
	nevoa_parede.material_override = mat
	add_child(nevoa_parede)
	nevoa_parede.position.y = 0.0
	# tampa de névoa espessa por cima de tudo que foi engolido (um anel de raio 1 até 3; a escala ajusta)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 96
	for i in n:
		var a0 := TAU * i / n
		var a1 := TAU * (i + 1) / n
		var p0 := Vector3(cos(a0), 0, sin(a0))
		var p1 := Vector3(cos(a1), 0, sin(a1))
		st.add_vertex(p0)
		st.add_vertex(p1 * 3.0)
		st.add_vertex(p0 * 3.0)
		st.add_vertex(p0)
		st.add_vertex(p1)
		st.add_vertex(p1 * 3.0)
	var tampa_mat := _material_nevoa(2, Color(0.82, 0.84, 0.9, 0.82))
	nevoa_tampa = MeshInstance3D.new()
	nevoa_tampa.mesh = st.commit()
	nevoa_tampa.material_override = tampa_mat
	add_child(nevoa_tampa)
	nevoa_tampa.position.y = 2.5
	_ajustar_nevoa_visual()


func _ajustar_nevoa_visual() -> void:
	nevoa_parede.scale = Vector3(raio_nevoa, 1.0, raio_nevoa)
	nevoa_tampa.scale = Vector3(raio_nevoa, 1.0, raio_nevoa)


func raio_nevoa_no_dia(d: int) -> float:
	var passo := NEVOA_PASSO * (2.0 if desafio.tem("nevoa_apressada") else 1.0)
	return maxf(NEVOA_MIN, NEVOA_INICIO - passo * float(maxi(d, 1) - 1))


## Segundos de um dia (o Desafio "Dias Curtos" encurta).
func duracao_dia() -> float:
	return DAY_LENGTH * (0.7 if desafio.tem("dias_curtos") else 1.0)


## A névoa avança: recursos e baús além do raio somem. Devolve os nomes das regiões engolidas agora.
func avancar_nevoa(novo_raio: float) -> Array:
	var antes := raio_nevoa
	raio_nevoa = novo_raio
	_ajustar_nevoa_visual()
	var engolidas: Array = []
	for pl in plateaus:
		var dist: float = Util.flat_dist(pl["centro"], Vector3.ZERO)
		if dist > novo_raio and dist <= antes:
			engolidas.append(pl["nome"])
	if not Rede.cliente():
		for r in get_tree().get_nodes_in_group("recursos"):
			if not r.engolido and Util.flat_dist(r.global_position, Vector3.ZERO) > novo_raio:
				r.engolir()
	return engolidas


func na_nevoa(pos: Vector3) -> bool:
	return Util.flat_dist(pos, Vector3.ZERO) > raio_nevoa


## Quem fica dentro da névoa engolida perde vida aos poucos (anfitrião ou solo calcula).
func _sufocar(delta: float) -> void:
	_sufoco -= delta
	if _sufoco > 0.0:
		return
	_sufoco = 1.0
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead or p.mist_left > 0.0 or not na_nevoa(p.global_position) or masmorra.dentro(p.global_position):
			continue
		p.take_damage(NEVOA_DANO)
		var aviso := "A névoa engoliu esta terra e sufoca você! Volte para perto da vila."
		if p == player:
			hud.toast(aviso)
		elif Rede.host():
			Rede.aviso.rpc_id(p.peer_id, aviso, false, 0.0)


## Lado (em quadrados de relevo.PASSO m) de cada ladrilho das malhas do chão e do mar: 24 = 48 m.
const CHAO_LADRILHO := 24


## Chão contínuo com relevo: colisor de altura (HeightMapShape3D) e uma malha em grade pintada pelo
## bioma de cada ponto, com rocha nas encostas íngremes. Na beira, um paredão desce até a névoa.
var corpo_chao: StaticBody3D  # o colisor do relevo, que passo_relevo.gd tira da conta no chão manso
func _montar_chao(conta: Dictionary) -> void:
	var chao := StaticBody3D.new()
	corpo_chao = chao
	chao.name = "Chao"
	chao.set_meta("relevo", true)
	chao.set_meta("escalavel", true)  # encosta íngreme demais para andar: sobe escalando (player._escalar)
	add_child(chao)
	var passo: float = relevo.PASSO
	var lado: int = relevo.lado
	# colisão: a grade do relevo, numa escala uniforme do tamanho do passo
	var hm := HeightMapShape3D.new()
	hm.map_width = lado
	hm.map_depth = lado
	hm.map_data = conta["alturas"]
	var cs := CollisionShape3D.new()
	cs.shape = hm
	cs.scale = Vector3.ONE * passo
	chao.add_child(cs)
	# a malha vai em ladrilhos: a placa de vídeo só desenha os que a câmera e a sombra alcançam. Numa peça só, os
	# ~600 mil triângulos do mapa inteiro entravam em cada passada de todo quadro (cor, profundidade e sombra)
	var mat_chao := ChaoScript.material()
	var formato := Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT | Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM1_SHIFT
	for ladrilho in conta["ladrilhos"]:
		var malha_chao := ArrayMesh.new()
		malha_chao.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ladrilho, [], {}, formato)
		var mi := MeshInstance3D.new()
		mi.mesh = malha_chao
		mi.material_override = mat_chao
		chao.add_child(mi)
	# paredão da beira: da altura do chão até sumir no mar de névoa
	var pa := SurfaceTool.new()
	pa.begin(Mesh.PRIMITIVE_TRIANGLES)
	var voltas := 360
	for k in voltas + 1:
		var ang := TAU * k / voltas
		var dir := Vector3(cos(ang), 0, sin(ang))
		var topo := dir * MAPA_RAIO
		topo.y = relevo.altura(topo * 0.999)
		var fundo := dir * (MAPA_RAIO * 0.9 + 6.0 * sin(ang * 7.0))
		fundo.y = -70.0
		pa.set_normal(dir)
		pa.set_uv(Vector2(float(k) / 6.0, 0.0))
		pa.add_vertex(topo)
		pa.set_normal(dir)
		pa.set_uv(Vector2(float(k) / 6.0, (topo.y + 70.0) / 8.0))
		pa.add_vertex(fundo)
	for k in voltas:
		var a := k * 2
		for i in [a, a + 2, a + 1, a + 1, a + 2, a + 3]:
			pa.add_index(i)
	var parede := MeshInstance3D.new()
	parede.mesh = pa.commit()
	parede.material_override = ChaoScript.material_paredao()
	chao.add_child(parede)


## O que _montar_chao precisa: {"alturas" da colisão, "ladrilhos": as malhas, ainda em listas}. Ver planejar().
func _conta_do_chao() -> Dictionary:
	var lado: int = relevo.lado
	var dados := PackedFloat32Array()
	dados.resize(lado * lado)
	for i in lado * lado:
		dados[i] = relevo.alturas[i] / relevo.PASSO
	var ruido := FastNoiseLite.new()
	ruido.seed = semente
	ruido.frequency = 0.03
	var barrancos := _barrancos()
	var ladrilhos: Array = []
	for bz in range(0, lado - 1, CHAO_LADRILHO):
		if desistir:
			return {}
		_andou(float(bz) / lado)
		for bx in range(0, lado - 1, CHAO_LADRILHO):
			var l := _ladrilho_do_chao(bx, bz, ruido, barrancos)
			if not l.is_empty():
				ladrilhos.append(l)
	return {"alturas": dados, "ladrilhos": ladrilhos}


## Quanto cada ponto da grade encosta num barranco: a subida (ao quadrado) do mais íngreme dos seis triângulos em volta
## dele. O triângulo íngreme vira rocha inteiro e ela some nos vizinhos; medida em cada triângulo, no shader, a rocha
## aparecia em facetas cinza de borda reta no meio da neve.
func _barrancos() -> PackedFloat32Array:
	var lado: int = relevo.lado
	var alt: PackedFloat32Array = relevo.alturas
	var r := PackedFloat32Array()
	r.resize(lado * lado)
	for iz in lado - 1:
		for a in range(iz * lado, iz * lado + lado - 1):
			var c := a + lado
			var ab := alt[a + 1] - alt[a]
			var ac := alt[c] - alt[a]
			var cd := alt[c + 1] - alt[c]
			var bd := alt[c + 1] - alt[a + 1]
			var s1 := ab * ab + ac * ac
			var s2 := cd * cd + bd * bd
			var s := maxf(s1, s2)
			r[a] = maxf(r[a], s1)
			r[a + 1] = maxf(r[a + 1], s)
			r[c] = maxf(r[c], s)
			r[c + 1] = maxf(r[c + 1], s2)
	return r


## Um ladrilho da malha do chão (CHAO_LADRILHO × CHAO_LADRILHO quadrados da grade a partir de bx, bz), pintado pelo
## bioma de cada ponto. Devolve as listas da malha, ou [] quando o ladrilho inteiro cai fora do mapa.
func _ladrilho_do_chao(bx: int, bz: int, ruido: FastNoiseLite, barrancos: PackedFloat32Array) -> Array:
	var passo: float = relevo.PASSO
	var n: int = relevo.n
	var lado: int = relevo.lado
	var fim_x := mini(bx + CHAO_LADRILHO, lado - 1)
	var fim_z := mini(bz + CHAO_LADRILHO, lado - 1)
	var largura := fim_x - bx + 1
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_custom_format(0, SurfaceTool.CUSTOM_RGBA_FLOAT)
	st.set_custom_format(1, SurfaceTool.CUSTOM_RGBA_FLOAT)
	var tem := false
	for iz in range(bz, fim_z):
		for ix in range(bx, fim_x):
			var x0 := (ix - n) * passo
			var z0 := (iz - n) * passo
			# quadrado da grade com algum canto dentro do mapa
			var dentro := false
			for c in [Vector2(x0, z0), Vector2(x0 + passo, z0), Vector2(x0, z0 + passo), Vector2(x0 + passo, z0 + passo)]:
				if c.length() <= MAPA_RAIO:
					dentro = true
			if not dentro:
				continue
			tem = true
			var a := (iz - bz) * largura + (ix - bx)
			var b := a + 1
			var c2 := a + largura
			var d := c2 + 1
			for k in [a, b, c2, b, d, c2]:
				st.add_index(k)
	if not tem:
		return []
	var alt: PackedFloat32Array = relevo.alturas
	for iz in range(bz, fim_z + 1):
		for ix in range(bx, fim_x + 1):
			var p := Vector3((ix - n) * passo, 0, (iz - n) * passo)
			var cel := iz * lado + ix
			if Vector2(p.x, p.z).length() > MAPA_RAIO:
				p = p.normalized() * MAPA_RAIO
				# fora do círculo: usa a célula da grade mais perto da beira
				cel = clampi(roundi(p.z / passo) + n, 0, lado - 1) * lado + clampi(roundi(p.x / passo) + n, 0, lado - 1)
			var i := iz * lado + ix
			p.y = alt[i]
			var hx: float = alt[mini(i + 1, iz * lado + lado - 1)] - alt[maxi(i - 1, iz * lado)]
			var hz: float = alt[mini(i + lado, lado * lado - 1)] - alt[maxi(i - lado, 0)]
			var nrm := Vector3(-hx, 2.0 * passo, -hz).normalized()
			st.set_normal(nrm)
			# pesos das texturas dos biomas + manchas de brilho + terra seca perto da beira + encosta
			var w := ChaoScript.pesos(self, p, cel)
			st.set_color(Color(w[0], w[1], w[2], w[3]))
			st.set_custom(0, Color(w[4], w[5], w[6], w[7]))
			var brilho := 0.9 + 0.2 * (ruido.get_noise_2d(p.x, p.z) * 0.5 + 0.5)
			var seca := clampf((Vector2(p.x, p.z).length() - (MAPA_RAIO - 7.0)) / 7.0, 0.0, 1.0)
			# praia: vai no mesmo canal da terra seca, negativo (chao.gdshader pinta a areia)
			var praia: float = relevo.cache_praia[cel] if cel < relevo.cache_praia.size() else 0.0
			if praia > seca:
				seca = -praia
			var encosta := smoothstep(0.22, 0.5, 1.0 - nrm.y)
			st.set_custom(1, Color(brilho, seca, encosta, _peso_trilha(p)))
			st.set_uv(Vector2(smoothstep(0.3, 0.5, 1.0 - 1.0 / sqrt(1.0 + barrancos[i] / (passo * passo))), 0.0))
			st.add_vertex(p)
	return st.commit_to_arrays()


## Quanto um ponto do chão é trilha de terra batida (1 no meio, 0 fora). As estradas da vila são
## calçadas até o fim das pontes (vila_arte), e no vau (debaixo d'água) a trilha some.
func _peso_trilha(p: Vector3) -> float:
	if p.y < RelevoScript.MAR_NIVEL + 0.3:
		return 0.0
	var q := Vector2(p.x, p.z)
	var melhor := 0.0
	for t in relevo.trilhas_perto(q):
		var pr: Vector3 = relevo.proj_trilha(t, q)
		var s: float = pr.y
		if s > LARGURA_TRILHA * 0.8:
			continue
		# largura de cada beira (alarga e estreita por conta própria) e trechos onde a trilha some no mato
		var em: Array = relevo.ponto_trilha(t, pr.z)
		var f: Vector3 = em[1]
		var c: Vector3 = em[0]
		var lados: Vector2 = RelevoScript.largura_lados(t, pr.z)
		var lado_k: float = lados.y if (f.x * (q.y - c.z) - f.z * (q.x - c.x)) > 0.0 else lados.x
		var meia: float = LARGURA_TRILHA * (0.27 if t.get("ramal", false) else 0.5) * lado_k
		var w := 1.0 - smoothstep(meia - 0.6, meia + 1.4, s)
		w *= lerpf(0.4, 1.0, RelevoScript.trilha_viva(t, pr.z))
		# as pontas vão sumindo no terreno: a terra estreita e se quebra em manchas
		w *= lerpf(0.3, 1.0, RelevoScript.trilha_ponta(t, pr.z))
		if t["vila"]:
			w *= smoothstep(VilaArteScript.ESTRADA_FIM - 2.0, VilaArteScript.ESTRADA_FIM + 1.0, q.length())
		melhor = maxf(melhor, w)
	return melhor


## Braço de mar em volta das ilhas: a água (malha só onde há mar) e uma barreira invisível na
## camada de cenário (64), que segura jogadores, vigias e Enfumados. Os colossos (que só batem no
## chão e nas construções) atravessam a vau.
func _montar_mar(conta: Dictionary) -> void:
	if conta.is_empty():
		return
	var no := StaticBody3D.new()
	no.name = "Mar"
	no.collision_layer = 64
	no.collision_mask = 0
	no.set_meta("relevo", true)
	add_child(no)
	var faces: PackedVector3Array = conta["faces"]
	if not faces.is_empty():
		var parede := ConcavePolygonShape3D.new()
		parede.backface_collision = true
		parede.set_faces(faces)
		var cs := CollisionShape3D.new()
		cs.shape = parede
		no.add_child(cs)
	var mat_mar := ChaoScript.material_mar()
	for ladrilho in conta["ladrilhos"]:
		var malha := ArrayMesh.new()
		malha.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, ladrilho)
		var mi := MeshInstance3D.new()
		mi.mesh = malha
		mi.material_override = mat_mar
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.add_child(mi)


## O que _montar_mar precisa: {"faces" da barreira, "ladrilhos": as malhas da água, ainda em listas}. Ver planejar().
func _conta_do_mar() -> Dictionary:
	if relevo.ilhas.is_empty():
		return {}
	var passo: float = relevo.PASSO
	var n: int = relevo.n
	var lado: int = relevo.lado
	var nivel: float = RelevoScript.MAR_NIVEL
	var agua := PackedByteArray()
	agua.resize(lado * lado)
	for iz in lado:
		for ix in lado:
			var p := Vector3((ix - n) * passo, 0, (iz - n) * passo)
			var i := iz * lado + ix
			var molhado: bool = relevo.alturas[i] < nivel + 0.2 and relevo.cache_mar[i] > 0.02
			agua[i] = 1 if molhado else 0
	# distância até a costa, em pontos da grade (chanfro em duas passadas, com diagonal 1,41): faixas de cor do mar
	var costa := PackedFloat32Array()
	costa.resize(lado * lado)
	for i in lado * lado:
		costa[i] = 0.0 if agua[i] == 0 else 1e6
	for iz in lado:
		for ix in lado:
			var i := iz * lado + ix
			if costa[i] == 0.0:
				continue
			var m := costa[i]
			if ix > 0:
				m = minf(m, costa[i - 1] + 1.0)
			if iz > 0:
				m = minf(m, costa[i - lado] + 1.0)
				if ix > 0:
					m = minf(m, costa[i - lado - 1] + 1.414)
				if ix < lado - 1:
					m = minf(m, costa[i - lado + 1] + 1.414)
			costa[i] = m
	for iz in range(lado - 1, -1, -1):
		for ix in range(lado - 1, -1, -1):
			var i := iz * lado + ix
			if costa[i] == 0.0:
				continue
			var m := costa[i]
			if ix < lado - 1:
				m = minf(m, costa[i + 1] + 1.0)
			if iz < lado - 1:
				m = minf(m, costa[i + lado] + 1.0)
				if ix < lado - 1:
					m = minf(m, costa[i + lado + 1] + 1.414)
				if ix > 0:
					m = minf(m, costa[i + lado - 1] + 1.414)
			costa[i] = m
	relevo.cache_costa = costa  # o mapa pintado (mapa_pintado.gd) desenha a costa e as ondas com ela
	# barreira na linha d'água: uma parede de pé em cada divisa entre ponto seco e molhado da grade
	var faces := PackedVector3Array()
	var baixo := nivel - 12.0
	var alto := nivel + 14.0
	for iz in range(0, lado - 1):
		for ix in range(0, lado - 1):
			var i := iz * lado + ix
			var x := (ix - n) * passo
			var z := (iz - n) * passo
			# divisa com o vizinho da direita: parede em x + passo/2, ao longo de z
			if agua[i] != agua[i + 1]:
				var xm := x + passo * 0.5
				faces.append_array([Vector3(xm, baixo, z - passo * 0.5), Vector3(xm, alto, z - passo * 0.5), Vector3(xm, alto, z + passo * 0.5),
					Vector3(xm, baixo, z - passo * 0.5), Vector3(xm, alto, z + passo * 0.5), Vector3(xm, baixo, z + passo * 0.5)])
			# divisa com o vizinho de baixo: parede em z + passo/2, ao longo de x
			if agua[i] != agua[i + lado]:
				var zm := z + passo * 0.5
				faces.append_array([Vector3(x - passo * 0.5, baixo, zm), Vector3(x - passo * 0.5, alto, zm), Vector3(x + passo * 0.5, alto, zm),
					Vector3(x - passo * 0.5, baixo, zm), Vector3(x + passo * 0.5, alto, zm), Vector3(x + passo * 0.5, baixo, zm)])
	# água: só os quadrados da grade com algum canto molhado, um pouco além da costa, em ladrilhos como os do chão
	var ladrilhos: Array = []
	for bz in range(0, lado - 1, CHAO_LADRILHO):
		for bx in range(0, lado - 1, CHAO_LADRILHO):
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var tem := false
			for iz in range(bz, mini(bz + CHAO_LADRILHO, lado - 1)):
				for ix in range(bx, mini(bx + CHAO_LADRILHO, lado - 1)):
					var i := iz * lado + ix
					if agua[i] + agua[i + 1] + agua[i + lado] + agua[i + lado + 1] == 0:
						continue
					var x0 := (ix - n) * passo
					var z0 := (iz - n) * passo
					if Vector2(x0 + passo * 0.5, z0 + passo * 0.5).length() > MAPA_RAIO - 1.0:
						continue  # a água não passa da beira do mapa
					# profundidade em cada canto (o mar pintado usa para as faixas de cor e a espuma da costa)
					var cantos := [i, i + 1, i + lado, i + 1, i + lado + 1, i + lado]
					var vs := [Vector2(x0, z0), Vector2(x0 + passo, z0), Vector2(x0, z0 + passo), Vector2(x0 + passo, z0), Vector2(x0 + passo, z0 + passo), Vector2(x0, z0 + passo)]
					for k in 6:
						var c: Vector2 = vs[k]
						var prof: float = nivel - float(relevo.alturas[cantos[k]])
						st.set_color(Color(clampf((prof + 1.0) / 10.0, 0.0, 1.0), clampf(float(costa[cantos[k]]) * passo / 60.0, 0.0, 1.0), 0))
						st.set_normal(Vector3.UP)
						st.add_vertex(Vector3(c.x, nivel, c.y))
					tem = true
			if tem:
				ladrilhos.append(st.commit_to_arrays())
	return {"faces": faces, "ladrilhos": ladrilhos}


## Cor de um ponto do chão: mistura suave dos biomas vizinhos, com manchas de ruído.
func cor_do_chao(p: Vector3, ruido: FastNoiseLite = null) -> Color:
	var dists: Array = dists_biomas(p)
	var dmin := INF
	for d in dists:
		dmin = minf(dmin, d)
	var soma := Color(0, 0, 0, 0)
	var total := 0.0
	for i in dists.size():
		var w := exp(-(float(dists[i]) - dmin) / 9.0)
		var cor: Color = BIOMAS[plateaus[i + 1]["bioma"]]["chao"]
		soma += cor * w
		total += w
	var c := soma / total
	var dv := Util.flat_dist(p, Vector3.ZERO)
	c = c.lerp(BIOMAS["vila"]["chao"], clampf((PLATEAU_RADIUS + 8.0 - dv) / 12.0, 0.0, 1.0))
	if ruido != null:
		c = c * (0.88 + 0.24 * (ruido.get_noise_2d(p.x, p.z) * 0.5 + 0.5))
	# terra mais seca perto da beira
	c = c.lerp(Color(0.45, 0.38, 0.31), clampf((dv - (MAPA_RAIO - 7.0)) / 7.0, 0.0, 1.0))
	c.a = 1.0
	return c


## Altura do chão num ponto (0 no alto da chapada da vila). Ver relevo.gd.
func altura(p: Vector3) -> float:
	if relevo == null:
		return 0.0
	if p.x > MAPA_RAIO + 20.0 and masmorra != null and masmorra.profundas != null:
		var fundo: float = masmorra.profundas.piso(p)
		if fundo > -INF:
			return fundo
	var h: float = relevo.altura(p)
	# o tablado dos cais e o convés das barcas, na beira e em cima da água
	if h < RelevoScript.MAR_NIVEL + 2.6 and travessia != null:
		return maxf(h, travessia.piso(p))
	return h


## Trilha de terra batida entre dois pontos (é por elas que vêm o Tobias e os colossos): uma faixa
## que acompanha o chão, com pedras de calçamento soltas.
func _trilha(de: Vector3, ate: Vector3, tr: Dictionary) -> void:
	var dir := ate - de
	dir.y = 0.0
	var comp := dir.length()
	var frente := dir / comp
	var lado := Vector3(-frente.z, 0, frente.x)
	# a terra batida é pintada no próprio chão (chao.gdshader, CUSTOM1.w) e a estrada 3D vem por cima
	# (estrada.gd); aqui só as pedras soltas, na beira da estrada
	var pedras: Array = []
	var k := 6.0
	while k < comp - 4.0:
		var sorte := rng.randf_range(-1.0, 1.0)  # um sorteio só, como antes (o resto do mapa não muda)
		# a trilha serpenteia (relevo._curvar): o mesmo sorteio, levado para o ponto da curva
		var em: Array = relevo.ponto_trilha(tr, k / comp * float(tr["comp"]))
		var lado_c: Vector3 = Vector3(-em[1].z, 0, em[1].x)
		var pos: Vector3 = em[0] + lado_c * signf(sorte) * (EstradaScript.LARGURA * 0.5 + 0.9 + absf(sorte) * 0.9)
		pos.y = altura(pos)
		if pos.y > RelevoScript.MAR_NIVEL + 0.3:
			# laje do Tripo (em pé no arquivo): deitada, girada e meio enterrada no chão
			var e := rng.randf_range(0.9, 1.3)
			var deitada := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, -PI / 2.0)
			# na beira da passarela o chão vira parede: ali a laje ficava presa por uma ponta, com o resto no ar
			if relevo.desnivel(pos, 0.7 * e) < 0.8 * e:
				var n: Vector3 = relevo.normal(pos)
				deitada = Basis(Quaternion(Vector3.UP, n)) * deitada
				pedras.append(Transform3D(deitada.scaled_local(Vector3.ONE * e), pos + n * (0.143 * e - 0.08)))
		k += rng.randf_range(3.0, 6.0)
	# a laje vem cor de telha (parecia carne crua na trilha): a textura é desbotada (Modelos.DESBOTAR)
	Modelos.multi(_no_relevo, "tripo/nat_pedra_trilha", pedras, Color(0.8, 0.76, 0.7, 0.6), 400)
	pontas.append(de)
	pontas.append(ate)
	pontes.append([de, ate])


## Distância de um ponto à trilha mais próxima.
func dist_trilha(pos: Vector3) -> float:
	if relevo != null and not relevo._trilhas.is_empty() and relevo._trilhas[0].has("pts"):
		# trilhas em curva (relevo._curvar); INF quando nenhuma passa a menos de ~15 m
		return relevo.dist_trilhas(Vector2(pos.x, pos.z))
	var melhor := INF
	var p := Vector2(pos.x, pos.z)
	for t in pontes:
		var a := Vector2(t[0].x, t[0].z)
		var b := Vector2(t[1].x, t[1].z)
		var ab := b - a
		var k := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.001), 0.0, 1.0)
		melhor = minf(melhor, p.distance_to(a + ab * k))
	return melhor


## Lago com margem; não dá para entrar (colisão de cenário), mas dá para pescar da beira.
## O relevo já cavou a bacia; a água fica no nível dela e se mexe (agua.gdshader).
const LAGO_BEIRA := 1.8


func _lago(centro: Vector3, raio: float, com_folhas := false, kit_lagoa := false) -> void:
	var nivel: float = relevo.nivel_lago(lagos.size())
	var no := StaticBody3D.new()
	no.collision_layer = 64
	_no_relevo.add_child(no)
	no.position = Vector3(centro.x, nivel, centro.z)
	var agua := MeshInstance3D.new()
	agua.mesh = _disco_irregular(raio + 0.6, centro, nivel)
	agua.material_override = ChaoScript.material_agua()
	agua.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	no.add_child(agua)
	var forma := CylinderShape3D.new()
	# dá para molhar os pés: a água chega ao joelho e o meio, fundo, continua fechado
	forma.radius = raio - LAGO_BEIRA
	forma.height = 4.0
	Util.collider(no, forma, Vector3(0, 1.2, 0))
	corpos_lagos.append(no)
	if kit_lagoa:
		_lagoa_sino(centro, raio, nivel)
		lagos.append([centro, raio])
		return
	var juncos: Array = []
	for i in int(raio * 2.6):
		var a := rng.randf() * TAU
		var pos := centro + Vector3(cos(a), 0, sin(a)) * (raio + rng.randf_range(0.4, 1.6))
		pos.y = altura(pos)
		juncos.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.3)), pos))
	Modelos.multi(_no_relevo, "tripo/nat_junco", juncos, Color.WHITE, 500)
	# pedras na margem, em grupinhos
	var pedras: Array = []
	for g in 3:
		var a := rng.randf() * TAU
		for i in 3:
			var pos := centro + Vector3(cos(a + i * 0.12), 0, sin(a + i * 0.12)) * (raio + rng.randf_range(0.6, 1.8))
			pos.y = altura(pos) - 0.1
			pedras.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.5)), pos))
	Modelos.multi(_no_relevo, "tripo/nat_pedrinha", pedras, Color.WHITE, 600)
	if com_folhas:
		var folhas: Array = []
		for i in int(raio):
			var a := rng.randf() * TAU
			var pos := centro + Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.5, raio - 1.0)
			pos.y = 0.04
			folhas.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(1.1, 1.8)), pos))
		# vitória-régia do Tripo (folha redonda com flor)
		Modelos.multi(_boiando(nivel), "tripo/nat_vitoria_regia", folhas, Color.WHITE, 800)
	lagos.append([centro, raio])


## Nó do que boia num lago, na altura da água: quando o calor seca o lago, desce junto (clima_mapa._derivar).
var boiando: Array = []

func _boiando(nivel: float) -> Node3D:
	var no := Node3D.new()
	no.name = "Boiando"
	_no_relevo.add_child(no)
	no.position.y = nivel
	no.set_meta("nivel", nivel)
	boiando.append(no)
	return no


## Lago da Ruína do Sino Velho com as peças do kit lagoa.fbx (lg_*): píer de tábuas entrando na água,
## margem de pedras com plantas, moitas de juncos, vitórias-régias, colunas em ruína e arbustos floridos.
func _lagoa_sino(centro: Vector3, raio: float, nivel: float) -> void:
	var raiz := Node3D.new()
	raiz.name = "LagoaSino"
	_no_relevo.add_child(raiz)
	var na_margem := func(a: float, d: float, arquivo: String, tam: Vector3, giro: float, afunda := 0.1) -> Node3D:
		var pos := centro + Vector3(cos(a), 0, sin(a)) * d
		var no := Node3D.new()
		raiz.add_child(no)
		no.position = Vector3(pos.x, altura(pos) - afunda, pos.z)
		Tripo.objeto(no, arquivo, tam, giro, 0)
		return no
	# píer: começa na margem e entra na água
	var a_pier := rng.randf() * TAU
	var pier := Node3D.new()
	raiz.add_child(pier)
	var pp := centro + Vector3(cos(a_pier), 0, sin(a_pier)) * (raio - 1.2)
	pier.position = Vector3(pp.x, nivel + 0.05, pp.z)
	Tripo.objeto(pier, "lg_pier", Vector3(4.6, 0, 0), -a_pier, 0)
	# margem: pedras com plantas, pedras soltas e lajes, numa volta
	var n := int(raio * 2.2)
	for i in n:
		var a := TAU * i / float(n) + rng.randf_range(-0.12, 0.12)
		if absf(angle_difference(a, a_pier)) < 0.35:
			continue
		var peca: String = ["lg_pedras_plantas", "lg_rochas", "lg_laje", "lg_rochas"][i % 4]
		na_margem.call(a, raio + rng.randf_range(0.2, 1.0), peca, Vector3(rng.randf_range(1.4, 2.2), 0, 0), rng.randf() * TAU, 0.15)
	# juncos em moitas na beira (alguns dentro d'água)
	for i in 7:
		var a := rng.randf() * TAU
		if absf(angle_difference(a, a_pier)) < 0.4:
			continue
		na_margem.call(a, raio + rng.randf_range(-0.6, 0.8), "lg_juncos", Vector3(0, rng.randf_range(1.4, 2.0), 0), rng.randf() * TAU, 0.2)
	# vitórias-régias boiando
	var agua := _boiando(nivel)
	for i in 4:
		var a := rng.randf() * TAU
		var pos := centro + Vector3(cos(a), 0, sin(a)) * rng.randf_range(1.5, raio - 1.5)
		var no := Node3D.new()
		agua.add_child(no)
		no.position = Vector3(pos.x, 0.02, pos.z)
		Tripo.objeto(no, "lg_vitorias", Vector3(rng.randf_range(2.2, 3.2), 0, 0), rng.randf() * TAU, 0)
	# colunas em ruína, uma rocha grande e arbustos floridos em volta
	for i in 3:
		var a := a_pier + PI * 0.6 + i * 0.7 + rng.randf_range(-0.2, 0.2)
		na_margem.call(a, raio + rng.randf_range(4.0, 7.0), "lg_coluna", Vector3(0, rng.randf_range(2.6, 3.6), 0), rng.randf() * TAU, 0.2)
	na_margem.call(a_pier + PI + 0.5, raio + 6.0, "lg_rocha", Vector3(2.6, 0, 0), rng.randf() * TAU, 0.25)
	for i in 3:
		na_margem.call(a_pier - 1.2 - i * 0.6, raio + rng.randf_range(3.0, 5.0), "lg_arbusto", Vector3(0, rng.randf_range(1.2, 1.7), 0), rng.randf() * TAU, 0.05)


## Disco de água com a beira ondulada. O anel de fora mergulha por baixo do chão: do lado em que o terreno desce, ele
## passava da margem e a água ficava boiando em cima da grama.
func _disco_irregular(raio: float, centro: Vector3, nivel: float) -> ArrayMesh:
	# (auditoria 3, 20/12) mais lados e uma faixa de beira: o anel de fora tem COLOR.r = 0 e o shader da
	# água (agua.gdshader) some e vira lama rasa ali, em vez da beira reta de 40 facetas
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lados := 96
	var fase := centro.x * 0.13 + centro.z * 0.07
	st.set_normal(Vector3.UP)
	st.set_color(Color.WHITE)
	st.add_vertex(Vector3.ZERO)
	var fora := raio + 0.9
	for k in lados + 1:
		var a := TAU * k / lados
		var f := 1.0 + 0.08 * sin(a * 3.0 + fase) + 0.05 * sin(a * 5.0 - fase * 2.0) + 0.025 * sin(a * 11.0 + fase * 3.0)
		st.set_normal(Vector3.UP)
		st.set_color(Color.WHITE)
		st.add_vertex(Vector3(cos(a), 0, sin(a)) * (raio - 1.0) * f)
		st.set_normal(Vector3.UP)
		st.set_color(Color.BLACK)
		var borda := Vector3(cos(a), 0, sin(a)) * fora * f
		st.add_vertex(borda + Vector3.UP * (minf(relevo.altura_malha(centro + borda) - nivel, 0.0) - 0.2))
	for k in lados:
		var i0 := 1 + k * 2
		var i1 := i0 + 2
		st.add_index(0)
		st.add_index(i1)
		st.add_index(i0)
		st.add_index(i0)
		st.add_index(i1)
		st.add_index(i1 + 1)
		st.add_index(i0)
		st.add_index(i1 + 1)
		st.add_index(i0 + 1)
	return st.commit()


## Está na água (lago ou mar)?
func em_lago(pos: Vector3, folga: float = 0.0) -> bool:
	for l in lagos:
		if Util.flat_dist(pos, l[0]) < float(l[1]) + folga:
			return true
	return relevo != null and relevo.no_mar(pos, folga)


## Poço de Névoa no meio do ninho: é dele que o colosso sobe.
## Rochas do anel de cada bioma: [peça, tamanho (fração do rochedo comum), quanto alargar, claridade].
const ROCHAS_POCO := {
	"canion": [["tripo/pai_agulha_canion", 1.0, 1.0, 1.0], ["tripo/rec_rocha_canion", 0.6, 1.0, 1.0], ["tripo/pai_agulha_canion", 0.8, 1.2, 1.0]],
	"cinzas": [["tripo/nat_rocha_vulcanica", 0.9, 0.75, 1.45], ["tripo/pai_pico_vulcanico", 0.8, 0.75, 1.0], ["tripo/rec_obsidiana", 0.9, 0.7, 1.7]],
	"gelo": [["tripo/pai_penhasco_gelo", 0.85, 0.75, 1.0], ["tripo/nat_pedra_neve", 0.55, 0.9, 1.0], ["tripo/rec_bloco_gelo", 0.65, 0.8, 1.0]],
	"charco": [["tripo/rec_rocha_musgo", 1.25, 0.45, 1.3], ["tripo/nat_toco", 0.65, 0.7, 1.0], ["tripo/lg_rocha", 1.25, 0.45, 1.2]],
}


func _poco_de_nevoa(centro: Vector3, ida: Vector3, bioma: String) -> void:
	var y := altura(centro)
	for m in EnemyScript.Inimigos.poco(_no_relevo, centro + Vector3(0, y, 0)):
		if not m in _nevoas_pintadas:
			_nevoas_pintadas.append(m)
	# cada bioma cerca o poço com a rocha dele (antes eram as mesmas colunas listradas nos quatro)
	var pecas: Array = ROCHAS_POCO.get(bioma, [[ROCHA, 1.0, 1.0]])
	var rochas := {}
	for i in 14:
		var a := TAU * i / 14.0
		var d := Vector3(cos(a), 0, sin(a))
		if d.dot(ida) > 0.8:
			continue  # abertura para o lado da trilha
		var pos := centro + d * 7.0
		pos.y = altura(pos)
		var peca: Array = pecas[(i * 5 + i / 4) % pecas.size()]
		var t := _giro_rocha(pos, rng.randf_range(2.0, 2.8))
		t.basis = t.basis.scaled_local(Vector3(peca[2], 1.0, peca[2]) * float(peca[1]))
		if not rochas.has(peca[0]):
			rochas[peca[0]] = [[], Color(peca[3], peca[3], peca[3]) if peca.size() > 3 else Color.WHITE]
		rochas[peca[0]][0].append(t)
	for m in rochas:
		Modelos.multi(_no_relevo, m, rochas[m][0], rochas[m][1], int(TRIPO_TRIS.get(m, 900)))


## Tudo que já nasce na altura certa do relevo fica aqui (o assentamento não mexe).
var _no_relevo: Node3D


## Chão, mar e rotas do mapa, prontos para virar nós (ver planejar). Esvaziado por _build_world.
var plano := {}
## Só no main de ensaio do preparo_mapa.gd: a conta corre fora da árvore, noutra linha de execução.
var ensaiando := false
## Quanto da conta já foi (0 a 1), e o pedido para parar no meio (a pessoa trocou de mapa no lobby).
var andamento := 0.0
var desistir := false


## A conta do mapa, sem criar nó nenhum: o traçado, o relevo, as rotas das barcas, as malhas do chão e do mar e o lugar das
## rochas dos paredões. Só depende de `semente`. Costuma rodar ainda no lobby, noutra linha de execução (preparo_mapa.gd):
## nada aqui pode mexer na árvore, na partida (Game, Rede, Save) ou nas `static var` que o lobby também usa.
func planejar() -> void:
	rng.seed = semente
	var tracado := _tracar()
	relevo = RelevoScript.new(self, semente)
	_etapa_do_plano(0.0, 0.42)
	relevo.montar(tracado[0], tracado[1])
	if desistir:
		return
	travessia = TravessiaScript.new()
	travessia.main = self
	travessia.preparar()
	if desistir:
		return
	# texturas de altura e de bioma para o acabamento fosco (oclusão no pé, cobertura, rugosidade)
	plano["fosco"] = ArteFosca.conta_do_mapa(self)
	_etapa_do_plano(0.55, 0.85)
	plano["chao"] = _conta_do_chao()
	if desistir:
		return
	_etapa_do_plano(0.85, 0.9)
	plano["mar"] = _conta_do_mar()
	if desistir:
		return
	_etapa_do_plano(0.9, 1.0)
	lagos.clear()
	for l in tracado[1]:
		lagos.append([l[0], l[1]])  # as rochas não caem na água; _lago refaz a lista ao montar cada um
	paredoes = LajesScript.new()
	paredoes.main = self
	paredoes.planejar(semente)
	plano["trilhas"] = tracado[0]
	plano["lagos"] = tracado[1]


func _etapa_do_plano(de: float, ate: float) -> void:
	if ensaiando:
		_etapa = Vector2(de, ate)
		andamento = de


## Fica com a conta feita por outro main (o de ensaio), que some.
func _adotar(e) -> void:
	for nome in ["plateaus", "regioes", "relevo", "travessia", "paredoes", "plano"]:
		set(nome, e.get(nome))
	rng.state = e.rng.state
	for parte in [relevo, travessia, travessia._sal, paredoes]:
		if parte != null:
			parte.main = self
	e.free()


## O plano não vai ser usado: apaga o que ele tem de nó (a travessia ainda está fora da árvore).
func descartar_plano() -> void:
	if travessia != null:
		travessia.free()
		travessia = null


## Regiões, trilhas e lagos: [trilhas, lagos].
func _tracar() -> Array:
	plateaus.clear()
	plateaus.append({"centro": Vector3.ZERO, "raio": PLATEAU_RADIUS, "nome": "Vila do Sino-Brasa", "bioma": "vila"})
	regioes.clear()
	for area in AREAS:
		var r: Dictionary = area.duplicate()
		var a := deg_to_rad(float(area["angulo"]))
		r["dir"] = Vector3(cos(a), 0, sin(a))
		r["centro"] = r["dir"] * OUTER_DIST
		r["raio"] = OUTER_RADIUS
		regioes.append(r)
	for ninho in NINHOS:
		var r: Dictionary = ninho.duplicate()
		var a := deg_to_rad(float(AREAS[ninho["de"]]["angulo"]) + float(ninho["giro"]))
		r["dir"] = Vector3(cos(a), 0, sin(a))
		r["centro"] = r["dir"] * NINHO_DIST
		r["raio"] = NINHO_RAIO
		r["ninho"] = true
		regioes.append(r)
	for r in regioes:
		plateaus.append({"centro": r["centro"], "raio": r["raio"], "nome": r["nome"], "bioma": r["bioma"], "clima": r.get("clima", "")})
	# primeiro o traçado (trilhas e lagos), porque o relevo se acomoda a eles
	var trilhas: Array = []
	var specs_lagos: Array = [[Vector3(0, 0, 58.0), 6.0, false]]
	for r in regioes:
		var center: Vector3 = r["centro"]
		var dir: Vector3 = r["dir"]
		var lado := Vector3(-dir.z, 0, dir.x)
		if r.has("ninho"):
			var origem: Dictionary = regioes[r["de"]]
			var ida: Vector3 = (origem["centro"] - center).normalized()
			trilhas.append([origem["centro"] + ida * 5.0, center + ida * 7.0])
		else:
			trilhas.append([dir * (MURO_RAIO + 0.5), center - dir * 5.0])
			# o lago da Ruína do Sino Velho (região 3, Terra do Sino) sai com o kit lagoa.fbx: píer, juncos, vitórias-régias
			var do_sino := regioes.find(r) == 3
			specs_lagos.append([center + lado * 30.0 - dir * 6.0, (6.5 if r["bioma"] != "salinas" else 5.0) + (1.5 if do_sino else 0.0), do_sino, do_sino])
		if r["bioma"] == "charco":
			# um em cada terço da volta: sorteados soltos, às vezes nasciam um dentro do outro
			var a0 := 0.0
			for k in 3:
				var s := rng.randf()
				if k == 0:
					a0 = s * TAU
				var a := a0 + TAU / 3.0 * k + (0.0 if k == 0 else lerpf(-0.4, 0.4, s))
				specs_lagos.append([center + Vector3(cos(a), 0, sin(a)) * rng.randf_range(20.0, 30.0), rng.randf_range(3.5, 5.0), true])
	return [trilhas, specs_lagos]


func _build_world() -> void:
	_carregou(0.01, "Erguendo as chapadas...", 0.205)
	var pronto = PreparoMapa.pegar(semente, _andou)
	if pronto != null:
		_adotar(pronto)
	else:
		planejar()
	var trilhas: Array = plano["trilhas"]
	var specs_lagos: Array = plano["lagos"]
	ArteFosca.aplicar_mapa(plano["fosco"])
	_montar_chao(plano["chao"])
	_carregou(0.205, "Enchendo o mar de névoa...")
	_montar_mar(plano["mar"])
	_carregou(0.215)
	plano = {}
	_no_relevo = Node3D.new()
	_no_relevo.name = "Relevo"
	_no_relevo.set_meta("relevo", true)
	add_child(_no_relevo)
	for i in trilhas.size():
		_trilha(trilhas[i][0], trilhas[i][1], relevo._trilhas[i])
	_carregou(0.22, "Abrindo as estradas...")
	lagos.clear()
	corpos_lagos.clear()
	boiando.clear()
	for l in specs_lagos:
		_lago(l[0], l[1], l[2], l.size() > 3 and l[3])
	# a estrada em 3D por cima da terra batida pintada (depois dos lagos, que cortam a estrada)
	_carregou(0.23)
	estradas = EstradaScript.new()
	estradas.montar(self, _no_relevo)
	_carregou(0.245)
	_enfeitar_relevo()
	_carregou(0.25)
	paredoes.montar(_no_relevo)
	_carregou(0.29)
	for r in regioes:
		var center: Vector3 = r["centro"]
		var dir: Vector3 = r["dir"]
		var lado := Vector3(-dir.z, 0, dir.x)
		if r.has("ninho"):
			var origem: Dictionary = regioes[r["de"]]
			_poco_de_nevoa(center, (origem["centro"] - center).normalized(), r["bioma"])
		else:
			var sign_node := Node3D.new()
			add_child(sign_node)
			sign_node.position = dir * (PLATEAU_RADIUS - 4.0) + lado * 3.4
			Util.sign_label(sign_node, r["nome"], Vector3(0, 2.2, 0))
			Tripo.peca(sign_node, "kit_estaca_placa", 1.8, Vector3.ZERO, Util.yaw_for(dir))  # estaca com placa (kit do Meshy)
		# baú no lado de lá da região
		var chest = ChestScript.new()
		chest.loot = Perigo.achados(r["loot"], Perigo.grau(r["bioma"]))
		add_child(chest)
		chest.global_position = center + dir * (float(r["raio"]) * 0.55)
		chest.rotation.y = Util.yaw_for(-dir)
		chests.append(chest)
		if r["nome"] == "Ruína do Sino Velho":
			_build_ruins(center)

	# chapadas distantes, além da Névoa Funda: só cenário
	for i in 13:
		var a := TAU * i / 13.0 + rng.randf_range(-0.12, 0.12)
		var dist := rng.randf_range(MAPA_RAIO + 30.0, MAPA_RAIO + 110.0)
		var r := rng.randf_range(18.0, 38.0)
		var h := rng.randf_range(40.0, 60.0)
		var top := rng.randf_range(-6.0, 10.0)
		var deco := Node3D.new()
		deco.set_meta("relevo", true)
		add_child(deco)
		deco.position = Vector3(cos(a) * dist, top - h / 2.0, sin(a) * dist)
		Util.mesh(deco, Util.cyl(r, r * 0.65, h, 24), Color(0.5, 0.41, 0.34), Vector3.ZERO)
		Util.mesh(deco, Util.cyl(r, r, 0.2, 24), Color(0.38, 0.5, 0.32), Vector3(0, h / 2.0, 0))
		# do lado da Geleira, um pico nevado; do lado das Cinzas, um vulcão (peças de paisagem do Tripo)
		var lado_bioma := ""
		var melhor := PI
		for reg in regioes:
			var c: Vector3 = reg["centro"]
			var dif := absf(angle_difference(a, atan2(c.z, c.x)))
			if dif < melhor:
				melhor = dif
				lado_bioma = String(reg["bioma"])
		if lado_bioma == "gelo":
			Tripo.objeto(deco, "pai_pico_nevado", Vector3(0, r * 1.4, 0), rng.randf() * TAU).position.y += h / 2.0
		elif lado_bioma == "cinzas":
			Tripo.objeto(deco, "pai_vulcao", Vector3(r * 1.6, 0, 0), rng.randf() * TAU).position.y += h / 2.0
		for k in 6:
			var ta := rng.randf() * TAU
			var td := rng.randf_range(0.0, r * 0.8)
			var arv := Node3D.new()
			deco.add_child(arv)
			arv.position = Vector3(cos(ta) * td, h / 2.0, sin(ta) * td)
			Tripo.objeto(arv, "lev_nat_arvore7b" if k % 2 == 0 else "lev_nat_arvore7", Vector3(0, rng.randf_range(8.0, 12.0), 0), rng.randf() * TAU)

## Rochedos no penhasco da vila e nas encostas mais íngremes (dão cara de paredão de pedra).
func _enfeitar_relevo() -> void:
	var rochas := {}
	var ids := {}
	var voltas := 150
	for k in voltas:
		var a := TAU * k / voltas + rng.randf_range(-0.01, 0.01)
		var dir := Vector3(cos(a), 0, sin(a))
		# meio do penhasco: onde a altura passa de -3
		var r := RelevoScript.VILA_BORDA - 4.0
		while r < RelevoScript.VILA_BORDA + 12.0 and altura(dir * r) > -3.0:
			r += 0.5
		# dois a três rochedos por ponto, um mais alto e outros mais embaixo, sem ficar em fila
		for j in rng.randi_range(1, 3):
			var pos := dir.rotated(Vector3.UP, rng.randf_range(-0.02, 0.02)) * (r + rng.randf_range(-1.0, 4.0) + j * 1.5)
			if dist_trilha(pos) < LARGURA_TRILHA + 2.5 or em_lago(pos, 2.0) or relevo.inclinacao(pos) < 0.25:
				continue
			pos.y = altura(pos) - rng.randf_range(2.0, 4.0)
			# quina de penhasco modular (cliff_corner, do usuário) com a face trabalhada para fora do
			# desfiladeiro; dá pedra sem sumir, como as rochas do mapa
			var m: String = "tripo/cliff_corner"
			if not rochas.has(m):
				rochas[m] = []
				ids[m] = []
			var e := rng.randf_range(2.4, 4.0)
			var fora := dir.rotated(Vector3.UP, rng.randf_range(-0.45, 0.45))
			var b := Basis(Vector3.UP.cross(fora) * e * rng.randf_range(0.9, 1.3), Vector3.UP * e * rng.randf_range(0.9, 1.25), fora * e)
			var t := Transform3D(b, pos)
			rochas[m].append(t)
			ids[m].append(coleta.registrar(m, pos, 0.4 * e + 0.3))
	for m in rochas:
		coleta.ligar_copias(ids[m], Modelos.multi(_no_relevo, m, rochas[m], Color.WHITE, 4500))


## Põe na altura do chão tudo que foi montado no plano (y = 0): cenário, recursos, baús, placas,
## acampamentos, ruínas, bichos. Contêineres na origem (como o Cenário) têm os filhos acertados um a um;
## MultiMesh tem cada cópia acertada. O que já nasceu no relevo tem a marca "relevo" e fica como está.
func _assentar(no: Node) -> void:
	for c in no.get_children():
		if c.has_meta("relevo") or c is CanvasLayer or c is Control or c is Camera3D:
			continue
		if not (c is Node3D):
			_assentar(c)
			continue
		var n3: Node3D = c
		var gp := n3.global_position
		if gp.y < -40.0 or Vector2(gp.x, gp.z).length() > MAPA_RAIO + 10.0:
			continue  # a Fenda (bem abaixo) e o cenário distante
		if c is MultiMeshInstance3D:
			_assentar_multi(c)
			continue
		if Vector2(gp.x, gp.z).length() < 0.01 and n3.get_child_count() > 0:
			_assentar(n3)
			continue
		var h := altura(gp)
		if absf(h) > 0.01:
			n3.global_position = gp + Vector3(0, h, 0)
		n3.set_meta("relevo", true)


func _assentar_multi(mmi: MultiMeshInstance3D) -> void:
	var mm := mmi.multimesh
	if mm == null:
		return
	var base := mmi.global_transform
	for i in mm.instance_count:
		var t := mm.get_instance_transform(i)
		var g := base * t.origin
		var h := altura(g)
		if absf(h) > 0.01:
			t.origin.y += h
			mm.set_instance_transform(i, t)
	if mmi.has_meta("copias"):
		# sem tela a Godot não devolve os transforms do MultiMesh: a lista guardada também é assentada
		var copias: Array = mmi.get_meta("copias")
		for i in copias.size():
			var tc: Transform3D = copias[i]
			tc.origin.y += altura(base * tc.origin)
			copias[i] = tc
	mmi.set_meta("relevo", true)


## Colunas quebradas e um sino rachado caído: só cenário.
func _build_ruins(center: Vector3) -> void:
	var ruins := StaticBody3D.new()
	ruins.collision_layer = 64
	add_child(ruins)
	ruins.position = center
	for i in 6:
		var a := TAU * i / 6.0
		var h := rng.randf_range(1.0, 4.0)
		var pos := Vector3(cos(a) * 6.0, h / 2.0, sin(a) * 6.0)
		# coluna quebrada do Tripo (nat_coluna.glb), de alturas diferentes
		var pe := Node3D.new()
		ruins.add_child(pe)
		pe.position = Vector3(pos.x, 0, pos.z)
		Tripo.objeto(pe, "nat_coluna", Vector3(0, h + 0.4, 0), a, 1500)
		var col := BoxShape3D.new()
		col.size = Vector3(1.0, h, 1.0)
		Util.collider(ruins, col, pos)
	BellScript.caido(ruins)
	var col := CylinderShape3D.new()
	col.radius = 1.6
	col.height = 2.0
	Util.collider(ruins, col, Vector3(0, 1.0, 0))


func _scatter_resources() -> void:
	var placed: Array[Vector3] = []
	placed.append(forge.global_position)
	placed.append(ilda.global_position)
	placed.append(voz.global_position)
	placed.append(tobias.global_position)
	placed.append(pipa.global_position)
	placed.append(quadro.global_position)
	placed.append(altar.global_position)
	for c in chests:
		placed.append(c.global_position)
	for r in regioes:
		placed.append(r["centro"])
	for pr in ruinas.pontos_ocupados() + pira.pontos_ocupados() + PlantaVila.terreiro() + travessia.pontos_ocupados() + exploracao.pontos_ocupados() + marcos.pontos_ocupados():
		placed.append(pr)
	# dentro da muralha é a vila (casas e praça): árvores e pedras só do lado de fora
	_scatter_on(Vector3.ZERO, MURO_RAIO + 2.5, PLATEAU_RADIUS - 3.0, {"madeira": 24, "pedra": 12}, placed)
	for r in regioes:
		# regiões grandes: um pouco mais de recursos do que a lista pede, espalhados pelo bioma
		var mais := {}
		for k in r["recursos"]:
			mais[k] = int(ceil(int(r["recursos"][k]) * 1.6))
		_scatter_on(r["centro"], 9.0 if r.has("ninho") else 4.0, float(r["raio"]) + 6.0, mais, placed)


func _scatter_on(center: Vector3, min_r: float, max_r: float, counts: Dictionary, placed: Array[Vector3]) -> void:
	for kind in counts:
		var n := 0
		var tries := 0
		while n < int(counts[kind]) and tries < 2000:
			tries += 1
			var a := rng.randf() * TAU
			var d := rng.randf_range(min_r, max_r)
			var pos := center + Vector3(cos(a) * d, 0, sin(a) * d)
			if center == Vector3.ZERO and absf(d - MURO_RAIO) < 2.5:
				continue
			if em_lago(pos, 2.0) or ((center != Vector3.ZERO or d > MURO_RAIO) and dist_trilha(pos) < 4.0):
				continue
			var ok := true
			for p in placed:
				if p.distance_to(pos) < 3.0:
					ok = false
					break
			if not ok:
				continue
			placed.append(pos)
			n += 1
			# dentro da muralha só metade das árvores fica (e menores), para não tapar a vila.
			# O sorteio é pela posição, sem mexer no rng do mundo (as posições continuam as mesmas).
			var dentro := center == Vector3.ZERO and d < MURO_RAIO
			if dentro and kind == "madeira" and _sorte_pos(pos, 3) < 0.5:
				continue
			var node = ResourceScript.new()
			node.kind = kind
			node.porte = porte_de(pos, kind, dentro)
			var pl_r = plateau_at(pos)
			node.bioma = String(pl_r["bioma"]) if pl_r != null else "vila"
			node.position = pos  # antes de entrar na árvore: o _ready escolhe o modelo pela posição
			add_child(node)
			node.global_position = pos


## Número de 0 a 1 sorteado só pela posição (igual em todos os jogadores do coop).
static func _sorte_pos(pos: Vector3, sal: int) -> float:
	var r := RandomNumberGenerator.new()
	r.seed = hash(Vector3i(roundi(pos.x * 10.0), sal, roundi(pos.z * 10.0)))
	return r.randf()


## Tamanho de uma árvore ou rocha de recurso: a maioria perto do normal, algumas bem pequenas ou
## bem grandes. Dentro da muralha as árvores são mudas, para não tapar a vila.
static func porte_de(pos: Vector3, kind: String, dentro: bool) -> float:
	var u := _sorte_pos(pos, 11)
	if dentro and kind == "madeira":
		return lerpf(0.5, 0.75, u)
	# curva em S: o meio é o mais comum, as pontas aparecem de vez em quando
	var s := u * u * (3.0 - 2.0 * u)
	if kind == "madeira":
		return lerpf(0.6, 1.35, s)
	return lerpf(0.65, 1.4, s)


## Grade de ocupação para espalhar o cenário sem cair em cima de nada (células de 6 m).
var _ocupado := {}


func _marcar(pos: Vector3) -> void:
	var k := Vector2i(floori(pos.x / 6.0), floori(pos.z / 6.0))
	if not _ocupado.has(k):
		_ocupado[k] = []
	_ocupado[k].append(pos)


func _livre(pos: Vector3, folga: float) -> bool:
	var k := Vector2i(floori(pos.x / 6.0), floori(pos.z / 6.0))
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			for q in _ocupado.get(k + Vector2i(dx, dz), []):
				if Util.flat_dist(q, pos) < folga:
					return false
	return true


## Cenário: tendas e fogueiras da vila, e por toda a terra os enfeites de cada bioma (árvores e rochas
## grandes com colisão; capim, flores e pedrinhas sem). Tudo em MultiMesh para ficar leve.
func _decorate() -> void:
	_ocupado.clear()
	for n in get_tree().get_nodes_in_group("hittable"):
		_marcar(n.global_position)
	for n in [forge, altar, ilda, voz, tobias, pipa, quadro] + chests:
		_marcar(n.global_position)
	for pr in ruinas.pontos_ocupados() + pira.pontos_ocupados() + PlantaVila.terreiro() + travessia.pontos_ocupados() + exploracao.pontos_ocupados() + marcos.pontos_ocupados():
		_marcar(pr)
	# casas, bancas e torres da vila (vila_arte.gd)
	for pv in vila_arte.pontos_ocupados():
		_marcar(pv)
	# acampamentos dos guardas nas regiões de fora
	for r in regioes:
		# sorteado também nos ninhos: tirar um sorteio mudaria todo o cenário que vem depois
		var giro := rng.randf() * TAU
		if r.has("ninho"):
			continue  # no meio do ninho fica o Poço de Névoa, não um acampamento
		var center: Vector3 = r["centro"]
		var barraca := Node3D.new()
		add_child(barraca)
		barraca.position = center + Vector3(-3.5, 0, -2.5)
		Tripo.objeto(barraca, "vil_barraca", Vector3(0, 2.4, 0), giro, 6000)
		# no meio da Ruína do Sino Velho está o sino caído (_build_ruins): a fogueira fica na frente dele, não dentro
		var onde := Vector3(0, 0, 3.2) if r["nome"] == "Ruína do Sino Velho" else Vector3(-1.0, 0, -1.0)
		var fogueira := Tripo.peca(self, "pr_fogueira", 0.9, center + onde)
		Fx.fogo(fogueira, Vector3(0, 0.2, 0), 1.2, true, 7.0)
	# composição (assets/arte/arte_fosca.tres, grupo Composição): rotas e centros limpos, miudezas em moitas
	var arte = ArteFosca.atual()
	# capim e flores dentro da vila: em moitas junto do muro e das casas, praça e ruas livres
	var miudos_vila := ["tripo/nat_capim", "tripo/nat_capim", "tripo/nat_margaridas", "tripo/nat_campainhas", "tripo/lg_arbusto"]
	var por_modelo := {}
	for k in (560 if Visual.ligado else 300):
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * (PLATEAU_RADIUS + 10.0)
		var pos := Vector3(cos(a) * d, 0, sin(a) * d)
		if d < 10.2 or absf(d - MURO_RAIO) < 1.8 or em_lago(pos, 1.0) or dist_trilha(pos) < 2.4 + rng.randf() * 1.2 or not _livre(pos, 1.6):
			continue
		# perto do pé do muro (por dentro e por fora) as moitas pegam; no meio do pátio, poucas
		var pe_muro := 1.0 - smoothstep(2.0, 9.0, absf(d - MURO_RAIO))
		if rng.randf() > lerpf(1.0, maxf(_moita(pos), pe_muro), arte.agrupar_miudos):
			continue
		if d < MURO_RAIO and vila_arte.na_rua(pos, 2.2):
			continue
		var moita: String = miudos_vila[rng.randi() % miudos_vila.size()]
		var tam_moita := rng.randf_range(2.5, 4.0)
		# depois dos sorteios, para o cenário que vem a seguir continuar o mesmo
		if PlantaVila.ocupado(pos, 0.6) or multidao.na_banca(pos, 0.6):
			continue
		_juntar(por_modelo, [moita, Color.WHITE], pos, tam_moita)
	# enfeites de cada bioma, pela terra toda
	var colisao := StaticBody3D.new()
	colisao.name = "Cenario"
	colisao.collision_layer = 64
	add_child(colisao)
	# rochas: colisão do tamanho da pedra (antes o personagem entrava nelas) e dá para escalar (player._escalar)
	var rochas := StaticBody3D.new()
	rochas.name = "Rochas"
	rochas.collision_layer = 64
	rochas.set_meta("escalavel", true)
	add_child(rochas)
	var area_total := PI * MAPA_RAIO * MAPA_RAIO
	var enfeites := int(area_total * 0.045)
	for k in enfeites:
		if k % 1000 == 0:
			_andou(0.3 * k / enfeites)
		var a := rng.randf() * TAU
		var d := sqrt(rng.randf()) * (MAPA_RAIO - 3.0)
		if d < PLATEAU_RADIUS + 8.0:
			continue
		var pos := Vector3(cos(a) * d, 0, sin(a) * d)
		var pl = plateau_at(pos)
		if pl == null:
			continue
		if relevo.areia(pos) > 0.2:
			continue  # praia limpa (as conchas e troncos dela vêm de _enfeitar_praias)
		var b: Dictionary = BIOMAS[pl["bioma"]]
		var tinta: Color = b.get("tinta", Color.WHITE)
		# encostas íngremes: só rochedos, nada de árvore ou capim
		var inclin: float = relevo.inclinacao(pos)
		if inclin > 0.4:
			if rng.randf() < 0.3 and not em_lago(pos, 2.0) and dist_trilha(pos) > LARGURA_TRILHA + 1.5 and _livre(pos, 3.0):
				# rochedo de penhasco do Tripo (o do bioma, quando ele tem)
				var antes_r: int = coleta.itens.size()
				var rr := _rocha(por_modelo, tinta, pos - Vector3(0, 1.0, 0), rng.randf_range(2.0, 3.4), ROCHA_BIOMA.get(pl["bioma"], ROCHA), true)
				var cr := CylinderShape3D.new()
				cr.radius = maxf(rr * 0.85, 0.6)
				cr.height = maxf(3.0, rr * 2.2)
				var cs_r := Util.collider(rochas, cr, pos + Vector3(0, cr.height * 0.5 - 1.0, 0))
				if coleta.itens.size() > antes_r:
					coleta.ligar_colisao(antes_r, cs_r)
				_marcar(pos)
			continue
		# bosques fechados e clareiras, rochas em grupos: a chance de algo grande segue as manchas
		var grande: bool = rng.randf() < float(b["densidade"]) * 30.0 * (0.15 + 1.9 * relevo.tufo(pos)) and d > PLATEAU_RADIUS + 26.0
		if grande:
			# respiro: as trilhas ficam com uma faixa livre dos dois lados (legíveis de cima)
			if dist_trilha(pos) < LARGURA_TRILHA + 1.5 + arte.respiro_trilha or em_lago(pos, 2.5) or not _livre(pos, 3.2):
				continue
			var perto_centro := false
			for r in regioes:
				if Util.flat_dist(pos, r["centro"]) < arte.raio_foco:
					perto_centro = true
			if perto_centro:
				continue
			var lista: Array = b["grandes"]
			var modelo: String = lista[rng.randi() % lista.size()]
			var esc := rng.randf_range(2.6, 4.2) if modelo.contains("tree") else rng.randf_range(1.5, 4.0)
			if TRIPO_ESC.has(modelo):
				esc = rng.randf_range(TRIPO_ESC[modelo][0], TRIPO_ESC[modelo][1])
			var raio_col := 0.45 if modelo.contains("tree") or modelo.contains("stump") else 0.3 * esc
			if modelo.contains("arvore") or modelo.contains("pinheiro"):
				raio_col = 0.5
			elif TRIPO_ESC.has(modelo):
				raio_col = float(TRIPO_ESC[modelo][2]) * esc
			var antes: int = coleta.itens.size()
			var e_rocha := modelo == ROCHA or modelo.begins_with("tripo/pai_") or modelo.contains("rocha") or modelo.contains("pedra") or modelo.contains("_kr_")
			if modelo == ROCHA or modelo.begins_with("tripo/pai_"):
				raio_col = _rocha(por_modelo, tinta, pos, esc, modelo, true)
			else:
				_juntar(por_modelo, [modelo, tinta], pos, esc, true)
			var col := CylinderShape3D.new()
			col.radius = 0.45 if modelo.contains("tree") or modelo.contains("stump") else (maxf(raio_col * 0.9, 0.3 * esc) if e_rocha else 0.3 * esc)
			col.height = maxf(3.0, raio_col * 2.0) if e_rocha else 3.0
			var cs := Util.collider(rochas if e_rocha else colisao, col, pos + Vector3(0, col.height * 0.5, 0))
			if coleta.itens.size() > antes:
				coleta.ligar_colisao(antes, cs)
			_marcar(pos)
			# conjunto: capim, pedrinhas e flores do bioma no pé da árvore ou da rocha
			_miudos_no_pe(por_modelo, b, tinta, pos, raio_col, arte.miudos_no_pe)
		else:
			if dist_trilha(pos) < 2.4 + rng.randf() * 1.4 or em_lago(pos, 0.6) or not _livre(pos, 1.4):
				continue
			if rng.randf() > arte.densidade_miudos or rng.randf() > lerpf(1.0, _moita(pos), arte.agrupar_miudos):
				continue
			var lista2: Array = b["miudos"]
			_so_sorteio = _em_clareira(String(pl["bioma"]), pos)
			_juntar(por_modelo, [lista2[rng.randi() % lista2.size()], tinta], pos, rng.randf_range(2.2, 3.6))
			_so_sorteio = false
	# mais miudezas no chão (capim alto, flores, pedrinhas) para a terra não parecer lisa
	if Visual.ligado:
		var miudezas := int(area_total * 0.03)
		for k in miudezas:
			if k % 1000 == 0:
				_andou(lerpf(0.3, 0.6, float(k) / miudezas))
			var a := rng.randf() * TAU
			var d := sqrt(rng.randf()) * (MAPA_RAIO - 3.0)
			if d < PLATEAU_RADIUS + 4.0:
				continue
			var pos := Vector3(cos(a) * d, 0, sin(a) * d)
			var pl = plateau_at(pos)
			var dtr := dist_trilha(pos)
			if pl == null or dtr < 2.3 + rng.randf() * 0.6 or em_lago(pos, 0.6) or relevo.inclinacao(pos) > 0.35 or relevo.areia(pos) > 0.2:
				continue
			# em manchas (14/12): densas nas moitas e na beira das trilhas, ralas no resto (antes ficava
			# espalhado por igual, como carimbo)
			var junta := maxf(smoothstep(0.35, 0.65, _moita(pos)), 1.0 - smoothstep(2.6, 6.5, dtr))
			# (auditoria 3) sem o fundo de 8%: os capins soltos no meio do campo viravam pontilhado
			if rng.randf() > arte.densidade_miudos * 1.3 or rng.randf() > junta:
				continue
			var b: Dictionary = BIOMAS[pl["bioma"]]
			if not b.has("miudos"):
				continue
			var lista3: Array = b["miudos"].filter(func(m): return not String(m).contains("tree") and not String(m).contains("stump") and not String(m).contains("cactus"))
			if lista3.is_empty():
				continue
			var m3: String = lista3[rng.randi() % lista3.size()]
			var esc3 := rng.randf_range(2.0, 3.4)
			# nada em cima do que está marcado (o forte do Sino, pilares...); o sorteio já foi feito,
			# então o resto do mundo continua igual
			if not _livre(pos, 1.0):
				continue
			_so_sorteio = _em_clareira(String(pl["bioma"]), pos)
			_juntar(por_modelo, [m3, b.get("tinta", Color.WHITE)], pos, esc3)
			_so_sorteio = false
	# penhascos na beira do mapa (menos nas pontas das trilhas, que não chegam lá)
	var passos := int(TAU * MAPA_RAIO / 7.0)
	for k in passos:
		if rng.randf() < 0.3:
			continue
		var a := TAU * k / passos + rng.randf_range(-0.01, 0.01)
		var pos := Vector3(cos(a), 0, sin(a)) * (MAPA_RAIO - 1.2)
		var pl2 = plateau_at(pos * 0.99)
		var tinta2: Color = BIOMAS[pl2["bioma"]].get("tinta", Color.WHITE) if pl2 != null else Color.WHITE
		# a beira do mapa usa o penhasco do bioma (gelo, agulha do cânion, pico vulcânico) ou a rocha comum
		var beira: String = ROCHA_BIOMA.get(pl2["bioma"], ROCHA) if pl2 != null else ROCHA
		_rocha(por_modelo, tinta2, pos, rng.randf_range(2.6, 4.2), beira)
	_enfeitar_praias(por_modelo)
	_enfeitar_praias(por_modelo, PRAIA_VERDE, 193, 0.006)
	# num nó só delas: filhas do main, cada tiro, número ou efeito que sumia fazia a Godot recontar as 10 mil (uns 4 ms)
	var mata := Node3D.new()
	mata.name = "Mata"
	add_child(mata)
	var postos := 0
	for chave in por_modelo:
		_andou(lerpf(0.6, 1.0, float(postos) / por_modelo.size()))
		postos += 1
		var refs := Modelos.multi(mata, chave[0], por_modelo[chave], chave[1], int(TRIPO_TRIS.get(chave[0], 0)))
		coleta.ligar_copias(_ids_cen.get(chave, []), refs)
		if FLORES.any(func(f): return String(chave[0]).contains(f)):
			for t in por_modelo[chave]:
				flores.append((t as Transform3D).origin)
		elif String(chave[0]).contains("arbusto"):
			natureza.guardar_arbustos(por_modelo[chave])
	_ids_cen.clear()
	# brasas acesas pelo Campo de Cinzas
	for r in regioes:
		if r["bioma"] == "cinzas":
			for k in 10:
				var a := rng.randf() * TAU
				var pos: Vector3 = r["centro"] + Vector3(cos(a), 0, sin(a)) * rng.randf_range(10.0, 40.0)
				# pedra de lava com a brasa saindo em volta (era um disco liso aceso, que de cima virava
				# uma bolacha rosa clara)
				Tripo.peca(self, "nat_pedra_lava", 0.55, pos, a, 300)
				Fx.embers(self, pos + Vector3(0, 0.2, 0), 0.6, 5)
	# por último, para não mudar os sorteios do cenário: coleta do chão, encontros e moradores desviam daqui
	for o in PlantaVila.ocupados():
		_marcar(o[0])


## Rocha de penhasco (assets/modelos/tripo/pai_rocha_penhasco.glb): uma agulha de pedra de 1 de
## altura no arquivo. Cada uma sai com tamanho, largura, altura e inclinação diferentes, e fica em
## pedaços de mapa separados para o detalhe de longe (LOD) valer em cada pedaço.
const ROCHA := "tripo/pai_rocha_penhasco"
## Peças de paisagem do Tripo (pai_*), onde cada uma é usada:
## - pai_rocha_penhasco (ROCHA): agulhas da Pedreira, beira do mapa nos outros biomas e o anel do Poço de Névoa dos ninhos.
## - pai_penhasco_gelo, pai_agulha_canion, pai_pico_vulcanico (ROCHA_BIOMA): os "grandes" da Geleira, do Cânion e das
##   Cinzas e a beira do mapa nesses biomas (mesmas posições e tamanhos da rocha comum, via _rocha()).
## - pai_pico_nevado e pai_vulcao: em cima das chapadas distantes (cenário além da Névoa) que ficam do lado da
##   Geleira e das Cinzas. O relevo do mapa pode reaproveitar essas peças com Tripo.objeto().
## - rec_rocha_musgo e pai_rocha_salinas: o mesmo papel no Charco, no Bosque e nas Salinas.
const ROCHA_BIOMA := {"gelo": "tripo/pai_penhasco_gelo", "canion": "tripo/pai_agulha_canion", "cinzas": "tripo/pai_pico_vulcanico",
	"charco": "tripo/rec_rocha_musgo", "bosque": "tripo/rec_rocha_musgo", "salinas": "tripo/pai_rocha_salinas"}
## Peças mais largas que a agulha comum: tamanho no lugar dela, para não virarem um morro.
const ROCHA_TAM := {"tripo/rec_rocha_musgo": 0.6}
## Raio do pé de cada peça, em fração da escala (para a colisão).
const ROCHA_RAIO := {"tripo/pai_penhasco_gelo": 0.38, "tripo/pai_agulha_canion": 0.18, "tripo/pai_pico_vulcanico": 0.42,
	"tripo/rec_rocha_musgo": 0.42, "tripo/pai_rocha_salinas": 0.3}
## Natureza do Tripo espalhada pelo mapa: escala mínima e máxima (o modelo tem ~1 m no arquivo) e o
## raio da colisão em fração da escala (só para os grandes).
const TRIPO_ESC := {
	"tripo/rec_arvore_a": [3.2, 7.8, 0.0], "tripo/rec_arvore_b": [3.0, 7.4, 0.0],
	"tripo/rec_rocha_a": [1.3, 4.4, 0.42], "tripo/rec_rocha_b": [1.4, 4.6, 0.4], "tripo/rec_sal": [1.4, 3.2, 0.3],
	# kit de flores e capim (22/12, tools/separar_kit_tripo.py)
	"tripo/nat_margaridas": [0.55, 0.8, 0.0], "tripo/nat_campainhas": [0.6, 0.95, 0.0], "tripo/nat_botoes_ouro": [0.5, 0.75, 0.0],
	"tripo/nat_capim": [0.55, 0.95, 0.0], "tripo/nat_capim_palha": [0.6, 1.0, 0.0], "tripo/nat_samambaia": [0.6, 1.0, 0.0],
	"tripo/nat_grama": [0.5, 0.85, 0.0], "tripo/nat_flores": [0.5, 0.8, 0.0], "tripo/nat_arbusto": [0.6, 1.7, 0.0], "tripo/lg_arbusto": [1.0, 2.4, 0.0],
	"tripo/nat_pedrinha": [0.5, 0.9, 0.0],
	"tripo/nat_pinheiro_neve": [3.8, 8.8, 0.0], "tripo/nat_pinheirinho_neve": [0.9, 2.2, 0.0], "tripo/nat_pinheirinho4": [1.4, 2.8, 0.0], "tripo/nat_pedra_neve": [1.3, 3.6, 0.4],
	"tripo/nat_coluna": [3.0, 4.5, 0.25], "tripo/nat_arvore_outono": [3.4, 7.4, 0.0], "tripo/nat_arvore_queimada": [3.0, 7.0, 0.0],
	"tripo/nat_cogumelos": [0.5, 0.9, 0.0], "tripo/nat_tronco": [1.0, 1.6, 0.0], "tripo/nat_toco": [1.1, 1.7, 0.4],
	"tripo/nat_musgo": [2.0, 3.2, 0.2],
	# lote 6 (árvores, pedras e cristais de cada terra)
	"tripo/nat_carvalho_bosque": [6.0, 9.0, 0.0], "tripo/nat_arvore_ambar": [5.0, 7.5, 0.0], "tripo/nat_arvore_campina": [4.5, 7.0, 0.0],
	"tripo/nat_macieira": [3.2, 4.8, 0.0], "tripo/nat_zimbro_canion": [3.0, 5.0, 0.0], "tripo/nat_acacia_canion": [5.0, 7.5, 0.0],
	"tripo/nat_pinheiro_pedreira": [5.0, 8.0, 0.0], "tripo/nat_arvore_sal": [3.5, 5.5, 0.0], "tripo/nat_salgueiro_charco": [4.5, 7.0, 0.0],
	"tripo/nat_mangue": [4.5, 7.0, 0.0], "tripo/nat_arvore_escura": [4.5, 7.0, 0.0], "tripo/nat_arvore_brasa": [4.5, 7.0, 0.0],
	"tripo/nat_arvore_gelo": [2.4, 3.6, 0.0], "tripo/nat_arvore_vila": [3.2, 4.5, 0.0],
	"tripo/nat_cacto": [1.2, 2.6, 0.0], "tripo/nat_arbusto_sal": [0.8, 1.4, 0.0],
	"tripo/rec_veio_ferro": [1.6, 3.4, 0.42], "tripo/rec_rocha_canion": [1.8, 3.6, 0.35], "tripo/rec_rocha_musgo": [1.4, 3.0, 0.42],
	"tripo/rec_obsidiana": [1.8, 3.4, 0.38], "tripo/nat_pedra_lava": [0.7, 1.4, 0.0], "tripo/rec_bloco_gelo": [1.6, 3.0, 0.4],
	"tripo/pai_rocha_salinas": [6.0, 11.0, 0.3], "tripo/pai_mesa_canion": [4.5, 7.0, 0.42], "tripo/nat_laje_sal": [1.0, 2.2, 0.0],
	"tripo/pr_drop_minerio": [0.5, 0.9, 0.0], "tripo/rec_cristal_eco": [1.8, 3.2, 0.35], "tripo/rec_sal_rosa": [1.6, 3.0, 0.32],
	"tripo/rec_enxofre": [0.9, 1.7, 0.0], "tripo/nat_cristais_pequenos": [0.6, 1.1, 0.0],
	# kit de rochas (kitrochas.fbx: areia, neve, pedra, vulcânica) e as rochas grandes de neve/areia/vulcânica
	"tripo/nat_rocha_neve": [2.6, 5.2, 0.42], "tripo/nat_rocha_areia": [2.6, 5.2, 0.42], "tripo/nat_rocha_vulcanica": [2.6, 5.2, 0.42],
	"tripo/nat_kr_areia": [1.4, 3.6, 0.38], "tripo/nat_kr_neve": [1.4, 3.6, 0.38], "tripo/nat_kr_lava": [1.6, 4.0, 0.4],
	"tripo/nat_kr_areia_dupla": [0.6, 1.2, 0.0], "tripo/nat_kr_lava_dupla": [0.6, 1.2, 0.0],
	# árvores arvore1–7.fbx do usuário, uma por bioma (1 vulcânica, 2/6 neve, 3 praia, 4 pinheiro, 5 cânion, 7 verde)
	"tripo/nat_arvore1": [6.0, 9.0, 0.0], "tripo/nat_arvore2": [5.0, 8.0, 0.0], "tripo/nat_arvore3": [5.0, 7.5, 0.0],
	"tripo/nat_arvore4": [5.0, 8.0, 0.0], "tripo/nat_arvore4b": [5.0, 8.0, 0.0], "tripo/nat_arvore5": [6.0, 8.5, 0.0], "tripo/nat_arvore6": [4.5, 7.0, 0.0],
	"tripo/nat_arvore7": [5.5, 8.0, 0.0], "tripo/nat_arvore7b": [5.5, 8.0, 0.0], "tripo/nat_arvore7c": [5.5, 8.0, 0.0],
	# kits do usuário (16/12), separados por tools/separar_kit_natureza.py: 1 m de altura no arquivo
	"tripo/nat_arvore_abeto": [6.0, 9.5, 0.0], "tripo/nat_arvore_betula": [5.5, 8.0, 0.0], "tripo/nat_arvore_retorcida": [4.0, 6.0, 0.0],
	"tripo/nat_arvore_brejo_cipreste": [6.5, 10.0, 0.0], "tripo/nat_arvore_brejo_mangue": [4.5, 7.0, 0.0],
	"tripo/nat_arvore_brejo_chorao": [5.5, 8.0, 0.0], "tripo/nat_arvore_brejo_figueira": [6.5, 9.5, 0.0], "tripo/nat_arvore_brejo_alta": [6.5, 10.0, 0.0], "tripo/nat_arvore_brejo_tronco": [3.0, 5.0, 0.0],
	"tripo/nat_arvore_brejo_barbas": [5.0, 8.0, 0.0], "tripo/nat_arvore_seca_josue": [3.5, 5.5, 0.0], "tripo/nat_arvore_seca_espinho": [3.2, 5.0, 0.0],
	"tripo/nat_arvore_seca_baoba": [6.0, 9.0, 0.0], "tripo/nat_arvore_seca_torta": [3.5, 5.5, 0.0], "tripo/nat_arvore_palmeira": [5.0, 7.0, 0.0], "tripo/nat_arvore_oliveira": [3.5, 5.5, 0.0],
	"tripo/nat_arvore_mata_inclinada": [5.5, 8.0, 0.0], "tripo/nat_arvore_mata_figueira": [6.5, 9.0, 0.0],
	"tripo/nat_arvore_mata_tronco": [3.5, 5.5, 0.0], "tripo/nat_arvore_folha_outono": [5.0, 7.5, 0.0], "tripo/nat_arvore_flor_rosa": [4.5, 7.0, 0.0],
	"tripo/nat_arvore_cinza_torta": [3.0, 5.0, 0.0], "tripo/nat_rocha_kit_torre": [4.0, 7.5, 0.32], "tripo/nat_rocha_kit_canion_b": [1.2, 2.6, 0.75], "tripo/nat_rocha_kit_enxofre": [0.9, 1.8, 0.7],
	"tripo/nat_arvore_seca_prata": [3.5, 5.5, 0.0], "tripo/nat_rocha_kit_redonda": [1.3, 3.0, 0.5], "tripo/nat_rocha_kit_dente": [2.5, 5.5, 0.42],
	"tripo/nat_rocha_kit_agulhas": [2.0, 4.5, 0.5], "tripo/nat_rocha_kit_cogumelo": [2.5, 4.5, 0.45], "tripo/nat_rocha_kit_blocos_areia": [1.5, 3.0, 0.65], "tripo/nat_rocha_kit_monte": [1.6, 3.4, 0.6],
	"tripo/nat_rocha_kit_musgosa": [1.2, 2.8, 0.65], "tripo/nat_rocha_kit_rachada": [1.5, 3.4, 0.55], "tripo/nat_rocha_kit_pilha": [0.4, 0.8, 0.0], "tripo/nat_rocha_kit_bosque": [1.1, 2.4, 0.65],
	"tripo/nat_rocha_kit_canion_a": [1.4, 3.0, 0.6], "tripo/nat_rocha_kit_lava_escura": [1.4, 3.2, 0.6], "tripo/nat_rocha_kit_basalto": [2.4, 5.0, 0.42], "tripo/nat_rocha_kit_lava_porosa": [1.1, 2.2, 0.7],
	"tripo/nat_rocha_kit_neve": [1.4, 3.2, 0.7], "tripo/nat_rocha_kit_praia": [1.0, 2.0, 0.7], "tripo/nat_tronco_musgo": [0.8, 1.3, 0.0], "tripo/nat_tronco_cogumelos": [0.6, 1.0, 0.0],
	"tripo/nat_tronco_seco": [0.7, 1.2, 0.0], "tripo/nat_tronco_queimado": [0.8, 1.4, 0.0], "tripo/nat_tronco_neve": [0.7, 1.2, 0.0], "tripo/nat_toco_musgo": [0.7, 1.2, 0.0],
	"tripo/nat_toco_oco": [1.4, 2.4, 0.45],
	"tripo/nat_galhos_neve_a": [0.7, 1.2, 0.0], "tripo/nat_galhos_pinha_neve": [0.5, 0.9, 0.0], "tripo/nat_arbusto_samambaia": [0.7, 1.2, 0.0], "tripo/nat_arbusto_samambaia_larga": [0.6, 1.0, 0.0],
	"tripo/nat_arbusto_flores": [0.7, 1.2, 0.0], "tripo/nat_arbusto_canion": [0.7, 1.3, 0.0], "tripo/nat_arbusto_cinza": [0.8, 1.5, 0.0], "tripo/nat_arbusto_neve": [0.7, 1.4, 0.0],
	"tripo/nat_arbusto_bagas": [0.8, 1.3, 0.0], "tripo/nat_agave": [0.7, 1.3, 0.0], "tripo/nat_capim_seco": [0.5, 0.9, 0.0], "tripo/nat_seixos_claros": [0.3, 0.55, 0.0],
	"tripo/nat_seixos_praia": [0.2, 0.35, 0.0], "tripo/nat_praia_conchas": [0.22, 0.38, 0.0], "tripo/nat_praia_estrela": [0.18, 0.3, 0.0], "tripo/nat_praia_tronco": [0.7, 1.3, 0.0],
	"tripo/nat_arvore_seca_guarda": [4.5, 7.0, 0.0], "tripo/nat_arvore_brejo_copada": [6.0, 9.0, 0.0], "tripo/nat_arvore_mata_fina": [5.0, 7.5, 0.0], "tripo/nat_capim_praia": [1.1, 1.9, 0.0],
	"tripo/est_caixa_corda": [0.7, 1.0, 0.9],
}
## Triângulos por cópia nos enfeites espalhados (os modelos do Tripo vêm com ~12 mil).
const TRIPO_TRIS := {
	"tripo/rec_arvore_a": 900, "tripo/rec_arvore_b": 900, "tripo/rec_rocha_a": 600, "tripo/rec_rocha_b": 600,
	"tripo/rec_sal": 600, "tripo/nat_grama": 250, "tripo/nat_arbusto": 400,
	"tripo/nat_pinheiro_neve": 900, "tripo/nat_pinheirinho_neve": 300, "tripo/nat_coluna": 600,
	"tripo/nat_arvore_outono": 900, "tripo/nat_arvore_queimada": 1500, "tripo/nat_tronco": 300,
	"tripo/nat_toco": 400, ROCHA: 900, "tripo/pai_penhasco_gelo": 900, "tripo/pai_agulha_canion": 900,
	"tripo/nat_musgo": 500,
	"tripo/nat_carvalho_bosque": 900, "tripo/nat_arvore_ambar": 900, "tripo/nat_arvore_campina": 900, "tripo/nat_macieira": 700,
	"tripo/nat_zimbro_canion": 700, "tripo/nat_acacia_canion": 800, "tripo/nat_pinheiro_pedreira": 900, "tripo/nat_arvore_sal": 700,
	"tripo/nat_salgueiro_charco": 900, "tripo/nat_mangue": 900, "tripo/nat_arvore_escura": 900, "tripo/nat_arvore_brasa": 900,
	"tripo/nat_arvore_gelo": 800, "tripo/nat_arvore_vila": 700, "tripo/nat_cacto": 300,
	"tripo/rec_veio_ferro": 600, "tripo/rec_rocha_canion": 600, "tripo/rec_rocha_musgo": 600,
	"tripo/rec_bloco_gelo": 500, "tripo/pai_rocha_salinas": 900, "tripo/pai_mesa_canion": 900,
	"tripo/rec_enxofre": 400,
	"tripo/nat_rocha_neve": 900, "tripo/nat_rocha_areia": 900, "tripo/nat_rocha_vulcanica": 900,
	"tripo/nat_arvore1": 1200, "tripo/nat_arvore2": 1200, "tripo/nat_arvore3": 1200, "tripo/nat_arvore4": 1200, "tripo/nat_arvore4b": 1200,
	"tripo/nat_arvore5": 1200, "tripo/nat_arvore6": 1200, "tripo/nat_arvore7": 1200, "tripo/nat_arvore7b": 1200, "tripo/nat_arvore7c": 1200,
	"tripo/nat_kr_areia": 600,
	"tripo/nat_arvore_abeto": 1500, "tripo/nat_arvore_betula": 1500, "tripo/nat_arvore_retorcida": 1500,
	"tripo/nat_arvore_brejo_cipreste": 1500, "tripo/nat_arvore_brejo_mangue": 1500, "tripo/nat_arvore_brejo_chorao": 1500, "tripo/nat_arvore_brejo_figueira": 1500,
	"tripo/nat_arvore_brejo_alta": 1500, "tripo/nat_arvore_brejo_tronco": 1500, "tripo/nat_arvore_brejo_barbas": 1500, "tripo/nat_arvore_seca_josue": 1500,
	"tripo/nat_arvore_seca_espinho": 1500, "tripo/nat_arvore_seca_baoba": 1500, "tripo/nat_arvore_seca_torta": 1500, "tripo/nat_arvore_palmeira": 1500, "tripo/nat_arvore_oliveira": 1500,
	"tripo/nat_arvore_mata_inclinada": 1500, "tripo/nat_arvore_mata_figueira": 1500, "tripo/nat_arvore_mata_tronco": 1500,
	"tripo/nat_arvore_folha_outono": 1500, "tripo/nat_arvore_flor_rosa": 1500, "tripo/nat_arvore_cinza_torta": 1500,
	"tripo/nat_rocha_kit_torre": 700, "tripo/nat_rocha_kit_canion_b": 700, "tripo/nat_rocha_kit_enxofre": 700, "tripo/nat_arvore_seca_prata": 1500,
	"tripo/nat_rocha_kit_redonda": 700, "tripo/nat_rocha_kit_dente": 700, "tripo/nat_rocha_kit_agulhas": 700, "tripo/nat_rocha_kit_cogumelo": 700, "tripo/nat_rocha_kit_blocos_areia": 700,
	"tripo/nat_rocha_kit_monte": 700, "tripo/nat_rocha_kit_musgosa": 700, "tripo/nat_rocha_kit_rachada": 700, "tripo/nat_rocha_kit_pilha": 700, "tripo/nat_rocha_kit_bosque": 700,
	"tripo/nat_rocha_kit_canion_a": 700, "tripo/nat_rocha_kit_lava_escura": 700, "tripo/nat_rocha_kit_basalto": 700, "tripo/nat_rocha_kit_lava_porosa": 700, "tripo/nat_rocha_kit_neve": 700,
	"tripo/nat_rocha_kit_praia": 700, "tripo/nat_tronco_musgo": 450, "tripo/nat_tronco_cogumelos": 450, "tripo/nat_tronco_seco": 450, "tripo/nat_tronco_queimado": 450,
	"tripo/nat_tronco_neve": 450, "tripo/nat_toco_musgo": 450, "tripo/nat_toco_oco": 450,
	"tripo/nat_galhos_neve_a": 450, "tripo/nat_galhos_pinha_neve": 700, "tripo/nat_arbusto_samambaia": 700, "tripo/nat_arbusto_samambaia_larga": 450,
	"tripo/nat_arbusto_flores": 450, "tripo/nat_arbusto_canion": 450, "tripo/nat_arbusto_cinza": 450, "tripo/nat_arbusto_neve": 700, "tripo/nat_arbusto_bagas": 700,
	"tripo/nat_agave": 700, "tripo/nat_capim_seco": 450, "tripo/nat_praia_conchas": 450,
	"tripo/nat_praia_estrela": 450, "tripo/nat_praia_tronco": 450,
	"tripo/nat_arvore_seca_guarda": 1500, "tripo/nat_arvore_brejo_copada": 1500, "tripo/nat_arvore_mata_fina": 1500, "tripo/nat_capim_praia": 450, "tripo/est_caixa_corda": 700,
}
const ROCHA_ESCALA := 1.75
## o pé fica um pouco enterrado (fração da altura)
const ROCHA_PE := 0.06


func _giro_rocha(pos: Vector3, esc: float) -> Transform3D:
	var e := esc * ROCHA_ESCALA
	var largo := rng.randf_range(0.85, 1.45)
	var alto := rng.randf_range(0.7, 1.2)
	var base := Basis(Vector3.UP, rng.randf() * TAU)
	var eixo := Vector3(rng.randf_range(-1.0, 1.0), 0, rng.randf_range(-1.0, 1.0)).normalized()
	base = Basis(eixo, rng.randf_range(0.0, 0.12)) * base
	base = base.scaled_local(Vector3(e * largo, e * alto, e * largo))
	# o pé fica um pouco enterrado para não aparecer a beirada do modelo
	return Transform3D(base, pos + Vector3(0, -ROCHA_PE * e * alto * 0.6, 0))


## O que o mar deixa na areia: [peça, peso, colisão (raio em fração da escala; 0 = passa por cima)].
const PRAIA := [["tripo/nat_praia_conchas", 5, 0.0], ["tripo/nat_seixos_praia", 4, 0.0], ["tripo/nat_praia_estrela", 3, 0.0],
	["tripo/nat_praia_tronco", 3, 0.0], ["tripo/nat_rocha_kit_praia", 2, 0.7]]
## O que cresce ou foi largado na areia, num segundo sorteio (o primeiro não muda de lugar).
## Quarto valor: cor multiplicada (o capim sai quase preto contra a areia clara).
const PRAIA_VERDE := [["tripo/nat_capim_praia", 12, 0.0, Color(1.9, 1.95, 1.35)], ["tripo/nat_arvore_palmeira", 3, 0.06], ["tripo/est_caixa_corda", 1, 0.75]]
## O que não nasce na praia da Geleira do Vento: a palmeira ficava ao lado dos pilares de gelo e das pedras com neve.
const PRAIA_QUENTE := ["tripo/nat_capim_praia", "tripo/nat_arvore_palmeira"]


## Conchas, seixos, troncos trazidos pela maré e pedras nas praias, em grupinhos. Sorteio próprio
## pela semente: o resto do mapa não muda de lugar.
func _enfeitar_praias(por_modelo: Dictionary, lista: Array = PRAIA, sal := 157, densidade := 0.014) -> void:
	var r := RandomNumberGenerator.new()
	r.seed = int(semente) * sal + 41
	var saco: Array = []
	for p in lista:
		for k in int(p[1]):
			saco.append(p)
	for k in int(PI * MAPA_RAIO * MAPA_RAIO * densidade):
		var a := r.randf() * TAU
		var meio := Vector3(cos(a), 0, sin(a)) * sqrt(r.randf()) * (MAPA_RAIO - 3.0)
		if relevo.areia(meio) < 0.3 or plateau_at(meio) == null:
			continue
		for i in r.randi_range(1, 3):
			var p: Array = saco[r.randi() % saco.size()]
			var pos := meio + Vector3(r.randf_range(-2.5, 2.5), 0, r.randf_range(-2.5, 2.5))
			var faixa: Array = TRIPO_ESC[p[0]]
			var esc := r.randf_range(faixa[0], faixa[1])
			var giro := Basis(Vector3.UP, r.randf() * TAU)
			if relevo.areia(pos) < 0.3 or em_lago(pos, 0.5) or dist_trilha(pos) < 3.0 or not _livre(pos, 1.6 if p[2] > 0.0 else 0.8):
				continue
			if p[0] in PRAIA_QUENTE and _regiao(pos)["bioma"] == "gelo":
				if p[2] > 0.0:
					_marcar(pos)  # o lugar segue reservado: o resto do mapa não muda
				continue
			var chave := [p[0], p[3] if p.size() > 3 else Color.WHITE, Vector2i(floori(pos.x / 60.0), floori(pos.z / 60.0))]
			if not por_modelo.has(chave):
				por_modelo[chave] = []
				_ids_cen[chave] = []
			por_modelo[chave].append(Transform3D(giro.scaled(Vector3.ONE * esc), pos - Vector3(0, 0.08 * esc, 0)))
			var id := -1
			if p[2] > 0.0:
				var raio: float = p[2] * esc
				id = coleta.registrar(p[0], pos, raio + 0.2)
				var forma := CylinderShape3D.new()
				forma.radius = raio
				forma.height = maxf(1.5, esc * 1.6)
				# o tronco da palmeira fica com o das outras árvores: em "Rochas", andar contra ele fazia subir por ele
				var corpo := get_node("Cenario" if coleta.tipo_do_modelo(p[0]) == "madeira" else "Rochas")
				var cs := Util.collider(corpo, forma, pos + Vector3(0, forma.height * 0.5 - 0.6, 0))
				if id >= 0:
					coleta.ligar_colisao(id, cs)
				_marcar(pos)
			_ids_cen[chave].append(id)


## Junta uma rocha de penhasco e devolve o raio do pé, para a colisão.
func _rocha(por_modelo: Dictionary, tinta: Color, pos: Vector3, esc: float, modelo: String = ROCHA, colhivel := false) -> float:
	var t := _giro_rocha(pos, esc * float(ROCHA_TAM.get(modelo, 1.0)))
	if modelo != ROCHA:
		tinta = Color.WHITE  # as peças de paisagem já vêm na cor do bioma
	var chave := [modelo, tinta, Vector2i(floori(pos.x / 60.0), floori(pos.z / 60.0))]
	if not por_modelo.has(chave):
		por_modelo[chave] = []
		_ids_cen[chave] = []
	por_modelo[chave].append(t)
	var raio := float(ROCHA_RAIO.get(modelo, 0.2)) * t.basis.get_scale().x
	_ids_cen[chave].append(coleta.registrar(modelo, pos, raio + 0.3) if colhivel else -1)
	return raio


## Onde as miudezas (capim, flores, pedrinhas) se juntam: 0 = clareira (respiro), 1 = moita.
## Manchas de ~25 m, com outro desenho que o dos bosques (relevo.tufo), para as moitas não ficarem
## só debaixo das árvores.
func _moita(pos: Vector3) -> float:
	return clampf(relevo.tufo(pos * 1.7 + Vector3(137.0, 0.0, -59.0)) * 1.5 - 0.15, 0.04, 1.0)


## Algumas miudezas do bioma em volta do pé de uma árvore ou rocha grande (o "conjunto").
func _miudos_no_pe(por_modelo: Dictionary, b: Dictionary, tinta: Color, centro: Vector3, raio: float, quantas: int) -> void:
	if quantas <= 0 or not b.has("miudos"):
		return
	var lista: Array = (b["miudos"] as Array).filter(func(m): return not String(m).contains("tree") and not String(m).contains("tronco") and not String(m).contains("drop"))
	if lista.is_empty():
		return
	for i in rng.randi_range(maxi(quantas - 1, 1), quantas + 1):
		var a := rng.randf() * TAU
		var p := centro + Vector3(cos(a), 0, sin(a)) * (maxf(raio, 0.4) + rng.randf_range(0.5, 2.2))
		if dist_trilha(p) < 2.6 or em_lago(p, 0.6) or relevo.inclinacao(p) > 0.4:
			continue
		_juntar(por_modelo, [lista[rng.randi() % lista.size()], tinta], p, rng.randf_range(1.8, 3.0))


const EM_TOUCEIRA := ["tripo/nat_margaridas", "tripo/nat_campainhas", "tripo/nat_botoes_ouro", "tripo/nat_capim", "tripo/nat_capim_palha", "tripo/nat_samambaia"]


## Terras secas (Salinas, Pedreira, Cânion): as miudezas ficam em grupos, com chão limpo entre eles.
const CHAO_LIMPO := {"salinas": 0.42, "pedreira": 0.25, "canion": 0.25}
## _juntar só consome os sorteios, sem pôr nada: tirar uma peça não muda o resto do mapa.
var _so_sorteio := false


func _em_clareira(bioma: String, pos: Vector3) -> bool:
	return _moita(pos) < float(CHAO_LIMPO.get(bioma, 0.0)) and dist_trilha(pos) > 5.0


func _juntar(por_modelo: Dictionary, chave: Array, pos: Vector3, esc: float, colhivel := false) -> void:
	if TRIPO_ESC.has(chave[0]):
		# modelos do Tripo têm ~1 m no arquivo: a escala vem da tabela, e cada pedaço de 60 m do mapa
		# vira um MultiMesh próprio (fica de fora da câmera e o LOD automático vale por pedaço)
		var faixa: Array = TRIPO_ESC[chave[0]]
		if esc < float(faixa[0]) or esc > float(faixa[1]):
			esc = rng.randf_range(faixa[0], faixa[1])
		chave = [chave[0], chave[1], Vector2i(floori(pos.x / 60.0), floori(pos.z / 60.0))]
	if not por_modelo.has(chave) and not _so_sorteio:
		por_modelo[chave] = []
		_ids_cen[chave] = []
	# miudezas com proporções e inclinação um pouco diferentes, para não parecerem carimbadas
	var forma := Vector3.ONE * esc
	var giro := Basis(Vector3.UP, rng.randf() * TAU)
	if not colhivel:
		var largo := rng.randf_range(0.8, 1.25)
		forma = Vector3(esc * largo, esc * rng.randf_range(0.75, 1.25), esc * largo * rng.randf_range(0.85, 1.15))
		giro = Basis(Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)).normalized(), rng.randf_range(0.0, 0.12)) * giro
	if _so_sorteio:
		return
	var afunda := 0.0
	if chave[0] == "tripo/rec_veio_ferro":
		# o bloco de ferro é quase uma bola: cada cópia tomba para um lado, achatada, menor e meio enterrada
		# (sorteio próprio pela posição), senão lia como bala de canhão repetida
		var rf := RandomNumberGenerator.new()
		rf.seed = hash(Vector2i(roundi(pos.x * 10.0), roundi(pos.z * 10.0)))
		var e3 := esc * rf.randf_range(0.5, 0.8)
		forma = Vector3(e3 * rf.randf_range(0.9, 1.5), e3 * rf.randf_range(0.6, 1.05), e3 * rf.randf_range(0.75, 1.1))
		giro = giro * Basis(Vector3(rf.randf_range(-1, 1), 0, rf.randf_range(-1, 1)).normalized(), rf.randf_range(0.3, 0.75))
		afunda = e3 * rf.randf_range(0.12, 0.25)
	por_modelo[chave].append(Transform3D(giro.scaled_local(forma) if afunda > 0.0 else giro.scaled(forma), pos - Vector3(0, afunda, 0)))
	if String(chave[0]).contains("cacto"):
		_marcar(pos)  # alto demais para ficar em cima de um acampamento (encontros.gd)
	var raio := float(TRIPO_ESC[chave[0]][2]) * esc if TRIPO_ESC.has(chave[0]) and TRIPO_ESC[chave[0]].size() > 2 else 0.5
	_ids_cen[chave].append(coleta.registrar(chave[0], pos, maxf(raio, 0.5) + 0.2) if colhivel else -1)
	if chave[0] in EM_TOUCEIRA and not colhivel:
		# flor e capim nascem em touceira: mais 2 a 4 pés menores em volta (sorteio próprio pela posição: o
		# resto do mundo continua igual)
		var r2 := RandomNumberGenerator.new()
		r2.seed = hash(Vector2i(roundi(pos.x * 10.0), roundi(pos.z * 10.0)))
		for i in r2.randi_range(2, 4):
			var a := r2.randf() * TAU
			var q := pos + Vector3(cos(a), 0, sin(a)) * r2.randf_range(0.35, 1.3)
			var e2 := esc * r2.randf_range(0.55, 0.95)
			por_modelo[chave].append(Transform3D(Basis(Vector3.UP, r2.randf() * TAU).scaled(Vector3(e2, e2 * r2.randf_range(0.85, 1.2), e2)), q))
			_ids_cen[chave].append(-1)


## Guardas parados no acampamento e longe de todos os jogadores ficam desligados por completo (sem
## processo, física e animação). Os acampamentos grandes chegam a quase 300 guardas no mapa, e mesmo
## dormindo eles pesavam na física do anfitrião. Religam quando alguém chega a GUARDA_ACORDA metros.
const GUARDA_ACORDA := 95.0
var _guardas_t := 0.0


func _adormecer_guardas(delta: float) -> void:
	_guardas_t -= delta
	if _guardas_t > 0.0:
		return
	_guardas_t = 0.5
	var jogadores: Array = []
	for p in get_tree().get_nodes_in_group("players"):
		jogadores.append((p as Node3D).global_position)
	for g in guards:
		var e = g["no"]
		if not is_instance_valid(e):
			continue
		var longe := true
		for q in jogadores:
			if Util.flat_dist(q, e.global_position) < GUARDA_ACORDA:
				longe = false
				break
		if longe and e._dormindo:
			e.process_mode = Node.PROCESS_MODE_DISABLED
		elif not longe and e.process_mode == Node.PROCESS_MODE_DISABLED:
			e.process_mode = Node.PROCESS_MODE_INHERIT


## Recoloca os guardas que faltam em cada acampamento (chamado no início e a cada amanhecer).
func _populate_camps() -> void:
	var alive: Array = []
	for g in guards:
		if is_instance_valid(g["no"]):
			alive.append(g)
			Perigo.amanhecer(self, g["no"])
	guards = alive
	for i in regioes.size():
		var area: Dictionary = regioes[i]
		var center: Vector3 = area["centro"]
		var wanted: Array = area["guardas"]
		var have := 0
		for g in guards:
			if g["area"] is int and g["area"] == i:
				have += 1
		for j in range(have, wanted.size()):
			var ang := rng.randf() * TAU
			var pos := center + Vector3(cos(ang), 0, sin(ang)) * rng.randf_range(2.0, 6.0)
			var e = novo_guarda(wanted[j], pos + Vector3(0, 0.3, 0))
			e.home = pos
			guards.append({"area": i, "tipo": wanted[j], "no": e})
	if exploracao != null:
		exploracao.povoar_acampamentos(rng)
	if encontros != null:
		encontros.povoar_lobos()


## Clima deste ponto: "frio", "calor" ou "" (dentro da Fenda não há clima).
func clima_em(pos: Vector3) -> String:
	if masmorra != null and masmorra.dentro(pos):
		return ""
	var pl = regiao_em(pos)
	return String(pl.get("clima", "")) if pl != null else ""


## Dano de clima por segundo neste ponto (0 fora dos biomas de frio/calor), maior quanto mais fundo no bioma.
func dano_clima(pos: Vector3) -> float:
	if clima_em(pos) == "":
		return 0.0
	var pl = regiao_em(pos)
	var fundo := clampf(1.0 - Util.flat_dist(pos, pl["centro"]) / float(pl["raio"]), 0.0, 1.0)
	return lerpf(CLIMA_DANO, CLIMA_DANO_FUNDO, fundo)


## Sem o traje certo, o frio/calor impede a cura.
func sem_cura_clima(p) -> bool:
	var c := clima_em(p.global_position)
	return c != "" and not protegido(p, c) and not (pets != null and pets.segura(p, c))


func protegido(p, clima: String) -> bool:
	return p.traje != "" and Game.TRAJES.has(p.traje) and Game.TRAJES[p.traje]["protege"] == clima


## Quanto do dano de frio/calor o jogador evita sem traje: comida (Ensopado de Viagem) e a árvore (Pele Curtida).
func resistencia_clima(p) -> float:
	var r: float = float(pesca.RECEITAS.get(p.refeicao, {}).get("clima", 0.0)) + p.talento("clima")
	return clampf(r, 0.0, 0.85)


## Anfitrião ou solo: frio e calor tiram vida de quem está sem o traje certo.
func _sofrer_clima(delta: float) -> void:
	_clima_t -= delta
	if _clima_t > 0.0:
		return
	_clima_t = 1.0
	for p in get_tree().get_nodes_in_group("players"):
		if p.dead or p.mist_left > 0.0:
			continue
		var c := clima_em(p.global_position)
		if c == "" or protegido(p, c) or pets.segura(p, c):
			p.set_meta("clima_aviso", "")
			continue
		p.take_damage(dano_clima(p.global_position) * (1.0 - resistencia_clima(p)))
		if String(p.get_meta("clima_aviso", "")) != c:
			p.set_meta("clima_aviso", c)
			var traje := "Traje de Geada" if c == "frio" else "Traje de Brasa"
			var chefe := "Carapaçu" if c == "frio" else "Tecelão de Cinza"
			var aviso := "%s! Sem o %s você perde vida aqui. O Ivo forja um com o material do %s; até lá, o Ensopado de Viagem da Fogueira ajuda." % ["Que frio" if c == "frio" else "Que calor", traje, chefe]
			if p == player:
				hud.toast(aviso)
			elif Rede.host():
				Rede.aviso.rpc_id(p.peer_id, aviso, false, 0.0)


## Em que região (bioma) fica este ponto: a vila no meio, senão a área ou ninho mais perto.
## null fora do mapa (na Névoa Funda) ou dentro de um lago.
func plateau_at(pos: Vector3) -> Variant:
	var dv := Util.flat_dist(pos, Vector3.ZERO)
	if dv > MAPA_RAIO or plateaus.is_empty() or em_lago(pos):
		return null
	return _regiao(pos)


## Como plateau_at, mas quem está com os pés na beira de um lago continua na região dele.
func regiao_em(pos: Vector3) -> Variant:
	for l in lagos:
		if Util.flat_dist(pos, l[0]) < float(l[1]):
			return _regiao(pos)
	return plateau_at(pos)


## Nome do lugar no painel do minimapa. As Arenas e a Fenda ficam debaixo do mapa: ali não vale a região de cima.
func nome_do_lugar(pos: Vector3) -> String:
	var arena: String = exploracao.terra_da_arena(pos) if exploracao != null else ""
	if arena != "":
		return "Arena · %s" % exploracao.terras[arena]["nome"]
	if masmorra != null and masmorra.no_fundo(pos):
		return masmorra.profundas.nome_do_lugar()
	if masmorra != null and masmorra.dentro(pos):
		return "Fenda na Névoa"
	var pl = regiao_em(pos)
	return pl["nome"] if pl != null else "Beira da Névoa"


func _regiao(pos: Vector3) -> Variant:
	var dv := Util.flat_dist(pos, Vector3.ZERO)
	if dv <= PLATEAU_RADIUS:
		return plateaus[0]
	var melhor = null
	var dmin := INF
	var dists: Array = dists_biomas(pos)
	for i in dists.size():
		if dists[i] < dmin:
			dmin = dists[i]
			melhor = plateaus[i + 1]
	return melhor


## Distância de um ponto a cada região (plateaus[1..]), com a divisa torcida e só as da mesma terra.
func dists_biomas(p: Vector3) -> Array:
	if relevo != null:
		return relevo.dists_biomas(p)
	var r: Array = []
	for i in range(1, plateaus.size()):
		r.append(Util.flat_dist(p, plateaus[i]["centro"]))
	return r


# ---------------------------------------------------------------- ciclo

## A HUD e as placas do mundo se refazem umas 20 vezes por segundo: textos, caixas e "quem está ao alcance do E" a cada
## quadro custavam uns 3 ms, e na tela não dá para ver a diferença.
const HUD_CADA := 0.05
var _hud_left := 0.0
var _placas_left := 0.0
var _placas_modo := false


func _hud_da_vez(delta: float) -> void:
	_hud_left -= delta
	if _hud_left <= 0.0:
		_hud_left = HUD_CADA
		_update_hud()


func _placas_da_vez(delta: float) -> void:
	_placas_left -= delta
	# entrar numa cena, conversa ou foto esconde as placas no mesmo quadro
	var modo: bool = camera_cena or camera_foto or menu.is_open
	if _placas_left <= 0.0 or modo != _placas_modo:
		_placas_left = HUD_CADA
		_placas_modo = modo
		_atualizar_placas()


func _process(delta: float) -> void:
	Musica.querer(faixa_desejada())
	_placas_da_vez(delta)
	_update_camera(delta)
	_focar_vista(delta)
	_update_lighting(delta)
	if Rede.cliente():
		_process_convidado(delta)
		return
	if state != "playing":
		if Input.is_action_just_pressed("restart") and _sem_telas() and not queda.ativa:
			_restart()
		else:
			_hud_da_vez(delta)  # o painel ainda anda: a volta de quem caiu e o aviso do fim
		return
	_adormecer_guardas(delta)
	if preparo:
		_hud_da_vez(delta)
		_esperar_sala(delta)
		return

	if tem_bencao("sino_vivo"):
		bell.heal(2.0 * delta)
	_sufocar(delta)
	_sofrer_clima(delta)
	if not cenas.segura_o_dia() and not tutorial.segura_o_dia():  # a badalada e a aula dos controles não gastam o dia
		phase_left -= delta * masmorra.ritmo()
	if is_night and not levas.is_empty():
		_chegar_levas()
	if phase_left <= 0.0:
		if is_night:
			if is_instance_valid(colossus):
				phase_left = 0.0  # noite de colosso só acaba quando ele cair
			else:
				_start_day()
		else:
			_anoitecer()

	if spawn_queue > 0:
		spawn_timer -= delta * masmorra.ritmo()
		# 3x mais Enfumados (pedido de 10/12): saem 3 vezes mais rápido para a leva chegar junta.
		# Laço: num quadro lento (FPS baixo) saem todos os que já deviam ter saído, não só um.
		var saidos := 0
		while spawn_timer <= 0.0 and spawn_queue > 0 and saidos < 8:
			spawn_timer += rng.randf_range(0.17, 0.5)
			spawn_queue -= 1
			saidos += 1
			_spawn_enemy(false, _fila_rampas.pop_front() if not _fila_rampas.is_empty() else -1)
		spawn_timer = maxf(spawn_timer, -0.5)

	_auto_salvar -= delta
	if _auto_salvar <= 0.0:
		_auto_salvar = 90.0
		_salvar_meio_se_der()

	_conta_ataque -= delta
	if _conta_ataque <= 0.0:
		_contar_ataque()
	_hud_da_vez(delta)


## O dia acabou: a noite começa já, ou depois do mosaico da Irmã Calada (que para o mundo e volta aqui quando acaba).
func _anoitecer() -> void:
	phase_left = 0.0
	if not ordem.cena.segura_a_noite():
		_start_night()


func _start_night() -> void:
	is_night = true
	phase_left = NIGHT_LENGTH
	spawn_queue = 3 + day * 3
	if Save.mod_active("nevoa_densa") and not desafio.ativo:  # o Desafio é igual para todos
		spawn_queue = int(spawn_queue * 1.5)
	spawn_queue = maxi(1, int(round(spawn_queue * float(dif()["quantidade"]) * MULT_INIMIGOS
		* fator_coop(ENFUMADOS_COOP_SEM_FIM if dificuldade == "noite_sem_fim" else ENFUMADOS_COOP,
			ENFUMADOS_COOP_GRANDE))))
	# Noite Final: metade dos Enfumados, para a luta ser com o Silêncio e não só na muralha
	if chefe_da_noite(day) == "silencio":
		spawn_queue = maxi(1, spawn_queue / 2)
	elif chefe_da_noite(day) != "" or ordem.noite_da_irma():
		# noite de colosso: menos Enfumados, para dar para sair da vila e enfrentar o colosso
		# (ensaio com bots: no solo da Noite sem Fim a vila caía na noite 8 enquanto o jogador
		# cortava as âncoras do Tecelão)
		spawn_queue = maxi(1, int(round(spawn_queue * ENFUMADOS_NOITE_COLOSSO)))
	else:
		spawn_queue = int(round(spawn_queue * LEVA_A_MAIS))
	spawn_timer = 2.0
	Fx.play("noite", -2.0, 0.0)
	patrulha.anoitecer()  # os vigias fecham os portões (F abre de novo)
	var engolidas := avancar_nevoa(raio_nevoa_no_dia(day + 1))
	resgates.sumir()
	_sortear_evento("noite")
	match evento:
		"mare":
			spawn_queue = int(spawn_queue * 1.5)
		"lua_cinza":
			phase_left = NIGHT_LENGTH * 0.75
		"calmaria":
			spawn_queue = maxi(1, spawn_queue / 2)
	_update_caravan()
	_montar_levas()
	ordem.anoitecer()
	if chefe_da_noite(day) != "":
		_spawn_boss(chefe_da_noite(day))
		if colossus.kind == "silencio":
			hud.show_message(texto_chegada_silencio(), 9.0, true)
		else:
			hud.show_message("Noite %d\n%s emergiu da névoa em %s, a %s!\nVá ao encontro dele antes que chegue ao Sino-Brasa." % [day, colossus.boss_name(), NINHOS[ninho_atual]["nome"], rumo(Vector3.ZERO, colossus.global_position)], 6.0, true)
	elif ordem.noite_da_irma():
		hud.show_message(ordem.texto_da_noite(), 8.0, true)
	elif evento != "":
		hud.show_message("Noite %d\n%s" % [day, texto_evento()], 6.0, true)
	else:
		hud.show_message("Noite %d\nOs Enfumados sobem da névoa!" % day, 4.0, true)
	if not engolidas.is_empty():
		hud.toast("A névoa subiu e engoliu: %s." % ", ".join(engolidas))


## Divide os inimigos da noite em levas ao longo dela. A primeira chega já.
func _montar_levas() -> void:
	var total := spawn_queue
	var duracao := phase_left
	spawn_queue = 0
	levas.clear()
	_fila_rampas.clear()
	leva_atual = 0
	var resto := total
	for i in LEVAS.size():
		var n := resto if i == LEVAS.size() - 1 else int(round(total * float(LEVAS[i][1])))
		n = clampi(n, 0, resto)
		resto -= n
		var elite: bool = i == LEVAS.size() - 1 and day >= ELITE_DESDE and chefe_da_noite(day) == "" and not ordem.noite_da_irma()
		levas.append([duracao * (1.0 - float(LEVAS[i][0])), n, elite])
	_chegar_levas()


## Quantos Enfumados comuns desta leva dão lugar a Pavios: conta as torres de pé (ver TORRES_POR_PAVIO).
func pavios_da_leva(quantos: int) -> int:
	if day < OrdemScript.DESDE or chefe_da_noite(day) != "" or ordem.noite_da_irma():
		return 0
	var torres := get_tree().get_nodes_in_group("structures").filter(func(s): return s.kind == "torre" and s.health > 0.0).size()
	return mini(torres / TORRES_POR_PAVIO, quantos)


## Solta as levas cujo horário chegou.
func _chegar_levas() -> void:
	while not levas.is_empty() and phase_left <= float(levas[0][0]) + 0.01:
		var lv: Array = levas.pop_front()
		leva_atual += 1
		spawn_queue += int(lv[1])
		_pavios_na_fila = pavios_da_leva(int(lv[1]))
		_fila_rampas.append_array(rampas_da_leva(leva_atual, int(lv[1])))
		pets.avisar_leva(leva_atual, int(lv[1]), 0.0)
		spawn_timer = minf(spawn_timer, 1.0)
		if leva_atual > 1:
			Fx.play("noite", -6.0, 0.0)
			aviso_para_todos("%s leva da noite!%s" % ["Última" if levas.is_empty() else "Segunda" if leva_atual == 2 else "Terceira", " O Bruto Brasa-Negra vem junto." if bool(lv[2]) else ""], false)
		if leva_atual == 2:
			ordem.na_leva()
		if bool(lv[2]):
			_spawn_elite()


func _spawn_elite():
	var a := rng.randf() * TAU
	var pos := Vector3(cos(a), 0, sin(a)) * (PLATEAU_RADIUS + 16.0)
	if em_lago(pos, 2.0):
		pos = -pos
	pos.y = 0.3
	var e = _make_enemy("bruto_elite", pos)
	e.Inimigos.surge(e)
	return e


func _start_day() -> void:
	is_night = false
	# de dia ninguém novo vem atacar a vila; quem já estava atacando continua até cair (pedido de 23/12)
	levas.clear()
	_fila_rampas.clear()
	spawn_queue = 0
	day += 1
	_contar_ataque()
	if not Rede.cliente():
		pira.amanhecer()
	phase_left = duracao_dia()
	bell.heal(120.0)
	Fx.play("sino", 0.0, 0.0)
	for c in chests:
		if not na_nevoa(c.global_position):
			c.refill()
	for v in get_tree().get_nodes_in_group("vigias"):
		v.levantar()
	_populate_camps()
	drops.amanhecer()
	masmorra.sortear()
	resgates.sortear()
	ruina_andante.sortear()
	_sortear_evento("dia")
	if guiada.adiar("clima"):
		tempo.definir("")
	else:
		tempo.sortear(day, rng)
	_preparar_colosso()
	mascotes.amanheceu()
	missoes.sortear(0 if guiada.adiar("pedido") else day, rng)
	_update_caravan()
	if not desafio.ativo:
		Save.save_season(self)  # o desafio é numa sentada só: sem salvamento
	var extra := texto_ataque_de_dia() if vila_sob_ataque() else "Reforce a vila."
	if chefe_da_noite(day) != "":
		extra = "Esta noite vem algo grande. " + previsao_do_colosso()
	elif chefe_da_noite(day + 1) != "":
		extra = "A névoa está inquieta. Amanhã vem algo grande."
	if ordem.noite_da_irma():
		extra = "Os Pavios apagaram as fogueiras deles. Esta noite a líder da Ordem vem falar com vocês, sem uma palavra."
	if evento != "":
		extra = texto_evento() + "\n" + extra
	if tempo.atual != "":
		extra = tempo.texto() + "\n" + extra
	if missoes.ativo():
		extra += "\nPedido no Quadro: %s." % missoes.texto()
	if day > 1:
		progressao.dar_xp_todos(ProgressaoScript.XP["amanhecer"], "noites", day - 1)
	if sem_fim:
		extra = "Modo Sem Fim: os Enfumados estão %d%% mais fortes.\n" % int(round((escala_sem_fim() - 1.0) * 100.0)) + extra
	# na frente dos anúncios que os sorteios acima acabaram de pôr na fila (Fenda, Caravana, Ruína Andante)
	hud.show_message("%s\n%s" % [texto_dia(), extra], 8.0 if chefe_da_noite(day) != "" else 6.0 if evento != "" else 4.0, true)


## "Carapaçu de Água vem aí: use Gelo ou Raio.": o colosso desta noite, no elemento que o tempo de hoje traz, e o que
## funciona contra ele ("" se hoje não é dia de colosso).
func previsao_do_colosso() -> String:
	var kind := chefe_da_noite(day)
	if kind == "":
		return ""
	return Elementos.previsao(kind, BossScript.NAMES[kind], Elementos.variante(kind, tempo))


## A pele e os ataques do colosso desta noite ficam prontos já de manhã: montar tudo na hora em que ele sobe daria um
## engasgo.
func _preparar_colosso() -> void:
	var kind := chefe_da_noite(day)
	var el := Elementos.variante(kind, tempo) if kind != "" else ""
	if el == "":
		return
	# aos poucos: o amanhecer já tem muito o que montar, e às vezes ainda há luta na vila
	await BossScript.PeleElemental.preparar_aos_poucos(kind, el, get_tree())
	await get_tree().process_frame
	ImpactosScript.VfxElementos.aquecer(self, el)


# ---- o ataque que continua de dia

## Quantos monstros da noite ainda atacam a vila de dia (0 à noite). O anfitrião conta de meio em meio segundo;
## o convidado recebe na fotografia rápida.
var ataque_de_dia := 0
var _conta_ataque := 0.0


## A noite acabou, mas ainda há monstro dela atacando a vila? (vale também no convidado)
func vila_sob_ataque() -> bool:
	return ataque_de_dia > 0 and not is_night


## Os monstros que atacam a vila, vivos (anfitrião). Não contam: o colosso, guardas, animais, as emboscadas do
## dia e quem está na Fenda ou numa Arena.
func atacantes() -> Array:
	return get_tree().get_nodes_in_group("enemies").filter(func(e) -> bool:
		return not (e.is_guard or e.is_colossus or e.emboscada or e.bicho != "" or e.kind == "boneco" \
			or e.health <= 0.0 or e.is_queued_for_deletion() or masmorra.dentro(e.global_position)))


func _contar_ataque() -> void:
	_conta_ataque = 0.5
	var antes := ataque_de_dia
	ataque_de_dia = 0 if is_night else atacantes().size()
	if antes > 0 and ataque_de_dia == 0 and not is_night:
		Fx.play("sino", -4.0, 0.0)
		aviso_para_todos("O último atacante caiu. A vila está em paz até o anoitecer.", false)


func texto_ataque_de_dia() -> String:
	if ataque_de_dia == 1:
		return "Um Enfumado da noite ainda ataca a vila. Ele só para quando cair."
	return "%d Enfumados da noite ainda atacam a vila. Eles só param quando caírem." % ataque_de_dia


## Sorteia (ou não) o evento da fase que começa. Nunca repete o anterior; noite de colosso fica sem evento.
func _sortear_evento(fase: String) -> void:
	evento = ""
	if day < 2 or guiada.adiar("evento") or (fase == "noite" and chefe_da_noite(day) != ""):
		return
	# evento raro: sorteado antes, com chance pequena, e nunca duas noites seguidas
	if fase == "noite" and day >= Game.EVENTO_RARO_DESDE and _ultimo_evento != "chuva_brasa" and rng.randf() < Game.CHANCE_EVENTO_RARO:
		definir_evento("chuva_brasa")
		return
	var chance := Game.CHANCE_EVENTO_DIA if fase == "dia" else Game.CHANCE_EVENTO_NOITE
	if rng.randf() >= chance:
		return
	var opcoes: Array = []
	for id in Game.EVENTOS:
		if Game.EVENTOS[id]["fase"] == fase and id != _ultimo_evento and not Game.EVENTOS[id].get("raro", false) and (id != "caravana" or caravana.liberada()):
			opcoes.append(id)
	if opcoes.is_empty():
		return
	definir_evento(opcoes[rng.randi() % opcoes.size()])


func definir_evento(id: String) -> void:
	evento = id
	if id != "":
		_ultimo_evento = id
	_update_caravan()


func texto_evento() -> String:
	if evento == "" or not Game.EVENTOS.has(evento):
		return ""
	var ev: Dictionary = Game.EVENTOS[evento]
	return "Evento: %s. %s" % [ev["nome"], ev["desc"]]


func _wave_kind() -> String:
	var total := 0
	for row in WAVE_MIX:
		if day >= int(row[1]):
			total += int(row[2])
	var pick := rng.randi_range(1, total)
	for row in WAVE_MIX:
		if day >= int(row[1]):
			pick -= int(row[2])
			if pick <= 0:
				return row[0]
	return "enfumado"


## Morador de uma terra (guarda de acampamento, bando, fera, ruína, Fenda): a força, o prêmio e a chance de ser veterano
## vêm do lugar e do dia (perigo.gd).
func novo_guarda(kind: String, pos: Vector3):
	var bioma: String = Perigo.bioma_em(self, pos)
	var vet := ""
	if Perigo.pode_veterano(EnemyScript.KINDS[kind]) and randf() < Perigo.chance_veterano(Perigo.grau(bioma), day):
		vet = String(Perigo.ELEMENTO.get(bioma, ""))
	var e = _make_enemy(kind, pos, vet)
	e.is_guard = true
	e.home = pos
	Perigo.fortalecer(self, e, bioma)
	return e


func _make_enemy(kind: String, pos: Vector3, veterano: String = ""):
	var e = OrdemScript.script_de(kind).new()
	e.main = self
	e.kind = kind
	e.veterano = veterano
	add_child(e)
	if masmorra == null or not masmorra.dentro(pos):
		pos.y = maxf(pos.y, altura(pos) + 0.3)
	e.global_position = pos
	e.died.connect(_on_enemy_died)
	if is_night and evento == "lua_cinza":
		e.max_health *= 1.3
		e.health = e.max_health
	elif is_night and evento == "mare":
		e.ember_drop += 1
	if tem_bencao("brasa_farta"):
		e.ember_drop += 1
	if not e.is_colossus:
		e.ember_drop += tempo.brasa_extra()
	if desafio.tem("enfumados_duros") and not e.is_colossus:
		e.max_health *= 1.4
		e.health = e.max_health
	_aplicar_dificuldade(e)
	if not e.is_colossus and kind in ["enfumado", "rastejante", "cuspidor", "pavio", "vulto", "asa", "sabotador", "abafador", "portador_cinza"]:
		# só parte da brasa por Enfumado comum, sorteando a fração (com 0,4: 2 → 0 ou 1; 3 → 1 ou 2)
		e.xp_brasa = e.ember_drop
		var meio := float(e.ember_drop) * BRASA_COMUNS
		e.ember_drop = int(meio) + (1 if rng.randf() < meio - floor(meio) else 0)
	if e.bicho != "":
		e.ember_drop = 0  # animais deixam carne e couro, não brasa
	if kind == "irma_calada":
		ordem.chegou(e, true)
	return e


## Caminho de um colosso: do Poço de Névoa do ninho, pelas trilhas, até o portão e o Sino-Brasa.
func rota_do_ninho(i: int) -> Array:
	var ninho: Dictionary = regioes[AREAS.size() + i]
	var area: Dictionary = regioes[ninho["de"]]
	var cn: Vector3 = ninho["centro"]
	var ca: Vector3 = area["centro"]
	var ida := (ca - cn).normalized()
	var dir_a: Vector3 = area["dir"]
	return [
		cn,
		cn + ida * (NINHO_RAIO - 3.0),
		ca - ida * (OUTER_RADIUS - 3.0),
		ca,
		ca - dir_a * (OUTER_RADIUS - 3.0),
		dir_a * (PLATEAU_RADIUS - 3.0),
		dir_a * (MURO_RAIO - 4.0),
	]


## Direção de um ponto a outro, em palavras (norte é -Z).
static func rumo(de: Vector3, para: Vector3) -> String:
	var d := para - de
	var ang := atan2(d.z, d.x)
	var nomes := ["leste", "sudeste", "sul", "sudoeste", "oeste", "noroeste", "norte", "nordeste"]
	return nomes[posmod(int(round(ang / (PI / 4.0))), 8)]


## Ponto sorteado no pé de uma rampa ou da passarela (a vila fica no alto do penhasco), fora dos lagos.
func _no_pe_da_rampa(rampa: Dictionary) -> Vector3:
	var dir: Vector3 = rampa["dir"]
	var pos := Vector3.ZERO
	for i in 12:
		pos = rampa["pe"] + dir * rng.randf_range(0.0, 14.0) + Vector3(-dir.z, 0, dir.x) * rng.randf_range(-9.0, 9.0)
		if not em_lago(pos, 1.5):
			break
	pos.y = altura(pos) + 0.3
	return pos


## O pé de rampa mais perto de `de` (para o monstro que ficou preso no meio do mapa).
func pe_de_rampa(de: Vector3) -> Vector3:
	var melhor: Dictionary = relevo.rampas[0]
	for r in relevo.rampas:
		if Util.flat_dist(de, r["pe"]) < Util.flat_dist(de, melhor["pe"]):
			melhor = r
	return _no_pe_da_rampa(melhor)


## Por qual rampa sobe cada Enfumado da leva `n_leva` desta noite. Sai da semente, então dá para saber antes (Badalinho).
func rampas_da_leva(n_leva: int, quantos: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = hash([int(semente), day, n_leva, "rampas"])
	var fila: Array = []
	for i in quantos:
		fila.append(r.randi() % relevo.rampas.size())
	return fila


## As ondas sobem de fendas de névoa no chão, num anel em volta da vila (fora dos lagos). `rampa`: a da fila da leva
## (-1 = qualquer uma).
func _spawn_enemy(as_colossus: bool, rampa: int = -1) -> void:
	if as_colossus:
		_spawn_boss(chefe_da_noite(day) if chefe_da_noite(day) != "" else "carapacu")
		return
	var sorteada: int = rng.randi() % relevo.rampas.size()  # sorteia sempre: a mesma semente dá a mesma partida
	var pos := _no_pe_da_rampa(relevo.rampas[rampa if rampa >= 0 else sorteada])
	var tipo := _wave_kind()
	if tipo == "enfumado" and _pavios_na_fila > 0:
		tipo = "pavio"
		_pavios_na_fila -= 1
	var e = _make_enemy(ordem.quem_vem(tipo), pos)
	rng.randf()  # era o sorteio da fumaça: continua aqui para a mesma semente dar a mesma partida (Desafio da Semana)
	e.Inimigos.surge(e)


## `variante`: elemento da variante ("" = o colosso de sempre); "?" = a que o tempo de hoje traz.
func _spawn_boss(kind: String, ninho: int = -1, variante: String = "?") -> void:
	if ninho < 0 and NINHO_DO_CHEFE.has(kind):
		ninho = NINHO_DO_CHEFE[kind]
	ninho_atual = ninho if ninho >= 0 else rng.randi() % NINHOS.size()
	var e = BossScript.new()
	e.main = self
	e.kind = kind
	e.variante = Elementos.variante(kind, tempo) if variante == "?" else variante
	e.prova = mascotes.prova == kind
	e.rota = rota_do_ninho(ninho_atual)
	add_child(e)
	e.global_position = e.rota[0] + Vector3(0, altura(e.rota[0]) + 0.3, 0)
	e.died.connect(_on_enemy_died)
	_aplicar_dificuldade(e)
	if e.prova:
		e.max_health *= mascotes.PROVA_VIDA
		e.health = e.max_health
		e.damage *= mascotes.PROVA_DANO
	elif exploracao != null and exploracao.chefe_vencido(kind):
		# já perdeu uma vez na Arena: sobe mais fraco
		e.max_health *= exploracao.ENFRAQUECIDO
		e.health = e.max_health
	# mais vida para cada jogador a mais no coop: o Silêncio com a regra dele, os outros com
	# COLOSSO_COOP (ensaio de balanceamento: no coop de 6 eles caíam em 1 minuto)
	if kind == "silencio":
		var por_jog: float = SILENCIO_COOP_SEM_FIM if dificuldade == "noite_sem_fim" else e.SILENCIO_COOP
		e.max_health *= 1.0 + por_jog * float(jogadores_na_partida() - 1)
		if jogadores_na_partida() == 1:
			e.max_health *= SILENCIO_SOLO
	else:
		var ate3: float = COLOSSO_COOP_SEM_FIM if dificuldade == "noite_sem_fim" else COLOSSO_COOP
		e.max_health *= fator_coop(ate3, COLOSSO_COOP_GRANDE)
	e.health = e.max_health
	colossus = e
	e.Inimigos.colosso_chega(self, e.global_position, e.VfxColossos.paleta(e.kind_fx()))
	if kind == "silencio":
		_silence(true)


## Aviso da Noite Final, quando o Silêncio sobe da névoa (anfitrião e convidados).
func texto_chegada_silencio() -> String:
	var onde: String = NINHOS[ninho_atual]["nome"] if ninho_atual >= 0 else "um ninho"
	var sino := "Segure o badalo do sino reforjado ({interact} no Sino-Brasa): a cada silêncio, o véu dele se rompe um pouco." if Game.fragments >= 4 and ordem.calar() \
		else "Toque o sino reforjado ({interact} no Sino-Brasa) para romper o véu dele." if Game.fragments >= 4 else "Sem os 4 fragmentos o sino não está reforjado: defendam-se como puderem."
	return "Noite %d · A Noite Final\nO Silêncio subiu da névoa em %s, a %s. A noite só acaba quando ele cair.\n%s" % [day, onde, rumo(Vector3.ZERO, colossus.global_position), sino]


## O Silêncio apaga as luzes e abafa o som enquanto vive.
## Qual música deve tocar agora: vila no lobby e até o sino tocar, o tema do colosso vivo,
## noite ou dia. Fim de temporada fica em silêncio.
func faixa_desejada() -> String:
	if cenas.em_historia() or queda.ativa:
		return ""  # a cinemática tem trilha própria, e o Sino quebra em silêncio
	if not hud.visible or preparo:
		return "vila"
	if state != "playing":
		return ""
	var c = colosso_da_vez()
	if c != null:
		if c.kind == "irma_calada":
			return ""  # ela luta sem som nenhum: nem a música
		# a Sentinela não tem tema próprio: usa o do Arauto, o outro colosso de sino
		return "colosso_arauto" if c.kind == "sentinela" else "colosso_" + String(c.kind)
	return "noite" if is_night or vila_sob_ataque() else "dia"


func _silence(on: bool) -> void:
	Musica.abafar(on)
	var bus := AudioServer.get_bus_index("Master")
	if on:
		saved_lights.clear()
		for l in find_children("*", "OmniLight3D", true, false):
			saved_lights.append([l, l.light_energy])
			l.light_energy *= 0.25
		AudioServer.set_bus_volume_db(bus, AudioServer.get_bus_volume_db(bus) - 12.0)
	else:
		for pair in saved_lights:
			if is_instance_valid(pair[0]):
				pair[0].light_energy = pair[1]
		saved_lights.clear()
		Game.apply_settings()


func _on_enemy_died(e) -> void:
	if e.health <= 0.0 and not Rede.cliente():
		bestiario.inimigo_caiu(String(e.kind))
		missoes.inimigo_caiu(e)
	if e != colossus or state != "playing" or e.health > 0.0:
		return
	Fx.play("sino", 2.0, 0.0)
	Fx.shake(0.8)
	hud.set_boss("")
	mascotes.colosso_caiu(String(e.kind), rng, e.prova)
	if e.kind == "silencio":
		_silence(false)
		state = "won"
		var nv0 := Save.nivel_renome()
		guiada.terminar()
		progressao.fim_de_temporada(true, day, colossos_caidos() + 1)
		Save.end_season(true, day, not desafio.ativo)
		ordem.fim_visto()
		var texto_fim := "%s\nFim da temporada! %s Aperte %s para jogar de novo.%s%s" % [ordem.frase_do_fim(), _texto_xp_fim(), Game.tecla("restart"), _texto_novo_titulo(nv0), _fim_desafio(true)]
		diario.fechar(true, day, colossos_caidos() + 1)
		cenas.tocar(ordem.cena_final(), func():
			# com as cenas desligadas isto roda dentro do golpe do convidado: o texto é da tela do anfitrião
			var desvio: Callable = hud.desvio
			hud.desvio = Callable()
			hud.show_message(texto_fim, 0.0)
			hud.desvio = desvio
			_oferecer_sem_fim.call_deferred())
		return
	vila_viva.colosso_caiu()
	var material := _material_do_chefe(String(e.kind))
	if sem_fim:
		sem_fim_chefes += 1
		progressao.dar_xp_todos(ProgressaoScript.XP["colosso"], "colossos")
		Game.add("brasa", 10 + 2 * noites_sem_fim())
		aviso_para_todos("%s caiu! Noite %d do Modo Sem Fim.\n+%d brasa.%s A névoa manda o próximo em %d noites." % [e.boss_name(), day, 10 + 2 * noites_sem_fim(), material, SEM_FIM_CADA], true, 7.0)
		votacao.abrir.call_deferred()
		return
	if guiada != null:
		guiada.marcar("colosso")
	var com_fragmento := not String(e.kind) in SEM_FRAGMENTO
	if com_fragmento:
		Game.fragments += 1
	progressao.dar_xp_todos(ProgressaoScript.XP["colosso"], "colossos")
	var reward: Array = BOSS_REWARDS[e.kind]
	if reward[0] != "":
		Game.unlocks[reward[0]] = true
	if Game.fragments >= 4:
		bell.reforge()
	bell._refresh_label()
	var drop := ""
	var arma_id := arma_do_chefe(e.kind)
	if arma_id != "":
		Game.unlocks["arma:" + arma_id] = true
		drop = "\n" + entregar_do_chefe(arma_id, e.global_position)
	var titulo_queda := ("%s caiu! Fragmento do Sino %d/4." % [e.boss_name(), Game.fragments]) if com_fragmento else ("%s caiu! Ele não guardava fragmento, mas deixou a pedra dele." % e.boss_name())
	aviso_para_todos("%s\n%s%s%s" % [titulo_queda, reward[1], drop, ("\n" + material.strip_edges()) if material != "" else ""], true, 7.0)
	votacao.abrir.call_deferred()


## O Silêncio se desfaz: estouro de sombra e anéis de luz voltando sobre a vila.
## (anfitrião e solo; o convidado vê a cena final pela mudança de estado.)
## O colosso de um elemento deixa o material do traje e do petisco da montaria que gosta dele: MATERIAL_POR_JOGADOR
## para cada um na partida. Devolve o aviso.
func _material_do_chefe(kind: String) -> String:
	if not MATERIAL_DO_CHEFE.has(kind):
		return ""
	var mat: String = MATERIAL_DO_CHEFE[kind]
	var qtd := MATERIAL_POR_JOGADOR * maxi(1, get_tree().get_nodes_in_group("players").size())
	Game.add(mat, qtd)
	var traje := "Traje de Geada" if mat == "escama" else "Traje de Brasa"
	var montaria := "Corcel-Raiz" if mat == "escama" else "Draco-das-Chapadas"
	return " Deixou %s ×%d: serve para o Ivo forjar o %s e para domar o %s." % [Game.NOMES_ESTOQUE[mat], qtd, traje, montaria]


# ---- Modo Sem Fim

## Salvamento de quando os colossos deixavam só o material do traje: completa o que os já vencidos teriam deixado para
## domar as montarias, senão elas ficariam fora do alcance nessa temporada.
func _material_que_faltou() -> void:
	for kind in MATERIAL_DO_CHEFE:
		if Game.unlocks.has(BOSS_REWARDS[kind][0]):
			Game.add(MATERIAL_DO_CHEFE[kind], MATERIAL_POR_JOGADOR - 2)


## Colosso desta noite ("" se nenhum). No Sem Fim, um a cada SEM_FIM_CADA noites, em rodízio.
func chefe_da_noite(d: int) -> String:
	if d <= FINAL_NIGHT:
		return String(BOSS_NIGHTS.get(d, ""))
	if not sem_fim or (d - FINAL_NIGHT) % SEM_FIM_CADA != 0:
		return ""
	return SEM_FIM_CHEFES[((d - FINAL_NIGHT) / SEM_FIM_CADA - 1) % SEM_FIM_CHEFES.size()]


func noites_sem_fim() -> int:
	return maxi(0, day - FINAL_NIGHT) if sem_fim else 0


func escala_sem_fim() -> float:
	return 1.0 + SEM_FIM_VIDA * noites_sem_fim()


func texto_dia() -> String:
	return "Dia %d  ·  Modo Sem Fim" % day if sem_fim else "Dia %d de %d" % [day, FINAL_NIGHT]


func _oferecer_sem_fim() -> void:
	if Rede.cliente() or state != "won":
		return
	var rec := int(Save.account.get("recorde_sem_fim", 0))
	var texto := "A temporada acabou, mas a névoa não. No Modo Sem Fim as noites continuam, cada uma mais difícil, com um colosso a cada %d noites." % SEM_FIM_CADA
	if rec > 0:
		texto += "\nSeu recorde: noite %d." % rec
	menu.open("Vitória!", texto, [
		_opt("Seguir no Modo Sem Fim", true, continuar_sem_fim, Color(1.0, 0.7, 0.35)),
		_opt("Nova temporada", true, _restart),
	], true)
	menu.abriu_sozinha()


func continuar_sem_fim() -> void:
	if state != "won":
		return
	sem_fim = true
	sem_fim_chefes = 0
	state = "playing"
	colossus = null
	hud.set_boss("")
	_start_day()


func dif() -> Dictionary:
	return Game.DIFICULDADES.get(dificuldade, Game.DIFICULDADES[Game.DIFICULDADE_PADRAO])


func dificuldade_liberada(id: String) -> bool:
	return Save.renome() >= int(Game.DIFICULDADES[id]["libera"]) or bool(Game.settings.get("tudo_liberado", false))


func _aplicar_dificuldade(e) -> void:
	var d := dif()
	e.max_health *= float(d["vida"]) * escala_sem_fim()
	e.health = e.max_health
	e.damage *= float(d["dano"]) * (1.0 + SEM_FIM_DANO * noites_sem_fim())
	if not e.is_colossus:
		e.ember_drop += int(d["brasa"])
		var noite := forca_da_noite()
		e.max_health *= noite
		e.health = e.max_health
		e.damage *= noite


## Quanto os Enfumados desta noite são mais fortes que os da primeira (o Sem Fim tem a sua própria escala).
func forca_da_noite() -> float:
	var d := clampi(day, 1, FINAL_NIGHT)
	return 1.0 + FORCA_POR_NOITE * float(mini(d, 10) - 1) + FORCA_DEPOIS_10 * float(maxi(0, d - 10))


func tem_bencao(id: String) -> bool:
	return bencaos.has(id) or (pira != null and pira.tem(id))


## Resultado da votação (ou do Santuário): guarda a bênção, aplica e avisa todos. `faltam`: convidados que ficaram com o
## menu da votação aberto sem votar.
func receber_bencao(id: String, faltam: Array = []) -> void:
	if bencaos.has(id) or not Game.BENCAOS.has(id):
		return
	bencaos.append(id)
	_aplicar_bencaos()
	var b: Dictionary = Game.BENCAOS[id]
	var texto := "Bênção do Sino: %s\n%s" % [b["nome"], b["desc"]]
	Fx.play("sino", 0.0, 0.0)
	bell.mostrar_bencao()
	var d: Callable = hud.desvio
	hud.desvio = Callable()
	hud.show_message(texto, 5.0)
	hud.desvio = d
	if Rede.host():
		Rede.a_todos(&"aviso", [texto, true, 5.0])
		# fecha o menu de votação de quem ainda não votou
		for peer in faltam:
			if remotos.has(peer):
				_como(peer, func(): menu.open(votacao.TITULO, texto, [_opt("Ok", true, Callable())], true))


## Efeitos que mudam números guardados (vida, vigias); o resto é conferido na hora com tem_bencao().
func _aplicar_bencaos() -> void:
	for p in get_tree().get_nodes_in_group("players"):
		p.apply_loadout()
	for v in get_tree().get_nodes_in_group("vigias"):
		v.set_nivel(int(v.nivel))


## A arma lendária que cada colosso deixa cair ("" se nenhuma).
func arma_do_chefe(kind: String) -> String:
	for id in Game.WEAPONS:
		if Game.WEAPONS[id].get("chefe", "") == kind:
			return id
	return ""


## Até onde (m) do chefe que caiu alguém entra no sorteio da arma dele.
const PERTO_DO_CHEFE := 45.0


## Anfitrião ou solo: a arma do chefe vai na hora para um dos jogadores perto dele, por sorteio. Devolve a linha do
## aviso que conta a todos quem ficou com ela. Antes da forja nível 3 ela é uma relíquia, que só o Ivo forja.
func entregar_do_chefe(id: String, onde: Vector3) -> String:
	var nome: String = Game.WEAPONS[id]["nome"]
	var quem = _sortear_dono(id, onde)
	if quem == null:
		return "Deixou %s: está guardada com o Ivo." % nome
	var dono := _nome_do_jogador(quem)
	if int(oficinas["ivo"]) < 3:
		_avisar_dono(quem, "A relíquia ficou com você: %s." % nome)
		return "%s ficou com a relíquia: %s. O Ivo forja a lendária na forja nível 3." % [dono, nome]
	if not quem.cabe_arma(id):
		_avisar_dono(quem, "Você ganhou %s. Sua secundária é tão boa quanto ela: o Ivo guarda para você." % nome)
		return "%s ficou com a arma lendária: %s. Está guardada com o Ivo." % [dono, nome]
	_avisar_dono(quem, "Você ganhou %s! Ela é a sua secundária: {trocar_arma} troca de arma." % nome)
	# no fim do quadro: o golpe que derrubou o chefe ainda está usando a arma da mão
	_receber_do_chefe.call_deferred(quem, id)
	return "%s ficou com a arma lendária: %s!" % [dono, nome]


func _receber_do_chefe(quem, id: String) -> void:
	if not is_instance_valid(quem) or not quem.is_inside_tree():
		return
	quem.receber_arma(id)
	Fx.play("forja")
	Festa.lendaria(self, quem.global_position, Equipamento.COR_RARIDADE["lendario"])


## Um jogador de pé perto do chefe; sem ninguém perto, qualquer um. Quem já tem a arma só entra se todos tiverem.
func _sortear_dono(id: String, onde: Vector3):
	var todos: Array = get_tree().get_nodes_in_group("players")
	var lista: Array = todos
	for filtro in [func(p): return not p.dead, func(p): return p.global_position.distance_to(onde) <= PERTO_DO_CHEFE,
			func(p): return p.weapon_id != id and p.arma_b != id]:
		var sobra: Array = lista.filter(filtro)
		if not sobra.is_empty():
			lista = sobra
	return lista[rng.randi() % lista.size()] if not lista.is_empty() else null


## "Você" sozinho; no coop, o nome que os outros veem.
func _nome_do_jogador(p) -> String:
	if Rede.solo():
		return "Você"
	return p.nome_lobby if p.nome_lobby != "" else lobby.NOME_PADRAO


## Só para quem ganhou (sozinho o aviso de todos já basta).
func _avisar_dono(p, texto: String) -> void:
	if Rede.solo():
		return
	if p == player:
		var d: Callable = hud.desvio
		hud.desvio = Callable()
		hud.toast(texto)
		hud.desvio = d
	elif Rede.host():
		Rede.aviso.rpc_id(p.peer_id, texto, false, 0.0)


## Uma arma girando no chão, num facho de luz, até alguém pegar.
func _soltar_arma(id: String, onde: Vector3) -> Node3D:
	# puxa para dentro da terra se o colosso caiu na beira ou num lago
	var pl = plateau_at(onde)
	if pl == null:
		onde = onde.normalized() * (MURO_RAIO - 4.0)
	onde.y = 0.0
	var d = ArmaCaidaScript.new()
	d.arma = id
	add_child(d)
	d.global_position = onde
	return d


func _pegar_arma(who, d) -> void:
	var id: String = d.arma
	Game.unlocks["arma:" + id] = true
	var w: Dictionary = Game.WEAPONS[id]
	var precisa := 3 if w.has("chefe") else int(w.get("oficina", 1))
	if precisa > int(oficinas["ivo"]):
		# relíquia: o Ivo só consegue forjar a lendária na forja de brasa viva (e a rara, na forja de pedra)
		Fx.play("forja")
		var aviso := "Relíquia guardada: %s. O Ivo forja quando a forja dele chegar ao nível 3 (depois do 3º fragmento do Sino)." % w["nome"]
		if not w.has("chefe"):
			aviso = "Arma guardada: %s. O Ivo entrega quando a forja dele chegar ao nível %d." % [w["nome"], precisa]
		if who == player:
			hud.toast(aviso)
		elif Rede.host():
			Rede.aviso.rpc_id(who.peer_id, aviso, false, 0.0)
		d.queue_free()
		return
	who.equipar(id)
	Fx.play("forja")
	Festa.lendaria(self, d.global_position, Equipamento.COR_RARIDADE.get(String(w.get("raridade", "lendario")), Equipamento.COR_RARIDADE["lendario"]))
	hud.toast("Você pegou: %s, que ficou na secundária ({trocar_arma} troca). %s" % [Game.WEAPONS[id]["nome"], Game.WEAPONS[id]["habilidade"]])
	d.queue_free()


## Colossos da temporada que já caíram, sem O Silêncio. O Eco-de-Pedra não deixa fragmento, mas deixa a pedra dele.
func colossos_caidos() -> int:
	return Game.fragments + (1 if Game.unlocks.has("pedra_eco") else 0)


func _on_bell_destroyed() -> void:
	if state != "playing":
		return
	state = "lost"
	var quebra: bool = queda.vale()
	if quebra:
		queda.comecar.call_deferred()  # depois das contas abaixo: o resumo se monta com elas prontas
	else:
		Fx.play("estrondo")
		Fx.shake(1.0)
	if sem_fim:
		guiada.terminar()
		progressao.fim_de_temporada(false, maxi(0, day - 21), sem_fim_chefes)
		var recorde: bool = Save.fim_sem_fim(day - 1, not desafio.ativo)
		diario.fechar(false, day, colossos_caidos() + 1 + sem_fim_chefes)
		if quebra:
			linha_do_fim = "Novo recorde no Modo Sem Fim!" if recorde else "Recorde do Modo Sem Fim: noite %d." % int(Save.account.get("recorde_sem_fim", 0))
			return
		hud.show_message("O Sino-Brasa se apagou na noite %d do Modo Sem Fim.\n%s\n%s\nAperte %s para uma nova temporada." % [day, _texto_xp_fim(), "Novo recorde!" if recorde else "Recorde: noite %d." % int(Save.account.get("recorde_sem_fim", 0)), Game.tecla("restart")], 0.0)
		return
	var nv0 := Save.nivel_renome()
	guiada.terminar()
	progressao.fim_de_temporada(false, day - 1, colossos_caidos())
	Save.end_season(false, day - 1, not desafio.ativo)
	var desafio_txt := _fim_desafio(false)
	linha_do_fim = desafio_txt.strip_edges()
	if not quebra:
		hud.show_message("O Sino-Brasa se apagou na noite %d...\n%s Aperte %s para uma nova temporada.%s%s" % [day, _texto_xp_fim(), Game.tecla("restart"), _texto_novo_titulo(nv0), desafio_txt], 0.0)
	diario.fechar(false, day, colossos_caidos())


## Fim de temporada no Desafio da Semana: guarda no placar local e devolve a linha para o aviso.
func _fim_desafio(venceu: bool) -> String:
	if not desafio.ativo:
		return ""
	var noites := day if venceu else day - 1
	var colossos: int = colossos_caidos() + (1 if venceu else 0)
	var r: Array = desafio.registrar(venceu, noites, colossos, bell.health / maxf(bell.max_health, 1.0), 1 + remotos.size())
	return "\nDesafio da Semana: %d pontos (%dº no seu placar)." % [r[0], r[1]]


## Nível e XP do personagem no fim da temporada (o XP desta tela; cada convidado vê o dele).
func _texto_xp_fim() -> String:
	var of: String = player.oficio
	var b := ProgressaoScript.barra(ProgressaoScript.xp_de(of))
	return "%s está no nível %d%s." % [Game.OFICIOS[of]["nome"], ProgressaoScript.nivel(of), (" (%d/%d XP)" % [b.x, b.y]) if b.y > 0 else ""]


func _texto_novo_titulo(nivel_antes: int) -> String:
	if Save.nivel_renome() <= nivel_antes:
		return ""
	var r: Dictionary = Save.RENOME[Save.nivel_renome() - 1]
	if r["enfeite"] == "":
		return "\nNovo título de renome: %s!" % r["titulo"]
	return "\nNovo título de renome: %s! Na vila: %s." % [r["titulo"], r["enfeite"]]


## Ensaio de balanceamento (21/12): no coop cada jogador a mais colhe o mesmo tanto, então as obras da vila
## (construções, portões, torres, muralha, Sino, oficinas e vigias) custam +50% de madeira, pedra, sal e
## brasa por jogador a mais. Materiais raros (cinza-viva, enxofre...) não mudam.
const CUSTO_POR_JOGADOR := 0.5
const CUSTO_ESCALA := ["madeira", "pedra", "sal", "brasa"]


func jogadores_na_partida() -> int:
	return maxi(1, get_tree().get_nodes_in_group("players").size())


func custo_vila(c: Dictionary) -> Dictionary:
	var f := 1.0 + CUSTO_POR_JOGADOR * float(jogadores_na_partida() - 1)
	if f <= 1.0:
		return c
	var r := {}
	for k in c:
		r[k] = int(ceil(int(c[k]) * f)) if k in CUSTO_ESCALA else int(c[k])
	return r


## Custo de uma construção para este jogador (o Armadilheiro paga metade nas torres).
func build_cost(kind: String, who) -> Dictionary:
	var cost: Dictionary = custo_vila(Game.COSTS[kind]).duplicate()
	if kind == "torre" and who != null and who.oficio == "armadilheiro":
		for k in cost:
			cost[k] = int(ceil(int(cost[k]) / 2.0))
	# Mestre de Obra (árvore, galho Vila): muros, torres e armadilhas mais baratos
	if who != null and kind in ["muro", "torre", "armadilha"]:
		var desc: float = who.talento("obra")
		if desc > 0.0:
			for k in cost:
				cost[k] = maxi(1, int(round(int(cost[k]) * (1.0 - desc))))
	return cost


## Chamado pelo jogador para erguer um muro, uma torre ou uma armadilha na frente dele. A Serraria e a
## Pedreira ignoram `pos` e `facing`: só existem no terreno delas (planta_vila.gd). `no_lugar_de`: torres que saem
## quando esta sobe e passam a ela o nível e a munição (Torre de Bolso).
func try_build(kind: String, pos: Vector3, facing: Vector3, who = null, is_free: bool = false, no_lugar_de: Array = []) -> bool:
	if state != "playing":
		return false
	var produtora: bool = Game.PRODUTORAS.has(kind)
	if produtora:
		pos = PlantaVila.PRODUTORAS[kind]
	# Fenda e Arenas ficam embaixo do mapa: as peças da classe vão no chão da caverna, obra paga não
	var embaixo: bool = not produtora and masmorra.dentro(pos)
	if embaixo and not is_free:
		hud.toast("Aqui embaixo não dá para construir.")
		return false
	if embaixo:
		pos.y = who.global_position.y if who != null else pos.y
	else:
		pos.y = altura(pos)
	if kind == "muro" and desafio.tem("sem_muros"):
		hud.toast("Desafio da Semana: Sem Muros. Use torres e armadilhas.")
		return false
	var motivo := motivo_produtora(kind)
	if motivo != "":
		hud.toast(motivo)
		return false
	if not embaixo and (plateau_at(pos) == null or Util.flat_dist(pos, Vector3.ZERO) > MAPA_RAIO - 2.0 or em_lago(pos, 1.0)):
		hud.toast("Precisa de chão firme, longe da beira e da água.")
		return false
	if Util.flat_dist(pos, bell.global_position) < bell.PATAMAR_RAIO + 2.2:
		hud.toast("Muito perto do Sino-Brasa.")
		return false
	for group in ["structures", "traps", "stations", "muralha"]:
		for n in get_tree().get_nodes_in_group(group):
			if n.is_in_group("bases_torre") or n == lotes.get(kind) or n in no_lugar_de or absf(n.global_position.y - pos.y) > 40.0:
				continue
			var no_terreno: bool = produtora or n.is_in_group("lotes") or Game.PRODUTORAS.has(String(n.get("kind") if n.get("kind") != null else ""))
			var folga := 1.3 + (1.0 if group == "stations" and not no_terreno else 0.0) + (1.6 if no_terreno else 0.0)
			if Util.flat_dist(pos, n.global_position) < folga:
				hud.toast("Já tem algo aqui.")
				return false
	var cost: Dictionary = {} if is_free else build_cost(kind, who)
	if not Game.pay_cost(cost):
		hud.toast("Falta material: %s." % Game.cost_str(cost))
		return false
	var s = StructureScript.new()
	s.kind = kind
	s.main = self
	if who != null and who.has_method("talento"):
		s.set_dono(who, is_free and kind == "torre")
	for velha in no_lugar_de:
		s.nivel_torre = maxi(s.nivel_torre, velha.nivel_torre)
	add_child(s)
	s.global_position = pos
	s.rotation.y = PlantaVila.giro_produtora(kind) if produtora else Util.yaw_for(facing)
	Fx.play("construir")
	if not is_free:
		diario.anotar(who, "obras", 1)
		if kind == "torre":
			hud.toast("Torre-brasa de pé. Ela atira sozinha em quem chegar perto.")
	for velha in no_lugar_de:
		if s.municao == 0:
			s.definir_municao(velha.mun_tipo, velha.municao)
		elif velha.municao > 0:
			Game.add(municao.item(velha.mun_tipo), velha.municao)
		velha.sair()
	return true


## Torre de Bolso (segunda habilidade do Armadilheiro): cada um tem uma só. Erguer outra desmonta a que ele tinha.
func erguer_torre_de_bolso(p) -> bool:
	var antes := torres_de_bolso(p)
	if not try_build("torre", p.global_position + p.facing * 2.6, p.facing, p, true, antes):
		return false
	if not antes.is_empty():
		hud.toast("Só cabe uma Torre de Bolso por vez: a anterior foi desmontada.")
	return true


## As Torres de Bolso deste jogador que estão de pé. Depois de "Continuar", ou de o convidado voltar com outro número na
## rede, quem diz de quem ela é passa a ser a conta; a de um salvamento antigo, sem conta, é de quem erguer a próxima.
func torres_de_bolso(p) -> Array:
	var conta := conta_de(p)
	return get_tree().get_nodes_in_group("structures").filter(func(s) -> bool:
		if not s.de_bolso:
			return false
		return s.dono == p if is_instance_valid(s.dono) else s.conta_dono in ["", conta])


## Número da conta de quem joga: o deste computador ou o que o convidado mandou.
func conta_de(p) -> String:
	return String(Save.account.get("id_conta", "")) if p == player else String(p.get_meta("id_conta", ""))


## Coração da Vila (árvore, galho Vila): vale enquanto alguém com ele estiver de pé. Não soma entre jogadores.
func coracao_da_vila() -> float:
	var m := 0.0
	for p in get_tree().get_nodes_in_group("players"):
		if not p.dead:
			m = maxf(m, p.talento("coracao"))
	return m


## Quanto do dano passa para torres, muros e portões (Coração da Vila e Dobre Protetor do Sineiro).
func protecao_da_obra(n: Node) -> float:
	return (1.0 - coracao_da_vila()) * (0.7 if int(n.get_meta("dobre_ate", 0)) > Time.get_ticks_msec() else 1.0)


## A Serraria ou a Pedreira que está funcionando (null = ainda não foi ativada, ou foi destruída).
func produtora_ativa(kind: String) -> Node3D:
	for s in get_tree().get_nodes_in_group("structures"):
		if s.kind == kind:
			return s
	return null


## Tecla F no terreno: paga os materiais e põe a produtora para funcionar.
func ativar_produtora(who, kind: String) -> void:
	if try_build(kind, Vector3.ZERO, Vector3.ZERO, who):
		_refresh_bases()
		var nome: String = Game.PRODUTORAS[kind]["nome"]
		hud.toast("%s ativada!" % nome if produtora_tem_morador(produtora_ativa(kind)) else "%s ativada! Falta um morador resgatado para trabalhar nela." % nome)


func texto_lote(kind: String) -> String:
	var nome: String = Game.PRODUTORAS[kind]["nome"]
	if bell.level < int(Game.PRODUTORAS[kind]["sino"]):
		return "%s parada  ·  abre com o Sino-Brasa no nível %d" % [nome, int(Game.PRODUTORAS[kind]["sino"])]
	return "F: ativar a %s (%s)" % [nome, Game.cost_str(build_cost(kind, player))]


## Por que não dá para ativar esta produtora ("" = dá, ou não é produtora).
func motivo_produtora(kind: String) -> String:
	if not Game.PRODUTORAS.has(kind):
		return ""
	var pd: Dictionary = Game.PRODUTORAS[kind]
	if bell.level < int(pd["sino"]):
		return "A %s só pode ser ativada quando o Sino-Brasa chegar ao nível %d." % [pd["nome"], int(pd["sino"])]
	if produtora_ativa(kind) != null:
		return "A %s já está funcionando." % pd["nome"]
	return ""


# ---------------------------------------------------------------- forja, altar e sino

func _nearest_station(who) -> Node3D:
	var best: Node3D = null
	var best_d := INTERACT_RANGE
	var stations: Array = [forge, altar, bell, ilda, voz, ivo, nena, pipa, quadro, bau_vila] + chests
	if tobias.visible:
		stations.append(tobias)
	for b in get_tree().get_nodes_in_group("bases_torre"):
		if b.visible:
			stations.append(b)
	for k in lotes:
		if lotes[k].visible:
			stations.append(lotes[k])
	for m in get_tree().get_nodes_in_group("muralha"):
		stations.append(m)
	for s in get_tree().get_nodes_in_group("structures"):
		if s.kind == "torre" and s.health > 0.0:
			stations.append(s)
	for v in get_tree().get_nodes_in_group("vigias"):
		stations.append(v)
	for d in get_tree().get_nodes_in_group("armas_caidas"):
		stations.append(d)
	stations.append_array(masmorra.estacoes())
	stations.append_array(ruinas.estacoes())
	stations.append_array(pira.estacoes())
	stations.append_array(travessia.estacoes())
	stations.append_array(exploracao.estacoes())
	stations.append_array(resgates.estacoes())
	if incendios != null:
		stations.append_array(incendios.estacoes())
	stations.append_array(encontros.estacoes())
	stations.append_array(ruina_andante.estacoes())
	stations.append(pesca.fogueira)
	stations.append(missoes.quadro)
	if who == player:
		stations.append_array(pesca.pontos)
	var meus: Array = []
	for b in get_tree().get_nodes_in_group("bichos"):
		if b.domando != 0:
			continue
		if b.selvagem():
			stations.append(b)
		elif b.dono == who.peer_id and not b.montado and b.visible:
			meus.append(b)
	for n in stations:
		# nada de outro andar (a Fenda e as Arenas ficam bem debaixo do mapa, abaixo de -100)
		if (who.global_position.y < -100.0) != (n.global_position.y < -100.0):
			continue
		# quem tem um alcance de conversa próprio (o sino, cuja base é larga) usa ele no lugar do raio de golpe
		var raio: float = float(n.get("raio_interacao")) if n.get("raio_interacao") != null else float(n.hit_radius)
		var d: float = Util.flat_dist(who.global_position, n.global_position) - raio
		if d < best_d:
			best_d = d
			best = n
	if best == null and coleta_chao != null:
		# galhos e pedrinhas do chão só atendem quando não há NPC, estação ou baú ao alcance
		for n in coleta_chao.estacoes():
			if (who.global_position.y < -100.0) != (n.global_position.y < -100.0):
				continue
			var d: float = Util.flat_dist(who.global_position, n.global_position) - float(n.hit_radius)
			if d < best_d:
				best_d = d
				best = n
	if best == null:
		# os próprios bichos seguem o dono de perto: só atendem quando não há mais nada ao alcance
		for n in meus:
			var d: float = Util.flat_dist(who.global_position, n.global_position) - float(n.hit_radius)
			if d < best_d:
				best_d = d
				best = n
	return best


## Tecla F: abre o menu da estação mais próxima.
func interact(who) -> void:
	if state != "playing":
		return
	if who == player and (menu.is_open or menu.just_closed() or inventario.aberto or inventario.acabou_de_fechar()):
		return
	var st := _nearest_station(who)
	if st == forge and ivo != null and ivo.caido:
		st = ivo
	if st != null and st.get("caido") is bool and st.caido:
		hud.toast("%s está caído. Levanta em %d s." % [st.npc_name().split(",")[0], int(ceil(float(st.levantar_left)))])
		return
	if st != null and incendios.eh_estacao(st):
		incendios.interagir(who, st)
		return
	if st == bau_vila:
		abrir_bau_vila(who)
		return
	if st != null and abrigo.dentro(st):
		Fx.play_em("bate_porta", st.global_position + Vector3(0, 1.0, 0), -3.0, 0.05)
	if e_torre(st):
		municao.abrir(st)
		return
	if st != null and st.is_in_group("portoes") and st.caido():
		_open_muralha()  # é ali que se conserta
		return
	if st != null and st.is_in_group("portoes"):
		var aviso: String = st.alternar(who)
		hud.toast(aviso)
		return
	if st == forge:
		_open_forge(who, "arma")
	elif st != null and st.is_in_group("armas_caidas"):
		_pegar_arma(who, st)
	elif st != null and coleta_chao.eh_estacao(st):
		coleta_chao.interagir(who, st)
	elif st != null and st.is_in_group("bichos"):
		montarias.interagir(who, st)
	elif st != null and masmorra.eh_estacao(st):
		masmorra.interagir(who, st)
	elif st != null and ruinas.eh_estacao(st):
		ruinas.interagir(who, st)
	elif st != null and pira.eh_estacao(st):
		pira.interagir(who, st)
	elif st != null and travessia.eh_estacao(st):
		travessia.interagir(who, st)
	elif st != null and exploracao.eh_estacao(st):
		exploracao.interagir(who, st)
	elif st != null and encontros.eh_estacao(st):
		encontros.interagir(who, st)
	elif st == pesca.fogueira:
		pesca.abrir_cozinha(who)
	elif st == missoes.quadro:
		missoes.abrir(who)
	elif st != null and st.is_in_group("vigias"):
		_open_vigias(st)
	elif st != null and st.is_in_group("muralha"):
		_open_muralha()
	elif st != null and st.is_in_group("bases_torre"):
		_build_on_base(who, st)
	elif st != null and st.is_in_group("lotes"):
		ativar_produtora(who, st.kind.trim_prefix("lote_"))
	elif st == altar:
		_open_altar(who)
	elif st == bell:
		var msg := ""
		if is_instance_valid(colossus) and colossus.kind in ["arauto", "silencio"]:
			msg = colossus.bell_action()
		if msg != "":
			if ordem.calar():
				Fx.play("silencio_baque", 0.0, 0.0)  # segura o badalo: o sino engasga em vez de tocar
			else:
				Fx.play("sino", 0.0, 0.0)
			hud.toast(msg)
		else:
			_open_bell()
	elif resgates.eh_estacao(st):
		resgates.interagir(who, st)
	elif st != null and st == ruina_andante:
		ruina_andante.interagir(who)
	elif st != null and st.is_in_group("npcs"):
		_talk(st)
	elif st != null and st.is_in_group("chests"):
		var found: String = st.open_chest(who)
		if found != "":
			Fx.play("bau")
		hud.toast("Baú: %s." % found if found != "" else "O baú está vazio. Ele se enche de novo ao amanhecer.")


func _opt(label: String, enabled: bool, action: Callable, cor: Color = Color.WHITE, icone: String = "") -> Dictionary:
	return {"label": label, "enabled": enabled, "action": action, "cor": cor, "icone": icone}


## Melhoria ou serviço na vitrine dos NPCs: um cartão de linha inteira. `campos`: os outros da opção (ver conversa.gd).
func _cartao(label: String, enabled: bool, action: Callable, imagem: String, campos: Dictionary) -> Dictionary:
	var o := _opt(label, enabled, action, Tema.BRASA_CLARA)
	o["forma"] = "obra"
	o["imagem"] = imagem
	o.merge(campos, true)
	return o


## Os níveis de quem melhora por etapas, lado a lado, com a foto de cada um (`foto`_1, `foto`_2...): os que já passaram, o
## de agora, o próximo e os que ainda dependem dele. `proximo` traz o que só ele tem: label, action, custo e verbo.
## `ficha`: func(nível) -> Dictionary. `notas`: o que se lê embaixo do nome dos que faltam (sem elas, "nível N").
func _degraus(grupo: String, foto: String, nomes: Array, atual: int, proximo: Dictionary, ficha: Callable, notas: Array = []) -> Array:
	var l: Array = []
	for i in nomes.size():
		var n := i + 1
		var o := _opt("%s (nível %d)" % [nomes[i], n], false, Callable(), Tema.BRASA_CLARA)
		o.merge({"nome": nomes[i], "forma": "degrau", "imagem": "%s_%d" % [foto, n], "niveis": [n, nomes.size()], "grupo": grupo, "estado": notas[i] if not notas.is_empty() else "nível %d" % n, "ficha": ficha.call(n)})
		if n <= atual:
			o["selo"] = "feito"
			o["estado"] = "nível atual" if n == atual else "já passou"
		elif n == atual + 1:
			o.merge(proximo, true)
			o["enabled"] = Game.can_pay(proximo["custo"])
		else:
			o["ficha"]["aviso"] = "Antes vem o nível %d." % (n - 1)
		if n == mini(atual + 1, nomes.size()):
			o["foco"] = true
		l.append(o)
	return l


## Ícone de uma coisa do estoque ("" se não houver).
static func icone_de(custo: Dictionary) -> String:
	for k in custo:
		if Tema.icone(k) != null:
			return k
	return ""


## Lojas: Ivo Malho (ferreiro, na forja) vende armas; Nena Couraça (curtidora) vende armaduras.
## Cada um tem uma oficina que sobe de nível e libera itens melhores (raros e lendários).
func _open_forge(who, modo: String = "arma") -> void:
	var dono := "ivo" if modo == "arma" else "nena"
	var nivel: int = oficinas[dono]
	var options: Array = []
	if modo == "arma":
		options = municao.opcoes_da_forja(who)
		# comuns, raras e lendárias, nesta ordem
		var armas: Array = []
		for rar in GRUPO_DE:
			armas += Game.WEAPONS.keys().filter(func(k): return String(Game.WEAPONS[k].get("raridade", "comum")) == rar and not Game.WEAPONS[k].get("oculta", false) and not ArmasDeClasse.eh(k))
		armas.push_front(who.arma_da_classe())
		for id in armas:
			var o_a := _opcao_arma(who, id, nivel)
			if id == armas[0]:
				o_a["foco"] = true  # a munição vem antes na vitrine, mas é das armas que a loja trata primeiro
			o_a["icone"] = icone_arma(id)
			_ficha_arma(o_a, who, id, nivel)
			var rar_a := String(Game.WEAPONS[id].get("raridade", "comum"))
			o_a["grupo"] = GRUPO_DE[rar_a] if id != who.arma_da_classe() else "Primária"
			if nivel < int(FORJA_DE[rar_a]):
				o_a["grupo_nota"] = "abrem na forja nível %d" % int(FORJA_DE[rar_a])
			options.append(o_a)
		for id in Game.TRAJES:
			var o_t := _opcao_traje(who, id)
			o_t["icone"] = Game.TRAJES[id]["material"]
			_ficha_traje(o_t, who, id)
			o_t["grupo"] = "Trajes de clima"
			options.append(o_t)
	else:
		var armaduras: Array = []
		for rar in GRUPO_DE:
			armaduras += Game.ARMORS.keys().filter(func(k): return k != "nenhuma" and String(Game.ARMORS[k].get("raridade", "comum")) == rar)
		for id in armaduras:
			var a: Dictionary = Game.ARMORS[id]
			if a.has("requer") and not Game.unlocks.has(a["requer"]):
				continue
			var rar: String = a.get("raridade", "comum")
			var cor: Color = Equipamento.COR_RARIDADE[rar]
			var extra: String = "  ·  defesa %d%%" % int(float(a["defesa"]) * 100.0) if float(a["defesa"]) > 0.0 else ""
			var titulo := _com_raridade(a["nome"], rar)
			var o_ar: Dictionary
			if who.armor_id == id:
				o_ar = _opt("%s  (vestindo)" % titulo, false, Callable(), cor)
			elif int(a.get("oficina", 1)) > nivel:
				o_ar = _opt("%s  ·  precisa do curtume nível %d" % [titulo, int(a["oficina"])], false, Callable(), cor)
			elif not tem_receita(id):
				o_ar = _opt("%s  ·  precisa da receita (vem com a Caravana do Sal)" % titulo, false, Callable(), cor)
			else:
				var label := "%s  ·  vida %d%s  ·  %s" % [titulo, int(a["vida"]), extra, Game.cost_str(a["custo"])]
				if a.has("habilidade"):
					label += "\n      " + String(a["habilidade"])
				o_ar = _opt(label, Game.can_pay(a["custo"]), _craft.bind(who, "armadura", id), cor)
			o_ar["icone"] = icone_armadura(id)
			_ficha_armadura(o_ar, who, id, nivel)
			o_ar["grupo"] = GRUPO_DE[rar]
			options.append(o_ar)
	var niveis: Array = Game.OFICINAS[dono]
	if nivel < niveis.size():
		var prox: Dictionary = niveis[nivel]
		var falta := colossos_para_oficina(prox)
		var o_of: Dictionary
		if falta > 0:
			o_of = _opt("Melhorar a oficina: %s (nível %d)  ·  depois do %dº fragmento do Sino\n      %s" % [prox["nome"], nivel + 1, int(prox["colossos"]), prox["desc"]], false, Callable())
		else:
			o_of = _opt("Melhorar a oficina: %s (nível %d)  ·  %s\n      %s" % [prox["nome"], nivel + 1, Game.cost_str(custo_vila(prox["custo"])), prox["desc"]], Game.can_pay(custo_vila(prox["custo"])), _melhorar_oficina.bind(who, dono))
		o_of["nome"] = "Melhorar: %s" % prox["nome"]
		o_of["imagem"] = "arma_martelo_pedra" if dono == "ivo" else "armadura_couraca_ferro"
		o_of["cor"] = Tema.BRASA_CLARA
		o_of["forma"] = "obra"
		o_of["niveis"] = [nivel, niveis.size()]
		o_of["verbo"] = "Melhorar"
		o_of["estado"] = "vai para o nível %d" % (nivel + 1) if falta <= 0 else "após o %dº fragmento do Sino" % int(prox["colossos"])
		if falta <= 0:
			o_of["custo"] = custo_vila(prox["custo"])
		o_of["ficha"] = {"titulo": "%s (nível %d de %d)" % [prox["nome"], nivel + 1, niveis.size()], "tipo": "Melhoria da oficina de %s" % ("Ivo" if dono == "ivo" else "Nena"),
			"stats": [["Nível da oficina", nivel + 1, nivel, false, ""]],
			"texto": [["Libera", String(prox["desc"]).trim_prefix("Libera ").trim_suffix(".")]],
			"aviso": "Só depois do %dº fragmento do Sino (falta%s %d)." % [int(prox["colossos"]), "m" if falta > 1 else "", falta] if falta > 0 else ""}
		options.push_front(o_of)  # no alto: é ela que abre as raras e as lendárias
	var o_fechar := _opt("Fechar", true, Callable())
	o_fechar["nome"] = "Até mais, %s." % ("Ivo" if dono == "ivo" else "Nena")
	options.append(o_fechar)
	var oficina := "%s (nível %d de %d)" % [niveis[nivel - 1]["nome"], nivel, niveis.size()]
	if modo == "arma":
		menu.open("Ivo Malho, o ferreiro", "\"Madeira, pedra e brasa na mesa, e eu bato a lâmina. A da sua classe é sua e melhora com a minha forja; a que você levar vai na secundária.\"\nOficina: %s. {trocar_arma} troca as duas. Armas que você já teve voltam de graça." % oficina, options)
	else:
		menu.open("Nena Couraça, a curtidora", "\"Casca, pedra e sal. Eu costuro o que a névoa não atravessa.\"\nOficina: %s. A nova substitui a antiga." % oficina, options)


# ---- fichas das opções nas lojas (tela de conversa: atributos comparados, custo e prévia 3D)

## O título em cima dos itens de cada raridade na vitrine do Ivo e da Nena, e o nível da forja que abre cada uma.
const GRUPO_DE := {"comum": "Comuns", "raro": "Raras", "lendario": "Lendárias"}
const FORJA_DE := {"comum": 1, "raro": 2, "lendario": 3}


## O maior valor de um atributo entre os itens da loja: o fim da barra na ficha.
static func _topo_de(tabela: Dictionary, conta: Callable) -> float:
	var topo := 0.0
	for id in tabela:
		if not tabela[id].get("oculta", false):
			topo = maxf(topo, float(conta.call(tabela[id])))
	return topo


## Como `who` está vestido agora, para a prévia 3D. `troca` muda uma peça (arma, armadura, item...); trocando a armadura,
## é ela que aparece, e não o conjunto visual que a cobriria.
func _visual_de(who, troca: Dictionary = {}) -> Dictionary:
	var v := {"arma": who.weapon_id, "cinto": who.arma_b, "armadura": who.armor_id, "pele": who.pele, "tinta": tinta_de(who.cor), "pintura": who.pintura, "capa": who.capa, "conjunto": "" if troca.has("armadura") else who.conjunto, "oficio": who.oficio, "personagem": String(who.get("personagem")) if who.get("personagem") != null else ""}
	v.merge(troca, true)
	return v


func _ficha_arma(o: Dictionary, who, id: String, nivel: int) -> void:
	var w: Dictionary = Game.WEAPONS[id]
	# a nova entra no lugar da secundária: é com ela que se compara, ou com a da classe enquanto não há outra
	var contra: String = who.secundaria() if who.secundaria() != "" and who.secundaria() != id else who.arma_da_classe()
	var atual: Dictionary = Game.WEAPONS[contra]
	var rar: String = w.get("raridade", "comum")
	var na_mao: bool = who.weapon_id == id
	var da_classe: bool = id == who.arma_da_classe()
	var ve := func(qual: String, arma: String) -> float:
		var x: Dictionary = Game.WEAPONS[arma]
		match qual:
			"dano":
				return ArmasDeClasse.dano(arma)
			"coleta":
				return float(ArmasDeClasse.coleta(arma))
			"ritmo":
				return snappedf(1.0 / float(x["recarga"]), 0.1)
		return float(x[qual])
	var topo := func(qual: String) -> float:
		return Game.WEAPONS.keys().reduce(func(m, k): return m if Game.WEAPONS[k].get("oculta", false) else maxf(m, ve.call(qual, k)), 0.0)
	var stats: Array = []
	for a in [["Dano", "dano", ""], ["Alcance", "alcance", " m"], ["Golpes por segundo", "ritmo", ""], ["Coleta", "coleta", ""]]:
		stats.append([a[0], ve.call(a[1], id), ve.call(a[1], contra) if contra != id else null, false, a[2], topo.call(a[1])])
	var texto: Array = []
	var el := Elementos.da_arma(id)
	if w.has("habilidade"):
		var h := String(w["habilidade"]).split(" · ", true, 1)
		texto.append([h[0], h[1] if h.size() > 1 else h[0]])
	if w.has("especial"):
		for h in [["arma_especial", w["especial"]], ["arma_suprema", w["suprema"]]]:
			texto.append(["{%s} · %s  ·  %d s de recarga" % [h[0], h[1]["nome"], int(h[1]["recarga"])], h[1]["desc"]])
	if el != "":
		texto.append([Elementos.nome(el), Elementos.DADOS[el]["golpes"]])
	var tipo := "Arma da sua classe" if da_classe else "Arma %s" % ("comum" if rar == "comum" else Game.NOME_RARIDADE[rar].to_lower())
	if w.has("tipo"):
		tipo += "  ·  %s" % ("dano" if w["tipo"] == "dano" else "suporte")
	if el != "":
		tipo += "  ·  %s" % Elementos.nome(el)
	var f := {"titulo": w["nome"], "tipo": tipo, "stats": stats, "texto": texto, "elemento": el, "visual": _visual_de(who, {"arma": id, "item": "arma"})}
	if contra != id:
		f["compara"] = atual["nome"]
	o["nome"] = _com_raridade(w["nome"], rar).replace(" [%s]" % Game.NOME_RARIDADE.get(rar, ""), "")
	o["forma"] = "quadro"
	o["imagem"] = "arma_" + id
	o["elemento"] = el
	o["verbo"] = "Forjar"
	if na_mao:
		o["estado"] = "na mão"
		o["selo"] = "uso"
		f["nota"] = "É a arma que você está usando."
	elif who.arma_b == id:
		o["estado"] = "nas costas"
		o["selo"] = "uso"
		o["verbo"] = "Pôr na mão"
		f["nota"] = "É a sua outra arma: {trocar_arma} troca as duas a qualquer hora."
	elif w.has("chefe") and Game.unlocks.has("arma:" + id) and nivel < 3:
		o["estado"] = "nível 3"
		f["aviso"] = "Relíquia guardada: o Ivo forja quando a forja chegar ao nível 3."
	elif Game.unlocks.has("arma:" + id):
		o["estado"] = "grátis"
		o["selo"] = "livre"
		o["verbo"] = "Pegar de volta"
		f["nota"] = "Você já teve esta arma: pegar de volta não custa nada."
	elif w.has("chefe"):
		o["estado"] = "relíquia"
		f["aviso"] = "Relíquia de um colosso: derrube-o para o Ivo poder forjar."
	elif int(w.get("oficina", 1)) > nivel:
		o["estado"] = "nível %d" % int(w["oficina"])
		f["aviso"] = "Precisa da forja nível %d." % int(w["oficina"])
	elif not tem_receita(id):
		o["estado"] = "receita"
		f["aviso"] = _falta_receita()
	else:
		o["custo"] = w["custo"]
	if da_classe:
		f["nota"] = _nota_da_primaria(id)
	o["ficha"] = f


## O que a forja ainda faz pela arma da classe.
func _nota_da_primaria(id: String) -> String:
	var nivel := ArmasDeClasse.forja()
	if nivel >= ArmasDeClasse.EVOLUI.size():
		return "É a sua primária: ninguém a tira de você. Já está no máximo da forja."
	return "É a sua primária: ninguém a tira de você. Na forja nível %d ela passa a ter dano %d, sem custo." % [nivel + 1, int(ArmasDeClasse.dano(id, nivel + 1))]


func _ficha_armadura(o: Dictionary, who, id: String, nivel: int) -> void:
	var a: Dictionary = Game.ARMORS[id]
	var atual: Dictionary = Game.ARMORS[who.armor_id]
	var rar: String = a.get("raridade", "comum")
	var vestindo: bool = who.armor_id == id
	var stats: Array = [
		["Vida", float(a["vida"]), null if vestindo else float(atual["vida"]), false, "", _topo_de(Game.ARMORS, func(x): return float(x["vida"]))],
		["Defesa", roundf(float(a["defesa"]) * 100.0), null if vestindo else roundf(float(atual["defesa"]) * 100.0), false, "%", _topo_de(Game.ARMORS, func(x): return float(x["defesa"]) * 100.0)],
	]
	var texto: Array = []
	if a.has("habilidade"):
		texto.append(["Passiva", a["habilidade"]])
	var f := {"titulo": a["nome"], "tipo": "Armadura %s" % ("comum" if rar == "comum" else Game.NOME_RARIDADE[rar].to_lower()), "stats": stats, "texto": texto,
		"visual": _visual_de(who, {"armadura": id, "item": "armadura", "arma": "maos", "cinto": ""})}  # sem armas, que tapam a roupa
	if not vestindo:
		f["compara"] = atual["nome"]
	o["nome"] = _com_raridade(a["nome"], rar).replace(" [%s]" % Game.NOME_RARIDADE.get(rar, ""), "")
	o["forma"] = "quadro"
	o["imagem"] = "armadura_" + id
	o["verbo"] = "Costurar"
	if vestindo:
		o["estado"] = "vestindo"
		o["selo"] = "uso"
		f["nota"] = "É a armadura que você está usando."
	elif int(a.get("oficina", 1)) > nivel:
		o["estado"] = "nível %d" % int(a["oficina"])
		f["aviso"] = "Precisa do curtume nível %d." % int(a["oficina"])
	elif not tem_receita(id):
		o["estado"] = "receita"
		f["aviso"] = _falta_receita()
	else:
		o["custo"] = a["custo"]
		f["nota"] = "A nova substitui a antiga."
	o["ficha"] = f


func _ficha_traje(o: Dictionary, who, id: String) -> void:
	var t: Dictionary = Game.TRAJES[id]
	var f := {"titulo": t["nome"], "tipo": "Traje de clima  ·  protege do %s" % t["protege"], "texto": [["Proteção", t["desc"]]]}
	o["nome"] = t["nome"]
	o["forma"] = "quadro"
	o["imagem"] = t["material"]
	o["elemento"] = "gelo" if t["protege"] == "frio" else "fogo"
	o["verbo"] = "Forjar"
	if who.traje == id:
		o["estado"] = "vestindo"
		o["selo"] = "uso"
		o["verbo"] = "Tirar"
		f["nota"] = "Escolha para tirar o traje."
	elif who.trajes.has(id):
		o["estado"] = "já é seu"
		o["selo"] = "livre"
		o["verbo"] = "Vestir"
		f["nota"] = "Escolha para vestir."
	else:
		o["custo"] = t["custo"]
		if Game.total(t["material"]) <= 0:
			f["aviso"] = "Precisa de %s, que cai do %s." % [Game.NOMES_ESTOQUE[t["material"]], t["chefe"]]
	o["ficha"] = f


## Traje de clima no Ivo: forjar (com o material do colosso), vestir um já feito ou tirar.
func _opcao_traje(who, id: String) -> Dictionary:
	var t: Dictionary = Game.TRAJES[id]
	var cor := Tema.NEVOA if t["protege"] == "frio" else Tema.BRASA
	if who.traje == id:
		return _opt("%s  (vestindo)  ·  tirar\n      %s" % [t["nome"], t["desc"]], true, _vestir_traje.bind(who, ""), cor)
	if who.trajes.has(id):
		return _opt("%s  ·  vestir (já é seu)\n      %s" % [t["nome"], t["desc"]], true, _vestir_traje.bind(who, id), cor)
	if Game.total(t["material"]) <= 0 and not Game.can_pay(t["custo"]):
		return _opt("%s  ·  precisa de %s (cai do %s)" % [t["nome"], Game.NOMES_ESTOQUE[t["material"]], t["chefe"]], false, Callable(), cor)
	return _opt("%s  ·  %s\n      %s" % [t["nome"], Game.cost_str(t["custo"]), t["desc"]], Game.can_pay(t["custo"]), _forjar_traje.bind(who, id), cor)


func _forjar_traje(who, id: String) -> void:
	if who.trajes.has(id) or not Game.pay_cost(Game.TRAJES[id]["custo"]):
		hud.toast("Falta material.")
		return
	who.trajes.append(id)
	who.traje = id
	Fx.play("forja")
	hud.toast("O Ivo forjou: %s. Já está vestido." % Game.TRAJES[id]["nome"])
	_open_forge(who, "arma")


func _vestir_traje(who, id: String) -> void:
	if id != "" and not who.trajes.has(id):
		return
	who.traje = id
	hud.toast("Você vestiu: %s." % Game.TRAJES[id]["nome"] if id != "" else "Você tirou o traje.")
	_open_forge(who, "arma")


## Serraria e Pedreira só rendem com um morador resgatado trabalhando: a 1ª produtora erguida pega o
## 1º morador, a 2ª o 2º, e assim por diante (os resgatados ficam na conta e voltam toda temporada).
func produtora_tem_morador(s) -> bool:
	var lista: Array = get_tree().get_nodes_in_group("structures").filter(func(x): return Game.PRODUTORAS.has(String(x.kind)))
	lista.sort_custom(func(a, b): return a.get_instance_id() < b.get_instance_id())
	return lista.find(s) < resgates.na_vila.size()


func _falta_receita() -> String:
	return "Precisa da receita, que a Caravana do Sal traz." if CaravanaScript.liberada() else "Precisa da receita, que a Caravana do Sal traz.\nEla só vem depois que uma barca for consertada."


## As raras do Ivo e da Nena pedem a receita que a Caravana do Sal traz.
func tem_receita(id: String) -> bool:
	return not id in CaravanaScript.RECEITAS or Game.unlocks.has("receita:" + id)


func _com_raridade(nome: String, rar: String) -> String:
	if rar == "comum":
		return nome
	return "%s %s [%s]" % ["★" if rar == "raro" else "★★", nome, Game.NOME_RARIDADE[rar]]


func _opcao_arma(who, id: String, nivel: int) -> Dictionary:
	var w: Dictionary = Game.WEAPONS[id]
	var rar: String = w.get("raridade", "comum")
	var cor: Color = Equipamento.COR_RARIDADE[rar]
	var titulo := _com_raridade(w["nome"], rar)
	var hab: String = ("\n      " + String(w["habilidade"])) if w.has("habilidade") else ""
	if w.has("especial"):
		hab += "\n      {arma_especial} · %s: %s\n      {arma_suprema} · %s: %s" % [w["especial"]["nome"], w["especial"]["desc"], w["suprema"]["nome"], w["suprema"]["desc"]]
	if w.has("tipo"):
		hab += "  (%s)" % ("dano" if w["tipo"] == "dano" else "suporte")
	if who.weapon_id == id:
		return _opt("%s  (na mão)%s" % [titulo, hab], false, Callable(), cor)
	if who.arma_b == id:
		return _opt("%s  (nas costas): passar para a mão%s" % [titulo, hab], true, _craft.bind(who, "arma", id), cor)
	if w.has("chefe") and Game.unlocks.has("arma:" + id) and nivel < 3:
		return _opt("%s  ·  relíquia guardada: forjo na forja nível 3%s" % [titulo, hab], false, Callable(), cor)
	if Game.unlocks.has("arma:" + id) and int(w.get("oficina", 1)) > nivel:
		# veio da Fenda, mas o Ivo só entrega quando a forja chega ao nível dela
		return _opt("%s  ·  guardada: pego na forja nível %d%s" % [titulo, int(w["oficina"]), hab], false, Callable(), cor)
	if Game.unlocks.has("arma:" + id):
		return _opt("%s  ·  dano %d  ·  pegar de volta (grátis)%s" % [titulo, int(w["dano"]), hab], true, _craft.bind(who, "arma", id), cor)
	if w.has("chefe"):
		return _opt("%s  ·  relíquia de um colosso%s" % [titulo, hab], false, Callable(), cor)
	if int(w.get("oficina", 1)) > nivel:
		return _opt("%s  ·  precisa da forja nível %d%s" % [titulo, int(w["oficina"]), hab], false, Callable(), cor)
	if not tem_receita(id):
		return _opt("%s  ·  precisa da receita (vem com a Caravana do Sal)%s" % [titulo, hab], false, Callable(), cor)
	return _opt("%s  ·  dano %d  ·  %s%s" % [titulo, int(w["dano"]), Game.cost_str(w["custo"]), hab], Game.can_pay(w["custo"]), _craft.bind(who, "arma", id), cor)


func _craft(who, slot: String, id: String) -> void:
	var table: Dictionary = Game.WEAPONS if slot == "arma" else Game.ARMORS
	var item: Dictionary = table[id]
	if slot == "arma" and id in [who.weapon_id, who.arma_b]:
		who.equipar(id)  # já é dele: só passa para a mão
		_open_forge(who, slot)
		return
	var guardada := slot == "arma" and Game.unlocks.has("arma:" + id)
	if not guardada and not Game.pay_cost(item["custo"]):
		hud.toast("Falta material.")
		return
	if slot == "arma":
		Game.unlocks["arma:" + id] = true
		who.equipar(id)
	else:
		who.armor_id = id
		who.apply_loadout()
	Fx.play("forja")
	hud.toast(("Você pegou de volta: %s." if guardada else "Você comprou: %s.") % item["nome"] + (" É a sua secundária: {trocar_arma} troca de arma." if slot == "arma" else ""))
	_open_forge(who, slot)


## Quantos colossos ainda faltam cair para este nível de oficina (0 = liberado).
func colossos_para_oficina(prox: Dictionary) -> int:
	if sem_fim:
		return 0
	return maxi(0, int(prox.get("colossos", 0)) - Game.fragments)


func _melhorar_oficina(who, dono: String, reabrir: bool = true) -> void:
	var prox: Dictionary = Game.OFICINAS[dono][oficinas[dono]]
	if colossos_para_oficina(prox) > 0:
		hud.toast("A oficina só sobe depois do %dº fragmento do Sino." % int(prox["colossos"]))
		return
	if not Game.pay_cost(custo_vila(prox["custo"])):
		hud.toast("Falta material.")
		return
	set_oficina(dono, oficinas[dono] + 1)
	Fx.play("construir")
	Fx.shake(0.2)
	hud.toast("%s agora tem: %s." % ["Ivo" if dono == "ivo" else "Nena", prox["nome"]])
	if reabrir:
		_open_forge(who, "arma" if dono == "ivo" else "armadura")


func set_oficina(dono: String, n: int) -> void:
	n = clampi(n, 1, Game.OFICINAS[dono].size())
	var subiu: bool = n > int(oficinas[dono])
	oficinas[dono] = n
	if dono == "ivo":
		for p in get_tree().get_nodes_in_group("players"):
			p.gather = ArmasDeClasse.coleta(p.weapon_id) + int(p.talento("coleta"))  # a arma da classe melhora com a forja
		if subiu and player != null:
			hud.toast("Sua arma primária melhorou com a forja: %s, dano %d." % [Game.WEAPONS[player.arma_da_classe()]["nome"], int(ArmasDeClasse.dano(player.arma_da_classe()))])
	var npc = ivo if dono == "ivo" else nena
	npc.set_oficina(oficinas[dono])
	if dono == "ivo":
		forge.set_oficina(oficinas[dono])
	if subiu and Obra.em_jogo(self):
		var obra: Node3D = forge if dono == "ivo" else nena
		Obra.melhora(self, obra.global_position, Vector2(2.1, 1.7), 3.2 if dono == "ivo" else 2.2, obra.global_rotation.y)


# ---------------------------------------------------------------- treino dos vigias

## E num vigia: o que ele é agora e o treino dele (só dele). V perto dele também treina.
func _open_vigias(v = null) -> void:
	if v == null or not is_instance_valid(v):
		var vs := get_tree().get_nodes_in_group("vigias")
		if vs.is_empty():
			return
		v = vs[0]
	var n: int = int(v.nivel)
	var info: Dictionary = Game.TREINO_VIGIAS[n - 1]
	var text := "\"Às ordens. Cuido deste portão.\"\n%s: %s (nível %d de %d)  ·  vida %d/%d  ·  dano %d. Cada vigia treina sozinho; caído, levanta em %d s." % [v.nome, info["nome"], n, Game.TREINO_VIGIAS.size(), int(v.health), int(v.max_health), int(v.dano), int(VigiaScript.LEVANTAR)]
	if v.ensopado():
		text += "\nMolhado da chuva: ataca mais devagar até secar."
	var topo: Dictionary = Game.TREINO_VIGIAS[-1]
	var ficha := func(k: int) -> Dictionary:
		var e: Dictionary = Game.TREINO_VIGIAS[k - 1]
		return {"titulo": e["nome"], "tipo": "Treino só de %s (ou {melhorar} perto dele)" % v.nome, "visual": {"vigia": k}, "texto": [["Equipamento", e["desc"]]] if e.has("desc") else [],
			"stats": [["Vida", float(e["vida"]), float(info["vida"]) if k > n else null, false, "", float(topo["vida"])],
				["Dano", float(e["dano"]), float(info["dano"]) if k > n else null, false, "", float(topo["dano"])]]}
	var proximo := {}
	if n < Game.TREINO_VIGIAS.size():
		var prox: Dictionary = Game.TREINO_VIGIAS[n]
		var custo := custo_vila(prox["custo"])
		proximo = {"label": "Treinar: %s (nível %d)  ·  vida %d, dano %d  ·  %s\n      %s" % [prox["nome"], n + 1, int(prox["vida"]), int(prox["dano"]), Game.cost_str(custo), prox["desc"]],
			"action": _treinar_vigia.bind(v), "custo": custo, "verbo": "Treinar"}
	else:
		text += "\n%s já está no treino máximo." % v.nome
	var options := _degraus("Treino de %s" % v.nome, "vigia", Game.TREINO_VIGIAS.map(func(e): return e["nome"]), n, proximo, ficha)
	options.append(_opt("Fechar", true, Callable()))
	menu.open("Vigias da vila, %s" % v.nome, text, options)


func _treinar_vigia(v) -> void:
	if v == null or not is_instance_valid(v) or int(v.nivel) >= Game.TREINO_VIGIAS.size():
		return
	if v.dead:
		hud.toast("%s está caído. Espere ele levantar para treinar." % v.nome)
		return
	var prox: Dictionary = Game.TREINO_VIGIAS[int(v.nivel)]
	if not Game.pay_cost(custo_vila(prox["custo"])):
		hud.toast("Falta material: %s." % Game.cost_str(custo_vila(prox["custo"])))
		return
	v.set_nivel(int(v.nivel) + 1)
	Fx.play("construir")
	Festa.treino(self, v)
	hud.toast("%s agora é %s." % [v.nome, prox["nome"]])


## Põe todos os vigias no nível `n` (testes e salvamentos antigos).
func set_vigias(n: int) -> void:
	vigias_nivel = clampi(n, 1, Game.TREINO_VIGIAS.size())
	for v in get_tree().get_nodes_in_group("vigias"):
		v.set_nivel(vigias_nivel)


# ---------------------------------------------------------------- melhorar com V (cada um sozinho)

const MELHORAR_RAIO := 3.0


## O que dá para melhorar mais perto de `who`: uma torre, um portão, um vigia, o Ivo, a Nena ou o Sino.
func alvo_de_melhoria(who) -> Node3D:
	if who == null or state != "playing":
		return null
	var cands: Array = []
	for s in get_tree().get_nodes_in_group("structures"):
		if s.kind == "torre" or Game.PRODUTORAS.has(s.kind):
			cands.append(s)
	cands.append_array(get_tree().get_nodes_in_group("portoes"))
	cands.append_array(get_tree().get_nodes_in_group("vigias"))
	cands.append_array([ivo, nena, forge, bell])
	var melhor: Node3D = null
	var md := MELHORAR_RAIO
	for n in cands:
		if n == null or not is_instance_valid(n) or not n.visible:
			continue
		var raio: float = float(n.get("raio_interacao")) if n.get("raio_interacao") != null else float(n.hit_radius)
		var d: float = Util.flat_dist(who.global_position, n.global_position) - raio
		if d < md:
			md = d
			melhor = n
	return melhor


## Nome, nível atual, total de níveis e o próximo nível ({} se já está no máximo) de um alvo do V.
func info_melhoria(n) -> Dictionary:
	var inf := _info_melhoria(n)
	if not inf.is_empty() and not (inf["prox"] as Dictionary).is_empty():
		var prox: Dictionary = (inf["prox"] as Dictionary).duplicate()
		prox["custo"] = custo_vila(prox.get("custo", {}))
		inf["prox"] = prox
	return inf


func _info_melhoria(n) -> Dictionary:
	if n == null or not is_instance_valid(n):
		return {}
	if n.is_in_group("structures") and n.kind == "torre":
		var t: int = n.nivel()
		return {"nome": "esta torre", "nivel": t, "max": Game.TORRES.size(), "prox": Game.TORRES[t] if t < Game.TORRES.size() else {}}
	if n.is_in_group("structures") and Game.PRODUTORAS.has(n.kind):
		var pr: int = produtoras_nivel
		return {"nome": "Serraria e Pedreira", "nivel": pr, "max": Game.PRODUTORAS_NIVEL.size(), "prox": Game.PRODUTORAS_NIVEL[pr] if pr < Game.PRODUTORAS_NIVEL.size() else {}}
	if n.is_in_group("portoes"):
		return {"nome": String(n.nome), "nivel": int(n.level), "max": Game.PORTOES.size(), "prox": Game.PORTOES[n.level] if n.level < Game.PORTOES.size() else {}}
	if n.is_in_group("vigias"):
		var v: int = int(n.nivel)
		return {"nome": String(n.nome), "nivel": v, "max": Game.TREINO_VIGIAS.size(), "prox": Game.TREINO_VIGIAS[v] if v < Game.TREINO_VIGIAS.size() else {}}
	if n == ivo or n == nena or n == forge:
		var dono := "nena" if n == nena else "ivo"
		var o: int = int(oficinas[dono])
		var lista: Array = Game.OFICINAS[dono]
		return {"nome": "a oficina do Ivo" if dono == "ivo" else "o curtume da Nena", "nivel": o, "max": lista.size(), "prox": lista[o] if o < lista.size() else {}}
	if n == bell:
		var b: int = int(bell.level)
		return {"nome": "o Sino-Brasa", "nivel": b, "max": Game.BELL_LEVELS.size(), "prox": Game.BELL_LEVELS[b] if b < Game.BELL_LEVELS.size() else {}}
	return {}


## Aviso do V para a linha de baixo do HUD ("" quando não há nada perto).
func texto_melhoria(who) -> String:
	var n := alvo_de_melhoria(who)
	var inf := info_melhoria(n)
	if inf.is_empty():
		return ""
	var prox: Dictionary = inf["prox"]
	if prox.is_empty():
		return "%s: nível máximo (%d)" % [String(inf["nome"]).capitalize() if String(inf["nome"]).begins_with("esta") else inf["nome"], int(inf["max"])]
	var falta := colossos_para_oficina(prox)
	# o sino não tem um nome para cada nível: sem isto o aviso dizia o nível duas vezes
	var rot := "V: melhorar %s → %s (nível %d)" % [inf["nome"], prox["nome"], int(inf["nivel"]) + 1] if prox.has("nome") \
		else "V: melhorar %s → nível %d" % [inf["nome"], int(inf["nivel"]) + 1]
	if falta > 0:
		return rot + "  ·  depois do %dº fragmento do Sino" % int(prox["colossos"])
	if e_torre(n):
		rot += "  ·  alcance de %d m (antes %d m)" % [roundi(StructureScript.alcance_do_nivel(int(inf["nivel"]) + 1)), roundi(n.alcance_do_tiro())]
	return rot + "  ·  " + Game.cost_str(prox["custo"])


## Tecla V: melhora só o que está mais perto (cada torre, portão e vigia sobe sozinho).
func melhorar(who) -> void:
	if who == null or state != "playing":
		return
	var n := alvo_de_melhoria(who)
	var inf := info_melhoria(n)
	if inf.is_empty():
		hud.toast("Chegue perto de uma torre, portão, vigia, do Ivo, da Nena ou do Sino e aperte {melhorar} para melhorar.")
		return
	var prox: Dictionary = inf["prox"]
	if prox.is_empty():
		hud.toast("Já está no nível máximo.")
		return
	if colossos_para_oficina(prox) > 0:
		hud.toast("Só depois do %dº fragmento do Sino." % int(prox["colossos"]))
		return
	if n == bell:
		_upgrade_bell(false)
		return
	if n == ivo or n == nena or n == forge:
		_melhorar_oficina(who, "nena" if n == nena else "ivo", false)
		return
	if n.is_in_group("vigias"):
		_treinar_vigia(n)
		return
	if n.is_in_group("structures") and Game.PRODUTORAS.has(n.kind):
		_melhorar_produtoras(false)
		return
	if not Game.pay_cost(prox["custo"]):
		hud.toast("Falta material: %s." % Game.cost_str(prox["custo"]))
		return
	if n.is_in_group("portoes"):
		# o portão não se recupera sozinho, nem ao subir de nível: só no conserto (pedido de 10/12)
		n.set_level(int(n.level) + 1, false)
		hud.toast("%s agora é %s." % [n.nome, prox["nome"]])
	else:
		n.set_nivel_torre(int(n.nivel()) + 1)
		hud.toast("Esta torre agora é %s. Ela alcança %d m." % [prox["nome"], roundi(n.alcance_do_tiro())])
	Fx.play("construir")
	Fx.shake(0.15)


## Altar dos Ofícios: a classe se escolhe no lobby e não muda durante a partida. Aqui se vê o nível e se abre a
## árvore de habilidades.
func _open_altar(who, first_time: bool = false) -> void:
	if first_time:
		_choose_oficio(who, who.oficio if who != player else ProgressaoScript.oficio_escolhido(), true)
		return
	abrir_arvore_de(who)


## Abre a árvore de quem pediu: a deste computador direto; a de um convidado, na tela dele.
func abrir_arvore_de(who) -> void:
	if who == player:
		progressao.abrir_arvore()
	elif who != null and who.remoto and Rede.host():
		Rede.sinal.rpc_id(who.peer_id, "arvore", who.peer_id, [])


## A arma da classe é a primária de todos (armas_de_classe.gd). Trocar de classe antes de o sino tocar troca a arma junto,
## e o que se ganhou continua na secundária. Devolve true se mudou.
func arma_da_classe(p) -> bool:
	return p.firmar_arma_da_classe()


func _choose_oficio(who, id: String, first_time: bool) -> void:
	who.oficio = id
	who.skill_cd = 0.0
	who.skill2_cd = 0.0
	if who == player:
		Save.account["oficio"] = id
		Save.save_account()
		progressao.carregar(player)
		_apply_cosmetic()  # cada classe tem o traje dela
	arma_da_classe(who)
	who.apply_loadout(first_time)
	if who != player:
		hud.toast("Agora você é %s." % Game.OFICIOS[id]["nome"])
		return
	hud.visible = true
	if first_time:
		_enter_preparo()
	else:
		hud.toast("Agora você é %s." % Game.OFICIOS[id]["nome"])


func _open_bell() -> void:
	var niveis: int = Game.BELL_LEVELS.size()
	var agora: int = bell.level
	var text := "Nível %d  ·  vida %d/%d." % [agora, int(bell.health), int(bell.max_health)]
	if agora >= niveis:
		text += " O sino está no nível máximo."
	text += "\nÉ o coração da vila: se ele quebrar, a temporada acaba."
	# o desafio da semana pode mudar a vida do Sino: os outros níveis seguem a mesma conta
	var conta: float = float(bell.max_health) / float(Game.BELL_LEVELS[agora - 1]["vida"])
	# o que cada Sino novo libera na vila
	var libera := func(k: int) -> Array:
		var l: Array = []
		for p in Game.PRODUTORAS.values():
			if int(p["sino"]) == k:
				l.append([p["nome"], "ativada com materiais, rende %d %s a cada %d s com um morador resgatado trabalhando nela." % [int(p["qtd"]), p["recurso"], int(p["intervalo"])]])
		return l
	var ficha := func(k: int) -> Dictionary:
		var e: Dictionary = Game.BELL_LEVELS[k - 1]
		var texto: Array = []
		if String(e["desc"]) != "":
			texto.append(["Ao subir", e["desc"]])
		for l in libera.call(k):
			texto.append(["Libera a %s" % l[0], l[1]])
		return {"titulo": "Sino-Brasa (nível %d de %d)" % [k, niveis], "tipo": "Vale para a vila toda", "visual": {"obras": ["vil_sino_n%d" % k]}, "texto": texto,
			"stats": [["Vida", float(e["vida"]) * conta, float(bell.max_health) if k > agora else null, false, "", float(Game.BELL_LEVELS[-1]["vida"]) * conta]]}
	var proximo := {}
	if agora < niveis:
		var next: Dictionary = Game.BELL_LEVELS[agora]
		var custo := custo_vila(next["custo"])
		var label := "Subir para o nível %d  ·  %s\n    %s" % [agora + 1, Game.cost_str(custo), next["desc"]]
		for l in libera.call(agora + 1):
			label += "\n    Libera a %s: %s" % l
		proximo = {"label": label, "action": _upgrade_bell, "custo": custo, "verbo": "Reforçar"}
	var options := _degraus("Níveis do Sino", "sino", range(1, niveis + 1).map(func(k): return "Nível %d" % k), agora, proximo, ficha,
		Game.BELL_LEVELS.map(func(e): return "vida %d" % roundi(float(e["vida"]) * conta)))
	var prova: Dictionary = mascotes.opcao_da_prova(ator_rede if ator_rede != null else player)
	if not prova.is_empty():
		options.append(prova)
	options.append(_opt("Fechar", true, Callable()))
	menu.open("Sino-Brasa", text, options)


func _upgrade_bell(reabrir: bool = true) -> void:
	if bell.level < Game.BELL_LEVELS.size() and bell.upgrade(custo_vila(Game.BELL_LEVELS[bell.level]["custo"])):
		Fx.play("sino")
		Fx.shake(0.3)
		var plantas: Array = []
		for k in Game.PRODUTORAS:
			if int(Game.PRODUTORAS[k]["sino"]) == bell.level:
				plantas.append("%s (%s)" % [Game.PRODUTORAS[k]["nome"], Game.cost_str(custo_vila(Game.COSTS[k]))])
		hud.toast("O Sino-Brasa subiu para o nível %d!%s" % [bell.level, ("  Já dá para ativar: " + ", ".join(plantas) + ".") if not plantas.is_empty() else ""])
	elif not reabrir:
		hud.toast("Falta material: %s." % Game.cost_str(custo_vila(Game.BELL_LEVELS[bell.level]["custo"])) if bell.level < Game.BELL_LEVELS.size() else "O sino está no nível máximo.")
	if reabrir:
		_open_bell()


# ---------------------------------------------------------------- câmera, luz, HUD

## O colosso com quem este jogador luta: dentro de uma Arena, o guardião dela; fora, o da noite. Null se não há nenhum.
func colosso_da_vez():
	if player != null and exploracao != null and exploracao.na_arena(player.global_position):
		for e in (inimigos_rede if Rede.cliente() else exploracao.chefes).values():
			if is_instance_valid(e) and e.is_colossus and e.health > 0.0 and e.global_position.distance_to(player.global_position) < 60.0:
				return e
	if player != null and masmorra != null and masmorra.no_fundo(player.global_position):
		return masmorra.profundas.chefe_a_vista()
	return colossus if is_instance_valid(colossus) else ordem.na_luta()


## O colosso caiu em `onde` (vfx_colossos.gd, `morte`; em cada máquina): um instante de câmera lenta, e ela fica recuada
## enquanto ele desaba.
func colosso_caiu(onde: Vector3) -> void:
	_queda_onde = onde
	_queda_ate = Time.get_ticks_msec() + 7000
	if player != null and Util.flat_dist(onde, player.global_position) < 40.0:
		Fx.camera_lenta(0.3, 0.35)


func _update_camera(delta: float) -> void:
	if player == null or camera_cena or camera_foto:
		return
	var desejado := clampf(float(Game.settings.get("zoom", 1.0)), ZOOM_MIN, ZOOM_MAX)
	# colosso perto: a câmera recua para ele caber na tela, e só volta depois de ele se desfazer
	var caindo := Time.get_ticks_msec() < _queda_ate
	var c = colosso_da_vez()
	if caindo or (c != null and c.health > 0.0):
		if player.global_position.distance_to(_queda_onde if caindo else c.global_position) < 40.0:
			desejado = maxf(desejado, ZOOM_COLOSSO)
	var olha: Vector3 = espiada.ponto(delta) if espiada.ativa else player.global_position
	if espiada.prende():
		desejado = maxf(desejado, 1.0)  # quem joga de perto ainda vê a construção inteira
	zoom_cam = lerpf(zoom_cam, desejado, clampf(delta * 8.0, 0.0, 1.0))
	ang_cam = lerpf(ang_cam, _angulo_da_camera(olha, zoom_cam), clampf(delta * 4.0, 0.0, 1.0))
	var off := _recuo_da_camera()
	var goal: Vector3 = olha + off + ALTO_DO_FOCO
	# a espiada já tem a própria suavidade; o personagem é seguido com um pequeno atraso
	camera.global_position = goal if espiada.ativa else camera.global_position.lerp(goal, clampf(delta * 5.0, 0.0, 1.0))
	camera.look_at(camera.global_position - off)


## A câmera mira um pouco acima do chão.
const ALTO_DO_FOCO := Vector3(0, 0.8, 0)


func _recuo_da_camera() -> Vector3:
	return Vector3(0, sin(ang_cam), cos(ang_cam)) * CAMERA_OFFSET.length() * zoom_cam


## O ponto do chão no meio da tela da câmera de jogo.
func foco_da_camera() -> Vector3:
	return camera.global_position - _recuo_da_camera() - ALTO_DO_FOCO


## Põe a câmera no personagem já neste quadro, sem o caminho de volta.
func camera_no_jogador() -> void:
	ang_cam = _angulo_da_camera(player.global_position, zoom_cam)
	var off := _recuo_da_camera()
	camera.global_position = player.global_position + off + ALTO_DO_FOCO
	camera.look_at(camera.global_position - off)


## De que altura a câmera olha (ângulo com o chão). Ela fica sempre ao sul do personagem, a 53 graus: no pé de um paredão
## que sobe para o sul, o próprio chão tapava ele e a luta. Ali ela olha mais de cima, só o que precisa, da mesma distância.
var ang_cam := CAMERA_ANGULO
const CAMERA_ANGULO := 0.9218  # o de CAMERA_OFFSET
const CAMERA_ANGULO_MAX := 1.43  # 82 graus
func _angulo_da_camera(p: Vector3, zoom: float) -> float:
	if relevo == null or p.y < relevo.altura(p) - 4.0:  # na Fenda e nas Arenas não há chão por cima
		return CAMERA_ANGULO
	var ang := CAMERA_ANGULO
	for i in range(1, 19):
		var d := CAMERA_OFFSET.z * zoom * i / 18.0
		# meio metro acima do chão tem de caber debaixo da linha que vai do peito dele até a câmera
		ang = maxf(ang, atan2(relevo.altura(p + Vector3(0, 0, d)) + 0.5 - (p.y + 1.1), d) + 0.04)
	return minf(ang, CAMERA_ANGULO_MAX)


## Mede até onde há chão à vista (alcance_camera.gd).
var alcance: AlcanceScript
## A profundidade (m) que a sombra focada cobre, acompanhada aos poucos; 0 = sombra larga.
var _fundo_da_vista := 0.0
var _fundo_alvo := 0.0


## A câmera do jogo desenha, e o sol e a lua fazem sombra, só até o chão mais fundo que aparece na tela. Cenas e modo
## foto enxergam longe: ficam com o alcance livre e a sombra larga, em faixas.
func _focar_vista(delta: float) -> void:
	if player == null or camera_cena or camera_foto or masmorra.no_fundo(player.global_position):
		_abrir_vista()
		return
	var foco: Vector3 = foco_da_camera() if espiada.ativa else player.global_position
	Vista.foco = camera.global_position.distance_to(foco)
	camera.far = alcance.medir(camera, foco, delta)
	# a sombra só muda de tamanho quando a diferença vale a pena: cada mudança mexe um pouco na borda dela
	if _fundo_da_vista <= 0.0 or alcance.fundo_meio > _fundo_alvo or alcance.fundo_meio < _fundo_alvo - 4.0:
		_fundo_alvo = alcance.fundo_meio
	_fundo_da_vista = _fundo_alvo if _fundo_da_vista <= 0.0 else lerpf(_fundo_da_vista, _fundo_alvo, clampf(delta * 5.0, 0.0, 1.0))
	Iluminacao.focar_sombra(sun, lua, _fundo_da_vista)


## Solta o alcance e a sombra no mesmo quadro em que uma cena ou o modo foto toma a câmera.
func _abrir_vista() -> void:
	Vista.foco = INF
	if _fundo_da_vista <= 0.0:
		return
	_fundo_da_vista = 0.0
	camera.far = AlcanceScript.LIVRE
	Iluminacao.abrir_sombra(sun, lua)


func _update_lighting(delta: float) -> void:
	var k := clampf(delta * 0.7, 0.0, 1.0)
	var n := 1.0 if is_night else 0.0
	var na_fenda: bool = player != null and masmorra.dentro(player.global_position)
	if na_fenda:
		n = 0.8  # dentro da Fenda é escuro como a noite
	# a neblina baixa engoliria a caverna, que fica bem abaixo das chapadas
	env.fog_height_density = 0.0 if na_fenda else 0.15
	# hora do dia: manhã rosada com névoa, meio-dia claro, entardecer dourado
	var h: Dictionary = luz_da_hora()
	# e, por cima, o clima do bioma onde este jogador está (cada um vê o seu)
	var lb: Dictionary = {} if na_fenda else Iluminacao.LUZ_BIOMA.get(_bioma_da_luz(delta), {})
	h["cor_sol"] *= lb.get("sol", Color.WHITE)
	h["ambiente"] *= lb.get("ambiente", Color.WHITE)
	h["ceu"] *= lb.get("ceu", Color.WHITE)
	h["nevoa"] *= float(lb.get("nevoa", 1.0))
	# brilho da noite (Opções): 100% = como a arte pede; mais = noite mais clara, menos = mais escura
	var bn := clampf(float(Game.settings.get("brilho_noite", 100)) / 100.0, 0.3, 2.5)
	var mais := maxf(bn - 1.0, 0.0)
	# noite de lua: dá para enxergar o mapa (luar azulado forte), mas as brasas e tochas ainda se destacam
	# sol e lua são luzes diferentes, em lados opostos: na virada uma apaga enquanto a outra acende
	_noite_luz = lerpf(_noite_luz, n, k)
	if absf(_noite_luz - n) < 0.002:
		_noite_luz = n
	sun.light_color = sun.light_color.lerp(h["cor_sol"], k)
	sun.rotation_degrees = sun.rotation_degrees.lerp(h["giro"], k)
	Iluminacao.cruzar(sun, lua, _noite_luz, float(h["sol"]), LUAR * bn + 0.15 * mais)
	InimigoTripoScript.luar(_noite_luz)
	ChaoScript.material_mar().set_shader_parameter("noite", _noite_luz)
	for j in get_tree().get_nodes_in_group("players"):
		j.clarear(_noite_luz, travessia != null and travessia.bordo_de(j) != "", k)
	env.ambient_light_energy = lerpf(env.ambient_light_energy, AMBIENTE_FENDA * bn if na_fenda else lerpf(AMBIENTE_DIA * float(lb.get("claro", 1.0)), (AMBIENTE_NOITE * bn + 0.2 * mais) * float(lb.get("noite", 1.0)), n), k)
	# menos cor de noite, sem apagar tudo
	env.adjustment_saturation = lerpf(env.adjustment_saturation, lerpf(SATURACAO_DIA, minf(SATURACAO_NOITE + 0.12 * mais, SATURACAO_DIA), n), k)
	env.tonemap_exposure = lerpf(env.tonemap_exposure, lerpf(0.95, EXPOSICAO_NOITE * lerpf(0.8, 1.0, minf(bn, 1.0)) + 0.17 * mais, n), k)
	# brilho da tela (Opções), vale de dia e de noite
	env.adjustment_brightness = clampf(float(Game.settings.get("brilho", 100)) / 100.0, 0.5, 1.5)
	env.ambient_light_color = env.ambient_light_color.lerp(Color(0.74, 0.67, 0.94) if na_fenda else (Color(0.66, 0.72, 0.95) if is_night else h["ambiente"]), k)
	env.background_color = env.background_color.lerp(Color(0.05, 0.04, 0.07) if na_fenda else tempo.ceu(NIGHT_SKY if is_night else h["ceu"]), k)
	env.fog_density = lerpf(env.fog_density, 0.0025 * (1.0 if na_fenda else tempo.neblina() * float(h["nevoa"])), k)
	env.fog_light_color = env.background_color
	_pintar_ceu(delta, h["ceu"], na_fenda)
	# o mar de névoa puxa para a cor do clima: claro debaixo de um céu de fumaça ou de trovoada, ele destoava
	var mar: Color = h["mar"]
	mist_mat.albedo_color = mist_mat.albedo_color.lerp(NIGHT_MIST if is_night else mar.lerp(tempo.ceu(mar), 0.7), k)
	_atualizar_nevoa_pintada()
	# a névoa é uma maré: baixa de dia, sobe à noite, e cada noite sobe um pouco mais
	var tide := MAR_Y + (minf(day, FINAL_NIGHT) * 0.2 if is_night else 0.0) + (1.5 if is_night else 0.0)
	mist_node.position.y = lerpf(mist_node.position.y, tide, k)
	if masmorra.profundas != null:
		masmorra.profundas.iluminar(env, sun, lua, na_fenda and masmorra.no_fundo(player.global_position))


## Bioma que manda na luz de quem está jogando aqui (conferido duas vezes por segundo).
var _luz_bioma := "vila"
var _luz_bioma_t := 0.0


func _bioma_da_luz(delta: float) -> String:
	_luz_bioma_t -= delta
	if _luz_bioma_t <= 0.0 and player != null and not plateaus.is_empty():
		_luz_bioma_t = 0.5
		var p: Vector3 = player.global_position
		_luz_bioma = "vila" if Util.flat_dist(p, Vector3.ZERO) < PLATEAU_RADIUS + 14.0 or estradas == null else String(estradas.bioma(p))
	return _luz_bioma


## Céu pintado: horizonte = cor da névoa (sem linha dura) e o desenho do clima de agora; na Fenda, só a cor do fundo.
var ceu_pintado: CeuScript


func _pintar_ceu(delta: float, hora: Color, na_fenda: bool) -> void:
	ceu_pintado.andar(delta, tempo.codigo(), {"horizonte": env.background_color, "hora": hora, "noite": _noite_luz, "aberto": not na_fenda,
		"sol": sun.global_basis.z, "lua": lua.global_basis.z})
	ceu_pintado.relampago(tempo.relampago())


const SATURACAO_DIA := 0.97
## Ambiente de dia. Com 0,35 o lado sem sol das copas e das pedras ficava quase preto.
const AMBIENTE_DIA := 0.62
## Dentro da Fenda não há sol nem lua: quem mostra o chão e os servos é o ambiente arroxeado.
const AMBIENTE_FENDA := 1.15
const SATURACAO_NOITE := 0.82
## Noite (com o brilho da noite em 100%): luar, luz ambiente e exposição. Antes 0,1 / 0,1 / 0,78:
## escuro demais para ver o mapa. Depois 0,42 / 0,34: a luz ambiente quase igualava o luar e a sombra
## da lua no personagem sumia; agora mais luar direto e menos ambiente (o total fica parecido).
const LUAR := 0.62
const AMBIENTE_NOITE := 0.24
const EXPOSICAO_NOITE := 0.92


## Luz conforme a hora do dia (fração do dia que já passou). De noite quem manda é a luz da noite.
## Manhã: sol baixo e rosado, névoa mais densa. Meio-dia: claro. Entardecer: sol dourado, céu laranja.
## Entardecer como na arte da vila: sol dourado e céu laranja, mas sombras frias (lilás) para a pedra
## continuar cinza e as brasas se destacarem.
const HORA_CEU := [Color(0.86, 0.74, 0.72), Color(0.64, 0.7, 0.76), Color(0.64, 0.7, 0.76), Color(0.9, 0.6, 0.44)]
const HORA_SOL := [Color(1.0, 0.82, 0.7), Color(1.0, 0.93, 0.82), Color(1.0, 0.93, 0.82), Color(1.0, 0.77, 0.56)]
const HORA_AMBIENTE := [Color(0.8, 0.76, 0.8), Color(0.72, 0.74, 0.82), Color(0.72, 0.74, 0.82), Color(0.6, 0.6, 0.78)]
const HORA_MAR := [Color(0.95, 0.88, 0.88, 0.9), Color(0.88, 0.9, 0.93, 0.9), Color(0.88, 0.9, 0.93, 0.9), Color(0.98, 0.8, 0.7, 0.9)]
func luz_da_hora() -> Dictionary:
	var t := 0.4
	if state == "playing" and not preparo and not is_night:
		t = clampf(1.0 - phase_left / maxf(duracao_dia(), 1.0), 0.0, 1.0)
	# 4 marcos: 0 manhã, 0.25 e 0.65 meio do dia, 1 entardecer
	var marcos := [0.0, 0.25, 0.65, 1.0]
	var i := 0
	while i < 2 and t > marcos[i + 1]:
		i += 1
	var f := clampf((t - marcos[i]) / (marcos[i + 1] - marcos[i]), 0.0, 1.0)
	var alto := sin(clampf(t, 0.0, 1.0) * PI)  # 0 nas pontas, 1 no meio
	return {
		"ceu": HORA_CEU[i].lerp(HORA_CEU[i + 1], f),
		"cor_sol": HORA_SOL[i].lerp(HORA_SOL[i + 1], f),
		"mar": HORA_MAR[i].lerp(HORA_MAR[i + 1], f),
		"ambiente": HORA_AMBIENTE[i].lerp(HORA_AMBIENTE[i + 1], f),
		"sol": lerpf(0.75, 1.0, alto),
		"nevoa": lerpf(1.7, 1.0, clampf(t / 0.25, 0.0, 1.0)),
		"giro": Iluminacao.giro_do_sol(t),
	}


## Anfitrião: `quem` segurou E perto de `alvo` caído. Ele levanta ali mesmo.
func reviver(quem, alvo) -> void:
	if quem == null or alvo == null or quem.dead or not alvo.dead or state != "playing":
		return
	if Util.flat_dist(quem.global_position, alvo.global_position) > PlayerScript.REVIVER_RAIO + 1.5:
		return
	levantar_caido(quem, alvo)


## Levanta o caído sem conferir a distância (segurar E, ou o Milagre da Maré da Curandeira).
func levantar_caido(quem, alvo) -> void:
	alvo.revivido_n += 1
	alvo.levantar()
	diario.anotar(quem, "salvos", 1)
	Fx.play("sal")
	aviso_para_todos("%s levantou %s!" % [quem.nome_lobby, alvo.nome_lobby], false)


## "C · Corte do Sino pronto  ·  Tab · Suprema 40%" para a lendária na mão ("" nas outras).
## Ícone da arma: o próprio (assets/interface/icones/arma_<id>.png) quando a arte existe; senão
## machado para as de bater e espada para as de cortar/furar.
func icone_arma(id: String) -> String:
	if Tema.icone("arma_" + id) != null:
		return "arma_" + id
	return "machado" if ["machado", "martelo", "malho", "badalo", "maca"].any(func(k): return id.contains(k)) else "espada"


## Ícone da armadura: o dela (assets/interface/icones/armadura_<id>.png) ou, sem arte própria, o de todas.
func icone_armadura(id: String) -> String:
	return "armadura_" + id if Tema.icone("armadura_" + id) != null else "armadura"


func _texto_arma_hud() -> String:
	var w: Dictionary = Game.WEAPONS.get(player.weapon_id, {})
	if not w.has("especial"):
		return ""
	var esp := "pronta" if player.arma_cd <= 0.0 else "%ds" % int(ceil(player.arma_cd))
	var carga := int(100.0 * player.furia / Game.SUPREMA_GOLPES)
	var sup := "%ds" % int(ceil(player.suprema_cd)) if player.suprema_cd > 0.0 else "PRONTA" if carga >= 100 else "%d%%" % carga
	return "%s · %s %s   %s · %s %s" % [Game.tecla("arma_especial"), w["especial"]["nome"], esp, Game.tecla("arma_suprema"), w["suprema"]["nome"], sup]


## O que o jogador tem agora, para o cartão de item ganho (scripts/ganhos.gd). Serve ao anfitrião e ao convidado.
## Chamado por ele mesmo a cada quadro, porque no solo a loja pausa o jogo e a compra tem de aparecer na hora.
var _ganhos_ms := 0
func observar_ganhos() -> void:
	if montando or preparo or not hud.visible or player == null:
		return
	var agora := Time.get_ticks_msec()
	if agora - _ganhos_ms < 200:
		return
	var delta := minf((agora - _ganhos_ms) / 1000.0, 1.0)
	_ganhos_ms = agora
	var tem := {}
	for id in [player.weapon_id, player.arma_b]:
		if id == "maos" or not Game.WEAPONS.has(id):
			continue
		var w: Dictionary = Game.WEAPONS[id]
		var rar := String(w.get("raridade", "comum"))
		var el := Elementos.da_arma(id)
		var tipo := "Arma nova" if rar == "comum" else "Arma %s" % Game.NOME_RARIDADE[rar].to_lower()
		tem["arma:" + id] = {"tipo": tipo if el == "" else "%s · %s" % [tipo, Elementos.nome(el)], "nome": w["nome"], "icone": icone_arma(id), "raridade": rar}
	if player.armor_id != "nenhuma" and Game.ARMORS.has(player.armor_id):
		var a: Dictionary = Game.ARMORS[player.armor_id]
		var rar_a := String(a.get("raridade", "comum"))
		tem["armadura:" + player.armor_id] = {"tipo": "Armadura nova" if rar_a == "comum" else "Armadura %s" % Game.NOME_RARIDADE[rar_a].to_lower(), "nome": a["nome"], "icone": icone_armadura(player.armor_id), "raridade": rar_a}
	if Game.TRAJES.has(player.traje):
		tem["traje:" + player.traje] = {"tipo": "Traje novo", "nome": Game.TRAJES[player.traje]["nome"], "icone": "fio" if "brasa" in player.traje else "escama", "raridade": "raro"}
	var mochila: Dictionary = Game.carregado(null)
	for r in hud.RECURSOS:
		if r[0] in hud.Ganhos.MATERIAIS and int(mochila.get(r[0], 0)) > 0:
			tem["material:" + r[0]] = {"tipo": "Material novo", "nome": r[1], "icone": r[0]}
	for id in mascotes.donos():
		tem["mascote:" + String(id)] = {"tipo": "Mascote novo", "nome": mascotes.MASCOTES[id]["nome"], "icone": "coracao", "raridade": "lendario"}
	hud.ganhos.observar(tem, delta)


func _update_hud() -> void:
	_refresh_bases()
	var st: Node3D = null
	if not player.dead:
		st = _nearest_station(player)
		if st == forge and ivo != null and ivo.caido:
			st = ivo
	st_perto = st
	var tp_casa: String = casas.texto_prompt(player) if not player.dead else ""
	if player.dead:
		var falta := maxi(1, ceili(player.respawn_left))
		hud.set_prompt("Você caiu  ·  volta em %d s" % falta if Rede.solo() \
			else "Você caiu  ·  volta no Sino em %d s, ou um aliado levanta você" % falta)
	elif player.reviver_alvo != null and is_instance_valid(player.reviver_alvo):
		var pct := int(100.0 * player.reviver_t / PlayerScript.REVIVER_TEMPO)
		hud.set_prompt(("Levantando %s... %d%%" % [player.reviver_alvo.nome_lobby, pct]) if player.reviver_t > 0.0 else "Segure F: levantar %s" % player.reviver_alvo.nome_lobby)
	elif doma.ativa():
		hud.set_prompt("")
	elif pesca.ativo():
		hud.set_prompt(pesca.texto_prompt())
	elif tp_casa != "":
		hud.set_prompt(tp_casa)
	elif st != null and st.get("caido") is bool and st.caido:
		hud.set_prompt("%s está caído  ·  levanta em %d s" % [st.npc_name().split(",")[0], int(ceil(float(st.levantar_left)))])
	elif st != null and incendios.eh_estacao(st):
		hud.set_prompt(incendios.texto_prompt(st))
	elif st != null and abrigo.dentro(st):
		hud.set_prompt("F: bater na porta  ·  %s" % st.npc_name())
	elif st == bau_vila:
		hud.set_prompt("F: abrir o Baú da Vila (guardar e pegar)")
	elif st == forge:
		hud.set_prompt("F: chamar Ivo Malho (está em casa, na chuva)" if abrigo.dentro(ivo) else "F: comprar armas com Ivo Malho")
	elif e_torre(st):
		hud.set_prompt(municao.texto_prompt(st))
	elif st != null and st.is_in_group("muralha"):
		if st.portao:
			if st.caido():
				hud.set_prompt("%s caído  ·  F: consertar a muralha" % st.nome)
			else:
				var estado := "  (%d%%)" % int(100.0 * st.health / st.max_health)
				if avisos_obras.estragado(st):
					estado += "\nPrecisa de conserto: aperte {interact} num trecho do muro"
				hud.set_prompt(("F: fechar %s" if st.aberto else "F: abrir %s") % st.nome + estado)
		else:
			hud.set_prompt("F: reforçar ou consertar a muralha" + ("  (trecho caído)" if st.caido() else ""))
	elif st != null and st.is_in_group("bases_torre"):
		hud.set_prompt("F: construir torre-brasa aqui (%s)" % Game.cost_str(build_cost("torre", player)))
	elif st != null and st.is_in_group("lotes"):
		hud.set_prompt(texto_lote(st.kind.trim_prefix("lote_")))
	elif st == altar:
		hud.set_prompt("F: ver a árvore de habilidades")
	elif st == bell and is_instance_valid(colossus) and colossus.kind == "arauto":
		hud.set_prompt("F: afinar o sino do Arauto")
	elif st == bell and is_instance_valid(colossus) and colossus.kind == "silencio" and colossus.shield > 0:
		hud.set_prompt("F: calar o sino reforjado" if ordem.calar() else "F: tocar o sino reforjado")
	elif st == bell:
		hud.set_prompt("F: melhorar o Sino-Brasa")
	elif st != null and st.is_in_group("armas_caidas"):
		hud.set_prompt("F: pegar %s" % Game.WEAPONS[st.arma]["nome"])
	elif st != null and st.is_in_group("vigias"):
		hud.set_prompt("F: falar com %s" % st.nome if not st.dead else "%s caído  ·  levanta em %d s" % [st.nome, int(ceil(st.levantar_left))])
		if st.ensopado() and not st.dead:
			hud.set_prompt("F: falar com %s\nMolhado da chuva: ataca mais devagar até secar" % st.nome)
	elif resgates.eh_estacao(st):
		hud.set_prompt(resgates.texto_prompt(st))
	elif st != null and st == ruina_andante:
		hud.set_prompt(ruina_andante.texto_prompt())
	elif st != null and st.is_in_group("npcs"):
		hud.set_prompt("F: falar com %s" % st.npc_name())
	elif st != null and st.is_in_group("chests"):
		hud.set_prompt("F: abrir o baú" if not st.opened else "Baú vazio")
	elif st != null and st.is_in_group("bichos"):
		hud.set_prompt(("F: domar o %s" if st.selvagem() else "F: cuidar do %s") % st.nome() \
			+ ("\n{montar}: montar  ·  segure: trocar de montaria" if st.e_montaria() and not st.selvagem() else ""))
	elif st == pesca.fogueira:
		hud.set_prompt("F: cozinhar um banquete para o grupo")
	elif st == missoes.quadro:
		hud.set_prompt("F: ver o pedido do dia" if not missoes.ativo() or missoes.atual["tipo"] != "entregar" else "F: entregar o pedido")
	elif st != null and pesca.pontos.has(st):
		hud.set_prompt("F: pescar na névoa")
	elif st != null and coleta_chao.eh_estacao(st):
		hud.set_prompt(coleta_chao.texto_prompt(st))
	elif st != null and ruinas.eh_estacao(st):
		hud.set_prompt(ruinas.texto_prompt(st))
	elif st != null and pira.eh_estacao(st):
		hud.set_prompt(pira.texto_prompt(st))
	elif st != null and travessia.eh_estacao(st):
		hud.set_prompt(travessia.texto_prompt(st))
	elif st != null and exploracao.eh_estacao(st):
		hud.set_prompt(exploracao.texto_prompt(st))
	elif st != null and encontros.eh_estacao(st):
		hud.set_prompt(encontros.texto_prompt(st))
	elif st != null and masmorra.eh_estacao(st):
		hud.set_prompt(masmorra.texto_prompt(st))
	else:
		hud.set_prompt("")
	# retorno de emergência em andamento, ou o aviso do V perto do que dá para melhorar
	if float(player.retorno_left) > 0.0:
		hud.set_prompt("Voltando para a vila... %d%%  (andar ou levar dano cancela)" % int(100.0 * (1.0 - player.retorno_left / PlayerScript.RETORNO_CANAL)))
	elif not player.dead:
		var melhora := texto_melhoria(player)
		if melhora != "":
			var atual: String = hud.prompt_label.text
			hud.set_prompt(atual + ("\n" if atual != "" else "") + melhora)
	var arena_aqui: bool = exploracao != null and exploracao.terra_da_arena(player.global_position) != ""
	var perigo_aqui: int = 0 if arena_aqui else Perigo.caveiras(Perigo.bioma_em(self, player.global_position), day)
	hud.set_area(nome_do_lugar(player.global_position), perigo_aqui)
	if perigo_aqui > 0 and state == "playing" and not is_night and not menu.is_open and not bool(Save.account.get("aula_caveiras", false)):
		Save.account["aula_caveiras"] = true
		Save.save_account()
		hud.toast("As caveiras ao lado do nome do lugar dizem o perigo dele: quanto mais, mais fortes os monstros e melhor o que eles deixam. O mapa ({mapa}) mostra as de todas as terras.")
	var phase := "Noite" if is_night else "Dia"
	var tempo_txt := "colosso vivo" if (is_night and is_instance_valid(colossus)) else "%d:%02d" % [int(ceil(phase_left)) / 60, int(ceil(phase_left)) % 60]
	var livres: int = ProgressaoScript.pontos_do_nivel(player.nivel) - ProgressaoScript.gastos(player.arvore)
	var w: Dictionary = Game.WEAPONS.get(player.weapon_id, {})
	var lendaria := w.has("especial")
	var xp_of: int = ProgressaoScript.xp_de(player.oficio)
	var ciclo := 0.0
	if is_night:
		ciclo = 0.5 + 0.5 * (1.0 if is_instance_valid(colossus) else clampf(1.0 - phase_left / NIGHT_LENGTH, 0.0, 1.0))
	elif not preparo:
		ciclo = 0.5 * clampf(1.0 - phase_left / duracao_dia(), 0.0, 1.0)
	hud.set_estado({
		"fase": phase, "dia": day, "total": 0 if sem_fim else FINAL_NIGHT, "tempo": tempo_txt, "ciclo": ciclo,
		"vida": player.health, "vida_max": player.max_health, "estamina": player.estamina,
		"sino": bell.health, "sino_max": bell.max_health, "sino_nivel": bell.level,
		"frag": Game.fragments, "efeitos": _efeitos_do_jogador(),
		"melhorias": _melhorias_do_jogador(), "eventos": _eventos_de_agora(),
		"skill": ceil(player.skill_cd), "skill_pronto": player.skill_ready(),
		"skill_vez": player.mago.elemento() if player.mago.eh() else "",
		"skill2": maxf(0.0, ceil(player.skill2_cd)) if player.tem_q2() else -1.0,
		"bardo": player.bardo.para_a_tela() if player.bardo.eh() else {},
		"frasco": Vector2i(player.frasco, player.frasco_max()),
		"arma": _texto_arma_hud() if lendaria else String(w.get("nome", "")), "na_primaria": player.weapon_id == player.arma_da_classe(),
		"arma_icone": icone_arma(player.weapon_id),
		"arma_elemento": player.elemento_da_mao(),
		"arma_b": String(Game.WEAPONS.get(player.arma_b, {}).get("nome", "")),
		"arma_b_icone": icone_arma(player.arma_b) if player.arma_b != "" else "",
		"pesado": player.pesado_cd,
		"arma_cd": maxf(0.0, player.arma_cd) if lendaria else -1.0,
		"suprema_cd": maxf(0.0, player.suprema_cd) if lendaria else -1.0,
		"suprema": String(w["suprema"]["nome"]) if lendaria else "",
		"furia": float(player.furia) / float(Game.SUPREMA_GOLPES) if lendaria else -1.0,
		"nome": player.nome_lobby if not Rede.solo() else "",
		"oficio_id": player.oficio, "nivel": player.nivel, "xp": ProgressaoScript.barra(xp_of),
		"armadura": String(Game.ARMORS.get(player.armor_id, {}).get("nome", "")) if player.armor_id != "nenhuma" else "",
		"armadura_icone": icone_armadura(player.armor_id),
		"traje": String(Game.TRAJES[player.traje]["nome"]) if Game.TRAJES.has(player.traje) else "",
		"refeicao": [String(pesca.RECEITAS[player.refeicao]["nome"]), ceil(player.refeicao_left)] if player.refeicao != "" else [],
		"refeicao_icone": "comida_" + player.refeicao if player.refeicao != "" else "peixe",
		"pontos": livres,
		"objetivo": _objetivo_da_vez(), "aos_poucos": guiada.novato(),
		"perigo": vila_sob_ataque() or colosso_da_vez() != null, "na_vila": player.dentro_da_vila(), "jogando": state == "playing",
		"oficio": "%s  ·  %s%s" % [Game.OFICIOS[player.oficio]["nome"], Game.WEAPONS[player.weapon_id]["nome"], ("  ·  " + String(Game.TRAJES[player.traje]["nome"])) if Game.TRAJES.has(player.traje) else ""],
	})
	var colosso = colosso_da_vez()
	if colosso != null and state == "playing":
		var info: Dictionary = (colosso.boss_info() if not Rede.cliente() else boss_info if colosso == colossus else colosso.get_meta("info", {})).duplicate()
		if info.is_empty():
			hud.set_boss(boss_texto)
		else:
			# só a direção de onde ele vem: nada de posição exata nem distância
			var d: Vector3 = colosso.global_position - player.global_position
			if Vector2(d.x, d.z).length() > 25.0:
				info["onde"] = "vem do %s" % rumo(player.global_position, colosso.global_position)
				info["angulo"] = atan2(d.z, d.x)
			hud.set_colosso(info)
	else:
		hud.set_boss("")


## O que ajuda ou atrapalha o jogador, para a faixa de ícones (a lista é refeita umas 10 vezes por segundo).
var _efeitos_hud: Array = []
var _efeitos_ms := -1000
func _efeitos_do_jogador() -> Array:
	var agora := Time.get_ticks_msec()
	if agora - _efeitos_ms >= 100:
		_efeitos_ms = agora
		_efeitos_hud = EfeitosAtivos.lista(self, player)
	return _efeitos_hud


## Os ícones das duas janelas do HUD, refeitos umas duas e umas quatro vezes por segundo.
var _melhorias_hud: Array = []
var _melhorias_ms := -1000
func _melhorias_do_jogador() -> Array:
	var agora := Time.get_ticks_msec()
	if agora - _melhorias_ms >= 450:
		_melhorias_ms = agora
		_melhorias_hud = MelhoriasProntas.lista(self, player)
	return _melhorias_hud


var _eventos_hud: Array = []
var _eventos_ms := -1000
func _eventos_de_agora() -> Array:
	var agora := Time.get_ticks_msec()
	if agora - _eventos_ms >= 250:
		_eventos_ms = agora
		_eventos_hud = EventosAtivos.lista(self)
	return _eventos_hud


## Objetivo da vez no HUD, quando nenhum outro (tutorial) foi pedido: [título, texto].
func _objetivo_da_vez() -> Array:
	if state in ["lost", "won"] and Rede.cliente():
		return ["Fim da temporada" if state == "lost" else "Vitória!", "Espere o anfitrião começar outra partida, ou aperte {pause} para voltar ao lobby."]
	if state == "lost":
		return ["Fim da temporada", "O Sino-Brasa se apagou. Aperte {pause} para jogar de novo ou voltar ao lobby."]
	if state == "won":
		return ["Vitória!", "A temporada acabou. Aperte {pause} para jogar de novo ou voltar ao lobby."]
	if masmorra.no_fundo(player.global_position) and masmorra.profundas.andar > 0:
		return masmorra.profundas.objetivo()
	if is_instance_valid(colossus):
		return ["Detenha o colosso", "%s vai direto ao Sino-Brasa. Vá ao encontro dele antes que chegue à vila." % colossus.boss_name()]
	var arena: String = exploracao.terra_da_arena(player.global_position) if exploracao != null else ""
	if arena != "" and not exploracao.arena_vencida(arena):
		return ["Vença o guardião", "%s guarda esta Arena. Para desistir, use a saída na beira dela ({interact})." % exploracao._nome_chefe(arena)]
	var guia: Array = guiada.objetivo() if guiada != null else []
	if is_night:
		# na guiada, a etapa "sobreviva à primeira noite" continua na tela
		if not guia.is_empty() and String(guiada.ETAPAS[guiada.etapa][0]) == "noite":
			return guia
		return ["Defenda a vila", "Segure os portões e as torres até o amanhecer. Quem sobrar continua atacando de dia."]
	if vila_sob_ataque():
		return ["Defenda a vila", texto_ataque_de_dia()]
	if not guia.is_empty():
		return guia
	return _objetivo_normal()


## Objetivo fora da temporada guiada: a próxima coisa da corrente (pontos na árvore, Sino, colosso perto,
## exploração da terra onde se está, o que falta para o próximo Sino).
func _objetivo_normal() -> Array:
	var livres: int = ProgressaoScript.pontos_do_nivel(player.nivel) - ProgressaoScript.gastos(player.arvore)
	if livres > 0:
		return ["Aprenda uma habilidade", "Você tem %d ponto%s na árvore. Aperte {arvore}." % [livres, "s" if livres > 1 else ""]]
	var prox_sino: Dictionary = Game.BELL_LEVELS[bell.level].duplicate() if bell.level < Game.BELL_LEVELS.size() else {}
	if not prox_sino.is_empty():
		prox_sino["custo"] = custo_vila(prox_sino["custo"])
	if not prox_sino.is_empty() and Game.can_pay(prox_sino["custo"]):
		return ["Melhore o Sino-Brasa", "Você já tem o que precisa para o nível %d. Fale com o Sino ({interact})." % (bell.level + 1)]
	var falta_colosso := -1
	for d in range(day, day + 12):
		if chefe_da_noite(d) != "":
			falta_colosso = d - day
			break
	if falta_colosso == 0 or falta_colosso == 1:
		if falta_colosso == 0:
			return ["Prepare-se para o colosso", "Ele sobe esta noite. %s Reforce portões e torres e encha o frasco." % previsao_do_colosso()]
		return ["Prepare-se para o colosso", "Ele sobe amanhã à noite. Reforce portões e torres e encha o frasco."]
	var exp := _objetivo_exploracao()
	if not exp.is_empty():
		return exp
	if not prox_sino.is_empty():
		var faltam: PackedStringArray = []
		for k in prox_sino["custo"]:
			var f := int(prox_sino["custo"][k]) - Game.total(k)
			if f > 0:
				faltam.append("%d %s" % [f, Game.NOMES_ESTOQUE.get(k, k)])
		return ["Fortaleça a vila", "Para o Sino nível %d faltam %s." % [bell.level + 1, ", ".join(faltam)]]
	if falta_colosso > 0:
		return ["Fortaleça a vila", "Junte recursos e melhore a vila. Colosso na noite %d." % (day + falta_colosso)]
	return ["Fortaleça a vila", "Junte recursos, melhore o Sino e explore as terras."]


## Próximo passo da exploração: a terra onde o jogador está (se não estiver completa) ou a primeira que falta.
func _objetivo_exploracao() -> Array:
	if exploracao == null or exploracao.terras.is_empty():
		return []
	var ordem: Array = []
	var aqui := String(relevo.terra_de(player.global_position).get("id", "")) if relevo != null else ""
	if exploracao.terras.has(aqui):
		ordem.append(aqui)
	for id in exploracao.terras:
		if not ordem.has(id):
			ordem.append(id)
	for id in ordem:
		var t: Dictionary = exploracao.terras[id]
		var nome := String(t["nome"])
		if exploracao.arena_vencida(id):
			continue
		var acesos: int = exploracao.pilares_acesos(id)
		if acesos < 3:
			return ["Acenda os pilares", "%s: %d de 3 Pilares de Brasa acesos. As pistas ficam no minimapa." % [nome, acesos]]
		var achadas := 0
		for i in 3:
			if exploracao.peca_achada(id, i):
				achadas += 1
		if achadas < 3:
			return ["Ache as peças do artefato", "%s: %d de 3 peças. Uma fica no acampamento grande." % [nome, achadas]]
		if not exploracao.portal_aberto(id):
			return ["Abra o Portal do Guardião", "%s: leve as peças ao portal e encaixe ({interact})." % nome]
		return ["Vença o guardião", "%s: o portal está aberto. Desça à Arena e vença o chefe." % nome]
	return []


# ---------------------------------------------------------------- pausa e opções

## Placas com nomes no mundo só aparecem perto do jogador (menos poluição na tela).
## Nas Opções dá para deixar sempre visíveis.
const PLACA_PERTO := 2.8
## O que o F usa agora (a placa dele ganha o "(F)").
var st_perto: Node3D = null
const PLACA_LONGE := 5.0
## O que as placas mostram agora depois do nome: muda com a tecla de interagir e com o controle.
var _tecla_da_placa := "  (F)"


func _atualizar_placas() -> void:
	if player == null:
		return
	var sempre: bool = bool(Game.settings.get("placas_sempre", false)) or not hud.visible
	var pos: Vector3 = player.global_position
	var tecla := "  (%s)" % tr(Game.tecla("interact"))  # "Botão direito" também tem nome em inglês
	var sem_placas: bool = (camera_cena and cenas.ativo) or camera_foto or (menu.is_open and menu.em_conversa)
	for l in get_tree().get_nodes_in_group("placas"):
		if sem_placas:
			# cenas: sem placas no mundo
			l.visible = false
			continue
		# o "(F)" (a tecla de interagir) só aparece no que ela vai usar agora (o mais perto); nos outros fica só o nome
		var base: String = l.text.replace("  (F)", "").trim_suffix(_tecla_da_placa)
		var deste: bool = st_perto != null and is_instance_valid(st_perto) and (st_perto == l.get_parent() or st_perto.is_ancestor_of(l))
		var quer: String = base + tecla if deste else base
		if l.text != quer:
			l.text = quer
		var a := 1.0
		if not sempre and not deste:
			var d := Util.flat_dist(l.global_position, pos)
			# o que abre portais e locais mostra o nome de mais longe (destaques.gd)
			a = clampf((float(l.get_meta("longe", PLACA_LONGE)) - d) / (PLACA_LONGE - PLACA_PERTO), 0.0, 1.0)
		l.transparency = 1.0 - a
		l.visible = a > 0.01
	if not sem_placas:
		_tecla_da_placa = tecla


## Recomeçar joga fora a partida inteira: um clique sem querer no menu de pausa não basta.
func _perguntar_restart() -> void:
	var texto := "O desafio recomeça do Dia 1, no mesmo mapa." if desafio.ativo \
		else "Esta temporada termina aqui e a salva é apagada. Outra começa do Dia 1, no nível 1 e num mapa novo."
	menu.open("Reiniciar a partida?", texto, [_opt("Reiniciar a partida", true, _restart), _opt("Voltar", true, _open_pause)])


## Outra partida igual a esta (mesma dificuldade e Bagagem), num mundo novo e do nível 1. A sala vai junto.
func _restart() -> void:
	if Rede.cliente():
		return
	var tipo := "desafio" if desafio.ativo else "nova"
	Rede.iniciar({"tipo": tipo, "dificuldade": dificuldade, "itens": escolhidos.duplicate()})


func _unhandled_input(event: InputEvent) -> void:
	if state == "playing" and not menu.is_open and not camera_foto and not camera_cena and (event.is_action_pressed("zoom_mais") or event.is_action_pressed("zoom_menos")):
		var passo := 0.08 if event is InputEventMouseButton else 0.15  # a roda gira muitos dentes; o botão é um por aperto
		var z := float(Game.settings.get("zoom", 1.0)) + (-passo if event.is_action_pressed("zoom_mais") else passo)
		Game.settings["zoom"] = clampf(z, ZOOM_MIN, ZOOM_MAX)
		Game.save_settings()
		return
	if event.is_action_pressed("pause") and casas.posicionando != "":
		get_viewport().set_input_as_handled()
		casas.cancelar()
		return
	if event.is_action_pressed("bestiario") and _sem_telas() and hud.visible and casas.posicionando == "":
		get_viewport().set_input_as_handled()
		bestiario.abrir()
		return
	if event.is_action_pressed("pause") and _sem_telas() and not preparo and not camera_cena:
		get_viewport().set_input_as_handled()
		if state == "playing":
			_open_pause()
		else:
			diario.reabrir()


## Nenhuma tela aberta, nem fechada agora mesmo pela tecla que ainda está sendo lida.
func _sem_telas() -> bool:
	return not menu.is_open and not menu.just_closed() and not inventario.aberto and not diario.tela.na_frente()


## Para onde voltam as telas da conta (loja, conquistas, opções...). Na partida, para o jogo; no lobby, para ele.
func _open_title() -> void:
	menu.close()


func _open_pause() -> void:
	var options: Array = [
		_opt("Continuar", true, Callable()),
		_opt("Bestiário (%d/%d)  ·  {bestiario}" % [bestiario.liberadas(), bestiario.PAGINAS.size()], true, bestiario.abrir.bind(_open_pause)),
		_opt("Opções", true, _open_options.bind(_open_pause)),
		_opt("Gráficos (qualidade %s)" % Qualidade.nome(), true, _open_graficos.bind(_open_pause)),
	]
	if not Rede.cliente():
		options.append(_opt("Reiniciar a partida", true, _perguntar_restart))
	if Rede.cliente():
		options.append(_opt("Sair da partida coop", true, _ao_lobby))
	else:
		var com_quem := "  (leva a sala junto)" if Rede.host() else ""
		if not desafio.ativo:
			options.append(_opt("Salvar e voltar ao lobby" + com_quem, true, _salvar_e_sair))
		options.append(_opt("Voltar ao lobby sem salvar" + com_quem, true, _ao_lobby))
	options.append(_opt("Modo foto (%s)" % Game.tecla("modo_foto"), true, func(): modo_foto.abrir.call_deferred()))
	if TesteDevScript.liberado() and not Rede.cliente():
		options.append(_opt("Menu de teste (F1)", true, func(): teste_dev.abrir.call_deferred()))
	var fecha_sala := "  (a sala fecha)" if Rede.host() else ""
	options.append(_opt("Sair do jogo" if Rede.cliente() or desafio.ativo else "Salvar e sair do jogo" + fecha_sala, true, _sair_do_jogo))
	var texto := "Dia %d (%s). O jogo está parado." % [day, dif()["nome"]]
	if Rede.host():
		texto = "Dia %d. Partida coop: o mundo continua andando.\n%s" % [day, Rede.texto_codigos()]
	elif Rede.cliente():
		texto = "Dia %d. Partida coop: o mundo continua andando." % day
	menu.open("Pausa", texto, options)


## Uma linha com o estado da partida para o relatório de erros (scripts/diagnostico.gd).
func _estado_para_relatorio() -> String:
	if not is_inside_tree():
		return "(saindo do jogo)"
	var papel := "solo" if Rede.solo() else ("anfitrião" if Rede.host() else "convidado")
	var t := "Tela: %s · dia %d · %s · %s" % [state, day, "noite" if is_night else "dia", papel]
	if not Rede.solo():
		t += " (%d jogadores)" % (Rede.convidados().size() + 1)
	if player != null and is_instance_valid(player) and player.is_inside_tree():
		var p: Vector3 = player.global_position
		t += "\nJogador em (%.0f, %.0f, %.0f), vida %.0f/%.0f" % [p.x, p.y, p.z, float(player.health), float(player.max_health)]
	return t


func _aviso_do_relatorio(t: String) -> void:
	if hud != null and is_instance_valid(hud):
		hud.toast(t)


## Sai da partida para o lobby. O anfitrião leva a sala inteira; o convidado sai dela.
func _ao_lobby() -> void:
	if Rede.cliente():
		Rede.sair()
	Rede.voltar_ao_lobby()


## Abas das Opções: [id, nome, chaves de Game.settings na ordem das linhas].
const ABAS_OPCOES := [
	["som", "Som", ["volume", "musica"]],
	["imagem", "Imagem", ["qualidade", "fsr", "tela_cheia", "vsync", "fps_max", "mostrar_fps", "visual", "pos", "brilho", "brilho_noite"]],
	["controles", "Controles", ["tremor", "vibracao"]],
	["jogo", "Jogo", ["idioma", "texto", "numeros", "placas_sempre", "hud_completa", "cenas", "tudo_liberado"]],
]


## Opções em abas. Cada linha muda o valor ali mesmo: barra de arrastar, chave ou lista (menu._controle).
func _open_options(back: Callable, aba: String = "som") -> void:
	var s: Dictionary = Game.settings
	var options: Array = []
	var texto := ""
	match aba:
		"som":
			options.append(_opt_barra("Volume", "volume", int(s["volume"]), 0, 100, 5))
			options.append(_opt_barra("Música", "musica", int(s.get("musica", 80)), 0, 100, 5))
		"imagem":
			texto = "Alta: como a arte pede. Média: sombras e luzes mais curtas. Baixa: para PCs mais fracos. O FSR desenha a cena menor e amplia com nitidez: mais FPS em qualquer nível. O tamanho das texturas muda ao reiniciar o jogo."
			options.append(_opt_escolha("Qualidade gráfica", "qualidade", Qualidade.atual(), [["baixa", "Baixa"], ["media", "Média"], ["alta", "Alta"]]))
			options.append(_opt_escolha("FSR (mais FPS)", "fsr", String(s.get("fsr", "auto")), [["auto", "do nível"], ["desligado", "desligado"], ["qualidade", "qualidade"], ["equilibrado", "equilibrado"], ["desempenho", "desempenho"]]))
			options.append(_opt_chave("Tela cheia", "tela_cheia", bool(s["tela_cheia"])))
			options.append(_opt_chave("Sincronia vertical (VSync)", "vsync", bool(s.get("vsync", true))))
			options.append(_opt_escolha("Limite de FPS", "fps_max", int(s.get("fps_max", 0)), Game.LIMITES_FPS.map(func(v): return [v, "sem limite" if v <= 0 else str(v)])))
			options.append(_opt_chave("Mostrar FPS no canto", "mostrar_fps", bool(s.get("mostrar_fps", false))))
			options.append(_opt_chave("Visual estilizado (vale ao reiniciar)", "visual", bool(s.get("visual", true))))
			options.append(_opt_chave("Brilho e sombra de contato", "pos", bool(s.get("pos", true))))
			options.append(_opt_barra("Brilho da tela", "brilho", int(s.get("brilho", 100)), Game.BRILHOS_TELA[0], Game.BRILHOS_TELA[-1], 5))
			options.append(_opt_barra("Brilho da noite", "brilho_noite", int(s.get("brilho_noite", 100)), Game.BRILHOS_NOITE[0], Game.BRILHOS_NOITE[-1], 10))
		"controles":
			options.append(_opt_chave("Tremor de câmera", "tremor", bool(s["tremor"])))
			options.append(_opt_chave("Vibração do controle", "vibracao", bool(s.get("vibracao", true))))
			options.append(_opt("Controles e teclas  →", true, _open_controles.bind(back)))
		"jogo":
			options.append(_opt_escolha("Idioma / Language", "idioma", String(s.get("idioma", "pt")), Game.IdiomaScript.CODIGOS.map(func(c): return [c, Game.IdiomaScript.NOMES[c]])))
			options.append(_opt_escolha("Tamanho do texto e da interface", "texto", int(s.get("texto", 100)), Game.TAMANHOS_TEXTO.map(func(v): return [v, "%d%%" % v])))
			options.append(_opt_chave("Números de dano", "numeros", bool(s.get("numeros", true))))
			options.append(_opt_escolha("Nomes no mundo", "placas_sempre", bool(s.get("placas_sempre", false)), [[false, "só por perto"], [true, "sempre"]]))
			options.append(_opt_escolha("Informações na tela", "hud_completa", bool(s.get("hud_completa", false)), [[false, "na hora certa"], [true, "sempre todas"]]))
			options.append(_opt_chave("Cenas de abertura e final", "cenas", bool(s.get("cenas", true))))
			if not TesteDevScript.versao_final():
				options.append(_opt_chave("Modo de teste (menu F1)", "tudo_liberado", bool(s["tudo_liberado"])))
			options.append(_opt("Relatório de erros  →", true, _open_relatorio.bind(back)))
	options.append(_opt("Voltar", true, back))
	menu.open("Opções", texto, options, false)
	var lista: Array = []
	var qual := 0
	for i in ABAS_OPCOES.size():
		lista.append([ABAS_OPCOES[i][1], _open_options.bind(back, ABAS_OPCOES[i][0])])
		if ABAS_OPCOES[i][0] == aba:
			qual = i
	menu.abas(lista, qual)


func _opt_barra(nome: String, key: String, valor: int, de: int, ate: int, passo: int) -> Dictionary:
	var o := _opt(nome, true, Callable())
	o.merge({"barra": {"valor": valor, "min": de, "max": ate, "passo": passo}, "mudar": _definir_opcao.bind(key)})
	return o


func _opt_chave(nome: String, key: String, valor: bool) -> Dictionary:
	var o := _opt(nome, true, Callable())
	o.merge({"chave": valor, "mudar": _definir_opcao.bind(key)})
	return o


func _opt_escolha(nome: String, key: String, valor, lista: Array) -> Dictionary:
	var o := _opt(nome, true, Callable())
	o.merge({"escolha": {"valor": valor, "lista": lista}, "mudar": _definir_opcao.bind(key)})
	return o


## A aba Imagem das Opções (atalho da pausa).
func _open_graficos(back: Callable) -> void:
	_open_options(back, "imagem")


## Relatório de erros: quantos erros a sessão teve, onde ficam os arquivos e o F8.
func _open_relatorio(back: Callable) -> void:
	var dg: Node = Game.diagnostico
	var n: int = dg.erros_na_sessao()
	var texto := "Quando algo quebra, o jogo salva um relatório com o erro, a máquina e o estado da partida. Se o jogo fechar sozinho, o log da sessão é guardado na próxima abertura.\nF8 salva um relato na hora, com print da tela, para contar um problema.\n\nErros nesta sessão: %d  ·  Arquivos na pasta: %d\nPasta: %s" % [n, dg.arquivos().size(), dg.pasta_no_disco()]
	var options: Array = [
		_opt("Abrir a pasta dos relatórios", true, func():
			dg.abrir_pasta()
			_open_relatorio(back)),
		_opt("Salvar um relato agora (F8)", true, func():
			menu.close()
			# espera o menu sumir para o print mostrar o jogo
			await get_tree().process_frame
			await get_tree().process_frame
			dg.salvar_agora()),
		_opt("Voltar", true, _open_options.bind(back, "jogo")),
	]
	if dg.envio.disponivel():
		options.insert(2, _opt_chave("Enviar erros pela internet", "enviar_erros", bool(Game.settings["enviar_erros"])))
		texto += "\n\nSe você ligar o envio, cada erro vai para quem faz o jogo, com os dados da máquina e a situação da partida. Seu nome e seu endereço de internet são retirados do texto do erro, mas o caminho da pasta do jogo vai junto. Se o jogo cair, vai também um retrato da memória dele naquele instante."
	menu.open("Relatório de erros", texto, options, false)


## Lista das ações com a tecla de cada uma; escolher uma espera a tecla nova.
func _open_controles(back: Callable, foco: int = 0) -> void:
	var ops: Array = []
	for row in Game.NOMES_ACOES:
		ops.append(_opt("%s:  %s" % [row[1], Game.nome_da_tecla(Game.tecla_principal(row[0]))], true, _esperar_tecla.bind(row[0], back, ops.size())))
	ops.append(_opt("Voltar às teclas padrão", true, _restaurar_teclas.bind(back)))
	ops.append(_opt("Voltar", true, _open_options.bind(back, "controles")))
	var controle := "nenhum controle ligado"
	var pads := Input.get_connected_joypads()
	if not pads.is_empty():
		controle = "controle ligado: %s" % Input.get_joy_name(pads[0])
	menu.open("Controles e teclas", "Escolha uma ação e aperte a tecla ou o botão do mouse novo ({ui_cancel} cancela). Se outra ação usava a tecla, as duas trocam.\nÀ direita, o botão do controle (%s), que não muda. Start pausa, R3 mostra o que ajuda ou atrapalha você e o analógico direito mira. LB e RB sozinhos erguem torre e muro quando você solta." % controle, ops, false)
	for i in Game.NOMES_ACOES.size():
		_botao_ao_lado(menu.list.get_child(i), Game.botao_do_controle(Game.NOMES_ACOES[i][0]))
	if foco > 0 and foco < menu.list.get_child_count():
		menu.list.get_child(foco).call_deferred("grab_focus")


## O botão do controle, à direita da tecla.
func _botao_ao_lado(linha: Control, botao: String) -> void:
	var l := Label.new()
	l.text = botao
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 17)
	l.add_theme_color_override("font_color", Tema.TEXTO_SUAVE)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	l.offset_right = -26.0
	linha.add_child(l)


func _esperar_tecla(action: String, back: Callable, foco: int) -> void:
	var nome := action
	for row in Game.NOMES_ACOES:
		if row[0] == action:
			nome = row[1]
	menu.open("Nova tecla", "Aperte a tecla ou o botão do mouse para \"%s\".\n{ui_cancel} cancela." % nome, [], false)
	Game.capturar(action, _open_controles.bind(back, foco))


func _restaurar_teclas(back: Callable) -> void:
	Game.restaurar_teclas()
	Fx.play("bau")
	_open_controles(back)


## Próximo valor de uma opção (atalhos e testes); reabre a aba dela com o foco na linha.
func _change_setting(key: String, back: Callable) -> void:
	var s: Dictionary = Game.settings
	var novo: Variant
	match key:
		"volume", "musica":
			novo = (int(s.get(key, 80)) + 20) % 120
		"texto":
			novo = _seguinte(Game.TAMANHOS_TEXTO, int(s.get(key, 100)))
		"brilho":
			novo = _seguinte(Game.BRILHOS_TELA, int(s.get(key, 100)))
		"brilho_noite":
			novo = _seguinte(Game.BRILHOS_NOITE, int(s.get(key, 100)))
		"fps_max":
			novo = _seguinte(Game.LIMITES_FPS, int(s.get(key, 0)))
		"numeros", "cenas", "vsync", "vibracao", "visual", "pos":
			novo = not bool(s.get(key, true))
		"qualidade":
			novo = _seguinte(Qualidade.NIVEIS, Qualidade.atual())
		"fsr":
			novo = _seguinte(Qualidade.FSR.keys(), String(s.get(key, "auto")))
		"idioma":
			novo = _seguinte(Game.IdiomaScript.CODIGOS, String(s.get(key, "pt")))
		_:
			novo = not bool(s.get(key, false))
	_definir_opcao(novo, key)
	Fx.play("bau")
	for a in ABAS_OPCOES:
		var idx: int = (a[2] as Array).find(key)
		if idx < 0:
			continue
		_open_options(back, a[0])
		if idx < menu.list.get_child_count():
			menu.list.get_child(idx).call_deferred("grab_focus")


static func _seguinte(lista: Array, atual) -> Variant:
	return lista[(lista.find(atual) + 1) % lista.size()]


## Grava uma opção e aplica na hora.
func _definir_opcao(valor, key: String) -> void:
	Game.settings[key] = valor
	Game.apply_settings()
	Game.save_settings()
	if key in ["pos", "qualidade", "fsr"]:
		_aplicar_pos()  # religa sombra de contato e brilho; a qualidade desliga o que não couber nela
		Qualidade.aplicar(self)
	if key == "vibracao" and bool(valor):
		Fx.entrada.amostra()
	if key == "mostrar_fps":
		Game.diagnostico.mostrar_fps(bool(valor))
	if key == "enviar_erros":
		Game.diagnostico.envio.atualizar()


# ---------------------------------------------------------------- salvamento e renome

## Temporada do zero: a classe e a Bagagem escolhidas no lobby, nível 1. A salva antes (só há uma) é apagada aqui.
func _new_season() -> void:
	Save.delete_season()
	_apply_cosmetic()
	_choose_oficio(player, ProgressaoScript.oficio_escolhido(), true)
	for id in Game.partida.get("itens", []):
		escolher_item(String(id))


func _apply_cosmetic() -> void:
	var cor := String(Save.account.get("cor", ""))
	var tinta := Color.WHITE
	if Game.TINTAS.has(cor):
		tinta = Game.TINTAS[cor]["cor"]
	for u in Save.UNLOCKS:
		if u["id"] == cor and Save.is_unlocked(cor):
			tinta = Color.WHITE.lerp(u["cor"], 0.5)
	var pele := String(Save.account.get("pele", "adventurer"))
	if not Game.PELES.has(pele):
		pele = "adventurer"
	player.vestir(pele, cor)
	player.enfeitar(String(Save.account.get("capa", "")), String(Save.account.get("pintura", "")), Visuais.da_conta(player.oficio))


## Tinta da roupa a partir do id salvo na conta ("" = natural; cores do renome valem metade).
static func tinta_de(cor: String) -> Color:
	if Game.TINTAS.has(cor):
		return Game.TINTAS[cor]["cor"]
	for u in Save.UNLOCKS:
		if u["id"] == cor:
			return Color.WHITE.lerp(u["cor"], 0.5)
	return Color.WHITE


## Continua uma temporada salva ao amanhecer.
func _apply_save(data: Dictionary) -> void:
	AjusteVila.converter(self, data)
	municao.converter_salvo(data)
	hud.visible = true
	_apply_cosmetic()
	day = int(data.get("dia", 1))
	is_night = false
	phase_left = DAY_LENGTH
	var saved_stock: Dictionary = data.get("estoque", {})
	for k in saved_stock:
		Game.stock[k] = int(saved_stock[k])
	Game.fragments = int(data.get("fragmentos", 0))
	Game.unlocks = {}
	for r in data.get("recompensas", []):
		Game.unlocks[r] = true
	# temporada salva quando o Eco e a Sentinela ainda não deixavam arma
	for t in TERRAS:
		var reliquia := arma_do_chefe(String(t["chefe"]))
		if reliquia != "" and Game.unlocks.has("arena:" + String(t["id"])):
			Game.unlocks["arma:" + reliquia] = true
	if Game.unlocks.has("pedra_eco"):
		Game.unlocks["arma:" + arma_do_chefe("eco")] = true
	Game.stock_changed.emit()
	hud.ganhos.zerar(Game.stock)
	bell.level = int(data.get("sino_nivel", 1))
	bell.mostrar_nivel()
	bell.max_health = bell.vida_maxima()
	if Game.fragments >= 4:
		bell.reforge()
	bell.health = minf(float(data.get("sino_vida", bell.max_health)), bell.max_health)
	bell._refresh_label()
	ProgressaoScript.retomar(data)
	player.oficio = ProgressaoScript.oficio_da_partida()
	_apply_cosmetic()
	player.diario.merge(Dictionary(data.get("diario", {})), true)
	player.weapon_id = data.get("arma", "maos")
	player.arma_b = String(data.get("arma_b", ""))
	player.skill2_cd = float(data.get("r_falta", 0.0))
	if not Game.WEAPONS.has(player.weapon_id):
		player.weapon_id = "maos"
	if not Game.WEAPONS.has(player.arma_b) or player.arma_b in ["maos", player.weapon_id]:
		player.arma_b = ""
	arma_da_classe(player)
	player.armor_id = data.get("armadura", "nenhuma")
	player.traje = String(data.get("traje", ""))
	player.trajes = []
	for t in data.get("trajes", []):
		if Game.TRAJES.has(String(t)):
			player.trajes.append(String(t))
	if not player.trajes.has(player.traje):
		player.traje = ""
	progressao.carregar(player)
	player.apply_loadout(true)
	preparo = false
	_set_muralha(int(data.get("muralha", 1)))
	set_torres(int(data.get("torres", 1)))
	set_produtoras(int(data.get("produtoras", 1)))
	guiada.retomar(int(data.get("guiada", -1)))
	# sem definir_evento: ele começaria a Caravana de hoje outra vez (quem decide é o fim desta função)
	evento = String(data.get("evento", ""))
	if evento == "caravana" and not caravana.liberada():
		evento = ""  # salvo de antes de o Tobias depender da primeira barca
	if evento != "":
		_ultimo_evento = evento
	tempo.definir(String(data.get("tempo", "")))
	clima.pular()
	missoes.sortear(0 if guiada.adiar("pedido") else day, rng)
	avancar_nevoa(raio_nevoa_no_dia(day))
	dificuldade = String(data.get("dificuldade", dificuldade))
	if not Game.DIFICULDADES.has(dificuldade):
		dificuldade = Game.DIFICULDADE_PADRAO
	bencaos = Array(data.get("bencaos", []))
	pira.aplicar_rede(data.get("pira", []))
	montarias.livres[player.peer_id] = Array(data.get("montarias_livres", []))
	montarias.carregar_salvos(data.get("bichos", []))
	_aplicar_bencaos()
	sem_fim = bool(data.get("sem_fim", false))
	sem_fim_chefes = int(data.get("sem_fim_chefes", 0))
	hud.minimapa.carregar_nevoa(String(data.get("explorado", "")))
	marcos.retomar()
	var of: Dictionary = data.get("oficinas", {})
	set_oficina("ivo", int(of.get("ivo", 1)))
	set_oficina("nena", int(of.get("nena", 1)))
	set_vigias(int(data.get("vigias", 1)))
	# salvamentos novos: o nível de cada portão e de cada vigia (os antigos seguiam a muralha e o treino geral)
	var pn: Array = data.get("portoes_niveis", [])
	var gs := get_tree().get_nodes_in_group("portoes")
	for i in gs.size():
		var nv: int = int(pn[i]) if i < pn.size() else int(data.get("muralha", 1))
		if nv != int(gs[i].level):
			gs[i].set_level(clampi(nv, 1, Game.PORTOES.size()), true)
	var pv: Array = data.get("portoes_vida", [])
	for i in mini(gs.size(), pv.size()):
		gs[i].restaurar(float(pv[i]))
	var vn: Array = data.get("vigias_niveis", [])
	var vs := get_tree().get_nodes_in_group("vigias")
	for i in mini(vs.size(), vn.size()):
		vs[i].set_nivel(clampi(int(vn[i]), 1, Game.TREINO_VIGIAS.size()))
	var moch: Dictionary = data.get("mochila", {})
	var minha := Game.mochila(player)
	minha.clear()
	for k in moch:
		if int(moch[k]) > 0:
			minha[k] = int(moch[k])
	var alf: Dictionary = data.get("alforje", {})
	var na_montaria := Game.alforje(player)
	na_montaria.clear()
	for k in alf:
		if int(alf[k]) > 0:
			na_montaria[k] = int(alf[k])
	if not bool(data.get("montarias_conta", false)):
		_material_que_faltou()
	for c in data.get("construcoes", []):
		var s = StructureScript.new()
		s.kind = c["tipo"]
		s.main = self
		s.nivel_torre = clampi(int(c.get("nivel", data.get("torres", 1))), 1, Game.TORRES.size())
		s.bonus_dono = Dictionary(c.get("bonus", {})).duplicate()
		s.de_bolso = bool(c.get("bolso", false))
		s.conta_dono = String(c.get("conta", ""))
		if s.kind == "torre":
			s.definir_municao(String(c.get("municao", "")), int(c.get("tiros", 0)))
		add_child(s)
		s.global_position = Vector3(float(c["x"]), 0, float(c["z"]))
		s.rotation.y = float(c["rot"])
		if not c["tipo"] in ["armadilha", "laco"]:
			s.health = minf(float(c["vida"]), s.max_health)
	ruinas.retomar()
	var bs: Array = data.get("baus", [])
	for i in mini(chests.size(), bs.size()):
		chests[i].set_aberto(bool(bs[i]))
	convidados_guardados = Dictionary(data.get("convidados", {}))
	if bool(data.get("meio", false)):
		_aplicar_meio(data)
	var do_dia = str_to_var(String(data.get("do_dia", "{}")))
	if do_dia is Dictionary:
		if do_dia.has("caravana"):
			caravana.restaurar(do_dia["caravana"])
		masmorra.restaurar(Dictionary(do_dia.get("fenda", {})))
		resgates.restaurar(Dictionary(do_dia.get("perdido", {})))
		ruina_andante.restaurar(Dictionary(do_dia.get("ruina_andante", {})))
	_update_caravan()
	_voltar_atacantes(data.get("inimigos", []))
	_contar_ataque()
	fogos.pular()
	abrigo.pular()


# ---------------------------------------------------------------- salvar no meio da temporada

## Os monstros que atacam a vila, para o salvamento: [tipo, x, z, vida].
func foto_atacantes() -> Array:
	return atacantes().map(func(e) -> Array: return [e.kind, e.global_position.x, e.global_position.z, e.health])


func _voltar_atacantes(lista: Array) -> void:
	for d in lista:
		if not (d is Array) or d.size() < 4:
			continue
		var e = _make_enemy(String(d[0]), Vector3(float(d[1]), 0.3, float(d[2])))
		if e != null:
			e.health = minf(float(d[3]), e.max_health)


## O momento exato da temporada, para continuar de onde parou (vai junto do salvamento normal).
func foto_do_meio() -> Dictionary:
	var col := {}
	if is_instance_valid(colossus) and colossus.health > 0.0:
		var e = colossus
		col = {"tipo": e.kind, "variante": e.variante, "vida": e.health, "x": e.global_position.x, "z": e.global_position.z, "fase": int(e.fase), "escudo": int(e.shield), "ninho": ninho_atual,
			"concha": e.shell_hp, "divisoes": int(e.splits_done), "ancoras": e.foto_ancoras()}
	return {
		"meio": true,
		"fase": phase_left,
		"dura": [duracao_dia(), NIGHT_LENGTH],
		"noite": is_night,
		"pos": _lugar_para_salvar(),
		"levas": levas.duplicate(true),
		"leva_atual": leva_atual,
		"fila": spawn_queue,
		"colosso": col,
		"prova": mascotes.prova,
		"eco": player.blessing_day == day,
		"refeicao": [player.refeicao, player.refeicao_left],
		# o pedido tem Vector3 dentro, que o JSON viraria texto: vai como var_to_str
		"missao": var_to_str(missoes.foto()),
	}


## Onde o jogador volta ao continuar. Quem salva dentro da Fenda ou de uma Arena (que ficam embaixo do mapa) volta na porta dela.
func _lugar_para_salvar() -> Array:
	var p: Vector3 = player.global_position
	if masmorra.dentro(p):
		var terra: String = exploracao.terra_da_arena(p)
		if terra != "" and exploracao.terras[terra].has("portal"):
			var portal: Node3D = exploracao.terras[terra]["portal"]
			p = portal.global_position + portal.global_transform.basis.z * 3.0
		else:
			p = masmorra.entrada_pos + (Vector3.ZERO - masmorra.entrada_pos).normalized() * 2.5
	else:
		p = travessia.lugar_para_salvar(player)
	return [p.x, p.z]


func _aplicar_meio(data: Dictionary) -> void:
	is_night = bool(data.get("noite", false))
	# salvamento de quando o dia e a noite tinham outra duração (sem "dura": 4 min e 1 min 30 s): continua na mesma hora
	var dura: Array = data.get("dura", [240.0, 90.0])
	var estica: float = (NIGHT_LENGTH if is_night else duracao_dia()) / maxf(float(dura[1 if is_night else 0]), 1.0)
	phase_left = float(data.get("fase", phase_left / estica)) * estica
	mascotes.prova = String(data.get("prova", ""))
	var pos: Array = data.get("pos", [])
	if pos.size() == 2:
		player.global_position = Vector3(float(pos[0]), 1.0, float(pos[1]))
		camera.global_position = player.global_position + CAMERA_OFFSET
	if bool(data.get("eco", false)):
		blessing_day = day
		player.blessing_day = day
	var comida: Array = data.get("refeicao", ["", 0.0])
	if pesca.RECEITAS.has(String(comida[0])):
		player.refeicao = String(comida[0])
		player.refeicao_left = float(comida[1])
		player.apply_loadout()
	# continua com a vida que tinha (quem salvou caído volta de pé e inteiro, como num renascimento)
	var v := float(data.get("vida", 0.0))
	if v > 0.0:
		player.health = minf(v, player.max_health)
	var m = data.get("missao", {})
	if m is String:
		m = str_to_var(m)
	if m is Dictionary and not m.is_empty():
		missoes.aplicar_rede(m)
	if not is_night:
		return
	avancar_nevoa(raio_nevoa_no_dia(day + 1))
	resgates.sumir()
	levas = Array(data.get("levas", [])).map(func(lv): return [float(lv[0]) * estica] + Array(lv).slice(1))
	leva_atual = int(data.get("leva_atual", 0))
	spawn_queue = int(data.get("fila", 0))
	spawn_timer = 1.0
	var col: Dictionary = data.get("colosso", {})
	if not col.is_empty():
		_spawn_boss(String(col["tipo"]), int(col.get("ninho", -1)), String(col.get("variante", "?")))
		var b = colossus
		var onde := Vector3(float(col["x"]), 0.3, float(col["z"]))
		b.global_position = onde
		b.health = minf(float(col["vida"]), b.max_health)
		b.retomar(col)
		# pula os pontos do caminho que ele já passou
		while b.rota.size() > 1 and Util.flat_dist(b.rota[0], bell.global_position) > Util.flat_dist(onde, bell.global_position):
			b.rota.pop_front()
	Fx.play("noite", -6.0, 0.0)


## Salvamento automático no meio da temporada (de tempos em tempos e ao fechar o jogo).
var _auto_salvar := 90.0
func _salvar_meio_se_der() -> bool:
	if montando or Rede.cliente() or desafio.ativo or preparo or state != "playing":
		return false
	Save.save_season(self, true)
	return true


## Sair do jogo pela pausa: salva como o X da janela. Só pergunta quando a partida andando não tem como ser salva.
func _sair_do_jogo() -> void:
	if _salvar_meio_se_der() or state != "playing" or not (Rede.cliente() or desafio.ativo):
		fechar_jogo()
		return
	menu.open("Sair do jogo?", "A partida continua com o grupo. Para voltar, entre de novo com o convite." if Rede.cliente() \
		else "O Desafio da Semana não fica salvo: esta tentativa termina aqui.",
		[_opt("Voltar", true, _open_pause), _opt("Sair do jogo", true, fechar_jogo)])


func _salvar_e_sair() -> void:
	if _salvar_meio_se_der():
		Game.recado_lobby = "Temporada salva no dia %d. Para seguir, escolha \"Continuar\"." % day
	_ao_lobby()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		# fechar a janela salva antes de sair (o fechamento automático fica desligado no _ready)
		_salvar_meio_se_der()
		fechar_jogo()


var _fechando := false
## Some da tela na hora e sai um instante depois, com tudo parado: fechada enquanto a placa de vídeo ainda montava o
## shader de um efeito novo, a Godot podia travar com a janela aberta. Pedir de novo sai na hora.
func fechar_jogo() -> void:
	if not _fechando:
		_fechando = true
		get_tree().paused = true
		get_window().mode = Window.MODE_MINIMIZED
		await get_tree().create_timer(0.8, true, false, true).timeout
	get_tree().quit()


## Renome: o nível da conta. Mostra o título, o que falta para o próximo e o que o renome libera.
func _open_memories(voltar: Callable = _open_title) -> void:
	var acc: Dictionary = Save.account
	var ren := Save.renome()
	var nv := Save.nivel_renome()
	var text := "Renome %d: %s  ·  temporadas: %d  ·  vitórias: %d  ·  melhor noite: %d" % [
		ren, Save.titulo_renome(), int(acc["temporadas"]), int(acc["vitorias"]), int(acc["melhor_noite"])]
	if nv < Save.RENOME.size():
		var prox: Dictionary = Save.RENOME[nv]
		if prox["enfeite"] == "":
			text += "\nPróximo título: %s com renome %d." % [prox["titulo"], int(prox["renome"])]
		else:
			text += "\nPróximo título: %s com renome %d (enfeite na vila: %s)." % [prox["titulo"], int(prox["renome"]), prox["enfeite"]]
	var b := ProgressaoScript.barra_renome()
	text += "\nXP para o renome %d: %d de %d. O renome sobe com todo o XP que você ganha, em qualquer partida e com qualquer classe; nunca se perde." % [ren + 1, b.x, b.y]
	var options: Array = []
	for u in Save.UNLOCKS:
		var id: String = u["id"]
		if not Save.is_unlocked(id):
			options.append(_opt("%s  ·  renome %d" % [u["nome"], int(u["custo"])], false, Callable()))
		elif u["tipo"] == "mod":
			var on: bool = id in acc["mods_ativos"]
			options.append(_opt("%s  ·  %s" % [u["nome"], "ligado" if on else "desligado"], true, _toggle_mod.bind(id)))
		elif u["tipo"] == "cor":
			var using: bool = acc.get("cor", "") == id
			options.append(_opt("%s  ·  %s" % [u["nome"], "em uso" if using else "usar"], true, _pick_color.bind(id)))
	for id in Game.ITENS_INICIAIS:
		var it: Dictionary = Game.ITENS_INICIAIS[id]
		if int(it["renome"]) > 0:
			var livre: bool = ren >= int(it["renome"])
			options.append(_opt("Item inicial: %s  ·  %s" % [it["nome"], "liberado" if livre else "renome %d" % int(it["renome"])], false, Callable()))
	options.append(_opt("Voltar", true, voltar))
	_memorias_voltar = voltar
	menu.open("Renome", text, options, false)


var _memorias_voltar: Callable = Callable()


func _toggle_mod(id: String) -> void:
	Save.toggle_mod(id)
	_open_memories(_memorias_voltar if _memorias_voltar.is_valid() else _open_title)


func _pick_color(id: String) -> void:
	Save.account["cor"] = "" if Save.account.get("cor", "") == id else id
	Save.save_account()
	_apply_cosmetic()
	_open_memories(_memorias_voltar if _memorias_voltar.is_valid() else _open_title)


# ---------------------------------------------------------------- personagens (Ilda, Tobias, Voz do Poço)

## A Caravana do Sal chega de barca a cada dois dias, dorme na vila e vai embora na manhã seguinte (caravana.gd).
func _update_caravan() -> void:
	if Rede.cliente():
		return  # o convidado recebe a caravana na fotografia
	caravana.atualizar(day % 2 == 0 and not guiada.adiar("caravana") or evento == "caravana")


## Mensagem para todos os jogadores (mesmo quando a ação veio de um convidado).
## Um portão caiu (anfitrião): todo mundo fica sabendo e os mercadores pegam as armas.
func portao_caiu(g) -> void:
	var quem: Array = []
	for n in defesa.lutadores():
		quem.append(n.npc_name().trim_prefix("Dona ").split(" ")[0])
	var texto := "%s desabou!" % g.nome
	if not quem.is_empty():
		if quem.size() == 1:
			texto += " %s pega as armas." % quem[0]
		else:
			texto += " %s e %s pegam as armas." % [", ".join(quem.slice(0, quem.size() - 1)), quem[-1]]
	aviso_para_todos(texto, false)
	Fx.shake(0.3)


func aviso_para_todos(texto: String, grande: bool, duracao: float = 6.0) -> void:
	var d: Callable = hud.desvio
	hud.desvio = Callable()
	if grande:
		hud.show_message(texto, duracao)
	else:
		hud.toast(texto)
	hud.desvio = d
	if Rede.host():
		Rede.a_todos(&"aviso", [texto, grande, duracao])


# ---------------------------------------------------------------- mochila, inventário e Baú da Vila

## Inventário (I) deste jogador.
func abrir_inventario() -> void:
	if state != "playing" or menu.is_open:
		return
	inventario.abrir("inventario")


## E no Baú da Vila. Para um convidado, o anfitrião manda abrir a tela na casa dele.
func abrir_bau_vila(who) -> void:
	if who != null and who != player and who.get("remoto") == true:
		if Rede.host():
			Rede.abrir_tela.rpc_id(int(who.peer_id), "bau")
		return
	inventario.abrir("bau")


func fechar_telas() -> void:
	Game.capturando = ""  # a espera da tecla nova (Opções) fecha junto: senão o clique seguinte virava a tecla
	inventario.fechar()
	menu.close()


## Anfitrião ou solo: guardar ou pegar no Baú da Vila, por `who` (o convidado manda pela rede).
func operar_bau(who, op: String, k: String, qtd: int) -> void:
	var n := 0
	match op:
		"guardar", "guardar_da_montaria":
			n = Game.guardar(who, k, qtd, op == "guardar_da_montaria")
			if n <= 0 and int(Game.carregado(who).get(k, 0)) > 0:
				hud.toast("O baú está cheio de tipos diferentes (%d quadradinhos)." % Game.BAU_ESPACOS)
		"retirar":
			n = Game.retirar(who, k, qtd)
			if n <= 0 and int(Game.stock.get(k, 0)) > 0:
				hud.toast("A mochila não tem espaço para %s." % Game.NOMES_ESTOQUE.get(k, k))
		"guardar_tudo":
			n = Game.guardar_tudo(who)
			hud.toast("Guardou %d no baú." % n if n > 0 else "A mochila já está vazia.")
	if n > 0:
		Fx.play_em("bau", bau_vila.global_position + Vector3(0, 0.8, 0), -10.0, 0.1)


## Anfitrião ou solo: passar um material da mochila para a bolsa da montaria (`para` = "montaria") ou de volta ("mochila").
func operar_bolsa(who, para: String, k: String, qtd: int) -> void:
	if not para in ["montaria", "mochila"]:
		return
	var n := Game.passar(who, para, k, qtd)
	if n > 0:
		Fx.play_em("bau", who.global_position + Vector3(0, 0.8, 0), -14.0, 0.15)
	elif para == "montaria" and Game.espacos_alforje(who) > 0 and int(Game.mochila(who).get(k, 0)) > 0:
		hud.toast("A bolsa da montaria está cheia.")
	elif para == "mochila" and int(Game.alforje(who).get(k, 0)) > 0:
		hud.toast("A mochila não tem espaço para %s." % Game.NOMES_ESTOQUE.get(k, k))


## A mochila de `quem` encheu: o resto ficou no chão. Aviso só de vez em quando.
func aviso_mochila_cheia(quem, kind: String) -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	if agora - float(quem.get_meta("aviso_cheia", -10.0)) < 6.0:
		return
	quem.set_meta("aviso_cheia", agora)
	var texto := "Mochila cheia de %s: o resto ficou no chão. Guarde no Baú da Vila." % Game.NOMES_ESTOQUE.get(kind, kind)
	if quem == player:
		hud.toast(texto)
	elif quem.get("remoto") == true and Rede.host():
		Rede.aviso.rpc_id(int(quem.peer_id), texto, false, 3.0)


func _talk(npc) -> void:
	match npc.kind:
		"ilda":
			_talk_ilda()
		"tobias":
			if caravana.estado in ["saindo", "mar"]:
				menu.open("Tobias Quatro-Pés", "\"Já fechei a carga, freguês. A maré não espera ninguém. Daqui a pouco eu volto.\"", [_opt("Boa viagem, Tobias.", true, Callable())])
			elif caravana.estado != "chegou":
				menu.open("Tobias Quatro-Pés", "\"Aqui não, freguês! Me leve até a vila primeiro, longe desses Enfumados. Lá a gente negocia.\"", [_opt("Vamos, eu cuido de você.", true, Callable())])
			else:
				_open_caravan()
		"voz":
			_talk_voz()
		"ivo":
			_open_forge(ator(), "arma")
		"nena":
			_open_forge(ator(), "armadura")
		"pipa":
			_talk_pipa()
		"quadro":
			_open_memories(Callable())


const DICAS_PIPA := [
	"De dia, junte madeira, pedra e sal-cristal pelos biomas em volta da vila. Baús espalhados guardam surpresas.",
	"À noite os Enfumados sobem da névoa. Muros e torres-brasa perto dos portões ajudam muito.",
	"Portão sem vida desaba inteiro, com o muro do lado. E os Enfumados que sobram da noite continuam atacando de dia, até o último cair!",
	"Quando um colosso surge num ninho, o minimapa mostra onde. Dá para enfrentá-lo no caminho, antes que chegue ao sino.",
	"Colossos derrubados soltam fragmentos do Sino-Mãe e, às vezes, armas lendárias.",
	"A sua classe vale para a partida inteira, e toda partida começa no nível 1. Suba de nível e escolha as habilidades na árvore.",
	"Os vigias da muralha ficam mais fortes se você pagar o treino deles.",
	"Os portões abrem de manhã e os vigias os fecham quando anoitece. Vigia veterano patrulha até a ponte, e o Guarda do Sino ronda os muros por fora.",
	"No coop, misture classes: uma prepara o Enfumado e outra aproveita. Pergunte pelos combos!",
	"Na beira dos lagos há pontos de pesca. Peixe da névoa vira banquete na Fogueira da Vila, e o grupo todo ganha bônus!",
	"A Geleira do Vento gela e o Campo de Cinzas queima: sem traje, você perde vida lá. O Carapaçu deixa escamas e o Tecelão deixa fios, e o Ivo forja os trajes.",
	"Nas regiões de fora vivem montarias (Brasalisco, Corcel-Raiz, Cascudo e Draco) e companheiros. Dê um petisco e aguente firme na sela até ele confiar em você; depois, é só montar com {montar}! Ela fica na sua conta, e a bolsa dela leva o que pesaria em você.",
	"Mochila pesada longe de casa? {buscar} manda o seu pet levar o que mais pesa ao Baú da Vila. E cada pet ajuda de um jeito quando está com você: veja qual no lobby, em Personagem.",
]


func _talk_pipa() -> void:
	var text := "\"Oi! Sou a Pipa, aprendiz da Mestra Ilda.\"\n\nDica: %s" % DICAS_PIPA[rng.randi_range(0, DICAS_PIPA.size() - 1)]
	var options: Array = []
	if not preparo and ator() == player:
		if tutorial.ativo():
			options.append(_opt("Parar a aula dos controles", true, tutorial.concluir))
		elif not is_night:
			options.append(_opt("Me mostre os controles", true, tutorial.comecar))
		if day == 1 and not Rede.cliente() and not guiada.ativa and not desafio.ativo and not sem_fim:
			options.append(_opt("Me guie nesta temporada, como na primeira vez", true, _pedir_guia))
	options.append(_opt("Combos entre classes  →", true, _combos_pipa))
	options.append(_opt("Valeu, Pipa!", true, Callable()))
	menu.open("Pipa Faísca", text, options)


func _combos_pipa() -> void:
	var options: Array = []
	for id in Game.COMBOS:
		var c: Dictionary = Game.COMBOS[id]
		var o := _opt("%s: %s" % [c["nome"], c["desc"]], false, Callable())
		o.merge({"nome": c["nome"], "forma": "quadro", "imagem": "arvore/galho_" + String(c["quem"]), "selo": "saber", "estado": "x" + String.num(float(c["mult"]), 2).trim_suffix(".0").replace(".", ","),
			"ficha": {"titulo": c["nome"], "tipo": "Quem fecha o combo: %s" % Game.OFICIOS[c["quem"]]["nome"], "texto": [["Como fazer", c["desc"]]],
				"nota": "Cada combo também rende +1 brasa."}})
		options.append(o)
	options.append(_opt("Voltar", true, _talk_pipa))
	menu.open("Combos entre classes", "\"Uma classe prepara, outra aproveita. Junte o grupo e tente!\"", options)


## Enfeites da vila conforme o renome da conta (ver Save.RENOME).
func _enfeitar_vila(nivel: int) -> void:
	if nivel >= 2:
		for i in 8:
			var a := TAU * i / 8.0 + 0.2
			var base := Vector3(cos(a), 0, sin(a)) * 10.0
			# estandartes do Tripo (antes eram um pau e uma placa lisa)
			Tripo.peca(self, "pr_estandarte", 2.6, base, -a)
	if nivel >= 3:
		# na beira das ruas dos portões, longe do que tem lugar fixo
		for graus in [33.0, 147.0, 213.0, 237.0, 303.0, 327.0]:
			var a := deg_to_rad(graus)
			var base := Vector3(cos(a), 0, sin(a)) * 12.5
			# poste de madeira com lanterna pendurada (kit do Meshy), virado para o Sino
			Tripo.peca(self, "kit_poste_lanterna", 2.5, base, -a - PI / 2.0)
			var luz := OmniLight3D.new()
			luz.light_color = Color(1.0, 0.7, 0.35)
			luz.omni_range = 5.0
			luz.light_energy = 0.8
			add_child(luz)
			luz.position = base + Vector3(0, 2.1, 0)
			Iluminacao.fogo(luz)
	if nivel >= 4:
		for ar in AREAS:
			var a := deg_to_rad(float(ar["angulo"]))
			var dir := Vector3(cos(a), 0, sin(a))
			var lado := Vector3(-dir.z, 0, dir.x)
			for s in [-1.0, 1.0]:
				var base: Vector3 = dir * (MURO_RAIO - 2.0) + lado * 7.3 * s
				Tripo.peca(self, "pr_estandarte", 4.0, base, Util.yaw_for(dir))


## Começo do Dia 1 na primeira temporada da conta: a Pipa se oferece para mostrar os controles.
func _oferecer_tutorial() -> void:
	if bool(Save.account.get("tutorial", false)) or state != "playing" or preparo or day != 1 or desafio.ativo:
		return
	hud.show_message("", 0.01)  # a mensagem do Dia 1 ficaria por cima do menu
	var options: Array = [_opt("Sim, me mostre os controles", true, tutorial.comecar)]
	if not Rede.cliente():
		options.append(_opt("Pule os controles e só me guie", true, tutorial.concluir))
	options.append(_opt("Já sei jogar, sem guia", true, _sem_guia))
	menu.open("Pipa Faísca", "\"Primeira vez em Vaurel? Posso te mostrar os controles, leva um minutinho e o dia espera. Depois eu vou dizendo o que fazer, uma coisa de cada vez.\"", options)


## Quem já conhece o jogo: nem tutorial nem temporada guiada.
func _sem_guia() -> void:
	guiada.terminar()
	Save.account["guiada_feita"] = true
	tutorial.concluir()


## Pedido na Pipa no Dia 1: esta temporada passa a ser guiada, como a primeira.
func _pedir_guia() -> void:
	Save.account["guiada_feita"] = false
	Save.save_account()
	guiada.iniciar()
	hud.toast("Pipa: Combinado! Siga o objetivo no canto da tela.", 4.5)


func _talk_ilda() -> void:
	# ilda_heard guarda quantos fragmentos ela já comentou (-1 = nunca conversou).
	var text: String
	if ilda_heard < 0:
		text = Dialogos.ILDA["inicio"]
	elif Game.fragments > ilda_heard:
		text = Dialogos.ILDA[mini(Game.fragments, 4)]
	else:
		text = Dialogos.ILDA_EXTRA[rng.randi_range(0, Dialogos.ILDA_EXTRA.size() - 1)]
		if text == Dialogos.ILDA_CARAVANA and not caravana.liberada():
			text = Dialogos.ILDA_SEM_BARCA
	ilda_heard = Game.fragments
	if not text.begins_with("\""):
		text = "\"%s\"" % text
	menu.open("Mestra Ilda Ferroa", text, [_opt("Até mais, Mestra.", true, Callable())])


func _talk_voz() -> void:
	var key := 5 if state == "won" else mini(Game.fragments, 4)
	var text: String = "\"%s\"" % Dialogos.VOZ[key]
	var options: Array = []
	var ja: bool = ator().blessing_day == day
	var eco := {"nome": "Bênção do Eco", "verbo": "Pedir a bênção", "estado": "uma por dia, de graça",
		"ficha": {"titulo": "Bênção do Eco", "tipo": "Vale só para você, até o amanhecer", "stats": [["Dano", "+25%", null, false, ""]],
			"nota": "Peça de novo a cada dia."}}
	if ja:
		eco.merge({"estado": "ativa até o amanhecer", "selo": "uso"}, true)
	options.append(_cartao("Pedir a bênção do Eco (+25% de dano até o amanhecer)" if not ja else "Você já recebeu a bênção hoje.", not ja, _bless if not ja else Callable(), "arvore/andarilho_o5", eco))
	options.append(_opt("Ir embora", true, Callable()))
	menu.open("A Voz do Poço", text, options)


func _bless() -> void:
	blessing_day = day
	ator().blessing_day = day
	Fx.play("sal")
	hud.toast("O eco sussurra seu nome. Seus golpes ficam mais fortes até o amanhecer.")


func _open_caravan(greet: bool = true) -> void:
	var text := ""
	if greet:
		text = "\"%s\"" % Dialogos.TOBIAS[rng.randi_range(0, Dialogos.TOBIAS.size() - 1)]
	var options: Array = []
	for i in caravana.ofertas.size():
		options.append(_opcao_rara(ator(), i))
	options.append(pistas.opcao())
	for t in Dialogos.TRADES:
		var o_t := opcao_troca("Troca com o Tobias", t[0], t[1], _trade.bind(t[0], t[1]))
		o_t["grupo"] = "Trocas"
		options.append(o_t)
	var c: Array = Dialogos.CONTRACT
	var o_ct: Dictionary
	if not contract_done:
		o_ct = opcao_troca("Só um por visita do Tobias.", c[0], c[1], _trade.bind(c[0], c[1], true))
		o_ct["label"] = "Contrato: entregar %s e receber %s" % [Game.cost_str(c[0]), Game.cost_str(c[1])]
		o_ct["nome"] = "Contrato da Caravana"
		o_ct["ficha"]["titulo"] = "Contrato da Caravana"
		o_ct["verbo"] = "Entregar"
		o_ct["imagem"] = "mapa"
	else:
		o_ct = _cartao("Contrato desta visita já cumprido", false, Callable(), "mapa", {"nome": "Contrato da Caravana", "estado": "cumprido", "selo": "feito",
			"ficha": {"titulo": "Contrato da Caravana", "tipo": "Contrato desta visita já cumprido"}})
	o_ct["grupo"] = "Contrato"
	o_ct["grupo_nota"] = "um por visita"
	options.append(o_ct)
	options.append(_opt("Até a próxima, Tobias.", true, Callable()))
	menu.open("Caravana do Sal", text, options)


## Uma das raridades que o Tobias trouxe nesta visita: a arma ou armadura com a ficha dela, ou o Sal Antigo do Sino.
func _opcao_rara(who, i: int) -> Dictionary:
	var oferta: Dictionary = caravana.ofertas[i]
	var id := String(oferta["id"])
	var nome: String = caravana.nome_oferta(oferta)
	var o := _opt("Raro: %s  ·  %s" % [nome, Game.cost_str(oferta["custo"])], Game.can_pay(oferta["custo"]), caravana.comprar.bind(who, i), Equipamento.COR_RARIDADE["raro"])
	if String(oferta["tipo"]) == "sino":
		o["forma"] = "quadro"
		o["imagem"] = "sal"
		o["ficha"] = {"titulo": nome, "tipo": "Cura o Sino-Brasa", "stats": [["Vida do Sino", minf(bell.health + 200.0, bell.max_health), float(bell.health), false, "", float(bell.max_health)]]}
	elif Game.WEAPONS.has(id):
		_ficha_arma(o, who, id, oficinas["ivo"])
	else:
		_ficha_armadura(o, who, id, oficinas["nena"])
	var f: Dictionary = o["ficha"]
	f.erase("aviso")
	f.erase("nota")
	o.erase("selo")
	o["estado"] = "raro"
	if String(oferta["tipo"]) == "receita":
		var arma := Game.WEAPONS.has(id)
		var nivel := int((Game.WEAPONS if arma else Game.ARMORS)[id].get("oficina", 1))
		o["estado"] = "receita"
		f["nota"] = "É só a receita: com ela, %s." % ("o Ivo passa a forjar esta arma na forja nível %d" if arma else "a Nena passa a costurar esta armadura no curtume nível %d") % nivel
	if caravana._ja_tem(who, oferta):
		o["enabled"] = false
		o["selo"] = "livre"
		o["estado"] = "já é seu"
	else:
		o["custo"] = oferta["custo"]
	o["nome"] = "★ %s" % nome
	o["verbo"] = "Comprar"
	o["grupo"] = "Raridades desta visita"
	return o


## Troca de um material por outro (Tobias e Dona Fia): o cartão mostra o que se entrega e o que se recebe, e a ficha,
## como fica o estoque.
func opcao_troca(titulo: String, paga: Dictionary, recebe: Dictionary, acao: Callable) -> Dictionary:
	var ganho := Game.cost_str(recebe)
	var pode := Game.can_pay(paga)
	var o := _opt("Trocar %s por %s" % [Game.cost_str(paga), ganho], pode, acao, Color.WHITE, icone_de(recebe))
	var stats: Array = []
	if pode:
		for lado in [[recebe, 1], [paga, -1]]:
			for k in lado[0]:
				var tem := Game.total(k)
				stats.append([Game.nome_material(k), tem + int(lado[0][k]) * int(lado[1]), tem, false, ""])
	o.merge({"nome": "Receber %s" % ganho, "forma": "troca", "custo": paga, "recebe": recebe, "verbo": "Trocar",
		"ficha": {"titulo": "Receber %s" % ganho, "tipo": titulo, "stats": stats, "nota": "É o que fica no estoque depois da troca." if pode else ""}})
	return o


func _trade(give: Dictionary, get_: Dictionary, is_contract: bool = false) -> void:
	if not Game.pay_cost(give):
		hud.toast("Falta material.")
		return
	for k in get_:
		Game.add(k, int(get_[k]))
	if is_contract:
		contract_done = true
	Fx.play("bau")
	hud.toast("Negócio fechado: %s." % Game.cost_str(get_))
	_open_caravan(false)


# ---------------------------------------------------------------- muralha, vigias e começo da partida

## Muralha em volta da vila, com um portão onde sai cada trilha, duas bases de torre
## ao lado de cada portão e um vigia em cada um.
func _build_walls() -> void:
	var portoes: Array[float] = []
	for ar in AREAS:
		portoes.append(deg_to_rad(float(ar["angulo"])))
	# trechos inteiros até fechar a volta (sem isso sobrava um vão de 1 m no lado leste)
	var passo := TAU / roundi(TAU * MURO_RAIO / MuralhaScript.LARGURA)
	var a := 0.0
	var trecho := 0
	var seg := 0
	while a < TAU - passo * 0.5:
		var meio := a + passo * 0.5
		var no_portao := false
		var perto_portao := false
		for g in portoes:
			var dist_portao := absf(angle_difference(meio, g)) * MURO_RAIO
			if dist_portao < PORTAO_MEIO:
				no_portao = true
			if dist_portao < PORTAO_MEIO + 4.0:
				perto_portao = true
		# entre dois portões há uma torreta com braseiro (vila_arte._torres_da_muralha): ali não vai pilar
		var na_torreta := portoes.any(func(g): return absf(angle_difference(meio, g + PI / 4.0)) * MURO_RAIO < 3.0)
		seg += 1
		if not perto_portao and not na_torreta and seg % 6 == 0:
			# pilar de pedra com braseiro (Tripo) a cada seis trechos, longe dos portões
			var pil := Node3D.new()
			add_child(pil)
			var dp := Vector3(cos(meio), 0, sin(meio))
			pil.global_position = dp * MURO_RAIO
			pil.rotation.y = Util.yaw_for(dp)
			pil.set_meta("fogo_vila", true)
			Tripo.objeto(pil, "vil_muro_pilar", Vector3(1.9, 3.6, 1.5), PI)
			# o cesto de ferro fica num dos ombros do pilar, não no meio (medido na malha)
			Fx.embers(pil, Vector3(0.55, 3.6, 0.03), 0.25, 5)
			Fx.fogo(pil, Vector3(0.55, 3.32, 0.03), 0.75)
		if not no_portao:
			var m = MuralhaScript.new()
			m.main = self
			m.braseiro = trecho % 4 == 2
			trecho += 1
			add_child(m)
			var dir := Vector3(cos(meio), 0, sin(meio))
			m.global_position = dir * MURO_RAIO
			m.rotation.y = Util.yaw_for(dir)
		a += passo
	var i := 0
	for g in portoes:
		var dir := Vector3(cos(g), 0, sin(g))
		var lado := dir.cross(Vector3.UP)
		# o portão: segura os Enfumados (só eles batem nele) e abre para quem é da vila
		var pt = MuralhaScript.new()
		pt.main = self
		pt.portao = true
		pt.dir = dir
		pt.nome = PORTOES_NOMES[i]
		add_child(pt)
		pt.global_position = dir * MURO_RAIO
		pt.rotation.y = Util.yaw_for(dir)
		for sinal in [-1.0, 1.0]:
			var base = StationScript.new()
			base.kind = "base_torre"
			add_child(base)
			base.global_position = lugar_base_torre(dir, sinal)
		var v = VigiaScript.new()
		v.main = self
		v.nome = VIGIAS[i][0]
		v.pele = VIGIAS[i][1]
		# ao lado do portão, para não ficar na frente de quem vai abrir ou melhorar o portão
		v.post = dir * (MURO_RAIO - 4.0) + lado * (PORTAO_MEIO - 0.4)
		add_child(v)
		v.global_position = v.post + Vector3(0, 0.5, 0)
		i += 1


## Base de torre do portão de direção `dir`, de um lado (-1) ou do outro (1).
func lugar_base_torre(dir: Vector3, sinal: float) -> Vector3:
	return dir * (MURO_RAIO - BASE_TORRE.x) + dir.cross(Vector3.UP) * sinal * BASE_TORRE.y


## Trechos da muralha (os portões sobem cada um sozinho, com V).
func _set_muralha(n: int) -> void:
	n = clampi(n, 1, Game.MURALHA.size())
	var subiu := n > muralha_nivel
	muralha_nivel = n
	if subiu:
		_luz_na_muralha()
	for m in get_tree().get_nodes_in_group("muralha"):
		if not m.portao:
			# o trecho que tombou com a portaria só volta de pé junto com ela
			m.set_level(muralha_nivel, not m.tombado)
	_niveis_nas_obras()


## A luz do sino corre a muralha toda e fecha a volta no trecho mais perto do jogador: ela subiu de nível ou foi consertada.
func _luz_na_muralha(conserto: bool = false) -> void:
	if Obra.em_jogo(self):
		var p: Vector3 = player.global_position if is_instance_valid(player) else Vector3.BACK
		Obra.volta_na_muralha(self, Vector3.ZERO, MURO_RAIO, MuralhaScript.MURO_TAM[muralha_nivel - 1].y, atan2(p.z, p.x), conserto)


## Põe todas as torres no nível `n` (testes e salvamentos antigos). No jogo, cada torre sobe com V.
func set_torres(n: int) -> void:
	torres_nivel = clampi(n, 1, Game.TORRES.size())
	for s in get_tree().get_nodes_in_group("structures"):
		if s.kind == "torre":
			s.nivel_torre = torres_nivel
	_niveis_nas_obras()


## Põe todos os portões no nível `n` (testes e salvamentos antigos).
func set_portoes(n: int) -> void:
	for g in get_tree().get_nodes_in_group("portoes"):
		if int(g.level) != n:
			g.set_level(clampi(n, 1, Game.PORTOES.size()), false)


func set_produtoras(n: int) -> void:
	produtoras_nivel = clampi(n, 1, Game.PRODUTORAS_NIVEL.size())
	_niveis_nas_obras()


func _niveis_nas_obras() -> void:
	for s in get_tree().get_nodes_in_group("structures"):
		s.aplicar_nivel()


## Cartão da Serraria e da Pedreira, que sobem juntas, na tela da muralha.
func _opcao_produtoras() -> Dictionary:
	var titulo := "Serraria e Pedreira"
	var niveis: Array = Game.PRODUTORAS_NIVEL
	var atual := produtoras_nivel
	var no_maximo := atual >= niveis.size()
	var agora: Dictionary = niveis[atual - 1]
	var novo: Dictionary = agora if no_maximo else niveis[atual]
	var ficha := {"titulo": novo["nome"], "tipo": titulo, "visual": {"obras": ["vil_serraria", "vil_pedreira"]},
		"stats": [["Cada uma rende", float(novo["qtd"]), null if no_maximo else float(agora["qtd"]), false, ""],
			["A cada", float(novo["intervalo"]), null if no_maximo else float(agora["intervalo"]), true, " s"]],
		"nota": "Cada uma só rende com um morador resgatado trabalhando nela."}
	var campos := {"nome": "%s: %s" % [titulo, novo["nome"]], "niveis": [atual, niveis.size()], "ficha": ficha}
	if no_maximo:
		campos.merge({"estado": "nível máximo", "selo": "maximo"})
		return _cartao("%s: %s (nível máximo)" % [titulo, agora["nome"]], false, Callable(), "arvore/vila_v1", campos)
	campos["verbo"] = "Melhorar"
	if colossos_para_oficina(novo) > 0:
		campos["estado"] = "após o %dº fragmento do Sino" % int(novo["colossos"])
		return _cartao("%s: %s (nível %d)  ·  depois do %dº fragmento do Sino\n      %s" % [titulo, novo["nome"], atual + 1, int(novo["colossos"]), novo["desc"]], false, Callable(), "arvore/vila_v1", campos)
	var custo := custo_vila(novo["custo"])
	campos.merge({"estado": "vai para o nível %d" % (atual + 1), "custo": custo})
	return _cartao("%s: %s (nível %d)  ·  %s\n      %s" % [titulo, novo["nome"], atual + 1, Game.cost_str(custo), novo["desc"]], Game.can_pay(custo), _melhorar_produtoras, "arvore/vila_v1", campos)


func _melhorar_produtoras(reabrir: bool = true) -> void:
	var prox: Dictionary = Game.PRODUTORAS_NIVEL[produtoras_nivel]
	if not Game.pay_cost(custo_vila(prox["custo"])):
		hud.toast("Falta material.")
		return
	set_produtoras(produtoras_nivel + 1)
	Fx.play("construir")
	aviso_para_todos("Serraria e Pedreira: %s." % prox["nome"], false)
	if reabrir:
		_open_muralha()


func _open_muralha() -> void:
	var caidos := 0
	var feridos := 0
	for m in get_tree().get_nodes_in_group("muralha"):
		if m.caido():
			caidos += 1
		elif m.health < m.max_health:
			feridos += 1
	var info: Dictionary = Game.MURALHA[muralha_nivel - 1]
	var portoes := get_tree().get_nodes_in_group("portoes")
	var text := "%s (nível %d de %d)  ·  trechos caídos: %d  ·  danificados: %d  ·  portões de pé: %d de %d." % [info["nome"], muralha_nivel, Game.MURALHA.size(), caidos, feridos,
		portoes.filter(func(g): return not g.caido()).size(), portoes.size()]
	text += "\nOs monstros só batem nos portões e nas torres. Cada portão, torre e vigia sobe sozinho: chegue perto e aperte {melhorar}."
	var vidas: Array = MuralhaScript.VIDA
	var ficha := func(k: int) -> Dictionary:
		return {"titulo": Game.MURALHA[k - 1]["nome"], "tipo": "Vale para a muralha inteira", "visual": {"obras": ["vil_muro_n%d" % k]},
			"stats": [["Vida de cada trecho", vidas[k - 1], vidas[muralha_nivel - 1] if k > muralha_nivel else null, false, "", vidas[-1]]],
			"nota": "Os muros que vocês erguem ficam mais fortes junto com a muralha."}
	var proximo := {}
	if muralha_nivel < Game.MURALHA.size():
		var prox: Dictionary = Game.MURALHA[muralha_nivel]
		var custo := custo_vila(prox["custo"])
		proximo = {"label": "Reforçar: %s (nível %d)  ·  %s" % [prox["nome"], muralha_nivel + 1, Game.cost_str(custo)], "action": _upgrade_muralha, "custo": custo, "verbo": "Reforçar"}
	var options := _degraus("Muralha", "muro", Game.MURALHA.map(func(e): return e["nome"]), muralha_nivel, proximo, ficha)
	var quebrado := caidos + feridos > 0
	var conserto := {"nome": "Consertar tudo", "verbo": "Consertar", "grupo": "Obras", "estado": "%d caídos  ·  %d danificados" % [caidos, feridos] if quebrado else "nada quebrado agora",
		"ficha": {"titulo": "Consertar tudo", "tipo": "Muralha e portões", "stats": [["Trechos caídos", caidos, null, false, ""], ["Danificados", feridos, null, false, ""]],
			"nota": "Reergue os trechos e os portões caídos e devolve a vida aos danificados."}}
	if quebrado:
		conserto["custo"] = custo_conserto()
	options.append(_cartao("Consertar tudo e reerguer trechos caídos  ·  %s" % Game.cost_str(custo_conserto()), quebrado and Game.can_pay(custo_conserto()), _repair_muralha, "arvore/vila_v3", conserto))
	options.append(_opcao_produtoras())
	options.append(_opt("Fechar", true, Callable()))
	menu.open("Muralha da vila", text, options)


func _upgrade_muralha() -> void:
	var prox: Dictionary = Game.MURALHA[muralha_nivel]
	if not Game.pay_cost(custo_vila(prox["custo"])):
		hud.toast("Falta material.")
		return
	_set_muralha(muralha_nivel + 1)
	Fx.play("construir")
	Fx.shake(0.2)
	hud.toast("A muralha agora é %s." % prox["nome"])


## Conserto da muralha e dos portões: cresce com o nível da muralha (e com os jogadores).
func custo_conserto() -> Dictionary:
	var c := {}
	for k in Game.CONSERTO_MURALHA:
		c[k] = int(Game.CONSERTO_MURALHA[k]) * muralha_nivel
	return custo_vila(c)


func e_torre(s) -> bool:
	return s != null and s.is_in_group("structures") and s.kind == "torre" and s.health > 0.0


## Torre estragada o bastante para o conserto (o mesmo limite do martelo em cima dela).
func torre_ferida(s) -> bool:
	return e_torre(s) and avisos_obras.estragado(s)


## Conserto de uma torre: conforme o nível e o quanto falta de vida (e os jogadores).
func custo_conserto_torre(s) -> Dictionary:
	var falta := clampf(1.0 - s.health / s.max_health, 0.0, 1.0)
	var c := {}
	for k in Game.CONSERTO_TORRE:
		c[k] = maxi(1, int(ceil(int(Game.CONSERTO_TORRE[k]) * s.nivel() * falta)))
	return custo_vila(c)


## O conserto na tela da torre (municao.abrir): a vida dela volta inteira.
func _consertar_torre(s) -> void:
	if not is_instance_valid(s) or s.health <= 0.0:
		hud.toast("A torre caiu.")
		return
	var custo := custo_conserto_torre(s)
	if not Game.pay_cost(custo):
		hud.toast("Falta material: %s." % Game.cost_str(custo))
		return
	s.health = s.max_health
	Fx.play("construir")
	s.mostrar_conserto()
	hud.toast("Torre consertada.")


func _repair_muralha() -> void:
	# com monstro em cima da ruína não dá para erguer a portaria em volta dele
	for g in get_tree().get_nodes_in_group("portoes"):
		var quem = g.em_cima()
		if quem != null:
			if quem.is_colossus:
				hud.toast("O colosso está em cima do portão. Afaste-o ou derrube-o antes de reerguer.")
			else:
				hud.toast("Há monstros nos escombros: %s. Derrube-os antes de reerguer." % g.nome)
			return
	if not Game.pay_cost(custo_conserto()):
		hud.toast("Falta material.")
		return
	for m in get_tree().get_nodes_in_group("muralha"):
		m.reerguer()
	_luz_na_muralha(true)
	Fx.play("construir")
	hud.toast("Muralha consertada.")


func _build_on_base(who, base) -> void:
	var dir: Vector3 = base.global_position.normalized()
	try_build("torre", base.global_position, dir, who)


## As bases somem enquanto há uma torre em cima; o terreno parado some quando a produtora é ativada.
func _refresh_bases() -> void:
	for b in get_tree().get_nodes_in_group("bases_torre"):
		var ocupada := false
		for s in get_tree().get_nodes_in_group("structures"):
			if s.kind == "torre" and Util.flat_dist(s.global_position, b.global_position) < 1.0:
				ocupada = true
				break
		b.visible = not ocupada
	for k in lotes:
		lotes[k].visible = produtora_ativa(k) == null


## O mundo está de pé e o sino ainda não tocou (ver _esperar_sala).
func _enter_preparo() -> void:
	preparo = true
	escolhidos = []


## Quanto o anfitrião espera (s) por quem ainda está montando o mundo, e quantos quadros a tela de carregamento cobre
## antes de o sino tocar (o primeiro depois da montagem dura muitos segundos).
const ESPERA_SALA := 120.0
const QUADROS_ANTES_DO_SINO := 5
var _espera_sala := 0.0
var _espera_quadros := 0

## Partida mandada pelo lobby: o sino toca sozinho assim que todos da sala estiverem no mundo. O anfitrião pode não
## esperar (Enter); quem faltar entra com a partida andando.
func _esperar_sala(delta: float) -> void:
	if Game.partida.is_empty():
		return  # cena de teste: ela é quem toca o sino
	_espera_quadros += 1
	if _espera_quadros < QUADROS_ANTES_DO_SINO:
		return
	_espera_sala += minf(delta, 0.1)
	var faltam := Rede.montando()
	if not faltam.is_empty() and _espera_sala < ESPERA_SALA and not (_espera_sala > 1.0 and Input.is_action_just_pressed("ui_accept")):
		if carregando != null:
			carregando.esperar(tr("Esperando %s...") % Rede.sala.nomes(faltam), "{ui_accept}: começar sem esperar. Quem faltar entra com a partida andando.")
		return
	if String(Game.partida["tipo"]) == "continuar":
		var dados := Dictionary(Game.partida.get("dados", {}))
		_apply_save(dados)
		for p in remotos.values():
			# quem montou o mundo antes de o sino tocar chegou quando ainda não havia bagagem guardada para devolver
			devolver_ao_convidado(p)
			progressao.alcancar(p)
		_badalar(_retomada.bind(bool(dados.get("meio", false))))
	else:
		if desafio.ativo:
			_choose_oficio(player, ProgressaoScript.oficio_escolhido(), true)
		else:
			_new_season()
		begin_season()
	if carregando != null:
		carregando.concluir()


func itens_permitidos() -> int:
	return 3 if Save.renome() >= Game.ITENS_RENOME_3 else 2


func escolher_item(id: String) -> void:
	if not preparo or escolhidos.has(id) or escolhidos.size() >= itens_permitidos():
		return
	var it: Dictionary = Game.ITENS_INICIAIS[id]
	escolhidos.append(id)
	var est: Dictionary = it.get("estoque", {})
	for k in est:
		Game.add(k, int(est[k]))
	if it.has("arma"):
		ator().equipar(it["arma"])
	if it.has("armadura"):
		ator().armor_id = it["armadura"]
		ator().apply_loadout(true)
	if it.has("muralha"):
		_set_muralha(int(it["muralha"]))


## Começa o Dia 1: o sino toca, a classe trava e a noite passa a ter hora para chegar.
func begin_season() -> void:
	preparo = false
	ProgressaoScript.travar_oficio(player.oficio)
	for p in get_tree().get_nodes_in_group("players"):
		if arma_da_classe(p):
			p.apply_loadout(true)
	phase_left = duracao_dia()
	if desafio.ativo:
		aviso_para_todos("Desafio da Semana %s\n%s" % [desafio.semana, DesafioScript.texto_regras(desafio.regras)], true)
	_badalar(_dia_1, true)
	guiada.iniciar()


func _dia_1() -> void:
	if desafio.ativo:
		return
	hud.show_message("Dia 1\nVocê chegou só com a arma da sua classe. Junte madeira e pedra, faça um machado e, quando a névoa subir, proteja o Sino-Brasa.", 6.0)
	if not cenas.em_teste():
		_oferecer_tutorial()


func _retomada(meio: bool) -> void:
	hud.show_message("%s\nTemporada retomada%s." % [texto_dia(), " de onde parou" if meio else ""], 4.0)
	municao.contar_novidade()


## O Sino-Brasa toca e a partida começa, na tela de todos ao mesmo tempo, com a câmera nele. De noite (temporada salva
## no meio) ele só toca, sem tirar a câmera de quem já está na luta. `depois` roda quando a cena acaba ou é pulada;
## `nova` diz aos convidados se é o Dia 1 de uma partida nova ou uma temporada retomada.
func _badalar(depois: Callable = Callable(), nova: bool = false) -> void:
	hud.visible = true
	Rede.a_todos(&"badalada", [day, is_night, nova])
	if is_night:
		bell.badalar()
		if depois.is_valid():
			depois.call()
		return
	cenas.tocar("badalada", depois)


## Convidado: o anfitrião tocou o sino. O dia vem junto: a foto com ele ainda não chegou, e a partida pode ser retomada.
func receber_badalada(dia: int, noite: bool, nova: bool) -> void:
	esperando_vila = true
	preparo = false
	day = dia
	is_night = noite
	if carregando != null:
		carregando.concluir()
	_badalar(_dia_1 if nova else _retomada.bind(false))


# ---------------------------------------------------------------- coop online

## Quem está agindo agora: o convidado cuja ação o anfitrião executa, ou o jogador desta tela.
func ator():
	return ator_rede if ator_rede != null else player


func anfitriao_saiu() -> void:
	Game.recado_lobby = "O anfitrião encerrou a partida."
	Rede.voltar_ao_lobby()


## Convidado: o mundo já foi montado com a semente do anfitrião.
func _entrar_como_convidado() -> void:
	hud.visible = true
	_apply_cosmetic()
	for v in get_tree().get_nodes_in_group("vigias"):
		v.set_physics_process(false)
	bell.set_physics_process(false)
	hud.ganhos.zerar({})
	# sem isto o convidado lia a montaria do anfitrião (velocidade e altura da sela) e não achava a dele no E
	player.peer_id = Rede.meu_id()
	esperando_vila = true
	pronto_na_rede = true
	Rede.pronto.rpc_id(1)
	Rede.fim_da_espera(1)
	casas.enviar_minha()
	if carregando != null:
		carregando.esperar(tr("Esperando o sino tocar..."))


func _process_convidado(delta: float) -> void:
	if queda.ativa:
		return
	var k := clampf(delta * 12.0, 0.0, 1.0)
	for id in inimigos_rede:
		var e = inimigos_rede[id]
		if not is_instance_valid(e):
			continue
		e.dano_left -= delta
		var alvo: Vector3 = e.get_meta("alvo", e.global_position)
		var antes: Vector3 = e.global_position
		e.global_position = antes.lerp(alvo, k) if antes.distance_to(alvo) < 8.0 else alvo
		var giro: float = e.get_meta("giro", e.visual.rotation.y)
		e.visual.rotation.y = lerp_angle(e.visual.rotation.y, giro, k)
		# o colosso bate andando: o golpe dele chega pelo efeito "colosso_anim" (impactos.gd)
		if e.is_colossus or not e.get_meta("atacando", false):
			var andando: bool = antes.distance_to(alvo) > 0.05
			Modelos.tocar_monstro(e.modelo, "andar" if andando else "parado")
	for v in get_tree().get_nodes_in_group("vigias"):
		v.seguir_rede(k)
		if v.dead:  # só a conta que aparece no aviso; quem levanta o vigia é o anfitrião
			v.levantar_left = maxf(0.0, v.levantar_left - delta)
	_hud_da_vez(delta)


# ---- anfitrião: convidados

func criar_remoto(id: int) -> void:
	if remotos.has(id):
		return
	var p = PlayerScript.new()
	p.main = self
	p.remoto = true
	p.peer_id = id
	add_child(p)
	p.spawn_point = Vector3(randf_range(-2.0, 2.0), 1, 7)
	p.global_position = p.spawn_point
	p.alvo_pos = p.spawn_point
	var ap: Dictionary = Rede.aparencias.get(id, {})
	p.personagem = String(ap.get("personagem", ""))
	p.vestir(String(ap.get("pele", "adventurer")), String(ap.get("cor", "")))
	p.mostrar_nome("Jogador %d" % (remotos.size() + 2))
	remotos[id] = p
	hud.toast("Um jogador entrou na partida (%d no total)." % (remotos.size() + 1))
	# o convidado manda o ofício, o nível e a árvore da conta dele (ver progressao.gd)


func remover_remoto(id: int) -> void:
	if remotos.has(id):
		pets.encerrar(id)
		var p = remotos[id]
		# quem volta recebe outro número na rede: o que ele levava fica guardado pela conta dele (devolver_ao_convidado).
		# Sem a conta, a mochila vai para o baú, senão se perde para todos
		var conta := String(p.get_meta("id_conta", "")) if is_instance_valid(p) else ""
		if conta != "":
			convidados_guardados[conta] = _bagagem_do_convidado(p)
		else:
			var mochila: Dictionary = Game.mochilas.get(id, {})
			for k in mochila:
				Game.add(String(k), int(mochila[k]))
			var alforje: Dictionary = Game.alforjes.get(id, {})
			for k in alforje:
				Game.add(String(k), int(alforje[k]))
		Game.mochilas.erase(id)
		Game.alforjes.erase(id)
		Game.alforje_espacos.erase(id)
		montarias.saiu(id)
		remotos.erase(id)
		menus_remotos.erase(id)
		casas.remover(id)
		if is_instance_valid(p):
			p.queue_free()
		hud.toast("Um jogador saiu da partida.")


## O que cada convidado que saiu levava: {conta dele: bagagem}. Vai no salvamento, com quem está na partida.
var convidados_guardados := {}


func _bagagem_do_convidado(p) -> Dictionary:
	return {"arma": p.weapon_id, "arma_b": p.arma_b, "armadura": p.armor_id, "traje": p.traje, "trajes": p.trajes.duplicate(),
		"mochila": Game.mochila(p).duplicate(), "alforje": Game.alforje(p).duplicate(),
		"bichos": montarias.para_salvar(p.peer_id), "montarias_livres": Array(montarias.livres.get(p.peer_id, [])).duplicate(),
		"r_falta": maxf(0.0, p.skill2_cd)}


func convidados_para_salvar() -> Dictionary:
	var r := convidados_guardados.duplicate(true)
	for id in remotos:
		var p = remotos[id]
		if is_instance_valid(p) and String(p.get_meta("id_conta", "")) != "":
			r[String(p.get_meta("id_conta"))] = _bagagem_do_convidado(p)
	return r


## Anfitrião: chegou um convidado que já esteve nesta partida (caiu, ou é outro dia da mesma temporada).
func devolver_ao_convidado(p) -> void:
	var conta := String(p.get_meta("id_conta", ""))
	if conta == "" or not convidados_guardados.has(conta):
		return
	var d: Dictionary = convidados_guardados[conta]
	convidados_guardados.erase(conta)
	if Game.WEAPONS.has(String(d.get("arma", ""))):
		p.weapon_id = String(d["arma"])
		p.arma_b = String(d.get("arma_b", ""))
		if not Game.WEAPONS.has(p.arma_b) or p.arma_b in ["maos", p.weapon_id]:
			p.arma_b = ""
		arma_da_classe(p)
	if Game.ARMORS.has(String(d.get("armadura", ""))):
		p.armor_id = String(d["armadura"])
	p.skill2_cd = float(d.get("r_falta", 0.0))
	p.trajes = Array(d.get("trajes", [])).filter(func(t): return Game.TRAJES.has(String(t)))
	p.traje = String(d.get("traje", "")) if p.trajes.has(String(d.get("traje", ""))) else ""
	var m := Game.mochila(p)
	var guardada: Dictionary = d.get("mochila", {})
	for k in guardada:
		if int(guardada[k]) > 0:
			m[String(k)] = int(m.get(String(k), 0)) + int(guardada[k])
	var a := Game.alforje(p)
	var no_alforje: Dictionary = d.get("alforje", {})
	for k in no_alforje:
		if int(no_alforje[k]) > 0:
			a[String(k)] = int(a.get(String(k), 0)) + int(no_alforje[k])
	montarias.livres[p.peer_id] = Array(d.get("montarias_livres", []))
	montarias.carregar_salvos(d.get("bichos", []), p)
	p.apply_loadout(true)


func mover_remoto(id: int, pos: Vector3, giro: float, frente: Vector3, anim: String, bordo: Array) -> void:
	var p = remotos.get(id)
	if p == null or not is_instance_valid(p):
		return
	if p.dead:
		if pos.y < p.alvo_pos.y and Util.flat_dist(pos, p.alvo_pos) < 3.0:
			p.alvo_pos = pos  # morreu no ar: na tela dele o corpo está caindo até o chão
		return
	p.alvo_pos = pos
	travessia.receber_bordo(p, bordo)
	p.visual.rotation.y = giro
	p.facing = frente
	p.anim_rede = anim


func acao_remota(id: int, nome: String, args: Array) -> void:
	var p = remotos.get(id)
	if p == null or not is_instance_valid(p):
		return
	_como(id, _executar_acao.bind(p, id, nome, args))


func _executar_acao(p, id: int, nome: String, args: Array) -> void:
	match nome:
		"atacar":
			var forte: bool = args.size() > 1 and bool(args[1])
			# a recarga do ataque pesado corre nos dois lados: a folga cobre o atraso da rede
			if not p.dead and p.attack_cd <= 0.22 and not (forte and p.pesado_cd > 1.5):
				p.facing = args[0]
				var golpe := String(args[2]) if args.size() > 2 else ""
				if forte:
					p.gastar_pesado(golpe.ends_with("_forte"))
				p._attack(forte, false, golpe if Combos.da_arma(p.arma_dos_golpes(), golpe) else "")
		"trocar_arma":
			p.trocar_arma()
		"rolar":
			# o convidado rolou na tela dele: aqui só fica sem levar dano pelo mesmo tempo (com folga da rede)
			p.esquiva_left = maxf(p.esquiva_left, p.ROLL_TIME + 0.15)
		"habilidade":
			if not p.dead:
				if args.size() > 0 and args[0] is Vector3:
					p.facing = args[0]
				p._use_skill()
		"acorde":
			if not p.dead and p.bardo.eh() and args.size() > 1 and args[1] is Vector3:
				p.facing = args[1]
				p.bardo.tocar(String(args[0]))
		"viu_cena":
			ordem.cena.viu(id)
		"frasco":
			p.beber_frasco()
		"buscar":
			pets.mandar(p)
		"habilidade2":
			if not p.dead and p.tem_q2() and p.skill2_cd <= 0.5:
				p.facing = args[0]
				if args.size() > 1 and args[1] is float and is_finite(args[1]):
					p.mago.mira_dist = args[1]  # onde a Conjunção do Mago cai; quem limita é ele
				p.efeito_q2()
		"progresso":
			progressao.receber_progresso(p, String(args[0]), int(args[1]), Array(args[2]), String(args[3]).left(32) if args.size() > 3 else "")
		"interagir":
			if not p.dead:
				# a posição vem junto: a foto de movimento é sem garantia e pode chegar depois do pedido
				if args.size() > 0 and args[0] is Vector3:
					p.alvo_pos = args[0]
					p.global_position = args[0]
				interact(p)
		"construir":
			if not p.dead:
				try_build(String(args[0]), args[1], args[2], p)
		"melhorar":
			if not p.dead:
				if args.size() > 0 and args[0] is Vector3:
					p.global_position = args[0]
				melhorar(p)
		"bau":
			# baú da vila: só perto dele (ou guardar tudo/pegar quando a tela foi aberta perto dele)
			if not p.dead and Util.flat_dist(p.global_position, bau_vila.global_position) < 6.0:
				operar_bau(p, String(args[0]), String(args[1]), int(args[2]))
		"bolsa":
			# entre a mochila e a bolsa da montaria, de qualquer lugar
			if not p.dead:
				operar_bolsa(p, String(args[0]), String(args[1]), int(args[2]))
		"montarias_conta":
			montarias.receber_conta(id, Array(args[0]), String(args[1]))
		"montar":
			if not p.dead:
				montarias.alternar(p)
		"trocar_montaria":
			montarias.pedir_troca(p)
		"desmontar":
			montarias.desmontar(p)
		"domou":
			montarias.fim_da_doma(p, int(args[0]), bool(args[1]))
		"pescou":
			pesca.receber(String(args[0]))
		"casa_casa", "casa_movel", "casa_recolher_movel", "casa_bau":
			casas.executar(id, nome.trim_prefix("casa_"), args)
		"casa_trazer":
			casas.trazer(id, args[0])
		"emote":
			comunicacao.difundir("emote", id, [int(args[0])])
		"arma_hab":
			if not p.dead:
				p.facing = args[1]
				PlayerScript.HabArma.usar(p, bool(args[0]))
		"reviver":
			var alvo = jogador_por_peer(int(args[0])) if int(args[0]) != 1 else player
			if alvo != null:
				reviver(p, alvo)
		"lobby_mascote":
			p.mascote = String(args[0]) if mascotes.MASCOTES.has(String(args[0])) else ""
			p.mascote_fase = clampi(int(args[1]), 0, 2)
			mascotes.receber_prontos(id, Array(args[2]))
		"lobby_titulo":
			p.titulo = String(args[0]).substr(0, 32)
			p.mostrar_nome(p.nome_lobby)
		"lobby_nome":
			p.nome_lobby = String(args[0]).strip_edges().substr(0, 18)
			if p.nome_lobby == "":
				p.nome_lobby = lobby.NOME_PADRAO
			p.mostrar_nome(p.nome_lobby)
		"ping":
			comunicacao.difundir("ping", id, [args[0]])
		"cair":
			p.global_position = p.spawn_point
			p.take_damage(25.0)
		"cair_fundo":
			p.take_damage(25.0)
		"opcao":
			var ops: Array = menus_remotos.get(id, [])
			menus_remotos.erase(id)
			var i := int(args[0])
			if i >= 0 and i < ops.size():
				var cb: Callable = ops[i]
				if cb.is_valid():
					cb.call()
		"aparencia":
			Rede.aparencias[id] = {"pele": String(args[0]), "cor": String(args[1]), "personagem": String(args[4]) if args.size() > 4 else ""}
			if args.size() > 4:
				p.personagem = String(args[4])
			p.vestir(String(args[0]), String(args[1]))
			if args.size() > 3:
				p.enfeitar(String(args[2]), String(args[3]), String(args[5]) if args.size() > 5 else "")


## Personagem do jogador `id` (1 = anfitrião ou solo) neste computador, ou null.
func jogador_por_peer(id: int):
	if id == Rede.meu_id():
		return player
	var p = remotos.get(id)
	return p if p != null and is_instance_valid(p) else null


## Executa `f` como se fosse o convidado `id`: menus e avisos vão para a tela dele.
func _como(id: int, f: Callable) -> void:
	ator_rede = remotos.get(id)
	peer_rede = id
	menu.desvio = _menu_para_rede
	hud.desvio = _aviso_para_rede
	f.call()
	menu.desvio = Callable()
	hud.desvio = Callable()
	ator_rede = null
	peer_rede = 0


func _menu_para_rede(titulo: String, texto: String, opcoes: Array, fechavel: bool) -> void:
	var acoes: Array = []
	var dados: Array = []
	for o in opcoes:
		var cb: Callable = o.get("action", Callable())
		acoes.append(cb)
		var extra := {}
		for k in MenuScript.Conversa.NA_REDE:
			if o.has(k):
				extra[k] = o[k]
		dados.append([String(o["label"]), bool(o.get("enabled", true)), o.get("cor", Color.WHITE), cb.is_valid(), String(o.get("icone", "")), extra])
	menus_remotos[peer_rede] = acoes
	Rede.mostrar_menu.rpc_id(peer_rede, titulo, texto, dados, fechavel)


func _aviso_para_rede(texto: String, grande: bool, duracao: float) -> void:
	Rede.aviso.rpc_id(peer_rede, texto, grande, duracao)


# ---- convidado: menus que o anfitrião abre

func mostrar_menu_remoto(titulo: String, texto: String, dados: Array, fechavel: bool) -> void:
	fechar_telas()  # o inventário fica na frente dos menus e taparia a votação
	var opcoes: Array = []
	for i in dados.size():
		var d: Array = dados[i]
		var acao := Callable()
		if bool(d[3]):
			acao = func(): Rede.acao.rpc_id(1, "opcao", [i])
		var o_rede := _opt(String(d[0]), bool(d[1]), acao, d[2], String(d[4]) if d.size() > 4 else "")
		if d.size() > 5:
			o_rede.merge(d[5], true)
		opcoes.append(o_rede)
	hud.visible = true
	menu.open(titulo, texto, opcoes, fechavel)
	if titulo == votacao.TITULO:
		votacao.resta = 0.0 if fechavel else votacao.TEMPO  # a que se fecha é a do resultado
		menu.abriu_sozinha()
	elif titulo == ordem.TITULO:
		ordem.resta = 0.0 if fechavel else ordem.TEMPO
		menu.abriu_sozinha()


# ---- fotografias do mundo (anfitrião → convidados)

func _foto_jogador(p) -> Array:
	var anim: String = p.anim_rede if p.remoto else p.anim_atual()
	return [p.global_position, p.visual.rotation.y, anim, p.health, p.max_health, p.dead, p.weapon_id, p.armor_id, p.oficio,
		p.pele, p.cor, p.buff_left, p.confused_left, p.slow_left, p.blessing_day, p.skill_cd, p.refeicao, p.refeicao_left,
		p.nivel, p.arvore, p.traje, p.trajes, p.nome_lobby, p.pronto_lobby, p.mascote, p.revivido_n, p.titulo, p.capa, p.pintura, p.arma_cd, p.furia, p.cancao_left, p.cantando_left, p.frasco, p.personagem, p.skill2_cd,
		p.foto_efeitos() if p.remoto else [], p.arma_b, p.arma_b_cd, p.furia_b, travessia.foto_bordo(p), pets.foto(p), p.mascote_fase, p.conjunto,
		p.suprema_cd, p.suprema_b_cd]


const ALCANCE_FOTO := 90.0


## Meio segundo de fotos: uma delas chega ao convidado mesmo que as outras se percam.
func anotar_morte(id: int) -> void:
	_mortos[id] = Time.get_ticks_msec() + 500


func foto_rapida() -> Dictionary:
	var jog := {1: _foto_jogador(player)}
	for id in remotos:
		if is_instance_valid(remotos[id]):
			jog[id] = _foto_jogador(remotos[id])
	# só os inimigos perto de algum jogador: os acampamentos do mapa todo passavam de 10 KB por foto,
	# 15 vezes por segundo, e entupiam a conexão (menus e avisos chegavam segundos depois)
	var perto_de: Array = [player.global_position]
	for id in remotos:
		if is_instance_valid(remotos[id]):
			perto_de.append(remotos[id].global_position)
	var ini: Array = []
	for e in get_tree().get_nodes_in_group("enemies") + ordem.fora_da_luta():
		var visivel: bool = e.is_colossus or e is BossScript or e.kind == "irma_calada"
		for q in perto_de:
			if Util.flat_dist(e.global_position, q) < ALCANCE_FOTO:
				visivel = true
				break
		if not visivel:
			continue
		var ei := [e.get_instance_id(), e.kind, e.global_position, e.visual.rotation.y, e.health, e.max_health, e.windup_left > 0.0]
		if e.ardido > 0.0 or e.veterano != "" or e.modo != 0 or (e is BossScript and e.variante != ""):
			ei.append(e.variante if e is BossScript else "")
			ei.append(e.ardido)
			ei.append(e.veterano)
			if e.modo != 0:
				ei.append(e.modo)
		ini.append(ei)
	for id in _mortos.keys():
		if int(_mortos[id]) < Time.get_ticks_msec():
			_mortos.erase(id)
	var col := 0
	var coltx := ""
	var colinfo := {}
	if is_instance_valid(colossus):
		col = colossus.get_instance_id()
		coltx = colossus.boss_status()
		colinfo = colossus.boss_info()
	var arenas := {}
	for g in (exploracao.chefes.values() if exploracao != null else []):
		if is_instance_valid(g):
			arenas[g.get_instance_id()] = g.boss_info()
	var irma = ordem.na_luta()
	if irma != null:
		arenas[irma.get_instance_id()] = irma.boss_info()
	return {
		"dia": day, "noite": is_night, "atq": ataque_de_dia, "fase": phase_left, "estado": state, "preparo": preparo,
		"sino": [bell.health, bell.max_health, bell.level], "frag": Game.fragments, "est": Game.stock, "moch": Game.mochilas,
		"alf": Game.alforjes, "alf_n": Game.alforje_espacos,
		"jog": jog, "ini": ini, "mortos": _mortos.keys(), "arenas": arenas, "col": col, "coltx": coltx, "colinfo": colinfo, "ninho": ninho_atual,
		"tob": caravana.foto(),
		"ruina": ruina_andante.foto(),
		"barcas": travessia.foto(),
		"bichos": montarias.foto(),
		"vend": defesa.foto(), "abr": abrigo.foto(),
		"vigr": get_tree().get_nodes_in_group("vigias").map(func(v): return v.foto()),
		"porta": get_tree().get_nodes_in_group("portoes").map(func(g): return g.aberto),
		"drops": drops.foto(),
		"guia": guiada.foto(),
	}


func foto_lenta() -> Dictionary:
	var mur: Array = []
	for m in get_tree().get_nodes_in_group("muralha"):
		mur.append(m.vida_rede())
	var vig: Array = []
	for v in get_tree().get_nodes_in_group("vigias"):
		vig.append([v.global_position, v.visual.rotation.y, v.health, v.dead, v.nivel])
	var port: Array = []
	for g in get_tree().get_nodes_in_group("portoes"):
		port.append([g.level, g.aberto])
	var est: Array = []
	for s in get_tree().get_nodes_in_group("structures") + get_tree().get_nodes_in_group("traps"):
		est.append([s.get_instance_id(), s.kind, s.global_position, s.rotation.y, s.health, int(s.get("nivel_torre")) if s.get("nivel_torre") != null else 1, s.max_health, float(s.get("extinguished_left") if s.get("extinguished_left") != null else 0.0) > 0.0, s.mun_tipo, s.municao])
	var rec: Array = []
	for r in get_tree().get_nodes_in_group("recursos"):
		rec.append(r.hits_left)
	var baus: Array = []
	for c in chests:
		baus.append(c.opened)
	var armas: Array = []
	for d in get_tree().get_nodes_in_group("armas_caidas"):
		armas.append([d.get_instance_id(), d.arma, d.global_position])
	var anc: Array = []
	for a in get_tree().get_nodes_in_group("anchors"):
		anc.append([a.get_instance_id(), a.global_position, a.health, a.tipo])
	return {
		"unl": Game.unlocks.keys(), "of": oficinas, "vig_n": vigias_nivel, "mur_n": muralha_nivel, "tor_n": torres_nivel, "prd_n": produtoras_nivel,
		"mur": mur, "vig": vig, "port": port, "est": est, "rec": rec, "cen": coleta.foto(), "chao": coleta_chao.foto(), "baus": baus, "armas": armas, "anc": anc,
		"contrato": contract_done, "bencao": blessing_day, "tobias": tobias.visible,
		"mundo": assinatura_mundo(), "fenda": masmorra.foto(), "desafio": desafio.semana, "casas": casas.foto(), "resgates": resgates.foto(), "missao": missoes.foto(), "ruinas": ruinas.foto(), "pira": pira.foto(), "sem_fim": [sem_fim, sem_fim_chefes], "evento": evento, "tempo": tempo.codigo(), "clima": clima.foto(), "fogos": fogos.foto(), "bencaos": bencaos, "nevoa": raio_nevoa, "dif": dificuldade,
	}


## Resumo das posições dos recursos e baús: anfitrião e convidado devem ter o mesmo.
func assinatura_mundo() -> String:
	var soma := Vector3.ZERO
	for r in get_tree().get_nodes_in_group("recursos"):
		soma += r.global_position
	for c in chests:
		soma += c.global_position * 3.0
	# pilares, peças, portais e acampamentos sorteados: iguais no anfitrião e no convidado
	if exploracao != null:
		for q in exploracao.pontos_ocupados():
			soma += q * 0.5
	return "%.1f;%.1f" % [soma.x, soma.z]


# ---- convidado: aplica as fotografias

func aplicar_foto_rapida(f: Dictionary) -> void:
	if queda.ativa:
		return  # a vila está caindo na frente do jogador: nada do mundo de antes volta
	var antes := _foto_anterior
	_foto_anterior = f
	for id in f.get("mortos", []):
		if is_instance_valid(inimigos_rede.get(id)):
			inimigos_rede[id].health = 0.0
	caravana.aplicar_rede(f.get("tob", []))
	ruina_andante.aplicar_rede(f.get("ruina", []))
	travessia.aplicar_rede(f.get("barcas", []))
	day = int(f["dia"])
	phase_left = float(f["fase"])
	var noite: bool = f["noite"]
	var atq := int(f.get("atq", 0))
	if vila_sob_ataque() and atq == 0 and not noite:
		Fx.play("sino", -4.0, 0.0)  # o último atacante caiu (o aviso vem do anfitrião)
	ataque_de_dia = atq
	if not antes.is_empty() and noite != is_night:
		Fx.play("noite" if noite else "sino", -2.0, 0.0)
		if not noite and atq > 0:
			hud.show_message("Dia %d\n%s" % [day, texto_ataque_de_dia()], 4.0)
		else:
			hud.show_message(("Noite %d\nOs Enfumados sobem da névoa!" if noite else "Dia %d\nReforce a vila.") % day, 4.0)
	is_night = noite
	if f["estado"] != state:
		state = f["estado"]
		if state == "won":
			ordem.fim_visto()
			var texto_fim := "%s\nFim da temporada. O anfitrião pode seguir no Modo Sem Fim.%s" % [ordem.frase_do_fim(), _fim_desafio(true)]
			cenas.tocar(ordem.cena_final(), func(): hud.show_message(texto_fim, 0.0))
		elif state == "lost" and queda.vale():
			linha_do_fim = _fim_desafio(false).strip_edges()
			queda.comecar()
			return
		elif state == "lost":
			hud.show_message("O Sino-Brasa se apagou...\nFim da temporada." + _fim_desafio(false), 0.0)
	if bool(f["preparo"]) != preparo:
		preparo = f["preparo"]
		if not preparo:
			# chegou com a partida andando (quem estava no começo já recebeu a badalada)
			if carregando != null:
				carregando.concluir()
			hud.show_message("Você entrou na partida!\nO anfitrião cuida do mundo; você ajuda a defender o Sino-Brasa.", 5.0)
	var sino: Array = f["sino"]
	if float(sino[0]) < bell.health:
		bell.mostrar_golpe(null, bell.health - float(sino[0]))
	elif float(sino[0]) > bell.health + 40.0 and int(sino[2]) == bell.level:
		bell.mostrar_cura()
	bell.health = float(sino[0])
	bell.max_health = float(sino[1])
	if int(sino[2]) != bell.level or int(f["frag"]) != Game.fragments:
		bell.level = int(sino[2])
		Game.fragments = int(f["frag"])
		bell._refresh_label()
		bell.mostrar_nivel()
	var est: Dictionary = f["est"]
	var moch: Dictionary = f.get("moch", {})
	var alf: Dictionary = f.get("alf", {})
	var alf_n: Dictionary = f.get("alf_n", {})
	if est != Game.stock or moch != Game.mochilas or alf != Game.alforjes or alf_n != Game.alforje_espacos:
		Game.stock = est.duplicate()
		Game.mochilas = moch.duplicate(true)
		Game.alforjes = alf.duplicate(true)
		Game.alforje_espacos = alf_n.duplicate()
		Game.stock_changed.emit()
	_aplicar_jogadores(f["jog"])
	_aplicar_inimigos(f["ini"])
	# fase, concha e barra de vida dos guardiões das Arenas (as do colosso da noite vêm em "colinfo")
	var arenas: Dictionary = f.get("arenas", {})
	for id in arenas:
		if is_instance_valid(inimigos_rede.get(id)):
			inimigos_rede[id].aplicar_rede(arenas[id])
			inimigos_rede[id].set_meta("info", arenas[id])
	montarias.aplicar_rede(f.get("bichos", []))
	abrigo.aplicar_rede(f.get("abr", []))
	defesa.aplicar_rede(f.get("vend", []))
	var vigr: Array = f.get("vigr", [])
	var vigias := get_tree().get_nodes_in_group("vigias")
	for i in mini(vigias.size(), vigr.size()):
		vigias[i].aplicar_foto(vigr[i])
	# abertos ou fechados: aqui, e não só na foto lenta, para o vigia não passar pelas folhas ainda fechadas
	var porta: Array = f.get("porta", [])
	var portoes := get_tree().get_nodes_in_group("portoes")
	for i in mini(portoes.size(), porta.size()):
		if bool(porta[i]) != bool(portoes[i].aberto):
			portoes[i].definir_aberto(bool(porta[i]))
	drops.aplicar_rede(f.get("drops", []))
	guiada.aplicar_rede(int(f.get("guia", -1)))
	var col = inimigos_rede.get(int(f["col"]))
	var era_silencio: bool = is_instance_valid(colossus) and colossus.kind == "silencio"
	colossus = col if col != null and is_instance_valid(col) else null
	ninho_atual = int(f["ninho"])
	boss_texto = String(f["coltx"])
	boss_info = f.get("colinfo", {})
	if is_instance_valid(colossus) and not boss_info.is_empty():
		colossus.aplicar_rede(boss_info)
	var e_silencio: bool = is_instance_valid(colossus) and colossus.kind == "silencio"
	if e_silencio != era_silencio:
		_silence(e_silencio)
	if not antes.is_empty() and int(antes["col"]) == 0 and int(f["col"]) != 0 and is_instance_valid(colossus) and colossus.kind == "silencio":
		hud.show_message(texto_chegada_silencio(), 9.0)
	elif not antes.is_empty() and int(antes["col"]) == 0 and int(f["col"]) != 0 and is_instance_valid(colossus):
		hud.show_message("%s emergiu da névoa em %s!\nVá ao encontro dele antes que chegue ao Sino-Brasa." % [colossus.boss_name(), NINHOS[ninho_atual]["nome"] if ninho_atual >= 0 else "um ninho"], 6.0)


func _aplicar_jogadores(jog: Dictionary) -> void:
	var meu := Rede.meu_id()
	for id in jog:
		var d: Array = jog[id]
		var p
		if int(id) == meu:
			p = player
		else:
			p = remotos.get(int(id))
			if p == null or not is_instance_valid(p):
				p = PlayerScript.new()
				p.main = self
				p.remoto = true
				p.peer_id = int(id)
				add_child(p)
				p.global_position = d[0]
				p.mostrar_nome("Anfitrião" if int(id) == 1 else "Jogador")
				remotos[int(id)] = p
			p.alvo_pos = d[0]
			travessia.receber_bordo(p, d[40] if d.size() > 40 else [])
			p.visual.rotation.y = float(d[1])
			p.facing = Vector3(-sin(float(d[1])), 0, -cos(float(d[1])))  # os efeitos dos golpes saem para onde ele olha
			p.anim_rede = String(d[2])
			if p.pele != String(d[9]) or p.cor != String(d[10]):
				p.vestir(String(d[9]), String(d[10]))
		# a classe deste jogador quem diz é ele (progressao.gd): a do anfitrião pode ainda ser a de antes do aviso
		var classe: String = p.oficio if p == player else String(d[8])
		# quem acabou de trocar de arma aqui segue com a dele: a foto do anfitrião ainda é de antes da troca
		var armas_valem: bool = p != player or p.troca_rede <= 0.0
		var mudou_arma: bool = armas_valem and (p.weapon_id != String(d[6]) or (d.size() > 37 and p.arma_b != String(d[37])))
		if mudou_arma:
			p.weapon_id = String(d[6])
			p.arma_b = String(d[37]) if d.size() > 37 else ""
		if p.armor_id != String(d[7]) or p.oficio != classe:
			p.armor_id = String(d[7])
			p.oficio = classe
			p.apply_loadout()
		elif mudou_arma:
			p.vestir_arma()
		if float(d[3]) < p.health - 0.5 and not bool(d[5]):
			Util.flash(p.body_mesh, p.base_color)
			# o convidado não sabe quem bateu: o corpo cede para trás (frio e veneno tiram pouco e não contam)
			var perda: float = (p.health - float(d[3])) / maxf(1.0, p.max_health)
			if p.corpo != null and perda > 0.03:
				p.corpo.susto(-p.facing, 0.5 + perda * 2.5)
			if p == player:
				Fx.play("dano", -3.0)
				Fx.shake(0.25)
				p.Combate.borda_de_dano(p, perda)
		p.health = float(d[3])
		p.max_health = float(d[4])
		var morto: bool = d[5]
		var levantado: bool = d.size() > 25 and int(d[25]) != p.revivido_n
		if d.size() > 25:
			p.revivido_n = int(d[25])
		if morto and not p.dead:
			p.cair_morto()
		elif not morto and p.dead:
			if levantado:
				p.levantar()
			else:
				p._respawn()
		p.buff_left = float(d[11])
		if d.size() > 33:
			p.frasco = int(d[33])
		if d.size() > 34 and p != player and p.personagem != String(d[34]):
			p.personagem = String(d[34])
		if d.size() > 32:
			p.cancao_left = float(d[31])
			p.cantando_left = float(d[32])
			p.mostrar_notas(p.cantando_left > 0.0)
		pets.aplicar_foto(p, d[41] if d.size() > 41 else [])
		p.confused_left = float(d[12])
		p.slow_left = float(d[13])
		p.blessing_day = int(d[14])
		if p == player:
			if p.skill_rede <= 0.0 or float(d[15]) > 0.0:
				p.skill_cd = float(d[15])
			if d.size() > 35 and (p.skill2_rede <= 0.0 or float(d[35]) > 0.0):
				p.skill2_cd = float(d[35])
			if d.size() > 36:
				p.aplicar_efeitos(d[36])
		if d.size() > 17:
			if String(d[16]) != p.refeicao:
				p.refeicao = String(d[16])
				p.apply_loadout()
			p.refeicao_left = float(d[17])
		if d.size() > 19 and p != player:
			var arv: Array = Array(d[19])
			if int(d[18]) != p.nivel or arv != p.arvore:
				p.nivel = int(d[18])
				p.arvore = arv.duplicate()
				p.apply_loadout()
		if d.size() > 21:
			p.traje = String(d[20])
			p.trajes = Array(d[21]).duplicate()
			if d.size() > 23:
				if p != player and p.nome_lobby != String(d[22]):
					p.mostrar_nome(String(d[22]))
				p.nome_lobby = String(d[22])
				p.pronto_lobby = bool(d[23])
			if d.size() > 24 and p != player:
				p.mascote = String(d[24])
				p.mascote_fase = int(d[42]) if d.size() > 42 else 0
			if d.size() > 30 and armas_valem:
				if p != player or p.arma_rede <= 0.0 or float(d[29]) > 0.0:
					p.arma_cd = float(d[29])
				if p != player or p.arma_rede <= 0.0 or int(d[30]) == 0:
					p.furia = int(d[30])
				if d.size() > 39:
					p.arma_b_cd = float(d[38])
					p.furia_b = int(d[39])
				if d.size() > 45:
					if p != player or p.arma_rede <= 0.0 or float(d[44]) > 0.0:
						p.suprema_cd = float(d[44])
					p.suprema_b_cd = float(d[45])
			if d.size() > 43 and p != player and (p.capa != String(d[27]) or p.pintura != String(d[28]) or p.conjunto != String(d[43])):
				p.enfeitar(String(d[27]), String(d[28]), String(d[43]))
			if d.size() > 26 and p != player and p.titulo != String(d[26]):
				p.titulo = String(d[26])
				p.mostrar_nome(p.nome_lobby)
	for id in remotos.keys():
		if not jog.has(id) and not jog.has(str(id)):
			if is_instance_valid(remotos[id]):
				remotos[id].queue_free()
			remotos.erase(id)


func _aplicar_inimigos(ini: Array) -> void:
	var vistos := {}
	for d in ini:
		var id := int(d[0])
		vistos[id] = true
		var e = inimigos_rede.get(id)
		if e == null or not is_instance_valid(e):
			var kind := String(d[1])
			e = (BossScript if bool(EnemyScript.KINDS[kind].get("chefe", false)) else OrdemScript.script_de(kind)).new()
			e.main = self
			e.kind = kind
			if d.size() > 7 and String(d[7]) != "":
				e.variante = String(d[7])
			e.veterano = String(d[9]) if d.size() > 9 else ""
			e.modo = int(d[10]) if d.size() > 10 else 0
			add_child(e)
			if kind == "irma_calada":
				ordem.chegou(e, false)
			e.global_position = d[2]
			e.set_physics_process(false)
			e.remove_from_group("enemies")
			e.remove_from_group("hittable")
			e.collision_layer = 0
			# entra na vista já com a vida que tem: senão a primeira foto parecia um golpe que ninguém deu
			e.max_health = float(d[5])
			e.health = float(d[4])
			e.ardido = float(d[8]) if d.size() > 8 else 0.0
			inimigos_rede[id] = e
			if Time.get_ticks_msec() - int(rugidos_rede.get(id, -9999)) < 1000:
				e.mostrar_desafio()
			rugidos_rede.erase(id)
		e.set_meta("alvo", d[2])
		e.set_meta("giro", float(d[3]))
		# convidado: a reação ao golpe vem da vida que caiu na foto, fora a que a queimadura levou
		var ardeu: float = (float(d[8]) if d.size() > 8 else 0.0) - e.ardido
		var golpe: float = e.health - float(d[4]) - ardeu
		e.ardido += ardeu
		if ardeu > 0.5:
			e.mostrar_ardor(ardeu)
		if golpe > 0.5:
			e.reagir(golpe, player.global_position, golpe > 60.0)
		if maxf(ardeu, golpe) > 0.5:
			Util.flash(e.body_mesh, e.base_color)
		e.health = float(d[4])
		e.max_health = float(d[5])
		var modo := int(d[10]) if d.size() > 10 else 0
		if modo != e.modo:
			var de_antes: int = e.modo
			e.modo = modo
			e.mostrar_modo(de_antes)
		var atacando: bool = d[6]
		if not e.is_colossus and atacando != bool(e.get_meta("atacando", false)):
			if atacando:
				e.mostrar_preparo()
			else:
				e.Combate.apagar_preparo(e.body_mesh)
				if e._tw_preparo != null and e._tw_preparo.is_valid():
					e._tw_preparo.kill()  # interrompido no meio: sem isto o encolhimento terminava depois e ele ficava achatado
				e.Inimigos.garra(e, true)
				e.visual.create_tween().tween_property(e.visual, "scale", Vector3.ONE, 0.08)
		e.set_meta("atacando", atacando)
	for id in inimigos_rede.keys():
		if not vistos.has(id):
			var e = inimigos_rede[id]
			inimigos_rede.erase(id)
			if is_instance_valid(e):
				# saiu do alcance da foto (longe de todos): some sem fumaça
				if e.health <= 0.5 or Util.flat_dist(e.global_position, player.global_position) < ALCANCE_FOTO - 20.0:
					if not e.is_colossus:
						e.Inimigos.fim(e)
				if e.has_meta("morte_profana") and not e.is_colossus:
					# morreu na magia profana (aviso "profano_morte" do anfitrião, hab_arma.gd): se desintegra
					e.MagiaProfana.desintegrar(e.visual, float(e.get_meta("morte_profana")))
				elif e.health <= 0.5 and e.is_colossus:
					# colosso: cai e se desfaz do jeito dele, como no anfitrião (enemy._remove)
					e.VfxColossos.morte(e.visual, e.kind_fx(), self)
				elif e.health <= 0.5:
					e.Combate.cadaver(e.visual, player.global_position, e.is_colossus, altura(e.global_position) if e.voo > 0.0 else INF)
					e.Inimigos.desfaz(e)
				e.queue_free()


func aplicar_foto_lenta(f: Dictionary) -> void:
	var primeira := ultima_foto_lenta.is_empty()
	ultima_foto_lenta = f
	if queda.ativa:
		return
	masmorra.aplicar_rede(f.get("fenda", []))
	resgates.aplicar_rede(f.get("resgates", []))
	missoes.aplicar_rede(f.get("missao", {}))
	ruinas.aplicar_rede(f.get("ruinas", []))
	pira.aplicar_rede(f.get("pira", []))
	var sf: Array = f.get("sem_fim", [false, 0])
	sem_fim = bool(sf[0])
	sem_fim_chefes = int(sf[1])
	casas.aplicar_rede(f.get("casas", {}))
	var sem_d := String(f.get("desafio", ""))
	if sem_d != desafio.semana:
		desafio.ativar(sem_d)
	dificuldade = String(f.get("dif", dificuldade))
	var rn := float(f.get("nevoa", raio_nevoa))
	if not is_equal_approx(rn, raio_nevoa):
		var eng := avancar_nevoa(rn)
		if not eng.is_empty():
			hud.toast("A névoa subiu e engoliu: %s." % ", ".join(eng))
	var bc: Array = f.get("bencaos", [])
	if bc != bencaos:
		if bc.size() > bencaos.size():
			bell.mostrar_bencao()
		bencaos = bc.duplicate()
		player.apply_loadout()
	var tp := String(f.get("tempo", ""))
	if tp != tempo.codigo():
		tempo.definir(tp)
		_preparar_colosso()
		if tp != "":
			hud.toast(tempo.texto())
	clima.aplicar_rede(f.get("clima", {}))
	fogos.aplicar_rede(f.get("fogos", []))
	var ev := String(f.get("evento", ""))
	if ev != evento:
		evento = ev
		if ev != "":
			hud.toast(texto_evento())
	Game.unlocks = {}
	for u in f["unl"]:
		Game.unlocks[u] = true
	var of: Dictionary = f["of"]
	for dono in ["ivo", "nena"]:
		if int(of.get(dono, 1)) != int(oficinas[dono]):
			set_oficina(dono, int(of[dono]))
	# vigias, portões e torres: cada um com o seu nível (vêm em "vig", "port" e "est")
	vigias_nivel = int(f.get("vig_n", vigias_nivel))
	if int(f["mur_n"]) != muralha_nivel:
		_set_muralha(int(f["mur_n"]))
	torres_nivel = int(f.get("tor_n", torres_nivel))
	if int(f.get("prd_n", 1)) != produtoras_nivel:
		set_produtoras(int(f.get("prd_n", 1)))
	var trechos := get_tree().get_nodes_in_group("muralha")
	var mur: Array = f["mur"]
	# trecho que voltou de uma vez, e agora nenhum estragado: o anfitrião consertou tudo. O Bento conserta aos poucos (vila_viva.gd)
	var subiu := false
	var inteira := true
	for i in mini(trechos.size(), mur.size()):
		var antes: float = trechos[i].health
		trechos[i].aplicar_vida(float(mur[i]), primeira)
		subiu = subiu or trechos[i].health - antes > trechos[i].max_health * 0.02
		inteira = inteira and trechos[i].health >= trechos[i].max_health * 0.98
	if subiu and inteira:
		_luz_na_muralha(true)
	var vigias := get_tree().get_nodes_in_group("vigias")
	var vig: Array = f["vig"]
	for i in mini(vigias.size(), vig.size()):
		var v = vigias[i]
		var d: Array = vig[i]
		v.set_meta("alvo", d[0])
		v.set_meta("giro", float(d[1]))
		if d.size() > 4 and int(d[4]) != int(v.nivel):
			v.set_nivel(int(d[4]))
		v.health = float(d[2])
		if bool(d[3]) != v.dead:
			if bool(d[3]):
				v.take_damage(v.health + 1.0)
			else:
				v.levantar()
	var portoes := get_tree().get_nodes_in_group("portoes")
	var port: Array = f.get("port", [])
	for i in mini(portoes.size(), port.size()):
		var g = portoes[i]
		var pd: Array = port[i]
		if int(pd[0]) != int(g.level):
			g.set_level(int(pd[0]), false)
		if bool(pd[1]) != bool(g.aberto):
			g.definir_aberto(bool(pd[1]))
	_aplicar_lista(estruturas_rede, f["est"], _criar_estrutura, func(n, d: Array):
		if d.size() > 5 and n.kind == "torre" and int(d[5]) != int(n.nivel_torre):
			n.set_nivel_torre(int(d[5]))
		if d.size() > 6:
			n.max_health = float(d[6])
		if d.size() > 7 and n.kind == "torre":
			n.mostrar_apagada(bool(d[7]))
		if d.size() > 9 and n.kind == "torre":
			n.definir_municao(String(d[8]), int(d[9]))
		var vida := float(d[4])
		if vida < n.health - 0.5 - incendios.perda_por_foto(n):
			n.mostrar_golpe()
		elif n.kind == "torre" and vida > n.health + 20.0:
			n.mostrar_conserto()
		n.health = vida)
	var recs := get_tree().get_nodes_in_group("recursos")
	var rec: Array = f["rec"]
	for i in mini(recs.size(), rec.size()):
		recs[i].aplicar_rede(int(rec[i]))
	coleta.aplicar_rede(f.get("cen", []))
	coleta_chao.aplicar_rede(f.get("chao", []))
	var baus: Array = f["baus"]
	for i in mini(chests.size(), baus.size()):
		chests[i].set_aberto(bool(baus[i]))
	_aplicar_lista(armas_rede, f["armas"], _criar_arma_caida)
	_aplicar_lista(ancoras_rede, f["anc"], _criar_ancora, func(n, d: Array): n.health = float(d[2]))
	contract_done = f["contrato"]
	blessing_day = int(f["bencao"])
	esperando_vila = false


func _criar_estrutura(d: Array) -> Node3D:
	var s = StructureScript.new()
	s.kind = String(d[1])
	s.main = self
	add_child(s)
	s.global_position = d[2]
	s.rotation.y = float(d[3])
	s.health = float(d[4])  # a Torre de Bolso nasce com menos vida que a comum: sem isto ela piscava como se apanhasse
	s.set_physics_process(false)
	return s


func _criar_arma_caida(d: Array) -> Node3D:
	var a = ArmaCaidaScript.new()
	a.arma = String(d[1])
	add_child(a)
	a.global_position = d[2]
	return a


func _criar_ancora(d: Array) -> Node3D:
	var a = AnchorScript.new()
	if d.size() > 3:
		a.tipo = String(d[3])
	add_child(a)
	a.global_position = d[1]
	a.remove_from_group("hittable")
	return a


## Cria, atualiza e remove cópias locais a partir de uma lista [id, ...] do anfitrião.
func _aplicar_lista(tabela: Dictionary, lista: Array, criar: Callable, atualizar: Callable = Callable()) -> void:
	var vistos := {}
	for d in lista:
		var id := int(d[0])
		vistos[id] = true
		var n = tabela.get(id)
		if n == null or not is_instance_valid(n):
			n = criar.call(d)
			tabela[id] = n
		if atualizar.is_valid():
			atualizar.call(n, d)
	for id in tabela.keys():
		if not vistos.has(id):
			if is_instance_valid(tabela[id]):
				if tabela[id].has_method("mostrar_queda"):
					tabela[id].mostrar_queda()
				tabela[id].queue_free()
			tabela.erase(id)

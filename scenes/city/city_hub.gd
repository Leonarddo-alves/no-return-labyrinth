extends Node2D
## Hub Mínimo da Cidade: modo pacífico (sem turnos/fome/sanidade), party seguidora,
## 4 pontos de interação (Taverna, Mercador & Baú, Cemitério, Portão do Labirinto)
## e Mapa Rápido (M) para teleporte entre os Marker2D.

const CENA_EXPEDICAO := "res://game.tscn"
const CENA_ANDAR_2 := "res://andar_2_floresta.tscn"
const CENA_MENU := "res://main.tscn"
const CENA_SANTUARIO := "res://scenes/city/elder_sanctuary.tscn"
const CENA_TAVERNA := "res://scenes/city/taverna.tscn"
const STEAM_WISHLIST_URL := "https://store.steampowered.com/"
const ITCH_PAGE_URL := "https://itch.io/"
const CENA_FOGO := preload("res://scenes/city/animated_fire.tscn")
const CENA_TUTORIAL := preload("res://scenes/ui/TutorialOverlay.tscn")
const CENA_ESSENCE_DROP := preload("res://scenes/world/essence_drop.tscn")
const LIMITES_CIDADE := Rect2(26.0, 26.0, 1388.0, 752.0)
const POS_KAELEN_PRACA := Vector2(618.0, 466.0)
const POS_ESSENCIA_TREINO := Vector2(666.0, 514.0)
const POS_XAMA := Vector2(884.0, 446.0)
const ESCALA_KAELEN_PRACA := 1.06
const ESCALA_XAMA := 1.12

const CATALOGO_LOJA := [
	{"id": "pocao", "nome": "Poção de Cura", "preco": 35, "dica": "Recupera 40% Vida e +12 Sanidade fora de combate."},
	{"id": "bandagem", "nome": "Bandagem Limpa", "preco": 18, "dica": "Estanca sangramento e trata ferimentos direto no membro clicado."},
	{"id": "racao_militar", "nome": "Ração Militar", "preco": 22, "dica": "Comida média de alta validade (+38% Fome)."},
	{"id": "oleo_tocha", "nome": "Óleo de Tocha", "preco": 14, "dica": "Recarrega tocha ou acende fogueira (F)."},
	{"id": "armadura_couro", "nome": "Armadura de Couro", "preco": 65, "dica": "+1 VIT · 12% redução de dano."},
	{"id": "capuz_couro", "nome": "Capuz de Couro", "preco": 38, "dica": "Elmo · +1 PER · 5% redução de dano."},
	{"id": "elmo_ferro", "nome": "Elmo de Ferro Batido", "preco": 68, "dica": "Elmo · +1 VIT · 9% redução de dano."},
	{"id": "escudo", "nome": "Escudo de Madeira", "preco": 42, "dica": "14% redução de dano na mão secundária."},
	{"id": "adaga", "nome": "Adaga", "preco": 40, "dica": "Arma leve de 1 mão (AGI)."},
	{"id": "arco_curto", "nome": "Arco Curto", "preco": 50, "dica": "Arma à distância de 2 mãos (Patrulheiro)."},
]

@onready var world: Node2D = $World
@onready var chao_layer: Node2D = $World/ChaoLayer
@onready var ysort_area: Node2D = $World/YSortArea
@onready var atmosfera_layer: Node2D = $World/AtmosferaLayer
@onready var player_actor: PlayerActor = $World/YSortArea/Player
@onready var area_jogador: Area2D = $World/YSortArea/Player/AreaJogador
@onready var marker_taverna: Marker2D = $World/PontosInteracao/Marker_Taverna
@onready var marker_mercador: Marker2D = $World/PontosInteracao/Marker_Mercador
@onready var marker_cemiterio: Marker2D = $World/PontosInteracao/Marker_Cemiterio
@onready var marker_portao: Marker2D = $World/PontosInteracao/Marker_Portao
@onready var marker_santuario: Marker2D = $World/PontosInteracao/Marker_Santuario
@onready var area_taverna: Area2D = $World/PontosInteracao/Marker_Taverna/Area_Taverna
@onready var area_mercador: Area2D = $World/PontosInteracao/Marker_Mercador/Area_Mercador
@onready var area_cemiterio: Area2D = $World/PontosInteracao/Marker_Cemiterio/Area_Cemiterio
@onready var area_portao: Area2D = $World/PontosInteracao/Marker_Portao/Area_Portao
@onready var area_santuario: Area2D = $World/PontosInteracao/Marker_Santuario/Area_Santuario
@onready var ui_layer: CanvasLayer = $UILayer
@onready var ficha: CharacterSheet = $UILayer/Ficha
@onready var inventario_tela: InventoryScreen = $UILayer/Inventario

var _tema: Theme
var _ponto_atual := ""
var _painel_aberto := ""
var _aba_mercador := "comprar"
var _seguidores: Array = []
var _rng := RandomNumberGenerator.new()
var _tempo_cidade := 0.0
var _luzes_flicker: Array[Dictionary] = []
var _fogos_animados: Array[AnimatedFire] = []
var _nevoa_cemiterio: Sprite2D = null
var _nevoa_cemiterio_2: Sprite2D = null
var _runas_portao: Sprite2D = null
var _luz_runas: PointLight2D = null

# UI construída dinamicamente no mesmo estilo dark fantasy do projeto
var _hud_topo: PanelContainer
var _lbl_ouro: Label
var _lbl_party: Label
var _hud_party_retratos: HBoxContainer
var _lbl_msg: Label
var _prompt_box: PanelContainer
var _prompt: Label
var _modal_fundo: ColorRect
var _modal_painel: PanelContainer
var _modal_titulo: Label
var _modal_subtitulo: Label
var _modal_conteudo: VBoxContainer
var _mapa_overlay: Control
var _negociacao_modal: NpcTradeModal
var _tutorial: TutorialOverlay
var _kaelen_npc: Node2D = null
var _kaelen_corpo: Sprite2D = null
var _kaelen_anim: SpriteAnimator2D = null
var _kaelen_placa: Node2D = null
var _kaelen_placa_sub: Label = null
var _xama_npc: Node2D = null
var _xama_corpo: Sprite2D = null
var _xama_anim: SpriteAnimator2D = null
var _xama_placa: Node2D = null
var _xama_placa_sub: Label = null
var _xama_destaque: Node2D = null
var _taverna_destaque: Node2D = null
var _mercador_destaque: Node2D = null
var _xama_costas_ativo: bool = false
var _xama_membro_idx: int = 0
var _aliado_venda_idx: int = 0
var _confirmou_portao_cansado: bool = false
var _essencia_treino_no: EssenceDrop = null
var _essencia_treino_placa: Node2D = null
var _batalha_treino: BattleOverlay = null
var _treino_estado: BattleState = null
var _teste_cerbero_ativo := false
var _passo_combate_tutorial: int = 0
var _modal_fim_demo: Control = null


func _ready() -> void:
	_rng.randomize()
	_tema = ThemeFactory.criar_tema()
	ficha.theme = _tema
	inventario_tela.theme = _tema
	ficha.visible = false
	inventario_tela.visible = false
	ficha.atributo_alterado.connect(_atualizar_hud)
	inventario_tela.alterado.connect(_atualizar_hud)

	RunState.preparar_cidade()
	# O Tutorial da Superfície agora vive em cena dedicada (res://scenes/tutorial/tutorial_surface.tscn):
	# a Cidade real fica 100% livre de travas ou popups do tutorial legado.
	RunState.tutorial_concluido = true
	RunState.tutorial_ativo = false
	RunState.tutorial_superficie_realizado = false
	var prot: PlayerCharacter = RunState.protagonista()
	player_actor.definir_classe(prot.classe_id if prot != null else RunState.classe_id)
	player_actor.definir_modo_cidade(true, LIMITES_CIDADE)
	if RunState.retornando_do_santuario:
		RunState.retornando_do_santuario = false
		player_actor.teletransportar_cidade(Vector2(720.0, 128.0))
	elif RunState.retornando_da_taverna:
		RunState.retornando_da_taverna = false
		player_actor.teletransportar_cidade(marker_taverna.position + Vector2(22.0, 52.0))
	else:
		player_actor.teletransportar_cidade(Vector2(722.0, 470.0))

	_construir_cenario_cidade()
	_conectar_areas()
	_construir_ui()
	_sincronizar_seguidores(true)
	_sincronizar_kaelen_tutorial()
	_atualizar_hud()
	AudioManager.play_music("city_hub", -5.0)
	if not RunState.tutorial_concluido:
		_mostrar_mensagem("Ancião Kaelen aguarda no centro da praça [E] para iniciar sua preparação.")
	else:
		_mostrar_mensagem("Bem-vindo ao Refúgio. Explore a cidade ou pressione M para o Mapa Rápido.")
	_tutorial = CENA_TUTORIAL.instantiate() as TutorialOverlay
	add_child(_tutorial)
	_tutorial.tutorial_pulado.connect(func() -> void:
		_sincronizar_kaelen_tutorial()
		if _modal_fundo != null and _modal_fundo.visible:
			_fechar_modal()
		_atualizar_prompt()
		_mostrar_mensagem("Tutorial pulado! O Portão do Labirinto está liberado.")
	)
	inventario_tela.visibility_changed.connect(_sincronizar_tutorial_undertale)
	ficha.visibility_changed.connect(_sincronizar_tutorial_undertale)
	_sincronizar_tutorial_undertale()
	if RunState.wyvern_morto and not RunState.demo_concluida_exibida:
		call_deferred("_exibir_fim_da_demo")


# ---------------------------------------------------------------- cenário fiel (city_hub_ref) + fogo animado + placas legíveis

func _construir_cenario_cidade() -> void:
	_luzes_flicker.clear()
	_fogos_animados.clear()
	_runas_portao = null
	player_actor.definir_obstaculos_cidade([])

	# 1. Fogo animado real posicionado exatamente sobre a fogueira central e os 2 braseiros do Portão
	_instanciar_fogo(Vector2(722.0, 398.0), "chama_fogueira", 1.38, 4.6, 0.0)
	_instanciar_fogo(Vector2(1127.0, 638.0), "chama_braseiro", 1.12, 3.2, 1.9)
	_instanciar_fogo(Vector2(1286.0, 718.0), "chama_braseiro", 1.12, 3.2, 4.1)

	# 2. Luzes atmosféricas sutis nos 4 cantos (somando ao mapa base noturno)
	_adicionar_luz_ambiente(Vector2(414.0, 238.0), Color(1.0, 0.68, 0.28), 0.92, 3.6, 1.1) # Taverna
	_adicionar_luz_ambiente(Vector2(1062.0, 260.0), Color(1.0, 0.76, 0.36), 0.85, 3.4, 2.4) # Mercador & Baús
	_adicionar_luz_ambiente(Vector2(356.0, 608.0), Color(0.45, 0.78, 0.94), 0.78, 3.8, 3.8) # Cemitério (luz fria)
	_luz_runas = _adicionar_luz_ambiente(Vector2(1218.0, 594.0), Color(1.0, 0.66, 0.22), 0.95, 3.4, 5.2) # Runas do Portão

	# 3. 2 camadas sutis de névoa deslizando lentamente sobre o Cemitério
	_nevoa_cemiterio = Sprite2D.new()
	_nevoa_cemiterio.name = "NevoaCemiterio"
	_nevoa_cemiterio.texture = CityArt.gerar_nevoa_cemiterio()
	_nevoa_cemiterio.position = Vector2(316.0, 604.0)
	_nevoa_cemiterio.scale = Vector2(2.6, 2.0)
	_nevoa_cemiterio.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_nevoa_cemiterio.light_mask = 0
	atmosfera_layer.add_child(_nevoa_cemiterio)

	_nevoa_cemiterio_2 = Sprite2D.new()
	_nevoa_cemiterio_2.name = "NevoaCemiterioCamada2"
	_nevoa_cemiterio_2.texture = CityArt.gerar_nevoa_cemiterio()
	_nevoa_cemiterio_2.position = Vector2(376.0, 648.0)
	_nevoa_cemiterio_2.scale = Vector2(2.1, 1.7)
	_nevoa_cemiterio_2.flip_h = true
	_nevoa_cemiterio_2.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_nevoa_cemiterio_2.light_mask = 0
	atmosfera_layer.add_child(_nevoa_cemiterio_2)

	# 4. Placas flutuantes góticas de alto contraste nas 4 áreas interativas + Trilha Norte dos Anciões
	# (posicionadas com margem segura para não cortar nas bordas nem sobrepor a HUD superior)
	_adicionar_placa_area(Vector2(436.0, 214.0), "TAVERNA", "Entrar · Boatos, Recrutamento & Descanso", Color(1.0, 0.82, 0.44))
	_criar_destaque_taverna()
	_adicionar_placa_area(Vector2(1048.0, 242.0), "MERCADOR & BAÚ", "Loja · Reparo · Baú Persistente", Color(0.96, 0.86, 0.50))
	_criar_destaque_mercador()
	_adicionar_placa_area(Vector2(368.0, 524.0), "CEMITÉRIO", "Memorial dos Caídos", Color(0.76, 0.90, 1.0))
	_adicionar_placa_area(Vector2(1188.0, 524.0), "PORTÃO DO LABIRINTO", "Iniciar Expedição (Andar 1/2)", Color(1.0, 0.78, 0.36))
	_adicionar_placa_area(Vector2(720.0, 198.0), "CAMINHO DOS ANCIÕES", "Santuário de Classe", Color(0.98, 0.86, 0.46))

	# 5. NPC Ancião Kaelen no centro da praça/cemitério (ativo durante o tutorial guiado)
	_criar_kaelen_praca()

	# 6. NPC Xamã das Essências (extração e gerenciamento dos 5 slots da party)
	_criar_xama_cidade()


func _criar_destaque_taverna() -> void:
	_taverna_destaque = Node2D.new()
	_taverna_destaque.name = "DestaqueTutorialTaverna"
	_taverna_destaque.position = Vector2(436.0, 174.0)
	_taverna_destaque.z_index = 15
	_taverna_destaque.visible = false
	world.add_child(_taverna_destaque)
	var lbl_t := Label.new()
	lbl_t.text = "▼ TUTORIAL: ENTRE NA TAVERNA [E] ▼"
	lbl_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_t.custom_minimum_size = Vector2(260, 0)
	lbl_t.position = Vector2(-130, -10)
	lbl_t.light_mask = 0
	lbl_t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_t.add_theme_font_size_override("font_size", 10)
	lbl_t.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	lbl_t.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.01, 0.98))
	lbl_t.add_theme_constant_override("outline_size", 4)
	_taverna_destaque.add_child(lbl_t)


func _criar_destaque_mercador() -> void:
	_mercador_destaque = Node2D.new()
	_mercador_destaque.name = "DestaqueTutorialMercador"
	_mercador_destaque.position = Vector2(1048.0, 192.0)
	_mercador_destaque.z_index = 15
	_mercador_destaque.visible = false
	world.add_child(_mercador_destaque)
	var lbl_m := Label.new()
	lbl_m.text = "▼ TUTORIAL: MERCADOR [E] · VENDER SUCATA ▼"
	lbl_m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_m.custom_minimum_size = Vector2(290, 0)
	lbl_m.position = Vector2(-145, -10)
	lbl_m.light_mask = 0
	lbl_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_m.add_theme_font_size_override("font_size", 10)
	lbl_m.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	lbl_m.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.01, 0.98))
	lbl_m.add_theme_constant_override("outline_size", 4)
	_mercador_destaque.add_child(lbl_m)


func _criar_xama_cidade() -> void:
	_xama_npc = Node2D.new()
	_xama_npc.name = "XamaNPC"
	_xama_npc.position = POS_XAMA
	_xama_npc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ysort_area.add_child(_xama_npc)

	# Sombra ancorada no chão para alinhamento perfeito com o jogador e Kaelen no Y-Sort
	var sombra_x := Sprite2D.new()
	sombra_x.name = "Sombra"
	sombra_x.texture = PixelArt.gerar_sombra()
	sombra_x.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sombra_x.position = Vector2(-2.0, 4.0)
	sombra_x.scale = Vector2(2.05, 1.55)
	sombra_x.modulate = Color(1, 1, 1, 0.76)
	_xama_npc.add_child(sombra_x)

	_xama_corpo = Sprite2D.new()
	_xama_corpo.name = "Corpo"
	var xama_sheet := ElderArt.textura_xama_sheet(false)
	var xama_hf := ElderArt.contar_hframes(xama_sheet)
	var xama_esc := ElderArt.escala_para_altura(xama_sheet, 72.0)
	_xama_corpo.texture = xama_sheet
	_xama_corpo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_xama_corpo.scale = Vector2(xama_esc, xama_esc)
	_xama_corpo.position = Vector2(0.0, -30.0)
	_xama_npc.add_child(_xama_corpo)
	_xama_anim = SpriteAnimator2D.new()
	_xama_anim.name = "SpriteAnimator2D"
	_xama_npc.add_child(_xama_anim)
	_xama_anim.configurar(_xama_corpo, _xama_npc, 1.2)
	_xama_anim.atualizar_base(Vector2(xama_esc, xama_esc), Vector2(0.0, -30.0))
	if xama_hf > 1:
		_xama_anim.configurar_spritesheet(_xama_corpo, xama_sheet, xama_hf, 1, {"idle": [0, 1, 2, 3]}, 4.5)
	_xama_costas_ativo = false

	# Chama espiritual ciano do cajado iluminando o chão ao redor do Xamã
	_adicionar_luz_ambiente(POS_XAMA + Vector2(18.0, -56.0), Color(0.28, 0.94, 0.92), 0.78, 2.4, 2.9)

	# Indicador de destaque pulsante (visível durante a etapa do Xamã no tutorial da superfície)
	_xama_destaque = Node2D.new()
	_xama_destaque.name = "DestaqueTutorialXama"
	_xama_destaque.position = POS_XAMA + Vector2(0.0, -112.0)
	_xama_destaque.z_index = 16
	_xama_destaque.visible = false
	world.add_child(_xama_destaque)
	var lbl_dest := Label.new()
	lbl_dest.text = "▼ OBJETIVO DO TUTORIAL · [E] XAMÃ ▼"
	lbl_dest.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_dest.custom_minimum_size = Vector2(260, 0)
	lbl_dest.position = Vector2(-130, -12)
	lbl_dest.light_mask = 0
	lbl_dest.add_theme_font_size_override("font_size", 10)
	lbl_dest.add_theme_color_override("font_color", Color(0.46, 0.98, 0.96))
	lbl_dest.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.98))
	lbl_dest.add_theme_constant_override("outline_size", 4)
	_xama_destaque.add_child(lbl_dest)

	_xama_placa = Node2D.new()
	_xama_placa.name = "Placa_Xama"
	_xama_placa.position = POS_XAMA + Vector2(0.0, -84.0)
	_xama_placa.z_index = 14
	world.add_child(_xama_placa)

	var placa := PanelContainer.new()
	placa.light_mask = 0
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.032, 0.050, 0.062, 0.92)
	estilo.border_color = Color(0.36, 0.90, 0.88, 0.92)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(3)
	estilo.content_margin_left = 10
	estilo.content_margin_right = 10
	estilo.content_margin_top = 4
	estilo.content_margin_bottom = 4
	placa.add_theme_stylebox_override("panel", estilo)
	placa.custom_minimum_size = Vector2(204, 0)
	placa.position = Vector2(-102, -22)
	_xama_placa.add_child(placa)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.add_child(vb)

	var rot_t := Label.new()
	rot_t.text = "XAMÃ — RITUAL DE ESSÊNCIAS"
	rot_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot_t.light_mask = 0
	rot_t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rot_t.add_theme_font_size_override("font_size", 10)
	rot_t.add_theme_color_override("font_color", Color(0.46, 0.96, 0.94))
	rot_t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.98))
	rot_t.add_theme_constant_override("outline_size", 4)
	vb.add_child(rot_t)

	_xama_placa_sub = Label.new()
	_xama_placa_sub.text = "[E] Extrair & Gerenciar 5 Slots"
	_xama_placa_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_xama_placa_sub.light_mask = 0
	_xama_placa_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_xama_placa_sub.add_theme_font_size_override("font_size", 9)
	_xama_placa_sub.add_theme_color_override("font_color", Color(0.92, 0.94, 0.96))
	_xama_placa_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_xama_placa_sub.add_theme_constant_override("outline_size", 3)
	vb.add_child(_xama_placa_sub)


func _criar_kaelen_praca() -> void:
	_kaelen_npc = Node2D.new()
	_kaelen_npc.name = "AnciaoKaelenPraca"
	_kaelen_npc.position = POS_KAELEN_PRACA
	_kaelen_npc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ysort_area.add_child(_kaelen_npc)

	var sombra := Sprite2D.new()
	sombra.name = "Sombra"
	sombra.texture = PixelArt.gerar_sombra()
	sombra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sombra.position = Vector2(0.0, 6.0)
	sombra.scale = Vector2(2.0, 1.55)
	sombra.modulate = Color(1, 1, 1, 0.74)
	_kaelen_npc.add_child(sombra)

	_kaelen_corpo = Sprite2D.new()
	_kaelen_corpo.name = "Corpo"
	var kaelen_sheet := ElderArt.textura_anciao_sheet("guerreiro")
	var kaelen_hf := ElderArt.contar_hframes(kaelen_sheet)
	var kaelen_esc := ElderArt.escala_para_altura(kaelen_sheet, 68.0)
	_kaelen_corpo.texture = kaelen_sheet
	_kaelen_corpo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_kaelen_corpo.scale = Vector2(kaelen_esc, kaelen_esc)
	_kaelen_corpo.position = Vector2(0.0, -28.0)
	_kaelen_npc.add_child(_kaelen_corpo)
	_kaelen_anim = SpriteAnimator2D.new()
	_kaelen_anim.name = "SpriteAnimator2D"
	_kaelen_npc.add_child(_kaelen_anim)
	_kaelen_anim.configurar(_kaelen_corpo, _kaelen_npc, 0.0)
	_kaelen_anim.atualizar_base(Vector2(kaelen_esc, kaelen_esc), Vector2(0.0, -28.0))
	if kaelen_hf > 1:
		_kaelen_anim.configurar_spritesheet(_kaelen_corpo, kaelen_sheet, kaelen_hf, 1, {"idle": [0, 1, 2, 3]}, 4.0)

	_kaelen_placa = Node2D.new()
	_kaelen_placa.name = "Placa_AnciaoKaelen"
	_kaelen_placa.position = POS_KAELEN_PRACA + Vector2(0.0, -82.0)
	_kaelen_placa.z_index = 14
	world.add_child(_kaelen_placa)

	var placa := PanelContainer.new()
	placa.light_mask = 0
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.035, 0.038, 0.052, 0.92)
	estilo.border_color = Color(0.98, 0.80, 0.36, 0.92)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(3)
	estilo.content_margin_left = 10
	estilo.content_margin_right = 10
	estilo.content_margin_top = 4
	estilo.content_margin_bottom = 4
	placa.add_theme_stylebox_override("panel", estilo)
	placa.custom_minimum_size = Vector2(204, 0)
	placa.position = Vector2(-102, -22)
	_kaelen_placa.add_child(placa)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.add_child(vb)

	var rot_t := Label.new()
	rot_t.text = "ANCIÃO KAELEN"
	rot_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot_t.light_mask = 0
	rot_t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rot_t.add_theme_font_size_override("font_size", 11)
	rot_t.add_theme_color_override("font_color", Color(1.0, 0.84, 0.40))
	rot_t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.98))
	rot_t.add_theme_constant_override("outline_size", 4)
	vb.add_child(rot_t)

	_kaelen_placa_sub = Label.new()
	_kaelen_placa_sub.text = "[E] Preparação & Tutorial"
	_kaelen_placa_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_kaelen_placa_sub.light_mask = 0
	_kaelen_placa_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kaelen_placa_sub.add_theme_font_size_override("font_size", 9)
	_kaelen_placa_sub.add_theme_color_override("font_color", Color(0.94, 0.90, 0.80))
	_kaelen_placa_sub.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_kaelen_placa_sub.add_theme_constant_override("outline_size", 3)
	vb.add_child(_kaelen_placa_sub)


func _sincronizar_kaelen_tutorial() -> void:
	var visivel_praca := not RunState.tutorial_concluido
	if _kaelen_npc != null:
		_kaelen_npc.visible = visivel_praca
	if _kaelen_placa != null:
		_kaelen_placa.visible = visivel_praca
	if _kaelen_placa_sub != null and visivel_praca:
		if not RunState.tutorial_treino_vencido:
			_kaelen_placa_sub.text = "[E] Etapa 1/6 · Regras & Combate de Treino"
		elif not RunState.tutorial_essencia_coletada:
			_kaelen_placa_sub.text = "Colete a Essência no chão [E]"
		elif not RunState.tutorial_xama_concluido:
			_kaelen_placa_sub.text = "Visite o Xamã ao lado [E]"
		elif not RunState.tutorial_boato_comprado:
			_kaelen_placa_sub.text = "[E] Etapa 4/6 · Taverna & 1º Boato"
		elif not RunState.tutorial_mercado_concluido:
			_kaelen_placa_sub.text = "[E] Etapa 5/6 · Mercado & Venda Segura"
		else:
			_kaelen_placa_sub.text = "[E] Etapa 6/6 · Selar Juramento (80g)"

	var destacar_xama := visivel_praca and RunState.tutorial_essencia_coletada and not RunState.tutorial_xama_concluido
	if _xama_destaque != null:
		_xama_destaque.visible = destacar_xama
	if _xama_placa_sub != null:
		_xama_placa_sub.text = "[E] TUTORIAL · Remover Essência de Treino!" if destacar_xama else "[E] Extrair & Gerenciar 5 Slots"

	var destacar_taverna := visivel_praca and RunState.tutorial_xama_concluido and not RunState.tutorial_boato_comprado
	if _taverna_destaque != null:
		_taverna_destaque.visible = destacar_taverna

	var destacar_mercador := visivel_praca and RunState.tutorial_boato_comprado and not RunState.tutorial_mercado_concluido
	if _mercador_destaque != null:
		_mercador_destaque.visible = destacar_mercador
	if destacar_mercador:
		RunState.garantir_sucata_tutorial()
	_sincronizar_tutorial_undertale()

	var mostrar_ess := visivel_praca and RunState.tutorial_treino_vencido and not RunState.tutorial_essencia_coletada
	if mostrar_ess:
		if _essencia_treino_no == null or not is_instance_valid(_essencia_treino_no):
			_essencia_treino_no = CENA_ESSENCE_DROP.instantiate() as EssenceDrop
			_essencia_treino_no.name = "EssenciaTreinoDrop"
			_essencia_treino_no.position = POS_ESSENCIA_TREINO
			_essencia_treino_no.z_index = 4
			_essencia_treino_no.remover_fundo_preto = true
			_essencia_treino_no.definir_raridade(EssenceDrop.Raridade.COMUM)
			_essencia_treino_no.definir_escala_sprite(Vector2(0.75, 0.75))
			ysort_area.add_child(_essencia_treino_no)
		if _essencia_treino_placa == null or not is_instance_valid(_essencia_treino_placa):
			_essencia_treino_placa = Node2D.new()
			_essencia_treino_placa.position = POS_ESSENCIA_TREINO + Vector2(0.0, -34.0)
			_essencia_treino_placa.z_index = 14
			world.add_child(_essencia_treino_placa)
			var l_es := Label.new()
			l_es.text = "[E] Essência de Treino"
			l_es.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l_es.custom_minimum_size = Vector2(150, 0)
			l_es.position = Vector2(-75, -10)
			l_es.light_mask = 0
			l_es.add_theme_font_size_override("font_size", 10)
			l_es.add_theme_color_override("font_color", Color(0.95, 0.96, 1.0))
			l_es.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.98))
			l_es.add_theme_constant_override("outline_size", 4)
			_essencia_treino_placa.add_child(l_es)
	else:
		if _essencia_treino_no != null and is_instance_valid(_essencia_treino_no):
			_essencia_treino_no.queue_free()
			_essencia_treino_no = null
		if _essencia_treino_placa != null and is_instance_valid(_essencia_treino_placa):
			_essencia_treino_placa.queue_free()
			_essencia_treino_placa = null


func _instanciar_fogo(pos: Vector2, estilo: String, energia: float, escala_luz: float, fase: float) -> AnimatedFire:
	var fogo := CENA_FOGO.instantiate() as AnimatedFire
	fogo.position = pos
	fogo.configurar(estilo, energia, escala_luz, fase)
	ysort_area.add_child(fogo)
	_fogos_animados.append(fogo)
	return fogo


func _adicionar_luz_ambiente(pos: Vector2, cor: Color, energia: float, escala_luz: float, fase: float) -> PointLight2D:
	var luz := PointLight2D.new()
	luz.position = pos
	luz.texture = PixelArt.gerar_textura_luz(96)
	luz.color = cor
	luz.energy = energia
	luz.texture_scale = escala_luz
	luz.shadow_enabled = false
	world.add_child(luz)
	_luzes_flicker.append({"luz": luz, "base": energia, "escala": escala_luz, "fase": fase})
	return luz


func _adicionar_placa_area(pos: Vector2, titulo: String, subtitulo: String, cor_detalhe: Color) -> void:
	var ancora := Node2D.new()
	ancora.name = "Placa_" + titulo.replace(" ", "_")
	ancora.position = pos
	ancora.z_index = 12
	world.add_child(ancora)

	var placa := PanelContainer.new()
	placa.light_mask = 0
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.035, 0.038, 0.052, 0.88)
	estilo.border_color = Color(cor_detalhe.r, cor_detalhe.g, cor_detalhe.b, 0.82)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(3)
	estilo.content_margin_left = 10
	estilo.content_margin_right = 10
	estilo.content_margin_top = 4
	estilo.content_margin_bottom = 4
	placa.add_theme_stylebox_override("panel", estilo)
	placa.custom_minimum_size = Vector2(184, 0)
	placa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	placa.position = Vector2(-92, -20)
	ancora.position = Vector2(clampf(ancora.position.x, 150.0, 1280.0), clampf(ancora.position.y, 134.0, 742.0))
	ancora.add_child(placa)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.add_child(vb)

	var rot_t := Label.new()
	rot_t.text = titulo
	rot_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot_t.light_mask = 0
	rot_t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rot_t.add_theme_font_size_override("font_size", 11)
	rot_t.add_theme_color_override("font_color", cor_detalhe)
	rot_t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.98))
	rot_t.add_theme_constant_override("outline_size", 4)
	vb.add_child(rot_t)

	var rot_s := Label.new()
	rot_s.text = subtitulo
	rot_s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot_s.light_mask = 0
	rot_s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rot_s.add_theme_font_size_override("font_size", 9)
	rot_s.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82))
	rot_s.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	rot_s.add_theme_constant_override("outline_size", 3)
	vb.add_child(rot_s)


# ---------------------------------------------------------------- áreas de interação

func _conectar_areas() -> void:
	area_taverna.area_entered.connect(func(a: Area2D) -> void: _ao_entrar_area("taverna", a))
	area_taverna.area_exited.connect(func(a: Area2D) -> void: _ao_sair_area("taverna", a))
	area_mercador.area_entered.connect(func(a: Area2D) -> void: _ao_entrar_area("mercador", a))
	area_mercador.area_exited.connect(func(a: Area2D) -> void: _ao_sair_area("mercador", a))
	area_cemiterio.area_entered.connect(func(a: Area2D) -> void: _ao_entrar_area("cemiterio", a))
	area_cemiterio.area_exited.connect(func(a: Area2D) -> void: _ao_sair_area("cemiterio", a))
	area_portao.area_entered.connect(func(a: Area2D) -> void: _ao_entrar_area("portao", a))
	area_portao.area_exited.connect(func(a: Area2D) -> void: _ao_sair_area("portao", a))
	area_santuario.area_entered.connect(func(a: Area2D) -> void: _ao_entrar_area("santuario", a))
	area_santuario.area_exited.connect(func(a: Area2D) -> void: _ao_sair_area("santuario", a))


func _ao_entrar_area(id: String, outra: Area2D) -> void:
	if outra != area_jogador:
		return
	_ponto_atual = id
	_atualizar_prompt()


func _ao_sair_area(id: String, outra: Area2D) -> void:
	if outra != area_jogador:
		return
	if _ponto_atual == id:
		_ponto_atual = _detectar_ponto_proximo()
		_atualizar_prompt()


func _detectar_ponto_proximo() -> String:
	var pos := player_actor.position
	if _essencia_treino_no != null and is_instance_valid(_essencia_treino_no) and pos.distance_to(POS_ESSENCIA_TREINO) <= 68.0:
		return "essencia_treino"
	if pos.distance_to(POS_XAMA) <= 78.0:
		return "xama"
	if not RunState.tutorial_concluido and pos.distance_to(POS_KAELEN_PRACA) <= 84.0:
		return "kaelen"
	if pos.distance_to(marker_taverna.position) <= 78.0:
		return "taverna"
	if pos.distance_to(marker_mercador.position) <= 78.0:
		return "mercador"
	if pos.distance_to(marker_cemiterio.position) <= 78.0:
		return "cemiterio"
	if pos.distance_to(marker_portao.position) <= 84.0:
		return "portao"
	if pos.distance_to(marker_santuario.position) <= 80.0:
		return "santuario"
	return ""


# ---------------------------------------------------------------- protagonista solo na cidade

func _sincronizar_seguidores(_reposicionar := false) -> void:
	# Na cidade o protagonista caminha solo; aliados contratados ficam registrados na party
	# e aparecem nos retratos da HUD, prontos para o embarque no Labirinto.
	_seguidores.clear()
	_atualizar_hud()


func _teletransportar_para(destino_marker: Marker2D, ponto_id: String) -> void:
	if destino_marker == null:
		return
	_fechar_mapa_rapido()
	_fechar_modal()
	player_actor.teletransportar_cidade(destino_marker.position)
	_ponto_atual = ponto_id
	_atualizar_prompt()
	_mostrar_mensagem("Teleportado para %s." % _nome_ponto(ponto_id))


# ---------------------------------------------------------------- UI base

func _construir_ui() -> void:
	# Barra superior gótica compacta (Ouro, Baú e Retratos dos até 4 membros da party)
	_hud_topo = PanelContainer.new()
	_hud_topo.theme = _tema
	_hud_topo.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.95))
	_hud_topo.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	_hud_topo.custom_minimum_size = Vector2(540, 0)
	ui_layer.add_child(_hud_topo)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	_hud_topo.add_child(col)

	var linha_topo := HBoxContainer.new()
	linha_topo.add_theme_constant_override("separation", 14)
	col.add_child(linha_topo)

	var tit := ThemeFactory.titulo("REFÚGIO DA CIDADE", 12, ThemeFactory.COR_DESTAQUE, 3)
	linha_topo.add_child(tit)

	_lbl_ouro = ThemeFactory.rotulo("Ouro: 120 · Baú: 0", 11, Color(0.96, 0.80, 0.36))
	linha_topo.add_child(_lbl_ouro)

	_lbl_party = ThemeFactory.rotulo("Grupo 1/4", 11, ThemeFactory.COR_TEXTO_FRACO)
	_lbl_party.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_party.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	linha_topo.add_child(_lbl_party)

	_hud_party_retratos = HBoxContainer.new()
	_hud_party_retratos.add_theme_constant_override("separation", 6)
	col.add_child(_hud_party_retratos)

	_lbl_msg = ThemeFactory.rotulo("", 10, ThemeFactory.COR_TEXTO_FRACO)
	_lbl_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_lbl_msg)

	# Atalhos no topo direito (gótico compacto)
	var painel_atalhos := PanelContainer.new()
	painel_atalhos.theme = _tema
	painel_atalhos.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_interno())
	painel_atalhos.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	painel_atalhos.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	ui_layer.add_child(painel_atalhos)
	var dicas := ThemeFactory.rotulo("WASD mover · E interagir · M mapa rápido · I equipamento · C essências · Esc menu", 10, ThemeFactory.COR_TEXTO_FRACO)
	painel_atalhos.add_child(dicas)

	# Prompt gótico discreto inferior central ([E] Interagir)
	_prompt_box = PanelContainer.new()
	_prompt_box.theme = _tema
	_prompt_box.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.045, 0.042, 0.056, 0.94), ThemeFactory.COR_DESTAQUE))
	_prompt_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 26)
	_prompt_box.visible = false
	ui_layer.add_child(_prompt_box)

	_prompt = ThemeFactory.rotulo("", 12, ThemeFactory.COR_DESTAQUE)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_box.add_child(_prompt)

	# Modal genérico dos 4 pontos de interação
	_modal_fundo = ColorRect.new()
	_modal_fundo.theme = _tema
	_modal_fundo.color = Color(0.01, 0.012, 0.018, 0.78)
	_modal_fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_fundo.visible = false
	ui_layer.add_child(_modal_fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_fundo.add_child(centro)

	_modal_painel = PanelContainer.new()
	_modal_painel.custom_minimum_size = Vector2(720, 440)
	_modal_painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(ThemeFactory.COR_PAINEL, ThemeFactory.COR_BORDA_CLARA))
	centro.add_child(_modal_painel)

	var col_m := VBoxContainer.new()
	col_m.add_theme_constant_override("separation", 10)
	_modal_painel.add_child(col_m)

	var cab := HBoxContainer.new()
	col_m.add_child(cab)
	var tit_box := VBoxContainer.new()
	tit_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(tit_box)
	_modal_titulo = ThemeFactory.titulo("", 18, ThemeFactory.COR_DESTAQUE, 3)
	tit_box.add_child(_modal_titulo)
	_modal_subtitulo = ThemeFactory.rotulo("", 11, ThemeFactory.COR_TEXTO_FRACO)
	tit_box.add_child(_modal_subtitulo)

	var btn_fechar := Button.new()
	btn_fechar.name = "BtnFecharModal"
	btn_fechar.text = "Fechar (Esc)"
	btn_fechar.custom_minimum_size = Vector2(106, 30)
	btn_fechar.pressed.connect(_fechar_modal)
	cab.add_child(btn_fechar)

	col_m.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col_m.add_child(scroll)

	_modal_conteudo = VBoxContainer.new()
	_modal_conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_conteudo.add_theme_constant_override("separation", 8)
	scroll.add_child(_modal_conteudo)

	# Overlay Mapa Rápido (M)
	_construir_mapa_rapido()

	# Arena de combate de treino (BattleOverlay) para a Etapa 1 do tutorial de Kaelen
	_batalha_treino = BattleOverlay.new()
	_batalha_treino.name = "BatalhaTreino"
	_batalha_treino.theme = _tema
	_batalha_treino.z_index = 45
	_batalha_treino.visible = false
	_batalha_treino.batalha_encerrada.connect(_ao_encerrar_treino)
	_batalha_treino.acao_tutorial_combate.connect(_ao_acao_tutorial_combate)
	ui_layer.add_child(_batalha_treino)

	# Modal de Negociação com NPCs do grupo (sem abrir o inventário deles)
	_negociacao_modal = NpcTradeModal.new()
	_negociacao_modal.name = "NegociacaoAliadosCidade"
	_negociacao_modal.theme = _tema
	_negociacao_modal.z_index = 46
	_negociacao_modal.negociacao_concluida.connect(func(res: Dictionary) -> void:
		_mostrar_mensagem(String(res.get("texto", "Negociação concluída.")))
		if bool(res.get("ok", false)) and (not RunState.tutorial_concluido) and RunState.tutorial_boato_comprado and (not RunState.tutorial_mercado_concluido):
			RunState.tutorial_mercado_concluido = true
			if _tutorial != null:
				_tutorial.notificar_acao("mercado_venda")
			_sincronizar_kaelen_tutorial()
		_atualizar_hud()
	)
	_negociacao_modal.fechado.connect(func() -> void:
		_atualizar_hud()
		_atualizar_prompt()
	)
	ui_layer.add_child(_negociacao_modal)


func _construir_mapa_rapido() -> void:
	_mapa_overlay = ColorRect.new()
	_mapa_overlay.theme = _tema
	(_mapa_overlay as ColorRect).color = Color(0.008, 0.008, 0.014, 0.78)
	_mapa_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mapa_overlay.visible = false
	ui_layer.add_child(_mapa_overlay)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mapa_overlay.add_child(centro)

	# Estilo Pergaminho Antigo envelhecido
	var estilo_perg := StyleBoxFlat.new()
	estilo_perg.bg_color = Color(0.755, 0.675, 0.510, 0.985)
	estilo_perg.border_color = Color(0.245, 0.175, 0.105, 1.0)
	estilo_perg.set_border_width_all(3)
	estilo_perg.set_corner_radius_all(6)
	estilo_perg.shadow_color = Color(0.0, 0.0, 0.0, 0.72)
	estilo_perg.shadow_size = 14
	estilo_perg.content_margin_left = 20
	estilo_perg.content_margin_right = 20
	estilo_perg.content_margin_top = 16
	estilo_perg.content_margin_bottom = 16

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(560, 380)
	painel.add_theme_stylebox_override("panel", estilo_perg)
	centro.add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	painel.add_child(col)

	var cor_tinta := Color(0.175, 0.125, 0.075, 1.0)
	var cor_tinta_suave := Color(0.320, 0.240, 0.150, 1.0)

	var tit := ThemeFactory.titulo("CARTA DO REFÚGIO", 18, cor_tinta, 4)
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tit.remove_theme_color_override("font_shadow_color")
	col.add_child(tit)

	var subt := ThemeFactory.rotulo("Clique em um marco no pergaminho para viajar rapidamente com o grupo", 10, cor_tinta_suave)
	subt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(subt)

	# Área cartográfica com estradas desenhadas e os 4 ícones clicáveis em seus quadrantes
	var carta := PanelContainer.new()
	carta.custom_minimum_size = Vector2(512, 240)
	var estilo_carta := StyleBoxFlat.new()
	estilo_carta.bg_color = Color(0.815, 0.740, 0.580, 0.96)
	estilo_carta.border_color = Color(0.360, 0.265, 0.165, 0.95)
	estilo_carta.set_border_width_all(2)
	estilo_carta.set_corner_radius_all(3)
	carta.add_theme_stylebox_override("panel", estilo_carta)
	col.add_child(carta)

	var mapa_canvas := Control.new()
	mapa_canvas.custom_minimum_size = Vector2(500, 268)
	carta.add_child(mapa_canvas)

	# Estradas de tinta no pergaminho ligando a Praça Central aos marcos + Trilha Norte
	var linha_h := ColorRect.new()
	linha_h.position = Vector2(76, 151)
	linha_h.size = Vector2(348, 4)
	linha_h.color = Color(0.42, 0.31, 0.20, 0.65)
	mapa_canvas.add_child(linha_h)

	var linha_v := ColorRect.new()
	linha_v.position = Vector2(248, 46)
	linha_v.size = Vector2(4, 178)
	linha_v.color = Color(0.42, 0.31, 0.20, 0.65)
	mapa_canvas.add_child(linha_v)

	var praca_lbl := ThemeFactory.rotulo("✦ PRAÇA", 9, cor_tinta_suave)
	praca_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	praca_lbl.position = Vector2(210, 144)
	praca_lbl.custom_minimum_size = Vector2(80, 18)
	mapa_canvas.add_child(praca_lbl)

	var btn_xama_map := Button.new()
	btn_xama_map.text = "XAMÃ (Essências)"
	btn_xama_map.position = Vector2(182, 134)
	btn_xama_map.custom_minimum_size = Vector2(136, 36)
	btn_xama_map.size = Vector2(136, 36)
	btn_xama_map.add_theme_font_size_override("font_size", 10)
	btn_xama_map.add_theme_color_override("font_color", Color(0.94, 0.88, 1.0))
	btn_xama_map.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.24, 0.14, 0.36, 0.96), Color(0.74, 0.48, 0.98)))
	btn_xama_map.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.36, 0.22, 0.52, 0.98), Color(0.90, 0.72, 1.0)))
	btn_xama_map.pressed.connect(func() -> void:
		_fechar_mapa_rapido()
		_fechar_modal()
		player_actor.teletransportar_cidade(POS_XAMA + Vector2(28.0, 26.0))
		_ponto_atual = "xama"
		_atualizar_prompt()
		_mostrar_mensagem("Teleportado para o Xamã das Essências.")
	)
	mapa_canvas.add_child(btn_xama_map)

	var destinos := [
		["CAMINHO DOS ANCIÕES", "Santuário de Classe", marker_santuario, "santuario", Vector2(146, 8), ElderArt.textura_anciao("guerreiro"), Vector2(208, 48)],
		["TAVERNA", "Recrutamento", marker_taverna, "taverna", Vector2(26, 70), CityArt.gerar_taverna(), Vector2(184, 62)],
		["MERCADOR & BAÚ", "Loja · Reparo · Baú", marker_mercador, "mercador", Vector2(292, 70), CityArt.gerar_mercador(), Vector2(184, 62)],
		["CEMITÉRIO", "Memorial dos Caídos", marker_cemiterio, "cemiterio", Vector2(26, 188), CityArt.gerar_cemiterio(), Vector2(184, 62)],
		["PORTÃO", "Entrada do Labirinto", marker_portao, "portao", Vector2(292, 188), CityArt.gerar_portao_labirinto(), Vector2(184, 62)],
	]
	for item in destinos:
		var b := Button.new()
		b.text = ""
		b.position = item[4]
		var tam_b: Vector2 = item[6]
		b.custom_minimum_size = tam_b
		b.size = tam_b
		b.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.71, 0.62, 0.45, 0.95), Color(0.30, 0.21, 0.13)))
		b.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.84, 0.74, 0.54, 0.98), Color(0.55, 0.34, 0.12)))
		var hb_m := HBoxContainer.new()
		hb_m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		hb_m.add_theme_constant_override("separation", 6)
		hb_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(hb_m)
		var ic_m := TextureRect.new()
		ic_m.texture = item[5]
		ic_m.custom_minimum_size = Vector2(46, 46)
		ic_m.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic_m.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic_m.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb_m.add_child(ic_m)
		var vb_m := VBoxContainer.new()
		vb_m.alignment = BoxContainer.ALIGNMENT_CENTER
		vb_m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb_m.add_child(vb_m)
		var lt_m := ThemeFactory.rotulo(String(item[0]), 11, cor_tinta)
		lt_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb_m.add_child(lt_m)
		var ls_m := ThemeFactory.rotulo(String(item[1]), 9, cor_tinta_suave)
		ls_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb_m.add_child(ls_m)
		var mk: Marker2D = item[2]
		var pid := String(item[3])
		b.pressed.connect(func() -> void: _teletransportar_para(mk, pid))
		mapa_canvas.add_child(b)

	var fechar := Button.new()
	fechar.text = "Fechar Pergaminho (M / Esc)"
	fechar.custom_minimum_size = Vector2(0, 32)
	fechar.add_theme_color_override("font_color", cor_tinta)
	fechar.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.68, 0.59, 0.43, 0.95), Color(0.30, 0.21, 0.13)))
	fechar.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.80, 0.70, 0.52, 0.98), Color(0.45, 0.30, 0.14)))
	fechar.pressed.connect(_fechar_mapa_rapido)
	col.add_child(fechar)


# ---------------------------------------------------------------- input e controle

func _process(delta: float) -> void:
	_tempo_cidade += delta
	# Oscilação (flicker) orgânica nas luzes dos 4 cantos
	for item in _luzes_flicker:
		var luz: PointLight2D = item["luz"]
		var base: float = item["base"]
		var escala_b: float = float(item.get("escala", luz.texture_scale))
		var fase: float = item["fase"]
		var onda := 0.93 + 0.05 * sin(_tempo_cidade * 4.8 + fase) + 0.02 * sin(_tempo_cidade * 10.7 + fase * 1.7)
		luz.energy = base * onda
		luz.texture_scale = escala_b * (0.97 + 0.03 * sin(_tempo_cidade * 3.6 + fase))
	# Brilho pulsante nas runas do Portão do Labirinto
	if _luz_runas != null:
		var pulso_r := 0.72 + 0.28 * (0.5 + 0.5 * sin(_tempo_cidade * 2.8))
		_luz_runas.energy = 0.72 + 0.48 * pulso_r
	# Névoa sutil em 2 camadas deslizando lentamente sobre o Cemitério
	if _nevoa_cemiterio != null:
		_nevoa_cemiterio.position = Vector2(316.0 + sin(_tempo_cidade * 0.36) * 20.0, 604.0 + cos(_tempo_cidade * 0.28) * 6.0)
		_nevoa_cemiterio.modulate.a = 0.64 + 0.18 * sin(_tempo_cidade * 0.55)
	if _nevoa_cemiterio_2 != null:
		_nevoa_cemiterio_2.position = Vector2(376.0 + cos(_tempo_cidade * 0.31) * 18.0, 648.0 + sin(_tempo_cidade * 0.24) * 5.0)
		_nevoa_cemiterio_2.modulate.a = 0.50 + 0.18 * cos(_tempo_cidade * 0.48)
	# Troca frente/costas do Xamã (a animação de 4 frames e respiração idle rodam via SpriteAnimator2D)
	if _xama_corpo != null and _xama_npc != null:
		var mostrar_costas := player_actor != null and player_actor.position.y < _xama_npc.position.y - 12.0
		if mostrar_costas != _xama_costas_ativo:
			_xama_costas_ativo = mostrar_costas
			var nova_tex := ElderArt.textura_xama_sheet(mostrar_costas)
			if _xama_anim != null:
				_xama_anim.trocar_textura_spritesheet(nova_tex)
			else:
				_xama_corpo.texture = nova_tex
	if _xama_destaque != null and _xama_destaque.visible:
		_xama_destaque.position.y = POS_XAMA.y - 112.0 + sin(_tempo_cidade * 5.0) * 4.0
		_xama_destaque.modulate.a = 0.72 + 0.28 * (0.5 + 0.5 * sin(_tempo_cidade * 5.5))

	var bloqueado := _esta_bloqueado()
	player_actor.bloqueio_movimento_cidade = bloqueado
	if not bloqueado:
		var prox := _detectar_ponto_proximo()
		if prox != _ponto_atual:
			_ponto_atual = prox
			_atualizar_prompt()


func _esta_bloqueado() -> bool:
	if _modal_fundo == null or _mapa_overlay == null:
		return false
	var em_treino := _batalha_treino != null and _batalha_treino.visible
	var em_negociacao := _negociacao_modal != null and _negociacao_modal.visible
	return _modal_fundo.visible or _mapa_overlay.visible or ficha.visible or inventario_tela.visible or em_treino or em_negociacao


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.echo:
		return
	if evento.is_action_pressed("ui_cancel"):
		if _batalha_treino != null and _batalha_treino.visible:
			get_viewport().set_input_as_handled()
			return
		if _modal_fundo.visible:
			_fechar_modal()
		elif _mapa_overlay.visible:
			_fechar_mapa_rapido()
		elif ficha.visible:
			ficha.fechar()
		elif inventario_tela.visible:
			inventario_tela.visible = false
		else:
			RunState.salvar_run()
			get_tree().change_scene_to_file(CENA_MENU)
		get_viewport().set_input_as_handled()
		return
	if evento.is_action_pressed("minimapa"):
		if _modal_fundo.visible or ficha.visible or inventario_tela.visible:
			return
		_mapa_overlay.visible = not _mapa_overlay.visible
		get_viewport().set_input_as_handled()
		return
	if OS.is_debug_build() and evento is InputEventKey and (evento as InputEventKey).pressed and (evento as InputEventKey).keycode == KEY_F9 and not _esta_bloqueado():
		_testar_combate_cerbero()
		get_viewport().set_input_as_handled()
		return
	var eh_tab := evento is InputEventKey and (evento as InputEventKey).pressed and (evento as InputEventKey).keycode == KEY_TAB
	if evento.is_action_pressed("inventario") or eh_tab:
		if _modal_fundo.visible or _mapa_overlay.visible:
			return
		if ficha.visible:
			ficha.fechar()
		inventario_tela.alternar(RunState, "equipamento")
		get_viewport().set_input_as_handled()
		return
	if evento.is_action_pressed("ficha"):
		if _modal_fundo.visible or _mapa_overlay.visible:
			return
		if ficha.visible:
			ficha.fechar()
		inventario_tela.alternar(RunState, "essencias")
		get_viewport().set_input_as_handled()
		return
	if evento.is_action_pressed("interagir") and not _esta_bloqueado():
		var ponto := _ponto_atual if _ponto_atual != "" else _detectar_ponto_proximo()
		if ponto != "":
			abrir_ponto(ponto)
			get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- abertura dos 4 pontos

func abrir_ponto(ponto_id: String) -> void:
	if ponto_id == "santuario":
		_entrar_santuario()
		return
	if ponto_id == "taverna":
		_entrar_taverna()
		return
	if ponto_id == "essencia_treino":
		_coletar_essencia_treino()
		return
	_painel_aberto = ponto_id
	if ponto_id == "portao":
		_confirmou_portao_cansado = false
	_modal_fundo.visible = true
	AudioManager.play_sfx("ui_open", false, -5.0)
	_reconstruir_modal()


func _entrar_taverna() -> void:
	AudioManager.tocar("porta", -4.0, 0.05)
	RunState.salvar_run()
	var cena := ResourceLoader.load(CENA_TAVERNA) as PackedScene
	if cena == null:
		push_error("Falha ao carregar cena da Taverna: " + CENA_TAVERNA)
		_mostrar_mensagem("Erro ao abrir a Taverna.")
		return
	get_tree().call_deferred("change_scene_to_packed", cena)


func _entrar_santuario() -> void:
	var alvo: PlayerCharacter = RunState.player if RunState.player != null else RunState.protagonista()
	RunState.santuario_classe_id = alvo.classe_id if alvo != null else RunState.classe_id
	var cena := ResourceLoader.load(CENA_SANTUARIO) as PackedScene
	if cena == null:
		push_error("Falha ao carregar cena do Santuário: " + CENA_SANTUARIO)
		_mostrar_mensagem("Erro ao abrir o Santuário. Recarregue o projeto no editor.")
		return
	get_tree().call_deferred("change_scene_to_packed", cena)


func _fechar_modal() -> void:
	_modal_fundo.visible = false
	_painel_aberto = ""
	AudioManager.play_sfx("ui_close", false, -5.0)
	_atualizar_hud()
	_atualizar_prompt()
	_sincronizar_tutorial_undertale()


func _fechar_mapa_rapido() -> void:
	_mapa_overlay.visible = false


func _reconstruir_modal() -> void:
	for filho in _modal_conteudo.get_children():
		_modal_conteudo.remove_child(filho)
		filho.queue_free()
	match _painel_aberto:
		"kaelen":
			_montar_painel_kaelen()
		"xama":
			_montar_painel_xama()
		"taverna":
			_montar_painel_taverna()
		"mercador":
			_montar_painel_mercador()
		"cemiterio":
			_montar_painel_cemiterio()
		"portao":
			_montar_painel_portao()
	_atualizar_hud()
	call_deferred("_sincronizar_tutorial_undertale")


# 0) ANCIÃO KAELEN — TUTORIAL COMPLETO NA PRAÇA INICIAL (4 ETAPAS + XAMÃ + JURAMENTO PAGO)
func _montar_painel_kaelen() -> void:
	var p: PlayerCharacter = RunState.protagonista()
	if p == null:
		return

	# Conclusão: Tutorial finalizado após selar Nível 1 (pago)
	if RunState.tutorial_concluido or (RunState.tutorial_fase_kaelen >= 6):
		_modal_titulo.text = "ANCIÃO KAELEN — PREPARAÇÃO CONCLUÍDA"
		_modal_subtitulo.text = "Tutorial completo · Portão do Labirinto liberado"
		var msg3 := ThemeFactory.rotulo(
			"\"Seu juramento de Nível 1 foi selado: %s.\n\nO Portão do Labirinto (Andar 1) está agora aberto para sua expedição. Retornarei ao meu posto no Santuário ao Norte — procure-me lá quando reunir Ouro e Essências para evoluir os níveis 2 a 5 da sua maestria.\"" % p.nome_caminho_anciao(),
			12,
			Color(0.95, 0.90, 0.78)
		)
		msg3.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_modal_conteudo.add_child(msg3)
		var btn_ok := Button.new()
		btn_ok.text = "Concluir Tutorial e Liberar Portão"
		btn_ok.custom_minimum_size = Vector2(0, 40)
		btn_ok.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.14, 0.22, 0.12, 0.96), Color(0.54, 0.88, 0.50)))
		btn_ok.pressed.connect(func() -> void:
			RunState.concluir_tutorial_kaelen(true)
			_sincronizar_kaelen_tutorial()
			_fechar_modal()
			_mostrar_mensagem("Tutorial da superfície concluído! Dicas rápidas continuarão no interior da Caverna (Andar 1).")
		)
		_modal_conteudo.add_child(btn_ok)
		return

	# Etapa 1/6: Regras de Sobrevivência, Ciclo 7 dias, Permadeath, Party de 4 e Combate de Treino (SEM Auto-Combate)
	if not RunState.tutorial_treino_vencido:
		_modal_titulo.text = "ANCIÃO KAELEN — INÍCIO DA PREPARAÇÃO"
		_modal_subtitulo.text = "Etapa 1/6 · Sobrevivência, 7 Dias, Permadeath, Party de 4 e Treino Manual"
		var cab_k := HBoxContainer.new()
		cab_k.add_theme_constant_override("separation", 12)
		_modal_conteudo.add_child(cab_k)
		var ic_k := TextureRect.new()
		ic_k.texture = ElderArt.textura_anciao("guerreiro")
		ic_k.custom_minimum_size = Vector2(56, 56)
		ic_k.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic_k.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic_k.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cab_k.add_child(ic_k)
		var fala1 := ThemeFactory.rotulo(
			"\"Antes de cruzar o Portão, memorize as leis do Labirinto:\n" +
			"• Sobrevivência & Ciclo de 7 Dias: gerencie Fome, Cansaço, Tocha e Sanidade. No fim do 7º dia o portal o puxa de volta — mas quem morre sofre PERMADEATH permanente no Cemitério!\n" +
			"• Combate Tático (2 Ações/Turno): você realiza 2 ações ofensivas por turno mirando partes do corpo. Ferimentos nos braços reduzem dano; nas pernas cortam movimento — cure na silhueta anatômica com Bandagens.\n" +
			"• Monte uma Party de 4 Membros: recrute na Taverna SEM MULTA de contrato. A divisão do saque ao fim da expedição é proporcional ao Poder Total de cada integrante.\n\n" +
			"Prove sua guarda em um combate de treino manual (Auto-Combate desativado no tutorial)!\"",
			11,
			Color(0.94, 0.90, 0.80)
		)
		fala1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fala1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cab_k.add_child(fala1)

		var esp_t := Control.new()
		esp_t.custom_minimum_size = Vector2(0, 18)
		_modal_conteudo.add_child(esp_t)

		var barra_b := HBoxContainer.new()
		barra_b.add_theme_constant_override("separation", 10)
		_modal_conteudo.add_child(barra_b)

		var btn_treino := Button.new()
		btn_treino.name = "BtnIniciarTreino"
		btn_treino.text = "Iniciar Combate de Treino (Manual)"
		btn_treino.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_treino.custom_minimum_size = Vector2(0, 40)
		btn_treino.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.18, 0.12, 0.05, 0.96), ThemeFactory.COR_DESTAQUE))
		btn_treino.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.28, 0.18, 0.07, 0.98), Color(1.0, 0.90, 0.56)))
		btn_treino.pressed.connect(_iniciar_combate_treino)
		barra_b.add_child(btn_treino)

		var btn_pular := Button.new()
		btn_pular.text = "Pular Tutorial"
		btn_pular.custom_minimum_size = Vector2(126, 40)
		btn_pular.pressed.connect(func() -> void:
			RunState.pular_tutorial_kaelen()
			_sincronizar_kaelen_tutorial()
			_fechar_modal()
			_mostrar_mensagem("Tutorial pulado (sem balões automáticos na caverna; Guia rápido [?] disponível no HUD).")
		)
		barra_b.add_child(btn_pular)
		return

	# Etapa 2/6: Level Up (manual vs Auto-Level NPC) + Coleta de Essência (e coleta automática por aliados)
	if not RunState.tutorial_essencia_coletada:
		_modal_titulo.text = "ANCIÃO KAELEN — LEVEL UP & ESSÊNCIA"
		_modal_subtitulo.text = "Etapa 2/6 · Evolução da Party e Essências no chão"
		var msg_e := ThemeFactory.rotulo(
			"\"Excelente combate! Você atingiu o Nível %d e ganhou pontos de atributo — abra a Ficha [I / TAB] para distribuí-los manualmente.\n" % p.nivel +
			"• Auto-Level dos Aliados: seus NPCs contratados sobem de nível SOZINHOS ao acumular XP, distribuindo atributos pela classe e elevando seu Poder Total automaticamente!\n" +
			"• Essências & Coleta de Aliados: monstros podem deixar Essências no chão. Se você não coletar a tempo no Labirinto, um aliado cuja build combine com ela a absorverá automaticamente.\n\n" +
			"Agora aproxime-se da Essência de Treino brilhando ao meu lado e pressione [E] para absorvê-la!\"",
			11,
			Color(0.94, 0.90, 0.80)
		)
		msg_e.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_modal_conteudo.add_child(msg_e)
		var hb2 := HBoxContainer.new()
		hb2.add_theme_constant_override("separation", 8)
		_modal_conteudo.add_child(hb2)
		var btn_ficha := Button.new()
		btn_ficha.text = "Abrir Ficha [I] (+%d pts)" % p.pontos_atributo if p.pontos_atributo > 0 else "Ver Ficha [I]"
		btn_ficha.custom_minimum_size = Vector2(190, 36)
		btn_ficha.pressed.connect(func() -> void:
			_fechar_modal()
			inventario_tela.abrir(RunState, "equipamento")
		)
		hb2.add_child(btn_ficha)
		var btn_col := Button.new()
		btn_col.name = "BtnColetarEssencia"
		btn_col.text = "Coletar Essência de Treino agora"
		btn_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_col.custom_minimum_size = Vector2(0, 36)
		btn_col.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.14, 0.14, 0.24, 0.96), Color(0.68, 0.82, 1.0)))
		btn_col.pressed.connect(func() -> void:
			_fechar_modal()
			_coletar_essencia_treino()
		)
		hb2.add_child(btn_col)
		return

	# Etapa 3/6: Visita Obrigatória ao NPC Xamã para remover a essência de treino e aprender os 5 slots
	if not RunState.tutorial_xama_concluido:
		_modal_titulo.text = "ANCIÃO KAELEN — VISITA AO XAMÃ"
		_modal_subtitulo.text = "Etapa 3/6 · Gerenciamento dos 5 Slots de Essência"
		var msg_x := ThemeFactory.rotulo(
			"\"Você absorveu sua primeira Essência em um dos seus 5 slots fixos! Mas cuidado: uma vez ocupados, os slots NÃO podem ser trocados livremente no Labirinto.\n\n" +
			"Para extrair uma Essência indesejada e liberar espaço para almas mais poderosas, procure o XAMÃ — RITUAL DE ESSÊNCIAS aqui na praça (com chifres e cajado de chama ciano logo acima) e pressione [E].\n" +
			"Extraia sua Essência de Treino com o Xamã (taxa simbólica de 20 Ouro no tutorial) e volte a falar comigo!\"",
			11,
			Color(0.94, 0.90, 0.84)
		)
		msg_x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_modal_conteudo.add_child(msg_x)
		var btn_ir_xama := Button.new()
		btn_ir_xama.text = "Ir até o Xamã das Essências agora"
		btn_ir_xama.custom_minimum_size = Vector2(0, 38)
		btn_ir_xama.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.22, 0.12, 0.34, 0.96), Color(0.80, 0.56, 1.0)))
		btn_ir_xama.pressed.connect(func() -> void:
			_fechar_modal()
			player_actor.teletransportar_cidade(POS_XAMA + Vector2(28.0, 26.0))
			_ponto_atual = "xama"
			_atualizar_prompt()
			abrir_ponto("xama")
		)
		_modal_conteudo.add_child(btn_ir_xama)
		return

	# Etapa 4/6: Taverna & Compra do Primeiro Boato com o Taverneiro
	if not RunState.tutorial_boato_comprado:
		_modal_titulo.text = "ANCIÃO KAELEN — TAVERNA & BOATOS"
		_modal_subtitulo.text = "Etapa 4/6 · Informação salva vidas no Labirinto"
		var msg_b := ThemeFactory.rotulo(
			"\"Domínio das Essências comprovado! Antes de selar seu juramento, entre na TAVERNA (a noroeste da praça) e converse com o Taverneiro [E].\n\n" +
			"• Boatos & Rumores: a cada expedição, o Taverneiro vende boatos com preços aleatórios em Ouro — de pontos seguros de suprimentos até emboscadas, armadilhas e fraquezas do Hobgoblin Lendário e do Cérbero.\n" +
			"• Na Taverna você também recruta companheiros (vendo Nível, Classe, Poder Total e Cansaço) e descansa toda a party junto à Lareira.\n\n" +
			"Entre na Taverna e compre seu primeiro Boato (há um rumor acessível no tutorial que marca um ponto útil no Andar 1), depois volte a falar comigo!\"",
			11,
			Color(0.95, 0.90, 0.80)
		)
		msg_b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_modal_conteudo.add_child(msg_b)
		var btn_ir_tav := Button.new()
		btn_ir_tav.name = "BtnIrTavernaTutorial"
		btn_ir_tav.text = "Entrar na Taverna agora (Comprar 1º Boato)"
		btn_ir_tav.custom_minimum_size = Vector2(0, 38)
		btn_ir_tav.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.20, 0.14, 0.05, 0.96), ThemeFactory.COR_DESTAQUE))
		btn_ir_tav.pressed.connect(func() -> void:
			_fechar_modal()
			_entrar_taverna()
		)
		_modal_conteudo.add_child(btn_ir_tav)
		return

	# Etapa 5/6: Mercado & Venda Automática Segura de Sucata (ou Venda a Aliados)
	if not RunState.tutorial_mercado_concluido:
		RunState.garantir_sucata_tutorial()
		_modal_titulo.text = "ANCIÃO KAELEN — MERCADO & ECONOMIA SEGURA"
		_modal_subtitulo.text = "Etapa 5/6 · Vender Sucata automaticamente (protegendo itens úteis/raros) ou negociar com Aliados"
		var msg_m := ThemeFactory.rotulo(
			"\"Ótimo boato! Agora aprenda a lucrar com segurança antes de descer:\n\n" +
			"• Venda Automática de Sucata: no Mercador & Baú [E] (a nordeste), use o botão 'Vender Sucata' para vender apenas lixo comum e carne podre (+1 Gold), protegendo estritamente tochas, giz, comida fresca, poções, bandagens, essências, itens equipados, favoritos e raros!\n" +
			"• Venda a Aliados: você também pode vender itens diretamente aos companheiros contratados pelo valor justo.\n\n" +
			"Coloquei um resto de carne podre na sua mochila para teste — vá ao Mercador [E] e conclua uma venda de sucata (ou entrega a um aliado) para avançar!\"",
			11,
			Color(0.95, 0.90, 0.80)
		)
		msg_m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_modal_conteudo.add_child(msg_m)
		var btn_ir_merc := Button.new()
		btn_ir_merc.name = "BtnIrMercadorTutorial"
		btn_ir_merc.text = "Ir ao Mercador agora (Testar Vender Sucata)"
		btn_ir_merc.custom_minimum_size = Vector2(0, 38)
		btn_ir_merc.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.20, 0.14, 0.05, 0.96), ThemeFactory.COR_DESTAQUE))
		btn_ir_merc.pressed.connect(func() -> void:
			_fechar_modal()
			player_actor.teletransportar_cidade(marker_mercador.position + Vector2(-24.0, 26.0))
			_ponto_atual = "mercador"
			_atualizar_prompt()
			abrir_ponto("mercador")
		)
		_modal_conteudo.add_child(btn_ir_merc)
		return

	# Etapa 6/6: Descanso Coletivo, Economia + Selamento PAGO do Nível 1 (NÃO gratuito · 80 Ouro)
	var custo_nv1 := ElderPathDB.custo_selar_nivel_1()
	_modal_titulo.text = "CAMINHOS DO ANCIÃO — JURAMENTO DE NÍVEL 1"
	_modal_subtitulo.text = "Etapa 6/6 · %s (%s) · Custo obrigatório: %d Ouro (Seu Ouro: %d) · Nv 2–5 ocultos" % [
		p.nome, p.classe_base, custo_nv1, RunState.ouro
	]
	var fala2 := ThemeFactory.rotulo(
		"\"Preparação quase completa! Duas últimas lições antes do seu juramento:\n" +
		"• Cansaço & Descanso Coletivo: fique atento ao aviso de aliado cansado — ao acampar/descansar [F], TODA a party descansa junta e recupera vigor.\n" +
		"• Economia da Cidade: o Mercador renova o estoque entre runs, você pode vender itens diretamente aos seus aliados (se aceitarem e tiverem ouro) e descartar carne podre rende +1 Ouro.\n\n" +
		"Agora sele o Nível 1 de um único Caminho do Ancião mediante oferenda de %d Ouro (não é gratuito). Os níveis 2 a 5 permanecem ocultos (???) até evoluir no Santuário.\"" % custo_nv1,
		11,
		Color(0.94, 0.90, 0.80)
	)
	fala2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_conteudo.add_child(fala2)

	var trilhas := ElderPathDB.trilhas_da_classe(p.classe_id)
	var pode_pagar := RunState.ouro >= custo_nv1
	var idx_tr := 0
	for tr_v in trilhas:
		var tr: Dictionary = tr_v
		var tid := String(tr.get("id", ""))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.06, 0.062, 0.078, 0.94), ThemeFactory.COR_BORDA_CLARA))
		_modal_conteudo.add_child(card)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 3)
		card.add_child(vb)
		var topo := HBoxContainer.new()
		vb.add_child(topo)
		var nm := ThemeFactory.titulo(String(tr.get("nome", tid)), 12, ThemeFactory.COR_DESTAQUE, 2)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		topo.add_child(nm)
		var btn_s := Button.new()
		btn_s.name = "BtnSelarNivel1_%d" % idx_tr
		idx_tr += 1
		btn_s.text = "Selar Nível 1 (%d Ouro · Irreversível)" % custo_nv1
		btn_s.disabled = not pode_pagar
		btn_s.tooltip_text = "Pagar %d Ouro e selar Nível 1" % custo_nv1 if pode_pagar else "Ouro insuficiente (requer %d Ouro; venda itens no Mercador)." % custo_nv1
		btn_s.custom_minimum_size = Vector2(236, 26)
		btn_s.add_theme_font_size_override("font_size", 10)
		btn_s.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.18, 0.12, 0.05, 0.96) if pode_pagar else Color(0.08, 0.08, 0.10, 0.85), ThemeFactory.COR_DESTAQUE if pode_pagar else Color(0.32, 0.30, 0.30)))
		var tid_alvo := tid
		btn_s.pressed.connect(func() -> void:
			var r := p.escolher_caminho_anciao(tid_alvo, RunState.ouro)
			if bool(r.get("ok", false)):
				RunState.ouro = maxi(0, RunState.ouro - int(r.get("custo_ouro", 0)))
				AudioManager.play_sfx("moedas", true, -3.0)
				if _tutorial != null:
					_tutorial.notificar_acao("kaelen_juramento")
				RunState.concluir_tutorial_kaelen(true)
				_sincronizar_kaelen_tutorial()
				_mostrar_mensagem(String(r.get("texto", "")))
				_reconstruir_modal()
			else:
				_mostrar_mensagem(String(r.get("texto", "")))
		)
		topo.add_child(btn_s)
		var res_l := ThemeFactory.rotulo(String(tr.get("resumo", "")), 10, ThemeFactory.COR_TEXTO_FRACO)
		res_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(res_l)
		var nv1 := ThemeFactory.rotulo("  Nv 1: " + ElderPathDB.texto_nivel(p.classe_id, tid, 1, 0), 10, Color(0.92, 0.90, 0.82))
		nv1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(nv1)
		var nv_oc := ThemeFactory.rotulo("  Nv 2..5: ??? (Evolua no Santuário usando Ouro e Essências)", 9, Color(0.50, 0.50, 0.56))
		vb.add_child(nv_oc)


# 0B) NPC XAMÃ — EXTRAÇÃO E GERENCIAMENTO DOS 5 SLOTS DE ESSÊNCIA
func _montar_painel_xama() -> void:
	var grupo: Array[PlayerCharacter] = RunState.party_vivos()
	if grupo.is_empty():
		return
	_xama_membro_idx = clampi(_xama_membro_idx, 0, grupo.size() - 1)
	var alvo: PlayerCharacter = grupo[_xama_membro_idx]
	var em_tut_xama: bool = (not RunState.tutorial_concluido) and RunState.tutorial_essencia_coletada and (not RunState.tutorial_xama_concluido)

	_modal_titulo.text = "XAMÃ — RITUAL DE ESSÊNCIAS"
	_modal_subtitulo.text = "Ouro disponível: %d · Gerencie os 5 slots de Essência do jogador e aliados%s" % [
		RunState.ouro,
		" · [TUTORIAL: taxa reduzida 20 Ouro]" if em_tut_xama else " · Remoção consome Ouro e -10 Sanidade"
	]

	var cab_x := HBoxContainer.new()
	cab_x.add_theme_constant_override("separation", 12)
	_modal_conteudo.add_child(cab_x)
	var ic_x := TextureRect.new()
	ic_x.texture = ElderArt.textura_xama(false)
	ic_x.custom_minimum_size = Vector2(56, 56)
	ic_x.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ic_x.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ic_x.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cab_x.add_child(ic_x)
	var intro := ThemeFactory.rotulo(
		"\"As almas dos monstros se fundem aos 5 slots da sua carne. Apenas meu ritual pode arrancá-las de volta — cada cópia repetida dobra o custo da extração.\"" if not em_tut_xama else "\"Bem-vindo, iniciado. Kaelen enviou você para aprender a purgar uma Essência. Extraia a Essência de Treino abaixo para liberar o slot e retorne a Kaelen!\"",
		11,
		Color(0.84, 0.94, 0.96)
	)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	intro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab_x.add_child(intro)

	# Seletor de integrante da party
	var sel_box := HBoxContainer.new()
	sel_box.add_theme_constant_override("separation", 6)
	_modal_conteudo.add_child(sel_box)
	for i in grupo.size():
		var m: PlayerCharacter = grupo[i]
		var bm := Button.new()
		bm.text = "%s (%d/%d)" % [m.nome, m.essencias_preenchidas(), m.essencias_slots_max]
		bm.custom_minimum_size = Vector2(138, 28)
		bm.add_theme_font_size_override("font_size", 10)
		var eh_sel := i == _xama_membro_idx
		bm.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.22, 0.14, 0.34, 0.96) if eh_sel else Color(0.05, 0.05, 0.07, 0.92), Color(0.82, 0.60, 1.0) if eh_sel else ThemeFactory.COR_BORDA))
		var idx_m := i
		bm.pressed.connect(func() -> void:
			_xama_membro_idx = idx_m
			_reconstruir_modal()
		)
		sel_box.add_child(bm)

	_modal_conteudo.add_child(HSeparator.new())
	_modal_conteudo.add_child(ThemeFactory.rotulo("SLOTS DE ESSÊNCIA DE %s (%d/%d)" % [alvo.nome.to_upper(), alvo.essencias_preenchidas(), alvo.essencias_slots_max], 11, Color(0.84, 0.62, 1.0)))

	for slot_i in alvo.essencias_slots_max:
		var eid := alvo.essencia_em(slot_i)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.055, 0.048, 0.078, 0.95) if eid != "" else Color(0.032, 0.034, 0.042, 0.85), Color(0.62, 0.42, 0.86) if eid != "" else Color(0.20, 0.20, 0.24)))
		_modal_conteudo.add_child(card)
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		if eid == "":
			var lv := ThemeFactory.rotulo("Slot %d  ·  Vazio (disponível para absorção no Labirinto)" % (slot_i + 1), 11, ThemeFactory.COR_TEXTO_FRACO)
			lv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb.add_child(lv)
		else:
			var ic := TextureRect.new()
			ic.texture = EssenceDrop.textura_raridade(EssenceDrop.raridade_por_essencia(eid))
			ic.custom_minimum_size = Vector2(30, 30)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			hb.add_child(ic)

			var vb := VBoxContainer.new()
			vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb.add_theme_constant_override("separation", 1)
			hb.add_child(vb)
			vb.add_child(ThemeFactory.rotulo("Slot %d  ·  %s [%s]" % [slot_i + 1, EssenciaDB.nome(eid), EssenciaDB.rank(eid)], 11, EssenciaDB.cor_rank(eid)))
			var lef := ThemeFactory.rotulo(EssenciaDB.efeitos_texto(eid), 9, ThemeFactory.COR_TEXTO_FRACO)
			lef.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vb.add_child(lef)

			var custo_ex := 20 if em_tut_xama else alvo.custo_remocao_essencia(eid)
			var btn_ex := Button.new()
			btn_ex.name = "BtnExtrairEssencia_%d" % slot_i
			btn_ex.text = "Extrair (-%d g)" % custo_ex
			btn_ex.disabled = RunState.ouro < custo_ex
			btn_ex.custom_minimum_size = Vector2(124, 30)
			btn_ex.add_theme_font_size_override("font_size", 10)
			btn_ex.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.24, 0.11, 0.16, 0.96), Color(0.92, 0.44, 0.56)))
			var slot_alvo := slot_i
			btn_ex.pressed.connect(func() -> void:
				var res := RunState.remover_essencia_no_xama(alvo, slot_alvo, em_tut_xama)
				_mostrar_mensagem(String(res.get("texto", "")))
				if bool(res.get("ok", false)) and em_tut_xama:
					if _tutorial != null:
						_tutorial.notificar_acao("xama_extracao")
					_sincronizar_kaelen_tutorial()
					_mostrar_mensagem("Essência de treino extraída! Entre na Taverna [E] para comprar seu 1º Boato.")
				_reconstruir_modal()
			)
			hb.add_child(btn_ex)


func _testar_combate_cerbero() -> void:
	if _batalha_treino == null or RunState.player == null:
		return
	_teste_cerbero_ativo = true
	_batalha_treino.definir_modo_tutorial(false)
	var escala := GoblinDB.escala_de(RunState.dificuldade_id)
	var cerb := CerberoDB.criar(escala)
	var lista: Array[Inimigo] = [cerb]
	_treino_estado = BattleState.new()
	_treino_estado.iniciar(RunState, lista, true, _rng)
	RunState.player.em_combate = true
	_batalha_treino.abrir(_treino_estado)
	_mostrar_mensagem("[F9] Combate de teste contra o Cérbero iniciado!")


func _iniciar_combate_treino() -> void:
	_fechar_modal()
	if _batalha_treino == null or RunState.player == null:
		return
	_teste_cerbero_ativo = false
	_passo_combate_tutorial = 0
	if _prompt_box != null:
		_prompt_box.visible = false
	_batalha_treino.definir_modo_tutorial(true)
	var goblin_treino := GoblinDB.criar("comum", 0.50)
	goblin_treino.nome = "Goblin de Treino"
	# Garante combate rápido e acessível no tutorial sem tirar o aprendizado por partes
	for chave in goblin_treino.partes:
		var parte: Dictionary = goblin_treino.partes[chave]
		var hp_novo := maxf(8.0, roundf(float(parte.get("hp", 16.0)) * 0.55))
		parte["hp"] = hp_novo
		parte["hp_max"] = hp_novo
		goblin_treino.partes[chave] = parte
	var lista: Array[Inimigo] = [goblin_treino]
	_treino_estado = BattleState.new()
	_treino_estado.iniciar(RunState, lista, true, _rng)
	RunState.player.em_combate = true
	_batalha_treino.abrir(_treino_estado)
	_atualizar_prompt()
	call_deferred("_sincronizar_tutorial_undertale")


func _ao_encerrar_treino(resultado: String) -> void:
	_treino_estado = null
	if _batalha_treino != null:
		_batalha_treino.definir_modo_tutorial(false)
	# Restaura sinais vitais pacíficos na cidade após o treino
	for m in RunState.party_vivos():
		m.em_combate = false
		m.hp_atual = m.hp_maximo()
		m.estamina_atual = m.estamina_maxima()
		m.ferimentos.clear()
		m.ferimentos_por_membro.clear()
		for pid_v in PlayerCharacter.PARTES_ANATOMICAS:
			var pid := String(pid_v)
			if not m.membros_intactos.has(pid) or m.membro_intacto(pid):
				m.integridade_membros[pid] = 1.0
		m.estabilizar_trauma()
	if _teste_cerbero_ativo:
		_teste_cerbero_ativo = false
		_mostrar_mensagem("[F9] Combate de teste contra o Cérbero encerrado (%s). Grupo restaurado na cidade." % resultado)
	elif resultado == "vitoria":
		RunState.tutorial_treino_vencido = true
		RunState.tutorial_fase_kaelen = 1
		var msgs_lv: Array[String] = []
		if not RunState.tutorial_levelup_dado:
			RunState.tutorial_levelup_dado = true
			RunState.ouro += 60
			for m in RunState.party_vivos():
				var res_xp := m.ganhar_xp("goblin_treino", 100)
				if m.eh_protagonista and int(res_xp.get("niveis", 0)) > 0:
					msgs_lv.append("✦ LEVEL UP! Nv %d (+2 pts na Ficha [I])" % m.nivel)
				elif not m.eh_protagonista and int(res_xp.get("niveis", 0)) > 0:
					msgs_lv.append("✦ AUTO-LEVEL: %s Nv %d (%s · Poder %d)" % [m.nome, m.nivel, String(res_xp.get("resumo_auto", "")), int(res_xp.get("poder_total", m.total_power()))])
		_sincronizar_kaelen_tutorial()
		var extra_lv := (" " + " | ".join(msgs_lv)) if not msgs_lv.is_empty() else ""
		_mostrar_mensagem("Treino vencido (+60 Ouro)!%s Colete a Essência no chão [E] e visite o Xamã." % extra_lv)
	else:
		_mostrar_mensagem("Treino encerrado. Fale com o Ancião Kaelen [E] quando quiser tentar novamente.")
	_atualizar_hud()
	_atualizar_prompt()
	_sincronizar_tutorial_undertale()


func _coletar_essencia_treino() -> void:
	if RunState.tutorial_essencia_coletada:
		return
	var p: PlayerCharacter = RunState.protagonista()
	if p != null and p.slots_livres() > 0:
		p.absorver_essencia("comum")
	AudioManager.play_sfx("essencia", true, -3.0)
	RunState.tutorial_essencia_coletada = true
	RunState.tutorial_fase_kaelen = 2
	if _tutorial != null:
		_tutorial.notificar_acao("essencia_coletada")
	_sincronizar_kaelen_tutorial()
	_atualizar_hud()
	AudioManager.play_music("city_hub", -5.0)
	_atualizar_prompt()
	_sincronizar_tutorial_undertale()
	_mostrar_mensagem("Essência absorvida! Agora visite o XAMÃ DAS ESSÊNCIAS [E] logo acima para aprender a extraí-la.")


# 1) TAVERNA
func _montar_painel_taverna() -> void:
	var pm: PartyManager = RunState.party_manager
	_modal_titulo.text = "TAVERNA — RECRUTAMENTO"
	_modal_subtitulo.text = "Contrate até 3 companheiros das 4 classes ativas · Grupo atual: %d/%d" % [pm.tamanho(), PartyManager.MAX_PARTY]

	_modal_conteudo.add_child(ThemeFactory.rotulo("SEU GRUPO ATUAL", 11, ThemeFactory.COR_DESTAQUE))
	for rec in pm.records:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		_modal_conteudo.add_child(h)
		var ic_m := TextureRect.new()
		ic_m.texture = CharacterArt.textura_classe(rec.classe_id)
		ic_m.custom_minimum_size = Vector2(30, 30)
		ic_m.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic_m.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic_m.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		h.add_child(ic_m)
		var dados := GameDB.classe(rec.classe_id)
		var tag := "[Protagonista]" if rec.eh_protagonista else "[Aliado IA]"
		var membro_t: PlayerCharacter = RunState.party_manager.integrante_por_id(rec.id)
		var sm_t: SurvivalState = RunState.survival_de(membro_t) if membro_t != null else null
		var can_t := sm_t.cansaco if (sm_t != null and rec.eh_protagonista) else 0.0
		var pt_t: int = membro_t.total_power() if membro_t != null else 0
		var texto_m := ""
		if rec.eh_protagonista:
			texto_m = "%s %s — %s (%s) · Nv. %d · Poder %d · Cansaço: %d%% (%s) · FOR %d VIT %d AGI %d INT %d PER %d" % [
				tag, rec.nome, rec.classe_base, String(dados.get("papel", "")), rec.nivel, pt_t,
				roundi(can_t), _texto_status_cansaco(can_t),
				rec.forca, rec.vitalidade, rec.agilidade, rec.inteligencia, rec.percepcao
			]
		else:
			texto_m = "%s %s — %s (%s) · Nv. %d · Poder %d · IA Autônoma · Imune a sobrevivência · FOR %d VIT %d AGI %d INT %d PER %d" % [
				tag, rec.nome, rec.classe_base, String(dados.get("papel", "")), rec.nivel, pt_t,
				rec.forca, rec.vitalidade, rec.agilidade, rec.inteligencia, rec.percepcao
			]
		var lbl := ThemeFactory.rotulo(texto_m, 10, _cor_cansaco(can_t) if (rec.eh_protagonista and can_t >= 45.0) else ThemeFactory.COR_TEXTO)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h.add_child(lbl)
		if not rec.eh_protagonista:
			var b_disp := Button.new()
			b_disp.text = "Dispensar"
			b_disp.custom_minimum_size = Vector2(96, 26)
			var rid := rec.id
			b_disp.pressed.connect(func() -> void:
				if RunState.dispensar_aliado(rid):
					_sincronizar_seguidores(false)
					_mostrar_mensagem("Aliado dispensado na Taverna.")
					_reconstruir_modal()
			)
			h.add_child(b_disp)

	_modal_conteudo.add_child(HSeparator.new())
	_modal_conteudo.add_child(ThemeFactory.rotulo("CONTRATAR COMPANHEIRO (4 CLASSES ATIVAS)", 11, ThemeFactory.COR_DESTAQUE))

	var cheio := pm.vagas_disponiveis() <= 0
	for classe in GameDB.CLASSES:
		var cid := String(classe["id"])
		var h2 := HBoxContainer.new()
		h2.add_theme_constant_override("separation", 10)
		_modal_conteudo.add_child(h2)
		var ic_c := TextureRect.new()
		ic_c.texture = CharacterArt.textura_classe(cid)
		ic_c.custom_minimum_size = Vector2(34, 34)
		ic_c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic_c.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic_c.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		h2.add_child(ic_c)
		var info := ThemeFactory.rotulo("%s (%s) — %s" % [
			String(classe["nome"]), String(classe.get("papel", "")), String(classe.get("descricao", ""))
		], 11, ThemeFactory.COR_TEXTO)
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		h2.add_child(info)
		var b_cont := Button.new()
		b_cont.text = "Contratar"
		b_cont.disabled = cheio
		b_cont.custom_minimum_size = Vector2(96, 28)
		b_cont.pressed.connect(func() -> void:
			var novo := RunState.contratar_aliado(cid, "", _rng)
			if novo != null:
				_sincronizar_seguidores(false)
				_mostrar_mensagem("%s (%s) juntou-se ao grupo!" % [novo.nome, novo.classe_base])
				_reconstruir_modal()
		)
		h2.add_child(b_cont)


# 2) MERCADOR & BAÚ (ESTOQUE RENOVÁVEL, VENDA A ALIADOS E DESCARTE DE CARNE PODRE = 1 OURO)
func _montar_painel_mercador() -> void:
	_modal_titulo.text = "MERCADOR & BAÚ PERSISTENTE"
	_modal_subtitulo.text = "Ouro disponível: %d · Baú: %d · Renovação do Mercado #%d (renova entre runs)" % [
		RunState.ouro, RunState.bau_cidade.size(), maxi(1, RunState.numero_renovacao_mercado)
	]

	var abas := HBoxContainer.new()
	abas.add_theme_constant_override("separation", 6)
	_modal_conteudo.add_child(abas)
	for par in [["comprar", "Comprar"], ["vender", "Vender / Descartar"], ["aliados", "Vender a Aliados"], ["bau", "Baú Persistente"]]:
		var b := Button.new()
		b.text = String(par[1])
		b.custom_minimum_size = Vector2(140, 28)
		b.add_theme_font_size_override("font_size", 10)
		var aba_id := String(par[0])
		if _aba_mercador == aba_id:
			b.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.18, 0.14, 0.07), ThemeFactory.COR_DESTAQUE))
		b.pressed.connect(func() -> void:
			_aba_mercador = aba_id
			_reconstruir_modal()
		)
		abas.add_child(b)

	_modal_conteudo.add_child(HSeparator.new())
	var p: PlayerCharacter = RunState.player
	if p == null or p.inventario == null:
		return

	# Barra rápida de Venda Automática Segura ("Vender Sucata")
	var res_sucata := RunState.resumo_sucata_vendavel()
	var qtd_sucata := int(res_sucata.get("qtd", 0))
	var ouro_sucata := int(res_sucata.get("ouro", 0))
	var barra_suc := PanelContainer.new()
	barra_suc.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.055, 0.048, 0.042, 0.94), Color(0.42, 0.34, 0.20) if qtd_sucata > 0 else Color(0.20, 0.20, 0.24)))
	_modal_conteudo.add_child(barra_suc)
	var hb_suc := HBoxContainer.new()
	hb_suc.add_theme_constant_override("separation", 10)
	barra_suc.add_child(hb_suc)
	var lbl_suc := ThemeFactory.rotulo(
		"Venda rápida segura: %d item(ns) de sucata/carne podre na mochila (itens úteis, equipados, favoritos e raros protegidos)." % qtd_sucata if qtd_sucata > 0 else "Nenhuma sucata ou carne podre vendável na mochila (itens úteis, equipados, favoritos e raros protegidos).",
		10,
		Color(0.92, 0.86, 0.72) if qtd_sucata > 0 else ThemeFactory.COR_TEXTO_FRACO
	)
	lbl_suc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl_suc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hb_suc.add_child(lbl_suc)

	var btn_sucata := Button.new()
	btn_sucata.name = "BtnVenderSucata"
	btn_sucata.text = "Vender Sucata (+%d Gold)" % ouro_sucata if qtd_sucata > 0 else "Vender Sucata (0 Gold)"
	btn_sucata.disabled = qtd_sucata <= 0
	btn_sucata.custom_minimum_size = Vector2(184, 30)
	btn_sucata.add_theme_font_size_override("font_size", 10)
	btn_sucata.tooltip_text = "Vende automaticamente apenas sucata comum, espólios comuns e carne podre (+1 Gold).\nProtege estritamente: tochas, giz, comidas frescas/rações, poções, bandagens, essências, missão, equipados, favoritos, não-identificados e raridade superior a Comum."
	btn_sucata.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(
		Color(0.22, 0.16, 0.06, 0.96) if qtd_sucata > 0 else Color(0.07, 0.07, 0.09, 0.85),
		ThemeFactory.COR_DESTAQUE if qtd_sucata > 0 else Color(0.28, 0.28, 0.32)
	))
	btn_sucata.pressed.connect(func() -> void:
		var res_v := RunState.vender_sucata_cidade()
		if bool(res_v.get("ok", false)):
			AudioManager.tocar_moedas()
		_mostrar_mensagem(String(res_v.get("texto", "")))
		if bool(res_v.get("ok", false)) and (not RunState.tutorial_concluido) and RunState.tutorial_boato_comprado and (not RunState.tutorial_mercado_concluido):
			RunState.tutorial_mercado_concluido = true
			if _tutorial != null:
				_tutorial.notificar_acao("mercado_venda")
			_sincronizar_kaelen_tutorial()
			_mostrar_mensagem("Sucata vendida com segurança! Volte ao Ancião Kaelen [E] para selar seu Juramento (80 Ouro).")
		_reconstruir_modal()
	)
	hb_suc.add_child(btn_sucata)

	match _aba_mercador:
		"comprar":
			if RunState.estoque_mercador.is_empty():
				RunState.renovar_mercado_cidade(_rng)
			_modal_conteudo.add_child(ThemeFactory.rotulo("ESTOQUE ROTATIVO DA EXPEDIÇÃO (%d ITENS · RENOVA AUTOMATICAMENTE ENTRE RUNS)" % RunState.estoque_mercador.size(), 10, ThemeFactory.COR_DESTAQUE))
			for item in RunState.estoque_mercador:
				var h := HBoxContainer.new()
				h.add_theme_constant_override("separation", 10)
				_modal_conteudo.add_child(h)
				var preco := int(item["preco"])
				var iid := String(item["id"])
				var lbl := ThemeFactory.rotulo("%s — %s" % [String(item["nome"]), String(item["dica"])], 11, ThemeFactory.COR_TEXTO)
				lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				h.add_child(lbl)
				var b_buy := Button.new()
				b_buy.text = "Comprar (%d g)" % preco
				b_buy.disabled = RunState.ouro < preco
				b_buy.custom_minimum_size = Vector2(126, 28)
				b_buy.pressed.connect(func() -> void:
					var res := RunState.comprar_item_cidade(iid, preco)
					_mostrar_mensagem(String(res.get("texto", "")))
					_reconstruir_modal()
				)
				h.add_child(b_buy)
		"vender":
			_modal_conteudo.add_child(ThemeFactory.rotulo("EQUIPAMENTOS PARA REPARO", 11, ThemeFactory.COR_DESTAQUE))
			var achou_danif := false
			for slot in ItemDB.SLOTS:
				var eq: Dictionary = p.inventario.entrada_equipada(slot)
				if eq.is_empty():
					continue
				var custo_rep := Inventory.calcular_custo_reparo(eq)
				if custo_rep <= 0:
					continue
				achou_danif = true
				var hr := HBoxContainer.new()
				_modal_conteudo.add_child(hr)
				var lr := ThemeFactory.rotulo("%s [%s]" % [ItemDB.nome(String(eq.get("id", ""))), Inventory.texto_durabilidade(eq)], 11, ThemeFactory.COR_TEXTO)
				lr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				hr.add_child(lr)
				var br := Button.new()
				br.text = "Reparar (%d g)" % custo_rep
				br.disabled = RunState.ouro < custo_rep
				var ref_eq := eq
				br.pressed.connect(func() -> void:
					var res := RunState.reparar_item_cidade(ref_eq)
					_mostrar_mensagem(String(res.get("texto", "")))
					_reconstruir_modal()
				)
				hr.add_child(br)
			if not achou_danif:
				_modal_conteudo.add_child(ThemeFactory.rotulo("Nenhum equipamento equipado precisa de reparo.", 10, ThemeFactory.COR_TEXTO_FRACO))

			_modal_conteudo.add_child(HSeparator.new())
			_modal_conteudo.add_child(ThemeFactory.rotulo("MOCHILA (VENDER / DESCARTAR — CARNE PODRE RENDE +1 OURO)", 11, ThemeFactory.COR_DESTAQUE))
			if p.inventario.mochila.is_empty():
				_modal_conteudo.add_child(ThemeFactory.rotulo("Mochila vazia.", 10, ThemeFactory.COR_TEXTO_FRACO))
			for ent in p.inventario.mochila:
				var hm := HBoxContainer.new()
				hm.add_theme_constant_override("separation", 6)
				_modal_conteudo.add_child(hm)
				var eid := String(ent.get("id", ""))
				var qtd := int(ent.get("qtd", 1))
				var eh_podre := FoodDB.eh_comida(eid) and String(ent.get("estado", "")) == "Estragada"
				var nome_e := FoodDB.rotulo_comida(ent) if FoodDB.eh_comida(eid) else ItemDB.nome(eid)
				var lm := ThemeFactory.rotulo("%s x%d" % [nome_e, qtd], 11, Color(0.84, 0.56, 0.44) if eh_podre else ThemeFactory.COR_TEXTO)
				lm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				hm.add_child(lm)
				var ref_ent: Dictionary = ent
				var custo_m := Inventory.calcular_custo_reparo(ref_ent)
				if custo_m > 0:
					var bm_rep := Button.new()
					bm_rep.text = "Reparar (%d g)" % custo_m
					bm_rep.disabled = RunState.ouro < custo_m
					bm_rep.pressed.connect(func() -> void:
						var res := RunState.reparar_item_cidade(ref_ent)
						_mostrar_mensagem(String(res.get("texto", "")))
						_reconstruir_modal()
					)
					hm.add_child(bm_rep)
				var bm_bau := Button.new()
				bm_bau.text = "Baú"
				bm_bau.pressed.connect(func() -> void:
					var res := RunState.guardar_no_bau(ref_ent)
					_mostrar_mensagem(String(res.get("texto", "")))
					_reconstruir_modal()
				)
				hm.add_child(bm_bau)
				var val_venda := RunState.valor_venda_item(ref_ent)
				var bm_vend := Button.new()
				bm_vend.text = "Vender (+%d g)" % val_venda
				bm_vend.pressed.connect(func() -> void:
					var res := RunState.vender_item_cidade(ref_ent)
					_mostrar_mensagem(String(res.get("texto", "")))
					_reconstruir_modal()
				)
				hm.add_child(bm_vend)
				var bm_desc := Button.new()
				bm_desc.text = "Descartar (+1 g)" if eh_podre else "Descartar"
				bm_desc.pressed.connect(func() -> void:
					var res := RunState.descartar_item(ref_ent)
					_mostrar_mensagem(String(res.get("texto", "")))
					_reconstruir_modal()
				)
				hm.add_child(bm_desc)
		"aliados":
			var aliados_vivos: Array[PlayerCharacter] = []
			for m in RunState.party_vivos():
				if m != null and not m.eh_protagonista:
					aliados_vivos.append(m)
			_modal_conteudo.add_child(ThemeFactory.rotulo("VENDA DIRETA PARA ALIADOS (VALOR CHEIO DO ITEM)", 11, ThemeFactory.COR_DESTAQUE))
			if aliados_vivos.is_empty():
				_modal_conteudo.add_child(ThemeFactory.rotulo("Nenhum aliado contratado no grupo. Recrute companheiros na Taverna para negociar itens diretamente com eles.", 11, ThemeFactory.COR_TEXTO_FRACO))
				return
			_aliado_venda_idx = clampi(_aliado_venda_idx, 0, aliados_vivos.size() - 1)
			var sel_al := HBoxContainer.new()
			sel_al.add_theme_constant_override("separation", 6)
			_modal_conteudo.add_child(sel_al)
			for i in aliados_vivos.size():
				var al: PlayerCharacter = aliados_vivos[i]
				var ba := Button.new()
				ba.text = "%s (%s · %d g)" % [al.nome, al.classe_base.left(4), al.ouro_pessoal]
				ba.custom_minimum_size = Vector2(154, 28)
				ba.add_theme_font_size_override("font_size", 10)
				if i == _aliado_venda_idx:
					ba.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.18, 0.14, 0.07), ThemeFactory.COR_DESTAQUE))
				var idx_a := i
				ba.pressed.connect(func() -> void:
					_aliado_venda_idx = idx_a
					_reconstruir_modal()
				)
				sel_al.add_child(ba)
			var alvo_al: PlayerCharacter = aliados_vivos[_aliado_venda_idx]
			var btn_mesa_neg := Button.new()
			btn_mesa_neg.text = "Abrir Mesa de Negociação com %s (Compra por Ouro & Troca · %d item(ns) no espólio)" % [alvo_al.nome, alvo_al.saque_obtido.size()]
			btn_mesa_neg.custom_minimum_size = Vector2(0, 32)
			btn_mesa_neg.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.115, 0.095, 0.055), ThemeFactory.COR_SELECAO))
			btn_mesa_neg.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.165, 0.132, 0.080), ThemeFactory.COR_DESTAQUE))
			btn_mesa_neg.pressed.connect(func() -> void:
				_fechar_modal()
				if _negociacao_modal != null:
					_negociacao_modal.abrir(RunState, alvo_al)
			)
			_modal_conteudo.add_child(btn_mesa_neg)
			_modal_conteudo.add_child(ThemeFactory.rotulo("Negociando com %s (%s) · Ouro pessoal: %d g · Recusa comida podre, nojos ou itens sem uso." % [alvo_al.nome, alvo_al.classe_base, alvo_al.ouro_pessoal], 10, ThemeFactory.COR_TEXTO_FRACO))
			if p.inventario.mochila.is_empty():
				_modal_conteudo.add_child(ThemeFactory.rotulo("Sua mochila está vazia.", 10, ThemeFactory.COR_TEXTO_FRACO))
			for ent_a in p.inventario.mochila:
				var ha := HBoxContainer.new()
				ha.add_theme_constant_override("separation", 8)
				_modal_conteudo.add_child(ha)
				var eida := String(ent_a.get("id", ""))
				var nome_a := FoodDB.rotulo_comida(ent_a) if FoodDB.eh_comida(eida) else ItemDB.nome(eida)
				var eval: Dictionary = alvo_al.aceita_comprar_item(ent_a)
				var aceita := bool(eval.get("aceita", false))
				var preco_a := int(eval.get("preco", 0))
				var motivo_a := String(eval.get("motivo", ""))
				var la := ThemeFactory.rotulo("%s x%d%s" % [nome_a, int(ent_a.get("qtd", 1)), "" if aceita else " — %s" % motivo_a], 11, ThemeFactory.COR_TEXTO if aceita else Color(0.62, 0.50, 0.48))
				la.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				la.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				ha.add_child(la)
				var ref_a: Dictionary = ent_a
				var bv_a := Button.new()
				bv_a.text = "Vender (%d g)" % preco_a if aceita else "Recusado"
				bv_a.disabled = not aceita
				bv_a.tooltip_text = "Vender para %s por %d Ouro" % [alvo_al.nome, preco_a] if aceita else motivo_a
				bv_a.custom_minimum_size = Vector2(130, 28)
				bv_a.pressed.connect(func() -> void:
					var res := RunState.vender_item_para_aliado(ref_a, alvo_al)
					_mostrar_mensagem(String(res.get("texto", "")))
					if bool(res.get("ok", false)) and (not RunState.tutorial_concluido) and RunState.tutorial_boato_comprado and (not RunState.tutorial_mercado_concluido):
						RunState.tutorial_mercado_concluido = true
						if _tutorial != null:
							_tutorial.notificar_acao("mercado_venda")
						_sincronizar_kaelen_tutorial()
						_mostrar_mensagem("Negociação com aliado concluída! Volte ao Ancião Kaelen [E] para selar seu Juramento (80 Ouro).")
					_reconstruir_modal()
				)
				ha.add_child(bv_a)
		"bau":
			_modal_conteudo.add_child(ThemeFactory.rotulo("ITENS GUARDADOS NO BAÚ DA CIDADE", 11, ThemeFactory.COR_DESTAQUE))
			if RunState.bau_cidade.is_empty():
				_modal_conteudo.add_child(ThemeFactory.rotulo("O Baú está vazio. Guarde itens pela aba 'Vender & Reparar' ou abaixo.", 10, ThemeFactory.COR_TEXTO_FRACO))
			for idx in RunState.bau_cidade.size():
				var b_ent: Dictionary = RunState.bau_cidade[idx]
				var hb := HBoxContainer.new()
				_modal_conteudo.add_child(hb)
				var bid := String(b_ent.get("id", ""))
				var nome_b := FoodDB.rotulo_comida(b_ent) if FoodDB.eh_comida(bid) else ItemDB.nome(bid)
				var lb := ThemeFactory.rotulo("%s x%d" % [nome_b, int(b_ent.get("qtd", 1))], 11, ThemeFactory.COR_TEXTO)
				lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				hb.add_child(lb)
				var b_ret := Button.new()
				b_ret.text = "Retirar"
				var idx_alvo := idx
				b_ret.pressed.connect(func() -> void:
					var res := RunState.retirar_do_bau(idx_alvo)
					_mostrar_mensagem(String(res.get("texto", "")))
					_reconstruir_modal()
				)
				hb.add_child(b_ret)

			_modal_conteudo.add_child(HSeparator.new())
			_modal_conteudo.add_child(ThemeFactory.rotulo("GUARDAR DA MOCHILA", 11, ThemeFactory.COR_DESTAQUE))
			for ent2 in p.inventario.mochila:
				var hg := HBoxContainer.new()
				_modal_conteudo.add_child(hg)
				var gid := String(ent2.get("id", ""))
				var nome_g := FoodDB.rotulo_comida(ent2) if FoodDB.eh_comida(gid) else ItemDB.nome(gid)
				var lg := ThemeFactory.rotulo("%s x%d" % [nome_g, int(ent2.get("qtd", 1))], 11, ThemeFactory.COR_TEXTO)
				lg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				hg.add_child(lg)
				var ref_g: Dictionary = ent2
				var bg := Button.new()
				bg.text = "Guardar"
				bg.pressed.connect(func() -> void:
					var res := RunState.guardar_no_bau(ref_g)
					_mostrar_mensagem(String(res.get("texto", "")))
					_reconstruir_modal()
				)
				hg.add_child(bg)


# 3) CEMITÉRIO
func _montar_painel_cemiterio() -> void:
	_modal_titulo.text = "CEMITÉRIO — MEMORIAL DOS CAÍDOS"
	_modal_subtitulo.text = "Registro permanente dos aventureiros que não retornaram do labirinto."
	var falecidos: Array[CharacterRecord] = RunState.party_manager.falecidos if RunState.party_manager != null else []
	if falecidos.is_empty():
		var vazio := ThemeFactory.rotulo(
			"Nenhuma lápide erguida ainda.\n\nQuando aventureiros caírem em expedição, seus nomes, classes, dias sobrevividos e causas de morte ficarão gravados neste memorial.",
			12,
			ThemeFactory.COR_TEXTO_FRACO
		)
		vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_modal_conteudo.add_child(vazio)
		return
	for rec in falecidos:
		var l := ThemeFactory.rotulo(
			"† %s (%s · Nv %d) — Morreu no Dia %d em %s (%s)." % [
				rec.nome, rec.classe_base, rec.nivel, rec.dia_morte, rec.local_morte, rec.causa_morte
			],
			11,
			Color(0.84, 0.72, 0.70)
		)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_modal_conteudo.add_child(l)


# 4) PORTÃO DO LABIRINTO
func _montar_painel_portao() -> void:
	var pm: PartyManager = RunState.party_manager
	_modal_titulo.text = "PORTÃO DO LABIRINTO — ESCOLHA DO ANDAR"
	_modal_subtitulo.text = "Escolha livremente entre farmar no Andar 1 (Cavernas dos Goblins) ou avançar direto ao Andar 2 (Floresta Sombria)."

	_modal_conteudo.add_child(ThemeFactory.rotulo("EXPEDIÇÃO CONFIRMADA (%d/%d INTEGRANTES)" % [pm.tamanho(), PartyManager.MAX_PARTY], 11, ThemeFactory.COR_DESTAQUE))
	for m in RunState.party_vivos():
		if m == null:
			continue
		var dados := GameDB.classe(m.classe_id)
		var sm: SurvivalState = RunState.survival_de(m)
		var can := sm.cansaco if sm != null else 0.0
		var cor_c := _cor_cansaco(can)
		var linha_m := HBoxContainer.new()
		linha_m.add_theme_constant_override("separation", 8)
		_modal_conteudo.add_child(linha_m)
		var ic_p := TextureRect.new()
		ic_p.texture = CharacterArt.textura_classe(m.classe_id)
		ic_p.custom_minimum_size = Vector2(24, 24)
		ic_p.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic_p.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic_p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		linha_m.add_child(ic_p)
		var l_nome := ThemeFactory.rotulo("%s — %s (%s) · Nv. %d" % [m.nome, m.classe_base, String(dados.get("papel", "")), m.nivel], 11, ThemeFactory.COR_TEXTO)
		l_nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l_nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		linha_m.add_child(l_nome)
		var l_can := ThemeFactory.rotulo("Cansaço: %d%% (%s)" % [roundi(can), _texto_status_cansaco(can)], 11, cor_c)
		l_can.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		linha_m.add_child(l_can)

	var cansados: Array[PlayerCharacter] = RunState.membros_cansados(45.0)
	if not cansados.is_empty():
		var nomes_c: Array[String] = []
		var tem_exausto := false
		for mc in cansados:
			var smc: SurvivalState = RunState.survival_de(mc)
			var pct_c := roundi(smc.cansaco) if smc != null else 0
			if pct_c >= 70:
				tem_exausto = true
			nomes_c.append("%s (%d%%)" % [mc.nome, pct_c])
		var cor_av := Color(0.96, 0.34, 0.30) if tem_exausto else Color(0.96, 0.80, 0.28)
		var box_av := PanelContainer.new()
		box_av.name = "AvisoAliadoCansadoPortao"
		box_av.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.18, 0.08, 0.05, 0.95) if tem_exausto else Color(0.16, 0.13, 0.05, 0.95), cor_av))
		_modal_conteudo.add_child(box_av)
		var vb_av := VBoxContainer.new()
		vb_av.add_theme_constant_override("separation", 6)
		box_av.add_child(vb_av)
		var lbl_av := ThemeFactory.rotulo(
			"⚠ ATENÇÃO — ALIADO CANSADO: %s.\nDescanse na fogueira da cidade antes de descer para evitar penalidades e desmaios no Labirinto!" % ", ".join(nomes_c),
			11,
			cor_av
		)
		lbl_av.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_av.add_child(lbl_av)
		var btn_desc_cid := Button.new()
		btn_desc_cid.name = "BtnDescansarCidadePortao"
		btn_desc_cid.text = "Descansar na Cidade Agora (Zerar Cansaço do Grupo)"
		btn_desc_cid.custom_minimum_size = Vector2(0, 32)
		btn_desc_cid.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.12, 0.20, 0.12, 0.96), Color(0.56, 0.88, 0.54)))
		btn_desc_cid.pressed.connect(func() -> void:
			var msg_d := RunState.descansar_grupo_cidade()
			_confirmou_portao_cansado = false
			_mostrar_mensagem(msg_d)
			_reconstruir_modal()
		)
		vb_av.add_child(btn_desc_cid)

	var aviso := ThemeFactory.rotulo(
		"\nAo cruzar o portão, o tempo passa em turnos de 30 minutos e a sobrevivência (Fome, Cansaço, Tocha e Sanidade) será ativada. Itens no Baú da Cidade ficam seguros.",
		11,
		ThemeFactory.COR_TEXTO_FRACO
	)
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_conteudo.add_child(aviso)

	var botoes_portao := HBoxContainer.new()
	botoes_portao.add_theme_constant_override("separation", 10)
	_modal_conteudo.add_child(botoes_portao)

	var btn_ir := Button.new()
	btn_ir.name = "BtnCruzarPortao"
	btn_ir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if not RunState.tutorial_concluido:
		btn_ir.text = "PORTÃO SELADO — FALE COM O ANCIÃO KAELEN NA PRAÇA CENTRAL"
		btn_ir.disabled = true
		btn_ir.custom_minimum_size = Vector2(0, 44)
		btn_ir.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.09, 0.08, 0.09), Color(0.45, 0.36, 0.24)))
	elif not cansados.is_empty() and _confirmou_portao_cansado:
		btn_ir.text = "CONFIRMAR DESCIDA — ANDAR 1 (CAVERNAS)"
		btn_ir.custom_minimum_size = Vector2(0, 44)
		btn_ir.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.22, 0.10, 0.06), Color(0.96, 0.54, 0.32)))
	else:
		btn_ir.text = "ANDAR 1 — CAVERNAS DOS GOBLINS"
		btn_ir.custom_minimum_size = Vector2(0, 44)
		btn_ir.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.14, 0.11, 0.06), ThemeFactory.COR_DESTAQUE))
	btn_ir.pressed.connect(func() -> void: _iniciar_expedicao(1))
	botoes_portao.add_child(btn_ir)

	if RunState.tutorial_concluido:
		var btn_a2 := Button.new()
		btn_a2.name = "BtnCruzarPortaoAndar2"
		btn_a2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_a2.custom_minimum_size = Vector2(0, 44)
		btn_a2.text = "CONFIRMAR — ANDAR 2 (FLORESTA SOMBRIA)" if (not cansados.is_empty() and _confirmou_portao_cansado) else "ANDAR 2 — FLORESTA SOMBRIA (ACESSO LIVRE)"
		btn_a2.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.08, 0.20, 0.12), Color(0.46, 0.90, 0.56)))
		btn_a2.pressed.connect(func() -> void: _iniciar_expedicao(2))
		botoes_portao.add_child(btn_a2)


func _iniciar_expedicao(andar_escolhido: int = 1) -> void:
	var cansados: Array[PlayerCharacter] = RunState.membros_cansados(45.0)
	if not cansados.is_empty() and not _confirmou_portao_cansado:
		_confirmou_portao_cansado = true
		var nomes_c: Array[String] = []
		for mc in cansados:
			var smc: SurvivalState = RunState.survival_de(mc)
			nomes_c.append("%s (%d%%)" % [mc.nome, roundi(smc.cansaco) if smc != null else 0])
		_mostrar_mensagem("⚠ Aviso: %s está cansado(a)! Descanse antes de descer ou clique novamente para confirmar." % ", ".join(nomes_c))
		_reconstruir_modal()
		return
	RunState.iniciar_expedicao_da_cidade(andar_escolhido)
	var cena_alvo := CENA_ANDAR_2 if andar_escolhido == 2 else CENA_EXPEDICAO
	get_tree().change_scene_to_file(cena_alvo)


func _exibir_fim_da_demo() -> void:
	if _modal_fim_demo != null and is_instance_valid(_modal_fim_demo):
		return
	RunState.demo_concluida_exibida = true
	RunState.salvar_run()
	AudioManager.play_sfx("essencia", false, -2.0)

	var root := Control.new()
	root.name = "ModalFimDemo"
	root.z_index = 85
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = _tema
	ui_layer.add_child(root)
	_modal_fim_demo = root

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.01, 0.012, 0.02, 0.86)
	root.add_child(bg)

	var cen := CenterContainer.new()
	cen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(cen)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(640, 0)
	painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.98))
	cen.add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	painel.add_child(col)

	var tit := ThemeFactory.titulo("FIM DA DEMO — NO RETURN: LABYRINTH", 20, ThemeFactory.COR_DESTAQUE, 4)
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(tit)

	var sub := ThemeFactory.rotulo("✦ WYVERN NOTURNO DERROTADO — A FLORESTA SOMBRIA FOI CONQUISTADA! ✦", 12, Color(0.56, 0.94, 0.64))
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(sub)

	col.add_child(HSeparator.new())

	var prot: PlayerCharacter = RunState.protagonista()
	var nivel_p := prot.nivel if prot != null else 1
	var tem_sangue := prot != null and prot.tem_essencia("wyvern_noturno")
	var ess_txt := "Sangue do Wyvern absorvida!" if tem_sangue else "%d/%d slots preenchidos" % [prot.essencias_preenchidas() if prot != null else 0, prot.essencias_slots_max if prot != null else 5]
	var resumo_box := PanelContainer.new()
	resumo_box.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.04, 0.05, 0.06, 0.94), Color(0.38, 0.34, 0.24)))
	col.add_child(resumo_box)
	var l_res := ThemeFactory.rotulo(
		"RESUMO DA EXPEDIÇÃO\n"
		+ "• Dificuldade: %s\n" % RunState.nome_dificuldade()
		+ "• Sobreviventes na Party: %d/%d  ·  Protagonista Nv. %d (%s)\n" % [RunState.party_vivos().size(), PartyManager.MAX_PARTY, nivel_p, prot.classe_base if prot != null else "Aventureiro"]
		+ "• Monstros Abatidos: %d  ·  Ouro Acumulado: %d Gold\n" % [RunState.total_monstros_abatidos(), RunState.ouro]
		+ "• Essências: %s" % ess_txt,
		11,
		ThemeFactory.COR_TEXTO
	)
	l_res.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	resumo_box.add_child(l_res)

	var aviso_livre := ThemeFactory.rotulo(
		"Obrigado por jogar a Demo de No Return: Labyrinth!\nVocê concluiu o objetivo principal da demonstração, mas pode continuar jogando livremente: revisite o Andar 1 (Cavernas dos Goblins) e o Andar 2 (Floresta Sombria), teste novas essências, raças e builds sem limites.",
		11,
		Color(0.84, 0.86, 0.82)
	)
	aviso_livre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aviso_livre.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(aviso_livre)

	var l_cred := ThemeFactory.rotulo("Criado por Leonardo Borges Alves  ·  Demo v0.1", 10, ThemeFactory.COR_DESTAQUE)
	l_cred.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(l_cred)

	var linha_btns := HBoxContainer.new()
	linha_btns.add_theme_constant_override("separation", 12)
	col.add_child(linha_btns)

	var btn_steam := Button.new()
	btn_steam.name = "BtnWishlistSteam"
	btn_steam.text = "★ Adicionar à Wishlist na Steam"
	btn_steam.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_steam.custom_minimum_size = Vector2(0, 44)
	btn_steam.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.10, 0.22, 0.36), Color(0.42, 0.78, 1.0)))
	btn_steam.pressed.connect(func() -> void:
		OS.shell_open(STEAM_WISHLIST_URL)
		_mostrar_mensagem("Página da Steam aberta! Obrigado pelo apoio na Wishlist.")
	)
	linha_btns.add_child(btn_steam)

	var btn_itch := Button.new()
	btn_itch.name = "BtnItchPage"
	btn_itch.text = "♥ Seguir no itch.io"
	btn_itch.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_itch.custom_minimum_size = Vector2(0, 44)
	btn_itch.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.28, 0.09, 0.12), Color(0.96, 0.42, 0.46)))
	btn_itch.pressed.connect(func() -> void:
		OS.shell_open(ITCH_PAGE_URL)
		_mostrar_mensagem("Página do itch.io aberta! Obrigado pelo apoio.")
	)
	linha_btns.add_child(btn_itch)

	var btn_cont := Button.new()
	btn_cont.name = "BtnContinuarJogando"
	btn_cont.text = "Continuar Jogando"
	btn_cont.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_cont.custom_minimum_size = Vector2(0, 44)
	btn_cont.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.14, 0.22, 0.12), Color(0.56, 0.90, 0.54)))
	btn_cont.pressed.connect(func() -> void:
		if _modal_fim_demo != null and is_instance_valid(_modal_fim_demo):
			_modal_fim_demo.queue_free()
		_modal_fim_demo = null
		_mostrar_mensagem("Demo concluída! Continue explorando livremente o Andar 1 e o Andar 2.")
	)
	linha_btns.add_child(btn_cont)


# ---------------------------------------------------------------- helpers HUD

static func _cor_cansaco(pct: float) -> Color:
	if pct >= 70.0:
		return Color(0.96, 0.34, 0.30)
	if pct >= 45.0:
		return Color(0.96, 0.80, 0.28)
	return Color(0.58, 0.84, 0.64)


static func _texto_status_cansaco(pct: float) -> String:
	if pct >= 70.0:
		return "Exausto"
	if pct >= 45.0:
		return "Cansado"
	return "Descansado"


func _atualizar_hud() -> void:
	var prot: PlayerCharacter = RunState.protagonista()
	var tag_up := "  ·  ✦ UP! +%d pts [I]" % prot.pontos_atributo if (prot != null and prot.pontos_atributo > 0) else ""
	if _lbl_ouro != null:
		_lbl_ouro.text = "Ouro: %d  ·  Baú: %d%s" % [RunState.ouro, RunState.bau_cidade.size(), tag_up]
	if _lbl_party != null and RunState.party_manager != null:
		_lbl_party.text = "Grupo: %d/%d" % [
			RunState.party_manager.tamanho(),
			PartyManager.MAX_PARTY,
		]
	if _hud_party_retratos != null:
		for filho in _hud_party_retratos.get_children():
			_hud_party_retratos.remove_child(filho)
			filho.queue_free()
		var grupo: Array[PlayerCharacter] = RunState.party()
		for i in grupo.size():
			var m: PlayerCharacter = grupo[i]
			if m == null:
				continue
			var eh_prot: bool = m.eh_protagonista
			var sm: SurvivalState = RunState.survival_de(m)
			var can := sm.cansaco if (sm != null and eh_prot) else 0.0
			var cor_can := _cor_cansaco(can)
			var b := Button.new()
			b.custom_minimum_size = Vector2(146, 40)
			b.text = ""
			b.disabled = false
			var ativo: bool = m == RunState.player
			var estilo_b: StyleBox
			if eh_prot and can >= 70.0:
				estilo_b = ThemeFactory.estilo_botao(Color(0.16, 0.05, 0.05, 0.94), Color(0.94, 0.34, 0.30))
			elif eh_prot and can >= 45.0:
				estilo_b = ThemeFactory.estilo_botao(Color(0.15, 0.12, 0.04, 0.94), Color(0.94, 0.78, 0.28))
			elif eh_prot:
				estilo_b = ThemeFactory.estilo_aba(ativo)
			else:
				estilo_b = ThemeFactory.estilo_botao(Color(0.055, 0.060, 0.075, 0.92), Color(0.36, 0.34, 0.28))
			b.add_theme_stylebox_override("normal", estilo_b)
			b.add_theme_stylebox_override("disabled", estilo_b)
			if eh_prot:
				b.tooltip_text = "%s (%s) · Nv. %d · Cansaço: %d%% (%s) · Total Power %d — clique para abrir Equipamento" % [
					m.nome, m.classe_base, m.nivel, roundi(can), _texto_status_cansaco(can), m.total_power()
				]
			else:
				b.tooltip_text = "[IA] %s (%s) · Nv. %d · Total Power %d · Espólio: %d · Clique para Negociar (inventário privado · imune a fome/sono/paranoia)" % [
					m.nome, m.classe_base, m.nivel, m.total_power(), m.saque_obtido.size()
				]
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 5)
			hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(hb)
			var ic := TextureRect.new()
			ic.texture = CharacterArt.textura_classe(m.classe_id)
			ic.custom_minimum_size = Vector2(26, 26)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(ic)
			var vb_info := VBoxContainer.new()
			vb_info.alignment = BoxContainer.ALIGNMENT_CENTER
			vb_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vb_info.add_theme_constant_override("separation", 0)
			vb_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(vb_info)
			var loc_n := get_node_or_null("/root/Loc")
			var nome_exib: String = String(loc_n.call("t", m.nome)) if loc_n != null else m.nome
			var lm := ThemeFactory.rotulo("%s · Nv.%d" % [nome_exib.left(10), m.nivel], 9, ThemeFactory.COR_DESTAQUE if ativo else ThemeFactory.COR_TEXTO)
			lm.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb_info.add_child(lm)
			var sub_txt := ("Cans: %d%% %s" % [roundi(can), "!" if can >= 45.0 else ""]) if eh_prot else ("IA · PT %d · Negociar" % m.total_power())
			var lc := ThemeFactory.rotulo(sub_txt, 8, cor_can if eh_prot else Color(0.84, 0.78, 0.56))
			lc.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vb_info.add_child(lc)
			if eh_prot:
				b.pressed.connect(func() -> void:
					RunState.selecionar_integrante(0)
					_atualizar_hud()
					if not _esta_bloqueado():
						inventario_tela.abrir(RunState, "equipamento")
				)
			else:
				var npc_ref: PlayerCharacter = m
				b.pressed.connect(func() -> void:
					if not _esta_bloqueado() and _negociacao_modal != null:
						_negociacao_modal.abrir(RunState, npc_ref)
				)
			_hud_party_retratos.add_child(b)


func _atualizar_prompt() -> void:
	if _prompt == null or _prompt_box == null:
		return
	if _ponto_atual == "" or _esta_bloqueado():
		_prompt_box.visible = false
		_sincronizar_tutorial_undertale()
		return
	if _ponto_atual == "kaelen":
		_prompt.text = "[E] Falar com o Ancião Kaelen"
	elif _ponto_atual == "xama":
		_prompt.text = "[E] Falar com o Xamã das Essências"
	elif _ponto_atual == "essencia_treino":
		_prompt.text = "[E] Coletar Essência de Treino"
	elif _ponto_atual == "taverna":
		_prompt.text = "[E] Entrar na Taverna  —  Boatos, Recrutamento & Descanso"
	elif _ponto_atual == "santuario":
		_prompt.text = "[E] Entrar no Santuário  —  Caminho dos Anciões"
	else:
		_prompt.text = "[E] Interagir  —  %s" % _nome_ponto(_ponto_atual)
	_prompt_box.visible = true
	_sincronizar_tutorial_undertale()


func _sincronizar_tutorial_undertale() -> void:
	if _tutorial == null:
		return
	if RunState.tutorial_concluido or not RunState.tutorial_ativo:
		_tutorial.definir_visibilidade_suspensa(false)
		_tutorial.limpar_passo_pratico()
		return
	if _batalha_treino != null and _batalha_treino.visible:
		if _prompt_box != null:
			_prompt_box.visible = false
		if not _teste_cerbero_ativo and not RunState.tutorial_treino_vencido:
			_tutorial.definir_visibilidade_suspensa(false)
			_sincronizar_tutorial_combate()
		else:
			_tutorial.definir_visibilidade_suspensa(true)
		return
	if (inventario_tela != null and inventario_tela.visible) or (ficha != null and ficha.visible) or (_mapa_overlay != null and _mapa_overlay.visible) or (_modal_fim_demo != null and is_instance_valid(_modal_fim_demo)):
		_tutorial.definir_visibilidade_suspensa(true)
		return
	_tutorial.definir_visibilidade_suspensa(false)

	var modal_aberto := _modal_fundo != null and _modal_fundo.visible
	var btn_fechar_modal: Control = _modal_painel.find_child("BtnFecharModal", true, false) as Control if modal_aberto else null

	# 1) Ancião Kaelen — Falar [E] e Iniciar Combate de Treino
	if not RunState.tutorial_treino_vencido:
		if modal_aberto and _painel_aberto == "kaelen":
			var btn_t := _modal_conteudo.find_child("BtnIniciarTreino", true, false) as Control
			_tutorial.mostrar_passo_pratico("surf_treino", "Tutorial (1/6) · Ancião Kaelen", "Clique em 'Iniciar Combate de Treino' para provar sua guarda no combate manual!", "CLIQUE", "kaelen_treino_vencido", btn_t, "Inicie e vença o combate de treino", true)
		elif modal_aberto:
			_tutorial.mostrar_passo_pratico("surf_fechar_1", "Tutorial (1/6) · Ancião Kaelen", "Feche esta janela [Esc] e fale com o Ancião Kaelen [E] na praça central.", "ESC", "kaelen_treino_vencido", btn_fechar_modal, "Feche esta janela e fale com Kaelen", true)
		else:
			var alvo_p: Control = _prompt_box if (_ponto_atual == "kaelen" and _prompt_box.visible) else null
			_tutorial.mostrar_passo_pratico("surf_kaelen_falar", "Tutorial (1/6) · Ancião Kaelen", "Aproxime-se do Ancião Kaelen na praça central e pressione [E] para iniciar sua preparação.", "E", "kaelen_treino_vencido", alvo_p, "Pressione [E] no Ancião Kaelen", false)
		return

	# 2) Coletar Essência de Treino
	if not RunState.tutorial_essencia_coletada:
		if modal_aberto and _painel_aberto == "kaelen":
			var btn_c := _modal_conteudo.find_child("BtnColetarEssencia", true, false) as Control
			_tutorial.mostrar_passo_pratico("surf_essencia", "Tutorial (2/6) · Essência no Chão", "Clique em 'Coletar Essência de Treino' (ou pressione [E] no orbe brilhando no chão).", "E", "essencia_coletada", btn_c, "Absorva a Essência de Treino", true)
		elif modal_aberto:
			_tutorial.mostrar_passo_pratico("surf_fechar_2", "Tutorial (2/6) · Essência no Chão", "Feche esta janela [Esc] e pressione [E] sobre a Essência brilhando no chão.", "ESC", "essencia_coletada", btn_fechar_modal, "Feche esta janela e colete a Essência", true)
		else:
			var alvo_e: Control = _prompt_box if (_ponto_atual == "essencia_treino" and _prompt_box.visible) else null
			_tutorial.mostrar_passo_pratico("surf_essencia", "Tutorial (2/6) · Essência no Chão", "Aproxime-se da Essência de Treino brilhando no chão ao lado de Kaelen e pressione [E]!", "E", "essencia_coletada", alvo_e, "Pressione [E] na Essência de Treino", false)
		return

	# 3) Xamã — Remover/Extrair Essência de Treino
	if not RunState.tutorial_xama_concluido:
		if modal_aberto and _painel_aberto == "xama":
			var btn_ex := _modal_conteudo.find_child("BtnExtrairEssencia_0", true, false) as Control
			_tutorial.mostrar_passo_pratico("surf_xama", "Tutorial (3/6) · Xamã das Essências", "Clique em 'Extrair (-20 g)' para remover a Essência de Treino e liberar o slot!", "CLIQUE", "xama_extracao", btn_ex, "Extraia a Essência de Treino no Xamã", true)
		elif modal_aberto:
			_tutorial.mostrar_passo_pratico("surf_fechar_3", "Tutorial (3/6) · Xamã das Essências", "Feche esta janela [Esc] e fale com o Xamã [E] à direita da fogueira.", "ESC", "xama_extracao", btn_fechar_modal, "Feche e vá até o Xamã [E]", true)
		else:
			var alvo_x: Control = _prompt_box if (_ponto_atual == "xama" and _prompt_box.visible) else null
			_tutorial.mostrar_passo_pratico("surf_xama", "Tutorial (3/6) · Xamã das Essências", "Aproxime-se do Xamã [E] à direita da fogueira para aprender a remover Essências dos 5 slots!", "E", "xama_extracao", alvo_x, "Pressione [E] no Xamã e extraia a essência", false)
		return

	# 4) Taverna & Compra do 1º Boato
	if not RunState.tutorial_boato_comprado:
		if modal_aberto and _painel_aberto == "kaelen":
			var btn_tav := _modal_conteudo.find_child("BtnIrTavernaTutorial", true, false) as Control
			_tutorial.mostrar_passo_pratico("surf_taverna", "Tutorial (4/6) · Taverna & Boatos", "Entre na Taverna e compre seu primeiro Boato com o Taverneiro!", "CLIQUE", "taverna_boato", btn_tav, "Entre na Taverna e compre 1 Boato", true)
		elif modal_aberto:
			_tutorial.mostrar_passo_pratico("surf_fechar_4", "Tutorial (4/6) · Taverna & Boatos", "✓ Essência extraída! Feche esta janela [Esc] e entre na Taverna (noroeste) [E].", "ESC", "taverna_boato", btn_fechar_modal, "Feche esta janela [Esc] e vá à Taverna", true)
		else:
			var alvo_t: Control = _prompt_box if (_ponto_atual == "taverna" and _prompt_box.visible) else null
			_tutorial.mostrar_passo_pratico("surf_taverna", "Tutorial (4/6) · Taverna & Boatos", "Vá até a Taverna (noroeste) e pressione [E] para entrar e comprar seu 1º Boato!", "E", "taverna_boato", alvo_t, "Entre na Taverna [E] e compre 1 Boato", false)
		return

	# 5) Mercado / Aliados — Venda Automática Segura de Sucata (ou Venda a Aliado)
	if not RunState.tutorial_mercado_concluido:
		RunState.garantir_sucata_tutorial()
		if modal_aberto and _painel_aberto == "mercador":
			var btn_suc := _modal_conteudo.find_child("BtnVenderSucata", true, false) as Control
			_tutorial.mostrar_passo_pratico("surf_mercado", "Tutorial (5/6) · Mercado Seguro", "Clique em 'Vender Sucata' (ou negocie na aba 'Vender a Aliados') para concluir!", "CLIQUE", "mercado_venda", btn_suc, "Execute 'Vender Sucata' ou venda a um aliado", true)
		elif modal_aberto and _painel_aberto == "kaelen":
			var btn_m := _modal_conteudo.find_child("BtnIrMercadorTutorial", true, false) as Control
			_tutorial.mostrar_passo_pratico("surf_mercado", "Tutorial (5/6) · Mercado Seguro", "Vá ao Mercador & Baú para testar a venda automática segura de sucata!", "CLIQUE", "mercado_venda", btn_m, "Vá ao Mercador e venda sucata", true)
		elif modal_aberto:
			_tutorial.mostrar_passo_pratico("surf_fechar_5", "Tutorial (5/6) · Mercado Seguro", "Feche esta janela [Esc] e fale com o Mercador & Baú (nordeste) [E].", "ESC", "mercado_venda", btn_fechar_modal, "Feche esta janela e vá ao Mercador", true)
		else:
			var alvo_m: Control = _prompt_box if (_ponto_atual == "mercador" and _prompt_box.visible) else null
			_tutorial.mostrar_passo_pratico("surf_mercado", "Tutorial (5/6) · Mercado Seguro", "Vá ao Mercador & Baú (nordeste) [E] e use 'Vender Sucata' (itens úteis/raros são protegidos)!", "E", "mercado_venda", alvo_m, "Pressione [E] no Mercador e venda sucata", false)
		return

	# 6) Ancião Kaelen — Selamento Pago do Nível 1 do Caminho (80 Ouro)
	if modal_aberto and _painel_aberto == "kaelen":
		var btn_sel := _modal_conteudo.find_child("BtnSelarNivel1_0", true, false) as Control
		_tutorial.mostrar_passo_pratico("surf_juramento", "Tutorial (6/6) · Juramento Pago (80 Ouro)", "Escolha um Caminho do Ancião e clique em 'Selar Nível 1 (80 Ouro)' para abrir o Labirinto!", "CLIQUE", "kaelen_juramento", btn_sel, "Sele o Nível 1 de um Caminho (80 Ouro)", true)
	elif modal_aberto:
		_tutorial.mostrar_passo_pratico("surf_fechar_6", "Tutorial (6/6) · Juramento Pago (80 Ouro)", "✓ Sucata vendida! Feche esta janela [Esc] e volte ao Ancião Kaelen [E] na praça.", "ESC", "kaelen_juramento", btn_fechar_modal, "Feche esta janela [Esc] e volte a Kaelen", true)
	else:
		var alvo_k: Control = _prompt_box if (_ponto_atual == "kaelen" and _prompt_box.visible) else null
		_tutorial.mostrar_passo_pratico("surf_juramento", "Tutorial (6/6) · Juramento Pago (80 Ouro)", "Volte ao Ancião Kaelen [E] na praça central para selar o Nível 1 do seu Caminho (80 Ouro)!", "E", "kaelen_juramento", alvo_k, "Pressione [E] em Kaelen e sele o Nível 1", false)


func _ao_acao_tutorial_combate(acao_id: String) -> void:
	if _batalha_treino == null or not _batalha_treino.visible or _teste_cerbero_ativo:
		return
	if RunState.tutorial_concluido or not RunState.tutorial_ativo or RunState.tutorial_treino_vencido:
		return
	match _passo_combate_tutorial:
		0:
			if acao_id == "ataque" or acao_id == "habilidade":
				_passo_combate_tutorial = 1
		1:
			if acao_id == "habilidade":
				_passo_combate_tutorial = 2
			elif acao_id == "ataque" and _treino_estado != null and not _treino_estado.pode_atacar_no_turno():
				_passo_combate_tutorial = 2
		2:
			if acao_id == "defender" or acao_id == "encerrar" or acao_id == "turno_jogador":
				_passo_combate_tutorial = 3
	call_deferred("_sincronizar_tutorial_combate")


func _sincronizar_tutorial_combate() -> void:
	if _tutorial == null or _batalha_treino == null or not _batalha_treino.visible or _treino_estado == null:
		return
	if _treino_estado.acabou():
		return
	if not _treino_estado.turno_jogador:
		_tutorial.mostrar_passo_pratico(
			"combate_turno_inimigo",
			"Combate · Turno do Inimigo",
			"Observe o contra-ataque do Goblin! Se algum membro seu for ferido, clique nele na silhueta à esquerda para usar Bandagem.",
			"AGUARDE",
			"combate_turno_inimigo",
			null,
			"Aguardando fim do turno inimigo...",
			true,
			"combate"
		)
		return

	var p: PlayerCharacter = RunState.player
	var sem_ataques := not _treino_estado.pode_atacar_no_turno()
	var est_hab := _treino_estado.custo_habilidade()
	var pode_hab := p != null and p.estamina_atual >= est_hab and (not sem_ataques or RunState.classe_id == "sacerdote")
	if _passo_combate_tutorial == 1 and not pode_hab and sem_ataques:
		_passo_combate_tutorial = 2

	match _passo_combate_tutorial:
		0:
			var btn_parte := _batalha_treino.primeira_parte_viva_botao(0, ["braco_adaga", "pernas", "tronco", "cabeca"])
			_tutorial.mostrar_passo_pratico(
				"combate_1_parte",
				"Combate (1/4) · Mira Anatômica (2 Ataques/Turno)",
				"Clique em 'Braço Adaga' do Goblin para atacar um membro! Mutilar o braço tira a arma inimiga; cortar pernas abre a Cabeça.",
				"CLIQUE",
				"combate_ataque",
				btn_parte,
				"Clique na parte destacada do Goblin para atacar",
				true,
				"combate"
			)
		1:
			if _batalha_treino.modo_atual() == "habilidade":
				var alvo_h := _batalha_treino.primeira_parte_viva_botao(0, ["pernas", "tronco", "braco_adaga", "cabeca"])
				_tutorial.mostrar_passo_pratico(
					"combate_2_hab_alvo",
					"Combate (2/4) · Executar Habilidade de Classe",
					"Habilidade pronta! Clique agora na parte destacada do Goblin para desferir sua técnica de classe.",
					"CLIQUE",
					"combate_habilidade",
					alvo_h,
					"Clique numa parte do Goblin para aplicar a habilidade",
					true,
					"combate"
				)
			elif _batalha_treino.menu_habilidades_aberto():
				var btn_hc := _batalha_treino.botao_habilidade_classe()
				_tutorial.mostrar_passo_pratico(
					"combate_2_hab_escolher",
					"Combate (2/4) · Habilidade de Classe",
					"Cada ação gasta Estamina (barra amarela). Clique na sua Habilidade de Classe destacada abaixo!",
					"CLIQUE",
					"combate_habilidade",
					btn_hc,
					"Clique na sua Habilidade de Classe",
					true,
					"combate"
				)
			else:
				var btn_h := _batalha_treino.botao_acao("habilidade")
				_tutorial.mostrar_passo_pratico(
					"combate_2_hab_btn",
					"Combate (2/4) · Habilidades & Estamina",
					"Você tem 2 ataques por turno! Clique em [2 HABILIDADE] para usar sua técnica de classe (ou ataque outra parte do Goblin).",
					"2",
					"combate_habilidade",
					btn_h,
					"Clique em [2 HABILIDADE] (ou dê seu 2º ataque)",
					true,
					"combate"
				)
		2:
			var pode_def := p != null and p.estamina_atual >= BattleState.CUSTO_DEFENDER
			var btn_alvo_fim := _batalha_treino.botao_acao("defender") if pode_def else _batalha_treino.botao_acao("encerrar")
			var tecla_fim := "3" if pode_def else "6"
			var txt_fim := "Sem ataques restantes! Clique em [3 DEFENDER] (-60% dano e bloqueia mutilações) ou [6 ENCERRAR] para passar o turno e recuperar Estamina." if pode_def else "Sem Estamina/ataques! Clique em [6 ENCERRAR] para passar o turno e recuperar Estamina na próxima rodada."
			var status_fim := "Clique em [3 DEFENDER] ou [6 ENCERRAR]" if pode_def else "Clique em [6 ENCERRAR] para encerrar o turno"
			_tutorial.mostrar_passo_pratico(
				"combate_3_turno",
				"Combate (3/4) · Defesa & Fim de Turno",
				txt_fim,
				tecla_fim,
				"combate_encerrar",
				btn_alvo_fim,
				status_fim,
				true,
				"combate"
			)
		_:
			var e0 := _treino_estado.vivo(0)
			var pref_fin: Array = ["cabeca", "tronco", "pernas", "braco_adaga"] if (e0 != null and e0.pernas_cortadas()) else ["tronco", "braco_adaga", "pernas", "cabeca"]
			var btn_fin := _batalha_treino.primeira_parte_viva_botao(0, pref_fin)
			var alvo_fin := btn_fin if _treino_estado.pode_atacar_no_turno() and p != null and p.estamina_atual >= BattleState.CUSTO_ATAQUE else _batalha_treino.botao_acao("encerrar")
			var tecla_f := "CLIQUE" if alvo_fin == btn_fin else "6"
			_tutorial.mostrar_passo_pratico(
				"combate_4_finalizar",
				"Combate (4/4) · Finalize o Goblin & Anatomia",
				"Você já domina o básico! Destrua o Tronco ou a Cabeça para vencer. A silhueta à esquerda mostra seus membros (clique para Bandagem).",
				tecla_f,
				"combate_vitoria",
				alvo_fin,
				"Derrote o Goblin de Treino para concluir a Etapa 1/6",
				true,
				"combate"
			)


func _mostrar_mensagem(txt: String) -> void:
	if _lbl_msg != null:
		_lbl_msg.text = txt


static func _nome_ponto(id: String) -> String:
	match id:
		"xama":
			return "Xamã das Essências"
		"taverna":
			return "Taverna (Boatos & Recrutamento)"
		"mercador":
			return "Mercador & Baú"
		"cemiterio":
			return "Cemitério (Memorial)"
		"portao":
			return "Portão do Labirinto"
		"santuario":
			return "Caminho dos Anciões (Santuário)"
		_:
			return ""

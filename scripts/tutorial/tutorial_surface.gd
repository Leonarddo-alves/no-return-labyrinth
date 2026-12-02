extends Node2D
## Cena fixa e isolada do Tutorial da Superfície (separada da Cidade real).
## Ensina na prática, com TutorialOverlay bloqueador e seta animada, TODAS as mecânicas
## de superfície, progressão, economia, aliados IA e loop principal do jogo:
## 1. Inventário, Empilhamento (x2), Aba de Equipamentos + variação de Total Power & Mochila Descartável
## 2. Xamã das Essências (gerenciamento e extração dos 5 slots fixos)
## 3. Taverna: Recrutamento de Aliados NPCs (IA, inventário privado, imunidade, contratos sem multa, partilha) & Boatos
## 4. Negociação com Aliados (NpcTradeModal: compra/troca justa e auto-equip IA de equipamentos superiores)
## 5. Mercador, Ferreiro (durabilidade/reparo), Venda Segura de Sucata e Baú Persistente
## 6. Ancião Kaelen & Santuário: Caminho do Ancião (Nv 1-5), Ciclo de 7 Dias, Permadeath/Cemitério e Catedral
## 7. Portão do Labirinto: conclui o tutorial completo, salva tutorial_completed=true e abre a Cidade real.

const AREA_LIMITE := Rect2(90.0, 96.0, 1000.0, 520.0)
const POS_SPAWN := Vector2(590.0, 445.0)
const POS_FOGUEIRA := Vector2(590.0, 355.0)
const POS_XAMA := Vector2(820.0, 355.0)
const POS_TAVERNA := Vector2(265.0, 225.0)
const POS_ALIADO := Vector2(500.0, 365.0)
const POS_MERCADOR := Vector2(915.0, 225.0)
const POS_KAELEN := Vector2(360.0, 415.0)
const POS_PORTAO := Vector2(590.0, 145.0)

const RAIO_INTERACAO := 92.0

@onready var piso: Sprite2D = $World/Piso
@onready var estacoes_root: Node2D = $World/Estacoes
@onready var player_actor: PlayerActor = $World/Player
@onready var camera: Camera2D = $World/Camera2D
@onready var inventario_tela: InventoryScreen = $UILayer/Inventario
@onready var negociacao_modal: NpcTradeModal = $UILayer/Negociacao
@onready var fade: ColorRect = $UILayer/Fade
@onready var tutorial_overlay: TutorialOverlay = $TutorialOverlay

var _tema: Theme
var _rng := RandomNumberGenerator.new()
var _concluindo := false
var _ponto_atual := ""
var _modal_ativo := ""

# Nós de estações no mundo (usados como alvo do spotlight/seta do TutorialOverlay)
var _nos_estacoes: Dictionary = {}
var _aliado_no: Node2D = null
var _aliado_npc: PlayerCharacter = null

# UI compacta do pátio de treino
var _lbl_topo_ouro: Label
var _lbl_topo_status: Label
var _btn_inventario_hud: Button
var _prompt_box: PanelContainer
var _prompt_lbl: Label

# Modal reutilizável para Xamã / Taverna / Mercador / Kaelen
var _modal_fundo: ColorRect
var _modal_titulo: Label
var _modal_subtitulo: Label
var _modal_conteudo: VBoxContainer
var _modal_btn_fechar: Button

# Progresso interno das etapas práticas (100% isolado do save principal)
var _equipou_item := false
var _extraiu_essencia := false
var _contratou_aliado := false
var _comprou_boato := false
var _negociou_aliado := false
var _vendeu_sucata := false
var _reparou_item := false
var _selou_caminho := false
var _arma_danificada_ref: Dictionary = {}


func _ready() -> void:
	_tema = ThemeFactory.criar_tema()
	_rng.seed = 4042
	inventario_tela.theme = _tema
	negociacao_modal.theme = _tema
	fade.visible = false

	_configurar_estado_superficie()
	_construir_patio_fixo()
	_construir_ui()

	inventario_tela.alterado.connect(_ao_inventario_alterado)
	inventario_tela.visibility_changed.connect(_ao_visibilidade_inventario)
	negociacao_modal.negociacao_concluida.connect(_ao_negociacao_concluida)
	negociacao_modal.fechado.connect(_ao_negociacao_fechada)

	AudioManager.play_music("city_hub", -5.0)
	_atualizar_hud_topo()
	_atualizar_prompt()
	call_deferred("_iniciar_passos_tutorial")


func _configurar_estado_superficie() -> void:
	var cid := RunState.classe_id if RunState.classe_id != "" else "guerreiro"
	var rid := RunState.raca_id if RunState.raca_id != "" else "humano"
	var dif_id := RunState.dificuldade_id if RunState.dificuldade_id != "" else "facil"

	RunState.party_manager = PartyManager.new()
	RunState.party_records = RunState.party_manager.configurar_grupo(cid, [], _rng, "", rid)
	RunState.expedition = RunState.party_manager.iniciar_expedicao(GameDB.dificuldade(dif_id), _rng, 1, "Pátio de Treino — Superfície")
	RunState.selecionar_integrante(0)
	RunState.em_cidade = true
	RunState.ouro = 260
	RunState.boatos_comprados.clear()
	RunState.boatos_taverna.clear()
	RunState.bau_cidade.clear()

	var p: PlayerCharacter = RunState.protagonista()
	# 1) Essência inicial de treino já ocupando o Slot 1 para ensinar extração no Xamã
	p.absorver_essencia("comum")
	# 2) Equipamentos repetidos empilhados (x2) + item superior + sucata + equipamento desgastado para o Ferreiro
	p.inventario.mochila.clear()
	p.inventario.equipados["mao_principal"] = null
	p.inventario.adicionar("espada_longa", 2)
	p.inventario.adicionar("presa_trplice", 1)
	p.inventario.adicionar("adaga_enferrujada", 2) # sucata vendável segura (empilhada)
	_arma_danificada_ref = ItemDB.criar_equipamento_com_durabilidade("escudo", 0.45)
	p.inventario.adicionar_entrada(_arma_danificada_ref)
	p.inventario.adicionar("racao_militar", 2)
	p.atualizar_peso()
	RunState.garantir_boatos_taverna(_rng)


func _construir_patio_fixo() -> void:
	piso.texture = CityArt.gerar_piso_cidade()
	piso.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	piso.scale = Vector2(1180.0 / maxf(1.0, float(piso.texture.get_width())), 680.0 / maxf(1.0, float(piso.texture.get_height())))

	# Fogueira central decorativa (iluminação acolhedora da praça)
	var fog := Node2D.new()
	fog.name = "FogueiraCentral"
	fog.position = POS_FOGUEIRA
	estacoes_root.add_child(fog)
	var bras := Sprite2D.new()
	bras.texture = CityArt.gerar_braseiro()
	bras.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	fog.add_child(bras)
	var chama := AnimatedSprite2D.new()
	chama.sprite_frames = CityArt.gerar_frames_fogo("fogueira")
	chama.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	chama.position = Vector2(0, -14)
	chama.play("queimar")
	fog.add_child(chama)
	var luz_f := PointLight2D.new()
	luz_f.texture = PixelArt.gerar_textura_luz()
	luz_f.color = Color(1.0, 0.72, 0.36)
	luz_f.energy = 1.35
	luz_f.texture_scale = 2.6
	fog.add_child(luz_f)

	# 6 Estações fixas organizadas em arco claro ao redor da fogueira
	_nos_estacoes["xama"] = _criar_estacao("EstacaoXama", POS_XAMA, CityArt.gerar_xama_npc(), "XAMÃ DAS ESSÊNCIAS", "5 Slots & Extração", Vector2(1.35, 1.35))
	_nos_estacoes["taverna"] = _criar_estacao("EstacaoTaverna", POS_TAVERNA, CityArt.gerar_taverna(), "TAVERNA", "Aliados IA & Boatos", Vector2(0.82, 0.82))
	_nos_estacoes["mercador"] = _criar_estacao("EstacaoMercador", POS_MERCADOR, CityArt.gerar_tenda_mercador(), "MERCADOR & FERREIRO", "Sucata, Reparo & Baú", Vector2(0.82, 0.82))
	_nos_estacoes["kaelen"] = _criar_estacao("EstacaoKaelen", POS_KAELEN, CharacterArt.textura_classe("guerreiro"), "ANCIÃO KAELEN", "Caminho, 7 Dias & Cripta", Vector2(1.45, 1.45))
	_nos_estacoes["portao"] = _criar_estacao("EstacaoPortao", POS_PORTAO, CityArt.gerar_portao_labirinto(), "PORTÃO DA CIDADE", "Concluir Tutorial", Vector2(0.90, 0.90))

	# Aliado recrutado (aparece ao lado da fogueira após ser contratado na Taverna)
	_aliado_no = _criar_estacao("EstacaoAliado", POS_ALIADO, CharacterArt.textura_classe("ladino"), "VEX (ALIADO IA)", "Negociar Espólio [E]", Vector2(1.35, 1.35))
	_aliado_no.visible = false
	_nos_estacoes["aliado"] = _aliado_no

	# Configura jogador em modo cidade livre dentro do pátio
	player_actor.definir_classe(RunState.protagonista().classe_id)
	player_actor.definir_morto(false)
	player_actor.definir_modo_cidade(true, AREA_LIMITE)
	player_actor.teletransportar_cidade(POS_SPAWN)

	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = 1180
	camera.limit_bottom = 680
	camera.global_position = player_actor.global_position
	camera.reset_smoothing()


func _criar_estacao(nome_no: String, pos: Vector2, tex: Texture2D, titulo: String, sub: String, esc: Vector2) -> Node2D:
	var no := Node2D.new()
	no.name = nome_no
	no.position = pos
	estacoes_root.add_child(no)

	var spr := Sprite2D.new()
	spr.texture = tex
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	spr.scale = esc
	no.add_child(spr)

	var lbl_t := ThemeFactory.titulo(titulo, 10, ThemeFactory.COR_DESTAQUE, 1)
	lbl_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_t.position = Vector2(-95, -56)
	lbl_t.custom_minimum_size = Vector2(190, 16)
	lbl_t.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	lbl_t.add_theme_constant_override("outline_size", 4)
	no.add_child(lbl_t)

	var lbl_s := ThemeFactory.rotulo(sub, 8, ThemeFactory.COR_TEXTO)
	lbl_s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_s.position = Vector2(-95, -42)
	lbl_s.custom_minimum_size = Vector2(190, 14)
	lbl_s.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	lbl_s.add_theme_constant_override("outline_size", 3)
	no.add_child(lbl_s)

	return no


func _construir_ui() -> void:
	# Barra superior compacta do Tutorial da Superfície
	var barra := PanelContainer.new()
	barra.theme = _tema
	barra.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.95))
	barra.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	barra.custom_minimum_size = Vector2(610, 0)
	$UILayer.add_child(barra)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	barra.add_child(hb)

	var tit := ThemeFactory.titulo("TUTORIAL DA SUPERFÍCIE", 12, ThemeFactory.COR_DESTAQUE, 2)
	hb.add_child(tit)

	_lbl_topo_ouro = ThemeFactory.rotulo("Ouro: 260 g", 11, Color(0.96, 0.80, 0.36))
	hb.add_child(_lbl_topo_ouro)

	_lbl_topo_status = ThemeFactory.rotulo("Grupo: 1/4 · Poder: 0", 11, ThemeFactory.COR_TEXTO_FRACO)
	_lbl_topo_status.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(_lbl_topo_status)

	_btn_inventario_hud = Button.new()
	_btn_inventario_hud.name = "BtnAbrirInventarioTut"
	_btn_inventario_hud.text = "Inventário [I]"
	_btn_inventario_hud.custom_minimum_size = Vector2(118, 28)
	_btn_inventario_hud.add_theme_font_size_override("font_size", 10)
	_btn_inventario_hud.pressed.connect(_abrir_inventario)
	hb.add_child(_btn_inventario_hud)

	# Prompt inferior de interação [E]
	var c_p := CenterContainer.new()
	c_p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	c_p.offset_top = -126
	c_p.offset_bottom = -74
	c_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UILayer.add_child(c_p)

	_prompt_box = PanelContainer.new()
	_prompt_box.theme = _tema
	_prompt_box.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.95))
	_prompt_box.visible = false
	c_p.add_child(_prompt_box)

	_prompt_lbl = ThemeFactory.rotulo("", 12, ThemeFactory.COR_DESTAQUE)
	_prompt_box.add_child(_prompt_lbl)

	# Modal reutilizável para Xamã, Taverna, Mercador/Ferreiro e Ancião Kaelen
	_modal_fundo = ColorRect.new()
	_modal_fundo.theme = _tema
	_modal_fundo.color = Color(0.006, 0.006, 0.011, 0.82)
	_modal_fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_fundo.visible = false
	_modal_fundo.z_index = 40
	$UILayer.add_child(_modal_fundo)

	var cen := CenterContainer.new()
	cen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_fundo.add_child(cen)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(740, 440)
	painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.985))
	cen.add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	painel.add_child(col)

	var cab := HBoxContainer.new()
	col.add_child(cab)
	var tb := VBoxContainer.new()
	tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(tb)
	_modal_titulo = ThemeFactory.titulo("", 16, ThemeFactory.COR_DESTAQUE, 3)
	tb.add_child(_modal_titulo)
	_modal_subtitulo = ThemeFactory.rotulo("", 10, ThemeFactory.COR_TEXTO_FRACO)
	_modal_subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tb.add_child(_modal_subtitulo)

	_modal_btn_fechar = Button.new()
	_modal_btn_fechar.name = "BtnFecharModalSurf"
	_modal_btn_fechar.text = "Fechar (Esc)"
	_modal_btn_fechar.custom_minimum_size = Vector2(110, 30)
	_modal_btn_fechar.pressed.connect(_fechar_modal)
	cab.add_child(_modal_btn_fechar)

	col.add_child(HSeparator.new())

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(sc)

	_modal_conteudo = VBoxContainer.new()
	_modal_conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_conteudo.add_theme_constant_override("separation", 8)
	sc.add_child(_modal_conteudo)


# ---------------------------------------------------------------- Sequência Completa de Passos

func _iniciar_passos_tutorial() -> void:
	var tm := get_node_or_null("/root/TutorialManager")
	if tm == null:
		return

	var mover_keys := ["mover_cima", "mover_baixo", "mover_esquerda", "mover_direita"]
	var mover_e_int := ["mover_cima", "mover_baixo", "mover_esquerda", "mover_direita", "interagir"]

	var passos: Array[Dictionary] = [
		# 1. Inventário, Empilhamento, Aba de Equipamentos & Total Power
		{
			"id": "surf_open_inv",
			"title": "Inventário & Empilhamento",
			"instruction": "Abra seu Inventário [I] clicando no botão destacado. Itens e equipamentos idênticos empilham (x2, x3) e você pode largar a mochila [B] no Labirinto para ganhar velocidade.",
			"hint": "Clique em [Inventário [I]] ou pressione [I]",
			"arrow_dir": "up",
			"required_action": "inv_opened",
			"target_resolver": func(): return _btn_inventario_hud,
			"allow_keys": ["inventario", "KEY_I", "KEY_TAB"],
			"block_outside_clicks": true,
		},
		{
			"id": "surf_equip_item",
			"title": "Aba Equipamentos & Total Power",
			"instruction": "Na aba Equipamentos, clique na Espada Longa (x2) para equipar 1 unidade! Passar o mouse mostra a variação exata de Total Power; a aba Ficha Anatômica cura membros feridos.",
			"hint": "Clique no primeiro slot de equipamento destacado",
			"arrow_dir": "down",
			"required_action": "item_equipped",
			"target_resolver": func(): return _primeiro_slot_equipamento_inv(),
			"allow_keys": [],
			"block_outside_clicks": true,
		},
		{
			"id": "surf_close_inv",
			"title": "Fechar Inventário",
			"instruction": "Ótimo! Apenas 1 unidade saiu da pilha e seu Total Power subiu. Pressione [Esc] ou feche o Inventário para explorar as estações da Superfície.",
			"hint": "Pressione [Esc] ou clique em [Esc fechar]",
			"arrow_dir": "up",
			"required_action": "inv_closed",
			"target_resolver": func(): return inventario_tela.find_child("BtnFecharInv", true, false) if inventario_tela.visible else _btn_inventario_hud,
			"allow_keys": ["ui_cancel", "KEY_ESCAPE", "inventario", "KEY_I"],
			"block_outside_clicks": false,
		},

		# 2. Xamã das Essências (5 Slots Fixos)
		{
			"id": "surf_goto_xama",
			"title": "Xamã das Essências (5 Slots)",
			"instruction": "Caminhe até o Xamã das Essências à direita da fogueira e pressione [E]. Cada personagem tem 5 slots fixos de Essência — só o Xamã pode extraí-las.",
			"hint": "Vá ao Xamã [WASD] e pressione [E]",
			"arrow_dir": "down",
			"required_action": "xama_opened",
			"target_resolver": func(): return _nos_estacoes.get("xama"),
			"world_box": Vector2(88.0, 96.0),
			"allow_keys": mover_e_int,
			"block_outside_clicks": true,
		},
		{
			"id": "surf_extract_essence",
			"title": "Extrair Essência do Slot",
			"instruction": "Clique em 'Extrair (-20 g)' para liberar o Slot 1. Na Cidade real, extrair custa Ouro e consome Sanidade — planeje suas 5 Essências com cuidado!",
			"hint": "Clique em [Extrair (-20 g)]",
			"arrow_dir": "left",
			"required_action": "essence_extracted",
			"target_resolver": func(): return _modal_conteudo.find_child("BtnExtrairEssenciaTut", true, false) if _modal_fundo.visible else null,
			"allow_keys": [],
			"block_outside_clicks": true,
		},
		{
			"id": "surf_close_xama",
			"title": "Sair do Xamã",
			"instruction": "Slot liberado! Feche a janela do Xamã para seguir à Taverna.",
			"hint": "Clique em [Fechar (Esc)]",
			"arrow_dir": "up",
			"required_action": "modal_closed",
			"target_resolver": func(): return _modal_btn_fechar if _modal_fundo.visible else null,
			"allow_keys": ["ui_cancel", "KEY_ESCAPE"],
			"block_outside_clicks": true,
		},

		# 3. Taverna: Recrutar Aliado NPC (Regras de IA) & Comprar Boato
		{
			"id": "surf_goto_taverna",
			"title": "Taverna: Aliados IA & Boatos",
			"instruction": "Vá até a Taverna (noroeste) e pressione [E]. Lá você contrata até 3 aliados NPCs (sem multa de cancelamento) e compra Boatos com pistas do Labirinto.",
			"hint": "Vá à Taverna [WASD] e pressione [E]",
			"arrow_dir": "down",
			"required_action": "taverna_opened",
			"target_resolver": func(): return _nos_estacoes.get("taverna"),
			"world_box": Vector2(116.0, 106.0),
			"allow_keys": mover_e_int,
			"block_outside_clicks": true,
		},
		{
			"id": "surf_hire_ally",
			"title": "Regras dos Aliados NPCs",
			"instruction": "Clique em 'Contratar Vex (Ladino)'. Aliados são 100% IA no combate (iniciativa, máx. 2 ações ofensivas), têm inventário privado, são imunes a fome/sono/paranoia e dividem saque por Total Power!",
			"hint": "Clique em [Contratar Vex (Grátis)]",
			"arrow_dir": "left",
			"required_action": "ally_hired",
			"target_resolver": func(): return _modal_conteudo.find_child("BtnContratarAliadoTut", true, false) if _modal_fundo.visible else null,
			"allow_keys": [],
			"block_outside_clicks": true,
		},
		{
			"id": "surf_buy_rumor",
			"title": "Boatos & Mapa da Expedição",
			"instruction": "Agora clique em 'Comprar Boato (-15 g)'. Boatos revelam segredos, monstros e marcam Pontos de Interesse no seu mapa (aba Mapa & Guia [I]).",
			"hint": "Clique em [Comprar Boato (-15 g)]",
			"arrow_dir": "left",
			"required_action": "rumor_bought",
			"target_resolver": func(): return _modal_conteudo.find_child("BtnComprarBoatoTut", true, false) if _modal_fundo.visible else null,
			"allow_keys": [],
			"block_outside_clicks": true,
		},
		{
			"id": "surf_close_taverna",
			"title": "Sair da Taverna",
			"instruction": "Aliado contratado e Boato registrado! Feche a Taverna para negociar com Vex junto à fogueira.",
			"hint": "Clique em [Fechar (Esc)]",
			"arrow_dir": "up",
			"required_action": "modal_closed",
			"target_resolver": func(): return _modal_btn_fechar if _modal_fundo.visible else null,
			"allow_keys": ["ui_cancel", "KEY_ESCAPE"],
			"block_outside_clicks": true,
		},

		# 4. Negociação com Aliado NPC (Compra/Troca + Auto-Equip IA sem abrir inventário)
		{
			"id": "surf_goto_ally",
			"title": "Negociação com Aliado",
			"instruction": "Aproxime-se de Vex ao lado da fogueira e pressione [E]. Você nunca abre o inventário dos NPCs — mas pode negociar o espólio da partilha de loot (na Cidade ou em fogueiras)!",
			"hint": "Vá até Vex [WASD] e pressione [E]",
			"arrow_dir": "down",
			"required_action": "trade_opened",
			"target_resolver": func(): return _nos_estacoes.get("aliado"),
			"world_box": Vector2(88.0, 96.0),
			"allow_keys": mover_e_int,
			"block_outside_clicks": true,
		},
		{
			"id": "surf_complete_trade",
			"title": "Troca Justa & Auto-Equip IA",
			"instruction": "Selecione o Elmo de Ferro de Vex à esquerda, marque um item da sua mochila (ou clique em 'Valor Justo' em Ouro) e clique em 'PROPOR COMPRA / TROCA'. Se der uma arma superior, Vex a equipa via IA!",
			"hint": "Conclua uma compra ou troca justa com Vex",
			"arrow_dir": "up",
			"required_action": "trade_completed",
			"target_resolver": func(): return negociacao_modal.find_child("BtnProporNegociacao", true, false) if negociacao_modal.visible else null,
			"allow_keys": [],
			"block_outside_clicks": false,
		},
		{
			"id": "surf_close_trade",
			"title": "Fechar Negociação",
			"instruction": "Negociação fechada! Pressione [Esc] ou clique em 'Fechar' para visitar o Mercador e o Ferreiro.",
			"hint": "Clique em [Fechar] ou pressione [Esc]",
			"arrow_dir": "down",
			"required_action": "trade_closed",
			"target_resolver": func(): return negociacao_modal.find_child("BtnFecharNegociacao", true, false) if negociacao_modal.visible else null,
			"allow_keys": ["ui_cancel", "KEY_ESCAPE"],
			"block_outside_clicks": false,
		},

		# 5. Mercador, Ferreiro (Durabilidade) & Baú Persistente
		{
			"id": "surf_goto_mercador",
			"title": "Mercador, Ferreiro & Baú",
			"instruction": "Vá até a tenda do Mercador & Ferreiro (nordeste) e pressione [E]. Lá você vende sucata com segurança, repara durabilidade de equipamentos e guarda itens no Baú da Cidade.",
			"hint": "Vá ao Mercador [WASD] e pressione [E]",
			"arrow_dir": "down",
			"required_action": "mercador_opened",
			"target_resolver": func(): return _nos_estacoes.get("mercador"),
			"world_box": Vector2(116.0, 106.0),
			"allow_keys": mover_e_int,
			"block_outside_clicks": true,
		},
		{
			"id": "surf_sell_junk",
			"title": "Venda Segura de Sucata",
			"instruction": "Clique em 'Vender Sucata'. O sistema vende só espólio comum e comida podre (1g), protegendo itens raros, úteis, favoritos, médicos e não-identificados!",
			"hint": "Clique em [Vender Sucata]",
			"arrow_dir": "left",
			"required_action": "junk_sold",
			"target_resolver": func(): return _modal_conteudo.find_child("BtnVenderSucataTut", true, false) if _modal_fundo.visible else null,
			"allow_keys": [],
			"block_outside_clicks": true,
		},
		{
			"id": "surf_repair_gear",
			"title": "Ferreiro: Durabilidade & Baú",
			"instruction": "Equipamentos desgastam em combate e perdem eficácia abaixo de 50%/25%/5% (ou quebram!). Clique em 'Reparar Escudo' — e lembre-se de guardar reservas no Baú Persistente.",
			"hint": "Clique em [Reparar Escudo]",
			"arrow_dir": "left",
			"required_action": "gear_repaired",
			"target_resolver": func(): return _modal_conteudo.find_child("BtnRepararTut", true, false) if _modal_fundo.visible else null,
			"allow_keys": [],
			"block_outside_clicks": true,
		},
		{
			"id": "surf_close_mercador",
			"title": "Sair do Mercador",
			"instruction": "Equipamento reparado! Feche a janela e fale com o Ancião Kaelen (sudoeste).",
			"hint": "Clique em [Fechar (Esc)]",
			"arrow_dir": "up",
			"required_action": "modal_closed",
			"target_resolver": func(): return _modal_btn_fechar if _modal_fundo.visible else null,
			"allow_keys": ["ui_cancel", "KEY_ESCAPE"],
			"block_outside_clicks": true,
		},

		# 6. Ancião Kaelen & Santuário (Caminho dos Anciões, 7 Dias, Permadeath & Catedral)
		{
			"id": "surf_goto_kaelen",
			"title": "Ancião Kaelen & Santuário",
			"instruction": "Vá até o Ancião Kaelen (sudoeste) e pressione [E] para aprender sobre os Caminhos do Ancião, o Ciclo de 7 Dias, Permadeath e a Catedral.",
			"hint": "Vá até Kaelen [WASD] e pressione [E]",
			"arrow_dir": "down",
			"required_action": "kaelen_opened",
			"target_resolver": func(): return _nos_estacoes.get("kaelen"),
			"world_box": Vector2(88.0, 96.0),
			"allow_keys": mover_e_int,
			"block_outside_clicks": true,
		},
		{
			"id": "surf_seal_path",
			"title": "Caminho do Ancião, 7 Dias & Permadeath",
			"instruction": "Clique em 'Selar Nível 1 (80 g)'. A escolha é irreversível (Nv 1–5). No Labirinto você tem 7 dias (336 turnos) até o Portal puxá-lo de volta; mortes são permanentes (Cemitério) e amputações curam na Catedral!",
			"hint": "Clique em [Selar Nível 1 (80 g)]",
			"arrow_dir": "left",
			"required_action": "path_sealed",
			"target_resolver": func(): return _modal_conteudo.find_child("BtnSelarCaminhoTut", true, false) if _modal_fundo.visible else null,
			"allow_keys": [],
			"block_outside_clicks": true,
		},
		{
			"id": "surf_close_kaelen",
			"title": "Juramento Selado",
			"instruction": "Você domina todas as mecânicas do jogo! Feche a janela e caminhe até o Portão da Cidade ao norte.",
			"hint": "Clique em [Fechar (Esc)]",
			"arrow_dir": "up",
			"required_action": "modal_closed",
			"target_resolver": func(): return _modal_btn_fechar if _modal_fundo.visible else null,
			"allow_keys": ["ui_cancel", "KEY_ESCAPE"],
			"block_outside_clicks": true,
		},

		# 7. Portão da Cidade — Conclusão Final do Tutorial
		{
			"id": "surf_enter_gate",
			"title": "Portão da Cidade — Pronto para Jogar!",
			"instruction": "Aproxime-se do Portão ao norte e pressione [E] para concluir o tutorial completo e iniciar sua jornada livre na Cidade Refúgio!",
			"hint": "Vá até o Portão [WASD] e pressione [E]",
			"arrow_dir": "down",
			"required_action": "gate_entered",
			"target_resolver": func(): return _nos_estacoes.get("portao"),
			"world_box": Vector2(126.0, 108.0),
			"allow_keys": mover_e_int,
			"block_outside_clicks": true,
		},
	]

	tm.begin_sequence(passos, tutorial_overlay)


# ---------------------------------------------------------------- Loop & Interação

func _process(_delta: float) -> void:
	if _concluindo:
		return
	var bloqueado := _esta_bloqueado()
	player_actor.bloqueio_movimento_cidade = bloqueado
	camera.global_position = player_actor.global_position
	if not bloqueado:
		_detectar_estacao_proxima()


func _esta_bloqueado() -> bool:
	return _concluindo or _modal_fundo.visible or inventario_tela.visible or negociacao_modal.visible


func _detectar_estacao_proxima() -> void:
	var melhor := ""
	var melhor_dist := RAIO_INTERACAO
	var ppos := player_actor.position
	for pid_raw in _nos_estacoes:
		var pid := String(pid_raw)
		var no: Node2D = _nos_estacoes[pid]
		if no == null or not no.visible:
			continue
		var d := ppos.distance_to(no.position)
		if d < melhor_dist:
			melhor_dist = d
			melhor = pid
	if melhor != _ponto_atual:
		_ponto_atual = melhor
		_atualizar_prompt()


func _unhandled_input(evento: InputEvent) -> void:
	if _concluindo:
		return
	if evento is InputEventKey and evento.echo:
		return
	if evento.is_action_pressed("ui_cancel"):
		if _modal_fundo.visible:
			_fechar_modal()
			get_viewport().set_input_as_handled()
		return
	if evento.is_action_pressed("inventario") or (evento is InputEventKey and (evento as InputEventKey).pressed and (evento as InputEventKey).keycode == KEY_I):
		if not _modal_fundo.visible and not negociacao_modal.visible:
			if inventario_tela.visible:
				inventario_tela.fechar_tela()
			else:
				_abrir_inventario()
			get_viewport().set_input_as_handled()
		return
	if _esta_bloqueado():
		return
	if evento.is_action_pressed("interagir"):
		_interagir_ponto_atual()
		get_viewport().set_input_as_handled()


func _interagir_ponto_atual() -> void:
	if _ponto_atual == "":
		return
	var tm := get_node_or_null("/root/TutorialManager")
	match _ponto_atual:
		"xama":
			_abrir_modal("xama")
			if tm != null:
				tm.notify_action("xama_opened")
		"taverna":
			_abrir_modal("taverna")
			if tm != null:
				tm.notify_action("taverna_opened")
		"aliado":
			if _aliado_npc != null:
				negociacao_modal.abrir(RunState, _aliado_npc)
				if tm != null:
					tm.notify_action("trade_opened")
		"mercador":
			_abrir_modal("mercador")
			if tm != null:
				tm.notify_action("mercador_opened")
		"kaelen":
			_abrir_modal("kaelen")
			if tm != null:
				tm.notify_action("kaelen_opened")
		"portao":
			if _selou_caminho:
				_concluir_no_portao()


# ---------------------------------------------------------------- Inventário & Negociação Callbacks

func _abrir_inventario() -> void:
	if _modal_fundo.visible or negociacao_modal.visible:
		return
	inventario_tela.abrir(RunState, "equipamentos")
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null:
		tm.notify_action("inv_opened")


func _primeiro_slot_equipamento_inv() -> Control:
	if not inventario_tela.visible:
		return null
	for ch in inventario_tela._grid_mochila.get_children():
		var card := ch as ItemSlotCard
		if card != null and not card.entrada.is_empty():
			var iid := String(card.entrada.get("id", ""))
			if ItemDB.equipavel(iid):
				return card
	return null


func _ao_inventario_alterado() -> void:
	var p: PlayerCharacter = RunState.protagonista()
	if p != null and p.inventario != null:
		if not _equipou_item:
			_equipou_item = true
			var tm := get_node_or_null("/root/TutorialManager")
			if tm != null:
				tm.notify_action("item_equipped")
	_atualizar_hud_topo()


func _ao_visibilidade_inventario() -> void:
	if not inventario_tela.visible and _equipou_item:
		var tm := get_node_or_null("/root/TutorialManager")
		if tm != null:
			tm.notify_action("inv_closed")
	_atualizar_hud_topo()
	_atualizar_prompt()


func _ao_negociacao_concluida(_res: Dictionary) -> void:
	_negociou_aliado = true
	_atualizar_hud_topo()
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null:
		tm.notify_action("trade_completed")


func _ao_negociacao_fechada() -> void:
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null and _negociou_aliado:
		tm.notify_action("trade_closed")
	_atualizar_hud_topo()
	_atualizar_prompt()


# ---------------------------------------------------------------- Modais das Estações

func _abrir_modal(tipo: String) -> void:
	_modal_ativo = tipo
	_reconstruir_modal()
	_modal_fundo.visible = true
	_atualizar_prompt()


func _fechar_modal() -> void:
	if not _modal_fundo.visible:
		return
	_modal_fundo.visible = false
	_modal_ativo = ""
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null:
		tm.notify_action("modal_closed")
	_atualizar_hud_topo()
	_atualizar_prompt()


func _reconstruir_modal() -> void:
	for ch in _modal_conteudo.get_children():
		_modal_conteudo.remove_child(ch)
		ch.queue_free()

	var p: PlayerCharacter = RunState.protagonista()
	var tm := get_node_or_null("/root/TutorialManager")

	match _modal_ativo:
		"xama":
			_modal_titulo.text = "XAMÃ DAS ESSÊNCIAS"
			_modal_subtitulo.text = "Cada aventureiro possui 5 slots fixos de Essências. Somente o Xamã remove Essências indesejadas."
			var l_info := ThemeFactory.rotulo("• Essências dão bônus permanentes de atributos, habilidades ativas e passivas.\n• Na Cidade real, extrair cobra Ouro (escalado pelo Rank) e -10 de Sanidade.", 11, ThemeFactory.COR_TEXTO)
			l_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_modal_conteudo.add_child(l_info)
			var eid0 := p.essencia_em(0)
			if eid0 != "":
				var hb := HBoxContainer.new()
				hb.add_theme_constant_override("separation", 10)
				_modal_conteudo.add_child(hb)
				var lr := ThemeFactory.rotulo("Slot 1: %s [%s]" % [EssenciaDB.nome(eid0), EssenciaDB.rank(eid0)], 12, EssenciaDB.cor_rank(eid0))
				lr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				hb.add_child(lr)
				var b_ex := Button.new()
				b_ex.name = "BtnExtrairEssenciaTut"
				b_ex.text = "Extrair (-20 g)"
				b_ex.custom_minimum_size = Vector2(140, 32)
				b_ex.pressed.connect(func() -> void:
					var res := RunState.remover_essencia_no_xama(p, 0, true)
					if bool(res.get("ok", false)):
						_extraiu_essencia = true
						_atualizar_hud_topo()
						_reconstruir_modal()
						if tm != null:
							tm.notify_action("essence_extracted")
				)
				hb.add_child(b_ex)
			else:
				_modal_conteudo.add_child(ThemeFactory.rotulo("✓ Slot 1 liberado com sucesso! (Slots ocupados: 0/5)", 12, Color(0.55, 0.90, 0.56)))

		"taverna":
			_modal_titulo.text = "TAVERNA — ALIADOS IA & BOATOS"
			_modal_subtitulo.text = "Monte um grupo de até 3 NPCs + você (4 total) e compre boatos para mapear o Labirinto."
			var l_reg := ThemeFactory.rotulo(
				"REGRAS DOS ALIADOS NPCs:\n• Combate 100% IA (ordem de iniciativa, máx. 2 ações ofensivas/turno, foco tático por classe).\n• Inventário privado (uso autônomo de poções e equipamentos; negocie o espólio via Negociação).\n• Imunes a fome, sono/cansaço e paranoia (só o protagonista sofre sobrevivência).\n• Contratos renováveis sem custo de cancelamento e partilha de loot proporcional ao Total Power.",
				10,
				ThemeFactory.COR_TEXTO
			)
			l_reg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_modal_conteudo.add_child(l_reg)

			var hb_c := HBoxContainer.new()
			hb_c.add_theme_constant_override("separation", 10)
			_modal_conteudo.add_child(hb_c)
			var lc := ThemeFactory.rotulo("Vex · Ladino (Nv.1) · Contrato renovável (0 multa)", 11, ThemeFactory.COR_DESTAQUE)
			lc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb_c.add_child(lc)
			var b_cont := Button.new()
			b_cont.name = "BtnContratarAliadoTut"
			b_cont.text = "Contratado ✓" if _contratou_aliado else "Contratar Vex (Grátis)"
			b_cont.disabled = _contratou_aliado
			b_cont.custom_minimum_size = Vector2(180, 32)
			b_cont.pressed.connect(func() -> void:
				var rec := RunState.contratar_aliado("ladino", "Vex", _rng)
				if rec != null:
					_contratou_aliado = true
					_aliado_npc = RunState.party_manager.integrante_por_id(rec.id)
					if _aliado_npc != null:
						# Coloca um item de espólio de partilha no NPC para o passo de Negociação
						_aliado_npc.adicionar_saque_npc(ItemDB.criar_equipamento_com_durabilidade("elmo_ferro", 1.0))
						_aliado_npc.adicionar_saque_npc(FoodDB.criar_entrada("carne_seca", "Media", 2))
					_aliado_no.visible = true
					_atualizar_hud_topo()
					_reconstruir_modal()
					if tm != null:
						tm.notify_action("ally_hired")
			)
			hb_c.add_child(b_cont)

			_modal_conteudo.add_child(HSeparator.new())
			var hb_b := HBoxContainer.new()
			hb_b.add_theme_constant_override("separation", 10)
			_modal_conteudo.add_child(hb_b)
			var lb := ThemeFactory.rotulo("Boato do Taverneiro: \"Covil oculto e fogueiras antigas no Andar 1\"", 11, ThemeFactory.COR_TEXTO)
			lb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb_b.add_child(lb)
			var b_boato := Button.new()
			b_boato.name = "BtnComprarBoatoTut"
			b_boato.text = "Boato Comprado ✓" if _comprou_boato else "Comprar Boato (-15 g)"
			b_boato.disabled = _comprou_boato or not _contratou_aliado
			b_boato.custom_minimum_size = Vector2(180, 32)
			b_boato.pressed.connect(func() -> void:
				if RunState.ouro >= 15:
					RunState.ouro -= 15
				_comprou_boato = true
				AudioManager.tocar_moedas()
				_atualizar_hud_topo()
				_reconstruir_modal()
				if tm != null:
					tm.notify_action("rumor_bought")
			)
			hb_b.add_child(b_boato)

		"mercador":
			_modal_titulo.text = "MERCADOR, FERREIRO & BAÚ PERSISTENTE"
			_modal_subtitulo.text = "Venda sucata com segurança, repare durabilidade e armazene reservas no Baú da Cidade."
			var l_m := ThemeFactory.rotulo(
				"• Vender Sucata: liquida apenas espólio comum e comida estragada (1g), protegendo itens raros, úteis, favoritos e não-identificados.\n• Ferreiro: equipamentos perdem eficácia abaixo de 50% / 25% / 5% de durabilidade e quebram em 0%.\n• Baú da Cidade: guarda itens em segurança entre expedições sem pesar na mochila.",
				10,
				ThemeFactory.COR_TEXTO
			)
			l_m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_modal_conteudo.add_child(l_m)

			var res_suc := RunState.resumo_sucata_vendavel()
			var hb_s := HBoxContainer.new()
			hb_s.add_theme_constant_override("separation", 10)
			_modal_conteudo.add_child(hb_s)
			var ls := ThemeFactory.rotulo("Sucata vendável na mochila: %d item(ns) (+%d g)" % [int(res_suc.get("qtd", 0)), int(res_suc.get("ouro", 0))], 11, ThemeFactory.COR_TEXTO)
			ls.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb_s.add_child(ls)
			var b_suc := Button.new()
			b_suc.name = "BtnVenderSucataTut"
			b_suc.text = "Sucata Vendida ✓" if _vendeu_sucata else "Vender Sucata"
			b_suc.disabled = _vendeu_sucata
			b_suc.custom_minimum_size = Vector2(160, 32)
			b_suc.pressed.connect(func() -> void:
				RunState.vender_sucata_cidade()
				_vendeu_sucata = true
				_atualizar_hud_topo()
				_reconstruir_modal()
				if tm != null:
					tm.notify_action("junk_sold")
			)
			hb_s.add_child(b_suc)

			_modal_conteudo.add_child(HSeparator.new())
			var custo_rep := Inventory.calcular_custo_reparo(_arma_danificada_ref)
			var hb_r := HBoxContainer.new()
			hb_r.add_theme_constant_override("separation", 10)
			_modal_conteudo.add_child(hb_r)
			var lr2 := ThemeFactory.rotulo("Escudo de Madeira — Durabilidade: %s" % Inventory.texto_durabilidade(_arma_danificada_ref), 11, Color(0.92, 0.80, 0.28) if not _reparou_item else Color(0.55, 0.90, 0.56))
			lr2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hb_r.add_child(lr2)
			var b_rep := Button.new()
			b_rep.name = "BtnRepararTut"
			b_rep.text = "Reparado 100% ✓" if _reparou_item else "Reparar Escudo (-%d g)" % custo_rep
			b_rep.disabled = _reparou_item or not _vendeu_sucata
			b_rep.custom_minimum_size = Vector2(180, 32)
			b_rep.pressed.connect(func() -> void:
				RunState.reparar_item_cidade(_arma_danificada_ref)
				_reparou_item = true
				_atualizar_hud_topo()
				_reconstruir_modal()
				if tm != null:
					tm.notify_action("gear_repaired")
			)
			hb_r.add_child(b_rep)

		"kaelen":
			_modal_titulo.text = "ANCIÃO KAELEN — CAMINHO, 7 DIAS & PERMADEATH"
			_modal_subtitulo.text = "Domine as leis finais do Labirinto antes de cruzar o Portão da Cidade."
			var l_k := ThemeFactory.rotulo(
				"• Caminho do Ancião (Santuário): cada classe escolhe 1 entre 5 trilhas irreversíveis (Nv 1–5), evoluindo com Ouro e Essências.\n• Ciclo de 7 Dias: cada expedição dura 7 dias (336 turnos de 30 min) — ao fim do 7º dia o Portal puxa o grupo de volta.\n• Permadeath & Cemitério: heróis e aliados caídos ficam registrados na Cripta.\n• Catedral: regenera membros amputados e purifica maldições.",
				10,
				ThemeFactory.COR_TEXTO
			)
			l_k.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_modal_conteudo.add_child(l_k)

			var trilhas := ElderPathDB.trilhas_da_classe(p.classe_id)
			var t0: Dictionary = trilhas[0] if not trilhas.is_empty() else {"id": "guardiao", "nome": "Trilha do Ancião", "resumo": "Maestria inicial de combate."}
			var hb_k := HBoxContainer.new()
			hb_k.add_theme_constant_override("separation", 10)
			_modal_conteudo.add_child(hb_k)
			var lk2 := ThemeFactory.rotulo("%s — %s" % [String(t0.get("nome", "Trilha")), String(t0.get("resumo", ""))], 11, ThemeFactory.COR_DESTAQUE)
			lk2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lk2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			hb_k.add_child(lk2)
			var b_sel := Button.new()
			b_sel.name = "BtnSelarCaminhoTut"
			b_sel.text = "Nível 1 Selado ✓" if _selou_caminho else "Selar Nível 1 (80 g)"
			b_sel.disabled = _selou_caminho
			b_sel.custom_minimum_size = Vector2(180, 34)
			var tid0 := String(t0.get("id", ""))
			b_sel.pressed.connect(func() -> void:
				var res_c := p.escolher_caminho_anciao(tid0, RunState.ouro)
				if bool(res_c.get("ok", false)):
					RunState.ouro = maxi(0, RunState.ouro - int(res_c.get("custo_ouro", 0)))
				_selou_caminho = true
				AudioManager.play_sfx("level_up", false, -3.0)
				_atualizar_hud_topo()
				_reconstruir_modal()
				if tm != null:
					tm.notify_action("path_sealed")
			)
			hb_k.add_child(b_sel)


func _concluir_no_portao() -> void:
	if _concluindo:
		return
	_concluindo = true
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null:
		tm.notify_action("gate_entered")
	AudioManager.play_sfx("level_up", false, -3.0)
	fade.visible = true
	fade.color = Color(0.18, 0.42, 0.86, 0.0)
	var tw := create_tween()
	tw.tween_property(fade, "color", Color(0.0, 0.0, 0.0, 1.0), 0.50)
	await tw.finished
	if tm != null:
		tm.complete_tutorial()


func _atualizar_hud_topo() -> void:
	var p: PlayerCharacter = RunState.protagonista()
	if _lbl_topo_ouro != null:
		_lbl_topo_ouro.text = "Ouro: %d g" % RunState.ouro
	if _lbl_topo_status != null and p != null:
		_lbl_topo_status.text = "Grupo: %d/4 · Poder Total: %d · Essências: %d/5" % [
			RunState.party().size(), p.total_power(), p.essencias_preenchidas()
		]


func _atualizar_prompt() -> void:
	if _prompt_box == null or _prompt_lbl == null:
		return
	if _esta_bloqueado() or _ponto_atual == "":
		_prompt_box.visible = false
		return
	match _ponto_atual:
		"xama":
			_prompt_lbl.text = "[E] Falar com o Xamã das Essências"
		"taverna":
			_prompt_lbl.text = "[E] Entrar na Taverna (Aliados IA & Boatos)"
		"aliado":
			_prompt_lbl.text = "[E] Negociar com Vex (Espólio da Partilha)"
		"mercador":
			_prompt_lbl.text = "[E] Falar com o Mercador & Ferreiro"
		"kaelen":
			_prompt_lbl.text = "[E] Falar com o Ancião Kaelen"
		"portao":
			_prompt_lbl.text = "[E] Atravessar o Portão — Concluir Tutorial" if _selou_caminho else "Complete as estações antes de cruzar o Portão"
		_:
			_prompt_box.visible = false
			return
	_prompt_box.visible = true

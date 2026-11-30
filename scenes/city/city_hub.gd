extends Node2D
## Hub Mínimo da Cidade: modo pacífico (sem turnos/fome/sanidade), party seguidora,
## 4 pontos de interação (Taverna, Mercador & Baú, Cemitério, Portão do Labirinto)
## e Mapa Rápido (M) para teleporte entre os Marker2D.

const CENA_EXPEDICAO := "res://game.tscn"
const CENA_MENU := "res://main.tscn"
const CENA_SANTUARIO := "res://scenes/city/elder_sanctuary.tscn"
const CENA_FOGO := preload("res://scenes/city/animated_fire.tscn")
const CENA_TUTORIAL := preload("res://scenes/ui/tutorial_overlay.tscn")
const LIMITES_CIDADE := Rect2(26.0, 26.0, 1388.0, 752.0)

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
var _tutorial: TutorialOverlay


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
	var prot: PlayerCharacter = RunState.protagonista()
	player_actor.definir_classe(prot.classe_id if prot != null else RunState.classe_id)
	player_actor.definir_modo_cidade(true, LIMITES_CIDADE)
	if RunState.retornando_do_santuario:
		RunState.retornando_do_santuario = false
		player_actor.teletransportar_cidade(Vector2(720.0, 128.0))
	else:
		player_actor.teletransportar_cidade(Vector2(722.0, 470.0))

	_construir_cenario_cidade()
	_conectar_areas()
	_construir_ui()
	_sincronizar_seguidores(true)
	_atualizar_hud()
	_mostrar_mensagem("Bem-vindo ao Refúgio. Explore a cidade ou pressione M para o Mapa Rápido.")
	_tutorial = CENA_TUTORIAL.instantiate() as TutorialOverlay
	add_child(_tutorial)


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
	_adicionar_placa_area(Vector2(410.0, 174.0), "TAVERNA", "Recrutamento de Aliados", Color(1.0, 0.82, 0.44))
	_adicionar_placa_area(Vector2(1062.0, 198.0), "MERCADOR & BAÚ", "Loja · Reparo · Baú Persistente", Color(0.96, 0.86, 0.50))
	_adicionar_placa_area(Vector2(372.0, 524.0), "CEMITÉRIO", "Memorial dos Caídos", Color(0.76, 0.90, 1.0))
	_adicionar_placa_area(Vector2(1208.0, 520.0), "PORTÃO DO LABIRINTO", "Iniciar Expedição (Andar 1)", Color(1.0, 0.78, 0.36))
	_adicionar_placa_area(Vector2(720.0, 44.0), "CAMINHO DOS ANCIÕES", "Santuário de Classe", Color(0.98, 0.86, 0.46))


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
	placa.custom_minimum_size = Vector2(188, 0)
	placa.position = Vector2(-94, -22)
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
	return _modal_fundo.visible or _mapa_overlay.visible or ficha.visible or inventario_tela.visible


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.echo:
		return
	if evento.is_action_pressed("ui_cancel"):
		if _modal_fundo.visible:
			_fechar_modal()
		elif _mapa_overlay.visible:
			_fechar_mapa_rapido()
		elif ficha.visible:
			ficha.fechar()
		elif inventario_tela.visible:
			inventario_tela.visible = false
		else:
			get_tree().change_scene_to_file(CENA_MENU)
		get_viewport().set_input_as_handled()
		return
	if evento.is_action_pressed("minimapa"):
		if _modal_fundo.visible or ficha.visible or inventario_tela.visible:
			return
		_mapa_overlay.visible = not _mapa_overlay.visible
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
	_painel_aberto = ponto_id
	_modal_fundo.visible = true
	_reconstruir_modal()
	if ponto_id == "taverna" and _tutorial != null:
		_tutorial.mostrar_etapa_se_pendente(1)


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
	_atualizar_hud()
	_atualizar_prompt()


func _fechar_mapa_rapido() -> void:
	_mapa_overlay.visible = false


func _reconstruir_modal() -> void:
	for filho in _modal_conteudo.get_children():
		filho.queue_free()
	match _painel_aberto:
		"taverna":
			_montar_painel_taverna()
		"mercador":
			_montar_painel_mercador()
		"cemiterio":
			_montar_painel_cemiterio()
		"portao":
			_montar_painel_portao()
	_atualizar_hud()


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
		var tag := "[Protagonista]" if rec.eh_protagonista else "[Aliado]"
		var lbl := ThemeFactory.rotulo("%s %s — %s (%s) · FOR %d VIT %d AGI %d INT %d PER %d" % [
			tag, rec.nome, rec.classe_base, String(dados.get("papel", "")),
			rec.forca, rec.vitalidade, rec.agilidade, rec.inteligencia, rec.percepcao
		], 11, ThemeFactory.COR_TEXTO)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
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


# 2) MERCADOR & BAÚ
func _montar_painel_mercador() -> void:
	_modal_titulo.text = "MERCADOR & BAÚ PERSISTENTE"
	_modal_subtitulo.text = "Ouro disponível: %d · Itens no Baú: %d (persiste entre expedições)" % [RunState.ouro, RunState.bau_cidade.size()]

	var abas := HBoxContainer.new()
	abas.add_theme_constant_override("separation", 8)
	_modal_conteudo.add_child(abas)
	for par in [["comprar", "Comprar"], ["vender", "Vender & Reparar"], ["bau", "Baú Persistente"]]:
		var b := Button.new()
		b.text = String(par[1])
		b.custom_minimum_size = Vector2(140, 28)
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

	match _aba_mercador:
		"comprar":
			for item in CATALOGO_LOJA:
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
			_modal_conteudo.add_child(ThemeFactory.rotulo("MOCHILA (VENDER / REPARAR / GUARDAR)", 11, ThemeFactory.COR_DESTAQUE))
			if p.inventario.mochila.is_empty():
				_modal_conteudo.add_child(ThemeFactory.rotulo("Mochila vazia.", 10, ThemeFactory.COR_TEXTO_FRACO))
			for ent in p.inventario.mochila:
				var hm := HBoxContainer.new()
				hm.add_theme_constant_override("separation", 6)
				_modal_conteudo.add_child(hm)
				var eid := String(ent.get("id", ""))
				var qtd := int(ent.get("qtd", 1))
				var nome_e := FoodDB.rotulo_comida(ent) if FoodDB.eh_comida(eid) else ItemDB.nome(eid)
				var lm := ThemeFactory.rotulo("%s x%d" % [nome_e, qtd], 11, ThemeFactory.COR_TEXTO)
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
				var base_v := ItemDB.valor_ouro(eid)
				if base_v <= 0 and FoodDB.eh_comida(eid):
					base_v = 16
				var val_venda := maxi(3, roundi(float(base_v) * 0.55))
				var bm_vend := Button.new()
				bm_vend.text = "Vender (+%d g)" % val_venda
				bm_vend.pressed.connect(func() -> void:
					var res := RunState.vender_item_cidade(ref_ent)
					_mostrar_mensagem(String(res.get("texto", "")))
					_reconstruir_modal()
				)
				hm.add_child(bm_vend)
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
	_modal_titulo.text = "PORTÃO DO LABIRINTO"
	_modal_subtitulo.text = "Confirme seu grupo antes de descer para o Andar 1 (Cavernas dos Goblins)."

	_modal_conteudo.add_child(ThemeFactory.rotulo("EXPEDIÇÃO CONFIRMADA (%d/%d INTEGRANTES)" % [pm.tamanho(), PartyManager.MAX_PARTY], 11, ThemeFactory.COR_DESTAQUE))
	for rec in pm.records:
		var dados := GameDB.classe(rec.classe_id)
		var l := ThemeFactory.rotulo("• %s — %s (%s)" % [rec.nome, rec.classe_base, String(dados.get("papel", ""))], 12, ThemeFactory.COR_TEXTO)
		_modal_conteudo.add_child(l)

	var aviso := ThemeFactory.rotulo(
		"\nAo cruzar o portão, o tempo passa em turnos de 30 minutos e a sobrevivência (Fome, Cansaço, Tocha e Sanidade) será ativada. Itens no Baú da Cidade ficam seguros.",
		11,
		ThemeFactory.COR_TEXTO_FRACO
	)
	aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_conteudo.add_child(aviso)

	var btn_ir := Button.new()
	btn_ir.text = "CRUZAR O PORTÃO — INICIAR EXPEDIÇÃO (ANDAR 1)"
	btn_ir.custom_minimum_size = Vector2(0, 44)
	btn_ir.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.14, 0.11, 0.06), ThemeFactory.COR_DESTAQUE))
	btn_ir.pressed.connect(_iniciar_expedicao)
	_modal_conteudo.add_child(btn_ir)


func _iniciar_expedicao() -> void:
	RunState.iniciar_expedicao_da_cidade()
	get_tree().change_scene_to_file(CENA_EXPEDICAO)


# ---------------------------------------------------------------- helpers HUD

func _atualizar_hud() -> void:
	if _lbl_ouro != null:
		_lbl_ouro.text = "Ouro: %d  ·  Baú: %d" % [RunState.ouro, RunState.bau_cidade.size()]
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
			var b := Button.new()
			b.custom_minimum_size = Vector2(124, 30)
			b.text = ""
			var ativo: bool = m == RunState.player
			b.add_theme_stylebox_override("normal", ThemeFactory.estilo_aba(ativo))
			b.tooltip_text = "%s (%s) · Total Power %d — clique para abrir Equipamento" % [m.nome, m.classe_base, m.total_power()]
			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 5)
			hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			b.add_child(hb)
			var ic := TextureRect.new()
			ic.texture = CharacterArt.textura_classe(m.classe_id)
			ic.custom_minimum_size = Vector2(24, 24)
			ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(ic)
			var lm := ThemeFactory.rotulo("%s · %s" % [m.nome.left(7), m.classe_base.left(4)], 9, ThemeFactory.COR_DESTAQUE if ativo else ThemeFactory.COR_TEXTO)
			lm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			lm.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hb.add_child(lm)
			var idx_sel := i
			b.pressed.connect(func() -> void:
				RunState.selecionar_integrante(idx_sel)
				_atualizar_hud()
				if not _esta_bloqueado():
					inventario_tela.abrir(RunState, "equipamento")
			)
			_hud_party_retratos.add_child(b)


func _atualizar_prompt() -> void:
	if _prompt == null or _prompt_box == null:
		return
	if _ponto_atual == "" or _esta_bloqueado():
		_prompt_box.visible = false
		return
	if _ponto_atual == "santuario":
		_prompt.text = "[E] Entrar no Santuário  —  Caminho dos Anciões"
	else:
		_prompt.text = "[E] Interagir  —  %s" % _nome_ponto(_ponto_atual)
	_prompt_box.visible = true


func _mostrar_mensagem(txt: String) -> void:
	if _lbl_msg != null:
		_lbl_msg.text = txt


static func _nome_ponto(id: String) -> String:
	match id:
		"taverna":
			return "Taverna (Recrutamento)"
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

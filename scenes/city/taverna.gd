extends Node2D
## Mapa interno da Taverna (pixel art top-down):
## - Balcão com NPC Taverneiro [E]: Sistema de Boatos & Rumores com preço aleatório e efeito real.
## - Mesas Oeste [E]: Recrutamento de NPCs exibindo Nível, Classe, Poder Total e Cansaço.
## - Lareira & Quartos Leste [E]: Descanso coletivo da party.
## - Porta Sul [E]: Transição suave de volta para a Cidade / Praça.

const CENA_CIDADE := "res://scenes/city/city_hub.tscn"
const CENA_FOGO := preload("res://scenes/city/animated_fire.tscn")
const CENA_TUTORIAL := preload("res://scenes/ui/tutorial_overlay.tscn")
const LIMITES_TAVERNA := Rect2(74.0, 120.0, 1132.0, 566.0)
const POS_INICIAL_JOGADOR := Vector2(640.0, 608.0)
const POS_TAVERNEIRO := Vector2(640.0, 174.0)

@onready var world: Node2D = $World
@onready var mapa_taverna: Sprite2D = $World/ChaoLayer/MapaTaverna
@onready var ysort_area: Node2D = $World/YSortArea
@onready var player_actor: PlayerActor = $World/YSortArea/Player
@onready var area_jogador: Area2D = $World/YSortArea/Player/AreaJogador
@onready var marker_taverneiro: Marker2D = $World/PontosInteracao/Marker_Taverneiro
@onready var area_taverneiro: Area2D = $World/PontosInteracao/Marker_Taverneiro/Area_Taverneiro
@onready var marker_recrutamento: Marker2D = $World/PontosInteracao/Marker_Recrutamento
@onready var area_recrutamento: Area2D = $World/PontosInteracao/Marker_Recrutamento/Area_Recrutamento
@onready var marker_descanso: Marker2D = $World/PontosInteracao/Marker_Descanso
@onready var area_descanso: Area2D = $World/PontosInteracao/Marker_Descanso/Area_Descanso
@onready var marker_saida: Marker2D = $World/PontosInteracao/Marker_Saida
@onready var area_saida: Area2D = $World/PontosInteracao/Marker_Saida/Area_Saida
@onready var ui_layer: CanvasLayer = $UILayer
@onready var ficha: CharacterSheet = $UILayer/Ficha
@onready var inventario_tela: InventoryScreen = $UILayer/Inventario

var _tema: Theme
var _rng := RandomNumberGenerator.new()
var _ponto_atual := ""
var _painel_aberto := ""
var _tempo := 0.0
var _saindo := false

var _taverneiro_corpo: Sprite2D = null
var _taverneiro_beacon: Node2D = null
var _luzes_flicker: Array[Dictionary] = []
var _seguidores: Array[Node2D] = []
var _rastro_jogador: Array[Vector2] = []

# UI
var _hud_topo: PanelContainer
var _lbl_ouro: Label
var _lbl_grupo: Label
var _lbl_boatos: Label
var _lbl_msg: Label
var _prompt_box: PanelContainer
var _prompt: Label
var _modal_fundo: ColorRect
var _modal_titulo: Label
var _modal_subtitulo: Label
var _modal_conteudo: VBoxContainer
var _tutorial: TutorialOverlay = null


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
	RunState.garantir_boatos_taverna(_rng, false)

	mapa_taverna.texture = CityArt.gerar_mapa_taverna()
	mapa_taverna.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	var prot: PlayerCharacter = RunState.protagonista()
	player_actor.definir_classe(prot.classe_id if prot != null else RunState.classe_id)
	player_actor.definir_modo_cidade(true, LIMITES_TAVERNA)
	player_actor.definir_obstaculos_cidade([])
	player_actor.teletransportar_cidade(POS_INICIAL_JOGADOR)
	var cam := player_actor.get_node_or_null("Camera2D") as Camera2D
	if cam != null:
		cam.make_current()
		cam.reset_smoothing()

	_montar_ambiente_e_npcs()
	_construir_ui()
	_conectar_areas()
	_sincronizar_seguidores(true)
	_atualizar_hud()
	_atualizar_beacon_tutorial()
	_tutorial = CENA_TUTORIAL.instantiate() as TutorialOverlay
	add_child(_tutorial)
	_sincronizar_tutorial_undertale()

	if (not RunState.tutorial_concluido) and RunState.tutorial_xama_concluido and (not RunState.tutorial_boato_comprado):
		_mostrar_mensagem("Tutorial: fale com o Taverneiro [E] no balcão acima para comprar seu primeiro Boato!")
	else:
		_mostrar_mensagem("Bem-vindo à Taverna! Fale com o Taverneiro [E] (Boatos), Mesas [E] (Recrutamento) ou Lareira [E] (Descanso).")


func _montar_ambiente_e_npcs() -> void:
	# 1. NPC Taverneiro atrás do balcão
	var tav_node := Node2D.new()
	tav_node.name = "NPCTaverneiro"
	tav_node.position = POS_TAVERNEIRO
	tav_node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ysort_area.add_child(tav_node)

	var sombra_t := Sprite2D.new()
	sombra_t.texture = PixelArt.gerar_sombra()
	sombra_t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sombra_t.position = Vector2(0.0, 6.0)
	sombra_t.scale = Vector2(1.2, 0.95)
	sombra_t.modulate = Color(1, 1, 1, 0.72)
	tav_node.add_child(sombra_t)

	_taverneiro_corpo = Sprite2D.new()
	_taverneiro_corpo.name = "Corpo"
	_taverneiro_corpo.texture = CityArt.gerar_taverneiro()
	_taverneiro_corpo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_taverneiro_corpo.scale = Vector2(1.35, 1.35)
	_taverneiro_corpo.position = Vector2(0.0, -24.0)
	tav_node.add_child(_taverneiro_corpo)

	# Placa do Taverneiro (logo abaixo do balcão para não ficar sob o HUD superior)
	_adicionar_placa(Vector2(640.0, 240.0), "TAVERNEIRO", "[E] Boatos & Rumores", Color(1.0, 0.84, 0.42))

	# Beacon de tutorial para o Taverneiro (visível abaixo do HUD)
	_taverneiro_beacon = Node2D.new()
	_taverneiro_beacon.name = "BeaconTutorialTaverneiro"
	_taverneiro_beacon.position = Vector2(640.0, 274.0)
	_taverneiro_beacon.z_index = 16
	world.add_child(_taverneiro_beacon)
	var b_lbl := Label.new()
	b_lbl.text = "▲ TUTORIAL: FALE COM O TAVERNEIRO [E] ▲"
	b_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b_lbl.custom_minimum_size = Vector2(280, 0)
	b_lbl.position = Vector2(-140, -10)
	b_lbl.light_mask = 0
	b_lbl.add_theme_font_size_override("font_size", 10)
	b_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.36))
	b_lbl.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.02, 0.98))
	b_lbl.add_theme_constant_override("outline_size", 4)
	_taverneiro_beacon.add_child(b_lbl)

	# 2. NPCs contratáveis ao redor das mesas de recrutamento (Oeste) exibindo Classe, Nv., Poder Total e Cansaço
	var posicoes_recrutas := [
		["guerreiro", Vector2(228.0, 296.0)],
		["ladino", Vector2(348.0, 296.0)],
		["patrulheiro", Vector2(228.0, 468.0)],
		["sacerdote", Vector2(348.0, 468.0)],
	]
	for item_r in posicoes_recrutas:
		var cid := String(item_r[0])
		var pos_r: Vector2 = item_r[1]
		var preview_p := PlayerCharacter.criar(cid)
		var dados_c := GameDB.classe(cid)
		var npc_r := Node2D.new()
		npc_r.name = "Recruta_" + cid
		npc_r.position = pos_r
		npc_r.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ysort_area.add_child(npc_r)

		var sr := Sprite2D.new()
		sr.texture = PixelArt.gerar_sombra()
		sr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sr.position = Vector2(0.0, 5.0)
		sr.modulate = Color(1, 1, 1, 0.65)
		npc_r.add_child(sr)

		var cr := Sprite2D.new()
		cr.texture = CharacterArt.textura_classe(cid)
		cr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cr.scale = Vector2(0.92, 0.92)
		cr.position = Vector2(0.0, -22.0)
		npc_r.add_child(cr)

		var tag_r := Label.new()
		tag_r.text = "%s · Nv.1 · PT %d" % [String(dados_c["nome"]), preview_p.total_power()]
		tag_r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tag_r.custom_minimum_size = Vector2(124, 0)
		tag_r.position = Vector2(-62, -58)
		tag_r.light_mask = 0
		tag_r.add_theme_font_size_override("font_size", 9)
		tag_r.add_theme_color_override("font_color", Color(0.92, 0.88, 0.74))
		tag_r.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.96))
		tag_r.add_theme_constant_override("outline_size", 3)
		npc_r.add_child(tag_r)

	_adicionar_placa(Vector2(476.0, 422.0), "MESAS DE RECRUTAMENTO", "[E] Contratar Aliados (Nv · Poder · Cansaço)", Color(0.76, 0.88, 1.0))

	# 3. Lareira animada & Quartos de Descanso (Leste)
	var fogo := CENA_FOGO.instantiate() as AnimatedFire
	fogo.position = Vector2(1166.0, 336.0)
	fogo.configurar("fogueira", 1.55, 5.2, 0.4)
	ysort_area.add_child(fogo)

	_adicionar_placa(Vector2(1042.0, 314.0), "LAREIRA & QUARTOS", "[E] Descanso Coletivo da Party", Color(1.0, 0.68, 0.36))

	# 4. Porta de Saída (Sul)
	_adicionar_placa(Vector2(640.0, 646.0), "SAÍDA", "[E] Voltar à Cidade / Praça", Color(0.72, 0.94, 0.68))

	# 5. Iluminação aconchegante quente (velas, balcão, lareira, porta)
	_adicionar_luz(Vector2(640.0, 200.0), Color(1.0, 0.76, 0.42), 1.05, 5.8, 0.2)
	_adicionar_luz(Vector2(290.0, 356.0), Color(1.0, 0.72, 0.36), 0.78, 4.2, 1.4)
	_adicionar_luz(Vector2(290.0, 530.0), Color(1.0, 0.72, 0.36), 0.78, 4.2, 2.6)
	_adicionar_luz(Vector2(1110.0, 340.0), Color(1.0, 0.56, 0.22), 1.15, 6.2, 0.8)
	_adicionar_luz(Vector2(640.0, 680.0), Color(0.84, 0.90, 1.0), 0.52, 3.6, 3.1)


func _adicionar_luz(pos: Vector2, cor: Color, energia: float, escala: float, fase: float) -> void:
	var luz := PointLight2D.new()
	luz.position = pos
	luz.texture = PixelArt.gerar_textura_luz(96)
	luz.color = cor
	luz.energy = energia
	luz.texture_scale = escala
	luz.shadow_enabled = false
	world.add_child(luz)
	_luzes_flicker.append({"luz": luz, "base": energia, "escala": escala, "fase": fase})


func _adicionar_placa(pos: Vector2, titulo: String, subtitulo: String, cor_detalhe: Color) -> void:
	var ancora := Node2D.new()
	ancora.position = pos
	ancora.z_index = 12
	world.add_child(ancora)

	var placa := PanelContainer.new()
	placa.light_mask = 0
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.032, 0.026, 0.024, 0.88), cor_detalhe * Color(1, 1, 1, 0.70)))
	placa.custom_minimum_size = Vector2(180, 30)
	placa.position = Vector2(-90, -15)
	ancora.add_child(placa)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 0)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	placa.add_child(vb)

	var lt := Label.new()
	lt.text = titulo
	lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lt.light_mask = 0
	lt.add_theme_font_size_override("font_size", 10)
	lt.add_theme_color_override("font_color", cor_detalhe)
	lt.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	lt.add_theme_constant_override("outline_size", 3)
	vb.add_child(lt)

	var ls := Label.new()
	ls.text = subtitulo
	ls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ls.light_mask = 0
	ls.add_theme_font_size_override("font_size", 8)
	ls.add_theme_color_override("font_color", Color(0.86, 0.83, 0.78))
	ls.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	ls.add_theme_constant_override("outline_size", 2)
	vb.add_child(ls)


func _construir_ui() -> void:
	# Barra superior compacta
	_hud_topo = PanelContainer.new()
	_hud_topo.theme = _tema
	_hud_topo.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.90))
	_hud_topo.anchor_left = 0.0
	_hud_topo.anchor_right = 1.0
	_hud_topo.offset_left = 12
	_hud_topo.offset_top = 10
	_hud_topo.offset_right = -12
	_hud_topo.offset_bottom = 56
	ui_layer.add_child(_hud_topo)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 16)
	_hud_topo.add_child(hb)

	var tit := ThemeFactory.titulo("TAVERNA DO REFÚGIO", 13, ThemeFactory.COR_DESTAQUE, 3)
	hb.add_child(tit)

	_lbl_ouro = ThemeFactory.rotulo("Ouro: 120", 12, Color(0.98, 0.84, 0.34))
	hb.add_child(_lbl_ouro)

	_lbl_grupo = ThemeFactory.rotulo("Grupo: 1/4", 12, ThemeFactory.COR_TEXTO)
	hb.add_child(_lbl_grupo)

	_lbl_boatos = ThemeFactory.rotulo("Boatos: 0", 12, Color(0.68, 0.88, 0.98))
	hb.add_child(_lbl_boatos)

	var esp := Control.new()
	esp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(esp)

	var btn_mapa := Button.new()
	btn_mapa.name = "BtnMapaGuiaTaverna"
	btn_mapa.text = "Mapa & Boatos [I]"
	btn_mapa.custom_minimum_size = Vector2(138, 28)
	btn_mapa.add_theme_font_size_override("font_size", 11)
	btn_mapa.pressed.connect(func() -> void:
		if not _modal_fundo.visible:
			inventario_tela.abrir(RunState, "mapa")
	)
	hb.add_child(btn_mapa)

	var btn_sair := Button.new()
	btn_sair.name = "BtnSairTaverna"
	btn_sair.text = "← Voltar à Cidade"
	btn_sair.custom_minimum_size = Vector2(136, 28)
	btn_sair.add_theme_font_size_override("font_size", 11)
	btn_sair.pressed.connect(_sair_para_cidade)
	hb.add_child(btn_sair)

	# Mensagem / Toast
	_lbl_msg = Label.new()
	_lbl_msg.theme = _tema
	_lbl_msg.anchor_left = 0.0
	_lbl_msg.anchor_right = 1.0
	_lbl_msg.offset_left = 20
	_lbl_msg.offset_top = 60
	_lbl_msg.offset_right = -20
	_lbl_msg.offset_bottom = 84
	_lbl_msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_msg.add_theme_font_size_override("font_size", 12)
	_lbl_msg.add_theme_color_override("font_color", Color(0.98, 0.92, 0.74))
	_lbl_msg.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	_lbl_msg.add_theme_constant_override("outline_size", 3)
	_lbl_msg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui_layer.add_child(_lbl_msg)

	# Prompt contextual inferior
	_prompt_box = PanelContainer.new()
	_prompt_box.theme = _tema
	_prompt_box.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.92))
	_prompt_box.anchor_left = 0.5
	_prompt_box.anchor_right = 0.5
	_prompt_box.anchor_top = 1.0
	_prompt_box.anchor_bottom = 1.0
	_prompt_box.offset_left = -220
	_prompt_box.offset_right = 220
	_prompt_box.offset_top = -54
	_prompt_box.offset_bottom = -16
	_prompt_box.visible = false
	ui_layer.add_child(_prompt_box)

	_prompt = ThemeFactory.rotulo("[E] Interagir", 13, ThemeFactory.COR_DESTAQUE)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_prompt_box.add_child(_prompt)

	# Modal central (Boatos / Recrutamento / Descanso)
	_modal_fundo = ColorRect.new()
	_modal_fundo.name = "ModalTaverna"
	_modal_fundo.theme = _tema
	_modal_fundo.color = Color(0.01, 0.01, 0.02, 0.72)
	_modal_fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_fundo.visible = false
	ui_layer.add_child(_modal_fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_fundo.add_child(centro)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(760, 500)
	painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.97))
	centro.add_child(painel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	painel.add_child(vb)

	var cab := HBoxContainer.new()
	vb.add_child(cab)
	var tit_col := VBoxContainer.new()
	tit_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(tit_col)
	_modal_titulo = ThemeFactory.titulo("TAVERNA", 16, ThemeFactory.COR_DESTAQUE, 3)
	tit_col.add_child(_modal_titulo)
	_modal_subtitulo = ThemeFactory.rotulo("", 11, ThemeFactory.COR_TEXTO_FRACO)
	tit_col.add_child(_modal_subtitulo)

	var btn_fechar := Button.new()
	btn_fechar.text = "Fechar (Esc)"
	btn_fechar.custom_minimum_size = Vector2(110, 30)
	btn_fechar.pressed.connect(_fechar_modal)
	cab.add_child(btn_fechar)

	vb.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	vb.add_child(scroll)

	_modal_conteudo = VBoxContainer.new()
	_modal_conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_conteudo.add_theme_constant_override("separation", 8)
	scroll.add_child(_modal_conteudo)


func _conectar_areas() -> void:
	area_taverneiro.area_entered.connect(func(a: Area2D) -> void:
		if a == area_jogador:
			_ponto_atual = "taverneiro"
			_atualizar_prompt()
	)
	area_taverneiro.area_exited.connect(func(a: Area2D) -> void:
		if a == area_jogador and _ponto_atual == "taverneiro":
			_ponto_atual = _detectar_ponto_proximo()
			_atualizar_prompt()
	)
	area_recrutamento.area_entered.connect(func(a: Area2D) -> void:
		if a == area_jogador:
			_ponto_atual = "recrutamento"
			_atualizar_prompt()
	)
	area_recrutamento.area_exited.connect(func(a: Area2D) -> void:
		if a == area_jogador and _ponto_atual == "recrutamento":
			_ponto_atual = _detectar_ponto_proximo()
			_atualizar_prompt()
	)
	area_descanso.area_entered.connect(func(a: Area2D) -> void:
		if a == area_jogador:
			_ponto_atual = "descanso"
			_atualizar_prompt()
	)
	area_descanso.area_exited.connect(func(a: Area2D) -> void:
		if a == area_jogador and _ponto_atual == "descanso":
			_ponto_atual = _detectar_ponto_proximo()
			_atualizar_prompt()
	)
	area_saida.area_entered.connect(func(a: Area2D) -> void:
		if a == area_jogador:
			_ponto_atual = "saida"
			_atualizar_prompt()
	)
	area_saida.area_exited.connect(func(a: Area2D) -> void:
		if a == area_jogador and _ponto_atual == "saida":
			_ponto_atual = _detectar_ponto_proximo()
			_atualizar_prompt()
	)


func _detectar_ponto_proximo() -> String:
	var pos := player_actor.position
	if pos.distance_to(marker_taverneiro.position) <= 92.0:
		return "taverneiro"
	if pos.distance_to(marker_recrutamento.position) <= 104.0:
		return "recrutamento"
	if pos.distance_to(marker_descanso.position) <= 94.0:
		return "descanso"
	if pos.distance_to(marker_saida.position) <= 74.0:
		return "saida"
	return ""


func _process(delta: float) -> void:
	_tempo += delta
	if _taverneiro_corpo != null:
		var resp := sin(_tempo * 2.1)
		_taverneiro_corpo.position.y = -24.0 + resp * 1.1
	if _taverneiro_beacon != null and _taverneiro_beacon.visible:
		_taverneiro_beacon.position.y = 274.0 + sin(_tempo * 4.5) * 4.0
	for item_l in _luzes_flicker:
		var luz: PointLight2D = item_l["luz"]
		var base_e: float = float(item_l["base"])
		var fase: float = float(item_l["fase"])
		luz.energy = base_e + sin(_tempo * 5.2 + fase) * 0.06 + sin(_tempo * 11.4 + fase * 1.7) * 0.03

	var bloqueado := _esta_bloqueado()
	player_actor.bloqueio_movimento_cidade = bloqueado
	if not bloqueado:
		_atualizar_seguidores(delta)
		var novo_p := _detectar_ponto_proximo()
		if novo_p != _ponto_atual:
			_ponto_atual = novo_p
			_atualizar_prompt()


func _unhandled_input(evento: InputEvent) -> void:
	if evento.is_action_pressed("ui_cancel"):
		if _modal_fundo.visible:
			_fechar_modal()
		elif ficha.visible:
			ficha.fechar()
		elif inventario_tela.visible:
			inventario_tela.visible = false
		else:
			_sair_para_cidade()
		get_viewport().set_input_as_handled()
		return

	var eh_tab := evento is InputEventKey and (evento as InputEventKey).pressed and not (evento as InputEventKey).echo and (evento as InputEventKey).keycode == KEY_TAB
	if evento.is_action_pressed("inventario") or eh_tab:
		if _modal_fundo.visible:
			_fechar_modal()
		if ficha.visible:
			ficha.fechar()
		inventario_tela.alternar(RunState, "equipamento")
		get_viewport().set_input_as_handled()
		return

	if evento.is_action_pressed("ficha"):
		if _modal_fundo.visible:
			_fechar_modal()
		if inventario_tela.visible:
			inventario_tela.visible = false
		ficha.alternar(RunState)
		get_viewport().set_input_as_handled()
		return

	if evento.is_action_pressed("interagir") and not _esta_bloqueado():
		var p := _ponto_atual if _ponto_atual != "" else _detectar_ponto_proximo()
		if p != "":
			abrir_ponto(p)
			get_viewport().set_input_as_handled()


func _esta_bloqueado() -> bool:
	return _modal_fundo.visible or ficha.visible or inventario_tela.visible or _saindo


func abrir_ponto(ponto_id: String) -> void:
	if ponto_id == "saida":
		_sair_para_cidade()
		return
	_painel_aberto = ponto_id
	_modal_fundo.visible = true
	_reconstruir_modal()


func _fechar_modal() -> void:
	_modal_fundo.visible = false
	_painel_aberto = ""
	_atualizar_hud()
	_atualizar_prompt()
	_sincronizar_tutorial_undertale()


func _reconstruir_modal() -> void:
	for filho in _modal_conteudo.get_children():
		_modal_conteudo.remove_child(filho)
		filho.queue_free()
	match _painel_aberto:
		"taverneiro":
			_montar_painel_boatos()
		"recrutamento":
			_montar_painel_recrutamento()
		"descanso":
			_montar_painel_descanso()
	_atualizar_hud()
	_atualizar_beacon_tutorial()
	call_deferred("_sincronizar_tutorial_undertale")


# ---------------------------------------------------------------- 1) TAVERNEIRO — BOATOS & RUMORES

func _montar_painel_boatos() -> void:
	var boatos := RunState.garantir_boatos_taverna(_rng, false)
	_modal_titulo.text = "TAVERNEIRO — BOATOS & RUMORES"
	_modal_subtitulo.text = "Ouro disponível: %d Gold · %d boato(s) sorteados para esta expedição (preço aleatório por nível)" % [
		RunState.ouro, boatos.size()
	]

	var em_tut_boato := (not RunState.tutorial_concluido) and RunState.tutorial_xama_concluido and (not RunState.tutorial_boato_comprado)
	var fala := ThemeFactory.rotulo(
		"\"Kaelen mandou você? Pois bem — escolha o boato acessível abaixo para marcar um ponto útil no Andar 1 e aprender como os rumores funcionam antes de descer!\"" if em_tut_boato else "\"Ouvi sussurros dos últimos sobreviventes que voltaram do portal. Pague o valor certo e marco cada segredo direto no seu Mapa & Guia [I] para a próxima descida.\"",
		11,
		Color(0.95, 0.90, 0.78)
	)
	fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_conteudo.add_child(fala)

	for b in boatos:
		var bid := String(b.get("id", ""))
		var tier := String(b.get("tier", "simples"))
		var cor_t: Color = RumorDB.COR_TIER.get(tier, Color(0.7, 0.85, 0.7))
		var rot_t: String = String(RumorDB.ROTULO_TIER.get(tier, "Simples"))
		var preco := int(b.get("preco", 10))
		var comprado := bool(b.get("comprado", false)) or RunState.possui_boato(bid)
		var eh_tut := bool(b.get("eh_tutorial", false)) and em_tut_boato

		var card := PanelContainer.new()
		card.name = "CardBoato_" + bid
		card.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(
			Color(0.06, 0.095, 0.065, 0.95) if comprado else (Color(0.11, 0.095, 0.052, 0.96) if eh_tut else Color(0.048, 0.046, 0.058, 0.94)),
			Color(0.45, 0.86, 0.48) if comprado else (ThemeFactory.COR_DESTAQUE if eh_tut else cor_t * Color(1, 1, 1, 0.72))
		))
		_modal_conteudo.add_child(card)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var topo := HBoxContainer.new()
		topo.add_theme_constant_override("separation", 8)
		vb.add_child(topo)

		var selo := ThemeFactory.rotulo("[%s%s]" % [rot_t.to_upper(), " · TUTORIAL" if eh_tut else ""], 10, cor_t)
		topo.add_child(selo)

		var tit_b := ThemeFactory.titulo(String(b.get("titulo", "")), 12, ThemeFactory.COR_TEXTO, 1)
		tit_b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		topo.add_child(tit_b)

		var btn := Button.new()
		btn.name = "BtnComprarBoato_" + bid
		btn.custom_minimum_size = Vector2(158, 28)
		btn.add_theme_font_size_override("font_size", 11)
		if comprado:
			btn.text = "✓ ADQUIRIDO"
			btn.disabled = true
		else:
			var pode := RunState.ouro >= preco
			btn.text = "Pagar %d Gold" % preco
			btn.disabled = not pode
			btn.tooltip_text = "Pagar %d Gold para registrar este rumor no Mapa & Guia [I]" % preco if pode else "Ouro insuficiente (%d Gold necessários)" % preco
			btn.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(
				Color(0.18, 0.13, 0.05, 0.96) if pode else Color(0.08, 0.08, 0.10, 0.85),
				ThemeFactory.COR_DESTAQUE if pode else Color(0.32, 0.30, 0.30)
			))
			var bid_alvo := bid
			btn.pressed.connect(func() -> void:
				var res := RunState.comprar_boato_taverna(bid_alvo)
				_mostrar_mensagem(String(res.get("texto", "")))
				if bool(res.get("completou_tutorial_boato", false)):
					if _tutorial != null:
						_tutorial.notificar_acao("taverna_boato")
					_mostrar_mensagem("Primeiro boato comprado e salvo em Mapa & Guia [I]! Saia da Taverna para o próximo passo.")
				_reconstruir_modal()
			)
		topo.add_child(btn)

		var texto_b := String(b.get("detalhe", "")) if comprado else String(b.get("teaser", ""))
		var lbl_d := ThemeFactory.rotulo(texto_b, 10, Color(0.84, 0.94, 0.84) if comprado else ThemeFactory.COR_TEXTO_FRACO)
		lbl_d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(lbl_d)

	if not RunState.boatos_comprados.is_empty():
		var rod := HBoxContainer.new()
		rod.add_theme_constant_override("separation", 10)
		_modal_conteudo.add_child(rod)
		var btn_ver := Button.new()
		btn_ver.text = "Abrir Mapa & Guia [I] (%d boato(s) ativos)" % RunState.boatos_comprados.size()
		btn_ver.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn_ver.custom_minimum_size = Vector2(0, 34)
		btn_ver.pressed.connect(func() -> void:
			_fechar_modal()
			inventario_tela.abrir(RunState, "mapa")
		)
		rod.add_child(btn_ver)


# ---------------------------------------------------------------- 2) MESAS — RECRUTAMENTO (NÍVEL, CLASSE, PODER TOTAL E CANSAÇO)

func _montar_painel_recrutamento() -> void:
	var pm: PartyManager = RunState.party_manager
	_modal_titulo.text = "TAVERNA — RECRUTAMENTO DE COMPANHEIROS"
	_modal_subtitulo.text = "Grupo atual: %d/%d · Recrutamento sem multa · Divisão do saque proporcional ao Poder Total" % [
		pm.tamanho(), PartyManager.MAX_PARTY
	]

	_modal_conteudo.add_child(ThemeFactory.titulo("SEU GRUPO ATUAL", 11, ThemeFactory.COR_DESTAQUE, 2))
	for rec in pm.records:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		_modal_conteudo.add_child(h)
		var ic := TextureRect.new()
		ic.texture = CharacterArt.textura_classe(rec.classe_id)
		ic.custom_minimum_size = Vector2(32, 32)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		h.add_child(ic)

		var membro: PlayerCharacter = pm.integrante_por_id(rec.id)
		var sm: SurvivalState = RunState.survival_de(membro) if membro != null else null
		var can := sm.cansaco if sm != null else 0.0
		var pt: int = membro.total_power() if membro != null else 0
		var tag := "[Líder]" if rec.eh_protagonista else "[Aliado]"
		var cor_c := Color(0.95, 0.42, 0.36) if can >= 75.0 else (Color(0.96, 0.80, 0.32) if can >= 45.0 else ThemeFactory.COR_TEXTO)
		var lbl := ThemeFactory.rotulo("%s %s · %s · Nv. %d · Poder Total: %d · Cansaço: %d%%" % [
			tag, rec.nome, rec.classe_base, rec.nivel, pt, roundi(can)
		], 11, cor_c)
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
	_modal_conteudo.add_child(ThemeFactory.titulo("AVENTUREIROS DISPONÍVEIS NAS MESAS", 11, ThemeFactory.COR_DESTAQUE, 2))

	var cheio := pm.vagas_disponiveis() <= 0
	for classe in GameDB.CLASSES:
		var cid := String(classe["id"])
		var prev := PlayerCharacter.criar(cid)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.045, 0.044, 0.056, 0.92), Color(0.28, 0.24, 0.20)))
		_modal_conteudo.add_child(card)
		var h2 := HBoxContainer.new()
		h2.add_theme_constant_override("separation", 10)
		card.add_child(h2)

		var ic2 := TextureRect.new()
		ic2.texture = CharacterArt.textura_classe(cid)
		ic2.custom_minimum_size = Vector2(36, 36)
		ic2.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic2.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic2.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		h2.add_child(ic2)

		var vb_i := VBoxContainer.new()
		vb_i.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb_i.add_theme_constant_override("separation", 2)
		h2.add_child(vb_i)
		vb_i.add_child(ThemeFactory.rotulo("%s (%s) · Nv. %d · Poder Total: %d · Cansaço: 0%% (Descansado)" % [
			String(classe["nome"]), String(classe.get("papel", "")), prev.nivel, prev.total_power()
		], 11, ThemeFactory.COR_TEXTO))
		var d_lbl := ThemeFactory.rotulo(String(classe.get("descricao", "")), 10, ThemeFactory.COR_TEXTO_FRACO)
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb_i.add_child(d_lbl)

		var b_cont := Button.new()
		b_cont.name = "BtnContratar_" + cid
		b_cont.text = "Contratar"
		b_cont.disabled = cheio
		b_cont.custom_minimum_size = Vector2(104, 30)
		b_cont.pressed.connect(func() -> void:
			var novo := RunState.contratar_aliado(cid, "", _rng)
			if novo != null:
				_sincronizar_seguidores(false)
				var novo_p: PlayerCharacter = RunState.party_manager.integrante_por_id(novo.id)
				var pt_novo: int = novo_p.total_power() if novo_p != null else 0
				_mostrar_mensagem("%s (%s · Poder %d) juntou-se ao grupo!" % [novo.nome, novo.classe_base, pt_novo])
				_reconstruir_modal()
		)
		h2.add_child(b_cont)


# ---------------------------------------------------------------- 3) LAREIRA & QUARTOS — DESCANSO COLETIVO

func _montar_painel_descanso() -> void:
	_modal_titulo.text = "LAREIRA & QUARTOS — DESCANSO COLETIVO"
	_modal_subtitulo.text = "Recupere Vida, Estamina, Sanidade e zere o Cansaço de todos os membros da party."

	var desc := ThemeFactory.rotulo(
		"\"O calor da lareira e camas secas restauram o vigor de todo o grupo antes da descida ao Labirinto.\"",
		11,
		Color(0.95, 0.88, 0.76)
	)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_modal_conteudo.add_child(desc)

	for m in RunState.party_vivos():
		var sm := RunState.survival_de(m)
		var can := sm.cansaco if sm != null else 0.0
		var cor_m := Color(0.95, 0.42, 0.36) if can >= 75.0 else (Color(0.96, 0.80, 0.32) if can >= 45.0 else Color(0.62, 0.88, 0.58))
		var linha := ThemeFactory.rotulo("• %s (%s · Nv.%d) — Vida %d/%d · Cansaço: %d%%" % [
			m.nome, m.classe_base, m.nivel, roundi(m.hp_atual), roundi(m.hp_maximo()), roundi(can)
		], 11, cor_m)
		_modal_conteudo.add_child(linha)

	var btn_desc := Button.new()
	btn_desc.name = "BtnDescansarTaverna"
	btn_desc.text = "Descansar Toda a Party nos Quartos (Grátis)"
	btn_desc.custom_minimum_size = Vector2(0, 42)
	btn_desc.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.16, 0.11, 0.05, 0.96), Color(1.0, 0.72, 0.36)))
	btn_desc.pressed.connect(func() -> void:
		var msg := RunState.descansar_grupo_cidade()
		RunState.salvar_run()
		_mostrar_mensagem(msg)
		_reconstruir_modal()
	)
	_modal_conteudo.add_child(btn_desc)


# ---------------------------------------------------------------- Auxiliares, Seguidores & Transição

func _atualizar_hud() -> void:
	if _lbl_ouro != null:
		_lbl_ouro.text = "Ouro: %d Gold" % RunState.ouro
	if _lbl_grupo != null and RunState.party_manager != null:
		_lbl_grupo.text = "Grupo: %d/%d" % [RunState.party_manager.tamanho(), PartyManager.MAX_PARTY]
	if _lbl_boatos != null:
		_lbl_boatos.text = "Boatos Ativos: %d" % RunState.boatos_comprados.size()


func _atualizar_beacon_tutorial() -> void:
	if _taverneiro_beacon == null:
		return
	_taverneiro_beacon.visible = (not RunState.tutorial_concluido) and RunState.tutorial_xama_concluido and (not RunState.tutorial_boato_comprado)


func _atualizar_prompt() -> void:
	if _prompt_box == null:
		return
	if _ponto_atual == "" or _modal_fundo.visible:
		_prompt_box.visible = false
		return
	_prompt_box.visible = true
	match _ponto_atual:
		"taverneiro":
			_prompt.text = "[E] Falar com o Taverneiro (Boatos & Rumores)"
		"recrutamento":
			_prompt.text = "[E] Mesas de Recrutamento (Contratar Aliados)"
		"descanso":
			_prompt.text = "[E] Lareira & Quartos (Descanso Coletivo)"
		"saida":
			_prompt.text = "[E] Sair da Taverna (Voltar à Cidade)"
	_sincronizar_tutorial_undertale()


func _sincronizar_tutorial_undertale() -> void:
	if _tutorial == null:
		return
	var em_tut_boato := RunState.tutorial_ativo and (not RunState.tutorial_concluido) and RunState.tutorial_xama_concluido and (not RunState.tutorial_boato_comprado)
	if not em_tut_boato:
		if not _tutorial.exige_acao_pratica:
			return
		_tutorial.limpar_passo_pratico()
		return
	if _modal_fundo.visible and _painel_aberto == "taverneiro":
		var alvo_b: Control = null
		for b in RunState.boatos_taverna:
			var bid := String(b.get("id", ""))
			if not bool(b.get("comprado", false)):
				var cand := _modal_conteudo.find_child("BtnComprarBoato_" + bid, true, false) as Control
				if cand != null:
					alvo_b = cand
					break
		_tutorial.mostrar_passo_pratico("tav_comprar_boato", "Tutorial · Boatos da Taverna", "Clique em 'Pagar' no boato destacado (preço aleatório por nível) para registrá-lo no Mapa & Guia [I]!", "CLIQUE", "taverna_boato", alvo_b, "Compre 1 Boato com o Taverneiro", true)
	else:
		var alvo_p: Control = _prompt_box if (_ponto_atual == "taverneiro" and _prompt_box.visible) else null
		_tutorial.mostrar_passo_pratico("tav_falar", "Tutorial · Taverneiro [E]", "Aproxime-se do balcão do Taverneiro acima e pressione [E] para ver e comprar seu primeiro Boato!", "E", "taverna_boato", alvo_p, "Pressione [E] no Taverneiro e compre 1 Boato", false)


func _mostrar_mensagem(texto: String) -> void:
	if _lbl_msg != null:
		_lbl_msg.text = texto


func _sair_para_cidade() -> void:
	if _saindo:
		return
	_saindo = true
	RunState.retornando_da_taverna = true
	RunState.salvar_run()
	get_tree().call_deferred("change_scene_to_file", CENA_CIDADE)


func _sincronizar_seguidores(resetar_rastro: bool) -> void:
	for s in _seguidores:
		if is_instance_valid(s):
			s.queue_free()
	_seguidores.clear()
	if resetar_rastro:
		_rastro_jogador.clear()
		_rastro_jogador.append(player_actor.position)
	var membros: Array[PlayerCharacter] = RunState.party_vivos()
	for i in range(1, membros.size()):
		var m: PlayerCharacter = membros[i]
		var no := Node2D.new()
		no.position = player_actor.position + Vector2(-28.0 * float(i), 18.0)
		no.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ysort_area.add_child(no)
		var sh := Sprite2D.new()
		sh.texture = PixelArt.gerar_sombra()
		sh.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sh.position = Vector2(0.0, 5.0)
		sh.modulate = Color(1, 1, 1, 0.65)
		no.add_child(sh)
		var sp := Sprite2D.new()
		sp.texture = CharacterArt.textura_classe(m.classe_id)
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sp.scale = Vector2(0.90, 0.90)
		sp.position = Vector2(0.0, -22.0)
		no.add_child(sp)
		_seguidores.append(no)


func _atualizar_seguidores(delta: float) -> void:
	if _seguidores.is_empty():
		return
	if _rastro_jogador.is_empty() or _rastro_jogador[0].distance_to(player_actor.position) >= 8.0:
		_rastro_jogador.push_front(player_actor.position)
		if _rastro_jogador.size() > 60:
			_rastro_jogador.resize(60)
	for i in _seguidores.size():
		var idx := mini((i + 1) * 5, _rastro_jogador.size() - 1)
		var alvo: Vector2 = _rastro_jogador[idx]
		_seguidores[i].position = _seguidores[i].position.lerp(alvo, minf(1.0, delta * 8.5))

class_name InventoryScreen
extends Control
## Menu Integrado Dark Fantasy estilo Diablo (teclas I / C):
## Unifica Inventário, Silhueta Interativa (Paper Doll), HUD Anatômica, Total Power,
## Seletor de Party (até 4), Essências & Ancião, Títulos & Histórico e Guia.

signal alterado
signal evento(texto: String)
signal pedir_pocao
signal pedir_largar_mochila
signal tratamento_anatomico(parte_id: String, resultado: Dictionary)
signal ruido_emitido(metros: float)
signal equipar_mapa(entrada: Dictionary)
signal descartar_mapa(entrada: Dictionary)

const CENA_ANATOMIA := preload("res://scenes/ui/anatomy_ui.tscn")

const ABAS := [
	["equipamento", "Inventário"],
	["essencias", "Essências"],
	["anatomia", "Ficha Anatômica"],
	["mapa", "Mapa & Guia"],
]

const SUBABAS_MOCHILA := [
	["equipamentos", "Equipamentos"],
	["itens", "Itens & Consumíveis"],
	["todos", "Todos"],
]

var _run
var _rng := RandomNumberGenerator.new()
var _aba_atual := "equipamento"
var _subaba_mochila := "equipamentos"
var _item_selecionado_preview: Dictionary = {}
var _pausou_jogo := false

# Cabeçalho + Seletor de Party + Total Power
var _lbl_identidade: Label
var _lbl_total_power: Label
var _party_box: HBoxContainer
var _botoes_abas: Dictionary = {}

# Conteúdo das 4 abas
var _container_abas: Control
var _painel_aba_equip: Control
var _painel_aba_ess: Control
var _painel_aba_hist: Control
var _painel_aba_guia: Control

# Aba 1: Equipamento & Corpo
var _paper_doll: PaperDollView
var _atrib_box: HBoxContainer
var _lbl_pontos: Label
var _lbl_pocoes: Label
var _btn_pocao: Button
var _botoes_subaba_mochila: Dictionary = {}
var _lbl_dica_mochila: Label
var _lbl_preview_tp: Label
var _grid_mochila: GridContainer
var _peso: Label
var _tocha: Label
var _estado: Label
var _btn_auto_comida: Button
var _btn_largar_mochila: Button

# Aba 2: Essências & Ancião
var _box_essencias: VBoxContainer
var _lbl_ess_contagem: Label
var _lbl_ess_nota: Label
var _box_anciao: VBoxContainer
var _lbl_anciao_status: Label

# Aba 3: Ficha Anatômica detalhada & Histórico
var _anatomia_detalhada: AnatomyUI
var _box_partes_anatomia: VBoxContainer
var _box_historico: VBoxContainer

# Aba 4: Mapa da Caverna & Guia (com boatos da Taverna e preferências alimentares da party)
var _mapa_visor: TextureRect
var _lbl_mapa_status: Label
var _box_guia_boatos: VBoxContainer
var _box_guia_paladar: VBoxContainer

# Tooltip flutuante comparativo
var _tooltip: ItemTooltipPanel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_montar()


func _exit_tree() -> void:
	if _pausou_jogo:
		_pausou_jogo = false
		var arvore := get_tree()
		if arvore != null:
			arvore.paused = false


func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.006, 0.006, 0.011, 0.84)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override("margin_left", 28)
	margem.add_theme_constant_override("margin_right", 28)
	margem.add_theme_constant_override("margin_top", 20)
	margem.add_theme_constant_override("margin_bottom", 20)
	margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margem)

	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.98))
	margem.add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	painel.add_child(col)

	# --- TOPO: Identidade + Total Power + Botão Fechar ---
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 12)
	col.add_child(cab)

	_lbl_identidade = ThemeFactory.titulo("GRIMÓRIO DO AVENTUREIRO", 17, ThemeFactory.COR_DESTAQUE, 3)
	_lbl_identidade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(_lbl_identidade)

	var badge_pwr := PanelContainer.new()
	badge_pwr.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.140, 0.105, 0.052, 0.96), ThemeFactory.COR_DESTAQUE))
	cab.add_child(badge_pwr)
	_lbl_total_power = ThemeFactory.titulo("TOTAL POWER  0", 13, Color(0.98, 0.84, 0.44), 2)
	badge_pwr.add_child(_lbl_total_power)

	var fechar := Button.new()
	fechar.name = "BtnFecharInv"
	fechar.text = "Fechar (I / TAB / Esc)"
	fechar.custom_minimum_size = Vector2(158, 30)
	fechar.add_theme_font_size_override("font_size", 10)
	fechar.pressed.connect(fechar_tela)
	cab.add_child(fechar)

	# --- SELETOR DE PARTY (até 4 retratos) + ABAS ---
	var barra_nav := HBoxContainer.new()
	barra_nav.add_theme_constant_override("separation", 8)
	col.add_child(barra_nav)

	_party_box = HBoxContainer.new()
	_party_box.add_theme_constant_override("separation", 5)
	barra_nav.add_child(_party_box)

	var esp := Control.new()
	esp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	barra_nav.add_child(esp)

	var abas_box := HBoxContainer.new()
	abas_box.add_theme_constant_override("separation", 4)
	barra_nav.add_child(abas_box)
	for par in ABAS:
		var aid := String(par[0])
		var anome := String(par[1])
		var ba := Button.new()
		ba.text = anome
		ba.clip_text = false
		ba.custom_minimum_size = Vector2(96, 36)
		ba.add_theme_font_size_override("font_size", 11)
		ba.pressed.connect(func() -> void: selecionar_aba(aid))
		abas_box.add_child(ba)
		_botoes_abas[aid] = ba

	col.add_child(HSeparator.new())

	# --- CONTEÚDO DAS ABAS ---
	_container_abas = Control.new()
	_container_abas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_container_abas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_container_abas)

	_montar_aba_equipamento()
	_montar_aba_essencias()
	_montar_aba_historico()
	_montar_aba_guia()

	# Tooltip flutuante comparativo (sempre acima de tudo)
	_tooltip = ItemTooltipPanel.new()
	add_child(_tooltip)


func _montar_aba_equipamento() -> void:
	var raiz := VBoxContainer.new()
	raiz.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	raiz.add_theme_constant_override("separation", 8)
	_container_abas.add_child(raiz)
	_painel_aba_equip = raiz

	var corpo := HBoxContainer.new()
	corpo.add_theme_constant_override("separation", 14)
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(corpo)

	# ESQUERDA: Silhueta Paper Doll + Atributos + Poções
	var p_esq := PanelContainer.new()
	p_esq.custom_minimum_size = Vector2(390, 0)
	p_esq.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_esq.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_interno())
	corpo.add_child(p_esq)

	var col_e := VBoxContainer.new()
	col_e.add_theme_constant_override("separation", 6)
	p_esq.add_child(col_e)

	col_e.add_child(ThemeFactory.titulo("EQUIPAMENTO & ANATOMIA", 11, ThemeFactory.COR_TEXTO_FRACO, 2))

	_paper_doll = PaperDollView.new()
	_paper_doll.slot_clicado.connect(_ao_clicar_slot_equip)
	_paper_doll.slot_hover_iniciou.connect(_ao_hover_slot_equip)
	_paper_doll.slot_hover_saiu.connect(_ocultar_tooltip)
	_paper_doll.item_solto_no_slot.connect(_ao_soltar_no_equip)
	col_e.add_child(_paper_doll)

	col_e.add_child(HSeparator.new())

	var cab_atrib := HBoxContainer.new()
	col_e.add_child(cab_atrib)
	var tit_atrib := ThemeFactory.rotulo("ATRIBUTOS", 10, ThemeFactory.COR_TEXTO_FRACO)
	tit_atrib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab_atrib.add_child(tit_atrib)
	_lbl_pontos = ThemeFactory.rotulo("", 10, ThemeFactory.COR_DESTAQUE)
	cab_atrib.add_child(_lbl_pontos)

	_atrib_box = HBoxContainer.new()
	_atrib_box.add_theme_constant_override("separation", 4)
	col_e.add_child(_atrib_box)

	var linha_pocao := HBoxContainer.new()
	linha_pocao.add_theme_constant_override("separation", 8)
	col_e.add_child(linha_pocao)
	_lbl_pocoes = ThemeFactory.rotulo("Poções: x3", 11, Color(0.60, 0.82, 0.58))
	_lbl_pocoes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha_pocao.add_child(_lbl_pocoes)
	_btn_pocao = Button.new()
	_btn_pocao.text = "Beber Poção (Q)"
	_btn_pocao.custom_minimum_size = Vector2(124, 24)
	_btn_pocao.add_theme_font_size_override("font_size", 10)
	_btn_pocao.pressed.connect(func() -> void: pedir_pocao.emit())
	linha_pocao.add_child(_btn_pocao)

	# DIREITA: Mochila em grade estilizada (Diablo-style)
	var p_dir := PanelContainer.new()
	p_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_dir.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_dir.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_interno())
	corpo.add_child(p_dir)

	var col_d := VBoxContainer.new()
	col_d.add_theme_constant_override("separation", 6)
	p_dir.add_child(col_d)

	var cab_m := HBoxContainer.new()
	cab_m.add_theme_constant_override("separation", 6)
	col_d.add_child(cab_m)
	for sub in SUBABAS_MOCHILA:
		var sid := String(sub[0])
		var snome := String(sub[1])
		var b_sub := Button.new()
		b_sub.name = "SubAba_" + sid
		b_sub.text = snome
		b_sub.custom_minimum_size = Vector2(0, 28)
		b_sub.add_theme_font_size_override("font_size", 10)
		b_sub.pressed.connect(selecionar_subaba_mochila.bind(sid))
		cab_m.add_child(b_sub)
		_botoes_subaba_mochila[sid] = b_sub

	_lbl_dica_mochila = ThemeFactory.rotulo("Passe o mouse para ver a variação de Total Power · Clique para equipar/desequipar · Botão direito descarta", 9, ThemeFactory.COR_TEXTO_FRACO)
	_lbl_dica_mochila.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col_d.add_child(_lbl_dica_mochila)

	var faixa_tp := PanelContainer.new()
	faixa_tp.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.038, 0.036, 0.048, 0.94), Color(0.32, 0.28, 0.22)))
	col_d.add_child(faixa_tp)
	_lbl_preview_tp = ThemeFactory.rotulo("Total Power: passe o mouse sobre um equipamento para comparar.", 10, ThemeFactory.COR_TEXTO_FRACO)
	_lbl_preview_tp.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	faixa_tp.add_child(_lbl_preview_tp)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col_d.add_child(scroll)

	_grid_mochila = GridContainer.new()
	_grid_mochila.columns = 6
	_grid_mochila.add_theme_constant_override("h_separation", 7)
	_grid_mochila.add_theme_constant_override("v_separation", 7)
	_grid_mochila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(_grid_mochila)

	# RODAPÉ DA ABA EQUIPAMENTO
	var rodape := HBoxContainer.new()
	rodape.add_theme_constant_override("separation", 14)
	raiz.add_child(rodape)
	_peso = ThemeFactory.rotulo("", 11, ThemeFactory.COR_TEXTO)
	_peso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rodape.add_child(_peso)
	_tocha = ThemeFactory.rotulo("", 11, ThemeFactory.COR_TEXTO_FRACO)
	rodape.add_child(_tocha)
	_btn_auto_comida = Button.new()
	_btn_auto_comida.custom_minimum_size = Vector2(194, 26)
	_btn_auto_comida.add_theme_font_size_override("font_size", 10)
	_btn_auto_comida.pressed.connect(_alternar_auto_comida)
	rodape.add_child(_btn_auto_comida)

	_btn_largar_mochila = Button.new()
	_btn_largar_mochila.text = "Largar Mochila [B]"
	_btn_largar_mochila.custom_minimum_size = Vector2(138, 26)
	_btn_largar_mochila.add_theme_font_size_override("font_size", 10)
	_btn_largar_mochila.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.14, 0.06, 0.05, 0.94), Color(0.68, 0.34, 0.26)))
	_btn_largar_mochila.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.22, 0.09, 0.07, 0.98), Color(0.92, 0.48, 0.36)))
	_btn_largar_mochila.pressed.connect(_ao_clicar_largar_mochila)
	rodape.add_child(_btn_largar_mochila)

	_estado = ThemeFactory.rotulo("", 11, ThemeFactory.COR_ALERTA)
	raiz.add_child(_estado)


func _montar_aba_essencias() -> void:
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 14)
	h.visible = false
	_container_abas.add_child(h)
	_painel_aba_ess = h

	# Coluna Esquerda: 5 Slots Fixos de Essências
	var p_ess := PanelContainer.new()
	p_ess.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_ess.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_ess.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_interno())
	h.add_child(p_ess)

	var col_e := VBoxContainer.new()
	col_e.add_theme_constant_override("separation", 6)
	p_ess.add_child(col_e)

	var cab_e := HBoxContainer.new()
	col_e.add_child(cab_e)
	var te := ThemeFactory.titulo("ESSÊNCIAS ABSORVIDAS (5 SLOTS)", 12, ThemeFactory.COR_DESTAQUE, 2)
	te.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab_e.add_child(te)
	_lbl_ess_contagem = ThemeFactory.rotulo("0/5", 12, ThemeFactory.COR_DESTAQUE)
	cab_e.add_child(_lbl_ess_contagem)
	col_e.add_child(HSeparator.new())

	var sc_e := ScrollContainer.new()
	sc_e.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc_e.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col_e.add_child(sc_e)
	_box_essencias = VBoxContainer.new()
	_box_essencias.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box_essencias.add_theme_constant_override("separation", 6)
	sc_e.add_child(_box_essencias)

	_lbl_ess_nota = ThemeFactory.rotulo("", 10, ThemeFactory.COR_TEXTO_FRACO)
	_lbl_ess_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col_e.add_child(_lbl_ess_nota)

	# Coluna Direita: Caminhos do Ancião (5 trilhas × níveis 1..5 da classe ativa)
	var p_anc := PanelContainer.new()
	p_anc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_anc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_anc.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_interno())
	h.add_child(p_anc)

	var col_a := VBoxContainer.new()
	col_a.add_theme_constant_override("separation", 6)
	p_anc.add_child(col_a)

	var cab_a := HBoxContainer.new()
	col_a.add_child(cab_a)
	var ta := ThemeFactory.titulo("CAMINHOS DO ANCIÃO (5 TRILHAS · NV 1–5)", 12, ThemeFactory.COR_DESTAQUE, 2)
	ta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab_a.add_child(ta)
	_lbl_anciao_status = ThemeFactory.rotulo("", 11, ThemeFactory.COR_TEXTO)
	cab_a.add_child(_lbl_anciao_status)
	col_a.add_child(HSeparator.new())

	var sc_a := ScrollContainer.new()
	sc_a.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc_a.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col_a.add_child(sc_a)
	_box_anciao = VBoxContainer.new()
	_box_anciao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box_anciao.add_theme_constant_override("separation", 6)
	sc_a.add_child(_box_anciao)


func _montar_aba_historico() -> void:
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 14)
	h.visible = false
	_container_abas.add_child(h)
	_painel_aba_hist = h

	# Coluna Esquerda: Ficha Anatômica interativa completa + detalhe das 6 regiões
	var p_anat := PanelContainer.new()
	p_anat.custom_minimum_size = Vector2(360, 0)
	p_anat.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_anat.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_interno())
	h.add_child(p_anat)

	var col_a := VBoxContainer.new()
	col_a.add_theme_constant_override("separation", 8)
	p_anat.add_child(col_a)

	col_a.add_child(ThemeFactory.titulo("ANATOMIA DETALHADA (CLIQUE PARA TRATAR)", 11, ThemeFactory.COR_DESTAQUE, 2))
	_anatomia_detalhada = CENA_ANATOMIA.instantiate() as AnatomyUI
	_anatomia_detalhada.configurar_compacto(false)
	_anatomia_detalhada.tratamento_aplicado.connect(func(parte_id: String, res: Dictionary) -> void:
		tratamento_anatomico.emit(parte_id, res)
		_depois()
	)
	col_a.add_child(_anatomia_detalhada)

	col_a.add_child(HSeparator.new())
	var sc_p := ScrollContainer.new()
	sc_p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc_p.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col_a.add_child(sc_p)
	_box_partes_anatomia = VBoxContainer.new()
	_box_partes_anatomia.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box_partes_anatomia.add_theme_constant_override("separation", 4)
	sc_p.add_child(_box_partes_anatomia)

	# Coluna Direita: Identidade, Bestiário, Cicatrizes e Histórico
	var p_hist := PanelContainer.new()
	p_hist.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_hist.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_hist.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_interno())
	h.add_child(p_hist)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p_hist.add_child(sc)

	_box_historico = VBoxContainer.new()
	_box_historico.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box_historico.add_theme_constant_override("separation", 8)
	sc.add_child(_box_historico)


func _montar_aba_guia() -> void:
	var h := HBoxContainer.new()
	h.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	h.add_theme_constant_override("separation", 14)
	h.visible = false
	_container_abas.add_child(h)
	_painel_aba_guia = h

	# Coluna Esquerda: Mapa da Expedição ao vivo
	var p_mapa := PanelContainer.new()
	p_mapa.custom_minimum_size = Vector2(360, 0)
	p_mapa.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_mapa.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_interno())
	h.add_child(p_mapa)

	var col_m := VBoxContainer.new()
	col_m.add_theme_constant_override("separation", 8)
	p_mapa.add_child(col_m)

	col_m.add_child(ThemeFactory.titulo("MAPA DA EXPEDIÇÃO", 12, ThemeFactory.COR_DESTAQUE, 2))
	_lbl_mapa_status = ThemeFactory.rotulo("Na Cidade — entre no Labirinto para mapear o Andar 1.", 10, ThemeFactory.COR_TEXTO_FRACO)
	_lbl_mapa_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col_m.add_child(_lbl_mapa_status)

	var moldura_m := PanelContainer.new()
	moldura_m.size_flags_vertical = Control.SIZE_EXPAND_FILL
	moldura_m.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.018, 0.020, 0.028, 0.96), ThemeFactory.COR_BORDA))
	col_m.add_child(moldura_m)

	_mapa_visor = TextureRect.new()
	_mapa_visor.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_mapa_visor.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_mapa_visor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	moldura_m.add_child(_mapa_visor)

	var legenda_m := ThemeFactory.rotulo("Dourado: Você · Branco: Giz · Laranja: Fogueira · Verde/Amarelo/Vermelho/Ciano/Roxo: Boatos", 9, ThemeFactory.COR_TEXTO_FRACO)
	legenda_m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col_m.add_child(legenda_m)

	# Coluna Direita: Boatos da Taverna, Guia & Preferências Alimentares da Party
	var p := PanelContainer.new()
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_interno())
	h.add_child(p)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	p.add_child(sc)

	var col := VBoxContainer.new()
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 8)
	sc.add_child(col)

	col.add_child(ThemeFactory.titulo("BOATOS & RUMORES DA TAVERNA", 12, Color(0.96, 0.82, 0.42), 2))
	_box_guia_boatos = VBoxContainer.new()
	_box_guia_boatos.name = "BoxGuiaBoatos"
	_box_guia_boatos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box_guia_boatos.add_theme_constant_override("separation", 5)
	col.add_child(_box_guia_boatos)
	col.add_child(HSeparator.new())

	var secoes := [
		["AS 4 CLASSES ATIVAS",
			"• Guerreiro (Tanque): Defesa alta, armadura inicial, bloqueio de 70% e proteção do grupo.\n" +
			"• Ladino (DPS): Alto dano físico, críticos em membros/cabeça e corte de tendão com sangramento.\n" +
			"• Patrulheiro (Utilidade): Combate à distância, detecção de armadilhas e mapa de giz confiável.\n" +
			"• Sacerdote (Suporte): Prece que estanca sangramentos e recupera Sanidade de toda a party."],
		["COMBATE POR PARTES & AMPUTAÇÃO",
			"• Cada integrante vivo tem limite de 2 ações ofensivas por turno. Aliados podem ser controlados manualmente ou em modo automático (Ofensivo / Defensivo / Suporte).\n" +
			"• Braços amputados bloqueiam mecanicamente o slot de mão correspondente (Braço Dir. = Mão Principal; Braço Esq. = Mão Secundária e armas de 2 mãos)."],
		["PROGRESSÃO: ESSÊNCIAS & CAMINHOS DO ANCIÃO",
			"• Essências: 5 slots fixos por personagem. Concedem atributos, passivas e ativas permanentes.\n" +
			"• Caminhos do Ancião: 5 trilhas exclusivas por classe base, escolha única irreversível (níveis 1 a 5)."],
		["SOBREVIVÊNCIA, LUZ NATURAL & CIDADE",
			"• Fendas de luz natural e fogueiras reduzem o dreno de Sanidade e protegem contra o breu.\n" +
			"• Na Cidade (modo pacífico), use a Taverna, o Mercador/Baú Persistente, o Cemitério e o Mapa Rápido (M)."],
	]
	for sec in secoes:
		col.add_child(ThemeFactory.titulo(String(sec[0]), 12, ThemeFactory.COR_DESTAQUE, 2))
		var l := ThemeFactory.rotulo(String(sec[1]), 11, ThemeFactory.COR_TEXTO)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(l)
		col.add_child(HSeparator.new())

	# Nova seção: Alimentação, Preferências & Nojos + lista dinâmica da party atual
	col.add_child(ThemeFactory.titulo("ALIMENTAÇÃO, PREFERÊNCIAS & NOJOS", 12, ThemeFactory.COR_DESTAQUE, 2))
	var txt_alim := ThemeFactory.rotulo(
		"• Cozimento em Fogueiras: Carne crua de monstros/goblins causa perda de Sanidade e risco de envenenamento/nojo; assar em fogueiras torna o alimento seguro (e Tempero Caro corta o impacto na Sanidade e bloqueia vômito).\n" +
		"• Preferências e Aversões (Nojos): Cada integrante da party possui comidas favoritas (concedem bônus extra de Sanidade/Moral) e comidas que detesta/tem nojo (causam penalidade de Sanidade, risco de vômito ou recusa no consumo automático).",
		11,
		ThemeFactory.COR_TEXTO
	)
	txt_alim.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(txt_alim)

	var sub_paladar := ThemeFactory.titulo("PREFERÊNCIAS & NOJOS DA PARTY ATUAL", 10, Color(0.88, 0.78, 0.50), 2)
	col.add_child(sub_paladar)

	_box_guia_paladar = VBoxContainer.new()
	_box_guia_paladar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_box_guia_paladar.add_theme_constant_override("separation", 5)
	col.add_child(_box_guia_paladar)


# ---------------------------------------------------------------- ciclo de vida / input

func _input(ev: InputEvent) -> void:
	if not visible:
		return
	var eh_tab := ev is InputEventKey and (ev as InputEventKey).pressed and not (ev as InputEventKey).echo and (ev as InputEventKey).keycode == KEY_TAB
	if ev.is_action_pressed("ui_cancel") or ev.is_action_pressed("inventario") or ev.is_action_pressed("ficha") or eh_tab:
		fechar_tela()
		get_viewport().set_input_as_handled()


func _normalizar_aba(aba_id: String) -> String:
	if aba_id == "historico":
		return "anatomia"
	if aba_id == "guia":
		return "mapa"
	if aba_id == "equipamentos":
		_subaba_mochila = "equipamentos"
		return "equipamento"
	if aba_id == "itens" or aba_id == "consumiveis":
		_subaba_mochila = "itens"
		return "equipamento"
	return aba_id


func selecionar_subaba_mochila(subaba_id: String) -> void:
	if subaba_id not in ["equipamentos", "itens", "todos"]:
		return
	_subaba_mochila = subaba_id
	_item_selecionado_preview = {}
	var am_s := get_node_or_null("/root/AudioManager")
	if am_s != null:
		am_s.tocar_ui("ui_tab")
	_ocultar_tooltip()
	atualizar()


static func _eh_item_aba_equipamentos(entrada: Dictionary) -> bool:
	if entrada == null or entrada.is_empty():
		return false
	var iid := String(entrada.get("id", ""))
	if iid == "item_desconhecido":
		var res_id := String(entrada.get("resultado", ""))
		return res_id == "" or ItemDB.equipavel(res_id)
	return ItemDB.equipavel(iid)


func alternar(run, aba_inicial := "equipamento") -> void:
	var alvo := _normalizar_aba(aba_inicial)
	if visible and _aba_atual == alvo:
		fechar_tela()
	else:
		abrir(run, alvo)


func abrir(run, aba_inicial := "equipamento") -> void:
	_run = run
	if _run != null:
		# Inventário de NPCs aliados é estritamente autônomo/bloqueado: garante sempre o protagonista ativo.
		_run.selecionar_integrante(0)
	_aba_atual = _normalizar_aba(aba_inicial)
	visible = true
	var am_o := get_node_or_null("/root/AudioManager")
	if am_o != null:
		am_o.tocar_ui("ui_open")
	var arvore := get_tree()
	if arvore != null and not arvore.paused:
		_pausou_jogo = true
		arvore.paused = true
	atualizar()


func fechar_tela() -> void:
	visible = false
	var am_c := get_node_or_null("/root/AudioManager")
	if am_c != null:
		am_c.tocar_ui("ui_close")
	_ocultar_tooltip()
	if _pausou_jogo:
		_pausou_jogo = false
		var arvore := get_tree()
		if arvore != null:
			arvore.paused = false


func selecionar_aba(aba_id: String) -> void:
	_aba_atual = _normalizar_aba(aba_id)
	var am_t := get_node_or_null("/root/AudioManager")
	if am_t != null:
		am_t.tocar_ui("ui_tab")
	_ocultar_tooltip()
	atualizar()


# ---------------------------------------------------------------- atualização completa

func atualizar() -> void:
	if _run == null or _run.player == null:
		return
	var p: PlayerCharacter = _run.player
	p.atualizar_peso()

	var dados_cls := GameDB.classe(p.classe_id)
	_lbl_identidade.text = "%s  ·  %s (%s)  ·  Nv %d" % [
		p.nome.to_upper(), p.classe_base, String(dados_cls.get("papel", "")), p.nivel
	]
	_lbl_total_power.text = "TOTAL POWER  %d" % p.total_power()

	_atualizar_seletor_party()
	_atualizar_botoes_abas()

	_painel_aba_equip.visible = _aba_atual == "equipamento"
	_painel_aba_ess.visible = _aba_atual == "essencias"
	_painel_aba_hist.visible = _aba_atual == "anatomia"
	_painel_aba_guia.visible = _aba_atual == "mapa"

	match _aba_atual:
		"equipamento":
			_atualizar_aba_equipamento(p)
		"essencias":
			_atualizar_aba_essencias(p)
		"anatomia":
			_atualizar_aba_historico(p)
		"mapa":
			_atualizar_aba_guia()


func _atualizar_seletor_party() -> void:
	for filho in _party_box.get_children():
		_party_box.remove_child(filho)
		filho.queue_free()
	var grupo: Array[PlayerCharacter] = _run.party()
	if grupo.is_empty():
		grupo = [_run.player]
	for i in grupo.size():
		var m: PlayerCharacter = grupo[i]
		if m == null:
			continue
		var eh_prot: bool = m.eh_protagonista
		var ativo: bool = m == _run.player
		var vivo: bool = m.esta_vivo()
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(148, 38)
		btn.disabled = (not eh_prot) or (not vivo)
		btn.text = ""
		var estilo_card := ThemeFactory.estilo_aba(ativo) if eh_prot else ThemeFactory.estilo_botao(Color(0.055, 0.058, 0.072, 0.84), Color(0.24, 0.25, 0.30))
		estilo_card.content_margin_left = 6
		estilo_card.content_margin_right = 6
		estilo_card.content_margin_top = 4
		estilo_card.content_margin_bottom = 4
		btn.add_theme_stylebox_override("normal", estilo_card)
		btn.add_theme_stylebox_override("disabled", estilo_card)
		var m_box := MarginContainer.new()
		m_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		m_box.add_theme_constant_override("margin_left", 6)
		m_box.add_theme_constant_override("margin_right", 6)
		m_box.add_theme_constant_override("margin_top", 3)
		m_box.add_theme_constant_override("margin_bottom", 3)
		m_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		btn.add_child(m_box)
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 5)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m_box.add_child(h)
		var ic := TextureRect.new()
		ic.texture = CharacterArt.textura_classe(m.classe_id)
		ic.custom_minimum_size = Vector2(26, 26)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(ic)
		var hp_pct := roundi((m.hp_atual / maxf(1.0, m.hp_maximo())) * 100.0) if vivo else 0
		var sub_txt := ("%d%% HP" % hp_pct if vivo else "MORTO") if eh_prot else ("IA · %d%% · Privado" % hp_pct if vivo else "IA · MORTO")
		var cor_lbl := ThemeFactory.COR_DESTAQUE if ativo else (ThemeFactory.COR_TEXTO if eh_prot else ThemeFactory.COR_TEXTO_FRACO)
		var lbl := ThemeFactory.rotulo("%s\n%s" % [m.nome, sub_txt], 9, cor_lbl)
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		h.add_child(lbl)
		if eh_prot:
			btn.tooltip_text = "%s (%s) · Protagonista · Poder Total: %d" % [m.nome, m.classe_base, m.total_power()]
			var idx_sel := i
			btn.pressed.connect(func() -> void:
				_run.selecionar_integrante(idx_sel)
				_ocultar_tooltip()
				atualizar()
				alterado.emit()
			)
		else:
			btn.tooltip_text = "[IA] %s (%s) · Nv.%d · Poder Total: %d · Inventário bloqueado (recursos autônomos · imune a fome/sono/paranoia)" % [
				m.nome, m.classe_base, m.nivel, m.total_power()
			]
		_party_box.add_child(btn)


func _atualizar_botoes_abas() -> void:
	for aid in _botoes_abas:
		var b: Button = _botoes_abas[aid]
		var ativa := String(aid) == _aba_atual
		var estilo := ThemeFactory.estilo_aba(ativa)
		estilo.content_margin_left = 10
		estilo.content_margin_right = 10
		b.add_theme_stylebox_override("normal", estilo)
		b.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50) if ativa else ThemeFactory.COR_TEXTO_FRACO)


func _atualizar_aba_guia() -> void:
	_atualizar_mapa_unificado()
	_atualizar_boatos_guia()
	if _box_guia_paladar == null or _run == null:
		return
	for filho in _box_guia_paladar.get_children():
		_box_guia_paladar.remove_child(filho)
		filho.queue_free()

	var grupo: Array[PlayerCharacter] = _run.party()
	if grupo.is_empty() and _run.player != null:
		grupo = [_run.player]

	for m in grupo:
		if m == null:
			continue
		var card := PanelContainer.new()
		var eh_ativo: bool = m == _run.player
		card.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(
			Color(0.055, 0.052, 0.068, 0.94) if eh_ativo else Color(0.036, 0.038, 0.048, 0.90),
			ThemeFactory.COR_DESTAQUE if eh_ativo else Color(0.24, 0.22, 0.19, 0.85)
		))
		_box_guia_paladar.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var ic := TextureRect.new()
		ic.texture = CharacterArt.textura_classe(m.classe_id)
		ic.custom_minimum_size = Vector2(30, 30)
		ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		hb.add_child(ic)

		var gostos_txt := FoodDB.texto_tags(m.paladar_gostos)
		if gostos_txt == "":
			gostos_txt = "Nenhum"
		var nojos_txt := FoodDB.texto_tags(m.paladar_nojos)
		if nojos_txt == "":
			nojos_txt = "Nenhum"
		var sufixo_vivo := "" if m.esta_vivo() else " [MORTO]"
		var nota_monstro := ""
		if m.tolerancia_carne_monstro <= 0.35:
			nota_monstro = " · Alta tolerância a carne de monstro"
		elif m.tolerancia_carne_monstro >= 1.50:
			nota_monstro = " · Forte aversão a carne de monstro"

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		hb.add_child(vb)

		var cab_m := ThemeFactory.rotulo("%s (%s)%s%s" % [m.nome, m.classe_base, sufixo_vivo, nota_monstro], 11, ThemeFactory.COR_DESTAQUE if eh_ativo else ThemeFactory.COR_TEXTO)
		vb.add_child(cab_m)

		var linha_pref := HBoxContainer.new()
		linha_pref.add_theme_constant_override("separation", 14)
		vb.add_child(linha_pref)

		var lbl_gosta := ThemeFactory.rotulo("Gosta: [%s]" % gostos_txt, 10, Color(0.62, 0.86, 0.56))
		lbl_gosta.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_gosta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha_pref.add_child(lbl_gosta)

		var lbl_nojo := ThemeFactory.rotulo("Nojo: [%s]" % nojos_txt, 10, Color(0.92, 0.50, 0.42))
		lbl_nojo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_nojo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		linha_pref.add_child(lbl_nojo)


func _atualizar_mapa_unificado() -> void:
	if _mapa_visor == null or _lbl_mapa_status == null or _run == null:
		return
	var mapa_cav: Caverna = _run.caverna
	var nevoa: FogOfWar = _run.nevoa
	if mapa_cav == null or nevoa == null or bool(_run.em_cidade):
		_mapa_visor.texture = null
		_lbl_mapa_status.text = "Você está no Refúgio da Cidade. Entre no Labirinto para explorar e mapear o Andar 1."
		return
	var w := mapa_cav.largura
	var h := mapa_cav.altura
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.014, 0.015, 0.022, 1.0))
	var cont_expl := 0
	for y in h:
		for x in w:
			var cel := Vector2i(x, y)
			if not nevoa.explorado_em(cel):
				continue
			cont_expl += 1
			var t := mapa_cav.get_celula(cel)
			if t == Caverna.Celula.ROCHA:
				img.set_pixel(x, y, Color(0.08, 0.085, 0.10, 1.0))
			elif t == Caverna.Celula.ESTALAGMITE:
				img.set_pixel(x, y, Color(0.22, 0.23, 0.27, 1.0))
			else:
				img.set_pixel(x, y, Color(0.36, 0.39, 0.45, 1.0))
	for c_raw in _run.marcas:
		var cm := Vector2i(c_raw)
		if cm.x >= 0 and cm.x < w and cm.y >= 0 and cm.y < h:
			img.set_pixel(cm.x, cm.y, Color(0.95, 0.94, 0.90, 1.0))
	for fog in _run.fogueiras:
		var cf := Vector2i(fog.get("celula", Vector2i(-1, -1)))
		if cf.x >= 0 and cf.x < w and cf.y >= 0 and cf.y < h:
			img.set_pixel(cf.x, cf.y, Color(1.0, 0.56, 0.18, 1.0))
	for mb in _run.marcadores_boatos:
		var cb := Vector2i(mb.get("celula", Vector2i(-1, -1)))
		var cor_mb: Color = mb.get("cor", Color(0.42, 0.94, 0.52, 1.0))
		for off: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var pb: Vector2i = cb + off
			if pb.x >= 0 and pb.x < w and pb.y >= 0 and pb.y < h:
				img.set_pixel(pb.x, pb.y, cor_mb)
	var pos_p: Vector2i = _run.posicao
	if pos_p.x >= 0 and pos_p.x < w and pos_p.y >= 0 and pos_p.y < h:
		img.set_pixel(pos_p.x, pos_p.y, Color(1.0, 0.84, 0.34, 1.0))
	_mapa_visor.texture = ImageTexture.create_from_image(img)
	var papel_mapa := "Mapa de Giz ao vivo" if _run.eh_patrulheiro() else "Cartografia da Expedição"
	var txt_b := " · Boatos marcados: %d" % _run.marcadores_boatos.size() if not _run.marcadores_boatos.is_empty() else ""
	_lbl_mapa_status.text = "%s · Andar %d (%s) · %d células exploradas · Giz: %d%s" % [
		papel_mapa, int(_run.andar), String(_run.local_nome), cont_expl, int(_run.giz_usos), txt_b
	]


func _atualizar_boatos_guia() -> void:
	if _box_guia_boatos == null or _run == null:
		return
	for filho in _box_guia_boatos.get_children():
		_box_guia_boatos.remove_child(filho)
		filho.queue_free()
	var lista: Array = _run.boatos_comprados
	if lista.is_empty():
		var vazio := ThemeFactory.rotulo("Nenhum boato adquirido nesta expedição. Visite o Taverneiro na Taverna para comprar rumores com dicas e marcadores para o Andar 1.", 10, ThemeFactory.COR_TEXTO_FRACO)
		vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_box_guia_boatos.add_child(vazio)
		return
	for b_raw in lista:
		var b: Dictionary = b_raw
		var tier := String(b.get("tier", "simples"))
		var cor_t: Color = RumorDB.COR_TIER.get(tier, Color(0.6, 0.9, 0.6))
		var rot_t: String = String(RumorDB.ROTULO_TIER.get(tier, "Simples"))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.052, 0.060, 0.056, 0.94), cor_t * Color(1, 1, 1, 0.72)))
		_box_guia_boatos.add_child(card)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 2)
		card.add_child(vb)
		var status_b := "Marcado no Mapa do Andar 1" if not bool(_run.em_cidade) else "Ativo ao entrar no Andar 1"
		var cab := ThemeFactory.rotulo("[%s · %d Gold] %s — %s" % [
			rot_t.to_upper(), int(b.get("preco", 0)), String(b.get("titulo", "")), status_b
		], 10, cor_t)
		cab.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(cab)
		var det := ThemeFactory.rotulo(String(b.get("texto_revelado", b.get("detalhe", ""))), 10, ThemeFactory.COR_TEXTO)
		det.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(det)


func _ao_clicar_largar_mochila() -> void:
	fechar_tela()
	pedir_largar_mochila.emit()


func _atualizar_aba_equipamento(p: PlayerCharacter) -> void:
	_paper_doll.atualizar(p)

	# Atributos com botão +
	for filho in _atrib_box.get_children():
		_atrib_box.remove_child(filho)
		filho.queue_free()
	_lbl_pontos.text = "Pontos livres: %d" % p.pontos_atributo if p.pontos_atributo > 0 else "Mov: %dm · Def: %d%%" % [
		p.movimento_maximo_turno(), roundi((1.0 - p.multiplicador_reducao_armadura()) * 100.0)
	]
	var bonus_eq := p.bonus_equipamento()
	for chave in ["FOR", "VIT", "AGI", "INT", "PER"]:
		var caixa := PanelContainer.new()
		caixa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caixa.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.036, 0.036, 0.046, 0.94), Color(0.22, 0.20, 0.17)))
		_atrib_box.add_child(caixa)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 1)
		caixa.add_child(v)
		var l_k := ThemeFactory.rotulo(chave, 9, ThemeFactory.COR_TEXTO_FRACO)
		l_k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l_k)
		var base_v := int(p.atributos()[chave])
		var ext := int(bonus_eq.get(chave, 0))
		var l_v := ThemeFactory.rotulo("%d%s" % [base_v, "+%d" % ext if ext > 0 else ""], 12, ThemeFactory.COR_DESTAQUE if ext > 0 else ThemeFactory.COR_TEXTO)
		l_v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l_v)
		if p.pontos_atributo > 0:
			var b_plus := Button.new()
			b_plus.text = "+"
			b_plus.custom_minimum_size = Vector2(0, 18)
			b_plus.add_theme_font_size_override("font_size", 10)
			var k_attr := String(chave)
			b_plus.pressed.connect(func() -> void:
				if p.gastar_ponto(k_attr):
					_depois()
			)
			v.add_child(b_plus)

	_lbl_pocoes.text = "Poções de Cura: x%d" % p.pocoes
	_btn_pocao.disabled = p.pocoes <= 0 or p.em_combate

	# Atualiza sub-abas da Mochila (Equipamentos vs Itens & Consumíveis vs Todos)
	var inv: Inventory = p.inventario
	var lista_equip: Array[Dictionary] = []
	var lista_itens: Array[Dictionary] = []
	for ent_raw in inv.mochila:
		var ent_d: Dictionary = ent_raw
		if _eh_item_aba_equipamentos(ent_d):
			lista_equip.append(ent_d)
		else:
			lista_itens.append(ent_d)

	var contagens := {
		"equipamentos": lista_equip.size(),
		"itens": lista_itens.size(),
		"todos": inv.mochila.size(),
	}
	for sub in SUBABAS_MOCHILA:
		var sid := String(sub[0])
		var snome := String(sub[1])
		var b_sub: Button = _botoes_subaba_mochila.get(sid)
		if b_sub == null:
			continue
		var ativa_s := sid == _subaba_mochila
		b_sub.text = "%s (%d)" % [snome, int(contagens.get(sid, 0))]
		var est_s := ThemeFactory.estilo_aba(ativa_s)
		est_s.content_margin_left = 10
		est_s.content_margin_right = 10
		b_sub.add_theme_stylebox_override("normal", est_s)
		b_sub.add_theme_color_override("font_color", Color(0.98, 0.86, 0.50) if ativa_s else ThemeFactory.COR_TEXTO_FRACO)

	if _lbl_dica_mochila != null:
		if _subaba_mochila == "equipamentos":
			_lbl_dica_mochila.text = "EQUIPAMENTOS (Armas, Armaduras, Escudos, Elmos e Acessórios) · Clique para equipar/desequipar · Hover mostra variação de Total Power"
		elif _subaba_mochila == "itens":
			_lbl_dica_mochila.text = "ITENS & CONSUMÍVEIS (Comidas, Óleo, Bandagens, Temperos, Mapas e Tesouros) · Clique para usar/consumir · Botão direito descarta"
		else:
			_lbl_dica_mochila.text = "MOCHILA COMPLETA · Clique ou arraste para equipar/usar · Botão direito identifica ou descarta"

	var filtrados: Array[Dictionary] = []
	if _subaba_mochila == "equipamentos":
		filtrados = lista_equip
	elif _subaba_mochila == "itens":
		filtrados = lista_itens
	else:
		for e_all in inv.mochila:
			filtrados.append(e_all)

	# Grade visual da mochila filtrada pela sub-aba
	for filho in _grid_mochila.get_children():
		_grid_mochila.remove_child(filho)
		filho.queue_free()
	var min_slots := maxi(18, filtrados.size() + 2)
	for i in min_slots:
		var card := ItemSlotCard.new()
		var ent: Dictionary = filtrados[i] if i < filtrados.size() else {}
		if not ent.is_empty():
			var iid := String(ent.get("id", ""))
			if iid == "cogumelo_caverna" and (_run.eh_patrulheiro() or p.atributo_efetivo("PER") >= 7):
				ent["cogumelo_revelado"] = true
		card.configurar("mochila", str(i), ent, "", false, "", Vector2(96, 80))
		card.clicado.connect(_ao_clicar_slot_mochila)
		card.clique_direito.connect(_ao_clique_direito_mochila)
		card.hover_iniciou.connect(_ao_hover_slot_mochila)
		card.hover_saiu.connect(_ocultar_tooltip)
		card.soltou_item.connect(_ao_soltar_na_mochila)
		_grid_mochila.add_child(card)
	_atualizar_preview_total_power(_item_selecionado_preview, p)

	var total_peso := inv.peso_mochila() + inv.peso_equipado()
	_peso.text = "Mochila: %.1f / %d kg  ·  Equipado: %.1f kg  ·  Total: %.1f kg" % [
		inv.peso_mochila(), roundi(p.capacidade_peso()), inv.peso_equipado(), total_peso
	]
	_tocha.text = "Tocha na mão: luz plena" if p.tocha_na_mao() else "Tocha guardada"
	_tocha.add_theme_color_override("font_color", Color(0.85, 0.62, 0.32) if p.tocha_na_mao() else Color(0.78, 0.40, 0.30))

	var auto_on := bool(_run.comida_automatica)
	var modo_c := "Arriscada" if bool(_run.comida_auto_arriscada) else "Segura"
	_btn_auto_comida.text = ("Auto-Comida: ON (≤%d%% · %s)" % [int(_run.limiar_fome_auto), modo_c]) if auto_on else "Auto-Comida: OFF"
	if _btn_largar_mochila != null:
		var tem_largada := not Dictionary(_run.mochila_largada).is_empty()
		_btn_largar_mochila.text = "Recolher Mochila" if tem_largada else "Largar Mochila [B]"
		_btn_largar_mochila.disabled = bool(_run.em_cidade) or (not tem_largada and inv.mochila.is_empty())

	var avisos: Array[String] = []
	if p.sobrecarregado():
		avisos.append("SOBRECARREGADO (-2m mov, +50% cansaço)")
	if p.aptidao_penalizada():
		avisos.append("Aptidão reduzida (-15% dano)")
	if p.dreno_sanidade_amaldicoado() > 0.0:
		avisos.append("Item amaldiçoado drenando Sanidade")
	if p.membros_perdidos() > 0:
		avisos.append("Membros amputados: %s" % p.membros_texto())
	_estado.text = "  ·  ".join(avisos)


func _atualizar_aba_essencias(p: PlayerCharacter) -> void:
	for filho in _box_essencias.get_children():
		_box_essencias.remove_child(filho)
		filho.queue_free()
	_lbl_ess_contagem.text = "%d/%d slots" % [p.essencias_preenchidas(), p.essencias_slots_max]
	var custo := 0
	for i in p.essencias_slots_max:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.036, 0.036, 0.048, 0.94), Color(0.24, 0.22, 0.19)))
		_box_essencias.add_child(card)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		card.add_child(v)
		var eid := p.essencia_em(i)
		if eid == "":
			v.add_child(ThemeFactory.rotulo("Slot %d  ·  Vazio" % (i + 1), 11, ThemeFactory.COR_TEXTO_FRACO))
		else:
			var h := HBoxContainer.new()
			h.add_theme_constant_override("separation", 6)
			v.add_child(h)
			var ic_ess := TextureRect.new()
			ic_ess.texture = EssenceDrop.textura_raridade(EssenceDrop.raridade_por_essencia(eid))
			ic_ess.custom_minimum_size = Vector2(20, 24)
			ic_ess.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ic_ess.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ic_ess.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			h.add_child(ic_ess)
			var ln := ThemeFactory.rotulo("Slot %d  ·  %s [%s]" % [i + 1, EssenciaDB.nome(eid), EssenciaDB.rank(eid)], 11, EssenciaDB.cor_rank(eid))
			ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(ln)
			h.add_child(ThemeFactory.rotulo(EssenciaDB.extracao_texto(eid, p), 9, Color(0.74, 0.66, 0.46)))
			var lef := ThemeFactory.rotulo(EssenciaDB.efeitos_texto(eid), 10, ThemeFactory.COR_TEXTO)
			lef.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			v.add_child(lef)
			custo = maxi(custo, p.custo_remocao_essencia(eid))
	_lbl_ess_nota.text = "Seladas — remoção apenas via Xamã na cidade (perda de Sanidade · custo atual: %d ouro)." % custo if p.essencias_preenchidas() > 0 else "5 slots padrão para todas as 4 classes ativas."

	# Caminhos do Ancião
	for filho in _box_anciao.get_children():
		_box_anciao.remove_child(filho)
		filho.queue_free()
	_lbl_anciao_status.text = p.nome_caminho_anciao()
	var trilhas := ElderPathDB.trilhas_da_classe(p.classe_id)
	for t in trilhas:
		var tid := String(t.get("id", ""))
		var escolhida := p.elder_path_id == tid
		var outra_escolhida := p.tem_caminho_anciao() and not escolhida
		var box := PanelContainer.new()
		var cor_b := ThemeFactory.COR_DESTAQUE if escolhida else Color(0.22, 0.20, 0.18)
		box.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.056, 0.048, 0.036, 0.96) if escolhida else Color(0.032, 0.032, 0.042, 0.90), cor_b))
		_box_anciao.add_child(box)
		var v2 := VBoxContainer.new()
		v2.add_theme_constant_override("separation", 3)
		box.add_child(v2)
		var topo := HBoxContainer.new()
		v2.add_child(topo)
		var tit_t := ThemeFactory.rotulo("%s%s" % [String(t.get("nome", tid)), "  [Nv %d/5]" % p.elder_path_nivel if escolhida else ""], 11, ThemeFactory.COR_DESTAQUE if escolhida else ThemeFactory.COR_TEXTO)
		tit_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		topo.add_child(tit_t)
		if not p.tem_caminho_anciao():
			var custo_nv1 := ElderPathDB.custo_selar_nivel_1()
			var ouro_disp_s := int(_run.ouro) if _run != null else 0
			var em_cidade_s := _run != null and bool(_run.em_cidade)
			var pode_nv1 := em_cidade_s and ouro_disp_s >= custo_nv1
			var b_esc := Button.new()
			b_esc.text = "Selar Nv 1 (%d Ouro · Irreversível)" % custo_nv1
			b_esc.disabled = not pode_nv1
			b_esc.tooltip_text = "Selar Nível 1 por %d Ouro" % custo_nv1 if pode_nv1 else ("Requer %d Ouro (atual: %d)" % [custo_nv1, ouro_disp_s] if em_cidade_s else "Retorne à cidade/Santuário para selar o juramento (%d Ouro)." % custo_nv1)
			b_esc.add_theme_font_size_override("font_size", 9)
			var alvo_tid := tid
			b_esc.pressed.connect(func() -> void:
				var r := p.escolher_caminho_anciao(alvo_tid, int(_run.ouro))
				if bool(r.get("ok", false)):
					_run.ouro = maxi(0, int(_run.ouro) - int(r.get("custo_ouro", 0)))
				evento.emit(String(r.get("texto", "")))
				_depois()
			)
			topo.add_child(b_esc)
		elif escolhida and p.elder_path_nivel < ElderPathDB.MAX_NIVEL:
			var prox_nv := p.elder_path_nivel + 1
			var ouro_disp := int(_run.ouro) if _run != null else 0
			var check := p.pode_evoluir_caminho_anciao(ouro_disp)
			var em_cidade_ok := _run != null and bool(_run.em_cidade)
			var pode_ev := em_cidade_ok and bool(check.get("ok", false))
			var b_ev := Button.new()
			b_ev.text = "Evoluir Nv %d (%d Ouro · %d Ess.)" % [prox_nv, int(check.get("ouro", 0)), int(check.get("essencias", 0))]
			b_ev.disabled = not pode_ev
			b_ev.tooltip_text = "Evoluir maestria no Santuário/Guilda" if pode_ev else (String(check.get("motivo", "")) if em_cidade_ok else "Retorne ao Santuário na cidade para evoluir (requer Ouro e Essências).")
			b_ev.add_theme_font_size_override("font_size", 9)
			b_ev.pressed.connect(func() -> void:
				var r := p.evoluir_caminho_anciao(int(_run.ouro))
				if bool(r.get("ok", false)):
					_run.ouro = maxi(0, int(_run.ouro) - int(r.get("custo_ouro", 0)))
				evento.emit(String(r.get("texto", "")))
				_depois()
			)
			topo.add_child(b_ev)

		var desc_t := ThemeFactory.rotulo(String(t.get("resumo", "")), 9, Color(0.45, 0.43, 0.40) if outra_escolhida else ThemeFactory.COR_TEXTO_FRACO)
		desc_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v2.add_child(desc_t)
		var niv_exibir := p.elder_path_nivel if escolhida else 1
		var niv_atual := p.elder_path_nivel if escolhida else 0
		var niv_txt := "Nv %d: %s" % [niv_exibir, ElderPathDB.texto_nivel(p.classe_id, tid, niv_exibir, niv_atual)]
		if escolhida and p.elder_path_nivel < ElderPathDB.MAX_NIVEL:
			niv_txt += "  |  Próx (Nv %d): %s" % [p.elder_path_nivel + 1, ElderPathDB.texto_nivel(p.classe_id, tid, p.elder_path_nivel + 1, niv_atual)]
		var ln_t := ThemeFactory.rotulo(niv_txt, 9, Color(0.76, 0.72, 0.56) if escolhida else Color(0.46, 0.44, 0.42))
		ln_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v2.add_child(ln_t)


func _atualizar_aba_historico(p: PlayerCharacter) -> void:
	if _anatomia_detalhada != null:
		_anatomia_detalhada.atualizar(p)
	if _box_partes_anatomia != null:
		for filho in _box_partes_anatomia.get_children():
			_box_partes_anatomia.remove_child(filho)
			filho.queue_free()
		for pid_v in PlayerCharacter.PARTES_ANATOMICAS:
			var pid := String(pid_v)
			var est := p.estado_anatomico(pid)
			var nv := String(est.get("nivel", "intacto"))
			var cor_txt := Color(0.56, 0.84, 0.56)
			if nv == "amputado" or nv == "critico":
				cor_txt = Color(0.95, 0.36, 0.32)
			elif nv == "ferido":
				cor_txt = Color(0.95, 0.72, 0.28)
			var l_p := ThemeFactory.rotulo("• " + String(est.get("detalhe", "")), 10, cor_txt)
			l_p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_box_partes_anatomia.add_child(l_p)

	for filho in _box_historico.get_children():
		_box_historico.remove_child(filho)
		filho.queue_free()
	var dados_cls := GameDB.classe(p.classe_id)
	_box_historico.add_child(ThemeFactory.titulo("IDENTIDADE & TÍTULOS", 12, ThemeFactory.COR_DESTAQUE, 2))
	var resumo := "Nome: %s  ·  Classe: %s (%s)  ·  Nível %d (%d/%d XP)\nCaminho do Ancião: %s  ·  Total Power: %d\nPaladar — Gosta: %s  |  Nojo: %s" % [
		p.nome, p.classe_base, String(dados_cls.get("papel", "")), p.nivel, p.xp, p.xp_para_proximo(),
		p.nome_caminho_anciao(), p.total_power(),
		FoodDB.texto_tags(p.paladar_gostos), FoodDB.texto_tags(p.paladar_nojos)
	]
	if p.eh_sacerdote():
		resumo += "\nOrdem Eclesiástica: %s" % p.cargo_igreja
	var l_res := ThemeFactory.rotulo(resumo, 11, ThemeFactory.COR_TEXTO)
	l_res.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_box_historico.add_child(l_res)

	_box_historico.add_child(HSeparator.new())
	_box_historico.add_child(ThemeFactory.titulo("BESTIÁRIO DO ANDAR 1 (5 MUTAÇÕES)", 11, ThemeFactory.COR_DESTAQUE, 2))
	var best_partes: Array[String] = []
	for v in GoblinDB.ORDEM_VARIANTES:
		var q := int(p.bestiario_abatidos.get(v, 0))
		best_partes.append("%s: %d" % [GoblinDB.nome(v), q])
	_box_historico.add_child(ThemeFactory.rotulo("  ·  ".join(best_partes), 10, ThemeFactory.COR_TEXTO))

	_box_historico.add_child(HSeparator.new())
	_box_historico.add_child(ThemeFactory.titulo("CICATRIZES & HISTÓRICO PERMANENTE", 11, ThemeFactory.COR_DESTAQUE, 2))
	var cic_txt := "Nenhuma cicatriz registrada." if p.cicatrizes.is_empty() else " · ".join(p.cicatrizes)
	_box_historico.add_child(ThemeFactory.rotulo("Cicatrizes: %s" % cic_txt, 10, ThemeFactory.COR_TEXTO_FRACO))
	var hist: Array[String] = p.record.historico if p.record != null else []
	if hist.is_empty():
		_box_historico.add_child(ThemeFactory.rotulo("Nenhum registro de expedição ainda.", 10, ThemeFactory.COR_TEXTO_FRACO))
	else:
		for entrada_h in hist:
			_box_historico.add_child(ThemeFactory.rotulo("• %s" % entrada_h, 10, ThemeFactory.COR_TEXTO))


# ---------------------------------------------------------------- interações Paper Doll / Mochila / Drag&Drop

func _ao_clicar_slot_equip(slot_id: String, entrada: Dictionary) -> void:
	if _run == null or _run.player == null:
		return
	if Inventory.slot_bloqueado_por_amputacao(slot_id, _run.player.membros_intactos):
		evento.emit("Slot %s bloqueado por amputação." % String(ItemDB.NOMES_SLOTS.get(slot_id, slot_id)))
		return
	if entrada.is_empty():
		return
	if not bool(entrada.get("identificado", true)):
		_identificar_slot(slot_id)
	else:
		_desequipar(slot_id)


func _ao_clicar_slot_mochila(_origem: String, _slot_id: String, entrada: Dictionary) -> void:
	if entrada.is_empty() or _run == null or _run.player == null:
		return
	var id := String(entrada.get("id", ""))
	if not bool(entrada.get("identificado", true)):
		_identificar(entrada)
		return
	if id == "mapa_cadaver":
		equipar_mapa.emit(entrada)
		return
	if ItemDB.equipavel(id):
		_equipar(entrada)
	elif ItemDB.usa(id):
		_usar(entrada)


func _ao_clique_direito_mochila(_origem: String, _slot_id: String, entrada: Dictionary) -> void:
	if entrada.is_empty() or _run == null:
		return
	var id := String(entrada.get("id", ""))
	if not bool(entrada.get("identificado", true)):
		_equipar(entrada)
	elif id == "mapa_cadaver":
		descartar_mapa.emit(entrada)
	else:
		var res_d: Dictionary = _run.descartar_item(entrada)
		evento.emit(String(res_d.get("texto", "")))
		_depois()


func _ao_soltar_no_equip(dados: Dictionary, _destino_slot: String) -> void:
	var ent: Dictionary = dados.get("entrada", {})
	if not ent.is_empty():
		_equipar(ent)


func _ao_soltar_na_mochila(dados: Dictionary, _dest_origem: String, _dest_slot: String) -> void:
	if String(dados.get("origem", "")) == "equipamento":
		var slot_src := String(dados.get("slot", ""))
		if slot_src != "":
			_desequipar(slot_src)


func _ao_hover_slot_equip(slot_id: String, entrada: Dictionary) -> void:
	if _run == null or _run.player == null:
		return
	if Inventory.slot_bloqueado_por_amputacao(slot_id, _run.player.membros_intactos):
		_tooltip.mostrar_bloqueio(slot_id)
		return
	_tooltip.mostrar_item(entrada, _run.player, "equipamento")
	_atualizar_preview_total_power(entrada, _run.player, true)


func _ao_hover_slot_mochila(_origem: String, _slot_id: String, entrada: Dictionary) -> void:
	if _run == null or _run.player == null:
		return
	_item_selecionado_preview = entrada
	_tooltip.mostrar_item(entrada, _run.player, "mochila")
	_atualizar_preview_total_power(entrada, _run.player, false)


func _atualizar_preview_total_power(entrada: Dictionary, p: PlayerCharacter, ja_equipado := false) -> void:
	if _lbl_preview_tp == null or p == null:
		return
	if entrada == null or entrada.is_empty():
		_lbl_preview_tp.text = "Total Power atual: %d  ·  Passe o mouse sobre um equipamento para comparar." % p.total_power()
		_lbl_preview_tp.add_theme_color_override("font_color", ThemeFactory.COR_TEXTO_FRACO)
		return
	var iid := String(entrada.get("id", ""))
	if not bool(entrada.get("identificado", true)):
		_lbl_preview_tp.text = "Item não identificado — identifique para calcular a variação de Total Power."
		_lbl_preview_tp.add_theme_color_override("font_color", ThemeFactory.COR_DESTAQUE)
		return
	if not ItemDB.equipavel(iid):
		var qtd_n := Inventory.quantidade(entrada)
		var nome_n := FoodDB.rotulo_comida(entrada) if FoodDB.eh_comida(iid) else ItemDB.nome(iid)
		_lbl_preview_tp.text = "%s%s  ·  Item consumível/utilitário (não altera Total Power)." % [nome_n, " x%d" % qtd_n if qtd_n > 1 else ""]
		_lbl_preview_tp.add_theme_color_override("font_color", ThemeFactory.COR_TEXTO_FRACO)
		return
	var slot_n := String(ItemDB.NOMES_SLOTS.get(ItemDB.slot(iid), "Equipamento"))
	if ja_equipado:
		_lbl_preview_tp.text = "%s (%s) — Equipado atualmente · Total Power atual: %d · Clique para desequipar." % [ItemDB.nome(iid), slot_n, p.total_power()]
		_lbl_preview_tp.add_theme_color_override("font_color", ThemeFactory.COR_DESTAQUE)
		return
	var info: Dictionary = p.calcular_delta_total_power(entrada)
	if not bool(info.get("valido", false)):
		_lbl_preview_tp.text = "%s (%s) — Slot bloqueado por amputação." % [ItemDB.nome(iid), slot_n]
		_lbl_preview_tp.add_theme_color_override("font_color", Color(0.94, 0.34, 0.30))
		return
	var d := int(info.get("delta", 0))
	var tp_a := int(info.get("atual", p.total_power()))
	var tp_n := int(info.get("novo", tp_a))
	var cor := Color(0.42, 0.86, 0.48) if d > 0 else (Color(0.94, 0.34, 0.30) if d < 0 else ThemeFactory.COR_TEXTO)
	var sinal := "+" if d > 0 else ""
	_lbl_preview_tp.text = "%s (%s)  ·  Total Power: %d → %d (%s%d)" % [ItemDB.nome(iid), slot_n, tp_a, tp_n, sinal, d]
	_lbl_preview_tp.add_theme_color_override("font_color", cor)


func _ocultar_tooltip() -> void:
	if _tooltip != null:
		_tooltip.ocultar()


# ---------------------------------------------------------------- ações de inventário

func _equipar(entrada: Dictionary) -> void:
	if _run == null or _run.player == null:
		return
	var resultado: Dictionary = _run.player.inventario.equipar(entrada, _run.player.membros_intactos)
	evento.emit(String(resultado.get("texto", "")))
	if bool(resultado.get("ok", false)) and bool(resultado.get("amaldicoado", false)):
		var corr: Dictionary = _run.player.adicionar_corrupcao_fe(15)
		for msg in corr.get("mensagens", []):
			evento.emit(String(msg))
	if bool(resultado.get("tocha_guardada", false)):
		evento.emit("A tocha foi guardada. Sua visão cai para penumbra.")
	_depois()


func _desequipar(slot: String) -> void:
	if _run == null or _run.player == null:
		return
	var resultado: Dictionary = _run.player.inventario.desequipar(slot)
	evento.emit(String(resultado.get("texto", "")))
	_depois()


func _identificar(entrada: Dictionary) -> void:
	if _run == null or _run.player == null:
		return
	var resultado: Dictionary = _run.player.inventario.identificar(entrada)
	evento.emit(String(resultado.get("texto", "")))
	_depois()


func _identificar_slot(slot: String) -> void:
	if _run == null or _run.player == null:
		return
	var resultado: Dictionary = _run.player.inventario.identificar_slot(slot)
	evento.emit(String(resultado.get("texto", "")))
	_depois()


func _usar(entrada: Dictionary) -> void:
	if _run == null or _run.player == null:
		return
	var p: PlayerCharacter = _run.player
	if p.em_combate:
		evento.emit("Você não pode usar isso em combate.")
		return
	var id := String(entrada.get("id", ""))
	if FoodDB.eh_comida(id):
		_rng.randomize()
		p.inventario.remover_entrada(entrada, 1)
		var res := FoodDB.consumir(entrada, p, _run.survival, _rng)
		for msg in res.get("logs", []):
			evento.emit(String(msg))
		var ruido := float(res.get("ruido", 0.0))
		if ruido > 0.0:
			ruido_emitido.emit(ruido)
	elif id == "oleo_tocha":
		p.inventario.remover_entrada(entrada, 1)
		_run.sincronizar_tocha_grupo(minf(100.0, _run.survival.tocha + 35.0))
		evento.emit("Você reabastece a tocha. Combustível +35.")
	else:
		evento.emit("Esse item ainda não tem uso.")
		return
	_depois()


func _alternar_auto_comida() -> void:
	if _run == null:
		return
	_run.comida_automatica = not bool(_run.comida_automatica)
	_run.aviso_sem_comida_auto_dado = false
	_run.salvar_configuracoes()
	evento.emit("Comida Automática: %s (limiar %d%%)." % ["Ligada" if bool(_run.comida_automatica) else "Desligada", int(_run.limiar_fome_auto)])
	_depois()


func _depois() -> void:
	_ocultar_tooltip()
	if _run != null and _run.player != null:
		_run.player.atualizar_peso()
	atualizar()
	alterado.emit()

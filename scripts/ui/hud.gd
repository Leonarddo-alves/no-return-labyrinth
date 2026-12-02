class_name GameHUD
extends Control
## HUD de exploração compacta: painel superior esquerdo enxuto (party 1-4, Vida/Estamina,
## ícones de Fome/Cansaço/Sanidade/Tocha e silhueta anatômica miniatura ao lado) +
## Hotbar inferior única centralizada com ícones quadrados de ação rápida.

signal integrante_selecionado(idx: int)
signal tratamento_anatomico(parte_id: String, resultado: Dictionary)
signal acao_hotbar(acao_id: String)

const CENA_ANATOMIA := preload("res://scenes/ui/anatomy_ui.tscn")

const CORES_BARRAS := {
    "hp": Color(0.680, 0.210, 0.210),
    "estamina": Color(0.760, 0.610, 0.250),
}

var _barras := {}
var _valores := {}
var _stat_icones := {}
var _stat_labels := {}
var _stat_caixas := {}
var _relogio: Label
var _clima_box: HBoxContainer
var _clima_icone: TextureRect
var _clima_nome: Label
var _local: Label
var _mov: Label
var _dificuldade: Label
var _alerta: Label
var _aviso_levelup: Label
var _aviso_aliado_cansado: Label
var _tempo := 0.0
var _anatomia: AnatomyUI
var _combate: Label
var _cerco: Label
var _durabilidade: Label
var _log_painel: PanelContainer
var _log_linhas: Array = []
var _log_textos: Array[String] = []
var _minimapa: Minimap
var _painel_esq: PanelContainer
var _painel_dir: PanelContainer
var _party_box: HBoxContainer
var _party_botoes: Array[Button] = []
var _hotbar_painel: PanelContainer
var _hotbar_botoes := {}
var _hotbar_badges := {}
var _modo_tutorial := false


func definir_modo_tutorial(ativo: bool) -> void:
    _modo_tutorial = ativo


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _montar()
    resized.connect(_ajustar_margens)
    _ajustar_margens()


func _process(delta: float) -> void:
    _tempo += delta
    if _alerta != null and _alerta.visible:
        _alerta.modulate.a = 0.62 + 0.38 * (0.5 + 0.5 * sin(_tempo * 5.0))
    if _aviso_levelup != null and _aviso_levelup.visible:
        _aviso_levelup.modulate.a = 0.72 + 0.28 * (0.5 + 0.5 * sin(_tempo * 4.5))
    if _aviso_aliado_cansado != null and _aviso_aliado_cansado.visible:
        _aviso_aliado_cansado.modulate.a = 0.68 + 0.32 * (0.5 + 0.5 * sin(_tempo * 4.2))
    if _combate != null and _combate.visible:
        _combate.modulate.a = 0.70 + 0.30 * (0.5 + 0.5 * sin(_tempo * 4.0))
    if _cerco != null and _cerco.visible:
        _cerco.modulate.a = 0.68 + 0.32 * (0.5 + 0.5 * sin(_tempo * 6.0))


func _montar() -> void:
    # --- PAINEL SUPERIOR ESQUERDO COMPACTO (~metade da largura antiga) ---
    var painel_esq := PanelContainer.new()
    painel_esq.name = "PainelSobrevivencia"
    painel_esq.custom_minimum_size = Vector2(236, 0)
    painel_esq.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    painel_esq.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.92))
    _painel_esq = painel_esq
    add_child(painel_esq)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 5)
    painel_esq.add_child(col)

    # Botões da Party (1 a 4)
    _party_box = HBoxContainer.new()
    _party_box.name = "PartyStrip"
    _party_box.add_theme_constant_override("separation", 3)
    _party_box.visible = false
    col.add_child(_party_box)
    for idx_m in PartyManager.MAX_PARTY:
        var bm := Button.new()
        bm.custom_minimum_size = Vector2(0, 24)
        bm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        bm.add_theme_font_size_override("font_size", 9)
        bm.clip_text = true
        bm.visible = false
        bm.pressed.connect(func() -> void: integrante_selecionado.emit(idx_m))
        _party_box.add_child(bm)
        _party_botoes.append(bm)

    # Corpo compacto: Esquerda (2 barras + ícones compactos) | Direita (boneco anatômico miniatura)
    var corpo_esq := HBoxContainer.new()
    corpo_esq.add_theme_constant_override("separation", 6)
    col.add_child(corpo_esq)

    var col_barras := VBoxContainer.new()
    col_barras.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    col_barras.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    col_barras.add_theme_constant_override("separation", 5)
    corpo_esq.add_child(col_barras)

    # Apenas 2 barras principais: Vida e Estamina
    for par in [["hp", "HP"], ["estamina", "EST"]]:
        var chave: String = par[0]
        var sigla: String = par[1]
        var vb_b := VBoxContainer.new()
        vb_b.add_theme_constant_override("separation", 1)
        col_barras.add_child(vb_b)

        var topo_b := HBoxContainer.new()
        vb_b.add_child(topo_b)
        var rot := ThemeFactory.rotulo(sigla, 9, ThemeFactory.COR_TEXTO_FRACO)
        rot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        topo_b.add_child(rot)
        var valor := ThemeFactory.rotulo("0/0", 9, ThemeFactory.COR_TEXTO)
        valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        topo_b.add_child(valor)
        _valores[chave] = valor

        var barra := ProgressBar.new()
        barra.show_percentage = false
        barra.custom_minimum_size = Vector2(126, 8)
        barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        barra.add_theme_stylebox_override("background", ThemeFactory.estilo_barra(Color(0.018, 0.018, 0.026)))
        barra.add_theme_stylebox_override("fill", ThemeFactory.estilo_barra(CORES_BARRAS[chave]))
        vb_b.add_child(barra)
        _barras[chave] = barra

    # Fome, Cansaço, Sanidade e Tocha como ícones pixel-art 16x16 com porcentagem lado a lado
    var icones_16 := gerar_icones_status()
    var linha_stats := HBoxContainer.new()
    linha_stats.name = "IconesSobrevivencia"
    linha_stats.add_theme_constant_override("separation", 4)
    col_barras.add_child(linha_stats)

    for st in [
        ["fome", Color("#d97724"), "Fome"],
        ["cansaco", Color("#8b6fd6"), "Cansaço"],
        ["sanidade", Color("#38b2ac"), "Sanidade"],
        ["tocha", Color("#f59e0b"), "Tocha"],
    ]:
        var sid: String = st[0]
        var cor_st: Color = st[1]
        var nome_st: String = st[2]
        var pill := PanelContainer.new()
        pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        pill.mouse_filter = Control.MOUSE_FILTER_STOP
        pill.tooltip_text = nome_st
        var est_p := StyleBoxFlat.new()
        est_p.bg_color = Color(0.030, 0.032, 0.042, 0.88)
        est_p.border_color = Color(0.24, 0.22, 0.19, 0.75)
        est_p.set_border_width_all(1)
        est_p.set_corner_radius_all(3)
        est_p.content_margin_left = 2
        est_p.content_margin_right = 2
        est_p.content_margin_top = 2
        est_p.content_margin_bottom = 2
        pill.add_theme_stylebox_override("panel", est_p)
        linha_stats.add_child(pill)
        _stat_caixas[sid] = pill

        var vb_st := VBoxContainer.new()
        vb_st.alignment = BoxContainer.ALIGNMENT_CENTER
        vb_st.add_theme_constant_override("separation", 1)
        vb_st.mouse_filter = Control.MOUSE_FILTER_IGNORE
        pill.add_child(vb_st)

        var ic_st := TextureRect.new()
        ic_st.texture = icones_16.get(sid)
        ic_st.custom_minimum_size = Vector2(16, 16)
        ic_st.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        ic_st.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        ic_st.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        ic_st.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        ic_st.mouse_filter = Control.MOUSE_FILTER_IGNORE
        vb_st.add_child(ic_st)
        _stat_icones[sid] = ic_st

        var lbl_st := ThemeFactory.rotulo("100%", 8, cor_st)
        lbl_st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        lbl_st.mouse_filter = Control.MOUSE_FILTER_IGNORE
        vb_st.add_child(lbl_st)
        _stat_labels[sid] = lbl_st

    # Boneco anatômico em versão miniatura ao lado das barras (detalhes completos no tooltip)
    _anatomia = CENA_ANATOMIA.instantiate() as AnatomyUI
    _anatomia.name = "AnatomyUI"
    _anatomia.configurar_miniatura(true)
    _anatomia.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    _anatomia.tratamento_aplicado.connect(func(parte_id: String, res: Dictionary) -> void:
        tratamento_anatomico.emit(parte_id, res)
    )
    corpo_esq.add_child(_anatomia)

    painel_esq.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 12)

    # --- PAINEL SUPERIOR DIREITO COMPACTO (Relógio & Movimento) ---
    var painel_dir := PanelContainer.new()
    painel_dir.name = "PainelRelogio"
    painel_dir.custom_minimum_size = Vector2(226, 0)
    painel_dir.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.90))
    _painel_dir = painel_dir
    add_child(painel_dir)

    var col_dir := VBoxContainer.new()
    col_dir.add_theme_constant_override("separation", 1)
    painel_dir.add_child(col_dir)

    var linha_relogio := HBoxContainer.new()
    linha_relogio.alignment = BoxContainer.ALIGNMENT_END
    linha_relogio.add_theme_constant_override("separation", 6)
    col_dir.add_child(linha_relogio)

    _clima_box = HBoxContainer.new()
    _clima_box.name = "IndicadorClima"
    _clima_box.add_theme_constant_override("separation", 3)
    _clima_box.visible = false
    linha_relogio.add_child(_clima_box)

    _clima_icone = TextureRect.new()
    _clima_icone.name = "IconeClima"
    _clima_icone.custom_minimum_size = Vector2(16, 16)
    _clima_icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _clima_icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _clima_icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _clima_icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    _clima_box.add_child(_clima_icone)

    _clima_nome = ThemeFactory.rotulo("", 9, Color(0.84, 0.90, 0.96))
    _clima_nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _clima_box.add_child(_clima_nome)

    _relogio = ThemeFactory.rotulo("Dia 1/7 - 00:00", 15, ThemeFactory.COR_DESTAQUE)
    _relogio.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    linha_relogio.add_child(_relogio)

    _local = ThemeFactory.rotulo("Andar 1: Cavernas dos Goblins", 10, ThemeFactory.COR_TEXTO)
    _local.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    col_dir.add_child(_local)

    var linha_mov_dif := HBoxContainer.new()
    linha_mov_dif.add_theme_constant_override("separation", 8)
    col_dir.add_child(linha_mov_dif)
    _dificuldade = ThemeFactory.rotulo("Fácil", 10, ThemeFactory.COR_TEXTO_FRACO)
    _dificuldade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    linha_mov_dif.add_child(_dificuldade)
    _mov = ThemeFactory.rotulo("Mov: 4/4m", 11, Color(0.840, 0.780, 0.560))
    _mov.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    linha_mov_dif.add_child(_mov)

    painel_dir.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    painel_dir.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)

    # --- AVISOS CENTRAIS TOPO ---
    var avisos := VBoxContainer.new()
    avisos.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 10)
    avisos.add_theme_constant_override("separation", 2)
    avisos.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(avisos)

    _alerta = ThemeFactory.titulo("EXAUSTÃO SEVERA", 13, ThemeFactory.COR_ALERTA, 3)
    _alerta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _alerta.visible = false
    avisos.add_child(_alerta)

    _aviso_levelup = ThemeFactory.titulo("", 12, Color(1.0, 0.86, 0.36), 3)
    _aviso_levelup.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _aviso_levelup.visible = false
    avisos.add_child(_aviso_levelup)

    _aviso_aliado_cansado = ThemeFactory.titulo("", 11, Color(0.95, 0.58, 0.30), 2)
    _aviso_aliado_cansado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _aviso_aliado_cansado.visible = false
    avisos.add_child(_aviso_aliado_cansado)

    _combate = ThemeFactory.titulo("EM COMBATE", 12, Color(0.860, 0.340, 0.300), 4)
    _combate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _combate.visible = false
    avisos.add_child(_combate)

    _cerco = ThemeFactory.titulo("FLANQUEADO!", 12, Color(0.900, 0.520, 0.300), 3)
    _cerco.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _cerco.visible = false
    avisos.add_child(_cerco)

    _durabilidade = ThemeFactory.titulo("", 11, Color(0.920, 0.800, 0.280), 2)
    _durabilidade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _durabilidade.visible = false
    avisos.add_child(_durabilidade)

    # --- LOG DISCRETO NO CANTO INFERIOR ESQUERDO ---
    _criar_log()

    # --- HOTBAR INFERIOR ÚNICA CENTRALIZADA (SEM TEXTO DE ATALHOS) ---
    _criar_hotbar()


func _criar_log() -> void:
    _log_painel = PanelContainer.new()
    _log_painel.name = "LogEventos"
    _log_painel.custom_minimum_size = Vector2(276, 0)
    _log_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _log_painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.74))
    _log_painel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 12)
    add_child(_log_painel)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 1)
    col.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _log_painel.add_child(col)
    for i in 3:
        var l := ThemeFactory.rotulo("", 9, Color(0.620, 0.595, 0.545))
        l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        l.custom_minimum_size = Vector2(0, 12)
        l.mouse_filter = Control.MOUSE_FILTER_IGNORE
        col.add_child(l)
        _log_linhas.append(l)
    _log_painel.visible = false


func botao_hotbar(id: String) -> Button:
    return _hotbar_botoes.get(id, null) as Button


func _criar_hotbar() -> void:
    _hotbar_painel = PanelContainer.new()
    _hotbar_painel.name = "HotbarInferior"
    _hotbar_painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.94))
    add_child(_hotbar_painel)

    var hb := HBoxContainer.new()
    hb.add_theme_constant_override("separation", 6)
    _hotbar_painel.add_child(hb)

    var botoes_cfg := [
        ["pocao", "Poção", "Q", "Beber Poção de Cura [Q] (fora de combate)", Color(0.46, 0.82, 0.52), false],
        ["giz", "Giz", "X", "Marcar pedra com Giz [X] (Shift+X alterna símbolo)", Color(0.86, 0.84, 0.78), false],
        ["acampar", "Acampar", "F", "Acampar / Descansar [F] — Acender Fogueira ou Dormir", Color(0.96, 0.64, 0.28), false],
        ["menu", "Menu", "I", "Menu Unificado [I / TAB] — Inventário, Essências, Anatomia e Mapa", Color(0.88, 0.76, 0.44), false],
        ["guia", "Guia", "?", "Guia Rápido — Sobrevivência, Combate, Essências e Paladar", Color(0.62, 0.82, 0.96), false],
        ["encerrar_turno", "Turno", "Espaço", "Encerrar Turno [Espaço]", Color(0.98, 0.84, 0.42), true],
    ]

    for cfg in botoes_cfg:
        var aid: String = cfg[0]
        var rotulo: String = cfg[1]
        var tecla: String = cfg[2]
        var dica: String = cfg[3]
        var cor: Color = cfg[4]
        var destaque: bool = cfg[5]

        var btn := Button.new()
        btn.name = "Btn_" + aid
        btn.text = ""
        btn.custom_minimum_size = Vector2(74, 58) if destaque else Vector2(58, 58)
        btn.tooltip_text = dica
        var fundo_n := Color(0.155, 0.115, 0.055, 0.96) if destaque else Color(0.048, 0.050, 0.064, 0.94)
        var borda_n := ThemeFactory.COR_DESTAQUE if destaque else Color(0.32, 0.28, 0.22, 0.92)
        btn.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(fundo_n, borda_n))
        btn.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.20, 0.16, 0.09, 0.98), ThemeFactory.COR_DESTAQUE))
        btn.add_theme_stylebox_override("pressed", ThemeFactory.estilo_botao(Color(0.12, 0.09, 0.05, 0.98), Color(1.0, 0.90, 0.56)))
        var acao_ref := aid
        btn.pressed.connect(func() -> void: acao_hotbar.emit(acao_ref))
        hb.add_child(btn)
        _hotbar_botoes[aid] = btn

        var vb := VBoxContainer.new()
        vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
        vb.alignment = BoxContainer.ALIGNMENT_CENTER
        vb.add_theme_constant_override("separation", 1)
        vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
        btn.add_child(vb)

        var topo_k := HBoxContainer.new()
        topo_k.mouse_filter = Control.MOUSE_FILTER_IGNORE
        vb.add_child(topo_k)

        var lbl_k := ThemeFactory.rotulo("[%s]" % tecla, 8, Color(0.92, 0.82, 0.54) if destaque else Color(0.68, 0.64, 0.56))
        lbl_k.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        lbl_k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        lbl_k.mouse_filter = Control.MOUSE_FILTER_IGNORE
        topo_k.add_child(lbl_k)

        var ic := TextureRect.new()
        ic.texture = _gerar_icone_hotbar(aid, cor)
        ic.custom_minimum_size = Vector2(22, 22)
        ic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
        ic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
        ic.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
        ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
        vb.add_child(ic)

        var lbl_b := ThemeFactory.rotulo(rotulo, 8, cor if destaque else ThemeFactory.COR_TEXTO)
        lbl_b.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        lbl_b.mouse_filter = Control.MOUSE_FILTER_IGNORE
        vb.add_child(lbl_b)
        _hotbar_badges[aid] = lbl_b

    _posicionar_hotbar()


func _posicionar_hotbar() -> void:
    if _hotbar_painel == null:
        return
    _hotbar_painel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 12)


func _ajustar_margens() -> void:
    var largura := get_viewport_rect().size.x
    if largura <= 1.0:
        largura = 1280.0
    if _painel_esq != null:
        _painel_esq.custom_minimum_size.x = minf(240.0, largura - 24.0)
        _painel_esq.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 12)
    if _painel_dir != null:
        _painel_dir.custom_minimum_size.x = minf(228.0, largura - 24.0)
        _painel_dir.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 12)
    if _log_painel != null:
        _log_painel.custom_minimum_size.x = minf(clampf(largura * 0.22, 220.0, 290.0), largura - 40.0)
        _log_painel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 12)
    _posicionar_hotbar()


func registrar_evento(texto: String) -> void:
    _log_textos.append(texto)
    while _log_textos.size() > 3:
        _log_textos.pop_front()
    for i in 3:
        if i < _log_textos.size():
            _log_linhas[i].text = _log_textos[i]
        else:
            _log_linhas[i].text = ""
    _log_painel.visible = true


func configurar_minimapa(mapa: Caverna, run) -> void:
    if run == null:
        return
    if _minimapa == null:
        _minimapa = Minimap.new()
        add_child(_minimapa)
    _minimapa.configurar(mapa)
    _minimapa.atualizar(run)


func alternar_minimapa() -> int:
    if _minimapa == null:
        return -1
    return _minimapa.alternar()


func definir_estado_minimapa(novo: int) -> void:
    if _minimapa != null:
        _minimapa.definir_estado(novo)


func estado_minimapa() -> int:
    return _minimapa.estado if _minimapa != null else 2


func atualizar(run) -> void:
    if run == null or run.player == null:
        return
    var p: PlayerCharacter = run.player
    var s: SurvivalState = run.survival

    _definir("hp", p.hp_atual, p.hp_maximo(), "%d/%d" % [roundi(p.hp_atual), roundi(p.hp_maximo())])
    _definir("estamina", p.estamina_atual, p.estamina_maxima(), "%d/%d" % [roundi(p.estamina_atual), roundi(p.estamina_maxima())])

    # Ícones 16x16: Fome, Cansaço, Sanidade e Tocha com tooltips detalhados de efeito atual
    var lbl_fome: Label = _stat_labels["fome"]
    var pct_fome := roundi(s.fome)
    lbl_fome.text = "%d%%" % pct_fome
    lbl_fome.add_theme_color_override("font_color", Color(0.95, 0.36, 0.30) if s.fome < 20.0 else Color("#f5a65b"))
    var ef_fome := "Fome crítica: -50% Estamina e perda de Vida" if s.fome < 20.0 else ("Fome moderada: alimente-se em breve" if s.fome < 50.0 else "Alimentado")
    (_stat_caixas["fome"] as Control).tooltip_text = "Fome: %d%% · %s" % [pct_fome, ef_fome]

    var lbl_can: Label = _stat_labels["cansaco"]
    var pct_can := roundi(s.cansaco)
    lbl_can.text = "%d%%" % pct_can
    lbl_can.add_theme_color_override("font_color", Color(0.95, 0.38, 0.32) if s.cansaco >= 75.0 else Color("#c4b2f7"))
    var ef_can := "Exaustão Severa: risco de desmaio" if s.em_exaustao_severa() else ("Fadiga crescente: considere acampar [F]" if s.cansaco >= 50.0 else "Fôlego estável")
    (_stat_caixas["cansaco"] as Control).tooltip_text = "Cansaço: %d%% · %s" % [pct_can, ef_can]

    var nome_san := s.nome_faixa_sanidade()
    var lbl_san: Label = _stat_labels["sanidade"]
    var pct_san := roundi(s.sanidade)
    lbl_san.text = "%d%%" % pct_san
    lbl_san.add_theme_color_override("font_color", s.cor_faixa_sanidade() if nome_san != "" else Color("#a7f3d0"))
    var ef_san := "Mente estável"
    match s.faixa_sanidade():
        1:
            ef_san = "Abalado (-10% precisão em partes pequenas)"
        2:
            ef_san = "Delírio (-20% precisão · risco de hesitar)"
        3:
            ef_san = "Colapso (-30% precisão · custo de fuga 2x)"
    (_stat_caixas["sanidade"] as Control).tooltip_text = "Sanidade: %d%% · %s" % [pct_san, ef_san]

    var em_luz_nat: bool = run.iluminado_naturalmente(run.posicao)
    var lbl_toc: Label = _stat_labels["tocha"]
    var pct_toc := roundi(s.tocha)
    lbl_toc.text = "%d%%" % pct_toc
    lbl_toc.add_theme_color_override("font_color", Color(0.72, 0.94, 0.78) if em_luz_nat else Color("#fef08a"))
    var ef_toc := "Luz Nat." if em_luz_nat else ("Apagada (breu · dreno dobrado de Sanidade)" if s.tocha <= 0.0 else ("Chama fraca" if s.tocha < 30.0 else "Chama ativa"))
    (_stat_caixas["tocha"] as Control).tooltip_text = "Tocha: %d%% · %s" % [pct_toc, ef_toc]

    _atualizar_party_strip(run)

    if _modo_tutorial:
        _relogio.text = "TUTORIAL · Sem limite"
        if _clima_box != null:
            _clima_box.visible = false
        _local.text = "Caverna de Treino"
        _mov.text = "Mov: Livre"
        _dificuldade.text = "Treinamento"
    else:
        _relogio.text = run.clock.texto_relogio()
        if _clima_box != null:
            if run.andar == 2:
                var fase: Dictionary = run.fase_dia_floresta()
                var fid := String(fase.get("id", "dia"))
                _clima_box.visible = true
                if _clima_icone != null:
                    _clima_icone.texture = FlorestaArt.icone_horario(fid)
                if _clima_nome != null:
                    _clima_nome.text = String(fase.get("nome", ""))
                    _clima_nome.add_theme_color_override("font_color", Color(fase.get("cor_hud", Color(0.92, 0.90, 0.78))))
            else:
                _clima_box.visible = false
        _local.text = "Andar %d: %s" % [run.andar, run.local_nome]
        _mov.text = "Mov: %d/%dm" % [run.metros_restantes, p.movimento_maximo_turno()]
        _dificuldade.text = run.nome_dificuldade()
    _alerta.visible = s.em_exaustao_severa()

    var prot: PlayerCharacter = run.protagonista()
    if _aviso_levelup != null:
        if prot != null and prot.pontos_atributo > 0:
            _aviso_levelup.text = "✦ LEVEL UP! +%d pts de atributo — abra a Ficha [I / TAB]" % prot.pontos_atributo
            _aviso_levelup.visible = true
        else:
            _aviso_levelup.visible = false

    if _aviso_aliado_cansado != null:
        # NPCs aliados são imunes a fome, sono/cansaço e paranoia.
        _aviso_aliado_cansado.visible = false

    if _anatomia != null:
        _anatomia.atualizar(p)

    # Atualiza badges vivos da Hotbar inferior
    if _hotbar_badges.has("pocao"):
        (_hotbar_badges["pocao"] as Label).text = "Poção x%d" % p.pocoes
        (_hotbar_botoes["pocao"] as Button).disabled = p.pocoes <= 0 or p.em_combate
    if _hotbar_badges.has("giz"):
        var estilo := clampi(int(run.giz_estilo), 0, run.NOMES_GIZ.size() - 1)
        (_hotbar_badges["giz"] as Label).text = "Giz %d" % run.giz_usos
        (_hotbar_botoes["giz"] as Button).tooltip_text = "Marcar pedra com Giz [X] (%d usos · símbolo: %s)" % [run.giz_usos, run.NOMES_GIZ[estilo]]
    if _hotbar_badges.has("menu"):
        var sobrec := p.sobrecarregado()
        var tem_pts := prot != null and prot.pontos_atributo > 0
        if sobrec:
            (_hotbar_badges["menu"] as Label).text = "PESO!"
            (_hotbar_badges["menu"] as Label).add_theme_color_override("font_color", Color(0.95, 0.40, 0.32))
        elif tem_pts:
            (_hotbar_badges["menu"] as Label).text = "UP! +%d" % prot.pontos_atributo
            (_hotbar_badges["menu"] as Label).add_theme_color_override("font_color", Color(1.0, 0.86, 0.36))
        else:
            (_hotbar_badges["menu"] as Label).text = "Menu"
            (_hotbar_badges["menu"] as Label).add_theme_color_override("font_color", ThemeFactory.COR_TEXTO)
        (_hotbar_botoes["menu"] as Button).tooltip_text = "Menu Unificado [I / TAB] · Essências %d/%d · Mochila %.1f/%d kg" % [
            p.essencias_preenchidas(), p.essencias_slots_max, p.peso_mochila(), roundi(p.capacidade_peso())
        ]

    _combate.visible = p.em_combate
    var estado_combate: CombatState = run.combate
    var adjacentes := 0
    if estado_combate != null:
        adjacentes = estado_combate.adjacentes
    _cerco.visible = adjacentes >= 2
    if adjacentes >= 3:
        _cerco.text = "CERCADO!"
        _cerco.add_theme_color_override("font_color", Color(0.920, 0.400, 0.320))
    elif adjacentes == 2:
        _cerco.text = "FLANQUEADO!"
        _cerco.add_theme_color_override("font_color", Color(0.900, 0.580, 0.320))
    if _durabilidade != null and p.inventario != null:
        var alerta_dur := p.inventario.pior_alerta_durabilidade()
        var nivel_dur := int(alerta_dur.get("nivel", 0))
        _durabilidade.visible = nivel_dur > 0
        if nivel_dur > 0:
            _durabilidade.text = String(alerta_dur.get("texto", ""))
            _durabilidade.add_theme_color_override("font_color", alerta_dur.get("cor", Color(0.92, 0.80, 0.28)))
    if _minimapa != null:
        _minimapa.atualizar(run)


func _definir(chave: String, valor: float, maximo: float, texto: String) -> void:
    var barra: ProgressBar = _barras[chave]
    barra.max_value = maxf(1.0, maximo)
    barra.value = clampf(valor, 0.0, maximo)
    _valores[chave].text = texto


func _atualizar_party_strip(run) -> void:
    if _party_box == null:
        return
    var grupo: Array[PlayerCharacter] = run.party()
    _party_box.visible = grupo.size() > 1
    if not _party_box.visible:
        return
    for i in _party_botoes.size():
        var b: Button = _party_botoes[i]
        if i >= grupo.size():
            b.visible = false
            continue
        var m: PlayerCharacter = grupo[i]
        b.visible = true
        var eh_prot: bool = m.eh_protagonista
        var ativo: bool = m == run.player
        var vivo: bool = m.esta_vivo()
        var hp_pct := roundi((m.hp_atual / maxf(1.0, m.hp_maximo())) * 100.0) if vivo else 0
        if eh_prot:
            b.text = "%d" % (i + 1) if vivo else "%d†" % (i + 1)
            b.disabled = not vivo
            b.tooltip_text = "[%d] %s (%s) · HP %d/%d (%d%%) · Líder" % [i + 1, m.nome, m.classe_base, roundi(m.hp_atual), roundi(m.hp_maximo()), hp_pct]
        else:
            b.text = "IA" if vivo else "IA†"
            b.disabled = true
            b.tooltip_text = "[IA] %s (%s) · HP %d/%d (%d%%) · Controlado por IA · Inventário privado · Imune a fome/sono/paranoia" % [
                m.nome, m.classe_base, roundi(m.hp_atual), roundi(m.hp_maximo()), hp_pct
            ]
        b.icon = CharacterArt.textura_classe(m.classe_id)
        b.expand_icon = true
        b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        var estilo_b: StyleBox
        if not vivo:
            estilo_b = ThemeFactory.estilo_botao(Color(0.08, 0.05, 0.05, 0.85), Color(0.32, 0.16, 0.16))
        elif ativo:
            estilo_b = ThemeFactory.estilo_botao(Color(0.18, 0.14, 0.07, 0.96), ThemeFactory.COR_DESTAQUE)
        else:
            estilo_b = ThemeFactory.estilo_botao(Color(0.06, 0.07, 0.09, 0.88), ThemeFactory.COR_BORDA)
        b.add_theme_stylebox_override("normal", estilo_b)
        b.add_theme_stylebox_override("disabled", estilo_b)


# ---------------------------------------------------------------- ícones pixel-art 16x16 com contorno #0d0d0d

static func gerar_icones_status() -> Dictionary:
    # Legenda: '.' transparente, 'K' contorno escuro (#0d0d0d), '1' cor principal, '2' brilho/detalhe, '3' osso/cabo
    var mapas := {
        "fome": [
            "................",
            "......KKKK......",
            ".....K1111K.....",
            "....K121111K....",
            "....K111111K....",
            "....K11111K.....",
            ".....K111K......",
            "......K3K.......",
            ".......K3K......",
            "........K33K....",
            "........K3K.....",
            ".........K......",
            "................",
            "................",
            "................",
            "................"
        ],
        "cansaco": [
            "................",
            "......KKKK......",
            "....KK111K......",
            "...K1211K.......",
            "..K1211K...KKK..",
            "..K111K.....K2K.",
            "..K111K....K2K..",
            "..K1111K..KKK...",
            "...K1111KK......",
            "....KK1111K.....",
            "......KKKK......",
            "................",
            "................",
            "................",
            "................",
            "................"
        ],
        "sanidade": [
            "................",
            "................",
            "....KKKKKKKK....",
            "..KK11111111KK..",
            ".K112222222211K.",
            "K1222KKKK22221K.",
            "K122K1111K2221K.",
            "K122K1221K2221K.",
            "K122K1111K2221K.",
            ".K122KKKK22211K.",
            "..KK11111111KK..",
            "....KKKKKKKK....",
            "................",
            "................",
            "................",
            "................"
        ],
        "tocha": [
            ".......KK.......",
            "......K22K......",
            ".....K2112K.....",
            ".....K1221K.....",
            "......K11K......",
            "......KKKK......",
            "......K33K......",
            "......K33K......",
            "......K33K......",
            "......K33K......",
            "......K33K......",
            ".......KK.......",
            "................",
            "................",
            "................",
            "................"
        ]
    }
    var paletas := {
        "fome": { "1": Color("#d97724"), "2": Color("#f5a65b"), "3": Color("#e8dec8") },
        "cansaco": { "1": Color("#8b6fd6"), "2": Color("#c4b2f7"), "3": Color("#ffffff") },
        "sanidade": { "1": Color("#38b2ac"), "2": Color("#a7f3d0"), "3": Color("#ffffff") },
        "tocha": { "1": Color("#f59e0b"), "2": Color("#fef08a"), "3": Color("#7c4a27") }
    }
    var resultado := {}
    for chave in mapas.keys():
        var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
        img.fill(Color(0, 0, 0, 0))
        var linhas: Array = mapas[chave]
        var pal: Dictionary = paletas[chave]
        for y in range(16):
            var linha_str: String = String(linhas[y])
            for x in range(16):
                var c: String = linha_str.substr(x, 1)
                if c == "K":
                    img.set_pixel(x, y, Color("#0d0d0d"))
                elif pal.has(c):
                    img.set_pixel(x, y, pal[c])
        resultado[chave] = ImageTexture.create_from_image(img)
    return resultado


static func _gerar_icone_hotbar(id: String, cor: Color) -> ImageTexture:
    var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    var claro := cor.lightened(0.30)
    var escuro := cor.darkened(0.35)
    match id:
        "pocao":
            # Frasco de poção
            for x in range(6, 10):
                img.set_pixel(x, 2, Color(0.76, 0.62, 0.42))
                img.set_pixel(x, 3, Color(0.84, 0.88, 0.92))
                img.set_pixel(x, 4, Color(0.84, 0.88, 0.92))
            for y in range(5, 13):
                var rx := 3 if (y == 5 or y == 12) else 4
                for x in range(8 - rx, 8 + rx):
                    img.set_pixel(x, y, escuro if y > 10 else cor)
            img.set_pixel(6, 7, claro)
            img.set_pixel(6, 8, claro)
        "giz":
            # Símbolo X de giz
            for i in range(3, 13):
                img.set_pixel(i, i, claro)
                img.set_pixel(mini(15, i + 1), i, cor)
                img.set_pixel(15 - i, i, claro)
                img.set_pixel(maxi(0, 14 - i), i, cor)
        "acampar":
            # Fogueira acesa
            for x in range(3, 13):
                img.set_pixel(x, 13, Color(0.46, 0.30, 0.16))
                img.set_pixel(x, 12, Color(0.56, 0.36, 0.18))
            for y in range(4, 12):
                var half := maxi(1, floori(float(y - 2) / 2.2))
                for x in range(8 - half, 8 + half):
                    img.set_pixel(x, y, cor)
            for y in range(7, 11):
                img.set_pixel(7, y, claro)
                img.set_pixel(8, y, claro)
        "menu":
            # Mochila / Grimório
            for y in range(4, 14):
                for x in range(3, 13):
                    img.set_pixel(x, y, escuro if (x == 3 or x == 12 or y == 13) else cor)
            for x in range(5, 11):
                img.set_pixel(x, 3, claro)
                img.set_pixel(x, 8, escuro)
            img.set_pixel(7, 9, claro)
            img.set_pixel(8, 9, claro)
        "guia":
            # Pergaminho / ponto de interrogação '?'
            for x in range(5, 11):
                img.set_pixel(x, 3, claro)
            img.set_pixel(5, 4, cor)
            img.set_pixel(10, 4, cor)
            img.set_pixel(10, 5, cor)
            img.set_pixel(9, 6, cor)
            img.set_pixel(8, 7, cor)
            img.set_pixel(7, 8, claro)
            img.set_pixel(7, 9, cor)
            img.set_pixel(7, 12, claro)
            img.set_pixel(8, 12, claro)
        "encerrar_turno":
            # Ampulheta / próximo turno
            for x in range(4, 12):
                img.set_pixel(x, 2, claro)
                img.set_pixel(x, 13, claro)
            for y in range(3, 8):
                var off := y - 2
                for x in range(3 + off, 13 - off):
                    img.set_pixel(x, y, cor)
            for y in range(8, 13):
                var off := 13 - y
                for x in range(3 + off, 13 - off):
                    img.set_pixel(x, y, claro if y >= 11 else escuro)
    return ImageTexture.create_from_image(img)

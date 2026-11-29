class_name GameHUD
extends Control
## HUD de jogo: barras de sobrevivência, party (até 4), relógio, local, movimento e dificuldade.

signal integrante_selecionado(idx: int)

const CORES_BARRAS := {
    "hp": Color(0.630, 0.200, 0.200),
    "estamina": Color(0.700, 0.580, 0.260),
    "fome": Color(0.660, 0.440, 0.200),
    "cansaco": Color(0.440, 0.360, 0.640),
    "sanidade": Color(0.280, 0.540, 0.540),
    "tocha": Color(0.850, 0.520, 0.200),
}

const LINHAS := [
    ["hp", "Vida"],
    ["estamina", "Estamina"],
    ["fome", "Fome"],
    ["cansaco", "Cansaço"],
    ["sanidade", "Sanidade"],
    ["tocha", "Tocha"],
]

var _barras := {}
var _valores := {}
var _relogio: Label
var _local: Label
var _mov: Label
var _dificuldade: Label
var _alerta: Label
var _tempo := 0.0
var _giz: Label
var _pocoes: Label
var _ferimentos: Label
var _membros: Label
var _ess_mochila: Label
var _combate: Label
var _cerco: Label
var _durabilidade: Label
var _log_painel: PanelContainer
var _log_linhas: Array = []
var _log_textos: Array[String] = []
var _minimapa: Minimap
var _rodape: VBoxContainer
var _linha_rodape: HBoxContainer
var _painel_esq: PanelContainer
var _painel_dir: PanelContainer
var _party_box: HBoxContainer
var _party_botoes: Array[Button] = []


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
    if _combate != null and _combate.visible:
        _combate.modulate.a = 0.70 + 0.30 * (0.5 + 0.5 * sin(_tempo * 4.0))
    if _cerco != null and _cerco.visible:
        _cerco.modulate.a = 0.68 + 0.32 * (0.5 + 0.5 * sin(_tempo * 6.0))


func _montar() -> void:
    var painel_esq := PanelContainer.new()
    painel_esq.name = "PainelSobrevivencia"
    painel_esq.custom_minimum_size = Vector2(360, 0)
    painel_esq.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    _painel_esq = painel_esq
    add_child(painel_esq)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 4)
    painel_esq.add_child(col)

    _party_box = HBoxContainer.new()
    _party_box.name = "PartyStrip"
    _party_box.add_theme_constant_override("separation", 4)
    _party_box.visible = false
    col.add_child(_party_box)
    for idx_m in PartyManager.MAX_PARTY:
        var bm := Button.new()
        bm.custom_minimum_size = Vector2(0, 24)
        bm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        bm.add_theme_font_size_override("font_size", 10)
        bm.clip_text = true
        bm.visible = false
        bm.pressed.connect(func() -> void: integrante_selecionado.emit(idx_m))
        _party_box.add_child(bm)
        _party_botoes.append(bm)

    for linha in LINHAS:
        var chave: String = linha[0]
        var nome: String = linha[1]
        var h := HBoxContainer.new()
        h.add_theme_constant_override("separation", 8)
        col.add_child(h)

        var rot := ThemeFactory.rotulo(nome.to_upper(), 11, ThemeFactory.COR_TEXTO_FRACO)
        rot.custom_minimum_size = Vector2(72, 0)
        rot.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        h.add_child(rot)

        var barra := ProgressBar.new()
        barra.show_percentage = false
        barra.custom_minimum_size = Vector2(150, 9)
        barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        barra.size_flags_vertical = Control.SIZE_SHRINK_CENTER
        barra.add_theme_stylebox_override("background", ThemeFactory.estilo_barra(Color(0.018, 0.018, 0.026)))
        barra.add_theme_stylebox_override("fill", ThemeFactory.estilo_barra(CORES_BARRAS[chave]))
        h.add_child(barra)
        _barras[chave] = barra

        var valor := ThemeFactory.rotulo("0", 11, ThemeFactory.COR_TEXTO)
        valor.custom_minimum_size = Vector2(106, 0)
        valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
        valor.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
        h.add_child(valor)
        _valores[chave] = valor

    col.add_child(HSeparator.new())
    var linha_giz := HBoxContainer.new()
    linha_giz.add_theme_constant_override("separation", 8)
    col.add_child(linha_giz)
    var rot_giz := ThemeFactory.rotulo("GIZ", 11, ThemeFactory.COR_TEXTO_FRACO)
    rot_giz.custom_minimum_size = Vector2(72, 0)
    linha_giz.add_child(rot_giz)
    _giz = ThemeFactory.rotulo("Giz: 30", 11, Color(0.820, 0.800, 0.740))
    _giz.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _giz.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    linha_giz.add_child(_giz)

    var linha_pocao := HBoxContainer.new()
    linha_pocao.add_theme_constant_override("separation", 8)
    col.add_child(linha_pocao)
    var rot_pocao := ThemeFactory.rotulo("POÇÕES", 11, ThemeFactory.COR_TEXTO_FRACO)
    rot_pocao.custom_minimum_size = Vector2(72, 0)
    linha_pocao.add_child(rot_pocao)
    _pocoes = ThemeFactory.rotulo("3  [Q]", 11, Color(0.640, 0.800, 0.600))
    _pocoes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _pocoes.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    linha_pocao.add_child(_pocoes)

    var linha_ferimentos := HBoxContainer.new()
    linha_ferimentos.add_theme_constant_override("separation", 8)
    col.add_child(linha_ferimentos)
    var rot_ferimentos := ThemeFactory.rotulo("FERIMENTOS", 11, ThemeFactory.COR_TEXTO_FRACO)
    rot_ferimentos.custom_minimum_size = Vector2(72, 0)
    linha_ferimentos.add_child(rot_ferimentos)
    _ferimentos = ThemeFactory.rotulo("Nenhum", 11, Color(0.700, 0.560, 0.480))
    _ferimentos.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _ferimentos.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    linha_ferimentos.add_child(_ferimentos)

    var linha_membros := HBoxContainer.new()
    linha_membros.add_theme_constant_override("separation", 8)
    col.add_child(linha_membros)
    var rot_membros := ThemeFactory.rotulo("MEMBROS", 11, ThemeFactory.COR_TEXTO_FRACO)
    rot_membros.custom_minimum_size = Vector2(72, 0)
    linha_membros.add_child(rot_membros)
    _membros = ThemeFactory.rotulo("Todos intactos", 10, Color(0.560, 0.700, 0.520))
    _membros.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _membros.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _membros.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    linha_membros.add_child(_membros)

    var linha_ess := HBoxContainer.new()
    linha_ess.add_theme_constant_override("separation", 8)
    col.add_child(linha_ess)
    var rot_ess := ThemeFactory.rotulo("ESSÊNCIAS", 11, ThemeFactory.COR_TEXTO_FRACO)
    rot_ess.custom_minimum_size = Vector2(72, 0)
    linha_ess.add_child(rot_ess)
    _ess_mochila = ThemeFactory.rotulo("0/5  ·  Mochila 0.0 kg", 10, Color(0.760, 0.680, 0.460))
    _ess_mochila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _ess_mochila.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    linha_ess.add_child(_ess_mochila)

    painel_esq.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 16)

    var painel_dir := PanelContainer.new()
    painel_dir.name = "PainelRelogio"
    painel_dir.custom_minimum_size = Vector2(310, 0)
    _painel_dir = painel_dir
    add_child(painel_dir)

    var col_dir := VBoxContainer.new()
    col_dir.add_theme_constant_override("separation", 2)
    painel_dir.add_child(col_dir)

    _relogio = ThemeFactory.rotulo("Dia 1/7 - 00:00", 19, ThemeFactory.COR_DESTAQUE)
    _relogio.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    col_dir.add_child(_relogio)

    _local = ThemeFactory.rotulo("Andar 1: Cavernas dos Goblins", 13, ThemeFactory.COR_TEXTO)
    _local.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    col_dir.add_child(_local)

    _mov = ThemeFactory.rotulo("Mov: 4/4m", 13, Color(0.760, 0.720, 0.560))
    _mov.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    col_dir.add_child(_mov)

    _dificuldade = ThemeFactory.rotulo("Fácil", 12, ThemeFactory.COR_TEXTO_FRACO)
    _dificuldade.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    col_dir.add_child(_dificuldade)

    painel_dir.grow_horizontal = Control.GROW_DIRECTION_BEGIN
    painel_dir.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)

    var avisos := VBoxContainer.new()
    avisos.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 12)
    avisos.add_theme_constant_override("separation", 2)
    avisos.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(avisos)

    _alerta = ThemeFactory.titulo("EXAUSTÃO SEVERA", 14, ThemeFactory.COR_ALERTA, 3)
    _alerta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _alerta.visible = false
    avisos.add_child(_alerta)

    _combate = ThemeFactory.titulo("EM COMBATE", 13, Color(0.860, 0.340, 0.300), 4)
    _combate.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _combate.visible = false
    avisos.add_child(_combate)

    _cerco = ThemeFactory.titulo("FLANQUEADO!", 13, Color(0.900, 0.520, 0.300), 3)
    _cerco.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _cerco.visible = false
    avisos.add_child(_cerco)

    _durabilidade = ThemeFactory.titulo("", 12, Color(0.920, 0.800, 0.280), 2)
    _durabilidade.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _durabilidade.visible = false
    avisos.add_child(_durabilidade)

    # Rodapé fixo: log no canto inferior esquerdo e atalhos ao lado.
    # Margens de 16px nunca são cortadas, em nenhuma resolução.
    _rodape = VBoxContainer.new()
    _rodape.name = "Rodape"
    _rodape.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    _rodape.offset_left = 16
    _rodape.offset_right = -16
    _rodape.offset_top = -148
    _rodape.offset_bottom = -16
    _rodape.alignment = BoxContainer.ALIGNMENT_END
    _rodape.add_theme_constant_override("separation", 5)
    _rodape.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(_rodape)

    _linha_rodape = HBoxContainer.new()
    _linha_rodape.name = "LinhaInferior"
    _linha_rodape.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _linha_rodape.add_theme_constant_override("separation", 14)
    _linha_rodape.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _rodape.add_child(_linha_rodape)

    _criar_log()

    var dicas := ThemeFactory.rotulo(
        "WASD / setas  mover · atacar   ·   Espaço  encerrar turno   ·   R  dormir   ·   F  fogueira   ·   C  ficha\n" +
        "Q  poção (fora de combate)   ·   G  giz (Shift troca)   ·   E  interagir / desarmar   ·   M  mapa   ·   H  prece\nI  inventário   ·   B  largar mochila   ·   1-6  ações em combate",
        9,
        Color(0.470, 0.450, 0.410)
    )
    dicas.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    dicas.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
    dicas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    dicas.size_flags_vertical = Control.SIZE_SHRINK_END
    dicas.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _linha_rodape.add_child(dicas)


func _criar_log() -> void:
    _log_painel = PanelContainer.new()
    _log_painel.name = "LogEventos"
    _log_painel.custom_minimum_size = Vector2(330, 0)
    _log_painel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
    _log_painel.size_flags_vertical = Control.SIZE_SHRINK_END
    _log_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _log_painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.78))
    _linha_rodape.add_child(_log_painel)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 1)
    _log_painel.add_child(col)
    for i in 3:
        var l := ThemeFactory.rotulo("", 10, Color(0.560, 0.535, 0.495))
        l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        l.custom_minimum_size = Vector2(0, 13)
        col.add_child(l)
        _log_linhas.append(l)
    _log_painel.visible = false


func _ajustar_margens() -> void:
    var largura := get_viewport_rect().size.x
    if largura <= 1.0:
        largura = 1280.0
    if _painel_esq != null:
        _painel_esq.custom_minimum_size.x = minf(clampf(largura * 0.32, 280.0, 372.0), largura - 32.0)
        _painel_esq.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 16)
    if _painel_dir != null:
        _painel_dir.custom_minimum_size.x = minf(clampf(largura * 0.26, 260.0, 330.0), largura - 32.0)
        _painel_dir.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
    if _log_painel != null:
        _log_painel.custom_minimum_size.x = minf(clampf(largura * 0.26, 230.0, 340.0), largura - 40.0)
    if _rodape != null:
        _rodape.offset_left = 16
        _rodape.offset_right = -16
        _rodape.offset_bottom = -16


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
    _definir("fome", s.fome, 100.0, "%.1f%%" % s.fome)
    _definir("cansaco", s.cansaco, 100.0, "%.1f%%" % s.cansaco)
    var nome_san := s.nome_faixa_sanidade()
    var txt_san := "%.0f%% %s" % [s.sanidade, nome_san] if nome_san != "" else "%.1f%%" % s.sanidade
    _definir("sanidade", s.sanidade, 100.0, txt_san)
    (_valores["sanidade"] as Label).add_theme_color_override("font_color", s.cor_faixa_sanidade() if nome_san != "" else ThemeFactory.COR_TEXTO)
    var em_luz_nat: bool = run.iluminado_naturalmente(run.posicao)
    var txt_tocha := "%.0f%% · Luz Nat." % s.tocha if em_luz_nat else "%.1f%%" % s.tocha
    _definir("tocha", s.tocha, 100.0, txt_tocha)
    (_valores["tocha"] as Label).add_theme_color_override("font_color", Color(0.76, 0.92, 0.80) if em_luz_nat else ThemeFactory.COR_TEXTO)

    _atualizar_party_strip(run)

    _relogio.text = run.clock.texto_relogio()
    _local.text = "Andar %d: %s" % [run.andar, run.local_nome]
    _mov.text = "Mov: %d/%dm" % [run.metros_restantes, p.movimento_maximo_turno()]
    _dificuldade.text = run.nome_dificuldade()
    _alerta.visible = s.em_exaustao_severa()

    var estilo := clampi(int(run.giz_estilo), 0, run.NOMES_GIZ.size() - 1)
    _giz.text = "Giz: %d  [%s]" % [run.giz_usos, run.NOMES_GIZ[estilo]]
    _pocoes.text = "%d  [Q]" % p.pocoes
    _ferimentos.text = p.ferimentos_texto()
    _membros.text = p.membros_texto()
    _membros.add_theme_color_override("font_color", Color(0.560, 0.700, 0.520) if p.membros_perdidos() == 0 else Color(0.930, 0.330, 0.280))
    var texto_ess := "%d/%d  ·  Mochila %.1f/%d kg" % [p.essencias_preenchidas(), p.essencias_slots_max, p.peso_mochila(), roundi(p.capacidade_peso())]
    if p.sobrecarregado():
        texto_ess += "  ·  SOBRECARREGADO"
    _ess_mochila.text = texto_ess
    _ess_mochila.add_theme_color_override("font_color", Color(0.930, 0.430, 0.320) if p.sobrecarregado() else Color(0.760, 0.680, 0.460))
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
        var ativo: bool = m == run.player
        var vivo: bool = m.esta_vivo()
        var hp_pct := roundi((m.hp_atual / maxf(1.0, m.hp_maximo())) * 100.0) if vivo else 0
        b.text = "%d:%s %d%%" % [i + 1, m.nome.left(7), hp_pct] if vivo else "%d:%s †" % [i + 1, m.nome.left(6)]
        b.icon = CharacterArt.textura_classe(m.classe_id)
        b.expand_icon = true
        b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        b.disabled = not vivo
        b.tooltip_text = "%s (%s) · HP %d/%d" % [m.nome, m.classe_base, roundi(m.hp_atual), roundi(m.hp_maximo())]
        if not vivo:
            b.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.08, 0.05, 0.05, 0.85), Color(0.32, 0.16, 0.16)))
        elif ativo:
            b.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.18, 0.14, 0.07, 0.96), ThemeFactory.COR_DESTAQUE))
        else:
            b.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.06, 0.07, 0.09, 0.88), ThemeFactory.COR_BORDA))

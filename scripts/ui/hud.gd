class_name GameHUD
extends Control
## HUD de jogo: barras de sobrevivência, relógio, local, movimento e dificuldade.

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
var _combate: Label
var _cerco: Label
var _log_painel: PanelContainer
var _log_linhas: Array = []
var _log_textos: Array[String] = []
var _minimapa: Minimap


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _montar()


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
    painel_esq.custom_minimum_size = Vector2(352, 0)
    add_child(painel_esq)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 4)
    painel_esq.add_child(col)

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
        valor.custom_minimum_size = Vector2(76, 0)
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

    painel_esq.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 16)

    var painel_dir := PanelContainer.new()
    painel_dir.name = "PainelRelogio"
    painel_dir.custom_minimum_size = Vector2(310, 0)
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

    var rodape := VBoxContainer.new()
    rodape.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    rodape.offset_left = 16
    rodape.offset_right = -16
    rodape.offset_top = 210
    rodape.offset_bottom = -12
    rodape.alignment = BoxContainer.ALIGNMENT_END
    rodape.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(rodape)

    var centro := CenterContainer.new()
    centro.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
    rodape.add_child(centro)

    var dica := PanelContainer.new()
    dica.name = "Dica"
    dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
    centro.add_child(dica)
    var col_dica := VBoxContainer.new()
    col_dica.add_theme_constant_override("separation", 1)
    dica.add_child(col_dica)
    var texto_dica := ThemeFactory.rotulo(
        "WASD / Setas  mover   ·   Espaço  encerrar turno   ·   R  dormir   ·   C  ficha   ·   Q  poção   ·   Esc  menu",
        11,
        ThemeFactory.COR_TEXTO_FRACO
    )
    col_dica.add_child(texto_dica)
    var texto_dica2 := ThemeFactory.rotulo(
        "G  giz (Shift troca)   ·   E  portal / fenda / desarmar   ·   M  minimapa   ·   Clique  ataque à distância   ·   H  prece",
        10,
        Color(0.430, 0.415, 0.390)
    )
    texto_dica2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col_dica.add_child(texto_dica2)

    _criar_log()


func _criar_log() -> void:
    _log_painel = PanelContainer.new()
    _log_painel.name = "LogEventos"
    _log_painel.custom_minimum_size = Vector2(430, 0)
    _log_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _log_painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.78))
    add_child(_log_painel)
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 1)
    _log_painel.add_child(col)
    for i in 3:
        var l := ThemeFactory.rotulo("", 10, Color(0.560, 0.535, 0.495))
        l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        col.add_child(l)
        _log_linhas.append(l)
    _log_painel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 16)
    _log_painel.offset_top -= 50
    _log_painel.offset_bottom -= 50
    _log_painel.visible = false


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
    if run == null or not run.eh_rastreador():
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


func atualizar(run) -> void:
    if run == null or run.player == null:
        return
    var p: PlayerCharacter = run.player
    var s: SurvivalState = run.survival

    _definir("hp", p.hp_atual, p.hp_maximo(), "%d/%d" % [roundi(p.hp_atual), roundi(p.hp_maximo())])
    _definir("estamina", p.estamina_atual, p.estamina_maxima(), "%d/%d" % [roundi(p.estamina_atual), roundi(p.estamina_maxima())])
    _definir("fome", s.fome, 100.0, "%.1f%%" % s.fome)
    _definir("cansaco", s.cansaco, 100.0, "%.1f%%" % s.cansaco)
    _definir("sanidade", s.sanidade, 100.0, "%.1f%%" % s.sanidade)
    _definir("tocha", s.tocha, 100.0, "%.1f%%" % s.tocha)

    _relogio.text = run.clock.texto_relogio()
    _local.text = "Andar %d: %s" % [run.andar, run.local_nome]
    _mov.text = "Mov: %d/%dm" % [run.metros_restantes, p.movimento_maximo_turno()]
    _dificuldade.text = run.nome_dificuldade()
    _alerta.visible = s.em_exaustao_severa()

    var estilo := clampi(int(run.giz_estilo), 0, run.NOMES_GIZ.size() - 1)
    _giz.text = "Giz: %d  [%s]" % [run.giz_usos, run.NOMES_GIZ[estilo]]
    _pocoes.text = "%d  [Q]" % p.pocoes
    _ferimentos.text = p.ferimentos_texto()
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
    if _minimapa != null:
        _minimapa.atualizar(run)


func _definir(chave: String, valor: float, maximo: float, texto: String) -> void:
    var barra: ProgressBar = _barras[chave]
    barra.max_value = maxf(1.0, maximo)
    barra.value = clampf(valor, 0.0, maximo)
    _valores[chave].text = texto

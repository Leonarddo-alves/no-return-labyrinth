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


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    _montar()


func _process(delta: float) -> void:
    _tempo += delta
    if _alerta != null and _alerta.visible:
        _alerta.modulate.a = 0.62 + 0.38 * (0.5 + 0.5 * sin(_tempo * 5.0))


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

    _alerta = ThemeFactory.titulo("EXAUSTÃO SEVERA", 14, ThemeFactory.COR_ALERTA, 3)
    _alerta.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 14)
    _alerta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _alerta.visible = false
    add_child(_alerta)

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
    var texto_dica := ThemeFactory.rotulo(
        "WASD / Setas  mover    ·    Espaço  encerrar turno    ·    R  dormir no chão    ·    C  ficha    ·    Esc  menu",
        11,
        ThemeFactory.COR_TEXTO_FRACO
    )
    dica.add_child(texto_dica)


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


func _definir(chave: String, valor: float, maximo: float, texto: String) -> void:
    var barra: ProgressBar = _barras[chave]
    barra.max_value = maxf(1.0, maximo)
    barra.value = clampf(valor, 0.0, maximo)
    _valores[chave].text = texto

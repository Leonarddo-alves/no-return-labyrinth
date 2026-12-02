class_name EssencePanel
extends Control
## Painel rapido de uma Essencia flutuante: absorver ou guardar no frasco.

signal absorver(orbe: Dictionary)
signal guardar(orbe: Dictionary)
signal fechado

var _run
var _orbe: Dictionary = {}
var _icone: TextureRect
var _nome: Label
var _rank: Label
var _info: Label
var _aviso: Label
var _botao_absorver: Button
var _botao_guardar: Button


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    visible = false
    _montar()


func _montar() -> void:
    var fundo := ColorRect.new()
    fundo.color = Color(0.006, 0.006, 0.010, 0.80)
    fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(fundo)

    var centro := CenterContainer.new()
    centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(centro)

    var painel := PanelContainer.new()
    painel.custom_minimum_size = Vector2(540, 0)
    painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.97))
    centro.add_child(painel)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 8)
    painel.add_child(col)

    var tit := ThemeFactory.titulo("ESSÊNCIA FLUTUANTE", 13, ThemeFactory.COR_TEXTO_FRACO, 3)
    tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(tit)

    _icone = TextureRect.new()
    _icone.custom_minimum_size = Vector2(56, 68)
    _icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _icone.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    col.add_child(_icone)

    _nome = ThemeFactory.rotulo("", 21, ThemeFactory.COR_DESTAQUE)
    _nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    col.add_child(_nome)

    _rank = ThemeFactory.rotulo("", 12, ThemeFactory.COR_TEXTO_FRACO)
    _rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(_rank)

    col.add_child(HSeparator.new())

    _info = ThemeFactory.rotulo("", 12, ThemeFactory.COR_TEXTO)
    _info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _info.custom_minimum_size = Vector2(500, 0)
    col.add_child(_info)

    _aviso = ThemeFactory.rotulo("", 11, Color(0.700, 0.620, 0.470))
    _aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    col.add_child(_aviso)

    col.add_child(HSeparator.new())

    var linha := HBoxContainer.new()
    linha.add_theme_constant_override("separation", 8)
    col.add_child(linha)

    _botao_absorver = Button.new()
    _botao_absorver.text = "ABSORVER ESSÊNCIA"
    _botao_absorver.custom_minimum_size = Vector2(0, 40)
    _botao_absorver.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _botao_absorver.add_theme_font_size_override("font_size", 12)
    _botao_absorver.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.105, 0.086, 0.055), ThemeFactory.COR_SELECAO))
    _botao_absorver.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.150, 0.122, 0.078), ThemeFactory.COR_DESTAQUE))
    _botao_absorver.pressed.connect(_ao_absorver)
    linha.add_child(_botao_absorver)

    _botao_guardar = Button.new()
    _botao_guardar.text = "GUARDAR NO FRASCO"
    _botao_guardar.custom_minimum_size = Vector2(0, 40)
    _botao_guardar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _botao_guardar.add_theme_font_size_override("font_size", 12)
    _botao_guardar.pressed.connect(_ao_guardar)
    linha.add_child(_botao_guardar)

    var depois := Button.new()
    depois.text = "Deixar para depois"
    depois.flat = true
    depois.custom_minimum_size = Vector2(160, 40)
    depois.add_theme_font_size_override("font_size", 11)
    depois.add_theme_color_override("font_color", ThemeFactory.COR_TEXTO_FRACO)
    depois.pressed.connect(fechar)
    linha.add_child(depois)


func _input(evento: InputEvent) -> void:
    if not visible:
        return
    if evento.is_action_pressed("ui_cancel"):
        fechar()
        get_viewport().set_input_as_handled()


func abrir(run, orbe: Dictionary) -> void:
    _run = run
    _orbe = orbe
    if _run == null or _run.player == null or _orbe.is_empty():
        return
    var p: PlayerCharacter = _run.player
    var id := String(_orbe.get("id", ""))
    var rank := EssenciaDB.rank(id)
    if _icone != null:
        _icone.texture = EssenceDrop.textura_raridade(EssenceDrop.raridade_por_essencia(id))
    _nome.text = EssenciaDB.nome(id)
    _nome.add_theme_color_override("font_color", EssenciaDB.cor_rank(id))
    var mins := maxi(0, int(_run.minutos_orbe(_orbe)))
    _rank.text = "[%s]  ·  flutuando sobre o cadáver (%dm restantes)" % [rank, mins]
    _rank.add_theme_color_override("font_color", EssenciaDB.cor_rank(id))
    if p.conhece_essencia(id):
        var extra := "\n" + EssenciaDB.extracao_texto(id, p)
        _info.text = EssenciaDB.efeitos_texto(id) + extra
    else:
        _info.text = "%s [%s] — Efeitos: ???\nEssa Essência é inédita para você. Os efeitos reais só aparecem na Ficha (C) depois de absorver." % [EssenciaDB.nome(id), rank]
    var bonus := EssenciaDB.resumo_bonus(id)
    if p.conhece_essencia(id) and bonus != "":
        _aviso.text = "Absorver não tem rejeição: %s. O slot fica selado para sempre.\nVocê tem %d de %d slots livres." % [
            bonus, p.slots_livres(), p.essencias_slots_max,
        ]
    else:
        _aviso.text = "Absorver não tem rejeição: os efeitos ficam ocultos até a absorção. O slot fica selado para sempre.\nVocê tem %d de %d slots livres." % [
            p.slots_livres(), p.essencias_slots_max,
        ]
    _botao_guardar.disabled = true
    _botao_guardar.tooltip_text = "Essências só podem ser absorvidas diretamente nos 5 slots."
    visible = true
    modulate.a = 0.0
    var tw := create_tween()
    tw.tween_property(self, "modulate:a", 1.0, 0.18)


func fechar() -> void:
    visible = false
    _orbe = {}
    fechado.emit()


func _ao_absorver() -> void:
    if _orbe.is_empty():
        return
    var orbe := _orbe
    visible = false
    absorver.emit(orbe)


func _ao_guardar() -> void:
    if _orbe.is_empty():
        return
    var orbe := _orbe
    visible = false
    guardar.emit(orbe)


func botao_absorver() -> Button:
    return _botao_absorver

class_name EndScreen
extends Control
## Tela de resumo: Puxão do Portal (fim do 7º dia) ou derrota.

signal reiniciar
signal voltar_menu

var _titulo: Label
var _corpo: Label
var _resumo: Label
var _botao: Button
var _morte := false


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    visible = false
    _montar()


func _montar() -> void:
    var fundo := ColorRect.new()
    fundo.color = Color(0.012, 0.012, 0.018, 0.985)
    fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(fundo)

    var centro := CenterContainer.new()
    centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(centro)

    var painel := PanelContainer.new()
    painel.custom_minimum_size = Vector2(660, 0)
    painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(ThemeFactory.COR_PAINEL, ThemeFactory.COR_BORDA_CLARA))
    centro.add_child(painel)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 14)
    painel.add_child(col)

    _titulo = ThemeFactory.titulo("FIM DO 7º DIA", 26, ThemeFactory.COR_DESTAQUE, 6)
    _titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(_titulo)

    col.add_child(HSeparator.new())

    _corpo = ThemeFactory.rotulo("", 16, ThemeFactory.COR_TEXTO)
    _corpo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _corpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _corpo.custom_minimum_size = Vector2(600, 0)
    col.add_child(_corpo)

    _resumo = ThemeFactory.rotulo("", 12, ThemeFactory.COR_TEXTO_FRACO)
    _resumo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(_resumo)

    var espaco := Control.new()
    espaco.custom_minimum_size = Vector2(0, 6)
    col.add_child(espaco)

    _botao = Button.new()
    _botao.text = "REINICIAR O TESTE"
    _botao.custom_minimum_size = Vector2(320, 50)
    _botao.add_theme_font_size_override("font_size", 15)
    _botao.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    _botao.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.115, 0.098, 0.070), ThemeFactory.COR_SELECAO))
    _botao.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.160, 0.135, 0.095), ThemeFactory.COR_DESTAQUE))
    _botao.pressed.connect(_ao_pressionar)
    col.add_child(_botao)

    var menu := Button.new()
    menu.text = "Voltar ao menu"
    menu.custom_minimum_size = Vector2(200, 32)
    menu.flat = true
    menu.add_theme_font_size_override("font_size", 12)
    menu.add_theme_color_override("font_color", ThemeFactory.COR_TEXTO_FRACO)
    menu.add_theme_color_override("font_hover_color", ThemeFactory.COR_TEXTO)
    menu.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    menu.pressed.connect(func(): voltar_menu.emit())
    col.add_child(menu)


func mostrar_puxao(run) -> void:
    _morte = false
    _titulo.text = "FIM DO 7º DIA"
    _titulo.add_theme_color_override("font_color", ThemeFactory.COR_DESTAQUE)
    _corpo.text = "Fim do 7º Dia — O Portal puxou você de volta à superfície."
    _resumo.text = _resumo_run(run)
    _botao.text = "REINICIAR O TESTE"
    _abrir()


func mostrar_derrota(run) -> void:
    _morte = true
    _titulo.text = "A ESCURIDÃO VENCEU"
    _titulo.add_theme_color_override("font_color", ThemeFactory.COR_ALERTA)
    _corpo.text = "Sua vida se apagou antes de o portal se abrir."
    _resumo.text = _resumo_run(run)
    _botao.text = "NOVA TENTATIVA"
    _abrir()


func mostrar_morte(run) -> void:
    _morte = true
    _titulo.text = "VOCÊ MORREU"
    _titulo.add_theme_color_override("font_color", ThemeFactory.COR_ALERTA)
    _corpo.text = "Sua vida se apagou nas Cavernas dos Goblins. O labirinto não devolve os seus."
    var mutacoes := 0
    var classe := "—"
    var dificuldade := "—"
    var dia := 1
    var membros := "Todos intactos"
    if run != null and run.player != null:
        mutacoes = mini(5, run.player.bestiario_abatidos.size())
        classe = run.player.classe_base
        dificuldade = run.nome_dificuldade()
        dia = run.clock.dia()
        membros = run.player.membros_texto()
    _resumo.text = "Dificuldade: %s  ·  Classe: %s\nDia alcançado: %d de 7  ·  Mutações de Goblin registradas: %d/5\n%s" % [dificuldade, classe, dia, mutacoes, membros]
    _botao.text = "NOVA TENTATIVA"
    _abrir()


func _ao_pressionar() -> void:
    if _morte:
        voltar_menu.emit()
    else:
        reiniciar.emit()


func _abrir() -> void:
    visible = true
    modulate.a = 0.0
    var tw := create_tween()
    tw.tween_property(self, "modulate:a", 1.0, 0.6)


func _resumo_run(run) -> String:
    if run == null or run.player == null:
        return ""
    var p: PlayerCharacter = run.player
    var linhas := [
        "%s  ·  %s" % [p.classe_base, run.nome_dificuldade()],
        "Turnos vividos: %d  ·  Dias: %d  ·  Passos: %d" % [run.clock.turno, run.clock.dia(), run.passos_totais],
        "Vida: %d/%d  ·  Fome: %d%%  ·  Sanidade: %d%%" % [
            roundi(p.hp_atual), roundi(p.hp_maximo()), roundi(run.survival.fome), roundi(run.survival.sanidade)
        ],
        "Membros: %s" % p.membros_texto(),
        "Desmaios: %d  ·  Descansos: %d" % [run.desmaios, run.descansos],
    ]
    return "\n".join(linhas)

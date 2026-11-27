class_name TransitionScreen
extends Control
## Tela provisória dos portais: Andar 2/3 ou Sala Secreta da Fenda (em desenvolvimento).

signal continuar
signal reiniciar

var _titulo: Label
var _corpo: Label
var _detalhe: Label
var _botao_continuar: Button


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    visible = false
    _montar()


func _montar() -> void:
    var fundo := ColorRect.new()
    fundo.color = Color(0.008, 0.008, 0.012, 0.985)
    fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(fundo)

    var centro := CenterContainer.new()
    centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(centro)

    var painel := PanelContainer.new()
    painel.custom_minimum_size = Vector2(700, 0)
    painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.97))
    centro.add_child(painel)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 16)
    painel.add_child(col)

    _titulo = ThemeFactory.titulo("", 24, ThemeFactory.COR_DESTAQUE, 5)
    _titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(_titulo)

    col.add_child(HSeparator.new())

    _corpo = ThemeFactory.rotulo("", 16, ThemeFactory.COR_TEXTO)
    _corpo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _corpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _corpo.custom_minimum_size = Vector2(640, 0)
    col.add_child(_corpo)

    _detalhe = ThemeFactory.rotulo("", 12, ThemeFactory.COR_TEXTO_FRACO)
    _detalhe.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(_detalhe)

    var espaco := Control.new()
    espaco.custom_minimum_size = Vector2(0, 4)
    col.add_child(espaco)

    _botao_continuar = Button.new()
    _botao_continuar.text = "CONTINUAR EXPLORANDO O ANDAR 1"
    _botao_continuar.custom_minimum_size = Vector2(420, 46)
    _botao_continuar.add_theme_font_size_override("font_size", 14)
    _botao_continuar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    _botao_continuar.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.115, 0.098, 0.070), ThemeFactory.COR_SELECAO))
    _botao_continuar.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.160, 0.135, 0.095), ThemeFactory.COR_DESTAQUE))
    _botao_continuar.pressed.connect(func(): continuar.emit())
    col.add_child(_botao_continuar)

    var botao_reiniciar := Button.new()
    botao_reiniciar.text = "Reiniciar o Andar 1"
    botao_reiniciar.flat = true
    botao_reiniciar.custom_minimum_size = Vector2(220, 32)
    botao_reiniciar.add_theme_font_size_override("font_size", 12)
    botao_reiniciar.add_theme_color_override("font_color", ThemeFactory.COR_TEXTO_FRACO)
    botao_reiniciar.add_theme_color_override("font_hover_color", ThemeFactory.COR_TEXTO)
    botao_reiniciar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    botao_reiniciar.pressed.connect(func(): reiniciar.emit())
    col.add_child(botao_reiniciar)


func mostrar(titulo: String, corpo: String, detalhe := "", cor_titulo := ThemeFactory.COR_DESTAQUE) -> void:
    _titulo.text = titulo
    _titulo.add_theme_color_override("font_color", cor_titulo)
    _corpo.text = corpo
    _detalhe.text = detalhe
    visible = true
    modulate.a = 0.0
    var tw := create_tween()
    tw.tween_property(self, "modulate:a", 1.0, 0.35)
    _botao_continuar.grab_focus()


func fechar() -> void:
    visible = false

class_name DialogModal
extends Control
## Caixa de confirmação sombria, usada pelos portais.

signal confirmado
signal cancelado

var _titulo: Label
var _corpo: Label
var _botao_ok: Button
var _botao_cancelar: Button


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    visible = false
    _montar()


func _montar() -> void:
    var fundo := ColorRect.new()
    fundo.color = Color(0.004, 0.004, 0.008, 0.72)
    fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(fundo)

    var centro := CenterContainer.new()
    centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(centro)

    var painel := PanelContainer.new()
    painel.custom_minimum_size = Vector2(620, 0)
    painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.97))
    centro.add_child(painel)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 14)
    painel.add_child(col)

    _titulo = ThemeFactory.titulo("", 20, ThemeFactory.COR_DESTAQUE, 4)
    _titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(_titulo)

    col.add_child(HSeparator.new())

    _corpo = ThemeFactory.rotulo("", 14, ThemeFactory.COR_TEXTO)
    _corpo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _corpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    _corpo.custom_minimum_size = Vector2(560, 0)
    col.add_child(_corpo)

    var linha := HBoxContainer.new()
    linha.add_theme_constant_override("separation", 16)
    linha.alignment = BoxContainer.ALIGNMENT_CENTER
    col.add_child(linha)

    _botao_ok = Button.new()
    _botao_ok.text = "Entrar"
    _botao_ok.custom_minimum_size = Vector2(220, 42)
    _botao_ok.add_theme_font_size_override("font_size", 14)
    _botao_ok.pressed.connect(func(): confirmado.emit())
    linha.add_child(_botao_ok)

    _botao_cancelar = Button.new()
    _botao_cancelar.text = "Cancelar"
    _botao_cancelar.custom_minimum_size = Vector2(160, 42)
    _botao_cancelar.add_theme_font_size_override("font_size", 13)
    _botao_cancelar.pressed.connect(func(): cancelado.emit())
    linha.add_child(_botao_cancelar)


func mostrar(titulo: String, corpo: String, texto_ok := "Entrar") -> void:
    _titulo.text = titulo
    _corpo.text = corpo
    _botao_ok.text = texto_ok
    visible = true
    modulate.a = 0.0
    var tw := create_tween()
    tw.tween_property(self, "modulate:a", 1.0, 0.18)
    _botao_ok.grab_focus()


func fechar() -> void:
    if not visible:
        return
    visible = false

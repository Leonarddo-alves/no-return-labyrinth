class_name PoiModal
extends Control
## Modal de escolha para Pontos de Interesse da caverna (Altar Profanado e Colônia de Cogumelos).

signal escolha_feita(poi: Dictionary, acao: String)
signal fechado

var _poi: Dictionary = {}
var _titulo: Label
var _descricao: Label
var _botoes_col: VBoxContainer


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
	painel.custom_minimum_size = Vector2(520, 0)
	painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.98))
	centro.add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	painel.add_child(col)

	_titulo = ThemeFactory.titulo("PONTO DE INTERESSE", 17, ThemeFactory.COR_DESTAQUE, 3)
	col.add_child(_titulo)

	col.add_child(HSeparator.new())

	_descricao = ThemeFactory.rotulo("", 12, ThemeFactory.COR_TEXTO)
	_descricao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_descricao)

	_botoes_col = VBoxContainer.new()
	_botoes_col.add_theme_constant_override("separation", 6)
	col.add_child(_botoes_col)


func _input(ev: InputEvent) -> void:
	if not visible:
		return
	if ev.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()


func abrir(poi: Dictionary, titulo: String, descricao: String, opcoes: Array) -> void:
	_poi = poi
	_titulo.text = titulo
	_descricao.text = descricao
	for filho in _botoes_col.get_children():
		_botoes_col.remove_child(filho)
		filho.queue_free()
	for op in opcoes:
		var b := Button.new()
		b.text = String(op.get("rotulo", ""))
		b.custom_minimum_size = Vector2(0, 36)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.add_theme_font_size_override("font_size", 11)
		if String(op.get("dica", "")) != "":
			b.tooltip_text = String(op.get("dica", ""))
		var destaque := bool(op.get("destaque", false))
		var perigo := bool(op.get("perigo", false))
		if perigo:
			b.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.145, 0.048, 0.046), Color(0.760, 0.280, 0.240)))
			b.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.200, 0.064, 0.056), Color(0.920, 0.360, 0.300)))
		elif destaque:
			b.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.105, 0.095, 0.058), ThemeFactory.COR_SELECAO))
			b.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.155, 0.132, 0.082), ThemeFactory.COR_DESTAQUE))
		var acao := String(op.get("acao", "fechar"))
		b.pressed.connect(_escolher.bind(acao))
		_botoes_col.add_child(b)
	visible = true


func fechar() -> void:
	if not visible:
		return
	visible = false
	_poi = {}
	fechado.emit()


func _escolher(acao: String) -> void:
	var atual := _poi
	visible = false
	_poi = {}
	if acao == "fechar":
		fechado.emit()
		return
	escolha_feita.emit(atual, acao)

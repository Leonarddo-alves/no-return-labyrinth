class_name CampfireModal
extends Control
## Painel compacto de interação com Fogueira Acesa (E): assar carne de monstro/cogumelos,
## usar Tempero Caro opcional e apagar a fogueira imediatamente.

signal assar_item(fogueira: Dictionary, entrada: Dictionary, usar_tempero: bool)
signal apagar_fogueira(fogueira: Dictionary)
signal negociar_aliados
signal fechado

var _run
var _fogueira: Dictionary = {}
var _titulo: Label
var _subtitulo: Label
var _chk_tempero: CheckBox
var _lista: VBoxContainer
var _aviso: Label
var _btn_negociar: Button
var _btn_fechar: Button
var _primeiro_btn_assar: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_montar()


func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.006, 0.006, 0.010, 0.78)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(620, 0)
	painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.985))
	centro.add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	painel.add_child(col)

	var cab := HBoxContainer.new()
	col.add_child(cab)
	_titulo = ThemeFactory.titulo("FOGUEIRA ACESA", 16, Color(0.980, 0.640, 0.280), 3)
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(_titulo)

	var btn_x := Button.new()
	btn_x.text = "Esc  fechar"
	btn_x.custom_minimum_size = Vector2(100, 28)
	btn_x.add_theme_font_size_override("font_size", 10)
	btn_x.pressed.connect(fechar)
	cab.add_child(btn_x)

	_subtitulo = ThemeFactory.rotulo("", 11, ThemeFactory.COR_TEXTO_FRACO)
	col.add_child(_subtitulo)

	col.add_child(HSeparator.new())

	_chk_tempero = CheckBox.new()
	_chk_tempero.text = "Usar Tempero Caro (0 disponíveis)"
	_chk_tempero.add_theme_font_size_override("font_size", 11)
	_chk_tempero.tooltip_text = "Corta em mais 50% a perda de Sanidade da carne assada e bloqueia vômito por nojo."
	_chk_tempero.toggled.connect(func(_v: bool): atualizar())
	col.add_child(_chk_tempero)

	var rolagem := ScrollContainer.new()
	rolagem.custom_minimum_size = Vector2(0, 220)
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(rolagem)

	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 6)
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(_lista)

	_aviso = ThemeFactory.rotulo(
		"Assar gasta 1 turno (30 min) e libera cheiro por 4 turnos (2h, raio 20m) que atrai criaturas pelos túneis.",
		10, Color(0.880, 0.620, 0.360)
	)
	_aviso.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_aviso)

	col.add_child(HSeparator.new())

	var rod := HBoxContainer.new()
	rod.add_theme_constant_override("separation", 10)
	col.add_child(rod)

	var btn_apagar := Button.new()
	btn_apagar.text = "Apagar Fogueira (0 turnos)"
	btn_apagar.custom_minimum_size = Vector2(0, 34)
	btn_apagar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_apagar.add_theme_font_size_override("font_size", 11)
	btn_apagar.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.145, 0.048, 0.046), Color(0.760, 0.280, 0.240)))
	btn_apagar.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.200, 0.064, 0.056), Color(0.920, 0.360, 0.300)))
	btn_apagar.pressed.connect(_ao_apagar)
	rod.add_child(btn_apagar)

	_btn_negociar = Button.new()
	_btn_negociar.name = "BtnNegociarFogueira"
	_btn_negociar.text = "Negociar com Aliados"
	_btn_negociar.custom_minimum_size = Vector2(180, 34)
	_btn_negociar.add_theme_font_size_override("font_size", 11)
	_btn_negociar.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.115, 0.095, 0.055), ThemeFactory.COR_SELECAO))
	_btn_negociar.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.165, 0.132, 0.080), ThemeFactory.COR_DESTAQUE))
	_btn_negociar.visible = false
	_btn_negociar.pressed.connect(func() -> void: negociar_aliados.emit())
	rod.add_child(_btn_negociar)

	var btn_fechar := Button.new()
	btn_fechar.name = "BtnFecharFogueira"
	btn_fechar.text = "Fechar"
	btn_fechar.custom_minimum_size = Vector2(150, 34)
	btn_fechar.add_theme_font_size_override("font_size", 11)
	btn_fechar.pressed.connect(fechar)
	rod.add_child(btn_fechar)
	_btn_fechar = btn_fechar


func _input(ev: InputEvent) -> void:
	if not visible:
		return
	if ev.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()


func abrir(run, fogueira: Dictionary) -> void:
	_run = run
	_fogueira = fogueira
	if _run == null or _fogueira.is_empty():
		return
	_chk_tempero.button_pressed = false
	atualizar()
	visible = true


func fechar() -> void:
	if not visible:
		return
	visible = false
	_fogueira = {}
	fechado.emit()


func atualizar() -> void:
	if _lista == null or _run == null or _run.player == null or _fogueira.is_empty():
		return
	if not bool(_fogueira.get("acesa", false)):
		fechar()
		return
	_primeiro_btn_assar = null
	for filho in _lista.get_children():
		_lista.remove_child(filho)
		filho.queue_free()

	var p: PlayerCharacter = _run.player
	var em_acamp := bool(_fogueira.get("em_acampamento", false))
	var turnos := int(_fogueira.get("turnos_restantes", 0))
	var horas := float(turnos) * 0.5
	_titulo.text = "FOGUEIRA NO ACAMPAMENTO" if em_acamp else "FOGUEIRA ACESA"
	_subtitulo.text = "Duração restante: %d turno(s) (%.1fh)  ·  Luz própria: 8m  ·  Conforto térmico: ≤2m" % [turnos, horas]

	var qtd_temp := p.inventario.contar("tempero_caro")
	_chk_tempero.text = "Usar Tempero Caro (%d disponível%s)" % [qtd_temp, "" if qtd_temp == 1 else "is"]
	_chk_tempero.disabled = qtd_temp <= 0
	if qtd_temp <= 0:
		_chk_tempero.button_pressed = false
	var usar_tempero := _chk_tempero.button_pressed and qtd_temp > 0

	var encontrou := false
	for entrada in p.inventario.mochila:
		if not FoodDB.eh_preparavel_fogueira(entrada):
			continue
		encontrou = true
		_criar_linha(entrada, p, usar_tempero)

	if not encontrou:
		var vazio := ThemeFactory.rotulo("Você não carrega carnes cruas ou cogumelos preparáveis na mochila.", 11, ThemeFactory.COR_TEXTO_FRACO)
		vazio.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_lista.add_child(vazio)

	if _btn_negociar != null:
		var tem_npc := false
		for m in _run.party_vivos():
			if m != null and not m.eh_protagonista:
				tem_npc = true
				break
		_btn_negociar.visible = tem_npc


func _criar_linha(entrada: Dictionary, p: PlayerCharacter, usar_tempero: bool) -> void:
	var caixa := PanelContainer.new()
	caixa.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.030, 0.032, 0.040, 0.92), ThemeFactory.COR_BORDA))
	_lista.add_child(caixa)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	caixa.add_child(linha)

	var col_txt := VBoxContainer.new()
	col_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col_txt.add_theme_constant_override("separation", 2)
	linha.add_child(col_txt)

	var pode := FoodDB.pode_assar(entrada)
	var cor_nome := ThemeFactory.COR_TEXTO if pode else Color(0.620, 0.420, 0.380)
	var qtd_f := Inventory.quantidade(entrada)
	var rot_nome_txt := FoodDB.rotulo_comida(entrada) + ("  x%d" % qtd_f if qtd_f > 1 else "")
	var rot_nome := ThemeFactory.rotulo(rot_nome_txt, 11, cor_nome)
	col_txt.add_child(rot_nome)

	var previa := FoodDB.previa_assar(entrada, p, usar_tempero)
	var cor_prev := Color(0.640, 0.800, 0.560) if pode else Color(0.860, 0.360, 0.300)
	var rot_prev := ThemeFactory.rotulo("→ " + previa, 10, cor_prev)
	rot_prev.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col_txt.add_child(rot_prev)

	var btn := Button.new()
	btn.text = "Assar (1t)" if pode else "Estragada"
	btn.disabled = not pode
	btn.custom_minimum_size = Vector2(96, 30)
	btn.add_theme_font_size_override("font_size", 10)
	if pode:
		btn.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.145, 0.092, 0.042), Color(0.900, 0.580, 0.240)))
		btn.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.205, 0.128, 0.056), Color(1.000, 0.720, 0.340)))
		var fog := _fogueira
		btn.pressed.connect(func(): assar_item.emit(fog, entrada, usar_tempero))
		if _primeiro_btn_assar == null:
			_primeiro_btn_assar = btn
	linha.add_child(btn)


func primeiro_botao_assar() -> Button:
	if _primeiro_btn_assar != null and is_instance_valid(_primeiro_btn_assar):
		return _primeiro_btn_assar
	return null


func botao_fechar() -> Button:
	return _btn_fechar


func _ao_apagar() -> void:
	var fog := _fogueira
	fechar()
	if not fog.is_empty():
		apagar_fogueira.emit(fog)

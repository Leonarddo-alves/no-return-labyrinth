class_name PauseMenu
extends Control
## Menu de pausa (Esc) com Configurações (Ataque Automático e Comida Automática).

signal continuar
signal reiniciar
signal voltar_menu
signal configuracao_alterada

var _run
var _botao_auto: Button
var _botao_comida: Button
var _label_limiar: Label
var _btn_menos: Button
var _btn_mais: Button
var _botao_arriscada: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_montar()


func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.005, 0.006, 0.010, 0.78)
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
	col.add_theme_constant_override("separation", 9)
	painel.add_child(col)

	var tit := ThemeFactory.titulo("PAUSA", 20, ThemeFactory.COR_DESTAQUE, 5)
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(tit)

	col.add_child(HSeparator.new())

	var tit_cfg := ThemeFactory.rotulo("CONFIGURAÇÕES", 11, ThemeFactory.COR_TEXTO_FRACO)
	col.add_child(tit_cfg)

	# 0. Idioma
	var linha_idioma := HBoxContainer.new()
	linha_idioma.add_theme_constant_override("separation", 10)
	col.add_child(linha_idioma)
	var rot_idioma := ThemeFactory.rotulo("Idioma", 12, ThemeFactory.COR_TEXTO)
	rot_idioma.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rot_idioma.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	linha_idioma.add_child(rot_idioma)
	var opt_idioma := OptionButton.new()
	opt_idioma.name = "BtnIdiomaPausa"
	opt_idioma.custom_minimum_size = Vector2(160, 28)
	opt_idioma.add_theme_font_size_override("font_size", 11)
	var loc_node := get_node_or_null("/root/Loc")
	if loc_node != null:
		loc_node.call("configure_language_selector", opt_idioma)
	linha_idioma.add_child(opt_idioma)

	# 1. Ataque Automático
	var linha_auto := HBoxContainer.new()
	linha_auto.add_theme_constant_override("separation", 10)
	col.add_child(linha_auto)
	var rot_auto := ThemeFactory.rotulo("Ataque Automático (Combate)", 12, ThemeFactory.COR_TEXTO)
	rot_auto.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rot_auto.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	linha_auto.add_child(rot_auto)
	_botao_auto = Button.new()
	_botao_auto.custom_minimum_size = Vector2(124, 30)
	_botao_auto.add_theme_font_size_override("font_size", 11)
	_botao_auto.tooltip_text = "Ataca automaticamente a parte de maior % de acerto. Pausa em telégrafos, HP < 35%, amputação ou arma < 5%."
	_botao_auto.pressed.connect(_alternar_auto)
	linha_auto.add_child(_botao_auto)

	# 2. Comida Automática
	var linha_comida := HBoxContainer.new()
	linha_comida.add_theme_constant_override("separation", 10)
	col.add_child(linha_comida)
	var rot_comida := ThemeFactory.rotulo("Comida Automática (Fora de Combate)", 12, ThemeFactory.COR_TEXTO)
	rot_comida.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rot_comida.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	linha_comida.add_child(rot_comida)
	_botao_comida = Button.new()
	_botao_comida.custom_minimum_size = Vector2(124, 30)
	_botao_comida.add_theme_font_size_override("font_size", 11)
	_botao_comida.tooltip_text = "Consome comida automaticamente fora de combate quando a Fome atingir o limiar configurado."
	_botao_comida.pressed.connect(_alternar_comida)
	linha_comida.add_child(_botao_comida)

	# 3. Limiar de Fome (10% a 80%, passos de 5%)
	var linha_limiar := HBoxContainer.new()
	linha_limiar.add_theme_constant_override("separation", 8)
	col.add_child(linha_limiar)
	var rot_limiar := ThemeFactory.rotulo("Limiar de Fome", 11, ThemeFactory.COR_TEXTO_FRACO)
	rot_limiar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rot_limiar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	linha_limiar.add_child(rot_limiar)
	_btn_menos = Button.new()
	_btn_menos.text = " - "
	_btn_menos.custom_minimum_size = Vector2(34, 28)
	_btn_menos.add_theme_font_size_override("font_size", 12)
	_btn_menos.pressed.connect(_ajustar_limiar.bind(-5))
	linha_limiar.add_child(_btn_menos)
	_label_limiar = ThemeFactory.rotulo("35%", 12, ThemeFactory.COR_DESTAQUE)
	_label_limiar.custom_minimum_size = Vector2(46, 0)
	_label_limiar.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label_limiar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	linha_limiar.add_child(_label_limiar)
	_btn_mais = Button.new()
	_btn_mais.text = " + "
	_btn_mais.custom_minimum_size = Vector2(34, 28)
	_btn_mais.add_theme_font_size_override("font_size", 12)
	_btn_mais.pressed.connect(_ajustar_limiar.bind(5))
	linha_limiar.add_child(_btn_mais)

	# 4. Permitir comida arriscada
	var linha_risco := HBoxContainer.new()
	linha_risco.add_theme_constant_override("separation", 10)
	col.add_child(linha_risco)
	var rot_risco := ThemeFactory.rotulo("Permitir comida arriscada (Nojo / Estragada / Monstro)", 11, ThemeFactory.COR_TEXTO_FRACO)
	rot_risco.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rot_risco.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	linha_risco.add_child(rot_risco)
	_botao_arriscada = Button.new()
	_botao_arriscada.custom_minimum_size = Vector2(124, 28)
	_botao_arriscada.add_theme_font_size_override("font_size", 10)
	_botao_arriscada.tooltip_text = "Se desligado, só consome comida segura (não Estragada, sem Nojo e não Carne de Monstro)."
	_botao_arriscada.pressed.connect(_alternar_arriscada)
	linha_risco.add_child(_botao_arriscada)

	var dica_auto := ThemeFactory.rotulo(
		"Auto-Ataque mira a maior % de acerto e pausa em telégrafos, HP < 35%, amputação ou arma < 5%. Auto-Comida prioriza Frescas próximas de vencer.",
		10,
		ThemeFactory.COR_TEXTO_FRACO
	)
	dica_auto.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(dica_auto)

	col.add_child(HSeparator.new())

	var p_ctrl := PanelContainer.new()
	p_ctrl.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.032, 0.034, 0.044, 0.92), Color(0.24, 0.22, 0.20)))
	col.add_child(p_ctrl)
	var v_ctrl := VBoxContainer.new()
	v_ctrl.add_theme_constant_override("separation", 2)
	p_ctrl.add_child(v_ctrl)
	v_ctrl.add_child(ThemeFactory.rotulo("CONTROLES RÁPIDOS", 10, ThemeFactory.COR_DESTAQUE))
	var l_ctrl := ThemeFactory.rotulo(
		"WASD / Setas: Mover   ·   E: Interagir   ·   I / TAB: Inventário & Equipamentos\n"
		+ "B: Largar/Recolher Mochila   ·   F: Acender Fogueira   ·   R: Descansar\n"
		+ "Q: Poção   ·   G: Giz no chão   ·   M: Minimapa   ·   Espaço: Passar Turno",
		9,
		ThemeFactory.COR_TEXTO_FRACO
	)
	l_ctrl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v_ctrl.add_child(l_ctrl)

	col.add_child(HSeparator.new())

	var btn_cont := _criar_botao("CONTINUAR  (Esc)", true)
	btn_cont.pressed.connect(func():
		fechar()
		continuar.emit()
	)
	col.add_child(btn_cont)

	var btn_rein := _criar_botao("REINICIAR RUN", false)
	btn_rein.pressed.connect(func():
		fechar()
		reiniciar.emit()
	)
	col.add_child(btn_rein)

	var btn_menu := _criar_botao("VOLTAR AO MENU INICIAL", false)
	btn_menu.pressed.connect(func():
		fechar()
		voltar_menu.emit()
	)
	col.add_child(btn_menu)


func _criar_botao(texto: String, destaque: bool) -> Button:
	var b := Button.new()
	b.text = texto
	b.custom_minimum_size = Vector2(0, 36)
	b.add_theme_font_size_override("font_size", 12)
	if destaque:
		b.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.110, 0.090, 0.056), ThemeFactory.COR_SELECAO))
		b.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.160, 0.128, 0.078), ThemeFactory.COR_DESTAQUE))
	return b


func _input(ev: InputEvent) -> void:
	if not visible:
		return
	if ev.is_action_pressed("ui_cancel"):
		fechar()
		continuar.emit()
		get_viewport().set_input_as_handled()


func abrir(run) -> void:
	_run = run
	atualizar()
	visible = true
	var loc_node := get_node_or_null("/root/Loc")
	if loc_node != null:
		loc_node.call("refresh_all_ui")


func fechar() -> void:
	visible = false


func atualizar() -> void:
	if _run == null:
		return
	_estilizar_toggle(_botao_auto, bool(_run.ataque_automatico))
	_estilizar_toggle(_botao_comida, bool(_run.comida_automatica))
	_estilizar_toggle(_botao_arriscada, bool(_run.comida_auto_arriscada))
	if _label_limiar != null:
		_label_limiar.text = "%d%%" % int(_run.limiar_fome_auto)
	if _btn_menos != null:
		_btn_menos.disabled = int(_run.limiar_fome_auto) <= 10
	if _btn_mais != null:
		_btn_mais.disabled = int(_run.limiar_fome_auto) >= 80


func _estilizar_toggle(btn: Button, ligado: bool) -> void:
	if btn == null:
		return
	btn.text = "Ligado" if ligado else "Desligado"
	btn.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(
		Color(0.130, 0.105, 0.055, 0.96) if ligado else Color(0.048, 0.051, 0.062, 0.93),
		ThemeFactory.COR_DESTAQUE if ligado else ThemeFactory.COR_BORDA
	))


func _alternar_auto() -> void:
	if _run == null:
		return
	_run.ataque_automatico = not bool(_run.ataque_automatico)
	_run.salvar_configuracoes()
	atualizar()
	configuracao_alterada.emit()


func _alternar_comida() -> void:
	if _run == null:
		return
	_run.comida_automatica = not bool(_run.comida_automatica)
	_run.aviso_sem_comida_auto_dado = false
	_run.salvar_configuracoes()
	atualizar()
	configuracao_alterada.emit()


func _ajustar_limiar(delta: int) -> void:
	if _run == null:
		return
	_run.limiar_fome_auto = clampi(int(_run.limiar_fome_auto) + delta, 10, 80)
	_run.aviso_sem_comida_auto_dado = false
	_run.salvar_configuracoes()
	atualizar()
	configuracao_alterada.emit()


func _alternar_arriscada() -> void:
	if _run == null:
		return
	_run.comida_auto_arriscada = not bool(_run.comida_auto_arriscada)
	_run.aviso_sem_comida_auto_dado = false
	_run.salvar_configuracoes()
	atualizar()
	configuracao_alterada.emit()

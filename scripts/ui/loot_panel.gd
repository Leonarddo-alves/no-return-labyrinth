class_name LootPanel
extends Control
## Painel compacto de Saque garantido (após vencer combate ou pressionar E no marcador no chão).

signal alterado
signal evento(texto: String)
signal fechado
signal mapa_coletado(entrada: Dictionary)

var _run
var _saque: Dictionary = {}
var _titulo: Label
var _lista: VBoxContainer
var _resumo: Label
var _btn_tudo: Button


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
	painel.custom_minimum_size = Vector2(580, 0)
	painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.98))
	centro.add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	painel.add_child(col)

	var cab := HBoxContainer.new()
	col.add_child(cab)
	_titulo = ThemeFactory.titulo("SAQUE", 16, ThemeFactory.COR_DESTAQUE, 4)
	_titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(_titulo)
	var btn_x := Button.new()
	btn_x.text = "Esc  fechar"
	btn_x.custom_minimum_size = Vector2(100, 28)
	btn_x.add_theme_font_size_override("font_size", 10)
	btn_x.pressed.connect(fechar)
	cab.add_child(btn_x)

	col.add_child(HSeparator.new())

	var rolagem := ScrollContainer.new()
	rolagem.custom_minimum_size = Vector2(0, 220)
	rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col.add_child(rolagem)

	_lista = VBoxContainer.new()
	_lista.add_theme_constant_override("separation", 5)
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rolagem.add_child(_lista)

	col.add_child(HSeparator.new())

	_resumo = ThemeFactory.rotulo("", 11, ThemeFactory.COR_TEXTO_FRACO)
	col.add_child(_resumo)

	var rod := HBoxContainer.new()
	rod.add_theme_constant_override("separation", 10)
	col.add_child(rod)

	_btn_tudo = Button.new()
	_btn_tudo.text = "PEGAR TUDO"
	_btn_tudo.custom_minimum_size = Vector2(0, 36)
	_btn_tudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_tudo.add_theme_font_size_override("font_size", 12)
	_btn_tudo.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.115, 0.095, 0.055), ThemeFactory.COR_SELECAO))
	_btn_tudo.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.165, 0.132, 0.080), ThemeFactory.COR_DESTAQUE))
	_btn_tudo.pressed.connect(_pegar_tudo)
	rod.add_child(_btn_tudo)

	var btn_deixar := Button.new()
	btn_deixar.text = "Deixar no chão"
	btn_deixar.custom_minimum_size = Vector2(160, 36)
	btn_deixar.add_theme_font_size_override("font_size", 11)
	btn_deixar.pressed.connect(fechar)
	rod.add_child(btn_deixar)


func _input(ev: InputEvent) -> void:
	if not visible:
		return
	if ev.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()


func abrir(run, saque: Dictionary) -> void:
	_run = run
	_saque = saque
	if _run == null or _saque.is_empty():
		return
	atualizar()
	visible = true


func fechar() -> void:
	if not visible:
		return
	visible = false
	if _run != null:
		_run.limpar_saques_vazios()
	_saque = {}
	fechado.emit()


func atualizar() -> void:
	if _lista == null or _run == null or _run.player == null:
		return
	for filho in _lista.get_children():
		_lista.remove_child(filho)
		filho.queue_free()
	var itens: Array = _saque.get("itens", [])
	var origem := String(_saque.get("origem", "Corpos"))
	_titulo.text = "SAQUE  ·  %s" % origem
	var p: PlayerCharacter = _run.player
	if itens.is_empty():
		_lista.add_child(ThemeFactory.rotulo("Nada restante aqui.", 11, ThemeFactory.COR_TEXTO_FRACO))
	else:
		for entrada in itens:
			_criar_linha(entrada, p)
	_btn_tudo.disabled = itens.is_empty()
	_resumo.text = "Peso da Mochila: %.1f / %d kg" % [p.peso_mochila(), roundi(p.capacidade_peso())]


func _criar_linha(entrada: Dictionary, p: PlayerCharacter) -> void:
	var id := String(entrada.get("id", ""))
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 8)
	_lista.add_child(linha)

	var nome_txt := FoodDB.rotulo_comida(entrada) if FoodDB.eh_comida(id) else ItemDB.nome(id)
	if id == "mapa_cadaver":
		nome_txt = String(entrada.get("nome_exibicao", "Mapa Rabiscado"))
	var cor := ThemeFactory.COR_DESTAQUE if ItemDB.nomeado(id) else (Color(0.880, 0.780, 0.560) if id == "mapa_cadaver" else ThemeFactory.COR_TEXTO)
	var detalhe := ""
	if ItemDB.tem_durabilidade(id):
		var dur_txt := Inventory.texto_durabilidade(entrada)
		var est := Inventory.estado_durabilidade(entrada)
		detalhe = dur_txt
		if int(est.get("nivel", 0)) > 0:
			cor = est.get("cor", cor)
	elif FoodDB.eh_comida(id):
		var af := FoodDB.afinidade(entrada, p)
		if af == "favorita":
			detalhe = "Favorita"
		elif af == "nojo":
			detalhe = "Causa Nojo"
	elif id == "item_desconhecido":
		detalhe = "Não identificado"

	var qtd_s := Inventory.quantidade(entrada)
	if qtd_s > 1:
		nome_txt += "  x%d" % qtd_s
	var rot := ThemeFactory.rotulo(nome_txt, 11, cor)
	rot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rot.clip_text = true
	var dica := ItemDB.descricao(id)
	if ItemDB.tem_durabilidade(id):
		dica += "\nReparável no Ferreiro da Cidade (~%d ouro)." % Inventory.calcular_custo_reparo(entrada)
	rot.tooltip_text = dica
	linha.add_child(rot)

	if detalhe != "":
		var det := ThemeFactory.rotulo(detalhe, 10, cor)
		linha.add_child(det)

	var peso_item := ItemDB.peso(id, entrada) * float(qtd_s)
	linha.add_child(ThemeFactory.rotulo("%.1f kg" % peso_item, 10, ThemeFactory.COR_TEXTO_FRACO))

	var btn := Button.new()
	btn.text = "Pegar"
	btn.custom_minimum_size = Vector2(68, 24)
	btn.add_theme_font_size_override("font_size", 10)
	btn.pressed.connect(_pegar_item.bind(entrada))
	linha.add_child(btn)


func _pegar_item(entrada: Dictionary) -> void:
	if _run == null or _run.player == null:
		return
	var itens: Array = _saque.get("itens", [])
	var idx := itens.find(entrada)
	if idx < 0:
		return
	itens.remove_at(idx)
	_run.player.inventario.adicionar_entrada(entrada)
	_run.player.atualizar_peso()
	var id := String(entrada.get("id", ""))
	var nome_log := String(entrada.get("nome_exibicao", "Mapa Rabiscado")) if id == "mapa_cadaver" else (FoodDB.rotulo_comida(entrada) if FoodDB.eh_comida(id) else ItemDB.nome(id))
	evento.emit("Você recolhe %s." % nome_log)
	if id == "mapa_cadaver" and not _run.player.inventario.mochila.is_empty():
		mapa_coletado.emit(_run.player.inventario.mochila.back())
	alterado.emit()
	if itens.is_empty():
		fechar()
	else:
		atualizar()


func _pegar_tudo() -> void:
	if _run == null or _run.player == null:
		return
	var itens: Array = _saque.get("itens", [])
	if itens.is_empty():
		fechar()
		return
	var total := itens.size()
	var mapas_novos: Array = []
	for entrada in itens:
		_run.player.inventario.adicionar_entrada(entrada)
		if String(entrada.get("id", "")) == "mapa_cadaver" and not _run.player.inventario.mochila.is_empty():
			mapas_novos.append(_run.player.inventario.mochila.back())
	itens.clear()
	_run.player.atualizar_peso()
	evento.emit("Você recolhe todo o saque (%d itens)." % total)
	for m in mapas_novos:
		mapa_coletado.emit(m)
	alterado.emit()
	fechar()

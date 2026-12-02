class_name ItemSlotCard
extends PanelContainer
## Slot visual estilizado (Paper Doll ou Mochila) com borda por raridade,
## barra de durabilidade, clique e drag-and-drop nativo.

signal clicado(origem: String, slot_id: String, entrada: Dictionary)
signal clique_direito(origem: String, slot_id: String, entrada: Dictionary)
signal hover_iniciou(origem: String, slot_id: String, entrada: Dictionary)
signal hover_saiu
signal soltou_item(dados_drag: Dictionary, destino_origem: String, destino_slot: String)

var origem := "mochila"
var slot_id := ""
var entrada: Dictionary = {}
var bloqueado := false
var motivo_bloqueio := ""
var rotulo_slot := ""

var _hovered := false
var _lbl_topo: Label
var _lbl_sigla: Label
var _lbl_nome: Label
var _lbl_qtd: Label
var _barra_dur: ProgressBar


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_entered.connect(_ao_entrar)
	mouse_exited.connect(_ao_sair)
	_montar_interno()
	_atualizar_visual()


func configurar(
	p_origem: String,
	p_slot_id: String,
	p_entrada: Dictionary,
	p_rotulo_slot := "",
	p_bloqueado := false,
	p_motivo_bloqueio := "",
	p_tamanho := Vector2(88, 76)
) -> void:
	origem = p_origem
	slot_id = p_slot_id
	entrada = p_entrada
	rotulo_slot = p_rotulo_slot
	bloqueado = p_bloqueado
	motivo_bloqueio = p_motivo_bloqueio
	custom_minimum_size = p_tamanho
	if _lbl_sigla != null:
		_atualizar_visual()


func _montar_interno() -> void:
	if _lbl_sigla != null:
		return
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(col)

	var topo := HBoxContainer.new()
	topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(topo)

	_lbl_topo = ThemeFactory.rotulo("", 8, ThemeFactory.COR_TEXTO_FRACO)
	_lbl_topo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_topo.clip_text = true
	_lbl_topo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(_lbl_topo)

	_lbl_qtd = ThemeFactory.rotulo("", 9, ThemeFactory.COR_DESTAQUE)
	_lbl_qtd.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_lbl_qtd.mouse_filter = Control.MOUSE_FILTER_IGNORE
	topo.add_child(_lbl_qtd)

	_lbl_sigla = ThemeFactory.titulo("—", 15, ThemeFactory.COR_TEXTO_FRACO, 2)
	_lbl_sigla.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_sigla.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lbl_sigla.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_sigla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_lbl_sigla)

	_lbl_nome = ThemeFactory.rotulo("", 9, ThemeFactory.COR_TEXTO)
	_lbl_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_nome.clip_text = true
	_lbl_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(_lbl_nome)

	_barra_dur = ProgressBar.new()
	_barra_dur.show_percentage = false
	_barra_dur.custom_minimum_size = Vector2(0, 4)
	_barra_dur.max_value = 100.0
	_barra_dur.value = 100.0
	_barra_dur.visible = false
	_barra_dur.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_barra_dur.add_theme_stylebox_override("background", ThemeFactory.estilo_barra(Color(0.014, 0.014, 0.020)))
	col.add_child(_barra_dur)


func _atualizar_visual() -> void:
	_lbl_topo.text = rotulo_slot.to_upper()
	if bloqueado:
		add_theme_stylebox_override("panel", ThemeFactory.estilo_slot_item(Color(0.70, 0.22, 0.20), _hovered, true))
		_lbl_sigla.text = "✕"
		_lbl_sigla.add_theme_color_override("font_color", Color(0.92, 0.30, 0.26))
		_lbl_nome.text = "AMPUTADO"
		_lbl_nome.add_theme_color_override("font_color", Color(0.88, 0.36, 0.32))
		_lbl_qtd.text = ""
		_barra_dur.visible = false
		return

	if entrada.is_empty():
		var cor_vazia := Color(0.24, 0.22, 0.20)
		add_theme_stylebox_override("panel", ThemeFactory.estilo_slot_item(cor_vazia, _hovered, false))
		_lbl_sigla.text = "·"
		_lbl_sigla.add_theme_color_override("font_color", Color(0.32, 0.30, 0.28))
		_lbl_nome.text = "vazio" if origem == "equipamento" else ""
		_lbl_nome.add_theme_color_override("font_color", Color(0.40, 0.38, 0.35))
		_lbl_qtd.text = ""
		_barra_dur.visible = false
		return

	var id := String(entrada.get("id", ""))
	var identificado := bool(entrada.get("identificado", true))
	var amaldicoado := bool(entrada.get("amaldicoado", false))
	var cor_borda := ItemDB.cor_raridade(id)
	if amaldicoado and not identificado:
		cor_borda = Color(0.90, 0.26, 0.24)
	elif id == "mapa_cadaver":
		cor_borda = Color(0.82, 0.66, 0.36)

	add_theme_stylebox_override("panel", ThemeFactory.estilo_slot_item(cor_borda, _hovered, false))
	_lbl_sigla.text = "???" if not identificado else ItemDB.sigla_item(id)
	_lbl_sigla.add_theme_color_override("font_color", cor_borda.lightened(0.22))

	var nome_curto := "Não-Ident."
	if identificado:
		if FoodDB.eh_comida(id):
			nome_curto = String(FoodDB.dados(id).get("nome", "Comida"))
		elif id == "mapa_cadaver":
			nome_curto = String(entrada.get("nome_exibicao", "Mapa"))
		else:
			nome_curto = ItemDB.nome(id)
	_lbl_nome.text = nome_curto
	_lbl_nome.add_theme_color_override("font_color", Color(0.92, 0.34, 0.28) if (amaldicoado and not identificado) else ThemeFactory.COR_TEXTO)

	var qtd := Inventory.quantidade(entrada)
	_lbl_qtd.text = "x%d" % qtd if qtd > 1 else ""
	_lbl_qtd.visible = qtd > 1

	if identificado and ItemDB.tem_durabilidade(id):
		var ratio := Inventory.durabilidade_ratio(entrada)
		var est := Inventory.estado_durabilidade(entrada)
		_barra_dur.visible = true
		_barra_dur.value = ratio * 100.0
		var cor_bar := Color(0.38, 0.72, 0.44)
		if int(est.get("nivel", 0)) > 0:
			cor_bar = est.get("cor", cor_bar)
		_barra_dur.add_theme_stylebox_override("fill", ThemeFactory.estilo_barra(cor_bar))
	else:
		_barra_dur.visible = false


func _ao_entrar() -> void:
	_hovered = true
	_atualizar_visual()
	if not entrada.is_empty() or bloqueado:
		hover_iniciou.emit(origem, slot_id, entrada)


func _ao_sair() -> void:
	_hovered = false
	_atualizar_visual()
	hover_saiu.emit()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			clicado.emit(origem, slot_id, entrada)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			clique_direito.emit(origem, slot_id, entrada)
			accept_event()


func _get_drag_data(_at_position: Vector2) -> Variant:
	if bloqueado or entrada.is_empty():
		return null
	var id := String(entrada.get("id", ""))
	var preview := PanelContainer.new()
	preview.custom_minimum_size = Vector2(70, 56)
	preview.add_theme_stylebox_override("panel", ThemeFactory.estilo_slot_item(ItemDB.cor_raridade(id), true, false))
	var lbl := ThemeFactory.titulo(ItemDB.sigla_item(id), 13, ItemDB.cor_raridade(id).lightened(0.2), 2)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	preview.add_child(lbl)
	set_drag_preview(preview)
	return {"origem": origem, "slot": slot_id, "entrada": entrada}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary):
		return false
	var d: Dictionary = data
	var orig := String(d.get("origem", ""))
	var ent: Dictionary = d.get("entrada", {})
	if ent.is_empty():
		return false
	if origem == "equipamento":
		if bloqueado or orig != "mochila":
			return false
		var iid := String(ent.get("id", ""))
		if iid == "item_desconhecido":
			iid = String(ent.get("resultado", ""))
		return ItemDB.slot(iid) == slot_id
	if origem == "mochila":
		return orig == "equipamento"
	return false


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if data is Dictionary:
		soltou_item.emit(data as Dictionary, origem, slot_id)

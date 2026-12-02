class_name NpcTradeModal
extends Control
## Modal dedicado de Negociação com NPCs do Grupo (acessível na Cidade ou em descanso na Fogueira).
## O jogador NUNCA abre ou gerencia o inventário interno do NPC; vê apenas o espólio obtido pelo
## NPC na partilha de loot (por Total Power) e pode propor compra por ouro ou troca item-por-item.

signal negociacao_concluida(resultado: Dictionary)
signal fechado

var _run
var _npc_idx := 0
var _item_npc_sel: Dictionary = {}
var _itens_jogador_sel: Array[Dictionary] = []
var _ouro_oferta := 0

var _lbl_subtitulo: Label
var _box_abas_npc: HBoxContainer
var _lbl_info_npc: Label
var _lbl_info_jogador: Label
var _lista_npc: VBoxContainer
var _lista_jogador: VBoxContainer
var _lbl_ouro_oferta: Label
var _lbl_avaliacao: Label
var _lbl_feedback: Label
var _btn_propor: Button
var _btn_vender: Button
var _btn_preco_justo: Button


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_montar()


func _montar() -> void:
	var fundo := ColorRect.new()
	fundo.color = Color(0.006, 0.006, 0.011, 0.84)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(centro)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(920, 560)
	painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.985))
	centro.add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	painel.add_child(col)

	# Cabeçalho
	var cab := HBoxContainer.new()
	col.add_child(cab)
	var tit := ThemeFactory.titulo("NEGOCIAÇÃO COM ALIADOS DO GRUPO", 16, ThemeFactory.COR_DESTAQUE, 3)
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(tit)

	var btn_x := Button.new()
	btn_x.text = "Esc  fechar"
	btn_x.custom_minimum_size = Vector2(104, 28)
	btn_x.add_theme_font_size_override("font_size", 10)
	btn_x.pressed.connect(fechar)
	cab.add_child(btn_x)

	_lbl_subtitulo = ThemeFactory.rotulo(
		"Proponha compra por Ouro ou troca item-por-item. O aliado avalia o valor justo e equipa automaticamente equipamentos superiores.",
		10,
		ThemeFactory.COR_TEXTO_FRACO
	)
	_lbl_subtitulo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_lbl_subtitulo)

	# Seletor de NPCs do grupo
	_box_abas_npc = HBoxContainer.new()
	_box_abas_npc.add_theme_constant_override("separation", 6)
	col.add_child(_box_abas_npc)

	col.add_child(HSeparator.new())

	# Corpo em 2 colunas: Esquerda = Espólio de Loot do NPC | Direita = Mochila & Ouro do Jogador
	var corpo := HBoxContainer.new()
	corpo.add_theme_constant_override("separation", 12)
	corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(corpo)

	# Coluna Esquerda: Espólio do NPC
	var p_esq := PanelContainer.new()
	p_esq.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_esq.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_esq.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_interno())
	corpo.add_child(p_esq)

	var col_e := VBoxContainer.new()
	col_e.add_theme_constant_override("separation", 6)
	p_esq.add_child(col_e)

	col_e.add_child(ThemeFactory.titulo("ESPÓLIO DO ALIADO (PARTILHA POR TOTAL POWER)", 10, ThemeFactory.COR_DESTAQUE, 1))
	_lbl_info_npc = ThemeFactory.rotulo("", 10, ThemeFactory.COR_TEXTO_FRACO)
	_lbl_info_npc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col_e.add_child(_lbl_info_npc)

	var sc_e := ScrollContainer.new()
	sc_e.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc_e.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col_e.add_child(sc_e)

	_lista_npc = VBoxContainer.new()
	_lista_npc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista_npc.add_theme_constant_override("separation", 4)
	sc_e.add_child(_lista_npc)

	# Coluna Direita: Mochila & Oferta de Ouro do Jogador
	var p_dir := PanelContainer.new()
	p_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_dir.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_dir.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_interno())
	corpo.add_child(p_dir)

	var col_d := VBoxContainer.new()
	col_d.add_theme_constant_override("separation", 6)
	p_dir.add_child(col_d)

	col_d.add_child(ThemeFactory.titulo("SUA OFERTA (MOCHILA & OURO)", 10, ThemeFactory.COR_DESTAQUE, 1))
	_lbl_info_jogador = ThemeFactory.rotulo("", 10, ThemeFactory.COR_TEXTO_FRACO)
	col_d.add_child(_lbl_info_jogador)

	var sc_d := ScrollContainer.new()
	sc_d.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc_d.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col_d.add_child(sc_d)

	_lista_jogador = VBoxContainer.new()
	_lista_jogador.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista_jogador.add_theme_constant_override("separation", 4)
	sc_d.add_child(_lista_jogador)

	# Controles de Oferta em Ouro
	var linha_ouro := HBoxContainer.new()
	linha_ouro.add_theme_constant_override("separation", 5)
	col_d.add_child(linha_ouro)

	_lbl_ouro_oferta = ThemeFactory.rotulo("Ouro na oferta: 0 g", 11, Color(0.96, 0.80, 0.36))
	_lbl_ouro_oferta.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha_ouro.add_child(_lbl_ouro_oferta)

	for passo in [-25, -5, 5, 25]:
		var b_o := Button.new()
		b_o.text = "%+d" % passo
		b_o.custom_minimum_size = Vector2(44, 24)
		b_o.add_theme_font_size_override("font_size", 10)
		var delta_o: int = passo
		b_o.pressed.connect(func() -> void: _ajustar_ouro(delta_o))
		linha_ouro.add_child(b_o)

	_btn_preco_justo = Button.new()
	_btn_preco_justo.text = "Valor Justo"
	_btn_preco_justo.custom_minimum_size = Vector2(82, 24)
	_btn_preco_justo.add_theme_font_size_override("font_size", 10)
	_btn_preco_justo.pressed.connect(_definir_ouro_justo)
	linha_ouro.add_child(_btn_preco_justo)

	var b_z := Button.new()
	b_z.text = "0"
	b_z.custom_minimum_size = Vector2(30, 24)
	b_z.add_theme_font_size_override("font_size", 10)
	b_z.pressed.connect(func() -> void:
		_ouro_oferta = 0
		_atualizar_avaliacao()
	)
	linha_ouro.add_child(b_z)

	# Painel inferior de avaliação ao vivo & ações
	var p_eval := PanelContainer.new()
	p_eval.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.036, 0.036, 0.048, 0.95), Color(0.32, 0.28, 0.22)))
	col.add_child(p_eval)
	var v_eval := VBoxContainer.new()
	v_eval.add_theme_constant_override("separation", 3)
	p_eval.add_child(v_eval)

	_lbl_avaliacao = ThemeFactory.rotulo("", 11, ThemeFactory.COR_TEXTO)
	_lbl_avaliacao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v_eval.add_child(_lbl_avaliacao)

	_lbl_feedback = ThemeFactory.rotulo("", 10, Color(0.60, 0.88, 0.56))
	_lbl_feedback.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v_eval.add_child(_lbl_feedback)

	var rod := HBoxContainer.new()
	rod.add_theme_constant_override("separation", 10)
	col.add_child(rod)

	_btn_propor = Button.new()
	_btn_propor.name = "BtnProporNegociacao"
	_btn_propor.text = "PROPOR COMPRA / TROCA"
	_btn_propor.custom_minimum_size = Vector2(0, 36)
	_btn_propor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_propor.add_theme_font_size_override("font_size", 12)
	_btn_propor.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.115, 0.095, 0.055), ThemeFactory.COR_SELECAO))
	_btn_propor.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.165, 0.132, 0.080), ThemeFactory.COR_DESTAQUE))
	_btn_propor.pressed.connect(_ao_propor)
	rod.add_child(_btn_propor)

	_btn_vender = Button.new()
	_btn_vender.name = "BtnVenderAoAliado"
	_btn_vender.text = "Vender Item Selecionado ao Aliado"
	_btn_vender.custom_minimum_size = Vector2(240, 36)
	_btn_vender.add_theme_font_size_override("font_size", 11)
	_btn_vender.pressed.connect(_ao_vender_direto)
	rod.add_child(_btn_vender)

	var btn_f := Button.new()
	btn_f.name = "BtnFecharNegociacao"
	btn_f.text = "Fechar"
	btn_f.custom_minimum_size = Vector2(120, 36)
	btn_f.add_theme_font_size_override("font_size", 11)
	btn_f.pressed.connect(fechar)
	rod.add_child(btn_f)


func _input(ev: InputEvent) -> void:
	if not visible:
		return
	if ev.is_action_pressed("ui_cancel"):
		fechar()
		get_viewport().set_input_as_handled()


func _aliados_vivos() -> Array[PlayerCharacter]:
	var lista: Array[PlayerCharacter] = []
	if _run == null:
		return lista
	for m in _run.party_vivos():
		if m != null and not m.eh_protagonista:
			lista.append(m)
	return lista


func _npc_atual() -> PlayerCharacter:
	var lista := _aliados_vivos()
	if lista.is_empty():
		return null
	_npc_idx = clampi(_npc_idx, 0, lista.size() - 1)
	return lista[_npc_idx]


func abrir(run, npc_inicial: PlayerCharacter = null) -> void:
	_run = run
	if _run != null:
		_run.selecionar_integrante(0)
	_item_npc_sel = {}
	_itens_jogador_sel.clear()
	_ouro_oferta = 0
	_lbl_feedback.text = ""
	var aliados := _aliados_vivos()
	_npc_idx = 0
	if npc_inicial != null:
		for i in aliados.size():
			if aliados[i] == npc_inicial or aliados[i].id == npc_inicial.id:
				_npc_idx = i
				break
	visible = true
	var am_o := get_node_or_null("/root/AudioManager")
	if am_o != null:
		am_o.tocar_ui("ui_open")
	atualizar()


func fechar() -> void:
	if not visible:
		return
	visible = false
	var am_c := get_node_or_null("/root/AudioManager")
	if am_c != null:
		am_c.tocar_ui("ui_close")
	fechado.emit()


func atualizar() -> void:
	if _run == null:
		return
	var prot: PlayerCharacter = _run.protagonista()
	var aliados := _aliados_vivos()

	# Limpa abas de NPCs
	for ch in _box_abas_npc.get_children():
		_box_abas_npc.remove_child(ch)
		ch.queue_free()

	if aliados.is_empty():
		_lbl_info_npc.text = "Nenhum aliado NPC no grupo."
		_lbl_avaliacao.text = "Contrate até 3 aliados na Taverna para negociar itens da partilha de loot."
		_btn_propor.disabled = true
		_btn_vender.disabled = true
		_btn_preco_justo.disabled = true
		return

	for i in aliados.size():
		var al: PlayerCharacter = aliados[i]
		var b := Button.new()
		b.custom_minimum_size = Vector2(210, 32)
		b.add_theme_font_size_override("font_size", 10)
		b.icon = CharacterArt.textura_classe(al.classe_id)
		b.expand_icon = true
		b.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		b.text = "%s (%s · PT %d · %d g)" % [al.nome, al.classe_base.left(4), al.total_power(), al.ouro_pessoal]
		var ativo := i == _npc_idx
		b.add_theme_stylebox_override("normal", ThemeFactory.estilo_aba(ativo))
		var idx_a := i
		b.pressed.connect(func() -> void:
			_npc_idx = idx_a
			_item_npc_sel = {}
			_itens_jogador_sel.clear()
			_ouro_oferta = 0
			_lbl_feedback.text = ""
			atualizar()
		)
		_box_abas_npc.add_child(b)

	var npc := _npc_atual()
	if npc == null or prot == null:
		return

	# Valida seleções existentes
	if not _item_npc_sel.is_empty() and not npc.saque_obtido.has(_item_npc_sel):
		_item_npc_sel = {}
	var sel_validas: Array[Dictionary] = []
	for s_j in _itens_jogador_sel:
		if prot.inventario.mochila.has(s_j):
			sel_validas.append(s_j)
	_itens_jogador_sel = sel_validas
	_ouro_oferta = clampi(_ouro_oferta, 0, int(_run.ouro))

	_lbl_info_npc.text = "%s (%s · Nv.%d) · Total Power: %d · Ouro pessoal: %d g · Inventário privado (exibindo apenas itens da partilha de loot)" % [
		npc.nome, npc.classe_base, npc.nivel, npc.total_power(), npc.ouro_pessoal
	]
	_lbl_info_jogador.text = "Seu Ouro: %d g · Mochila: %d pilha(s) · Clique para incluir/remover na troca" % [
		int(_run.ouro), prot.inventario.mochila.size()
	]

	# Lista de espólio do NPC
	for ch in _lista_npc.get_children():
		_lista_npc.remove_child(ch)
		ch.queue_free()

	if npc.saque_obtido.is_empty():
		var lv := ThemeFactory.rotulo(
			"%s ainda não possui itens excedentes da partilha de loot.\nVocê ainda pode selecionar 1 item da sua mochila à direita para vendê-lo a %s." % [npc.nome, npc.nome],
			10,
			ThemeFactory.COR_TEXTO_FRACO
		)
		lv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_lista_npc.add_child(lv)
	else:
		for ent_n_raw in npc.saque_obtido:
			var ent_n: Dictionary = ent_n_raw
			var iid := String(ent_n.get("id", ""))
			var qtd := Inventory.quantidade(ent_n)
			var nome_n := FoodDB.rotulo_comida(ent_n) if FoodDB.eh_comida(iid) else ItemDB.nome(iid)
			var eval_item := npc.avaliar_proposta_negociacao(ent_n, [], 0)
			var pedido := int(eval_item.get("valor_pedido", ItemDB.valor_ouro(iid)))
			var selecionado := ent_n == _item_npc_sel
			var b_n := Button.new()
			b_n.custom_minimum_size = Vector2(0, 32)
			b_n.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b_n.add_theme_font_size_override("font_size", 10)
			var pref := "▶ " if selecionado else "   "
			var q_txt := " x%d" % qtd if qtd > 1 else ""
			var dp_txt := ""
			if ItemDB.equipavel(iid):
				var dp := prot.calcular_delta_total_power(ent_n)
				if bool(dp.get("valido", false)):
					var dval := int(dp.get("delta", 0))
					dp_txt = " · Seu PT %s%d" % ["+" if dval > 0 else "", dval]
			b_n.text = "%s%s%s  ·  ~%d g%s" % [pref, nome_n, q_txt, pedido, dp_txt]
			b_n.add_theme_stylebox_override("normal", ThemeFactory.estilo_aba(selecionado))
			var ref_n: Dictionary = ent_n
			b_n.pressed.connect(func() -> void:
				_item_npc_sel = {} if _item_npc_sel == ref_n else ref_n
				_lbl_feedback.text = ""
				atualizar()
			)
			_lista_npc.add_child(b_n)

	# Lista da mochila do jogador
	for ch in _lista_jogador.get_children():
		_lista_jogador.remove_child(ch)
		ch.queue_free()

	if prot.inventario.mochila.is_empty():
		_lista_jogador.add_child(ThemeFactory.rotulo("Sua mochila está vazia.", 10, ThemeFactory.COR_TEXTO_FRACO))
	else:
		for ent_j_raw in prot.inventario.mochila:
			var ent_j: Dictionary = ent_j_raw
			var iid_j := String(ent_j.get("id", ""))
			var qtd_j := Inventory.quantidade(ent_j)
			var nome_j := FoodDB.rotulo_comida(ent_j) if FoodDB.eh_comida(iid_j) else ItemDB.nome(iid_j)
			var util_j := npc.utilidade_item_para_classe(ent_j)
			var val_p := int(util_j.get("valor_percebido", 0))
			var tag_up := " ★UPGRADE +%d PT" % int(util_j.get("delta_power", 0)) if bool(util_j.get("eh_upgrade", false)) else ""
			var sel_j := _itens_jogador_sel.has(ent_j)
			var b_j := Button.new()
			b_j.custom_minimum_size = Vector2(0, 30)
			b_j.alignment = HORIZONTAL_ALIGNMENT_LEFT
			b_j.add_theme_font_size_override("font_size", 10)
			var q_j_txt := " x%d" % qtd_j if qtd_j > 1 else ""
			b_j.text = "%s%s%s  ·  vale ~%d g%s" % ["[✓] " if sel_j else "[ ] ", nome_j, q_j_txt, val_p, tag_up]
			b_j.add_theme_stylebox_override("normal", ThemeFactory.estilo_aba(sel_j))
			if bool(util_j.get("eh_upgrade", false)):
				b_j.add_theme_color_override("font_color", Color(0.55, 0.92, 0.56))
			var ref_j: Dictionary = ent_j
			b_j.pressed.connect(func() -> void:
				if _itens_jogador_sel.has(ref_j):
					_itens_jogador_sel.erase(ref_j)
				else:
					_itens_jogador_sel.append(ref_j)
				_lbl_feedback.text = ""
				atualizar()
			)
			_lista_jogador.add_child(b_j)

	_atualizar_avaliacao()


func _ajustar_ouro(delta: int) -> void:
	if _run == null:
		return
	_ouro_oferta = clampi(_ouro_oferta + delta, 0, int(_run.ouro))
	_atualizar_avaliacao()


func _definir_ouro_justo() -> void:
	var npc := _npc_atual()
	if npc == null or _run == null or _item_npc_sel.is_empty():
		return
	var eval_sem_ouro := npc.avaliar_proposta_negociacao(_item_npc_sel, _itens_jogador_sel, 0)
	var falta := maxi(0, int(eval_sem_ouro.get("valor_pedido", 0)) - int(eval_sem_ouro.get("valor_oferecido", 0)))
	_ouro_oferta = clampi(falta, 0, int(_run.ouro))
	_atualizar_avaliacao()


func _atualizar_avaliacao() -> void:
	var npc := _npc_atual()
	_lbl_ouro_oferta.text = "Ouro na oferta: %d / %d g" % [_ouro_oferta, int(_run.ouro) if _run != null else 0]
	if npc == null:
		_btn_propor.disabled = true
		_btn_vender.disabled = true
		_btn_preco_justo.disabled = true
		return

	_btn_preco_justo.disabled = _item_npc_sel.is_empty()

	if _item_npc_sel.is_empty():
		_btn_propor.disabled = true
		if _itens_jogador_sel.size() == 1:
			var ev_v := npc.avaliar_proposta_negociacao({}, _itens_jogador_sel, 0)
			var aceita_v := bool(ev_v.get("aceita", false))
			_btn_vender.disabled = not aceita_v
			_btn_vender.text = "Vender por +%d g" % int(ev_v.get("valor_pedido", 0)) if aceita_v else "Venda Recusada"
			_lbl_avaliacao.text = String(ev_v.get("motivo", ""))
			_lbl_avaliacao.add_theme_color_override("font_color", Color(0.55, 0.90, 0.56) if aceita_v else Color(0.92, 0.58, 0.42))
		else:
			_btn_vender.disabled = true
			_btn_vender.text = "Vender Item Selecionado ao Aliado"
			_lbl_avaliacao.text = "Selecione um item do espólio de %s à esquerda para comprar/trocar, ou selecione 1 item da sua mochila para vendê-lo." % npc.nome
			_lbl_avaliacao.add_theme_color_override("font_color", ThemeFactory.COR_TEXTO_FRACO)
		return

	_btn_vender.disabled = true
	var ev := npc.avaliar_proposta_negociacao(_item_npc_sel, _itens_jogador_sel, _ouro_oferta)
	var aceita := bool(ev.get("aceita", false))
	_lbl_avaliacao.text = String(ev.get("motivo", ""))
	_lbl_avaliacao.add_theme_color_override("font_color", Color(0.55, 0.90, 0.56) if aceita else Color(0.94, 0.62, 0.36))
	_btn_propor.disabled = (_ouro_oferta <= 0 and _itens_jogador_sel.is_empty())
	var modo_lbl := "COMPRAR POR %d g" % _ouro_oferta if _itens_jogador_sel.is_empty() else (
		"PROPOR TROCA (%d item%s%s)" % [_itens_jogador_sel.size(), "" if _itens_jogador_sel.size() == 1 else "ns", " + %d g" % _ouro_oferta if _ouro_oferta > 0 else ""]
	)
	_btn_propor.text = modo_lbl


func _ao_propor() -> void:
	var npc := _npc_atual()
	if _run == null or npc == null or _item_npc_sel.is_empty():
		return
	var res: Dictionary = _run.executar_negociacao_npc(npc, _item_npc_sel, _itens_jogador_sel, _ouro_oferta)
	_lbl_feedback.text = String(res.get("texto", ""))
	_lbl_feedback.add_theme_color_override("font_color", Color(0.55, 0.92, 0.56) if bool(res.get("ok", false)) else Color(0.95, 0.42, 0.36))
	if bool(res.get("ok", false)):
		_item_npc_sel = {}
		_itens_jogador_sel.clear()
		_ouro_oferta = 0
		negociacao_concluida.emit(res)
	atualizar()


func _ao_vender_direto() -> void:
	var npc := _npc_atual()
	if _run == null or npc == null or _itens_jogador_sel.size() != 1:
		return
	var res: Dictionary = _run.vender_item_para_aliado(_itens_jogador_sel[0], npc)
	_lbl_feedback.text = String(res.get("texto", ""))
	_lbl_feedback.add_theme_color_override("font_color", Color(0.55, 0.92, 0.56) if bool(res.get("ok", false)) else Color(0.95, 0.42, 0.36))
	if bool(res.get("ok", false)):
		_itens_jogador_sel.clear()
		negociacao_concluida.emit(res)
	atualizar()

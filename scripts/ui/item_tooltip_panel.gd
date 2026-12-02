class_name ItemTooltipPanel
extends PanelContainer
## Tooltip comparativo Dark Fantasy: exibe atributos, durabilidade, raridade e
## comparação direta com o item equipado (ganhos em verde, perdas em vermelho).

var _col: VBoxContainer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 95
	visible = false
	custom_minimum_size = Vector2(268, 0)
	add_theme_stylebox_override("panel", ThemeFactory.estilo_tooltip())
	_col = VBoxContainer.new()
	_col.add_theme_constant_override("separation", 4)
	_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_col)


func _process(_delta: float) -> void:
	if not visible:
		return
	var vp := get_viewport_rect().size
	var pos := get_viewport().get_mouse_position() + Vector2(18, 16)
	var tam := size
	if pos.x + tam.x > vp.x - 12.0:
		pos.x = get_viewport().get_mouse_position().x - tam.x - 14.0
	if pos.y + tam.y > vp.y - 12.0:
		pos.y = vp.y - tam.y - 12.0
	global_position = Vector2(maxf(8.0, pos.x), maxf(8.0, pos.y))


func ocultar() -> void:
	visible = false


func mostrar_bloqueio(slot_id: String) -> void:
	_limpar()
	var braco := "Braço Direito" if slot_id == "mao_principal" else "Braço Esquerdo"
	_add_lbl("SLOT BLOQUEADO", 12, Color(0.94, 0.30, 0.26))
	_add_lbl("%s amputado. Impossível equipar itens em %s até regenerar o membro na Catedral." % [
		braco, String(ItemDB.NOMES_SLOTS.get(slot_id, slot_id))
	], 10, ThemeFactory.COR_TEXTO)
	visible = true


func mostrar_item(entrada: Dictionary, p: PlayerCharacter, origem: String) -> void:
	if entrada.is_empty() or p == null:
		ocultar()
		return
	_limpar()

	var id := String(entrada.get("id", ""))
	var identificado := bool(entrada.get("identificado", true))
	var amaldicoado := bool(entrada.get("amaldicoado", false))

	if not identificado:
		_add_lbl("Item Não-Identificado", 13, Color(0.92, 0.42, 0.34) if amaldicoado else ThemeFactory.COR_DESTAQUE)
		_add_lbl("Risco de maldição. Clique para identificar ou arraste para equipar às cegas.", 10, ThemeFactory.COR_TEXTO_FRACO)
		visible = true
		return

	var rar := ItemDB.raridade(id)
	var cor_rar := ItemDB.cor_raridade(id)
	var nome_txt := FoodDB.rotulo_comida(entrada) if FoodDB.eh_comida(id) else ItemDB.nome(id)
	if id == "mapa_cadaver":
		nome_txt = String(entrada.get("nome_exibicao", "Mapa Rabiscado"))
	var qtd_ent := Inventory.quantidade(entrada)
	if qtd_ent > 1:
		nome_txt += "  (x%d)" % qtd_ent
	_add_lbl(nome_txt, 13, cor_rar.lightened(0.18))

	var slot_item := ItemDB.slot(id)
	var slot_nome := String(ItemDB.NOMES_SLOTS.get(slot_item, ItemDB.tipo(id).capitalize()))
	_add_lbl("%s  ·  %s  ·  %.1f kg  ·  %d ouro" % [
		ItemDB.nome_raridade(rar), slot_nome, ItemDB.peso(id, entrada), ItemDB.valor_ouro(id)
	], 9, ThemeFactory.COR_TEXTO_FRACO)

	var desc := ItemDB.descricao(id)
	if desc != "":
		_add_lbl(desc, 10, ThemeFactory.COR_TEXTO)

	if ItemDB.tem_durabilidade(id):
		var est_d := Inventory.estado_durabilidade(entrada)
		var cor_d: Color = est_d.get("cor", ThemeFactory.COR_TEXTO)
		_add_lbl("Durabilidade: %s (reparo ~%d g)" % [
			Inventory.texto_durabilidade(entrada), Inventory.calcular_custo_reparo(entrada)
		], 10, cor_d)

	var apt := ItemDB.aptidao(id)
	if not apt.is_empty():
		var a_k := String(apt.get("atributo", ""))
		var a_v := int(apt.get("valor", 0))
		var atende := p.atributo_efetivo(a_k) >= a_v
		_add_lbl("Aptidão: %s %d (%s)" % [a_k, a_v, "atendida" if atende else "-15% dano"], 10, Color(0.50, 0.78, 0.54) if atende else Color(0.92, 0.44, 0.34))

	if amaldicoado:
		_add_lbl("⚠ Amaldiçoado: drena Sanidade enquanto equipado.", 10, Color(0.94, 0.30, 0.28))

	# Comparativo dinâmico quando o item está na mochila e é equipável
	if origem == "mochila" and ItemDB.equipavel(id) and p.inventario != null:
		if Inventory.slot_bloqueado_por_amputacao(slot_item, p.membros_intactos):
			_add_lbl("✕ Braço amputado: não pode equipar em %s." % slot_nome, 10, Color(0.94, 0.30, 0.28))
		else:
			_adicionar_comparativo(entrada, id, slot_item, p)

	if origem == "equipamento":
		_add_lbl("Clique ou arraste para a mochila para desequipar.", 9, ThemeFactory.COR_TEXTO_FRACO)
	elif ItemDB.equipavel(id):
		_add_lbl("Clique ou arraste para o corpo para equipar.", 9, ThemeFactory.COR_TEXTO_FRACO)
	elif ItemDB.usa(id):
		_add_lbl("Clique para usar / consumir.", 9, ThemeFactory.COR_TEXTO_FRACO)

	visible = true


func _adicionar_comparativo(entrada_nova: Dictionary, id_novo: String, slot_item: String, p: PlayerCharacter) -> void:
	var atual: Dictionary = p.inventario.entrada_equipada(slot_item)
	var id_atual := String(atual.get("id", ""))
	_col.add_child(HSeparator.new())
	var cab := "COMPARAÇÃO vs. %s" % (ItemDB.nome(id_atual) if id_atual != "" else "Slot Vazio")
	_add_lbl(cab, 9, ThemeFactory.COR_DESTAQUE)

	var bonus_novo := ItemDB.bonus(id_novo)
	var bonus_atual := ItemDB.bonus(id_atual) if id_atual != "" else {}
	var houve_diff := false

	for attr in ["FOR", "VIT", "AGI", "INT", "PER"]:
		var d := int(bonus_novo.get(attr, 0)) - int(bonus_atual.get(attr, 0))
		if d != 0:
			houve_diff = true
			var cor := Color(0.42, 0.86, 0.48) if d > 0 else Color(0.94, 0.34, 0.30)
			_add_lbl("%s%d %s" % ["+" if d > 0 else "", d, attr], 10, cor)

	var def_nova := ItemDB.defesa_item(id_novo) * float(Inventory.estado_durabilidade(entrada_nova).get("mult", 1.0))
	var def_atual := (ItemDB.defesa_item(id_atual) * float(Inventory.estado_durabilidade(atual).get("mult", 1.0))) if id_atual != "" else 0.0
	var d_def := roundi((def_nova - def_atual) * 100.0)
	if d_def != 0:
		houve_diff = true
		var cor_def := Color(0.42, 0.86, 0.48) if d_def > 0 else Color(0.94, 0.34, 0.30)
		_add_lbl("%s%d%% Defesa" % ["+" if d_def > 0 else "", d_def], 10, cor_def)

	var delta_info: Dictionary = p.calcular_delta_total_power(entrada_nova)
	var d_pwr := int(delta_info.get("delta", 0))
	var tp_atual := int(delta_info.get("atual", p.total_power()))
	var tp_novo := int(delta_info.get("novo", tp_atual))
	if bool(delta_info.get("valido", false)):
		houve_diff = true
		var cor_p := Color(0.42, 0.86, 0.48) if d_pwr > 0 else (Color(0.94, 0.34, 0.30) if d_pwr < 0 else ThemeFactory.COR_TEXTO_FRACO)
		var sinal_p := "+" if d_pwr > 0 else ""
		_add_lbl("Total Power: %d → %d (%s%d)" % [tp_atual, tp_novo, sinal_p, d_pwr], 10, cor_p)
	else:
		var pwr_novo := _estimar_poder_item(entrada_nova, id_novo)
		var pwr_atual := _estimar_poder_item(atual, id_atual) if id_atual != "" else 0
		var d_est := pwr_novo - pwr_atual
		if d_est != 0:
			houve_diff = true
			var cor_p2 := Color(0.42, 0.86, 0.48) if d_est > 0 else Color(0.94, 0.34, 0.30)
			_add_lbl("%s%d Total Power" % ["+" if d_est > 0 else "", d_est], 10, cor_p2)

	if not houve_diff:
		_add_lbl("Mesmos atributos base do item atual.", 10, ThemeFactory.COR_TEXTO_FRACO)


static func _estimar_poder_item(ent: Dictionary, iid: String) -> int:
	if iid == "" or ent.is_empty() or Inventory.item_quebrado(ent):
		return 0
	var dur := Inventory.durabilidade_ratio(ent)
	var b := ItemDB.bonus(iid)
	var soma_b := 0
	for k in b:
		soma_b += int(b[k])
	var pwr := float(soma_b) * 4.0 + ItemDB.defesa_item(iid) * 180.0 * dur + float(ItemDB.valor_ouro(iid)) * 0.22 * dur
	if ItemDB.nomeado(iid):
		pwr += 20.0
	return roundi(pwr)


func _limpar() -> void:
	for filho in _col.get_children():
		_col.remove_child(filho)
		filho.queue_free()


func _add_lbl(txt: String, tam: int, cor: Color) -> void:
	var l := ThemeFactory.rotulo(txt, tam, cor)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_child(l)

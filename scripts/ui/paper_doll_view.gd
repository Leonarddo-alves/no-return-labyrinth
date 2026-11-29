class_name PaperDollView
extends Control
## Silhueta interativa estilo Diablo + HUD anatômica de 6 regiões (Cabeça, Tronco,
## Braço Esq., Braço Dir., Perna Esq., Perna Dir.) cercada pelos 6 slots de equipamento.

signal slot_clicado(slot_id: String, entrada: Dictionary)
signal slot_hover_iniciou(slot_id: String, entrada: Dictionary)
signal slot_hover_saiu
signal item_solto_no_slot(dados_drag: Dictionary, slot_id: String)

var _player: PlayerCharacter = null
var _slots: Dictionary = {}
var _legenda: Label


func _ready() -> void:
	custom_minimum_size = Vector2(360, 296)
	_montar_slots()


func _montar_slots() -> void:
	if not _slots.is_empty():
		return
	var layout := {
		"elmo": Vector2(10, 14),
		"armadura": Vector2(10, 102),
		"mao_principal": Vector2(10, 190),
		"colar": Vector2(256, 14),
		"anel": Vector2(256, 102),
		"mao_secundaria": Vector2(256, 190),
	}
	var rotulos := {
		"elmo": "Elmo",
		"colar": "Colar",
		"armadura": "Armadura",
		"mao_principal": "Mão Prin.",
		"mao_secundaria": "Mão Sec.",
		"anel": "Anel",
	}
	for slot_id in layout:
		var card := ItemSlotCard.new()
		card.position = layout[slot_id]
		card.configurar("equipamento", slot_id, {}, String(rotulos[slot_id]), false, "", Vector2(94, 78))
		card.clicado.connect(func(_o: String, sid: String, ent: Dictionary) -> void:
			slot_clicado.emit(sid, ent)
		)
		card.hover_iniciou.connect(func(_o: String, sid: String, ent: Dictionary) -> void:
			slot_hover_iniciou.emit(sid, ent)
		)
		card.hover_saiu.connect(func() -> void:
			slot_hover_saiu.emit()
		)
		card.soltou_item.connect(func(dados: Dictionary, _do: String, ds: String) -> void:
			item_solto_no_slot.emit(dados, ds)
		)
		add_child(card)
		_slots[slot_id] = card

	_legenda = ThemeFactory.rotulo("", 9, ThemeFactory.COR_TEXTO_FRACO)
	_legenda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_legenda.position = Vector2(6, 274)
	_legenda.size = Vector2(348, 20)
	add_child(_legenda)


func atualizar(p: PlayerCharacter) -> void:
	_player = p
	if _slots.is_empty():
		_montar_slots()
	if p == null or p.inventario == null:
		return
	var rotulos := {
		"elmo": "Elmo",
		"colar": "Colar",
		"armadura": "Armadura",
		"mao_principal": "Mão Prin.",
		"mao_secundaria": "Mão Sec.",
		"anel": "Anel",
	}
	for slot_id in _slots:
		var card: ItemSlotCard = _slots[slot_id]
		var bloq := Inventory.slot_bloqueado_por_amputacao(slot_id, p.membros_intactos)
		var ent := p.inventario.entrada_equipada(slot_id)
		card.configurar("equipamento", slot_id, ent, String(rotulos[slot_id]), bloq, "Braço amputado", Vector2(94, 78))

	var partes_txt := "Cabeça: OK · Tronco: %s · Br.D: %s · Br.E: %s · Pn.D: %s · Pn.E: %s" % [
		"Ferido" if p.ferimentos.has("sangramento") else "OK",
		"OK" if p.membro_intacto("braco_dir") else "AMP",
		"OK" if p.membro_intacto("braco_esq") else "AMP",
		"OK" if p.membro_intacto("perna_dir") else "AMP",
		"OK" if p.membro_intacto("perna_esq") else "AMP",
	]
	_legenda.text = partes_txt
	_legenda.add_theme_color_override("font_color", Color(0.92, 0.38, 0.32) if p.membros_perdidos() > 0 else ThemeFactory.COR_TEXTO_FRACO)
	queue_redraw()


func _draw() -> void:
	var cx := 180.0
	var cy := 134.0

	# Círculo rúnico sutil atrás da silhueta
	draw_circle(Vector2(cx, cy), 68.0, Color(0.06, 0.055, 0.072, 0.55))
	draw_arc(Vector2(cx, cy), 68.0, 0.0, TAU, 36, Color(0.42, 0.34, 0.20, 0.45), 1.5)

	var intacto := Color(0.36, 0.42, 0.44, 0.92)
	var ferido := Color(0.84, 0.56, 0.24, 0.95)
	var amputado := Color(0.72, 0.16, 0.16, 0.85)
	var borda := Color(0.76, 0.64, 0.38, 0.85)

	var tem_sang := _player != null and _player.ferimentos.has("sangramento")
	var cor_cabeca := intacto
	var cor_tronco := ferido if tem_sang else intacto
	var cor_bd := intacto if (_player == null or _player.membro_intacto("braco_dir")) else amputado
	var cor_be := intacto if (_player == null or _player.membro_intacto("braco_esq")) else amputado
	var cor_pd := intacto if (_player == null or _player.membro_intacto("perna_dir")) else amputado
	var cor_pe := intacto if (_player == null or _player.membro_intacto("perna_esq")) else amputado

	# Cabeça
	draw_circle(Vector2(cx, 54.0), 17.0, cor_cabeca)
	draw_arc(Vector2(cx, 54.0), 17.0, 0.0, TAU, 24, borda, 1.5)

	# Tronco
	var rect_tronco := Rect2(cx - 21.0, 76.0, 42.0, 76.0)
	draw_rect(rect_tronco, cor_tronco, true)
	draw_rect(rect_tronco, borda, false, 1.5)

	# Braço Direito (à esquerda na silhueta frontal — ligado à Mão Principal)
	var rect_bd := Rect2(cx - 43.0, 80.0, 17.0, 68.0)
	draw_rect(rect_bd, cor_bd, true)
	draw_rect(rect_bd, borda, false, 1.3)
	if cor_bd == amputado:
		draw_line(rect_bd.position, rect_bd.end, Color(1.0, 0.35, 0.30), 2.5)
		draw_line(Vector2(rect_bd.end.x, rect_bd.position.y), Vector2(rect_bd.position.x, rect_bd.end.y), Color(1.0, 0.35, 0.30), 2.5)

	# Braço Esquerdo (à direita na silhueta frontal — ligado à Mão Secundária)
	var rect_be := Rect2(cx + 26.0, 80.0, 17.0, 68.0)
	draw_rect(rect_be, cor_be, true)
	draw_rect(rect_be, borda, false, 1.3)
	if cor_be == amputado:
		draw_line(rect_be.position, rect_be.end, Color(1.0, 0.35, 0.30), 2.5)
		draw_line(Vector2(rect_be.end.x, rect_be.position.y), Vector2(rect_be.position.x, rect_be.end.y), Color(1.0, 0.35, 0.30), 2.5)

	# Perna Direita
	var rect_pd := Rect2(cx - 20.0, 157.0, 17.0, 82.0)
	draw_rect(rect_pd, cor_pd, true)
	draw_rect(rect_pd, borda, false, 1.3)
	if cor_pd == amputado:
		draw_line(rect_pd.position, rect_pd.end, Color(1.0, 0.35, 0.30), 2.5)

	# Perna Esquerda
	var rect_pe := Rect2(cx + 3.0, 157.0, 17.0, 82.0)
	draw_rect(rect_pe, cor_pe, true)
	draw_rect(rect_pe, borda, false, 1.3)
	if cor_pe == amputado:
		draw_line(rect_pe.position, rect_pe.end, Color(1.0, 0.35, 0.30), 2.5)

	# Linhas sutis conectando os slots aos respectivos membros
	var cor_linha := Color(0.50, 0.42, 0.26, 0.45)
	draw_line(Vector2(104, 52), Vector2(cx - 17, 52), cor_linha, 1.0)      # Elmo -> Cabeça
	draw_line(Vector2(104, 140), Vector2(cx - 21, 118), cor_linha, 1.0)    # Armadura -> Tronco
	draw_line(Vector2(104, 224), Vector2(cx - 34, 148), cor_linha, 1.0)    # Mão Prin -> Braço Dir
	draw_line(Vector2(256, 52), Vector2(cx + 12, 74), cor_linha, 1.0)      # Colar -> Pescoço
	draw_line(Vector2(256, 140), Vector2(cx + 43, 128), cor_linha, 1.0)    # Anel -> Mão Esq
	draw_line(Vector2(256, 224), Vector2(cx + 34, 148), cor_linha, 1.0)    # Mão Sec -> Braço Esq

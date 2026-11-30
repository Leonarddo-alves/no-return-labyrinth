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

	var resumo_curto := func(pid: String) -> String:
		var est := p.estado_anatomico(pid)
		var nv := String(est.get("nivel", "intacto"))
		if nv == "amputado":
			return "AMP"
		if nv == "critico":
			return "CRIT"
		if nv == "ferido":
			return "FER"
		return "OK"
	var partes_txt := "Cab: %s · Trn: %s · Br.D: %s · Br.E: %s · Pn.D: %s · Pn.E: %s" % [
		resumo_curto.call("cabeca"),
		resumo_curto.call("tronco"),
		resumo_curto.call("braco_dir"),
		resumo_curto.call("braco_esq"),
		resumo_curto.call("perna_dir"),
		resumo_curto.call("perna_esq"),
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

	var intacto := Color(0.28, 0.66, 0.38, 0.92)
	var borda := Color(0.76, 0.64, 0.38, 0.85)

	var est_cab := _player.estado_anatomico("cabeca") if _player != null else {"nivel": "intacto", "cor": intacto}
	var est_trn := _player.estado_anatomico("tronco") if _player != null else {"nivel": "intacto", "cor": intacto}
	var est_bd := _player.estado_anatomico("braco_dir") if _player != null else {"nivel": "intacto", "cor": intacto}
	var est_be := _player.estado_anatomico("braco_esq") if _player != null else {"nivel": "intacto", "cor": intacto}
	var est_pd := _player.estado_anatomico("perna_dir") if _player != null else {"nivel": "intacto", "cor": intacto}
	var est_pe := _player.estado_anatomico("perna_esq") if _player != null else {"nivel": "intacto", "cor": intacto}

	# Cabeça
	draw_circle(Vector2(cx, 54.0), 17.0, est_cab.get("cor", intacto))
	draw_arc(Vector2(cx, 54.0), 17.0, 0.0, TAU, 24, borda, 1.5)

	# Tronco
	var rect_tronco := Rect2(cx - 21.0, 76.0, 42.0, 76.0)
	draw_rect(rect_tronco, est_trn.get("cor", intacto), true)
	draw_rect(rect_tronco, borda, false, 1.5)

	# Braço Direito (à esquerda na silhueta frontal — ligado à Mão Principal)
	var rect_bd := Rect2(cx - 43.0, 80.0, 17.0, 68.0)
	draw_rect(rect_bd, est_bd.get("cor", intacto), true)
	draw_rect(rect_bd, borda, false, 1.3)
	if String(est_bd.get("nivel", "")) == "amputado":
		_desenhar_amputado(rect_bd)

	# Braço Esquerdo (à direita na silhueta frontal — ligado à Mão Secundária)
	var rect_be := Rect2(cx + 26.0, 80.0, 17.0, 68.0)
	draw_rect(rect_be, est_be.get("cor", intacto), true)
	draw_rect(rect_be, borda, false, 1.3)
	if String(est_be.get("nivel", "")) == "amputado":
		_desenhar_amputado(rect_be)

	# Perna Direita
	var rect_pd := Rect2(cx - 20.0, 157.0, 17.0, 82.0)
	draw_rect(rect_pd, est_pd.get("cor", intacto), true)
	draw_rect(rect_pd, borda, false, 1.3)
	if String(est_pd.get("nivel", "")) == "amputado":
		_desenhar_amputado(rect_pd)

	# Perna Esquerda
	var rect_pe := Rect2(cx + 3.0, 157.0, 17.0, 82.0)
	draw_rect(rect_pe, est_pe.get("cor", intacto), true)
	draw_rect(rect_pe, borda, false, 1.3)
	if String(est_pe.get("nivel", "")) == "amputado":
		_desenhar_amputado(rect_pe)

	# Linhas sutis conectando os slots aos respectivos membros
	var cor_linha := Color(0.50, 0.42, 0.26, 0.45)
	draw_line(Vector2(104, 52), Vector2(cx - 17, 52), cor_linha, 1.0)      # Elmo -> Cabeça
	draw_line(Vector2(104, 140), Vector2(cx - 21, 118), cor_linha, 1.0)    # Armadura -> Tronco
	draw_line(Vector2(104, 224), Vector2(cx - 34, 148), cor_linha, 1.0)    # Mão Prin -> Braço Dir
	draw_line(Vector2(256, 52), Vector2(cx + 12, 74), cor_linha, 1.0)      # Colar -> Pescoço
	draw_line(Vector2(256, 140), Vector2(cx + 43, 128), cor_linha, 1.0)    # Anel -> Mão Esq
	draw_line(Vector2(256, 224), Vector2(cx + 34, 148), cor_linha, 1.0)    # Mão Sec -> Braço Esq


func _desenhar_amputado(r: Rect2) -> void:
	draw_line(r.position, r.end, Color(0.95, 0.24, 0.20), 2.2)
	draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), Color(0.95, 0.24, 0.20), 2.2)
	var c := r.get_center()
	draw_arc(Vector2(c.x, c.y - 2.0), 3.4, PI, TAU, 10, Color(0.86, 0.84, 0.78), 1.5)
	draw_rect(Rect2(c.x - 4.5, c.y - 1.0, 9.0, 7.0), Color(0.78, 0.74, 0.64), true)

class_name AnatomyUI
extends PanelContainer
## HUD Anatômica Visual (6 partes: Cabeça, Tronco, Braço Esq., Braço Dir., Perna Esq., Perna Dir.).
## Substitui a lista de texto "MEMBROS" com silhueta estilizada dark fantasy, mapeamento de cores
## por integridade/ferimentos/amputação, tooltip detalhado no hover e clique para aplicar consumível.

signal tratamento_aplicado(parte_id: String, resultado: Dictionary)

@export var modo_compacto: bool = false
@export var modo_miniatura: bool = false

var _player: PlayerCharacter = null
var _hover_parte: String = ""
var _classe_retrato: String = ""

var _cabecalho_box: HBoxContainer
var _retrato: TextureRect
var _lbl_cabecalho: Label
var _lbl_classe: Label
var _lbl_bandagens: Label
var _lbl_dica: Label
var _canvas: Control
var _tooltip_box: PanelContainer
var _tooltip_titulo: Label
var _tooltip_corpo: Label
var _tooltip_acao: Label


func _ready() -> void:
	_construir_layout()


func configurar_compacto(ativo: bool) -> void:
	modo_compacto = ativo
	modo_miniatura = false
	_aplicar_dimensoes_modo()


func configurar_miniatura(ativo: bool) -> void:
	modo_miniatura = ativo
	if ativo:
		modo_compacto = true
	_aplicar_dimensoes_modo()


func _aplicar_dimensoes_modo() -> void:
	if _cabecalho_box != null:
		_cabecalho_box.visible = not modo_miniatura
	if _lbl_dica != null:
		_lbl_dica.visible = not modo_miniatura
	if modo_miniatura:
		var est_min := StyleBoxFlat.new()
		est_min.bg_color = Color(0.032, 0.034, 0.044, 0.90)
		est_min.border_color = Color(0.42, 0.34, 0.22, 0.80)
		est_min.set_border_width_all(1)
		est_min.set_corner_radius_all(3)
		est_min.content_margin_left = 3
		est_min.content_margin_right = 3
		est_min.content_margin_top = 3
		est_min.content_margin_bottom = 3
		add_theme_stylebox_override("panel", est_min)
		if _canvas != null:
			_canvas.custom_minimum_size = Vector2(68, 84)
		custom_minimum_size = Vector2(74, 90)
	else:
		if _canvas != null:
			_canvas.custom_minimum_size = Vector2(184, 118) if modo_compacto else Vector2(204, 140)
		custom_minimum_size = Vector2(206, 172) if modo_compacto else Vector2(224, 196)
	if _canvas != null:
		_canvas.queue_redraw()


func _construir_layout() -> void:
	if _canvas != null:
		return
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.042, 0.044, 0.056, 0.94)
	estilo.border_color = Color(0.46, 0.37, 0.24, 0.85)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(4)
	estilo.content_margin_left = 8
	estilo.content_margin_right = 8
	estilo.content_margin_top = 6
	estilo.content_margin_bottom = 6
	add_theme_stylebox_override("panel", estilo)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	add_child(col)

	# Cabeçalho: Retrato + Nome & Classe ativa + contador de Bandagens
	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 6)
	_cabecalho_box = cab
	col.add_child(cab)

	_retrato = TextureRect.new()
	_retrato.custom_minimum_size = Vector2(28, 28)
	_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cab.add_child(_retrato)

	var tit_col := VBoxContainer.new()
	tit_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tit_col.add_theme_constant_override("separation", 0)
	cab.add_child(tit_col)

	_lbl_cabecalho = ThemeFactory.rotulo("ANATOMIA", 10, ThemeFactory.COR_DESTAQUE)
	_lbl_cabecalho.clip_text = true
	tit_col.add_child(_lbl_cabecalho)

	_lbl_classe = ThemeFactory.rotulo("Guerreiro", 9, ThemeFactory.COR_TEXTO_FRACO)
	_lbl_classe.clip_text = true
	tit_col.add_child(_lbl_classe)

	_lbl_bandagens = ThemeFactory.rotulo("BND: 0", 9, Color(0.86, 0.78, 0.52))
	_lbl_bandagens.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cab.add_child(_lbl_bandagens)

	# Área interativa da silhueta 2D
	_canvas = Control.new()
	_canvas.name = "SilhuetaCanvas"
	_canvas.custom_minimum_size = Vector2(184, 118) if modo_compacto else Vector2(204, 140)
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.draw.connect(_desenhar_silhueta)
	_canvas.gui_input.connect(_ao_input_silhueta)
	_canvas.mouse_exited.connect(_ao_sair_mouse)
	col.add_child(_canvas)

	# Rodapé compacto com legenda/feedback
	_lbl_dica = ThemeFactory.rotulo("Passe o mouse · Clique para bandagem", 8, ThemeFactory.COR_TEXTO_FRACO)
	_lbl_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_dica.clip_text = true
	col.add_child(_lbl_dica)

	# Balão de Tooltip flutuante
	_tooltip_box = PanelContainer.new()
	_tooltip_box.name = "AnatomyTooltip"
	_tooltip_box.top_level = true
	_tooltip_box.z_index = 140
	_tooltip_box.visible = false
	_tooltip_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var est_tip := StyleBoxFlat.new()
	est_tip.bg_color = Color(0.032, 0.034, 0.046, 0.96)
	est_tip.border_color = Color(0.76, 0.60, 0.32, 0.94)
	est_tip.set_border_width_all(1)
	est_tip.set_corner_radius_all(4)
	est_tip.content_margin_left = 10
	est_tip.content_margin_right = 10
	est_tip.content_margin_top = 6
	est_tip.content_margin_bottom = 6
	_tooltip_box.add_theme_stylebox_override("panel", est_tip)
	add_child(_tooltip_box)

	var vb_tip := VBoxContainer.new()
	vb_tip.add_theme_constant_override("separation", 2)
	vb_tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tooltip_box.add_child(vb_tip)

	_tooltip_titulo = ThemeFactory.rotulo("", 11, ThemeFactory.COR_DESTAQUE)
	_tooltip_titulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb_tip.add_child(_tooltip_titulo)

	_tooltip_corpo = ThemeFactory.rotulo("", 10, ThemeFactory.COR_TEXTO)
	_tooltip_corpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_tooltip_corpo.custom_minimum_size = Vector2(220, 0)
	_tooltip_corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb_tip.add_child(_tooltip_corpo)

	_tooltip_acao = ThemeFactory.rotulo("", 9, Color(0.74, 0.88, 0.62))
	_tooltip_acao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb_tip.add_child(_tooltip_acao)

	_aplicar_dimensoes_modo()


func atualizar(p: PlayerCharacter) -> void:
	if _canvas == null:
		_construir_layout()
	_player = p
	if p == null:
		_lbl_cabecalho.text = "ANATOMIA"
		_lbl_classe.text = "-"
		_lbl_bandagens.text = "BND: 0"
		_canvas.queue_redraw()
		return
	var cid := CharacterArt.normalizar_classe(p.classe_id)
	if _retrato.texture == null or _classe_retrato != cid:
		_retrato.texture = CharacterArt.textura_classe(cid)
		_classe_retrato = cid
	_lbl_cabecalho.text = p.nome
	_lbl_classe.text = p.classe_base
	var qtd_bnd := p.contar_item_mochila("bandagem")
	_lbl_bandagens.text = "BND: %d" % qtd_bnd
	_lbl_bandagens.add_theme_color_override("font_color", Color(0.70, 0.90, 0.56) if qtd_bnd > 0 else Color(0.62, 0.52, 0.46))

	var feridos := 0
	var amputados := 0
	for pid in PlayerCharacter.PARTES_ANATOMICAS:
		var est := p.estado_anatomico(pid)
		var nv := String(est.get("nivel", "intacto"))
		if nv == "amputado":
			amputados += 1
		elif nv != "intacto":
			feridos += 1
	if amputados > 0:
		_lbl_dica.text = "%d amputado(s) · Clique em feridos p/ tratar" % amputados
		_lbl_dica.add_theme_color_override("font_color", Color(0.92, 0.42, 0.36))
	elif feridos > 0:
		_lbl_dica.text = "%d parte(s) ferida(s) · Clique para Bandagem" % feridos
		_lbl_dica.add_theme_color_override("font_color", Color(0.94, 0.72, 0.34))
	else:
		_lbl_dica.text = "Corpo intacto · Passe o mouse p/ detalhes"
		_lbl_dica.add_theme_color_override("font_color", Color(0.56, 0.72, 0.54))

	if _hover_parte != "" and _tooltip_box.visible:
		_atualizar_conteudo_tooltip(_hover_parte)
	_canvas.queue_redraw()


# ---------------------------------------------------------------- geometria das 6 partes

func _retangulos_partes() -> Dictionary:
	var padrao := Vector2(68.0, 84.0) if modo_miniatura else Vector2(184.0, 118.0)
	var tam := _canvas.size if _canvas != null and _canvas.size.x > 20.0 else padrao
	var cx := tam.x * 0.5
	var h := tam.y
	var s := clampf(h / 128.0, 0.56, 1.22)
	var top_y := (h - 116.0 * s) * 0.5 + 2.0

	return {
		"cabeca": Rect2(cx - 12.0 * s, top_y, 24.0 * s, 23.0 * s),
		"tronco": Rect2(cx - 16.0 * s, top_y + 26.0 * s, 32.0 * s, 42.0 * s),
		"braco_dir": Rect2(cx - 33.0 * s, top_y + 28.0 * s, 13.0 * s, 40.0 * s),
		"braco_esq": Rect2(cx + 20.0 * s, top_y + 28.0 * s, 13.0 * s, 40.0 * s),
		"perna_dir": Rect2(cx - 15.0 * s, top_y + 71.0 * s, 13.0 * s, 42.0 * s),
		"perna_esq": Rect2(cx + 2.0 * s, top_y + 71.0 * s, 13.0 * s, 42.0 * s),
	}


func parte_em_ponto(pos_local: Vector2) -> String:
	var rects := _retangulos_partes()
	for pid in PlayerCharacter.PARTES_ANATOMICAS:
		var r: Rect2 = rects[pid]
		if r.grow(2.5).has_point(pos_local):
			return pid
	return ""


func tooltip_parte(parte_id: String) -> String:
	if _player == null or not PlayerCharacter.PARTES_ANATOMICAS.has(parte_id):
		return ""
	var est := _player.estado_anatomico(parte_id)
	return String(est.get("detalhe", ""))


# ---------------------------------------------------------------- desenho vetorial dark fantasy

func _desenhar_silhueta() -> void:
	if _canvas == null:
		return
	var tam := _canvas.size
	var cx := tam.x * 0.5
	var cy := tam.y * 0.5
	var raio_fundo := minf(tam.x, tam.y) * 0.46

	# Halo rúnico sombrio ao fundo da silhueta
	_canvas.draw_circle(Vector2(cx, cy), raio_fundo, Color(0.025, 0.028, 0.038, 0.86))
	_canvas.draw_arc(Vector2(cx, cy), raio_fundo, 0.0, TAU, 36, Color(0.42, 0.34, 0.22, 0.45), 1.2)
	_canvas.draw_arc(Vector2(cx, cy), raio_fundo * 0.78, 0.0, TAU, 28, Color(0.32, 0.26, 0.18, 0.26), 1.0)

	var rects := _retangulos_partes()
	var cor_borda_base := Color(0.74, 0.62, 0.40, 0.82)
	var cor_hover := Color(1.0, 0.90, 0.56, 1.0)

	# Linhas discretas de articulação (pescoço, ombros e quadris)
	var r_cab: Rect2 = rects["cabeca"]
	var r_trn: Rect2 = rects["tronco"]
	_canvas.draw_line(Vector2(cx, r_cab.end.y - 1.0), Vector2(cx, r_trn.position.y + 1.0), Color(0.34, 0.32, 0.36, 0.8), 4.0)

	for pid_v in PlayerCharacter.PARTES_ANATOMICAS:
		var pid := String(pid_v)
		var r: Rect2 = rects[pid]
		var est := _player.estado_anatomico(pid) if _player != null else {
			"nivel": "intacto",
			"cor": Color(0.28, 0.66, 0.38, 0.94),
		}
		var nivel := String(est.get("nivel", "intacto"))
		var cor: Color = est.get("cor", Color(0.28, 0.66, 0.38, 0.94))
		var eh_hover: bool = _hover_parte == pid
		var cor_borda := cor_hover if eh_hover else (Color(0.88, 0.26, 0.24, 0.92) if nivel == "amputado" else cor_borda_base)
		var esp_borda := 2.2 if eh_hover else 1.3

		if pid == "cabeca":
			var centro := r.get_center()
			var raio := minf(r.size.x, r.size.y) * 0.5
			_canvas.draw_circle(centro, raio, cor)
			_canvas.draw_arc(centro, raio, 0.0, TAU, 24, cor_borda, esp_borda)
		else:
			_canvas.draw_rect(r, cor, true)
			# Sombra interna sutil na base para volume tátil
			var sombra_r := Rect2(r.position.x, r.end.y - r.size.y * 0.22, r.size.x, r.size.y * 0.22)
			_canvas.draw_rect(sombra_r, Color(0.0, 0.0, 0.0, 0.24), true)
			_canvas.draw_rect(r, cor_borda, false, esp_borda)

		if nivel == "amputado":
			_desenhar_marca_amputacao(r)
		elif nivel == "ferido" or nivel == "critico":
			# Pulso/indicador de ferimento no centro do membro
			var pt := r.get_center()
			var cor_gota := Color(1.0, 0.32, 0.26, 0.92) if nivel == "critico" else Color(1.0, 0.86, 0.42, 0.90)
			_canvas.draw_circle(pt, 2.6, cor_gota)

	# Rótulos laterais D / E sutis para clareza anatômica (ocultos na versão miniatura)
	var fnt := ThemeDB.fallback_font
	if fnt != null and not modo_miniatura:
		var loc_node := get_node_or_null("/root/Loc")
		var lbl_dir: String = String(loc_node.call("t", "DIR")) if loc_node != null else "DIR"
		var lbl_esq: String = String(loc_node.call("t", "ESQ")) if loc_node != null else "ESQ"
		_canvas.draw_string(fnt, Vector2(6.0, cy + 4.0), lbl_dir, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.62, 0.56, 0.46, 0.72))
		_canvas.draw_string(fnt, Vector2(tam.x - 26.0, cy + 4.0), lbl_esq, HORIZONTAL_ALIGNMENT_LEFT, -1, 9, Color(0.62, 0.56, 0.46, 0.72))


func _desenhar_marca_amputacao(r: Rect2) -> void:
	# X vermelho nítido sobre o membro amputado
	var m := 2.0
	var cor_x := Color(0.95, 0.22, 0.20, 0.96)
	_canvas.draw_line(Vector2(r.position.x + m, r.position.y + m), Vector2(r.end.x - m, r.end.y - m), cor_x, 2.0)
	_canvas.draw_line(Vector2(r.end.x - m, r.position.y + m), Vector2(r.position.x + m, r.end.y - m), cor_x, 2.0)

	# Pequeno ícone de cadeado metálico no centro (indicando bloqueio de slot/membro)
	var c := r.get_center()
	var corpo_cad := Rect2(c.x - 4.0, c.y - 1.0, 8.0, 6.5)
	_canvas.draw_arc(Vector2(c.x, c.y - 1.5), 3.0, PI, TAU, 10, Color(0.86, 0.84, 0.78, 0.95), 1.4)
	_canvas.draw_rect(corpo_cad, Color(0.78, 0.74, 0.64, 0.95), true)
	_canvas.draw_rect(corpo_cad, Color(0.12, 0.10, 0.10, 0.95), false, 1.0)


# ---------------------------------------------------------------- interatividade (hover + clique)

func _ao_input_silhueta(evento: InputEvent) -> void:
	if evento is InputEventMouseMotion:
		var mm := evento as InputEventMouseMotion
		var parte := parte_em_ponto(mm.position)
		if parte != _hover_parte:
			_hover_parte = parte
			_canvas.queue_redraw()
		if parte != "":
			_mostrar_tooltip(parte, get_global_mouse_position())
		else:
			_tooltip_box.visible = false
	elif evento is InputEventMouseButton:
		var mb := evento as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			var parte := parte_em_ponto(mb.position)
			if parte != "":
				clicar_parte(parte)


func _ao_sair_mouse() -> void:
	_hover_parte = ""
	if _tooltip_box != null:
		_tooltip_box.visible = false
	if _canvas != null:
		_canvas.queue_redraw()


func _mostrar_tooltip(parte_id: String, pos_global: Vector2) -> void:
	if _player == null or _tooltip_box == null:
		return
	_atualizar_conteudo_tooltip(parte_id)
	_tooltip_box.visible = true
	var vp := get_viewport_rect().size
	var tip_sz := _tooltip_box.get_combined_minimum_size()
	var x := clampf(pos_global.x + 14.0, 8.0, maxf(8.0, vp.x - tip_sz.x - 10.0))
	var y := clampf(pos_global.y - tip_sz.y * 0.5, 8.0, maxf(8.0, vp.y - tip_sz.y - 10.0))
	_tooltip_box.position = Vector2(x, y)


func _atualizar_conteudo_tooltip(parte_id: String) -> void:
	if _player == null:
		return
	var est := _player.estado_anatomico(parte_id)
	var nivel := String(est.get("nivel", "intacto"))
	_tooltip_titulo.text = "%s — %s" % [String(est.get("nome", parte_id)), String(est.get("status_curto", ""))]
	if nivel == "amputado":
		_tooltip_titulo.add_theme_color_override("font_color", Color(0.95, 0.34, 0.30))
	elif nivel == "critico":
		_tooltip_titulo.add_theme_color_override("font_color", Color(0.96, 0.38, 0.32))
	elif nivel == "ferido":
		_tooltip_titulo.add_theme_color_override("font_color", Color(0.96, 0.72, 0.28))
	else:
		_tooltip_titulo.add_theme_color_override("font_color", Color(0.46, 0.84, 0.54))

	_tooltip_corpo.text = String(est.get("detalhe", ""))
	if bool(est.get("pode_tratar", false)):
		var bnd := _player.contar_item_mochila("bandagem")
		if bnd > 0:
			_tooltip_acao.text = "Clique esquerdo: aplicar Bandagem Limpa (%d disp.)" % bnd
			_tooltip_acao.add_theme_color_override("font_color", Color(0.70, 0.90, 0.58))
		elif not _player.em_combate and _player.pocoes > 0:
			_tooltip_acao.text = "Clique esquerdo: usar Poção de Cura (%d disp.)" % _player.pocoes
			_tooltip_acao.add_theme_color_override("font_color", Color(0.68, 0.86, 0.92))
		else:
			_tooltip_acao.text = "Sem Bandagem disponível para tratar este membro."
			_tooltip_acao.add_theme_color_override("font_color", Color(0.86, 0.52, 0.44))
		_tooltip_acao.visible = true
	else:
		_tooltip_acao.visible = false


func clicar_parte(parte_id: String) -> Dictionary:
	if _player == null:
		return {"ok": false, "texto": "Nenhum personagem ativo."}
	var item_escolhido := "bandagem"
	if _player.contar_item_mochila("bandagem") <= 0 and not _player.em_combate and _player.pocoes > 0:
		item_escolhido = "pocao"
	var res := _player.aplicar_consumivel_no_membro(item_escolhido, parte_id)
	atualizar(_player)
	if _hover_parte == parte_id and _tooltip_box.visible:
		_atualizar_conteudo_tooltip(parte_id)
	var txt := String(res.get("texto", ""))
	if txt != "" and _lbl_dica != null:
		_lbl_dica.text = txt
		_lbl_dica.add_theme_color_override("font_color", Color(0.68, 0.90, 0.58) if bool(res.get("ok", false)) else Color(0.92, 0.48, 0.40))
	tratamento_aplicado.emit(parte_id, res)
	return res

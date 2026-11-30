extends Control
## Tela de Criação de Expedição: dificuldade, raça, classe base, aliados e entrada na Cidade.

const CENA_TITULO := "res://main.tscn"
const CENA_JOGO := "res://game.tscn"
const CENA_CIDADE := "res://scenes/city/city_hub.tscn"

static var _textura_fundo: ImageTexture

var _dificuldade_id := "facil"
var _raca_id := "humano"
var _classe_id := "guerreiro"
var _aliados_classes: Array[String] = []
var _box_aliados: HBoxContainer
var _rotulo_grupo: Label
var _botoes_contratar: Array[Button] = []
var _resumo: Label
var _preview_sprite: TextureRect
var _preview_nome: Label
var _preview_papel: Label
var _preview_raca: Label
var _preview_atributos: Label
var _preview_passiva: Label
var _preview_desc: Label
var _preview_stats: Label
var _entrando := false


func _ready() -> void:
	theme = ThemeFactory.criar_tema()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_montar_fundo()
	_montar_conteudo()
	_atualizar_resumo()


func _montar_fundo() -> void:
	if _textura_fundo == null:
		_textura_fundo = PixelArt.gerar_fundo_menu(CaveMap.new())

	var tex := TextureRect.new()
	tex.texture = _textura_fundo
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex.modulate = Color(1.55, 1.55, 1.75)
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tex)

	var brilho := TextureRect.new()
	brilho.texture = PixelArt.gerar_textura_luz(128)
	brilho.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	brilho.position = Vector2(180, -260)
	brilho.size = Vector2(900, 900)
	brilho.modulate = Color(0.75, 0.50, 0.26, 0.16)
	brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(brilho)

	var escuro := ColorRect.new()
	escuro.color = Color(0.010, 0.011, 0.018, 0.58)
	escuro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	escuro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(escuro)

	var vinheta := TextureRect.new()
	vinheta.texture = PixelArt.gerar_vinheta()
	vinheta.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vinheta.stretch_mode = TextureRect.STRETCH_SCALE
	vinheta.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	vinheta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vinheta)


func _montar_conteudo() -> void:
	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override("margin_left", 28)
	margem.add_theme_constant_override("margin_right", 28)
	margem.add_theme_constant_override("margin_top", 22)
	margem.add_theme_constant_override("margin_bottom", 20)
	add_child(margem)

	var raiz := VBoxContainer.new()
	raiz.add_theme_constant_override("separation", 10)
	margem.add_child(raiz)

	_montar_titulo(raiz)

	var conteudo := HBoxContainer.new()
	conteudo.add_theme_constant_override("separation", 14)
	conteudo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	raiz.add_child(conteudo)

	_montar_dificuldades(conteudo)
	_montar_racas(conteudo)
	_montar_classes(conteudo)
	_montar_rodape(raiz)


func _montar_titulo(raiz: VBoxContainer) -> void:
	var bloco := VBoxContainer.new()
	bloco.add_theme_constant_override("separation", 0)
	raiz.add_child(bloco)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	bloco.add_child(linha)

	var titulo := ThemeFactory.titulo("CRIAÇÃO DE EXPEDIÇÃO", 28, Color(0.905, 0.870, 0.775), 6)
	linha.add_child(titulo)
	var marca := ThemeFactory.rotulo("·", 24, ThemeFactory.COR_TEXTO_FRACO)
	marca.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	linha.add_child(marca)
	var sub := ThemeFactory.titulo("NO RETURN · LABYRINTH", 14, ThemeFactory.COR_DESTAQUE, 8)
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	linha.add_child(sub)

	var tag := ThemeFactory.rotulo("Escolha dificuldade, raça, classe base e companheiros · Bônus raciais somados automaticamente à classe", 11, ThemeFactory.COR_TEXTO_FRACO)
	bloco.add_child(tag)


func _montar_dificuldades(conteudo: HBoxContainer) -> void:
	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(246, 0)
	conteudo.add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	painel.add_child(col)

	var cabecalho := HBoxContainer.new()
	col.add_child(cabecalho)
	var titulo := ThemeFactory.titulo("DIFICULDADE", 13, ThemeFactory.COR_TEXTO, 3)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecalho.add_child(titulo)
	var modo := ThemeFactory.rotulo("Solo / Party", 10, ThemeFactory.COR_TEXTO_FRACO)
	modo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cabecalho.add_child(modo)

	col.add_child(HSeparator.new())

	var grupo := ButtonGroup.new()
	grupo.allow_unpress = false
	var primeiro: Button = null
	for dif in GameDB.DIFICULDADES:
		var id := String(dif["id"])
		var selo := "Rec." if bool(dif.get("recomendada", false)) else ""
		var botao := _criar_botao_opcao(String(dif["nome"]), String(dif["descricao"]), selo)
		botao.name = "BtnDif_" + id
		botao.button_group = grupo
		botao.toggled.connect(func(ligado: bool) -> void:
			if ligado:
				_selecionar_dificuldade(id)
		)
		col.add_child(botao)
		if primeiro == null and id == "facil":
			primeiro = botao
	if primeiro != null:
		primeiro.button_pressed = true
		_selecionar_dificuldade("facil")

	var espaco := Control.new()
	espaco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(espaco)

	col.add_child(HSeparator.new())

	var nota := ThemeFactory.rotulo("Cada turno = 30 min · 7 dias · 336 turnos.", 10, ThemeFactory.COR_TEXTO_FRACO)
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(nota)
	var nota2 := ThemeFactory.rotulo("O multiplicador escala fome, cansaço, tocha e sanidade.", 10, ThemeFactory.COR_TEXTO_FRACO)
	nota2.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(nota2)


func _montar_racas(conteudo: HBoxContainer) -> void:
	var painel := PanelContainer.new()
	painel.name = "PainelRacas"
	painel.custom_minimum_size = Vector2(252, 0)
	conteudo.add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	painel.add_child(col)

	var cabecalho := HBoxContainer.new()
	col.add_child(cabecalho)
	var titulo := ThemeFactory.titulo("RAÇA", 13, ThemeFactory.COR_TEXTO, 3)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecalho.add_child(titulo)
	var sub := ThemeFactory.rotulo("Atributos + Passiva", 10, ThemeFactory.COR_DESTAQUE)
	sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cabecalho.add_child(sub)

	col.add_child(HSeparator.new())

	var grupo := ButtonGroup.new()
	grupo.allow_unpress = false
	var primeira: Button = null
	for raca in GameDB.RACAS:
		var rid := String(raca["id"])
		var botao := _criar_botao_raca(raca)
		botao.name = "BtnRaca_" + rid
		botao.button_group = grupo
		botao.toggled.connect(func(ligado: bool) -> void:
			if ligado:
				_selecionar_raca(rid)
		)
		col.add_child(botao)
		if primeira == null and rid == "humano":
			primeira = botao
	if primeira != null:
		primeira.button_pressed = true
		_selecionar_raca("humano")

	var espaco := Control.new()
	espaco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(espaco)

	col.add_child(HSeparator.new())
	var nota := ThemeFactory.rotulo("A raça modifica os atributos iniciais e ativa uma passiva permanente na expedição.", 10, ThemeFactory.COR_TEXTO_FRACO)
	nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(nota)


func _criar_botao_raca(raca: Dictionary) -> Button:
	var botao := Button.new()
	botao.toggle_mode = true
	botao.custom_minimum_size = Vector2(0, 88)
	botao.text = ""

	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override("margin_left", 10)
	margem.add_theme_constant_override("margin_right", 10)
	margem.add_theme_constant_override("margin_top", 6)
	margem.add_theme_constant_override("margin_bottom", 6)
	botao.add_child(margem)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	margem.add_child(col)

	var nome := ThemeFactory.rotulo(String(raca["nome"]), 14, ThemeFactory.COR_TEXTO)
	col.add_child(nome)

	var bonus := ThemeFactory.rotulo(String(raca.get("resumo_bonus", "")), 10, ThemeFactory.COR_DESTAQUE)
	bonus.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(bonus)

	var passiva := ThemeFactory.rotulo(String(raca.get("passiva", "")), 9, ThemeFactory.COR_TEXTO_FRACO)
	passiva.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(passiva)

	_ignorar_mouse(botao)
	return botao


func _montar_classes(conteudo: HBoxContainer) -> void:
	var painel := PanelContainer.new()
	painel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	conteudo.add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	painel.add_child(col)

	var cabecalho := HBoxContainer.new()
	col.add_child(cabecalho)
	var titulo := ThemeFactory.titulo("CLASSE BASE", 14, ThemeFactory.COR_TEXTO, 3)
	titulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cabecalho.add_child(titulo)
	var dica := ThemeFactory.rotulo("FOR · VIT · AGI · INT · PER", 10, ThemeFactory.COR_TEXTO_FRACO)
	dica.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cabecalho.add_child(dica)

	col.add_child(HSeparator.new())

	var corpo_classes := HBoxContainer.new()
	corpo_classes.add_theme_constant_override("separation", 12)
	corpo_classes.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(corpo_classes)

	var grade := GridContainer.new()
	grade.columns = 2
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 8)
	grade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grade.size_flags_vertical = Control.SIZE_EXPAND_FILL
	corpo_classes.add_child(grade)

	_montar_preview_classe(corpo_classes)

	var grupo := ButtonGroup.new()
	grupo.allow_unpress = false
	var cartoes := {}
	for classe in GameDB.CLASSES:
		var id := String(classe["id"])
		var cartao := _criar_cartao_classe(classe)
		cartao.name = "BtnClasse_" + id
		cartao.button_group = grupo
		cartao.toggled.connect(func(ligado: bool) -> void:
			if ligado:
				_selecionar_classe(id)
		)
		cartao.focus_entered.connect(func() -> void:
			if not cartao.button_pressed:
				cartao.button_pressed = true
			_selecionar_classe(id)
		)
		grade.add_child(cartao)
		cartoes[id] = cartao
	if cartoes.has("guerreiro"):
		cartoes["guerreiro"].button_pressed = true
		_selecionar_classe("guerreiro")

	col.add_child(HSeparator.new())
	_montar_seletor_aliados(col)


func _montar_preview_classe(pai: HBoxContainer) -> void:
	var moldura := PanelContainer.new()
	moldura.name = "PreviewClasse"
	moldura.custom_minimum_size = Vector2(214, 0)
	moldura.size_flags_vertical = Control.SIZE_EXPAND_FILL
	moldura.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_interno())
	pai.add_child(moldura)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	moldura.add_child(vb)

	var cab := ThemeFactory.titulo("PRÉ-VISUALIZAÇÃO", 10, ThemeFactory.COR_TEXTO_FRACO, 2)
	cab.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(cab)

	var palco := PanelContainer.new()
	palco.custom_minimum_size = Vector2(114, 114)
	palco.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	palco.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.030, 0.032, 0.044, 0.96), ThemeFactory.COR_SELECAO))
	vb.add_child(palco)

	_preview_sprite = TextureRect.new()
	_preview_sprite.name = "PreviewSprite"
	_preview_sprite.custom_minimum_size = Vector2(96, 96)
	_preview_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_preview_sprite.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_preview_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	palco.add_child(_preview_sprite)

	_preview_nome = ThemeFactory.titulo("GUERREIRO", 15, ThemeFactory.COR_DESTAQUE, 2)
	_preview_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_preview_nome)

	_preview_papel = ThemeFactory.rotulo("TANQUE", 10, ThemeFactory.COR_TEXTO)
	_preview_papel.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	vb.add_child(_preview_papel)

	_preview_raca = ThemeFactory.rotulo("", 10, Color(0.86, 0.78, 0.56))
	_preview_raca.name = "PreviewRaca"
	_preview_raca.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_raca.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_preview_raca)

	_preview_atributos = ThemeFactory.rotulo("", 10, Color(0.92, 0.94, 0.98))
	_preview_atributos.name = "PreviewAtributos"
	_preview_atributos.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_atributos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_preview_atributos)

	_preview_passiva = ThemeFactory.rotulo("", 9, Color(0.68, 0.84, 0.72))
	_preview_passiva.name = "PreviewPassiva"
	_preview_passiva.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_passiva.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_preview_passiva)

	_preview_desc = ThemeFactory.rotulo("", 9, ThemeFactory.COR_TEXTO_FRACO)
	_preview_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_preview_desc)

	vb.add_child(HSeparator.new())

	_preview_stats = ThemeFactory.rotulo("", 10, ThemeFactory.COR_TEXTO)
	_preview_stats.name = "PreviewStats"
	_preview_stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_preview_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(_preview_stats)


func _montar_seletor_aliados(col: VBoxContainer) -> void:
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 8)
	col.add_child(topo)

	_rotulo_grupo = ThemeFactory.titulo("COMPANHEIROS (0/3 NPCs · Grupo 1/4)", 11, ThemeFactory.COR_TEXTO, 2)
	_rotulo_grupo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(_rotulo_grupo)

	_botoes_contratar.clear()
	for classe in GameDB.CLASSES:
		var cid := String(classe["id"])
		var b := Button.new()
		b.text = "+ %s" % String(classe["nome"])
		b.custom_minimum_size = Vector2(0, 24)
		b.add_theme_font_size_override("font_size", 10)
		b.pressed.connect(_adicionar_aliado.bind(cid))
		topo.add_child(b)
		_botoes_contratar.append(b)

	_box_aliados = HBoxContainer.new()
	_box_aliados.add_theme_constant_override("separation", 6)
	_box_aliados.custom_minimum_size = Vector2(0, 26)
	col.add_child(_box_aliados)
	_atualizar_chips_aliados()


func _adicionar_aliado(cid: String) -> void:
	if _aliados_classes.size() >= PartyManager.MAX_NPCS:
		return
	if not GameDB.classe_ativa(cid):
		return
	_aliados_classes.append(cid)
	_atualizar_chips_aliados()
	_atualizar_resumo()


func _remover_aliado(idx: int) -> void:
	if idx < 0 or idx >= _aliados_classes.size():
		return
	_aliados_classes.remove_at(idx)
	_atualizar_chips_aliados()
	_atualizar_resumo()


func _atualizar_chips_aliados() -> void:
	if _box_aliados == null:
		return
	for filho in _box_aliados.get_children():
		filho.queue_free()
	var total := 1 + _aliados_classes.size()
	if _rotulo_grupo != null:
		_rotulo_grupo.text = "COMPANHEIROS (%d/%d NPCs · Grupo %d/%d)" % [
			_aliados_classes.size(), PartyManager.MAX_NPCS, total, PartyManager.MAX_PARTY
		]
	var cheio := _aliados_classes.size() >= PartyManager.MAX_NPCS
	for b in _botoes_contratar:
		b.disabled = cheio
	if _aliados_classes.is_empty():
		var dica := ThemeFactory.rotulo("Solo (clique em + Classe acima para contratar até 3 aliados para o grupo).", 10, ThemeFactory.COR_TEXTO_FRACO)
		dica.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_box_aliados.add_child(dica)
		return
	for i in _aliados_classes.size():
		var cid := _aliados_classes[i]
		var dados := GameDB.classe(cid)
		var chip := Button.new()
		chip.text = "%d. %s · Nv. 1 · Cans. 0%%  ×" % [i + 2, String(dados["nome"])]
		chip.icon = CharacterArt.textura_classe(cid)
		chip.expand_icon = true
		chip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		chip.custom_minimum_size = Vector2(0, 26)
		chip.add_theme_font_size_override("font_size", 10)
		chip.tooltip_text = "%s (%s) · Nv. 1 · Cansaço: 0%% (Descansado) — clique para remover" % [String(dados["nome"]), String(dados.get("papel", ""))]
		chip.pressed.connect(_remover_aliado.bind(i))
		_box_aliados.add_child(chip)


func _montar_rodape(raiz: VBoxContainer) -> void:
	var rodape := HBoxContainer.new()
	rodape.add_theme_constant_override("separation", 14)
	raiz.add_child(rodape)

	var btn_voltar := Button.new()
	btn_voltar.name = "BtnVoltarTitulo"
	btn_voltar.text = "← TÍTULO"
	btn_voltar.custom_minimum_size = Vector2(126, 48)
	btn_voltar.add_theme_font_size_override("font_size", 13)
	btn_voltar.pressed.connect(func() -> void:
		get_tree().change_scene_to_file(CENA_TITULO)
	)
	rodape.add_child(btn_voltar)

	_resumo = ThemeFactory.rotulo("", 11, ThemeFactory.COR_TEXTO_FRACO)
	_resumo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_resumo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rodape.add_child(_resumo)

	var botao := Button.new()
	botao.name = "BtnEntrarCidade"
	botao.text = "ENTRAR NA CIDADE"
	botao.custom_minimum_size = Vector2(280, 48)
	botao.add_theme_font_size_override("font_size", 15)
	botao.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.125, 0.102, 0.062), ThemeFactory.COR_SELECAO))
	botao.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.180, 0.148, 0.088), ThemeFactory.COR_DESTAQUE))
	botao.add_theme_stylebox_override("pressed", ThemeFactory.estilo_botao(Color(0.215, 0.170, 0.095), Color(1.0, 0.85, 0.55)))
	botao.pressed.connect(_entrar)
	rodape.add_child(botao)
	botao.grab_focus()


func _criar_botao_opcao(titulo: String, subtitulo: String, selo: String) -> Button:
	var botao := Button.new()
	botao.toggle_mode = true
	botao.custom_minimum_size = Vector2(0, 52)
	botao.text = ""

	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override("margin_left", 10)
	margem.add_theme_constant_override("margin_right", 10)
	margem.add_theme_constant_override("margin_top", 5)
	margem.add_theme_constant_override("margin_bottom", 5)
	botao.add_child(margem)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 6)
	margem.add_child(linha)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_child(col)

	var nome := ThemeFactory.rotulo(titulo, 13, ThemeFactory.COR_TEXTO)
	col.add_child(nome)
	var desc := ThemeFactory.rotulo(subtitulo, 9, ThemeFactory.COR_TEXTO_FRACO)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(desc)

	if selo != "":
		var caixa_selo := PanelContainer.new()
		caixa_selo.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.165, 0.125, 0.060, 0.95), ThemeFactory.COR_SELECAO))
		caixa_selo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		linha.add_child(caixa_selo)
		var texto_selo := ThemeFactory.rotulo(selo, 9, ThemeFactory.COR_DESTAQUE)
		caixa_selo.add_child(texto_selo)

	_ignorar_mouse(botao)
	return botao


func _criar_cartao_classe(classe: Dictionary) -> Button:
	var botao := Button.new()
	botao.toggle_mode = true
	botao.text = ""
	botao.custom_minimum_size = Vector2(0, 146)
	botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	botao.size_flags_vertical = Control.SIZE_EXPAND_FILL

	var margem := MarginContainer.new()
	margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margem.add_theme_constant_override("margin_left", 12)
	margem.add_theme_constant_override("margin_right", 12)
	margem.add_theme_constant_override("margin_top", 10)
	margem.add_theme_constant_override("margin_bottom", 10)
	botao.add_child(margem)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 10)
	margem.add_child(linha)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	linha.add_child(col)

	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 8)
	col.add_child(cab)
	var nome := ThemeFactory.rotulo(String(classe["nome"]), 17, ThemeFactory.COR_TEXTO)
	nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(nome)
	var papel := ThemeFactory.rotulo(String(classe.get("papel", "")).to_upper(), 10, ThemeFactory.COR_DESTAQUE)
	papel.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cab.add_child(papel)
	var desc := ThemeFactory.rotulo(String(classe["descricao"]), 10, ThemeFactory.COR_TEXTO_FRACO)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(0, 26)
	col.add_child(desc)

	var espaco := Control.new()
	espaco.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(espaco)

	var atributos := HBoxContainer.new()
	atributos.add_theme_constant_override("separation", 2)
	col.add_child(atributos)
	var pares := [["FOR", "for"], ["VIT", "vit"], ["AGI", "agi"], ["INT", "int"], ["PER", "per"]]
	for par in pares:
		var caixa := VBoxContainer.new()
		caixa.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		caixa.add_theme_constant_override("separation", 0)
		atributos.add_child(caixa)
		var abrev := ThemeFactory.rotulo(String(par[0]), 9, ThemeFactory.COR_TEXTO_FRACO)
		abrev.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caixa.add_child(abrev)
		var valor := ThemeFactory.rotulo(str(classe[par[1]]), 14, ThemeFactory.COR_TEXTO)
		valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		caixa.add_child(valor)

	var icone := TextureRect.new()
	icone.texture = CharacterArt.textura_classe(String(classe["id"]))
	icone.custom_minimum_size = Vector2(56, 56)
	icone.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icone.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icone.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icone.modulate = Color.WHITE
	icone.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	linha.add_child(icone)

	_ignorar_mouse(botao)
	return botao


func _ignorar_mouse(raiz: Node) -> void:
	for filho in raiz.get_children():
		if filho is Control:
			(filho as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignorar_mouse(filho)


func _selecionar_dificuldade(id: String) -> void:
	_dificuldade_id = id
	AudioManager.play_sfx("ui_click", false, -6.0)
	_atualizar_resumo()


func _selecionar_raca(id: String) -> void:
	_raca_id = id
	AudioManager.play_sfx("ui_click", false, -6.0)
	_atualizar_preview_classe()
	_atualizar_resumo()


func _selecionar_classe(id: String) -> void:
	_classe_id = id
	AudioManager.play_sfx("ui_click", false, -6.0)
	_atualizar_preview_classe()
	_atualizar_resumo()


func _atualizar_preview_classe() -> void:
	if _preview_sprite == null:
		return
	var classe := GameDB.classe(_classe_id)
	var raca := GameDB.raca(_raca_id)
	var p := PlayerCharacter.criar(_classe_id, null, _raca_id)
	_preview_sprite.texture = CharacterArt.textura_classe(_classe_id)
	_preview_nome.text = String(classe["nome"]).to_upper()
	_preview_papel.text = "%s · %s" % [String(raca["nome"]).to_upper(), String(classe.get("papel", "")).to_upper()]
	if _preview_raca != null:
		_preview_raca.text = String(raca.get("resumo_bonus", ""))
	if _preview_atributos != null:
		_preview_atributos.text = "FOR %d · VIT %d · AGI %d · INT %d · PER %d" % [
			p.atributo_efetivo("FOR"), p.atributo_efetivo("VIT"), p.atributo_efetivo("AGI"), p.atributo_efetivo("INT"), p.atributo_efetivo("PER")
		]
	if _preview_passiva != null:
		_preview_passiva.text = "Passiva: %s" % String(raca.get("passiva", ""))
	_preview_desc.text = String(classe.get("descricao", ""))
	_preview_stats.text = "Nv. %d · Cansaço 0%%\nVida %d · Est. %d · Peso %dkg · Mov %dm" % [
		p.nivel,
		int(p.hp_maximo()),
		int(p.estamina_maxima()),
		int(p.capacidade_peso()),
		p.movimento_maximo_turno(),
	]


func _atualizar_resumo() -> void:
	if _resumo == null:
		return
	var dificuldade := GameDB.dificuldade(_dificuldade_id)
	var raca := GameDB.raca(_raca_id)
	var classe := GameDB.classe(_classe_id)
	var p := PlayerCharacter.criar(_classe_id, null, _raca_id)
	_resumo.text = "%s · %s %s · Grupo %d/4   |   Vida %d  Est. %d  Peso %dkg  Mov %dm" % [
		String(dificuldade["nome"]),
		String(classe["nome"]),
		String(raca["nome"]),
		1 + _aliados_classes.size(),
		int(p.hp_maximo()),
		int(p.estamina_maxima()),
		int(p.capacidade_peso()),
		p.movimento_maximo_turno(),
	]


func _entrar() -> void:
	if _entrando:
		return
	_entrando = true
	RunState.dificuldade_id = _dificuldade_id
	RunState.raca_id = _raca_id
	RunState.classe_id = _classe_id
	RunState.aliados_classes = _aliados_classes.duplicate()
	RunState.party_pronta_da_cidade = false
	RunState.carregando_save = false
	RunState.tutorial_concluido = not RunState.tutorial_ativo
	RunState.tutorial_fase_kaelen = 0
	RunState.tutorial_treino_vencido = false
	RunState.tutorial_essencia_coletada = false
	RunState.tutorial_xama_concluido = false
	RunState.tutorial_boato_comprado = false
	RunState.tutorial_mercado_concluido = false
	RunState.tutorial_levelup_dado = false
	RunState.boatos_taverna.clear()
	RunState.boatos_comprados.clear()
	RunState.marcadores_boatos.clear()
	RunState.tutorial_caverna_etapas_vistas.clear()
	get_tree().change_scene_to_file(CENA_CIDADE)

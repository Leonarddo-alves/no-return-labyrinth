extends Control
## Tela de Título (Menu Principal) de No Return: Labyrinth.
## 4 botões centrais: Novo Jogo, Continuar (com resumo do save), Configurações (modal) e Sair.

const CENA_CRIACAO := "res://scenes/ui/creation_screen.tscn"
const CENA_CIDADE := "res://scenes/city/city_hub.tscn"
const CENA_JOGO := "res://game.tscn"

static var _textura_fundo: ImageTexture

var _btn_novo: Button
var _btn_continuar: Button
var _lbl_continuar_sub: Label
var _btn_tutorial: Button
var _btn_config: Button
var _btn_sair: Button

var _modal_config: ColorRect
var _modal_creditos: ColorRect
var _config_aba := "audio"
var _config_conteudo: VBoxContainer
var _config_botoes_aba: Dictionary = {}
var _transicionando := false


func _ready() -> void:
	theme = ThemeFactory.criar_tema()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_montar_fundo()
	_montar_titulo_e_botoes()
	_montar_modal_config()
	_montar_modal_creditos()
	_montar_seletor_idioma_topo()
	_montar_rodape_versao()
	_atualizar_botao_continuar()
	var loc_node := get_node_or_null("/root/Loc")
	if loc_node != null:
		loc_node.call("refresh_all_ui")
	AudioManager.play_music("main_theme", -4.0)


func _montar_fundo() -> void:
	if _textura_fundo == null:
		_textura_fundo = PixelArt.gerar_fundo_menu(CaveMap.new())

	var tex := TextureRect.new()
	tex.texture = _textura_fundo
	tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	tex.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tex.modulate = Color(1.45, 1.45, 1.65)
	tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tex)

	var brilho := TextureRect.new()
	brilho.texture = PixelArt.gerar_textura_luz(128)
	brilho.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	brilho.position = Vector2(220, -240)
	brilho.size = Vector2(860, 860)
	brilho.modulate = Color(0.82, 0.54, 0.24, 0.18)
	brilho.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(brilho)

	var escuro := ColorRect.new()
	escuro.color = Color(0.008, 0.009, 0.015, 0.62)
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


func _montar_titulo_e_botoes() -> void:
	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(centro)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 18)
	col.custom_minimum_size = Vector2(520, 0)
	centro.add_child(col)

	# Cabeçalho do Título
	var tit_box := VBoxContainer.new()
	tit_box.alignment = BoxContainer.ALIGNMENT_CENTER
	tit_box.add_theme_constant_override("separation", 4)
	col.add_child(tit_box)

	var titulo := ThemeFactory.titulo("NO RETURN · LABYRINTH", 42, Color(0.94, 0.89, 0.78), 6)
	titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tit_box.add_child(titulo)

	var sub := ThemeFactory.rotulo("RPG tático sombrio por turnos  ·  Ciclo de 7 dias  ·  Permadeath", 12, ThemeFactory.COR_DESTAQUE)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tit_box.add_child(sub)

	# Painel central dos 4 botões
	var painel := PanelContainer.new()
	painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.94))
	painel.custom_minimum_size = Vector2(400, 0)
	painel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(painel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	painel.add_child(vb)

	# 1. Novo Jogo
	_btn_novo = Button.new()
	_btn_novo.name = "BtnNovoJogo"
	_btn_novo.text = "NOVO JOGO"
	_btn_novo.custom_minimum_size = Vector2(360, 48)
	_btn_novo.add_theme_font_size_override("font_size", 15)
	_btn_novo.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.145, 0.112, 0.062, 0.96), ThemeFactory.COR_DESTAQUE))
	_btn_novo.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.220, 0.168, 0.088, 0.98), Color(1.0, 0.90, 0.56)))
	_btn_novo.pressed.connect(_ao_clicar_novo_jogo)
	vb.add_child(_btn_novo)

	# 2. Continuar (habilitado somente com save ativo + exibe Dia, Andar e Nível do grupo)
	_btn_continuar = Button.new()
	_btn_continuar.name = "BtnContinuar"
	_btn_continuar.text = ""
	_btn_continuar.custom_minimum_size = Vector2(360, 56)
	_btn_continuar.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.085, 0.115, 0.085, 0.96), Color(0.54, 0.82, 0.52)))
	_btn_continuar.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.125, 0.175, 0.115, 0.98), Color(0.72, 0.96, 0.68)))
	_btn_continuar.add_theme_stylebox_override("disabled", ThemeFactory.estilo_botao(Color(0.045, 0.046, 0.055, 0.78), Color(0.22, 0.22, 0.26)))
	_btn_continuar.pressed.connect(_ao_clicar_continuar)
	vb.add_child(_btn_continuar)

	var vb_cont := VBoxContainer.new()
	vb_cont.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb_cont.alignment = BoxContainer.ALIGNMENT_CENTER
	vb_cont.add_theme_constant_override("separation", 1)
	vb_cont.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_btn_continuar.add_child(vb_cont)
	var lbl_cont_t := ThemeFactory.rotulo("CONTINUAR", 14, ThemeFactory.COR_TEXTO)
	lbl_cont_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_cont_t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb_cont.add_child(lbl_cont_t)
	_lbl_continuar_sub = ThemeFactory.rotulo("Nenhuma expedição salva", 10, ThemeFactory.COR_TEXTO_FRACO)
	_lbl_continuar_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_continuar_sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb_cont.add_child(_lbl_continuar_sub)

	# 3. Rejogar Tutorial Completo (Caverna + Superfície, sem resetar o progresso principal)
	_btn_tutorial = Button.new()
	_btn_tutorial.name = "BtnRejogarTutorial"
	_btn_tutorial.text = "REJOGAR TUTORIAL"
	_btn_tutorial.custom_minimum_size = Vector2(360, 42)
	_btn_tutorial.add_theme_font_size_override("font_size", 13)
	_btn_tutorial.tooltip_text = "Rejoga o tutorial completo (Caverna + Superfície) sem alterar seu save principal."
	_btn_tutorial.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.075, 0.085, 0.125, 0.94), Color(0.46, 0.62, 0.88)))
	_btn_tutorial.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.115, 0.135, 0.200, 0.98), Color(0.68, 0.84, 1.0)))
	_btn_tutorial.pressed.connect(_ao_clicar_rejogar_tutorial)
	vb.add_child(_btn_tutorial)

	# 3b. Rejogar diretamente o Tutorial da Superfície
	var btn_tut_surf := Button.new()
	btn_tut_surf.name = "BtnTutorialSuperficie"
	btn_tut_surf.text = "TUTORIAL DA SUPERFÍCIE"
	btn_tut_surf.custom_minimum_size = Vector2(360, 36)
	btn_tut_surf.add_theme_font_size_override("font_size", 11)
	btn_tut_surf.tooltip_text = "Abre diretamente o tutorial separado da Superfície (Inventário, Aliados IA, Negociação, Mercado e Santuário)."
	btn_tut_surf.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.068, 0.082, 0.095, 0.92), Color(0.42, 0.64, 0.66)))
	btn_tut_surf.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.100, 0.128, 0.145, 0.98), Color(0.64, 0.86, 0.88)))
	btn_tut_surf.pressed.connect(_ao_clicar_tutorial_superficie)
	vb.add_child(btn_tut_surf)

	# 4. Configurações e Créditos (lado a lado para manter o menu enxuto)
	var linha_extras := HBoxContainer.new()
	linha_extras.add_theme_constant_override("separation", 8)
	vb.add_child(linha_extras)

	_btn_config = Button.new()
	_btn_config.name = "BtnConfiguracoes"
	_btn_config.text = "CONFIGURAÇÕES"
	_btn_config.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_config.custom_minimum_size = Vector2(0, 42)
	_btn_config.add_theme_font_size_override("font_size", 13)
	_btn_config.pressed.connect(_abrir_configuracoes)
	linha_extras.add_child(_btn_config)

	var btn_cred := Button.new()
	btn_cred.name = "BtnCreditos"
	btn_cred.text = "CRÉDITOS"
	btn_cred.custom_minimum_size = Vector2(130, 42)
	btn_cred.add_theme_font_size_override("font_size", 13)
	btn_cred.pressed.connect(_abrir_creditos)
	linha_extras.add_child(btn_cred)

	# 4. Sair
	_btn_sair = Button.new()
	_btn_sair.name = "BtnSair"
	_btn_sair.text = "SAIR"
	_btn_sair.custom_minimum_size = Vector2(360, 40)
	_btn_sair.add_theme_font_size_override("font_size", 13)
	_btn_sair.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.095, 0.045, 0.048, 0.94), Color(0.46, 0.24, 0.24)))
	_btn_sair.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.165, 0.065, 0.068, 0.98), Color(0.84, 0.36, 0.34)))
	_btn_sair.pressed.connect(_ao_clicar_sair)
	vb.add_child(_btn_sair)

	_btn_novo.grab_focus()


func _atualizar_botao_continuar() -> void:
	var resumo := RunState.resumo_save_ativo()
	if resumo.is_empty():
		_btn_continuar.disabled = true
		_lbl_continuar_sub.text = "Nenhuma expedição salva"
		_lbl_continuar_sub.add_theme_color_override("font_color", Color(0.46, 0.45, 0.44))
		return
	_btn_continuar.disabled = false
	var dia := int(resumo.get("dia", 1))
	var andar := int(resumo.get("andar", 1))
	var nivel_g := int(resumo.get("nivel_grupo", 1))
	var dif_nome := String(resumo.get("dificuldade_nome", "Peregrino"))
	var em_cid := bool(resumo.get("em_cidade", true))
	var local_txt := "Cidade" if em_cid else ("Andar %d" % andar)
	_lbl_continuar_sub.text = "Dia %d/7 · %s · Grupo Nv.%d (%s)" % [dia, local_txt, nivel_g, dif_nome]
	_lbl_continuar_sub.add_theme_color_override("font_color", Color(0.76, 0.92, 0.72))


func _ao_clicar_novo_jogo() -> void:
	if _transicionando:
		return
	_transicionando = true
	get_tree().change_scene_to_file(CENA_CRIACAO)


func _ao_clicar_continuar() -> void:
	if _transicionando or _btn_continuar.disabled:
		return
	if not RunState.carregar_run_salva():
		_atualizar_botao_continuar()
		return
	_transicionando = true
	var destino := CENA_CIDADE if RunState.em_cidade else ("res://andar_2_floresta.tscn" if RunState.andar == 2 else CENA_JOGO)
	get_tree().change_scene_to_file(destino)


func _ao_clicar_rejogar_tutorial() -> void:
	if _transicionando:
		return
	_transicionando = true
	AudioManager.play_sfx("ui_confirm", false, -4.0)
	TutorialManager.start_replay_tutorial()


func _ao_clicar_tutorial_superficie() -> void:
	if _transicionando:
		return
	_transicionando = true
	AudioManager.play_sfx("ui_confirm", false, -4.0)
	TutorialManager.start_surface_tutorial(true)


func _ao_clicar_sair() -> void:
	get_tree().quit()


func _montar_seletor_idioma_topo() -> void:
	var p := PanelContainer.new()
	p.name = "PainelIdiomaTopo"
	p.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.045, 0.048, 0.062, 0.90), ThemeFactory.COR_BORDA_CLARA))
	p.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 16)
	add_child(p)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	p.add_child(hb)

	var lbl := ThemeFactory.rotulo("Idioma", 11, ThemeFactory.COR_DESTAQUE)
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	hb.add_child(lbl)

	var opt := OptionButton.new()
	opt.name = "BtnIdiomaMenu"
	opt.custom_minimum_size = Vector2(150, 28)
	opt.add_theme_font_size_override("font_size", 11)
	var loc_node := get_node_or_null("/root/Loc")
	if loc_node != null:
		loc_node.call("configure_language_selector", opt)
	hb.add_child(opt)


func _montar_rodape_versao() -> void:
	var lbl := ThemeFactory.rotulo("DEMO v0.1  ·  Criado por Leonardo Borges Alves", 11, Color(0.76, 0.72, 0.64, 0.85))
	lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.90))
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lbl)


func _montar_modal_creditos() -> void:
	_modal_creditos = ColorRect.new()
	_modal_creditos.name = "ModalCreditos"
	_modal_creditos.color = Color(0.008, 0.009, 0.015, 0.82)
	_modal_creditos.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_creditos.visible = false
	add_child(_modal_creditos)

	var cen := CenterContainer.new()
	cen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_creditos.add_child(cen)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(540, 0)
	painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.98))
	cen.add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	painel.add_child(col)

	var cab := HBoxContainer.new()
	col.add_child(cab)
	var tit := ThemeFactory.titulo("CRÉDITOS & CONTROLES", 18, ThemeFactory.COR_DESTAQUE, 3)
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(tit)
	var btn_f := Button.new()
	btn_f.text = "Fechar (Esc)"
	btn_f.custom_minimum_size = Vector2(106, 28)
	btn_f.pressed.connect(func() -> void: _modal_creditos.visible = false)
	cab.add_child(btn_f)

	col.add_child(HSeparator.new())

	var corpo := ThemeFactory.rotulo(
		"NO RETURN: LABYRINTH — DEMO v0.1\n\n"
		+ "Criação, Game Design, Direção de Arte e Programação:\n"
		+ "Leonardo Borges Alves\n\n"
		+ "Motor: Godot Engine 4.7\n\n"
		+ "CONTEÚDO DA DEMO:\n"
		+ "• Tutorial interativo completo (Caverna + Superfície)\n"
		+ "• Cidade Refúgio, Taverna, Santuário, Mercador, Ferreiro e Baú\n"
		+ "• Grupo de até 4 integrantes (3 NPCs controlados por IA + Negociação)\n"
		+ "• Andar 1: Cavernas dos Goblins + Chefe Cérbero\n"
		+ "• Andar 2: Floresta Sombria + Chefe Wyvern Noturno\n\n"
		+ "CONTROLES: WASD/Setas (Mover) · E (Interagir) · I/TAB (Inventário) · B (Mochila) · F (Fogueira) · R (Descansar) · Q (Poção) · M (Mapa) · Esc (Pausa)",
		11,
		ThemeFactory.COR_TEXTO
	)
	corpo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(corpo)


func _abrir_creditos() -> void:
	if _modal_creditos != null:
		AudioManager.play_sfx("ui_click", false, -5.0)
		_modal_creditos.visible = true


# ---------------------------------------------------------------- Modal de Configurações

func _montar_modal_config() -> void:
	_modal_config = ColorRect.new()
	_modal_config.name = "ModalConfiguracoes"
	_modal_config.color = Color(0.008, 0.009, 0.015, 0.80)
	_modal_config.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_config.visible = false
	add_child(_modal_config)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_config.add_child(centro)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(560, 380)
	painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.97))
	centro.add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	painel.add_child(col)

	var cab := HBoxContainer.new()
	col.add_child(cab)
	var tit := ThemeFactory.titulo("CONFIGURAÇÕES", 18, ThemeFactory.COR_DESTAQUE, 3)
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(tit)
	var btn_f := Button.new()
	btn_f.text = "Fechar (Esc)"
	btn_f.custom_minimum_size = Vector2(106, 28)
	btn_f.pressed.connect(_fechar_configuracoes)
	cab.add_child(btn_f)

	var abas := HBoxContainer.new()
	abas.add_theme_constant_override("separation", 8)
	col.add_child(abas)
	_config_botoes_aba.clear()
	for par in [["audio", "Áudio"], ["video", "Vídeo"], ["jogabilidade", "Jogabilidade"]]:
		var aid: String = par[0]
		var b := Button.new()
		b.text = String(par[1])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 30)
		b.pressed.connect(func() -> void:
			AudioManager.play_sfx("ui_tab", false, -5.0)
			_config_aba = aid
			_reconstruir_conteudo_config()
		)
		abas.add_child(b)
		_config_botoes_aba[aid] = b

	col.add_child(HSeparator.new())

	_config_conteudo = VBoxContainer.new()
	_config_conteudo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_config_conteudo.add_theme_constant_override("separation", 10)
	col.add_child(_config_conteudo)

	var rod := HBoxContainer.new()
	rod.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(rod)
	var btn_salvar := Button.new()
	btn_salvar.text = "Salvar e Fechar"
	btn_salvar.custom_minimum_size = Vector2(160, 34)
	btn_salvar.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.14, 0.11, 0.06), ThemeFactory.COR_DESTAQUE))
	btn_salvar.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_confirm", false, -4.0)
		RunState.salvar_configuracoes()
		_fechar_configuracoes()
	)
	rod.add_child(btn_salvar)


func _abrir_configuracoes() -> void:
	AudioManager.play_sfx("ui_open", false, -5.0)
	_modal_config.visible = true
	_reconstruir_conteudo_config()


func _fechar_configuracoes() -> void:
	AudioManager.play_sfx("ui_close", false, -5.0)
	_modal_config.visible = false


func _reconstruir_conteudo_config() -> void:
	for aid in _config_botoes_aba:
		var b: Button = _config_botoes_aba[aid]
		var ativo := String(aid) == _config_aba
		b.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.18, 0.14, 0.07) if ativo else Color(0.05, 0.05, 0.06), ThemeFactory.COR_DESTAQUE if ativo else ThemeFactory.COR_BORDA))
	for filho in _config_conteudo.get_children():
		_config_conteudo.remove_child(filho)
		filho.queue_free()

	match _config_aba:
		"audio":
			_adicionar_slider("Volume Geral (Master)", RunState.vol_geral, 0.0, 1.0, func(v: float) -> void:
				RunState.vol_geral = v
				AudioManager.definir_volume_bus(AudioManager.BUS_MASTER, v)
			)
			_adicionar_slider("Volume Música (Music)", RunState.vol_musica, 0.0, 1.0, func(v: float) -> void:
				RunState.vol_musica = v
				AudioManager.definir_volume_bus(AudioManager.BUS_MUSIC, v)
			)
			_adicionar_slider("Volume Efeitos (SFX)", RunState.vol_sfx, 0.0, 1.0, func(v: float) -> void:
				RunState.vol_sfx = v
				AudioManager.definir_volume_bus(AudioManager.BUS_SFX, v)
				AudioManager.play_sfx("ui_click", false, -5.0)
			)
		"video":
			_adicionar_toggle("Modo Tela Cheia", RunState.tela_cheia, "Alterna entre Tela Cheia e Janela (1280×720).", func(ativo: bool) -> void:
				RunState.tela_cheia = ativo
				RunState.aplicar_configuracoes_sistema()
			)
			_adicionar_toggle("Sincronização Vertical (V-Sync)", RunState.vsync_ativo, "Evita cortes na imagem sincronizando quadros com o monitor.", func(ativo: bool) -> void:
				RunState.vsync_ativo = ativo
				RunState.aplicar_configuracoes_sistema()
			)
			_adicionar_slider("Brilho", RunState.brilho, 0.6, 1.4, func(v: float) -> void:
				RunState.brilho = v
			)
		"jogabilidade":
			var hb_lang := HBoxContainer.new()
			hb_lang.add_theme_constant_override("separation", 12)
			_config_conteudo.add_child(hb_lang)
			var lbl_lang := ThemeFactory.rotulo("Idioma", 12, ThemeFactory.COR_TEXTO)
			lbl_lang.custom_minimum_size = Vector2(180, 0)
			lbl_lang.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			hb_lang.add_child(lbl_lang)
			var opt_lang := OptionButton.new()
			opt_lang.name = "BtnIdiomaConfig"
			opt_lang.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			opt_lang.custom_minimum_size = Vector2(0, 30)
			var loc_cfg := get_node_or_null("/root/Loc")
			if loc_cfg != null:
				loc_cfg.call("configure_language_selector", opt_lang)
			hb_lang.add_child(opt_lang)
			_adicionar_toggle("Ativar Tutorial da Superfície", RunState.tutorial_ativo, "Mantém o tutorial guiado com o Ancião Kaelen e dicas na Caverna.", func(ativo: bool) -> void:
				RunState.tutorial_ativo = ativo
				if ativo:
					RunState.tutorial_concluido = false
			)
			_adicionar_toggle("Auto-ataque em Combate", RunState.ataque_automatico, "Ativa ataques básicos automáticos fora do combate de treino.", func(ativo: bool) -> void:
				RunState.ataque_automatico = ativo
			)


func _adicionar_slider(rotulo: String, valor: float, minimo: float, maximo: float, ao_mudar: Callable) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 12)
	_config_conteudo.add_child(hb)
	var lbl := ThemeFactory.rotulo(rotulo, 12, ThemeFactory.COR_TEXTO)
	lbl.custom_minimum_size = Vector2(180, 0)
	hb.add_child(lbl)
	var sl := HSlider.new()
	sl.min_value = minimo
	sl.max_value = maximo
	sl.step = 0.05
	sl.value = valor
	sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(sl)
	var val_lbl := ThemeFactory.rotulo("%d%%" % roundi(valor * 100.0), 11, ThemeFactory.COR_DESTAQUE)
	val_lbl.custom_minimum_size = Vector2(46, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hb.add_child(val_lbl)
	sl.value_changed.connect(func(nv: float) -> void:
		val_lbl.text = "%d%%" % roundi(nv * 100.0)
		ao_mudar.call(nv)
	)


func _adicionar_toggle(rotulo: String, valor: bool, dica: String, ao_mudar: Callable) -> void:
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	_config_conteudo.add_child(vb)
	var cb := CheckButton.new()
	cb.text = rotulo
	cb.button_pressed = valor
	cb.toggled.connect(ao_mudar)
	vb.add_child(cb)
	var ld := ThemeFactory.rotulo(dica, 10, ThemeFactory.COR_TEXTO_FRACO)
	ld.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(ld)


func _unhandled_input(evento: InputEvent) -> void:
	if _modal_creditos != null and _modal_creditos.visible and evento.is_action_pressed("ui_cancel"):
		_modal_creditos.visible = false
		get_viewport().set_input_as_handled()
		return
	if _modal_config != null and _modal_config.visible and evento.is_action_pressed("ui_cancel"):
		_fechar_configuracoes()
		get_viewport().set_input_as_handled()

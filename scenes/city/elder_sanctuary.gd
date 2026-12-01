extends Node2D
## Santuário dos Anciões: estrutura modular para as 4 classes ativas
## (Guerreiro, Ladino, Patrulheiro e Sacerdote), com braseiros de fogo vivo orgânico,
## Ancião interativo com Y-Sort/respiração idle e modal exclusivo das 5 trilhas da classe.

const CENA_CIDADE := "res://scenes/city/city_hub.tscn"
const CENA_FOGO := preload("res://scenes/city/animated_fire.tscn")
const CENA_TUTORIAL := preload("res://scenes/ui/tutorial_overlay.tscn")
const LIMITES_SANTUARIO := Rect2(26.0, 26.0, 1388.0, 752.0)
const POS_INICIAL_JOGADOR := Vector2(720.0, 686.0)
const BASE_Y_ANCIAO := -26.0
const ESCALA_ANCIAO := 0.65

## Multiplicador de escala somente para o Ancião (ajuste no Inspetor, ex: 1.75 ou 2.0)
@export var escala_anciao: float = 1.75

@onready var world: Node2D = $World
@onready var mapa_santuario: Sprite2D = $World/ChaoLayer/MapaSantuario
@onready var ysort_area: Node2D = $World/YSortArea
@onready var anciao_npc: Node2D = $World/YSortArea/AnciaoNPC
@onready var anciao_sombra: Sprite2D = $World/YSortArea/AnciaoNPC/Sombra
@onready var anciao_corpo: Sprite2D = $World/YSortArea/AnciaoNPC/Corpo
@onready var player_actor: PlayerActor = $World/YSortArea/Player
@onready var area_jogador: Area2D = $World/YSortArea/Player/AreaJogador
@onready var marker_anciao: Marker2D = $World/PontosInteracao/Marker_Anciao
@onready var area_anciao: Area2D = $World/PontosInteracao/Marker_Anciao/Area_Anciao
@onready var marker_saida: Marker2D = $World/PontosInteracao/Marker_SaidaSul
@onready var area_saida: Area2D = $World/PontosInteracao/Marker_SaidaSul/Area_SaidaSul
@onready var ui_layer: CanvasLayer = $UILayer
@onready var ficha: CharacterSheet = $UILayer/Ficha
@onready var inventario_tela: InventoryScreen = $UILayer/Inventario

var _tema: Theme
var _classe_atual := "guerreiro"
var _indice_membro := 0
var _ponto_atual := ""
var _tempo := 0.0
var _fogos_animados: Array[AnimatedFire] = []
var _luz_altar: PointLight2D = null
var _placas: Array[Node2D] = []
var _anciao_anim: SpriteAnimator2D = null

# UI
var _hud_topo: PanelContainer
var _lbl_titulo: Label
var _lbl_anciao_hud: Label
var _lbl_msg: Label
var _hud_party_bar: HBoxContainer
var _prompt_box: PanelContainer
var _prompt: Label
var _modal_fundo: ColorRect
var _modal_painel: PanelContainer
var _modal_titulo: Label
var _modal_subtitulo: Label
var _modal_retrato: TextureRect
var _modal_fala: Label
var _modal_seletor_party: HBoxContainer
var _modal_conteudo: VBoxContainer
var _tutorial: TutorialOverlay


func _ready() -> void:
	_tema = ThemeFactory.criar_tema()
	ficha.theme = _tema
	inventario_tela.theme = _tema
	ficha.visible = false
	inventario_tela.visible = false
	ficha.atributo_alterado.connect(_atualizar_hud)
	inventario_tela.alterado.connect(_atualizar_hud)

	RunState.preparar_cidade()
	_indice_membro = 0
	var alvo := _membro_selecionado()
	var classe_ref := RunState.santuario_classe_id
	if alvo != null:
		classe_ref = alvo.classe_id
	elif classe_ref == "":
		classe_ref = RunState.classe_id

	var prot: PlayerCharacter = RunState.protagonista()
	player_actor.definir_classe(prot.classe_id if prot != null else classe_ref)
	player_actor.definir_modo_cidade(true, LIMITES_SANTUARIO)
	player_actor.definir_obstaculos_cidade([])
	player_actor.teletransportar_cidade(POS_INICIAL_JOGADOR)
	var cam := player_actor.get_node_or_null("Camera2D") as Camera2D
	if cam != null:
		cam.make_current()
		cam.reset_smoothing()

	anciao_sombra.texture = PixelArt.gerar_sombra()
	anciao_sombra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var esc_atual := _escala_final_anciao()
	anciao_sombra.scale = Vector2(1.45, 1.15) * maxf(1.0, escala_anciao * 0.82)
	anciao_sombra.modulate = Color(1, 1, 1, 0.72)
	anciao_npc.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anciao_corpo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anciao_corpo.scale = Vector2(esc_atual, esc_atual)
	anciao_corpo.position = Vector2(0.0, BASE_Y_ANCIAO * esc_atual)

	_construir_ui()
	_conectar_areas()
	_aplicar_classe_santuario(classe_ref)
	_atualizar_hud()
	AudioManager.play_music("sanctuary_ambience", -5.0)
	var d := ElderArt.dados(_classe_atual)
	_mostrar_mensagem("Você entrou no %s. Aproxime-se do %s e pressione E." % [
		String(d.get("titulo", "Santuário")),
		String(d.get("anciao_nome", "Ancião")),
	])
	_tutorial = CENA_TUTORIAL.instantiate() as TutorialOverlay
	add_child(_tutorial)
	_tutorial.mostrar_etapa_se_pendente(0)


# ---------------------------------------------------------------- configuração modular do santuário

func _escala_final_anciao() -> float:
	return ESCALA_ANCIAO * maxf(0.5, escala_anciao)


func _aplicar_classe_santuario(classe_id: String) -> void:
	_classe_atual = CharacterArt.normalizar_classe(classe_id)
	RunState.santuario_classe_id = _classe_atual
	var d := ElderArt.dados(_classe_atual)

	var tex_mapa := ElderArt.textura_mapa(_classe_atual)
	if tex_mapa != null:
		mapa_santuario.texture = tex_mapa
		mapa_santuario.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		var tam := tex_mapa.get_size()
		if tam.x > 0.0 and tam.y > 0.0:
			mapa_santuario.scale = Vector2(1440.0 / tam.x, 804.0 / tam.y)

	var tex_elder := ElderArt.textura_anciao_sheet(_classe_atual)
	if tex_elder != null:
		var esc := ElderArt.escala_para_altura(tex_elder, 72.0 * (maxf(0.5, escala_anciao) / 1.75))
		var hf := ElderArt.contar_hframes(tex_elder)
		anciao_corpo.texture = tex_elder
		anciao_corpo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		anciao_corpo.position = Vector2(0.0, BASE_Y_ANCIAO * esc)
		anciao_corpo.scale = Vector2(esc, esc)
		if _anciao_anim == null:
			_anciao_anim = SpriteAnimator2D.new()
			_anciao_anim.name = "SpriteAnimator2D"
			anciao_npc.add_child(_anciao_anim)
			_anciao_anim.configurar(anciao_corpo, anciao_npc, 0.4)
		_anciao_anim.atualizar_base(Vector2(esc, esc), Vector2(0.0, BASE_Y_ANCIAO * esc))
		if hf > 1:
			_anciao_anim.configurar_spritesheet(anciao_corpo, tex_elder, hf, 1, {"idle": [0, 1, 2, 3]}, 4.2)
		else:
			anciao_corpo.hframes = 1
			anciao_corpo.vframes = 1
			anciao_corpo.frame = 0

	_reconstruir_fogos_e_placas(d)


func _reconstruir_fogos_e_placas(d: Dictionary) -> void:
	for f in _fogos_animados:
		if is_instance_valid(f):
			f.queue_free()
	_fogos_animados.clear()

	if _luz_altar != null and is_instance_valid(_luz_altar):
		_luz_altar.queue_free()
		_luz_altar = null

	for pl in _placas:
		if is_instance_valid(pl):
			pl.queue_free()
	_placas.clear()

	var braseiros: Array = d.get("braseiros", [])
	for i in braseiros.size():
		var pos: Vector2 = braseiros[i]
		var fogo := CENA_FOGO.instantiate() as AnimatedFire
		fogo.name = "BraseiroSantuario_%d" % i
		fogo.position = pos
		fogo.configurar("chama_braseiro", 1.10, 3.0, float(i) * 1.37)
		ysort_area.add_child(fogo)
		_fogos_animados.append(fogo)

	var cor_tema: Color = d.get("cor_tema", Color(0.96, 0.74, 0.36, 1.0))
	_luz_altar = PointLight2D.new()
	_luz_altar.name = "LuzAltarRunico"
	_luz_altar.position = Vector2(720.0, 466.0)
	_luz_altar.texture = PixelArt.gerar_textura_luz(96)
	_luz_altar.color = cor_tema
	_luz_altar.energy = 0.88
	_luz_altar.texture_scale = 3.6
	_luz_altar.shadow_enabled = false
	world.add_child(_luz_altar)

	var y_placa_anciao := 568.0 - 58.0 * _escala_final_anciao() - 18.0
	_adicionar_placa(Vector2(720.0, y_placa_anciao), String(d.get("anciao_nome", "Ancião")), "[E] Caminhos do Ancião", cor_tema)
	_adicionar_placa(Vector2(720.0, 742.0), "RETORNO À CIDADE", "[E] Voltar à Praça", Color(0.86, 0.88, 0.94))


func _adicionar_placa(pos: Vector2, titulo: String, subtitulo: String, cor_detalhe: Color) -> void:
	var ancora := Node2D.new()
	ancora.position = pos
	ancora.z_index = 12
	world.add_child(ancora)
	_placas.append(ancora)

	var placa := PanelContainer.new()
	placa.light_mask = 0
	placa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.035, 0.038, 0.052, 0.88)
	estilo.border_color = Color(cor_detalhe.r, cor_detalhe.g, cor_detalhe.b, 0.84)
	estilo.set_border_width_all(1)
	estilo.set_corner_radius_all(3)
	estilo.content_margin_left = 10
	estilo.content_margin_right = 10
	estilo.content_margin_top = 4
	estilo.content_margin_bottom = 4
	placa.add_theme_stylebox_override("panel", estilo)
	placa.custom_minimum_size = Vector2(210, 0)
	placa.position = Vector2(-105, -20)
	ancora.add_child(placa)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 1)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placa.add_child(vb)

	var rot_t := Label.new()
	rot_t.text = titulo
	rot_t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot_t.light_mask = 0
	rot_t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rot_t.add_theme_font_size_override("font_size", 10)
	rot_t.add_theme_color_override("font_color", cor_detalhe)
	rot_t.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.98))
	rot_t.add_theme_constant_override("outline_size", 4)
	vb.add_child(rot_t)

	var rot_s := Label.new()
	rot_s.text = subtitulo
	rot_s.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot_s.light_mask = 0
	rot_s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rot_s.add_theme_font_size_override("font_size", 9)
	rot_s.add_theme_color_override("font_color", Color(0.92, 0.89, 0.82))
	rot_s.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	rot_s.add_theme_constant_override("outline_size", 3)
	vb.add_child(rot_s)


# ---------------------------------------------------------------- áreas de interação

func _conectar_areas() -> void:
	area_anciao.area_entered.connect(func(a: Area2D) -> void: _ao_entrar_area("anciao", a))
	area_anciao.area_exited.connect(func(a: Area2D) -> void: _ao_sair_area("anciao", a))
	area_saida.area_entered.connect(func(a: Area2D) -> void: _ao_entrar_area("saida", a))
	area_saida.area_exited.connect(func(a: Area2D) -> void: _ao_sair_area("saida", a))


func _ao_entrar_area(id: String, outra: Area2D) -> void:
	if outra != area_jogador:
		return
	_ponto_atual = id
	_atualizar_prompt()


func _ao_sair_area(id: String, outra: Area2D) -> void:
	if outra != area_jogador:
		return
	if _ponto_atual == id:
		_ponto_atual = _detectar_ponto_proximo()
		_atualizar_prompt()


func _detectar_ponto_proximo() -> String:
	var pos := player_actor.position
	if pos.distance_to(marker_anciao.position) <= 84.0:
		return "anciao"
	if pos.distance_to(marker_saida.position) <= 72.0:
		return "saida"
	return ""


# ---------------------------------------------------------------- party helpers

func _membros_disponiveis() -> Array[PlayerCharacter]:
	var lista: Array[PlayerCharacter] = []
	if RunState.expedition != null:
		for m in RunState.expedition.party:
			if m is PlayerCharacter and (m as PlayerCharacter).esta_vivo():
				lista.append(m as PlayerCharacter)
	if lista.is_empty() and RunState.player != null:
		lista.append(RunState.player)
	return lista


func _membro_selecionado() -> PlayerCharacter:
	var lista := _membros_disponiveis()
	if lista.is_empty():
		return RunState.protagonista()
	_indice_membro = clampi(_indice_membro, 0, lista.size() - 1)
	return lista[_indice_membro]


func selecionar_membro(idx: int) -> void:
	var lista := _membros_disponiveis()
	if lista.is_empty():
		return
	_indice_membro = clampi(idx, 0, lista.size() - 1)
	var p := lista[_indice_membro]
	if p.classe_id != _classe_atual:
		_aplicar_classe_santuario(p.classe_id)
	_atualizar_hud()
	if _modal_fundo != null and _modal_fundo.visible:
		_reconstruir_modal_anciao()


# ---------------------------------------------------------------- UI

func _construir_ui() -> void:
	_hud_topo = PanelContainer.new()
	_hud_topo.theme = _tema
	_hud_topo.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.95))
	_hud_topo.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	_hud_topo.custom_minimum_size = Vector2(540, 0)
	ui_layer.add_child(_hud_topo)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 5)
	_hud_topo.add_child(col)

	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 12)
	col.add_child(linha)

	_lbl_titulo = ThemeFactory.titulo("SANTUÁRIO DO GUERREIRO", 12, ThemeFactory.COR_DESTAQUE, 3)
	linha.add_child(_lbl_titulo)

	_lbl_anciao_hud = ThemeFactory.rotulo("", 10, ThemeFactory.COR_TEXTO_FRACO)
	_lbl_anciao_hud.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_anciao_hud.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	linha.add_child(_lbl_anciao_hud)

	_hud_party_bar = HBoxContainer.new()
	_hud_party_bar.add_theme_constant_override("separation", 6)
	col.add_child(_hud_party_bar)

	_lbl_msg = ThemeFactory.rotulo("", 10, ThemeFactory.COR_TEXTO_FRACO)
	_lbl_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(_lbl_msg)

	# Dicas de controle no canto superior direito
	var painel_atalhos := PanelContainer.new()
	painel_atalhos.theme = _tema
	painel_atalhos.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_interno())
	painel_atalhos.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	painel_atalhos.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	ui_layer.add_child(painel_atalhos)
	var dicas := ThemeFactory.rotulo("WASD mover · E interagir · I equipamento · C essências · Esc voltar à cidade", 10, ThemeFactory.COR_TEXTO_FRACO)
	painel_atalhos.add_child(dicas)

	# Prompt inferior
	_prompt_box = PanelContainer.new()
	_prompt_box.theme = _tema
	_prompt_box.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.045, 0.042, 0.056, 0.94), ThemeFactory.COR_DESTAQUE))
	_prompt_box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 26)
	_prompt_box.visible = false
	ui_layer.add_child(_prompt_box)

	_prompt = ThemeFactory.rotulo("", 12, ThemeFactory.COR_DESTAQUE)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_box.add_child(_prompt)

	# Modal do Ancião (Caminhos do Ancião - 5 trilhas exclusivas da classe)
	_modal_fundo = ColorRect.new()
	_modal_fundo.theme = _tema
	_modal_fundo.color = Color(0.01, 0.012, 0.018, 0.80)
	_modal_fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_fundo.visible = false
	ui_layer.add_child(_modal_fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_fundo.add_child(centro)

	_modal_painel = PanelContainer.new()
	_modal_painel.custom_minimum_size = Vector2(780, 520)
	_modal_painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(ThemeFactory.COR_PAINEL, ThemeFactory.COR_BORDA_CLARA))
	centro.add_child(_modal_painel)

	var col_m := VBoxContainer.new()
	col_m.add_theme_constant_override("separation", 8)
	_modal_painel.add_child(col_m)

	var cab := HBoxContainer.new()
	cab.add_theme_constant_override("separation", 12)
	col_m.add_child(cab)

	_modal_retrato = TextureRect.new()
	_modal_retrato.custom_minimum_size = Vector2(56, 56)
	_modal_retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_modal_retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_modal_retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cab.add_child(_modal_retrato)

	var tit_box := VBoxContainer.new()
	tit_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cab.add_child(tit_box)

	_modal_titulo = ThemeFactory.titulo("CAMINHOS DO ANCIÃO", 17, ThemeFactory.COR_DESTAQUE, 3)
	tit_box.add_child(_modal_titulo)

	_modal_subtitulo = ThemeFactory.rotulo("", 11, ThemeFactory.COR_TEXTO_FRACO)
	tit_box.add_child(_modal_subtitulo)

	var btn_fechar := Button.new()
	btn_fechar.text = "Fechar (Esc)"
	btn_fechar.custom_minimum_size = Vector2(108, 30)
	btn_fechar.pressed.connect(fechar_modal)
	cab.add_child(btn_fechar)

	_modal_fala = ThemeFactory.rotulo("", 11, Color(0.92, 0.87, 0.74))
	_modal_fala.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col_m.add_child(_modal_fala)

	# Seletor rápido de integrantes da party
	_modal_seletor_party = HBoxContainer.new()
	_modal_seletor_party.add_theme_constant_override("separation", 6)
	col_m.add_child(_modal_seletor_party)

	col_m.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	col_m.add_child(scroll)

	_modal_conteudo = VBoxContainer.new()
	_modal_conteudo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_conteudo.add_theme_constant_override("separation", 8)
	scroll.add_child(_modal_conteudo)


func _atualizar_hud() -> void:
	var d := ElderArt.dados(_classe_atual)
	var cor_tema: Color = d.get("cor_tema", ThemeFactory.COR_DESTAQUE)
	_lbl_titulo.text = String(d.get("titulo", "SANTUÁRIO"))
	_lbl_titulo.add_theme_color_override("font_color", cor_tema)
	var p := _membro_selecionado()
	if p != null:
		_lbl_anciao_hud.text = "%s (%s) · %s" % [p.nome, p.classe_base, p.nome_caminho_anciao()]

	for f in _hud_party_bar.get_children():
		f.queue_free()

	var membros := _membros_disponiveis()
	for i in membros.size():
		var m := membros[i]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(124, 30)
		var ativo := i == _indice_membro
		var cor_borda := cor_tema if ativo else ThemeFactory.COR_BORDA
		var cor_fundo := Color(0.11, 0.095, 0.075, 0.96) if ativo else Color(0.055, 0.058, 0.072, 0.90)
		btn.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(cor_fundo, cor_borda))
		btn.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.15, 0.13, 0.10, 0.98), cor_tema))
		btn.text = "%s (%s)" % [m.nome, m.classe_base.substr(0, 3).to_upper()]
		btn.add_theme_font_size_override("font_size", 10)
		btn.pressed.connect(func() -> void: selecionar_membro(i))
		_hud_party_bar.add_child(btn)


func _atualizar_prompt() -> void:
	if _ponto_atual == "" or _esta_bloqueado():
		_prompt_box.visible = false
		return
	_prompt_box.visible = true
	if _ponto_atual == "anciao":
		var d := ElderArt.dados(_classe_atual)
		_prompt.text = "[E] Falar com o %s" % String(d.get("anciao_nome", "Ancião"))
	elif _ponto_atual == "saida":
		_prompt.text = "[E] Retornar à Praça da Cidade"


func _mostrar_mensagem(texto: String) -> void:
	if _lbl_msg != null:
		_lbl_msg.text = texto


# ---------------------------------------------------------------- modal dos Caminhos do Ancião

func abrir_dialogo_anciao() -> void:
	if _tutorial != null:
		_tutorial.concluir_etapa(0)
	_modal_fundo.visible = true
	_atualizar_prompt()
	_reconstruir_modal_anciao()


func fechar_modal() -> void:
	_modal_fundo.visible = false
	_atualizar_hud()
	_atualizar_prompt()


func _reconstruir_modal_anciao() -> void:
	var p := _membro_selecionado()
	if p == null:
		return
	var d := ElderArt.dados(p.classe_id)
	var cor_tema: Color = d.get("cor_tema", ThemeFactory.COR_DESTAQUE)

	_modal_retrato.texture = ElderArt.textura_anciao(p.classe_id)
	_modal_titulo.text = String(d.get("anciao_nome", "Ancião")) + " — Caminhos do Ancião"
	_modal_titulo.add_theme_color_override("font_color", cor_tema)
	_modal_subtitulo.text = "Personagem: %s (%s) · Caminho atual: %s" % [p.nome, p.classe_base, p.nome_caminho_anciao()]
	_modal_fala.text = "\"%s\"" % String(d.get("fala", "Escolha com sabedoria."))

	for filho in _modal_seletor_party.get_children():
		_modal_seletor_party.remove_child(filho)
		filho.queue_free()
	var membros := _membros_disponiveis()
	var lbl_sel := ThemeFactory.rotulo("Grupo:", 10, ThemeFactory.COR_TEXTO_FRACO)
	_modal_seletor_party.add_child(lbl_sel)
	for i in membros.size():
		var m := membros[i]
		var b := Button.new()
		var sel := i == _indice_membro
		b.text = "%s · %s" % [m.nome, m.classe_base]
		b.custom_minimum_size = Vector2(142, 28)
		b.add_theme_font_size_override("font_size", 10)
		b.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(
			Color(0.14, 0.11, 0.08, 0.96) if sel else Color(0.06, 0.065, 0.08, 0.90),
			cor_tema if sel else ThemeFactory.COR_BORDA
		))
		b.pressed.connect(func() -> void: selecionar_membro(i))
		_modal_seletor_party.add_child(b)

	for filho in _modal_conteudo.get_children():
		_modal_conteudo.remove_child(filho)
		filho.queue_free()

	# Apenas as 5 trilhas exclusivas da classe do personagem selecionado
	var trilhas := ElderPathDB.trilhas_da_classe(p.classe_id)
	var ja_selou := p.tem_caminho_anciao()

	for trilha_var in trilhas:
		var trilha: Dictionary = trilha_var
		var tid := String(trilha.get("id", ""))
		var eh_escolhida := ja_selou and p.elder_path_id == tid

		var card := PanelContainer.new()
		var borda := cor_tema if eh_escolhida else (Color(0.24, 0.24, 0.28, 0.65) if ja_selou else ThemeFactory.COR_BORDA_CLARA)
		var fundo := Color(0.10, 0.085, 0.062, 0.96) if eh_escolhida else (Color(0.04, 0.042, 0.052, 0.72) if ja_selou else Color(0.06, 0.062, 0.078, 0.94))
		card.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(fundo, borda))
		_modal_conteudo.add_child(card)

		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 4)
		card.add_child(vb)

		var topo := HBoxContainer.new()
		topo.add_theme_constant_override("separation", 8)
		vb.add_child(topo)

		var nome_lbl := ThemeFactory.titulo(String(trilha.get("nome", tid)), 13, cor_tema if eh_escolhida or not ja_selou else Color(0.55, 0.55, 0.60), 2)
		nome_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		topo.add_child(nome_lbl)

		if not ja_selou:
			var custo_nv1 := ElderPathDB.custo_selar_nivel_1()
			var pode_nv1 := RunState.ouro >= custo_nv1
			var btn_selar := Button.new()
			btn_selar.text = "Selar Nível 1 (%d Ouro · Irreversível)" % custo_nv1
			btn_selar.disabled = not pode_nv1
			btn_selar.tooltip_text = "Selar o Nível 1 por %d Ouro" % custo_nv1 if pode_nv1 else "Requer %d Ouro (atual: %d)" % [custo_nv1, RunState.ouro]
			btn_selar.custom_minimum_size = Vector2(236, 28)
			btn_selar.add_theme_font_size_override("font_size", 10)
			btn_selar.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.18, 0.12, 0.05, 0.96) if pode_nv1 else Color(0.08, 0.08, 0.10, 0.85), cor_tema if pode_nv1 else Color(0.32, 0.30, 0.30)))
			btn_selar.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.28, 0.18, 0.07, 0.98), Color(1.0, 0.88, 0.52)))
			btn_selar.pressed.connect(func() -> void: _selar_caminho(p, tid))
			topo.add_child(btn_selar)
		elif eh_escolhida:
			if p.elder_path_nivel < ElderPathDB.MAX_NIVEL:
				var prox_nv := p.elder_path_nivel + 1
				var check := p.pode_evoluir_caminho_anciao(RunState.ouro)
				var req_ouro := int(check.get("ouro", 0))
				var req_ess := int(check.get("essencias", 0))
				var pode_evo := bool(check.get("ok", false))
				var btn_evo := Button.new()
				btn_evo.text = "Evoluir Nv %d (%d Ouro · %d Ess.)" % [prox_nv, req_ouro, req_ess]
				btn_evo.disabled = not pode_evo
				btn_evo.tooltip_text = "Desbloquear Nível %d da maestria" % prox_nv if pode_evo else String(check.get("motivo", "Requisitos insuficientes"))
				btn_evo.custom_minimum_size = Vector2(228, 28)
				btn_evo.add_theme_font_size_override("font_size", 10)
				btn_evo.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(
					Color(0.14, 0.22, 0.12, 0.96) if pode_evo else Color(0.08, 0.08, 0.10, 0.85),
					Color(0.54, 0.88, 0.50) if pode_evo else Color(0.32, 0.30, 0.30)
				))
				btn_evo.pressed.connect(func() -> void: _evoluir_caminho(p))
				topo.add_child(btn_evo)
			else:
				var lbl_max := ThemeFactory.rotulo("✦ MAESTRIA MÁXIMA (Nv 5/5)", 10, cor_tema)
				topo.add_child(lbl_max)
		else:
			var lbl_bloq := ThemeFactory.rotulo("Bloqueada (outro juramento selado)", 10, Color(0.54, 0.50, 0.50))
			topo.add_child(lbl_bloq)

		var resumo := ThemeFactory.rotulo(String(trilha.get("resumo", "")), 10, ThemeFactory.COR_TEXTO_FRACO)
		resumo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(resumo)

		var nv_visivel := p.elder_path_nivel if eh_escolhida else 0
		var nv1_txt := ElderPathDB.texto_nivel(p.classe_id, tid, 1, nv_visivel)
		var lbl_nv1 := ThemeFactory.rotulo("  Nv 1: " + nv1_txt, 10, Color(0.92, 0.90, 0.82) if eh_escolhida or not ja_selou else Color(0.55, 0.55, 0.58))
		lbl_nv1.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vb.add_child(lbl_nv1)

		if eh_escolhida:
			for nv in range(2, ElderPathDB.MAX_NIVEL + 1):
				var txt_nv := ElderPathDB.texto_nivel(p.classe_id, tid, nv, p.elder_path_nivel)
				var desbloq := nv <= p.elder_path_nivel
				var cor_nv := Color(0.84, 0.92, 0.78) if desbloq else Color(0.46, 0.46, 0.52)
				var lnv := ThemeFactory.rotulo("  Nv %d: %s" % [nv, txt_nv], 10, cor_nv)
				lnv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				vb.add_child(lnv)
		else:
			var l_oculto := ThemeFactory.rotulo("  Nv 2..5: ??? (Oculto até selar e evoluir no Ancião)", 9, Color(0.48, 0.48, 0.54))
			vb.add_child(l_oculto)


func _selar_caminho(p: PlayerCharacter, trilha_id: String) -> void:
	var res := p.escolher_caminho_anciao(trilha_id, RunState.ouro)
	if bool(res.get("ok", false)):
		RunState.ouro = maxi(0, RunState.ouro - int(res.get("custo_ouro", 0)))
	_mostrar_mensagem(String(res.get("texto", "")))
	_atualizar_hud()
	_reconstruir_modal_anciao()


func _evoluir_caminho(p: PlayerCharacter) -> void:
	var res := p.evoluir_caminho_anciao(RunState.ouro)
	if bool(res.get("ok", false)):
		RunState.ouro = maxi(0, RunState.ouro - int(res.get("custo_ouro", 0)))
	_mostrar_mensagem(String(res.get("texto", "")))
	_atualizar_hud()
	_reconstruir_modal_anciao()


# ---------------------------------------------------------------- loop e input

func _process(delta: float) -> void:
	_tempo += delta
	# Respiração idle suave do Ancião (respeitando @export escala_anciao)
	# Pulso suave nas runas do altar central (animação 4-frames + respiração do Ancião rodam no SpriteAnimator2D)
	if _luz_altar != null:
		_luz_altar.energy = 0.78 + 0.16 * (0.5 + 0.5 * sin(_tempo * 2.4))
		_luz_altar.texture_scale = 3.55 + 0.14 * sin(_tempo * 1.9)

	var bloqueado := _esta_bloqueado()
	player_actor.bloqueio_movimento_cidade = bloqueado
	if not bloqueado:
		var prox := _detectar_ponto_proximo()
		if prox != _ponto_atual:
			_ponto_atual = prox
			_atualizar_prompt()


func _esta_bloqueado() -> bool:
	if _modal_fundo == null:
		return false
	return _modal_fundo.visible or ficha.visible or inventario_tela.visible


func retornar_a_cidade() -> void:
	RunState.retornando_do_santuario = true
	var cena := ResourceLoader.load(CENA_CIDADE) as PackedScene
	if cena != null:
		get_tree().call_deferred("change_scene_to_packed", cena)
	else:
		get_tree().change_scene_to_file(CENA_CIDADE)


func _unhandled_input(evento: InputEvent) -> void:
	if evento is InputEventKey and evento.echo:
		return
	if evento.is_action_pressed("ui_cancel"):
		if _modal_fundo.visible:
			fechar_modal()
		elif ficha.visible:
			ficha.fechar()
		elif inventario_tela.visible:
			inventario_tela.visible = false
		else:
			retornar_a_cidade()
		get_viewport().set_input_as_handled()
		return
	var eh_tab := evento is InputEventKey and (evento as InputEventKey).pressed and (evento as InputEventKey).keycode == KEY_TAB
	if evento.is_action_pressed("inventario") or eh_tab:
		if _modal_fundo.visible:
			return
		if ficha.visible:
			ficha.fechar()
		inventario_tela.alternar(RunState, "equipamento")
		get_viewport().set_input_as_handled()
		return
	if evento.is_action_pressed("ficha"):
		if _modal_fundo.visible:
			return
		if ficha.visible:
			ficha.fechar()
		inventario_tela.alternar(RunState, "essencias")
		get_viewport().set_input_as_handled()
		return
	if evento.is_action_pressed("interagir") and not _esta_bloqueado():
		var ponto := _ponto_atual if _ponto_atual != "" else _detectar_ponto_proximo()
		if ponto == "anciao":
			abrir_dialogo_anciao()
			get_viewport().set_input_as_handled()
		elif ponto == "saida":
			retornar_a_cidade()
			get_viewport().set_input_as_handled()

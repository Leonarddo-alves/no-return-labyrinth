class_name TutorialOverlay
extends CanvasLayer
## Tutorial Obrigatório Estilo Undertale:
## - Destaca visualmente (borda pulsante + seta animada + badge de tecla) o botão/ícone/alvo ativo.
## - Bloqueia avanço por clique simples em "Entendi" nas etapas práticas: só conclui ao detectar a ação real.

signal etapa_concluida(indice: int)
signal passo_pratico_concluido(passo_id: String)
signal tutorial_pulado

@onready var fundo_pausa: ColorRect = $FundoPausa
@onready var painel_dica: PanelContainer = $PainelDica
@onready var label_titulo: Label = $PainelDica/VBox/Cabecalho/Titulo
@onready var botao_pular: Button = $PainelDica/VBox/Cabecalho/BtnPular
@onready var label_texto: Label = $PainelDica/VBox/Texto
@onready var botao_entendi: Button = $PainelDica/VBox/BtnEntendi

@export var iniciar_automaticamente: bool = false

var tutorial_ativo: bool = true
var etapa_atual: int = -1
var _caverna_chave_atual: String = ""
var _pausou_jogo: bool = false

# Estado do passo prático obrigatório (estilo Undertale)
var passo_pratico_ativo: String = ""
var acao_esperada: String = ""
var exige_acao_pratica: bool = false
var _alvo_control: Control = null
var _tempo_anim: float = 0.0
var _tempo_conclusao: float = 0.0
var _suspenso: bool = false
var _no_topo_atual: bool = false
var _modo_posicao_atual: String = "rodape"

# Elementos visuais dinâmicos de destaque (não bloqueiam cliques no alvo!)
var _caixa_destaque: Panel = null
var _estilo_destaque: StyleBoxFlat = null
var _seta_destaque: Label = null
var _linha_acao: HBoxContainer = null
var _badge_tecla_panel: PanelContainer = null
var _badge_tecla_lbl: Label = null
var _lbl_status_acao: Label = null

const BALOES_CAVERNA := {
	"a": {
		"titulo": "Caverna (1/4) · Exploração, Tocha & Giz",
		"texto": "Mova-se com WASD e marque o chão com Giz [X] para não se perder nos túneis. Pressione [X] ou clique no botão destacado!",
		"tecla": "X",
		"acao": "caverna_giz",
		"status": "Use Giz [X] para marcar uma célula",
	},
	"b": {
		"titulo": "Caverna (2/4) · Menu Unificado com Abas",
		"texto": "Abra o Menu Unificado [I / TAB] para inspecionar Mochila, Essências, Anatomia e os marcadores dos seus Boatos no Mapa!",
		"tecla": "I",
		"acao": "caverna_menu",
		"status": "Abra o Menu Unificado [I / TAB]",
	},
	"c": {
		"titulo": "Caverna (3/4) · Relógio de 7 Dias & Turno",
		"texto": "Cada turno avança 30 min no ciclo de 7 dias e consome Tocha e Fome. Encerre seu turno agora usando [Espaço]!",
		"tecla": "Espaço",
		"acao": "caverna_turno",
		"status": "Encerre o turno pressionando [Espaço]",
	},
	"d": {
		"titulo": "Caverna (4/4) · Acampar & Descanso Coletivo",
		"texto": "Use Acampar / Descansar [F] para acender fogueira (assar carne sem perder Sanidade) ou descansar TODA a party junta!",
		"tecla": "F",
		"acao": "caverna_acampar",
		"status": "Acione Acampar / Descansar [F]",
	},
}

var etapas := [
	{
		"titulo": "1. O Santuário",
		"texto": "Mova-se até o Ancião e pressione [E] para iniciar sua preparação.",
		"pausar_jogo": false
	},
	{
		"titulo": "2. Contratos e Poder Total",
		"texto": "Contrate aliados na Taverna. A divisão do saque ao fim da expedição é proporcional ao Poder Total de cada membro.",
		"pausar_jogo": false
	},
	{
		"titulo": "3. Dano Anatômico",
		"texto": "Fique atento ao HUD anatômico: ferimentos nos braços reduzem seu dano e nas pernas diminuem seu alcance na grade.",
		"pausar_jogo": false
	},
	{
		"titulo": "4. Essências de Monstros",
		"texto": "Colete a Essência deixada pelo inimigo [E] e equipe-a para absorver seus atributos.",
		"pausar_jogo": false
	}
]


func _run_state() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/RunState")


func _ready() -> void:
	layer = 14
	process_mode = Node.PROCESS_MODE_ALWAYS
	_aplicar_estilo_dark_fantasy()
	_criar_elementos_spotlight()
	botao_entendi.pressed.connect(_ao_clicar_entendi)
	botao_pular.pressed.connect(_ao_clicar_pular)
	painel_dica.visible = false
	fundo_pausa.visible = false
	var rs := _run_state()
	if rs != null:
		tutorial_ativo = bool(rs.tutorial_ativo)
	if iniciar_automaticamente and tutorial_ativo:
		mostrar_etapa(0)


func _exit_tree() -> void:
	if _pausou_jogo:
		_pausou_jogo = false
		var arvore := get_tree()
		if arvore != null:
			arvore.paused = false


func _aplicar_estilo_dark_fantasy() -> void:
	var tema := ThemeFactory.criar_tema()
	painel_dica.theme = tema
	var est := ThemeFactory.estilo_painel_metalico(0.97)
	est.content_margin_left = 14
	est.content_margin_right = 14
	est.content_margin_top = 8
	est.content_margin_bottom = 8
	painel_dica.add_theme_stylebox_override("panel", est)
	var vb := painel_dica.get_node_or_null("VBox") as VBoxContainer
	if vb != null:
		vb.add_theme_constant_override("separation", 5)
	label_titulo.add_theme_font_size_override("font_size", 12)
	label_titulo.add_theme_color_override("font_color", ThemeFactory.COR_DESTAQUE)
	label_texto.add_theme_font_size_override("font_size", 11)
	label_texto.add_theme_color_override("font_color", ThemeFactory.COR_TEXTO)
	label_texto.custom_minimum_size = Vector2(600.0, 0.0)
	botao_entendi.add_theme_font_size_override("font_size", 11)
	botao_entendi.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.16, 0.12, 0.06, 0.96), ThemeFactory.COR_DESTAQUE))
	botao_entendi.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.24, 0.18, 0.08, 0.98), Color(1.0, 0.90, 0.56)))
	botao_pular.add_theme_font_size_override("font_size", 9)
	botao_pular.add_theme_color_override("font_color", ThemeFactory.COR_TEXTO_FRACO)
	# Largura fixa de 640px (evita que reset_size colapse largura e estique altura com autowrap!)
	painel_dica.custom_minimum_size = Vector2(640.0, 0.0)
	_posicionar_painel(false)


func _posicionar_painel(no_topo: bool, modo_custom: String = "") -> void:
	_no_topo_atual = no_topo
	_modo_posicao_atual = modo_custom if modo_custom != "" else ("topo" if no_topo else "rodape")
	if painel_dica == null:
		return
	if _modo_posicao_atual == "combate":
		# Posiciona sobre a área livre acima do card do inimigo (sem cobrir header, silhueta esquerda, card ou barra de ações)
		painel_dica.custom_minimum_size = Vector2(680.0, 0.0)
		label_texto.custom_minimum_size = Vector2(640.0, 0.0)
		painel_dica.anchor_left = 0.5
		painel_dica.anchor_right = 0.5
		painel_dica.offset_left = -210.0
		painel_dica.offset_right = 470.0
		painel_dica.anchor_top = 0.0
		painel_dica.anchor_bottom = 0.0
		painel_dica.grow_vertical = Control.GROW_DIRECTION_END
		painel_dica.offset_top = 66.0
		painel_dica.offset_bottom = 152.0
		painel_dica.size = Vector2(680.0, 86.0)
		return
	painel_dica.custom_minimum_size = Vector2(640.0, 0.0)
	label_texto.custom_minimum_size = Vector2(600.0, 0.0)
	painel_dica.anchor_left = 0.5
	painel_dica.anchor_right = 0.5
	painel_dica.offset_left = -320.0
	painel_dica.offset_right = 320.0
	if no_topo:
		painel_dica.anchor_top = 0.0
		painel_dica.anchor_bottom = 0.0
		painel_dica.grow_vertical = Control.GROW_DIRECTION_END
		painel_dica.offset_top = 8.0
		painel_dica.offset_bottom = 96.0
	else:
		painel_dica.anchor_top = 1.0
		painel_dica.anchor_bottom = 1.0
		painel_dica.grow_vertical = Control.GROW_DIRECTION_BEGIN
		painel_dica.offset_top = -200.0
		painel_dica.offset_bottom = -112.0
	painel_dica.size = Vector2(640.0, 88.0)


func definir_visibilidade_suspensa(suspender: bool) -> void:
	_suspenso = suspender
	if suspender:
		painel_dica.visible = false
		_ocultar_destaque()
	elif exige_acao_pratica or etapa_atual >= 0:
		painel_dica.visible = true
		_posicionar_painel(_no_topo_atual, _modo_posicao_atual)


func _criar_elementos_spotlight() -> void:
	# Linha de badge de tecla + status da ação obrigatória dentro do PainelDica
	var vbox := painel_dica.get_node("VBox") as VBoxContainer
	_linha_acao = HBoxContainer.new()
	_linha_acao.name = "LinhaAcaoObrigatoria"
	_linha_acao.add_theme_constant_override("separation", 10)
	_linha_acao.visible = false
	vbox.add_child(_linha_acao)

	_badge_tecla_panel = PanelContainer.new()
	_badge_tecla_panel.name = "BadgeTecla"
	_badge_tecla_panel.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.22, 0.16, 0.04, 0.98), Color(1.0, 0.88, 0.36)))
	_linha_acao.add_child(_badge_tecla_panel)

	_badge_tecla_lbl = Label.new()
	_badge_tecla_lbl.name = "LblBadgeTecla"
	_badge_tecla_lbl.text = "[E]"
	_badge_tecla_lbl.add_theme_font_size_override("font_size", 12)
	_badge_tecla_lbl.add_theme_color_override("font_color", Color(1.0, 0.92, 0.44))
	_badge_tecla_panel.add_child(_badge_tecla_lbl)

	_lbl_status_acao = Label.new()
	_lbl_status_acao.name = "LblStatusAcao"
	_lbl_status_acao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lbl_status_acao.custom_minimum_size = Vector2(460.0, 0.0)
	_lbl_status_acao.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lbl_status_acao.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_lbl_status_acao.add_theme_font_size_override("font_size", 11)
	_lbl_status_acao.add_theme_color_override("font_color", Color(1.0, 0.86, 0.40))
	_linha_acao.add_child(_lbl_status_acao)

	# Moldura pulsante ao redor do botão/slot alvo (sempre MOUSE_FILTER_IGNORE)
	_caixa_destaque = Panel.new()
	_caixa_destaque.name = "CaixaDestaqueTutorial"
	_caixa_destaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_caixa_destaque.visible = false
	_estilo_destaque = StyleBoxFlat.new()
	_estilo_destaque.draw_center = false
	_estilo_destaque.border_color = Color(1.0, 0.86, 0.28, 1.0)
	_estilo_destaque.set_border_width_all(3)
	_estilo_destaque.set_corner_radius_all(6)
	_estilo_destaque.shadow_color = Color(1.0, 0.78, 0.18, 0.55)
	_estilo_destaque.shadow_size = 8
	_caixa_destaque.add_theme_stylebox_override("panel", _estilo_destaque)
	add_child(_caixa_destaque)

	# Seta animada apontando para o alvo
	_seta_destaque = Label.new()
	_seta_destaque.name = "SetaDestaqueTutorial"
	_seta_destaque.text = "▼"
	_seta_destaque.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_seta_destaque.custom_minimum_size = Vector2(36, 24)
	_seta_destaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seta_destaque.visible = false
	_seta_destaque.add_theme_font_size_override("font_size", 18)
	_seta_destaque.add_theme_color_override("font_color", Color(1.0, 0.90, 0.34))
	_seta_destaque.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.01, 0.98))
	_seta_destaque.add_theme_constant_override("outline_size", 5)
	add_child(_seta_destaque)


func _process(delta: float) -> void:
	_tempo_anim += delta
	if _suspenso:
		painel_dica.visible = false
		_ocultar_destaque()
		return
	if _tempo_conclusao > 0.0:
		_tempo_conclusao -= delta
		if _tempo_conclusao <= 0.0 and not exige_acao_pratica:
			_ocultar_painel()
		return

	if not painel_dica.visible:
		_ocultar_destaque()
		return

	# Pulso no badge de tecla
	if _badge_tecla_panel != null and _badge_tecla_panel.visible:
		var pulso_b := 0.78 + 0.22 * sin(_tempo_anim * 6.0)
		_badge_tecla_panel.modulate = Color(1.0, 0.94 + 0.06 * pulso_b, 0.75 + 0.25 * pulso_b, 1.0)

	# Atualiza posição do spotlight pulsante sobre o Control alvo
	if _alvo_control != null and is_instance_valid(_alvo_control) and _alvo_control.is_visible_in_tree():
		var r := _alvo_control.get_global_rect()
		# Garante que o alvo não esteja recortado fora de um ScrollContainer ancestral
		var anc: Node = _alvo_control.get_parent()
		while anc != null:
			if anc is ScrollContainer:
				var sr := (anc as ScrollContainer).get_global_rect()
				if not sr.intersects(r) or r.position.y < sr.position.y - 4.0 or r.end.y > sr.end.y + 4.0:
					_ocultar_destaque()
					return
				break
			anc = anc.get_parent()
		if r.size.x > 2.0 and r.size.y > 2.0:
			var pad := 4.0 + sin(_tempo_anim * 6.5) * 2.0
			_caixa_destaque.visible = true
			_caixa_destaque.position = r.position - Vector2(pad, pad)
			_caixa_destaque.size = r.size + Vector2(pad * 2.0, pad * 2.0)
			if _estilo_destaque != null:
				var alfa := 0.75 + 0.25 * sin(_tempo_anim * 7.0)
				_estilo_destaque.border_color = Color(1.0, 0.88, 0.28, alfa)
			_seta_destaque.visible = true
			var bob := sin(_tempo_anim * 7.0) * 4.0
			var pr := painel_dica.get_global_rect()
			var seta_pos_acima := Vector2(r.position.x + r.size.x * 0.5 - 18.0, r.position.y - 26.0 + bob)
			var rect_acima := Rect2(seta_pos_acima, Vector2(36.0, 22.0))
			if r.position.y > 46.0 and not pr.intersects(rect_acima):
				_seta_destaque.text = "▼"
				_seta_destaque.position = seta_pos_acima
			elif r.position.x > 46.0:
				_seta_destaque.text = "►"
				_seta_destaque.position = Vector2(r.position.x - 32.0 + bob, r.position.y + r.size.y * 0.5 - 12.0)
			else:
				_seta_destaque.text = "▲"
				_seta_destaque.position = Vector2(r.position.x + r.size.x * 0.5 - 18.0, r.position.y + r.size.y + 6.0 - bob)
			return
	_ocultar_destaque()


func _ocultar_destaque() -> void:
	if _caixa_destaque != null:
		_caixa_destaque.visible = false
	if _seta_destaque != null:
		_seta_destaque.visible = false


# ---------------------------------------------------------------- API Undertale-style (passo prático obrigatório)

func mostrar_passo_pratico(passo_id: String, titulo: String, texto: String, tecla_badge: String, acao_req: String, alvo: Control = null, texto_status: String = "", no_topo: bool = false, modo_posicao: String = "") -> void:
	var rs := _run_state()
	if rs != null:
		tutorial_ativo = bool(rs.tutorial_ativo)
	if not tutorial_ativo:
		return
	passo_pratico_ativo = passo_id
	acao_esperada = acao_req
	exige_acao_pratica = true
	_tempo_conclusao = 0.0
	_alvo_control = alvo
	etapa_atual = -1

	label_titulo.text = titulo
	label_texto.text = texto
	# Sem botão "Entendi" nas etapas práticas — só avança executando a ação real!
	botao_entendi.visible = false
	fundo_pausa.visible = false
	if _pausou_jogo:
		_pausou_jogo = false
		var arvore := get_tree()
		if arvore != null:
			arvore.paused = false

	_linha_acao.visible = true
	_badge_tecla_lbl.text = "[%s]" % tecla_badge if tecla_badge != "" else "AÇÃO"
	_lbl_status_acao.text = "AGUARDANDO AÇÃO: %s" % (texto_status if texto_status != "" else "Execute a ação destacada")
	_lbl_status_acao.add_theme_color_override("font_color", Color(1.0, 0.86, 0.40))

	# Posicionamento inteligente: no topo quando há modal central aberto, modo combate, ou acima da hotbar no jogo
	_posicionar_painel(no_topo, modo_posicao)
	painel_dica.visible = not _suspenso


func atualizar_alvo_destaque(alvo: Control, no_topo: bool = false) -> void:
	_alvo_control = alvo
	if painel_dica == null or not painel_dica.visible:
		return
	_posicionar_painel(no_topo)


func notificar_acao(acao_executada: String) -> bool:
	## Chamado pelo jogo quando o jogador executa uma ação real.
	## Retorna true se concluiu o passo prático ativo.
	if not exige_acao_pratica or acao_esperada == "":
		return false
	if acao_executada != acao_esperada:
		return false

	var concluido_id := passo_pratico_ativo
	var chave_cav := _caverna_chave_atual
	exige_acao_pratica = false
	acao_esperada = ""
	passo_pratico_ativo = ""
	_caverna_chave_atual = ""
	_alvo_control = null
	_ocultar_destaque()

	var rs := _run_state()
	if rs != null and chave_cav != "":
		rs.marcar_tutorial_caverna(chave_cav)

	if _lbl_status_acao != null:
		_lbl_status_acao.text = "✓ AÇÃO CONCLUÍDA!"
		_lbl_status_acao.add_theme_color_override("font_color", Color(0.52, 0.96, 0.56))
	var am_tut := get_node_or_null("/root/AudioManager")
	if am_tut != null:
		am_tut.tocar_ui("tutorial_ok")
	_tempo_conclusao = 0.75
	passo_pratico_concluido.emit(concluido_id)
	return true


func limpar_passo_pratico() -> void:
	exige_acao_pratica = false
	acao_esperada = ""
	passo_pratico_ativo = ""
	_caverna_chave_atual = ""
	_alvo_control = null
	_ocultar_destaque()
	_ocultar_painel()


# ---------------------------------------------------------------- Compatibilidade com balões da Caverna (agora práticos!)

func mostrar_balao_caverna(chave: String, alvo: Control = null) -> bool:
	var rs := _run_state()
	if rs == null or not rs.tutorial_caverna_pendente(chave):
		return false
	if not BALOES_CAVERNA.has(chave):
		return false
	var dados: Dictionary = BALOES_CAVERNA[chave]
	_caverna_chave_atual = chave
	mostrar_passo_pratico(
		"caverna_" + chave,
		String(dados.get("titulo", "")),
		String(dados.get("texto", "")),
		String(dados.get("tecla", "")),
		String(dados.get("acao", "")),
		alvo,
		String(dados.get("status", "")),
		false
	)
	return true


func mostrar_etapa(indice: int) -> void:
	var rs := _run_state()
	if rs != null:
		tutorial_ativo = bool(rs.tutorial_ativo)
	if not tutorial_ativo or indice < 0 or indice >= etapas.size():
		_ocultar_painel()
		return
	if exige_acao_pratica:
		return

	etapa_atual = indice
	var dados: Dictionary = etapas[indice]
	label_titulo.text = String(dados.get("titulo", ""))
	label_texto.text = String(dados.get("texto", ""))
	_linha_acao.visible = false
	botao_entendi.visible = false
	fundo_pausa.visible = false
	painel_dica.visible = true


func mostrar_etapa_se_pendente(indice: int) -> bool:
	var rs := _run_state()
	if rs == null:
		mostrar_etapa(indice)
		return true
	if not rs.tutorial_etapa_pendente(indice):
		return false
	mostrar_etapa(indice)
	return true


func concluir_etapa(indice: int) -> void:
	var rs := _run_state()
	if rs != null:
		rs.marcar_tutorial_etapa(indice)
	if etapa_atual == indice:
		_ocultar_painel()
	etapa_concluida.emit(indice)


func avancar_etapa() -> void:
	if tutorial_ativo:
		var rs := _run_state()
		if rs != null and etapa_atual >= 0:
			rs.marcar_tutorial_etapa(etapa_atual)
		mostrar_etapa(etapa_atual + 1)


func _ocultar_painel() -> void:
	if _pausou_jogo:
		_pausou_jogo = false
		var arvore := get_tree()
		if arvore != null:
			arvore.paused = false
	painel_dica.visible = false
	fundo_pausa.visible = false
	_ocultar_destaque()


func _ao_clicar_entendi() -> void:
	# Etapas práticas nunca avançam pelo botão "Entendi"
	if exige_acao_pratica:
		return
	var idx := etapa_atual
	var rs := _run_state()
	if rs != null and idx >= 0:
		rs.marcar_tutorial_etapa(idx)
	_ocultar_painel()
	if idx >= 0:
		etapa_concluida.emit(idx)


func _ao_clicar_pular() -> void:
	tutorial_ativo = false
	limpar_passo_pratico()
	var rs := _run_state()
	if rs != null:
		rs.desativar_tutorial()
	tutorial_pulado.emit()


func _unhandled_input(evento: InputEvent) -> void:
	if not painel_dica.visible or not _pausou_jogo or exige_acao_pratica:
		return
	if evento.is_action_pressed("ui_accept") or evento.is_action_pressed("ui_cancel"):
		_ao_clicar_entendi()
		get_viewport().set_input_as_handled()

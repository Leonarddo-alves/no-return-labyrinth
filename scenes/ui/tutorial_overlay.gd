class_name TutorialOverlay
extends CanvasLayer
## Overlay de Tutorial com modo Bloqueador de Spotlight (CanvasLayer acima do HUD):
## - Bloqueia cliques e entradas fora da área (`get_global_rect()`) do alvo atual.
## - Exibe popup posicionado próximo ao alvo (sem cobri-lo e sem sair da viewport).
## - Anima uma seta apontando diretamente para o alvo com `Tween`, acompanhando mudanças de posição.
## - Inclui proteção anti-softlock caso o nó alvo ainda não esteja visível ou habilitado.
## - Mantém compatibilidade integral com os fluxos contextuais legados de Cidade/Caverna.

signal etapa_concluida(indice: int)
signal passo_pratico_concluido(passo_id: String)
signal tutorial_pulado

@onready var fundo_pausa: ColorRect = $FundoPausa
@onready var painel_dica: PanelContainer = $PainelDica
@onready var label_titulo: Label = $PainelDica/VBox/Cabecalho/Titulo
@onready var botao_pular: Button = $PainelDica/VBox/Cabecalho/BtnPular
@onready var label_texto: Label = $PainelDica/VBox/Texto
@onready var botao_entendi: Button = $PainelDica/VBox/BtnEntendi

# Nós do modo bloqueador com recorte (spotlight)
@onready var camada_bloqueio: Control = $CamadaBloqueio
@onready var mask_top: ColorRect = $CamadaBloqueio/MaskTop
@onready var mask_bottom: ColorRect = $CamadaBloqueio/MaskBottom
@onready var mask_left: ColorRect = $CamadaBloqueio/MaskLeft
@onready var mask_right: ColorRect = $CamadaBloqueio/MaskRight
@onready var borda_alvo: Panel = $CamadaBloqueio/BordaAlvo
@onready var pivo_seta: Control = $CamadaBloqueio/PivoSeta
@onready var seta_visual: Label = $CamadaBloqueio/PivoSeta/SetaVisual
@onready var popup_instrucao: PanelContainer = $CamadaBloqueio/PopupInstrucao
@onready var lbl_progresso: Label = $CamadaBloqueio/PopupInstrucao/VBox/Cabecalho/LblProgresso
@onready var lbl_titulo_popup: Label = $CamadaBloqueio/PopupInstrucao/VBox/Cabecalho/LblTitulo
@onready var btn_sair_replay: Button = $CamadaBloqueio/PopupInstrucao/VBox/Cabecalho/BtnSairReplay
@onready var lbl_instrucao: Label = $CamadaBloqueio/PopupInstrucao/VBox/LblInstrucao
@onready var lbl_status_espera: Label = $CamadaBloqueio/PopupInstrucao/VBox/LblStatusEspera
@onready var btn_recuperar: Button = $CamadaBloqueio/PopupInstrucao/VBox/BtnRecuperar

@export var iniciar_automaticamente: bool = false

const ANTI_SOFTLOCK_SEGUNDOS := 3.0
const MARGEM_VIEWPORT := 14.0
const ESPACO_POPUP := 18.0
const ESPACO_SETA := 24.0

var tutorial_ativo: bool = true
var etapa_atual: int = -1
var _caverna_chave_atual: String = ""
var _pausou_jogo: bool = false

# Estado do novo modo bloqueador (TutorialManager)
var modo_bloqueador_ativo: bool = false
var _gerenciador: Node = null
var _passo_atual: Dictionary = {}
var _passo_idx: int = 0
var _passo_total: int = 0
var _eh_replay: bool = false
var _spotlight_rect: Rect2 = Rect2()
var _alvo_disponivel: bool = false
var _tempo_alvo_indisponivel: float = 0.0
var _direcao_seta_atual: String = ""
var _tween_seta: Tween = null
var _estilo_borda_alvo: StyleBoxFlat = null
var _pulso_erro: float = 0.0

# Estado legado do passo prático contextual
var passo_pratico_ativo: String = ""
var acao_esperada: String = ""
var exige_acao_pratica: bool = false
var _alvo_control: Control = null
var _tempo_anim: float = 0.0
var _tempo_conclusao: float = 0.0
var _suspenso: bool = false
var _no_topo_atual: bool = false
var _modo_posicao_atual: String = "rodape"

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
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_aplicar_estilo_dark_fantasy()
	_aplicar_estilo_bloqueador()
	_criar_elementos_spotlight()
	botao_entendi.pressed.connect(_ao_clicar_entendi)
	botao_pular.pressed.connect(_ao_clicar_pular)
	btn_recuperar.pressed.connect(_ao_clicar_recuperar)
	btn_sair_replay.pressed.connect(_ao_clicar_sair_replay)
	for mask_r in [mask_top, mask_bottom, mask_left, mask_right]:
		mask_r.gui_input.connect(_ao_clicar_fora_mascara)
	painel_dica.visible = false
	fundo_pausa.visible = false
	camada_bloqueio.visible = false
	var rs := _run_state()
	if rs != null:
		tutorial_ativo = bool(rs.tutorial_ativo)
	if iniciar_automaticamente and tutorial_ativo:
		mostrar_etapa(0)


func _exit_tree() -> void:
	if _tween_seta != null and _tween_seta.is_valid():
		_tween_seta.kill()
	if _pausou_jogo:
		_pausou_jogo = false
		var arvore := get_tree()
		if arvore != null:
			arvore.paused = false


# ---------------------------------------------------------------- MODO BLOQUEADOR (TutorialManager)

func vincular_gerenciador(gerenciador: Node) -> void:
	_gerenciador = gerenciador


func mostrar_passo_bloqueador(step: Dictionary, idx: int, total: int, eh_replay: bool = false) -> void:
	_passo_atual = step
	_passo_idx = idx
	_passo_total = total
	_eh_replay = eh_replay
	modo_bloqueador_ativo = true
	_tempo_alvo_indisponivel = 0.0
	_alvo_disponivel = false
	_pulso_erro = 0.0

	# Oculta o painel legado enquanto o modo bloqueador estiver ativo
	painel_dica.visible = false
	fundo_pausa.visible = false
	_ocultar_destaque()

	camada_bloqueio.visible = true
	popup_instrucao.visible = true
	lbl_progresso.text = "[%d/%d]" % [idx + 1, maxi(1, total)]
	lbl_titulo_popup.text = String(step.get("title", "Tutorial"))
	lbl_instrucao.text = String(step.get("instruction", ""))
	var dica_tecla := String(step.get("hint", ""))
	lbl_status_espera.text = dica_tecla
	lbl_status_espera.visible = dica_tecla != ""
	lbl_status_espera.add_theme_color_override("font_color", Color(0.95, 0.84, 0.44))
	btn_recuperar.visible = false
	btn_sair_replay.visible = eh_replay

	popup_instrucao.reset_size()
	_atualizar_bloqueador_frame(0.0)


func atualizar_passo_bloqueador(step: Dictionary, idx: int, total: int, eh_replay: bool = false) -> void:
	mostrar_passo_bloqueador(step, idx, total, eh_replay)


func encerrar_modo_bloqueador() -> void:
	modo_bloqueador_ativo = false
	_passo_atual.clear()
	_alvo_disponivel = false
	_tempo_alvo_indisponivel = 0.0
	_direcao_seta_atual = ""
	if _tween_seta != null and _tween_seta.is_valid():
		_tween_seta.kill()
		_tween_seta = null
	if camada_bloqueio != null:
		camada_bloqueio.visible = false
	if popup_instrucao != null:
		popup_instrucao.visible = false
	_ocultar_mascaras_bloqueio()


func get_spotlight_rect() -> Rect2:
	return _spotlight_rect


func is_target_available() -> bool:
	return _alvo_disponivel


func _aplicar_estilo_bloqueador() -> void:
	var tema := ThemeFactory.criar_tema()
	popup_instrucao.theme = tema
	var est_pop := ThemeFactory.estilo_painel_metalico(0.98)
	est_pop.border_color = Color(0.96, 0.80, 0.34, 1.0)
	est_pop.set_border_width_all(2)
	est_pop.content_margin_left = 14
	est_pop.content_margin_right = 14
	est_pop.content_margin_top = 10
	est_pop.content_margin_bottom = 10
	popup_instrucao.add_theme_stylebox_override("panel", est_pop)

	lbl_progresso.add_theme_font_size_override("font_size", 11)
	lbl_progresso.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
	lbl_titulo_popup.add_theme_font_size_override("font_size", 13)
	lbl_titulo_popup.add_theme_color_override("font_color", ThemeFactory.COR_TEXTO)
	lbl_instrucao.add_theme_font_size_override("font_size", 12)
	lbl_instrucao.add_theme_color_override("font_color", Color(0.94, 0.91, 0.84))
	lbl_status_espera.add_theme_font_size_override("font_size", 10)
	lbl_status_espera.add_theme_color_override("font_color", Color(0.95, 0.84, 0.44))

	btn_sair_replay.add_theme_font_size_override("font_size", 10)
	btn_sair_replay.add_theme_color_override("font_color", Color(0.92, 0.56, 0.46))
	btn_recuperar.add_theme_font_size_override("font_size", 10)
	btn_recuperar.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.18, 0.12, 0.05, 0.96), Color(0.96, 0.78, 0.30)))
	btn_recuperar.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.26, 0.18, 0.07, 0.98), Color(1.0, 0.92, 0.54)))

	_estilo_borda_alvo = StyleBoxFlat.new()
	_estilo_borda_alvo.draw_center = false
	_estilo_borda_alvo.border_color = Color(1.0, 0.86, 0.28, 1.0)
	_estilo_borda_alvo.set_border_width_all(3)
	_estilo_borda_alvo.set_corner_radius_all(6)
	_estilo_borda_alvo.shadow_color = Color(1.0, 0.76, 0.16, 0.65)
	_estilo_borda_alvo.shadow_size = 10
	borda_alvo.add_theme_stylebox_override("panel", _estilo_borda_alvo)

	seta_visual.add_theme_font_size_override("font_size", 26)
	seta_visual.add_theme_color_override("font_color", Color(1.0, 0.90, 0.30))
	seta_visual.add_theme_color_override("font_outline_color", Color(0.03, 0.02, 0.01, 0.98))
	seta_visual.add_theme_constant_override("outline_size", 6)


func _atualizar_bloqueador_frame(delta: float) -> void:
	if not modo_bloqueador_ativo or _passo_atual.is_empty():
		return
	var vp_size := get_viewport().get_visible_rect().size
	if vp_size.x <= 1.0 or vp_size.y <= 1.0:
		vp_size = Vector2(1280.0, 720.0)

	if _pulso_erro > 0.0:
		_pulso_erro = maxf(0.0, _pulso_erro - delta * 3.5)

	var res := _resolver_retangulo_alvo()
	var valido := bool(res.get("ok", false))
	var eh_mundo := bool(res.get("world", false))

	if not valido:
		# Proteção anti-softlock: NUNCA trava a tela se o alvo ainda não está visível ou habilitado!
		_alvo_disponivel = false
		_spotlight_rect = Rect2()
		_ocultar_mascaras_bloqueio()
		borda_alvo.visible = false
		pivo_seta.visible = false
		_tempo_alvo_indisponivel += delta
		var motivo := String(res.get("reason", "Aguardando alvo ficar disponível..."))
		lbl_status_espera.visible = true
		var loc_m := get_node_or_null("/root/Loc")
		var motivo_tr: String = String(loc_m.call("t", motivo)) if loc_m != null else motivo
		if lbl_status_espera.text != motivo_tr:
			lbl_status_espera.text = motivo_tr
		lbl_status_espera.add_theme_color_override("font_color", Color(0.95, 0.64, 0.34))
		if _tempo_alvo_indisponivel >= ANTI_SOFTLOCK_SEGUNDOS:
			btn_recuperar.visible = true
		_posicionar_popup_seguro_topo(vp_size)
		return

	_alvo_disponivel = true
	_tempo_alvo_indisponivel = 0.0
	btn_recuperar.visible = false
	var dica_tecla := String(_passo_atual.get("hint", ""))
	var loc_d := get_node_or_null("/root/Loc")
	var dica_tr: String = String(loc_d.call("t", dica_tecla)) if loc_d != null else dica_tecla
	if lbl_status_espera.text != dica_tr:
		lbl_status_espera.text = dica_tr
	lbl_status_espera.visible = dica_tecla != ""
	lbl_status_espera.add_theme_color_override("font_color", Color(0.95, 0.84, 0.44))

	var alvo_rect: Rect2 = res.get("rect", Rect2())
	var pad := float(_passo_atual.get("spotlight_pad", 6.0))
	var sr := alvo_rect.grow(pad)
	# Garante limites dentro da viewport
	sr.position.x = clampf(sr.position.x, 0.0, vp_size.x)
	sr.position.y = clampf(sr.position.y, 0.0, vp_size.y)
	sr.end.x = clampf(sr.end.x, sr.position.x, vp_size.x)
	sr.end.y = clampf(sr.end.y, sr.position.y, vp_size.y)
	_spotlight_rect = sr

	# Atualiza os 4 painéis bloqueadores que deixam o recorte do alvo livre para clique
	var bloquear_fora := bool(_passo_atual.get("block_outside_clicks", true))
	var cor_dim := Color(0.008, 0.010, 0.016, 0.38 if eh_mundo else 0.72)
	_configurar_mascaras_bloqueio(sr, vp_size, bloquear_fora, cor_dim)

	# Moldura pulsante ao redor do alvo
	borda_alvo.visible = true
	borda_alvo.position = sr.position
	borda_alvo.size = sr.size
	if _estilo_borda_alvo != null:
		var pulso := 0.78 + 0.22 * sin(_tempo_anim * 6.5)
		if _pulso_erro > 0.0:
			_estilo_borda_alvo.border_color = Color(1.0, 0.96, 0.68, 1.0)
			_estilo_borda_alvo.set_border_width_all(4)
		else:
			_estilo_borda_alvo.border_color = Color(1.0, 0.86, 0.28, pulso)
			_estilo_borda_alvo.set_border_width_all(3)

	# Posiciona popup sem sobrepor o alvo e sem sair da viewport, e seta apontando ao alvo
	var dir_pref := String(_passo_atual.get("arrow_dir", "auto"))
	var dir_final := _escolher_direcao_seta(sr, vp_size, dir_pref)
	_posicionar_seta(sr, vp_size, dir_final)
	_posicionar_popup_proximo_alvo(sr, vp_size, dir_final)


func _resolver_retangulo_alvo() -> Dictionary:
	var resolver = _passo_atual.get("target_resolver", Callable())
	var alvo: Variant = null
	if resolver is Callable and (resolver as Callable).is_valid():
		alvo = (resolver as Callable).call()
	elif _passo_atual.has("target_node"):
		alvo = _passo_atual.get("target_node")

	if alvo == null:
		return {"ok": false, "reason": "Aguardando alvo ficar visível..."}

	if alvo is Rect2:
		var rr: Rect2 = alvo
		if rr.size.x > 2.0 and rr.size.y > 2.0:
			return {"ok": true, "rect": rr, "world": true}
		return {"ok": false, "reason": "Aguardando área do alvo..."}

	if alvo is Control:
		var ctrl := alvo as Control
		if not is_instance_valid(ctrl) or not ctrl.is_visible_in_tree():
			return {"ok": false, "reason": "Aguardando controle ficar visível..."}
		if ctrl is BaseButton and (ctrl as BaseButton).disabled:
			return {"ok": false, "reason": "Aguardando botão ficar habilitado..."}
		var r := ctrl.get_global_rect()
		if r.size.x <= 2.0 or r.size.y <= 2.0:
			return {"ok": false, "reason": "Ajustando layout do alvo..."}
		return {"ok": true, "rect": r, "world": false}

	if alvo is Node2D:
		var n2d := alvo as Node2D
		if not is_instance_valid(n2d) or not n2d.is_visible_in_tree():
			return {"ok": false, "reason": "Aguardando objeto no mapa..."}
		var screen_pos: Vector2 = n2d.get_global_transform_with_canvas().origin
		var box_size: Vector2 = _passo_atual.get("world_box", Vector2(72.0, 72.0))
		var r2 := Rect2(screen_pos - box_size * 0.5, box_size)
		return {"ok": true, "rect": r2, "world": true}

	return {"ok": false, "reason": "Alvo não encontrado."}


func _configurar_mascaras_bloqueio(sr: Rect2, vp: Vector2, bloquear: bool, cor: Color) -> void:
	for m in [mask_top, mask_bottom, mask_left, mask_right]:
		m.visible = bloquear
		m.color = cor
		m.mouse_filter = Control.MOUSE_FILTER_STOP if bloquear else Control.MOUSE_FILTER_IGNORE
	if not bloquear:
		return
	mask_top.position = Vector2(0.0, 0.0)
	mask_top.size = Vector2(vp.x, maxf(0.0, sr.position.y))

	mask_bottom.position = Vector2(0.0, sr.end.y)
	mask_bottom.size = Vector2(vp.x, maxf(0.0, vp.y - sr.end.y))

	mask_left.position = Vector2(0.0, sr.position.y)
	mask_left.size = Vector2(maxf(0.0, sr.position.x), maxf(0.0, sr.size.y))

	mask_right.position = Vector2(sr.end.x, sr.position.y)
	mask_right.size = Vector2(maxf(0.0, vp.x - sr.end.x), maxf(0.0, sr.size.y))


func _ocultar_mascaras_bloqueio() -> void:
	for m in [mask_top, mask_bottom, mask_left, mask_right]:
		if m != null:
			m.visible = false
			m.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _escolher_direcao_seta(sr: Rect2, vp: Vector2, dir_pref: String) -> String:
	# Direção em que a seta APONTA para o alvo:
	# "down" = seta acima do alvo apontando para baixo (▼)
	# "up"   = seta abaixo do alvo apontando para cima (▲)
	# "right"= seta à esquerda do alvo apontando para direita (►)
	# "left" = seta à direita do alvo apontando para esquerda (◄)
	if dir_pref in ["down", "up", "left", "right"]:
		if dir_pref == "down" and sr.position.y >= 44.0:
			return "down"
		if dir_pref == "up" and vp.y - sr.end.y >= 44.0:
			return "up"
		if dir_pref == "right" and sr.position.x >= 44.0:
			return "right"
		if dir_pref == "left" and vp.x - sr.end.x >= 44.0:
			return "left"
	if sr.position.y >= 150.0:
		return "down"
	if vp.y - sr.end.y >= 150.0:
		return "up"
	if sr.position.x >= 220.0:
		return "right"
	return "left"


func _posicionar_seta(sr: Rect2, vp: Vector2, dir: String) -> void:
	pivo_seta.visible = true
	var p := Vector2.ZERO
	match dir:
		"down":
			seta_visual.text = "▼"
			p = Vector2(sr.position.x + sr.size.x * 0.5, sr.position.y - ESPACO_SETA)
		"up":
			seta_visual.text = "▲"
			p = Vector2(sr.position.x + sr.size.x * 0.5, sr.end.y + ESPACO_SETA)
		"right":
			seta_visual.text = "►"
			p = Vector2(sr.position.x - ESPACO_SETA, sr.position.y + sr.size.y * 0.5)
		"left":
			seta_visual.text = "◄"
			p = Vector2(sr.end.x + ESPACO_SETA, sr.position.y + sr.size.y * 0.5)
	p.x = clampf(p.x, 22.0, vp.x - 22.0)
	p.y = clampf(p.y, 22.0, vp.y - 22.0)
	pivo_seta.position = p
	if dir != _direcao_seta_atual or _tween_seta == null or not _tween_seta.is_valid():
		_iniciar_tween_seta(dir)


func _iniciar_tween_seta(dir: String) -> void:
	_direcao_seta_atual = dir
	if _tween_seta != null and _tween_seta.is_valid():
		_tween_seta.kill()
	var base := Vector2(-20.0, -18.0)
	seta_visual.position = base
	var offset := Vector2.ZERO
	match dir:
		"down":
			offset = Vector2(0.0, -9.0)
		"up":
			offset = Vector2(0.0, 9.0)
		"right":
			offset = Vector2(-9.0, 0.0)
		"left":
			offset = Vector2(9.0, 0.0)
	_tween_seta = create_tween()
	_tween_seta.set_loops()
	_tween_seta.tween_property(seta_visual, "position", base + offset, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween_seta.tween_property(seta_visual, "position", base, 0.42).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _posicionar_popup_proximo_alvo(sr: Rect2, vp: Vector2, dir_seta: String) -> void:
	var psize := popup_instrucao.get_combined_minimum_size()
	psize.x = clampf(psize.x, 360.0, 440.0)
	psize.y = clampf(psize.y, 88.0, 180.0)
	popup_instrucao.size = psize

	var cx := sr.position.x + sr.size.x * 0.5
	var cy := sr.position.y + sr.size.y * 0.5
	var folga_seta := 46.0

	# Candidatos ordenados priorizando o lado da seta (sem cobrir alvo nem seta)
	var ordem := ["down", "up", "right", "left"]
	if dir_seta in ordem:
		ordem.erase(dir_seta)
		ordem.push_front(dir_seta)

	var melhor_pos := Vector2(MARGEM_VIEWPORT, MARGEM_VIEWPORT)
	var encontrou_limpo := false
	var area_segura := Rect2(MARGEM_VIEWPORT, MARGEM_VIEWPORT, vp.x - MARGEM_VIEWPORT * 2.0, vp.y - MARGEM_VIEWPORT * 2.0)

	for lado in ordem:
		var cand := Vector2.ZERO
		match lado:
			"down":
				cand = Vector2(cx - psize.x * 0.5, sr.position.y - folga_seta - psize.y)
			"up":
				cand = Vector2(cx - psize.x * 0.5, sr.end.y + folga_seta)
			"right":
				cand = Vector2(sr.position.x - folga_seta - psize.x, cy - psize.y * 0.5)
			"left":
				cand = Vector2(sr.end.x + folga_seta, cy - psize.y * 0.5)
		cand.x = clampf(cand.x, area_segura.position.x, maxf(area_segura.position.x, area_segura.end.x - psize.x))
		cand.y = clampf(cand.y, area_segura.position.y, maxf(area_segura.position.y, area_segura.end.y - psize.y))
		var cand_rect := Rect2(cand, psize)
		if not cand_rect.intersects(sr.grow(6.0)):
			melhor_pos = cand
			encontrou_limpo = true
			break

	if not encontrou_limpo:
		# Fallback nos cantos livres opostos ao alvo
		var cantos := [
			Vector2(MARGEM_VIEWPORT, MARGEM_VIEWPORT),
			Vector2(vp.x - psize.x - MARGEM_VIEWPORT, MARGEM_VIEWPORT),
			Vector2(MARGEM_VIEWPORT, vp.y - psize.y - MARGEM_VIEWPORT),
			Vector2(vp.x - psize.x - MARGEM_VIEWPORT, vp.y - psize.y - MARGEM_VIEWPORT),
		]
		var maior_dist := -1.0
		for cpos: Vector2 in cantos:
			var d: float = (cpos + psize * 0.5).distance_to(sr.get_center())
			if d > maior_dist:
				maior_dist = d
				melhor_pos = cpos

	popup_instrucao.position = melhor_pos


func _posicionar_popup_seguro_topo(vp: Vector2) -> void:
	var psize := popup_instrucao.get_combined_minimum_size()
	psize.x = maxf(psize.x, 360.0)
	psize.y = maxf(psize.y, 92.0)
	popup_instrucao.size = psize
	popup_instrucao.position = Vector2((vp.x - psize.x) * 0.5, 22.0)


func _ao_clicar_fora_mascara(event: InputEvent) -> void:
	if not modo_bloqueador_ativo:
		return
	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		_pulso_erro = 1.0
		var am := get_node_or_null("/root/AudioManager")
		if am != null and am.has_method("play_sfx"):
			am.play_sfx("ui_error", false, -8.0)


func _ao_clicar_recuperar() -> void:
	if _gerenciador != null and _gerenciador.has_method("force_advance_step"):
		_gerenciador.force_advance_step()


func _ao_clicar_sair_replay() -> void:
	if _gerenciador != null and _gerenciador.has_method("abort_replay"):
		_gerenciador.abort_replay()


func _input(event: InputEvent) -> void:
	if not modo_bloqueador_ativo or not _alvo_disponivel:
		return
	# Filtra teclas fora da lista `allow_keys` para impedir atalhos indevidos durante o passo
	if event is InputEventKey:
		var ev_k := event as InputEventKey
		if not ev_k.pressed:
			return
		var permitidas: Array = _passo_atual.get("allow_keys", [])
		for acao_v in permitidas:
			var acao := String(acao_v)
			if InputMap.has_action(acao) and event.is_action_pressed(acao):
				return
			# Suporte opcional a keycodes explícitos ("KEY_1", "KEY_SPACE", "KEY_ESCAPE")
			if acao == "KEY_1" and (ev_k.keycode == KEY_1 or ev_k.keycode == KEY_KP_1):
				return
			if acao == "KEY_SPACE" and ev_k.keycode == KEY_SPACE:
				return
			if acao == "KEY_ESCAPE" and ev_k.keycode == KEY_ESCAPE:
				return
		get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- MODO LEGADO (compatibilidade)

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
	painel_dica.custom_minimum_size = Vector2(640.0, 0.0)
	_posicionar_painel(false)


func _posicionar_painel(no_topo: bool, modo_custom: String = "") -> void:
	_no_topo_atual = no_topo
	_modo_posicao_atual = modo_custom if modo_custom != "" else ("topo" if no_topo else "rodape")
	if painel_dica == null:
		return
	if _modo_posicao_atual == "combate":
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
	if modo_bloqueador_ativo:
		return
	if suspender:
		painel_dica.visible = false
		_ocultar_destaque()
	elif exige_acao_pratica or etapa_atual >= 0:
		painel_dica.visible = true
		_posicionar_painel(_no_topo_atual, _modo_posicao_atual)


func _criar_elementos_spotlight() -> void:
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
	if modo_bloqueador_ativo:
		_atualizar_bloqueador_frame(delta)
		return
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

	if _badge_tecla_panel != null and _badge_tecla_panel.visible:
		var pulso_b := 0.78 + 0.22 * sin(_tempo_anim * 6.0)
		_badge_tecla_panel.modulate = Color(1.0, 0.94 + 0.06 * pulso_b, 0.75 + 0.25 * pulso_b, 1.0)

	if _alvo_control != null and is_instance_valid(_alvo_control) and _alvo_control.is_visible_in_tree():
		var r := _alvo_control.get_global_rect()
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

	_posicionar_painel(no_topo, modo_posicao)
	painel_dica.visible = not _suspenso


func atualizar_alvo_destaque(alvo: Control, no_topo: bool = false) -> void:
	_alvo_control = alvo
	if painel_dica == null or not painel_dica.visible:
		return
	_posicionar_painel(no_topo)


func notificar_acao(acao_executada: String) -> bool:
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
	if modo_bloqueador_ativo:
		return
	if not painel_dica.visible or not _pausou_jogo or exige_acao_pratica:
		return
	if evento.is_action_pressed("ui_accept") or evento.is_action_pressed("ui_cancel"):
		_ao_clicar_entendi()
		get_viewport().set_input_as_handled()

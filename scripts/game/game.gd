extends Node2D
## Controlador do Andar 1: caverna procedural, turnos, visão, giz, portais e sobrevivência.
## O mapa é gerado uma única vez por run e nunca é regenerado durante a semana.

const CENA_MENU := "res://main.tscn"
const CENA_CIDADE := "res://scenes/city/city_hub.tscn"
const CENA_ANDAR_1 := "res://game.tscn"
const CENA_ANDAR_2 := "res://andar_2_floresta.tscn"
const CENA_TUTORIAL := preload("res://scenes/ui/TutorialOverlay.tscn")
const ZOOM_CAMERA := 1.4
const REPETICAO_DELAY_INICIAL := 0.18
const REPETICAO_INTERVALO := 0.11

@export var andar_cena: int = 1

const SUSSURROS_PARANOIA := [
	"Você jura ter ouvido passos atrás de você...",
	"A chama da tocha parece recuar do escuro.",
	"Algo arranhou a rocha no túnel que você acabou de deixar.",
	"Sua própria respiração ecoa atrasada demais nas paredes.",
	"Por um instante, as sombras pareciam se inclinar em sua direção.",
]

@onready var cave_view: CaveView = $World/CaveView
@onready var party_field: PartyField = $World/PartyAliados
@onready var player_actor: PlayerActor = $World/Player
@onready var inimigos: EnemyField = $World/Inimigos
@onready var camera: Camera2D = $World/Camera2D
@onready var hud: GameHUD = $UILayer/HUD
@onready var ficha: CharacterSheet = $UILayer/Ficha
@onready var tela_fim: EndScreen = $UILayer/TelaFim
@onready var fade: ColorRect = $UILayer/Fade
@onready var overlay_descanso: Control = $UILayer/Descanso
@onready var dialogo: DialogModal = $UILayer/Dialogo
@onready var transicao: TransitionScreen = $UILayer/Transicao
@onready var batalha: BattleOverlay = $UILayer/Batalha
@onready var itens: ItensField = $World/Itens
@onready var inventario_tela: InventoryScreen = $UILayer/Inventario
@onready var essencia_painel: EssencePanel = $UILayer/Essencia

var mapa: Caverna
var _movendo := false
var _ocupado := false
var _fim := false
var _rng := RandomNumberGenerator.new()
var _buffer_direcao := Vector2i.ZERO
var _buffer_tempo := 0.0
var _portal_pendente := ""
var _recarga_sacerdote := 0
var _shake := 0.0
var _banner: PanelContainer
var _banner_titulo: Label
var _banner_sub: Label
var _banner_tween: Tween
var _prompt: Label
var _batalha_estado: BattleState
var _pausa: PauseMenu
var _saque_painel: LootPanel
var _poi_modal: PoiModal
var _fogueira_modal: CampfireModal
var _negociacao_modal: NpcTradeModal
var _saque_pendente_combate: Dictionary = {}
var _cadaver_aberto: Dictionary = {}
var _inimigos_na_luz_fogueira: Array[Inimigo] = []
var _dir_segurada := Vector2i.ZERO
var _tempo_segurada := 0.0
var _repetindo_movimento := false
var _freio_movimento := false
var _inimigo_visivel_antes := false
var _alerta_cansaco_dado := false
var _alerta_fome_dado := false
var _alerta_tocha_dado := false
var _tutorial: TutorialOverlay
var _canvas_modulate: CanvasModulate = null
var _neblina_rect: ColorRect = null
var _pedestal_modal: Control = null
var _portal_modal: Control = null
var _tema_ui: Theme = null
var _era_noite_floresta := false


func _ready() -> void:
	var tema := ThemeFactory.criar_tema()
	_tema_ui = tema
	_canvas_modulate = get_node_or_null("CanvasModulate") as CanvasModulate
	_neblina_rect = get_node_or_null("NeblinaLayer/NeblinaMatinal") as ColorRect
	hud.theme = tema
	ficha.theme = tema
	tela_fim.theme = tema
	dialogo.theme = tema
	transicao.theme = tema
	batalha.theme = tema
	inventario_tela.theme = tema
	essencia_painel.theme = tema
	_criar_banner(tema)
	_criar_descanso(tema)
	_criar_prompt(tema)
	_criar_pausa(tema)
	_criar_saque(tema)
	_criar_poi_modal(tema)
	_criar_fogueira_modal(tema)

	_rng.randomize()
	if RunState.party_pronta_da_cidade:
		RunState.iniciar_expedicao_da_cidade(andar_cena)
	else:
		RunState.iniciar_run()
		if andar_cena == 2:
			RunState.andar = 2
			RunState.local_nome = "Floresta Sombria"
			if RunState.clock != null:
				RunState.clock.turno = 12 # 06:00 — Neblina Matinal
	_iniciar_caverna()
	hud.configurar_minimapa(mapa, RunState)
	AudioManager.play_music("forest_ambience" if (mapa != null and mapa.bioma == "floresta") else "cave_ambience", -5.0)

	tela_fim.reiniciar.connect(_reiniciar)
	tela_fim.voltar_menu.connect(_voltar_menu)
	dialogo.confirmado.connect(_dialogo_confirmado)
	dialogo.cancelado.connect(_dialogo_cancelado)
	transicao.continuar.connect(_transicao_continuar)
	transicao.reiniciar.connect(_reiniciar)
	batalha.batalha_encerrada.connect(_batalha_encerrada)
	batalha.inimigo_morto.connect(_registrar_morte_batalha)
	batalha.estado_atualizado.connect(_sincronizar_party_mapa)
	inventario_tela.alterado.connect(_atualizar_tudo)
	inventario_tela.evento.connect(_registrar_evento_ui)
	inventario_tela.pedir_pocao.connect(_beber_pocao_pela_mochila)
	inventario_tela.pedir_largar_mochila.connect(_largar_mochila)
	inventario_tela.tratamento_anatomico.connect(_ao_tratar_anatomia_hud)
	inventario_tela.ruido_emitido.connect(_emitir_ruido_jogador)
	inventario_tela.equipar_mapa.connect(func(e: Dictionary): _equipar_mapa_cadaver(e, true))
	inventario_tela.descartar_mapa.connect(_descartar_mapa_cadaver)
	essencia_painel.absorver.connect(_absorver_essencia)
	essencia_painel.guardar.connect(_guardar_essencia)
	essencia_painel.fechado.connect(_essencia_fechada)
	ficha.atributo_alterado.connect(_atualizar_tudo)
	hud.integrante_selecionado.connect(_selecionar_integrante_party)
	hud.tratamento_anatomico.connect(_ao_tratar_anatomia_hud)
	hud.acao_hotbar.connect(_ao_acao_hotbar)
	fade.visible = false

	_atualizar_tudo()
	_tutorial = CENA_TUTORIAL.instantiate() as TutorialOverlay
	add_child(_tutorial)
	_tutorial.passo_pratico_concluido.connect(func(_pid: String) -> void:
		call_deferred("_avancar_tutorial_caverna")
	)
	inventario_tela.visibility_changed.connect(_atualizar_visibilidade_tutorial_caverna)
	ficha.visibility_changed.connect(_atualizar_visibilidade_tutorial_caverna)
	batalha.visibility_changed.connect(_atualizar_visibilidade_tutorial_caverna)
	essencia_painel.visibility_changed.connect(_atualizar_visibilidade_tutorial_caverna)
	if _pausa != null:
		_pausa.visibility_changed.connect(_atualizar_visibilidade_tutorial_caverna)
	if _saque_painel != null:
		_saque_painel.visibility_changed.connect(_atualizar_visibilidade_tutorial_caverna)
	if _poi_modal != null:
		_poi_modal.visibility_changed.connect(_atualizar_visibilidade_tutorial_caverna)
	if _fogueira_modal != null:
		_fogueira_modal.visibility_changed.connect(_atualizar_visibilidade_tutorial_caverna)
	if _negociacao_modal != null:
		_negociacao_modal.visibility_changed.connect(_atualizar_visibilidade_tutorial_caverna)
	# Tutorial obrigatório estilo Undertale na Caverna (apenas se o jogador fez o tutorial da superfície e está no Andar 1)
	if andar_cena == 1 and RunState.tutorial_superficie_realizado and RunState.tutorial_ativo:
		call_deferred("_avancar_tutorial_caverna")
	if andar_cena == 2:
		hud.registrar_evento("Você emerge sob a copa escura da Floresta Sombria. Trilhas convergem para o Pedestal Central.")
		hud.registrar_evento("Atenção ao relógio: Neblina (06:00–09:00), Dia Limpo (09:00–17:30), Crepúsculo (17:30–18:30) e Noite (18:30–05:30).")
		_mostrar_banner("ANDAR 2 — FLORESTA SOMBRIA", "Encontre o Pedestal Central, sobreviva ao ciclo de dia e noite e desperte o Wyvern.", 3.6)
	else:
		hud.registrar_evento("Você desperta sobre um portal apagado. A tocha é tudo que resta.")
		hud.registrar_evento("Túneis e salas se abrem na escuridão à sua volta.")
		_mostrar_banner("ANDAR 1 — CAVERNAS DOS GOBLINS", "Seu portal está apagado. A tocha é tudo que resta.", 3.4)


func _algum_overlay_caverna_aberto() -> bool:
	return (inventario_tela.visible or ficha.visible or batalha.visible or essencia_painel.visible
		or dialogo.visible or transicao.visible
		or (_pausa != null and _pausa.visible) or (_saque_painel != null and _saque_painel.visible)
		or (_poi_modal != null and _poi_modal.visible) or (_fogueira_modal != null and _fogueira_modal.visible)
		or (_negociacao_modal != null and _negociacao_modal.visible)
		or (_pedestal_modal != null and _pedestal_modal.visible) or (_portal_modal != null and _portal_modal.visible))


func _atualizar_visibilidade_tutorial_caverna() -> void:
	if _tutorial == null:
		return
	var susp := _algum_overlay_caverna_aberto()
	_tutorial.definir_visibilidade_suspensa(susp)
	if not susp and andar_cena == 1 and RunState.tutorial_superficie_realizado and RunState.tutorial_ativo and not _tutorial.exige_acao_pratica:
		call_deferred("_avancar_tutorial_caverna")


func _avancar_tutorial_caverna() -> void:
	if _tutorial == null or not RunState.tutorial_superficie_realizado or not RunState.tutorial_ativo:
		return
	if _algum_overlay_caverna_aberto():
		_tutorial.definir_visibilidade_suspensa(true)
		return
	_tutorial.definir_visibilidade_suspensa(false)
	if _tutorial.exige_acao_pratica:
		return
	var ordem := [
		["a", "giz"],
		["b", "menu"],
		["c", "encerrar_turno"],
		["d", "acampar"],
	]
	for par in ordem:
		var chave: String = String(par[0])
		var btn_id: String = String(par[1])
		if RunState.tutorial_caverna_pendente(chave):
			_tutorial.mostrar_balao_caverna(chave, hud.botao_hotbar(btn_id))
			return


func _ao_tratar_anatomia_hud(_parte_id: String, res: Dictionary) -> void:
	var texto := String(res.get("texto", ""))
	if texto != "":
		hud.registrar_evento(texto)
	if bool(res.get("ok", false)) and RunState.player != null and RunState.expedition != null:
		if not RunState.player.ferimentos.has("sangramento"):
			RunState.expedition.estancar_sangramento(RunState.player)
	_atualizar_tudo()


func _iniciar_caverna() -> void:
	var semente := int(_rng.randi())
	RunState.semente_caverna = semente
	var eh_floresta := andar_cena == 2 or RunState.andar == 2
	if eh_floresta:
		RunState.andar = 2
		RunState.local_nome = "Floresta Sombria"
		mapa = Caverna.criar_floresta(semente)
	else:
		RunState.andar = 1
		RunState.local_nome = "Cavernas dos Goblins"
		mapa = Caverna.criar(semente)
	RunState.caverna = mapa
	var nev := FogOfWar.new()
	nev.configurar(mapa)
	RunState.nevoa = nev

	RunState.posicao = mapa.spawn
	if RunState.expedition != null:
		RunState.expedition.seed_mapa = semente
		RunState.expedition.iniciar_formacao(mapa.spawn, mapa)
	RunState.metros_restantes = RunState.player.movimento_maximo_turno()
	RunState.combate = CombatState.new()
	if eh_floresta:
		_era_noite_floresta = RunState.eh_noite_floresta()
		var pov_f := FlorestaDB.povoar_floresta(mapa, _rng, RunState.dificuldade_id, _era_noite_floresta)
		var lista_f: Array[Inimigo] = pov_f.get("inimigos", [])
		var arms_f: Array[Armadilha] = pov_f.get("armadilhas", [])
		RunState.combate.inimigos = lista_f
		RunState.combate.armadilhas = arms_f
		RunState.pois = PoiDB.gerar_pois_floresta(mapa, _rng)
		RunState.fenda_ativa = false
		RunState.fenda_turno_agendado = -1
		RunState.fenda_turno_abertura = -1
	else:
		var povoamento := GoblinDB.povoar(mapa, _rng, RunState.dificuldade_id)
		var lista: Array[Inimigo] = povoamento.get("inimigos", [])
		var armadilhas: Array[Armadilha] = povoamento.get("armadilhas", [])
		RunState.combate.inimigos = lista
		RunState.combate.armadilhas = armadilhas
		RunState.pois = PoiDB.gerar_pois(mapa, _rng)
		RunState.fenda_ativa = false
		# Abre entre o início do Dia 2 e o fim do Dia 6 (duração de 6 horas = FENDA_DURACAO turnos).
		RunState.fenda_turno_agendado = _rng.randi_range(Consts.TURNOS_POR_DIA, Consts.TURNOS_POR_DIA * 6 - RunState.FENDA_DURACAO)
		RunState.fenda_turno_abertura = RunState.fenda_turno_agendado
	var logs_boatos := RumorDB.aplicar_boatos_na_caverna(RunState, mapa)
	for msg_b in logs_boatos:
		hud.registrar_evento(msg_b)

	cave_view.construir(mapa, nev)
	var prot: PlayerCharacter = RunState.protagonista()
	if prot != null:
		player_actor.definir_classe(prot.classe_id)
	elif RunState.player != null:
		player_actor.definir_classe(RunState.player.classe_id)
	player_actor.definir_morto(false)
	player_actor.configurar(mapa, mapa.spawn)
	if party_field != null:
		party_field.construir(mapa, RunState)
	inimigos.construir(mapa, RunState.combate)
	itens.configurar(mapa, RunState)

	var largura_mundo := float(mapa.largura) * Consts.TILE
	var altura_mundo := float(mapa.altura) * Consts.TILE
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = int(largura_mundo)
	camera.limit_bottom = int(altura_mundo)
	camera.zoom = Vector2(ZOOM_CAMERA, ZOOM_CAMERA)
	camera.global_position = player_actor.global_position
	camera.reset_smoothing()


func _process(delta: float) -> void:
	if player_actor != null:
		camera.global_position = player_actor.global_position
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta * 22.0)
		camera.offset = Vector2(_rng.randf_range(-_shake, _shake), _rng.randf_range(-_shake, _shake))
	elif camera.offset != Vector2.ZERO:
		camera.offset = Vector2.ZERO
	_buffer_tempo = maxf(0.0, _buffer_tempo - delta)
	_processar_movimento_continuo(delta)


func _direcao_tecla_atual() -> Vector2i:
	if Input.is_action_pressed("mover_cima"):
		return Vector2i.UP
	if Input.is_action_pressed("mover_baixo"):
		return Vector2i.DOWN
	if Input.is_action_pressed("mover_esquerda"):
		return Vector2i.LEFT
	if Input.is_action_pressed("mover_direita"):
		return Vector2i.RIGHT
	return Vector2i.ZERO


func _acionar_freio_movimento() -> void:
	_freio_movimento = true
	_repetindo_movimento = false
	_tempo_segurada = 0.0
	_buffer_direcao = Vector2i.ZERO
	_buffer_tempo = 0.0


func _processar_movimento_continuo(delta: float) -> void:
	var dir_atual := _direcao_tecla_atual()
	if dir_atual == Vector2i.ZERO:
		_dir_segurada = Vector2i.ZERO
		_tempo_segurada = 0.0
		_repetindo_movimento = false
		_freio_movimento = false
		return
	if _freio_movimento or _bloqueado() or _movendo:
		return
	if dir_atual != _dir_segurada:
		_dir_segurada = dir_atual
		_tempo_segurada = 0.0
		_repetindo_movimento = false
		return
	_tempo_segurada += delta
	var limite := REPETICAO_INTERVALO if _repetindo_movimento else REPETICAO_DELAY_INICIAL
	if _tempo_segurada >= limite:
		_tempo_segurada = 0.0
		_repetindo_movimento = true
		_passo(_dir_segurada, true)


func _unhandled_input(evento: InputEvent) -> void:
	if _fim:
		return
	# Tecla segurada não repete a ação: cada quadrado exige um toque novo.
	if evento is InputEventKey and evento.echo:
		return
	if essencia_painel.visible or inventario_tela.visible:
		return
	if _saque_painel != null and _saque_painel.visible:
		return
	if _poi_modal != null and _poi_modal.visible:
		return
	if _fogueira_modal != null and _fogueira_modal.visible:
		return
	if _negociacao_modal != null and _negociacao_modal.visible:
		return
	if _pausa != null and _pausa.visible:
		return
	if dialogo.visible:
		if evento.is_action_pressed("ui_cancel"):
			_dialogo_cancelado()
			get_viewport().set_input_as_handled()
		return
	if transicao.visible:
		return
	if batalha.visible:
		return
	if OS.is_debug_build() and evento is InputEventKey and (evento as InputEventKey).pressed and (evento as InputEventKey).keycode == KEY_F9:
		hud.registrar_evento("[F9] Teste de Chefe: Cérbero do Andar 1 invocado!")
		debug_batalha("cerbero")
		get_viewport().set_input_as_handled()
		return
	var eh_tab := evento is InputEventKey and (evento as InputEventKey).pressed and (evento as InputEventKey).keycode == KEY_TAB
	if evento.is_action_pressed("inventario") or eh_tab:
		if ficha.visible:
			ficha.fechar()
		inventario_tela.abrir(RunState, "equipamento")
		if _tutorial != null:
			_tutorial.notificar_acao("caverna_menu")
		_atualizar_prompt()
		get_viewport().set_input_as_handled()
		return
	if evento.is_action_pressed("ficha"):
		if ficha.visible:
			ficha.fechar()
		inventario_tela.abrir(RunState, "essencias")
		_atualizar_prompt()
		get_viewport().set_input_as_handled()
		return
	if evento.is_action_pressed("ui_cancel"):
		if ficha.visible:
			ficha.fechar()
		elif _pausa != null:
			_acionar_freio_movimento()
			_pausa.abrir(RunState)
		else:
			_voltar_menu()
		get_viewport().set_input_as_handled()
		return
	if _bloqueado():
		return
	var eh_giz_x := evento is InputEventKey and (evento as InputEventKey).pressed and (evento as InputEventKey).keycode == KEY_X
	if evento.is_action_pressed("interagir"):
		_interagir()
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed("giz") or eh_giz_x:
		_marcar_giz(evento is InputEventKey and evento.shift_pressed)
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed("minimapa"):
		_alternar_minimapa()
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed("pocao"):
		_beber_pocao()
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed("sacerdote"):
		_usar_apoio_sacerdote()
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed("largar_mochila"):
		_largar_mochila()
		get_viewport().set_input_as_handled()
	elif evento.is_action_pressed("fogueira"):
		_abrir_menu_acampar()
		get_viewport().set_input_as_handled()
	elif evento is InputEventKey and evento.pressed and not evento.echo and evento.keycode >= KEY_1 and evento.keycode <= KEY_4:
		var idx_p := int(evento.keycode - KEY_1)
		if idx_p < RunState.party().size():
			_selecionar_integrante_party(idx_p)
			get_viewport().set_input_as_handled()
	elif evento.is_action_pressed("encerrar_turno"):
		_encerrar_turno(true)
	elif evento.is_action_pressed("descansar"):
		_dormir()
	elif evento.is_action_pressed("mover_cima"):
		_iniciar_passo_manual(Vector2i.UP)
	elif evento.is_action_pressed("mover_baixo"):
		_iniciar_passo_manual(Vector2i.DOWN)
	elif evento.is_action_pressed("mover_esquerda"):
		_iniciar_passo_manual(Vector2i.LEFT)
	elif evento.is_action_pressed("mover_direita"):
		_iniciar_passo_manual(Vector2i.RIGHT)


func _iniciar_passo_manual(direcao: Vector2i) -> void:
	_freio_movimento = false
	_dir_segurada = direcao
	_tempo_segurada = 0.0
	_repetindo_movimento = false
	_passo(direcao, false)


func _bloqueado() -> bool:
	return (_fim or _ocupado or ficha.visible or dialogo.visible or transicao.visible
		or batalha.visible or inventario_tela.visible or essencia_painel.visible
		or (_pausa != null and _pausa.visible) or (_saque_painel != null and _saque_painel.visible)
		or (_poi_modal != null and _poi_modal.visible) or (_fogueira_modal != null and _fogueira_modal.visible)
		or (_negociacao_modal != null and _negociacao_modal.visible)
		or (_pedestal_modal != null and _pedestal_modal.visible) or (_portal_modal != null and _portal_modal.visible))


func _passo(direcao: Vector2i, continuo := false) -> void:
	if _bloqueado():
		return
	if _movendo:
		if not continuo:
			_buffer_direcao = direcao
			_buffer_tempo = 0.12
		return
	if RunState.metros_restantes <= 0:
		return
	if RunState.player.estamina_atual < Consts.ESTAMINA_POR_METRO:
		_acionar_freio_movimento()
		_flutuar("Sem fôlego", Color(0.90, 0.68, 0.45))
		return
	# Colapso (0% Sanidade): 20% de chance de passo em pânico para direção adjacente aleatória válida.
	if RunState.survival.faixa_sanidade() >= 3 and not RunState.player.imune_panico() and _rng.randf() < 0.20:
		var alt_dirs: Array[Vector2i] = []
		for d_cand in Caverna.DIRS:
			var c_cand: Vector2i = RunState.posicao + d_cand
			if mapa.eh_andavel(c_cand) and RunState.combate.inimigo_em(c_cand) == null:
				alt_dirs.append(d_cand)
		if not alt_dirs.is_empty():
			var sorteada: Vector2i = alt_dirs[_rng.randi_range(0, alt_dirs.size() - 1)]
			if sorteada != direcao:
				direcao = sorteada
				_acionar_freio_movimento()
				_flutuar("Passo em pânico!", Color(0.95, 0.34, 0.30))
				hud.registrar_evento("Em colapso, seu corpo se desvia em pânico!")
	var destino: Vector2i = RunState.posicao + direcao
	if not mapa.eh_andavel(destino):
		_acionar_freio_movimento()
		if not continuo:
			player_actor.bater(direcao)
		return
	var inimigo := RunState.combate.inimigo_em(destino)
	if inimigo != null:
		_acionar_freio_movimento()
		_iniciar_batalha(inimigo, RunState.nevoa.visivel_em(destino))
		return

	RunState.posicao = destino
	RunState.metros_restantes -= 1
	RunState.passos_totais += 1
	if RunState.expedition != null:
		RunState.expedition.avancar_fila(destino)
		RunState.expedition.passos_totais = RunState.passos_totais
	RunState.player.estamina_atual = maxf(0.0, RunState.player.estamina_atual - Consts.ESTAMINA_POR_METRO)
	if RunState.survival.gastar_fome_passo(RunState.player):
		_acionar_freio_movimento()
		hud.registrar_evento("Fome crítica (<20%): recuperação de Estamina reduzida pela metade!")
	RunState.combate.emitir_ruido(destino, CombatState.RUIDO_PASSO)
	var encontro_armadilha := _verificar_armadilha(destino)
	if _verificar_fim():
		return
	if destino == mapa.spawn:
		_mostrar_banner("O PORTAL ESTÁ APAGADO", "Você ainda não pode voltar à superfície.", 2.0)
	elif destino == mapa.portal_azul:
		hud.registrar_evento("O Portal Azul pulsa sob seus pés. Pressione E.")
	elif destino == mapa.portal_vermelho:
		hud.registrar_evento("O Portal Vermelho crepita. Pressione E — se tiver coragem.")
	elif RunState.fenda_ativa and destino == mapa.celula_fenda:
		hud.registrar_evento("A Fenda Oculta vibra ao seu lado.")

	_atualizar_tudo()
	_verificar_freios_pos_passo()
	_movendo = true
	player_actor.mover_para(destino, direcao)
	await player_actor.movimento_concluido
	_movendo = false
	if encontro_armadilha != null and not _fim:
		_acionar_freio_movimento()
		_iniciar_batalha(encontro_armadilha, false)
		return
	if _buffer_tempo > 0.0 and not _bloqueado() and not _freio_movimento and RunState.metros_restantes > 0:
		var proxima := _buffer_direcao
		_buffer_direcao = Vector2i.ZERO
		_buffer_tempo = 0.0
		_passo(proxima, false)
		return
	if RunState.metros_restantes <= 0 and not _fim and not batalha.visible:
		_encerrar_turno(false)
	else:
		_verificar_comida_automatica()


func _tem_armadilha_revelada_adjacente() -> bool:
	if RunState.combate == null:
		return false
	for armadilha in RunState.combate.armadilhas:
		if not armadilha.ativa or not armadilha.revelada:
			continue
		var d := absi(armadilha.celula.x - RunState.posicao.x) + absi(armadilha.celula.y - RunState.posicao.y)
		if d <= 1:
			return true
	return false


func _verificar_freios_pos_passo() -> void:
	if _tem_armadilha_revelada_adjacente():
		_acionar_freio_movimento()
		return
	var alvo := _alvo_interacao()
	if alvo == "essencia" or alvo == "azul" or alvo == "vermelho" or alvo == "fenda" or alvo == "desarmar" or alvo == "poi" or alvo == "fogueira":
		_acionar_freio_movimento()
		return
	var tem_visivel := RunState.combate != null and RunState.combate.em_combate(RunState.nevoa)
	if tem_visivel:
		_acionar_freio_movimento()
		return
	_verificar_alertas_criticos()


func _verificar_alertas_criticos() -> void:
	if RunState.survival == null:
		return
	var s: SurvivalState = RunState.survival
	if s.cansaco >= SurvivalState.LIMIAR_EXAUSTAO:
		if not _alerta_cansaco_dado:
			_alerta_cansaco_dado = true
			_acionar_freio_movimento()
			hud.registrar_evento("Exaustão severa (>=85%): procure descansar antes de desmaiar.")
	else:
		_alerta_cansaco_dado = false
	if s.fome < SurvivalState.LIMIAR_FOME_CRITICA:
		if not _alerta_fome_dado:
			_alerta_fome_dado = true
			_acionar_freio_movimento()
			hud.registrar_evento("Fome crítica (<20%): coma ração ou perderá Vida.")
	else:
		_alerta_fome_dado = false
	if s.tocha <= 15.0:
		if not _alerta_tocha_dado:
			_alerta_tocha_dado = true
			_acionar_freio_movimento()
			hud.registrar_evento("A chama da tocha está quase apagando!")
	else:
		_alerta_tocha_dado = false


func _encerrar_turno(manual: bool) -> void:
	if _bloqueado():
		return
	_ocupado = true
	var andou_todos := RunState.metros_restantes <= 0
	if manual and RunState.metros_restantes > 0:
		RunState.survival.recuperar_estamina_fim_turno(RunState.player)
	if manual:
		AudioManager.tocar_fim_turno()
	var em_luz_fog := RunState.iluminado_por_fogueira(RunState.posicao)
	var em_luz_nat := RunState.iluminado_naturalmente(RunState.posicao)
	var perto_fog := not RunState.fogueira_acesa_perto(RunState.posicao, 2).is_empty()
	var mult_tocha := 1.0
	var mult_san := 1.0
	if mapa != null and mapa.bioma == "floresta":
		var fase_f: Dictionary = RunState.fase_dia_floresta()
		mult_tocha = float(fase_f.get("mult_tocha", 1.0))
		mult_san = float(fase_f.get("mult_sanidade", 1.0))
		em_luz_nat = String(fase_f.get("id", "")) == "dia" or String(fase_f.get("id", "")) == "neblina"
	var eventos := RunState.survival.processar_turno(RunState.player, andou_todos, 0.0, true, em_luz_fog or em_luz_nat, perto_fog, mult_tocha, mult_san)
	RunState.sincronizar_tocha_grupo(RunState.survival.tocha)
	for aliado in RunState.party_vivos():
		if aliado == RunState.player:
			continue
		var s_ali := RunState.survival_de(aliado)
		if s_ali != null:
			# NPCs aliados são imunes a fome, cansaço/sono e paranoia: apenas mantêm sincronia de tocha e recuperam estamina.
			s_ali.processar_turno(aliado, andou_todos, 0.0, false, em_luz_fog or em_luz_nat, perto_fog, 0.0, 0.0)
			s_ali.tocha = RunState.survival.tocha
			if manual and RunState.metros_restantes > 0:
				s_ali.recuperar_estamina_fim_turno(aliado)
	if bool(eventos.get("conforto_fogueira", false)):
		hud.registrar_evento("O calor da fogueira acalma seus nervos (+3 Sanidade).")
	RunState.clock.avancar(1)
	_avancar_tempo_orbes(1)
	RunState.player.inventario.envelhecer_comidas(1)
	RunState.metros_restantes = RunState.player.movimento_maximo_turno()
	var avisos := Combate.tick_ferimentos(RunState)
	for aviso in avisos:
		hud.registrar_evento(aviso)
	_processar_sanidade_turno()
	_processar_fogueiras_e_cheiros(1)
	var combate_iniciado: bool = await _turno_dos_inimigos()
	_atualizar_tudo()
	_reagir_eventos(eventos)
	if _verificar_fim():
		return
	_verificar_cerbero()
	await get_tree().create_timer(0.05).timeout
	_ocupado = false
	if combate_iniciado:
		return
	if _tutorial != null and manual:
		_tutorial.notificar_acao("caverna_turno")
	_verificar_comida_automatica()
	await _verificar_desmaio()


func _dormir() -> void:
	if _bloqueado() or RunState.player.em_combate:
		return
	_ocupado = true
	RunState.descansos += 1
	overlay_descanso.visible = true
	overlay_descanso.modulate.a = 0.0
	var entrada := create_tween()
	entrada.tween_property(overlay_descanso, "modulate:a", 1.0, 0.3)
	await get_tree().create_timer(0.45).timeout

	var fog_perto := RunState.fogueira_acesa_perto(RunState.posicao, 2)
	var perto_fogueira := not fog_perto.is_empty()
	var em_acampamento := _perto_acampamento()
	var tem_cheiro := RunState.tem_cheiro_ativo(RunState.posicao, 20)
	var resultado: Dictionary = RunState.survival.descansar(RunState.player, perto_fogueira)
	var turnos := int(resultado.get("turnos", 0))
	# Descanso coletivo: todos os integrantes vivos da party descansam juntos
	var vivos_desc := RunState.party_vivos()
	for aliado in vivos_desc:
		if aliado == null or aliado == RunState.player:
			continue
		var s_ali := RunState.survival_de(aliado)
		if s_ali != null:
			s_ali.descansar(aliado, perto_fogueira)
			s_ali.tocha = RunState.survival.tocha
		if aliado.inventario != null:
			aliado.inventario.envelhecer_comidas(turnos)
	RunState.clock.avancar(turnos)
	_avancar_tempo_orbes(turnos)
	_consumir_fogueiras_e_cheiros_no_sono(turnos)
	RunState.player.inventario.envelhecer_comidas(turnos)
	RunState.metros_restantes = RunState.player.movimento_maximo_turno()
	_atualizar_tudo()
	_reagir_eventos(resultado.get("eventos", {}))

	await get_tree().create_timer(0.9).timeout
	var saida := create_tween()
	saida.tween_property(overlay_descanso, "modulate:a", 0.0, 0.35)
	await saida.finished
	overlay_descanso.visible = false
	_ocupado = false
	if not _verificar_fim():
		_verificar_cerbero()
		if vivos_desc.size() > 1:
			hud.registrar_evento("Descanso coletivo: toda a equipe (%d integrantes) recuperou fôlego, cansaço e ferimentos." % vivos_desc.size())
		if perto_fogueira:
			hud.registrar_evento("O calor da fogueira renovou seu corpo e mente (+15 Sanidade e cura). Ao acordar, restam brasas apagadas.")
		if em_acampamento:
			hud.registrar_evento("O círculo antigo do acampamento manteve a escuridão afastada durante o sono.")
		var chance_emboscada := 0.28
		if em_acampamento:
			chance_emboscada = 0.05
		elif perto_fogueira and tem_cheiro:
			chance_emboscada = 0.65
		elif perto_fogueira:
			chance_emboscada = 0.45
		elif tem_cheiro:
			chance_emboscada = 0.50
		if not batalha.visible and RunState.combate != null and _rng.randf() < chance_emboscada:
			var emboscador := RunState.combate.inimigo_mais_proximo(RunState.posicao, 24.0)
			if emboscador != null and emboscador.vivo:
				var motivo_emb := "atraído pelo clarão e cheiro da fogueira" if (perto_fogueira and tem_cheiro) else ("atraído pela luz da fogueira" if perto_fogueira else "no meio do sono")
				hud.registrar_evento("Passos despertam você — %s o embosca %s!" % [emboscador.nome, motivo_emb])
				_iniciar_batalha(emboscador, false)
				return
		_verificar_comida_automatica()


func _verificar_desmaio() -> void:
	if _fim or not RunState.survival.pode_desmaiar():
		return
	if _rng.randf() > 0.35:
		return
	_ocupado = true
	RunState.desmaios += 1
	_flutuar("Desmaiou de cansaço!", Color(0.92, 0.60, 0.52))
	_mostrar_banner("DESMAIO", "O cansaço apaga seus sentidos por 3 turnos.", 1.6)
	hud.registrar_evento("Você desmaiou de cansaço. Três turnos se perdem.")
	await get_tree().create_timer(0.8).timeout
	for i in SurvivalState.DESMAIO_TURNOS:
		var eventos := RunState.survival.processar_turno_inconsciente(RunState.player)
		RunState.clock.avancar(1)
		_avancar_tempo_orbes(1)
		RunState.metros_restantes = RunState.player.movimento_maximo_turno()
		_atualizar_tudo()
		_reagir_eventos(eventos)
		if _verificar_fim():
			return
		await get_tree().create_timer(0.6).timeout
	_ocupado = false


func _verificar_fim() -> bool:
	if RunState.player.hp_atual <= 0.0:
		_fim = true
		_derrota()
		return true
	if RunState.clock.finalizado():
		_fim = true
		_puxao_portal()
		return true
	return false


func _puxao_portal() -> void:
	_fim = true
	RunState.sincronizar_fim_expedicao()
	fade.visible = true
	fade.color = Color(1.0, 0.96, 0.88, 0.0)
	var tw := create_tween()
	tw.tween_property(fade, "color", Color(1.0, 0.96, 0.88, 0.90), 0.20)
	tw.tween_property(fade, "color", Color(0.0, 0.0, 0.0, 1.0), 0.95)
	await tw.finished
	fade.visible = false
	tela_fim.mostrar_puxao(RunState)


func _derrota() -> void:
	fade.visible = true
	fade.color = Color(0.0, 0.0, 0.0, 0.0)
	var tw := create_tween()
	tw.tween_property(fade, "color", Color(0.0, 0.0, 0.0, 1.0), 0.9)
	await tw.finished
	fade.visible = false
	tela_fim.mostrar_morte(RunState)


func _atualizar_tudo() -> void:
	_atualizar_ciclo_floresta(true)
	_verificar_fenda()
	_atualizar_visao()
	_atualizar_combate()
	if cave_view != null:
		cave_view.mostrar_fenda(RunState.fenda_ativa)
	if inimigos != null:
		inimigos.sincronizar(RunState)
	if itens != null:
		itens.sincronizar(RunState)
	_sincronizar_party_mapa(true)
	if player_actor != null and RunState.player != null:
		player_actor.atualizar_movimento(RunState.metros_restantes, RunState.player.movimento_maximo_turno())
	hud.atualizar(RunState)
	if ficha.visible:
		ficha.atualizar(RunState)
	if inventario_tela.visible:
		inventario_tela.atualizar()
	_atualizar_prompt()


func _atualizar_visao() -> void:
	if mapa == null or RunState.nevoa == null or RunState.survival == null:
		return
	var raio := RunState.raio_visao()
	if mapa.bioma == "floresta":
		var fase_v: Dictionary = RunState.fase_dia_floresta()
		var fid_v := String(fase_v.get("id", "dia"))
		if fid_v == "dia":
			raio = maxf(10.5, raio * float(fase_v.get("mult_visao", 1.55)))
		elif fid_v == "neblina":
			raio = clampf(raio * float(fase_v.get("mult_visao", 0.62)), 3.2, 5.2)
		elif fid_v == "crepusculo":
			raio = maxf(6.5, raio * float(fase_v.get("mult_visao", 1.05)))
		else:
			raio = maxf(2.0, raio * float(fase_v.get("mult_visao", 0.85)))
	RunState.nevoa.atualizar(RunState.posicao, mapa, raio)
	if RunState.expedition != null:
		for aliado in RunState.party_vivos():
			if aliado == null or aliado.eh_protagonista:
				continue
			var pos_a: Vector2i = RunState.expedition.posicao_de(aliado)
			RunState.nevoa.adicionar_luz_extra(pos_a, mapa, 2.5)
	for fog in RunState.fogueiras:
		if bool(fog.get("acesa", false)):
			RunState.nevoa.adicionar_luz_extra(Vector2i(fog.get("celula", Vector2i.ZERO)), mapa, 8.0)
	for cl in mapa.claraboias:
		var cel_cl: Vector2i = cl.get("celula", Vector2i.ZERO)
		var raio_cl := float(cl.get("raio", 4.5))
		if Vector2(RunState.posicao).distance_to(Vector2(cel_cl)) <= 13.0 and mapa.tem_linha_visao(RunState.posicao, cel_cl):
			RunState.nevoa.adicionar_luz_extra(cel_cl, mapa, raio_cl)
	cave_view.atualizar_nevoa(RunState.nevoa)
	player_actor.aplicar_tocha(RunState.survival.tocha_ratio(), raio)
	_verificar_inimigos_na_luz_fogueira()
	_verificar_vultos_falsos()
	_verificar_contradicoes_mapa()


func _atualizar_combate() -> void:
	if RunState.combate == null or RunState.player == null:
		return
	RunState.combate.atualizar_cerco(RunState.posicao)
	var agora_combate := RunState.combate.em_combate(RunState.nevoa)
	if agora_combate and not _inimigo_visivel_antes:
		_acionar_freio_movimento()
	_inimigo_visivel_antes = agora_combate
	RunState.player.em_combate = agora_combate
	_revelar_armadilhas()


func _verificar_fenda() -> void:
	if mapa == null or RunState.fenda_turno_agendado < 0:
		return
	var estava := RunState.fenda_ativa
	var turno := RunState.clock.turno
	var agendado := RunState.fenda_turno_agendado
	RunState.fenda_ativa = turno >= agendado and turno < agendado + RunState.FENDA_DURACAO
	if RunState.fenda_ativa and not estava:
		hud.registrar_evento("Você ouve uma distorção arcana ecoar pela caverna...")
		_mostrar_banner("UMA FENDA SE ABRE", "Algo dourado e roxo pulsa em algum lugar da caverna.", 2.8)
	if RunState.fenda_ativa and RunState.player.avisa_fenda() and not RunState.fenda_aviso_dado:
		RunState.fenda_aviso_dado = true
		hud.registrar_evento("O Cajado Totêmico pulsa: a Fenda Oculta respira ao %s." % _direcao_para(mapa.celula_fenda))
	elif estava and not RunState.fenda_ativa:
		RunState.fenda_aviso_dado = false
		hud.registrar_evento("A Fenda Oculta se fechou.")


func _direcao_para(celula: Vector2i) -> String:
	var d := celula - RunState.posicao
	var horizontal := "Leste" if d.x > 0 else ("Oeste" if d.x < 0 else "")
	var vertical := "Sul" if d.y > 0 else ("Norte" if d.y < 0 else "")
	if horizontal == "" and vertical == "":
		return "seus pés"
	if horizontal == "":
		return vertical
	if vertical == "":
		return horizontal
	return "%s%s" % [vertical, horizontal.to_lower()]


func _reagir_eventos(eventos: Dictionary) -> void:
	if eventos.get("tocha_apagada", false):
		_acionar_freio_movimento()
		_mostrar_banner("A TOCHA SE APAGOU", "A escuridão se fecha. Sua sanidade cai mais rápido.", 2.6)
		hud.registrar_evento("A tocha se apagou. O breu avança.")
	if eventos.get("fome_critica", false):
		_acionar_freio_movimento()
		_flutuar("-2 Vida (fome)", Color(0.88, 0.42, 0.36))
	if eventos.get("alerta_fome", false):
		_acionar_freio_movimento()
		hud.registrar_evento("Fome crítica (<20%): recuperação de Estamina caiu pela metade!")
	_verificar_alertas_criticos()


# ---------------------------------------------------------------- essências e itens

func _registrar_evento_ui(texto: String) -> void:
	if texto != "":
		hud.registrar_evento(texto)


func _emitir_ruido_jogador(metros: float) -> void:
	if RunState.combate != null and metros > 0.0:
		RunState.combate.emitir_ruido(RunState.posicao, metros)


func _verificar_comida_automatica() -> void:
	if _fim or RunState.player == null or RunState.survival == null:
		return
	if not RunState.comida_automatica or batalha.visible or RunState.player.em_combate:
		return
	if RunState.player.hp_atual <= 0.0:
		return
	var limiar := float(RunState.limiar_fome_auto)
	if RunState.survival.fome > limiar:
		RunState.aviso_sem_comida_auto_dado = false
		return
	var entrada := FoodDB.escolher_comida_automatica(RunState.player, RunState.comida_auto_arriscada)
	if entrada.is_empty():
		if not RunState.aviso_sem_comida_auto_dado:
			RunState.aviso_sem_comida_auto_dado = true
			var tipo_txt := "elegível" if RunState.comida_auto_arriscada else "segura"
			hud.registrar_evento("[Auto-Comida] Fome abaixo de %d%%, mas não há comida %s na mochila." % [RunState.limiar_fome_auto, tipo_txt])
		return
	var fome_antes := RunState.survival.fome
	var nome_comida := FoodDB.rotulo_comida(entrada)
	RunState.player.inventario.remover_entrada(entrada, 1)
	var res := FoodDB.consumir(entrada, RunState.player, RunState.survival, _rng)
	RunState.player.atualizar_peso()
	RunState.aviso_sem_comida_auto_dado = false
	var ruido := float(res.get("ruido", 0.0))
	if ruido > 0.0:
		_emitir_ruido_jogador(ruido)
	hud.registrar_evento("[Auto-Comida] Consumiu %s automaticamente (Fome: %d%% -> %d%%)." % [
		nome_comida, roundi(fome_antes), roundi(RunState.survival.fome)
	])
	var logs: Array = res.get("logs", [])
	for i in range(1, logs.size()):
		hud.registrar_evento(String(logs[i]))
	if bool(res.get("vomitou", false)) and logs.size() > 0:
		hud.registrar_evento(String(logs[0]))
	_atualizar_tudo()


func _roolar_drops(inimigo: Inimigo) -> void:
	if inimigo == null:
		return
	var chance := EssenciaDB.drop_chance(inimigo.variante) * RunState.multiplicador_drop_essencia
	if chance > 0.0 and _rng.randf() < chance:
		var ess_id := EssenciaDB.do_variante(inimigo.variante)
		RunState.adicionar_orbe(ess_id, inimigo.celula, batalha.visible)
		if itens != null:
			itens.sincronizar(RunState)
		if _tutorial != null:
			_tutorial.mostrar_etapa_se_pendente(3)
		hud.registrar_evento("Uma orbe luminosa flutua sobre o cadáver: %s [%s]." % [EssenciaDB.nome(ess_id), EssenciaDB.rank(ess_id)])
		hud.registrar_evento("Ela permanecerá %d minutos (%d turnos). Pressione E ao pisar ou ficar ao lado." % [RunState.ORBE_TURNOS * Consts.MINUTOS_POR_TURNO, RunState.ORBE_TURNOS])
	var itens_saque := ItemDB.gerar_saque_inimigo(inimigo.variante, _rng)
	if not itens_saque.is_empty():
		var dist_itens: Dictionary = RunState.distribuir_saque_itens(itens_saque, _rng)
		var itens_jog: Array = dist_itens.get("itens_jogador", itens_saque)
		var itens_npcs: Dictionary = dist_itens.get("itens_por_npc", {})
		for msg_auto in dist_itens.get("auto_equipados", []):
			if String(msg_auto) != "":
				hud.registrar_evento(String(msg_auto))
		for npc_id_raw in itens_npcs:
			var npc_m := RunState.party_manager.integrante_por_id(String(npc_id_raw))
			var lista_n: Array = itens_npcs[npc_id_raw]
			if npc_m != null and not lista_n.is_empty():
				hud.registrar_evento("Partilha por Poder Total: %s recolheu %d item(ns) (negociável na fogueira ou na Cidade)." % [npc_m.nome, lista_n.size()])
		if not itens_jog.is_empty():
			var celula_saque := Vector2i(_saque_pendente_combate.get("celula", inimigo.celula)) if (batalha.visible and not _saque_pendente_combate.is_empty()) else inimigo.celula
			var pilha := RunState.adicionar_saque(inimigo.nome, celula_saque, itens_jog)
			if batalha.visible:
				_saque_pendente_combate = pilha
			hud.registrar_evento("%s deixou saque no chão (%d itens)." % [inimigo.nome, itens_jog.size()])
			for item in itens_jog:
				if ItemDB.nomeado(String(item.get("id", ""))):
					_mostrar_banner("ITEM NOMEADO", "%s caiu no saque de %s!" % [ItemDB.nome(String(item.get("id", ""))), inimigo.nome], 2.8)


func _avancar_tempo_orbes(turnos: int) -> void:
	if turnos <= 0 or RunState.orbes.is_empty():
		return
	for _i in turnos:
		for aviso in RunState.avancar_orbes():
			hud.registrar_evento(aviso)
	if itens != null:
		itens.sincronizar(RunState)


func _abrir_essencia() -> void:
	if _bloqueado():
		return
	var orbe := RunState.orbe_adjacente(RunState.posicao)
	if orbe.is_empty():
		return
	_ocupado = true
	essencia_painel.abrir(RunState, orbe)
	_atualizar_prompt()


func _absorver_essencia(orbe: Dictionary) -> void:
	var p: PlayerCharacter = RunState.player
	var id := String(orbe.get("id", ""))
	var resultado: Dictionary = p.absorver_essencia(id)
	_ocupado = false
	if not bool(resultado.get("ok", false)):
		hud.registrar_evento(String(resultado.get("texto", "A Essência se recusa a entrar.")))
		_atualizar_tudo()
		return
	RunState.remover_orbe(orbe)
	AudioManager.play_sfx("essencia", true, -3.0)
	if itens != null:
		itens.sincronizar(RunState)
	hud.registrar_evento("%s Slots: %d/%d." % [String(resultado.get("texto", "")), p.essencias_preenchidas(), p.essencias_slots_max])
	_flutuar("[%s] absorvida" % EssenciaDB.rank(id), EssenciaDB.cor_rank(id))
	if int(resultado.get("alcance", 0)) > 0:
		hud.registrar_evento("O teto de movimento se rompe: +1 m de alcance permanente.")
	for msg_corr in resultado.get("corrupcao_mensagens", []):
		hud.registrar_evento(String(msg_corr))
	_atualizar_tudo()


func _guardar_essencia(_orbe: Dictionary) -> void:
	_ocupado = false
	hud.registrar_evento("Essências só podem ser absorvidas diretamente nos seus 5 slots.")
	_atualizar_tudo()


func _essencia_fechada() -> void:
	_ocupado = false
	_atualizar_prompt()


func _largar_mochila() -> void:
	if _bloqueado():
		return
	var p: PlayerCharacter = RunState.player
	if p.em_combate:
		hud.registrar_evento("Não dá para largar a mochila com inimigos por perto.")
		return
	if not RunState.mochila_largada.is_empty():
		hud.registrar_evento("Sua mochila já está largada no chão.")
		return
	if p.inventario.mochila.is_empty():
		hud.registrar_evento("A mochila já está vazia.")
		return
	RunState.largar_mochila(p.inventario.esvaziar_mochila(), RunState.posicao)
	p.atualizar_peso()
	hud.registrar_evento("Você larga a mochila no chão. Peso da mochila: 0 kg.")
	_flutuar("Mochila largada", Color(0.82, 0.72, 0.50))
	_atualizar_tudo()


func _recolher_mochila() -> void:
	if RunState.mochila_largada.is_empty():
		return
	var p: PlayerCharacter = RunState.player
	p.inventario.restaurar_mochila(RunState.recolher_mochila())
	p.atualizar_peso()
	hud.registrar_evento("Você recolhe a mochila. Peso: %.1f/%d kg." % [p.peso_mochila(), roundi(p.capacidade_peso())])
	_atualizar_tudo()


# ---------------------------------------------------------------- Cérberus

func _verificar_cerbero() -> void:
	if _fim or RunState.cerbero_invocado or RunState.cerbero_morto:
		return
	if batalha.visible or RunState.combate == null or mapa == null:
		return
	if RunState.clock.dia() < 7:
		return
	if RunState.variantes_abatidas() < 5:
		return
	_invocar_cerbero()


func _invocar_cerbero() -> void:
	RunState.cerbero_invocado = true
	RunState.aviso_cerbero = "Um uivo triplo rasga a escuridão... Os goblins fugiram. Algo colossal acordou nas cavernas."
	hud.registrar_evento(RunState.aviso_cerbero)
	_mostrar_banner("UM UIVO TRIPLO RASGA A ESCURIDÃO", "Os goblins fugiram. Algo colossal acordou nas cavernas.", 4.4)
	for inimigo in RunState.combate.inimigos:
		if inimigo.vivo and inimigo.variante != "cerbero":
			inimigo.vivo = false
			inimigo.alertado = false
			inimigo.telegrafo.clear()
	inimigos.sincronizar(RunState)
	var celula := _celula_cerbero(12)
	var cerbero := CerberoDB.criar(RunState.escala_inimigos())
	cerbero.celula = celula
	cerbero.alertado = true
	cerbero.alerta_turnos = 9999
	cerbero.alvo_som = RunState.posicao
	cerbero.tem_alvo_som = true
	RunState.combate.inimigos.append(cerbero)
	inimigos.adicionar_inimigo(cerbero)
	_tremer(9.0)
	_oscilar_luz()
	_atualizar_tudo()


func _celula_cerbero(distancia: int) -> Vector2i:
	var campo := Combate.campo_distancias(mapa, RunState.posicao)
	var ocupadas := {}
	for e in RunState.combate.vivos():
		ocupadas[e.celula] = true
	for orbe in RunState.orbes:
		ocupadas[Vector2i(orbe.get("celula", Vector2i(-1, -1)))] = true
	var candidatos: Array[Vector2i] = []
	for y in mapa.altura:
		for x in mapa.largura:
			var d := int(campo[y * mapa.largura + x])
			if d < 9 or d > 16:
				continue
			var c := Vector2i(x, y)
			if ocupadas.has(c):
				continue
			candidatos.append(c)
	if candidatos.is_empty():
		for y in mapa.altura:
			for x in mapa.largura:
				var d := int(campo[y * mapa.largura + x])
				if d < 5 or d > 24:
					continue
				var c := Vector2i(x, y)
				if not ocupadas.has(c):
					candidatos.append(c)
	if candidatos.is_empty():
		return mapa.spawn
	candidatos.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		var da := absi(int(campo[a.y * mapa.largura + a.x]) - distancia)
		var db := absi(int(campo[b.y * mapa.largura + b.x]) - distancia)
		return da < db
	)
	return candidatos[_rng.randi_range(0, mini(5, candidatos.size() - 1))]


func _oscilar_luz() -> void:
	var mod: CanvasModulate = $CanvasModulate
	if mod == null:
		return
	var tw := create_tween()
	for _i in 3:
		tw.tween_property(mod, "color", Color(0.050, 0.052, 0.070, 1.0), 0.09)
		tw.tween_property(mod, "color", Color(0.185, 0.190, 0.225, 1.0), 0.16)


# ---------------------------------------------------------------- combate

func _turno_dos_inimigos() -> bool:
	if RunState.combate == null or _fim:
		return false
	var acoes := Combate.turno_inimigos(RunState, _rng)
	if acoes.is_empty():
		return false
	var encontro: Inimigo = null
	for acao in acoes:
		var tipo := String(acao.get("tipo", ""))
		var inimigo: Inimigo = acao.get("inimigo")
		if inimigo == null:
			continue
		match tipo:
			"mover":
				inimigos.mover(inimigo, acao["para"])
			"buff":
				inimigos.flutuar(inimigo, "+FOR", Color(0.74, 0.56, 1.0))
				hud.registrar_evento("%s fortalece um aliado." % inimigo.nome)
			"armadilha":
				var armadilha := RunState.combate.armadilha_em(acao["celula"])
				if armadilha != null:
					inimigos.adicionar_armadilha(armadilha)
				hud.registrar_evento("Você ouve uma armadilha sendo armada na escuridão.")
			"atordoado":
				inimigos.flutuar(inimigo, "Atordoado", Color(0.70, 0.74, 0.86))
			"imovel":
				inimigos.flutuar(inimigo, "Imóvel", Color(0.62, 0.64, 0.72))
			"encontro":
				encontro = inimigo
				break
	if encontro != null:
		inimigos.atacar(encontro, player_actor.position)
		_iniciar_batalha(encontro, false)
		return true
	await get_tree().create_timer(0.26).timeout
	return false


func _iniciar_batalha(inimigo: Inimigo, iniciativa_jogador: bool) -> void:
	if _fim or batalha.visible or inimigo == null or not inimigo.vivo:
		return
	_acionar_freio_movimento()
	_movendo = false
	if ficha.visible:
		ficha.fechar()
	var lista: Array[Inimigo] = RunState.combate.inimigos_proximos(RunState.posicao, 3.0, 3)
	if not lista.has(inimigo):
		lista.push_front(inimigo)
		while lista.size() > 3:
			lista.pop_back()
	for e in lista:
		e.alertado = true
		e.alerta_turnos = maxi(e.alerta_turnos, 8)
		e.alvo_som = RunState.posicao
		e.tem_alvo_som = true
	if iniciativa_jogador and mapa != null:
		player_actor.atacar_em(mapa.celula_para_mundo(inimigo.celula))
	RunState.combate.emitir_ruido(RunState.posicao, 8.0)
	if RunState.expedition != null:
		var ocup_inimigos := {}
		for e_v in RunState.combate.vivos():
			ocup_inimigos[e_v.celula] = true
		RunState.expedition.separar_para_combate(mapa, ocup_inimigos)
		_sincronizar_party_mapa(true)
	_batalha_estado = BattleState.new()
	_batalha_estado.iniciar(RunState, lista, iniciativa_jogador, _rng)
	RunState.player.em_combate = true
	_prompt.visible = false
	hud.visible = false
	batalha.abrir(_batalha_estado)
	var tem_chefe := false
	for e_b in lista:
		if e_b != null and (e_b.variante == "cerbero" or e_b.variante == "wyvern_noturno"):
			tem_chefe = true
			break
	if tem_chefe:
		AudioManager.play_sfx("boss_roar", false, -1.5)
		AudioManager.play_music("boss_battle", -3.0, 0.45)
	else:
		AudioManager.play_music("battle_theme", -4.0, 0.45)
	hud.registrar_evento(_batalha_estado.iniciativa_texto)
	hud.atualizar(RunState)


func _registrar_morte_batalha(inimigo: Inimigo) -> void:
	if inimigo == null or inimigo.contabilizado:
		return
	inimigo.contabilizado = true
	RunState.combate.mortes += 1
	inimigos.derrubar(inimigo)
	# Concede XP a todos os membros vivos da party (Jogador = manual; NPCs = Auto-Level por classe)
	var prot: PlayerCharacter = RunState.protagonista()
	for membro in RunState.party_vivos():
		if membro == null:
			continue
		var res_m: Dictionary = membro.ganhar_xp(inimigo.variante, inimigo.xp)
		if membro == prot:
			if bool(res_m.get("novo", false)):
				hud.registrar_evento("Novo abate registrado! (+%d XP)" % int(res_m.get("ganho", 0)))
				_mostrar_banner("NOVO ABATE", "%s no bestiário (+%d XP)." % [inimigo.nome, int(res_m.get("ganho", 0))], 2.2)
			else:
				hud.registrar_evento("+1 XP — criatura já conhecida.")
			if int(res_m.get("niveis", 0)) > 0:
				AudioManager.play_sfx("level_up", false, -1.5)
				hud.registrar_evento("✦ LEVEL UP! Você subiu para o Nível %d (+2 pts) — distribua na Ficha [I / TAB]!" % membro.nivel)
				_mostrar_banner("LEVEL UP — NÍVEL %d" % membro.nivel, "+2 pontos de atributo disponíveis! Abra a Ficha [I / TAB].", 2.8)
		elif int(res_m.get("niveis", 0)) > 0:
			var resumo_a := String(res_m.get("resumo_auto", ""))
			hud.registrar_evento("✦ AUTO-LEVEL: %s (%s) subiu para Nv %d (%s) · Poder Total: %d!" % [
				membro.nome, membro.classe_base, membro.nivel, resumo_a, int(res_m.get("poder_total", membro.total_power()))
			])
	if inimigo.variante == "hobgoblin":
		RunState.player.possui_chave_fenda = true
		hud.registrar_evento("O Hobgoblin cai e deixa o Catalisador de Fenda. Você o guarda.")
		_mostrar_banner("CATALISADOR DE FENDA", "A lasca dourada pulsou em suas mãos. A fenda agora pode se abrir.", 2.8)
	if inimigo.variante == "cerbero":
		RunState.cerbero_morto = true
		RunState.player.possui_chave_fenda = true
		hud.registrar_evento("O Cérbero tomba e deixa um Catalisador de Fenda e seus despojos no chão.")
		_mostrar_banner("O CÉRBERO TOMBA", "O uivo triplo morre. A caverna inteira parece respirar de novo.", 3.2)
	if inimigo.variante == "wyvern_noturno":
		RunState.wyvern_morto = true
		RunState.player.possui_chave_fenda = true
		RunState.salvar_run()
		hud.registrar_evento("O WYVERN NOTURNO TOMBA! Recolha o Sangue do Wyvern na clareira e retorne à Cidade pelo Portal!")
		_mostrar_banner("WYVERN NOTURNO DERROTADO!", "Colete a Essência Sangue do Wyvern e volte à Cidade pelo Portal!", 4.2)
	_roolar_drops(inimigo)
	hud.atualizar(RunState)


func _batalha_encerrada(resultado: String) -> void:
	if _batalha_estado == null:
		return
	var estado := _batalha_estado
	_batalha_estado = null
	hud.visible = true
	AudioManager.play_music("forest_ambience" if (mapa != null and mapa.bioma == "floresta") else "cave_ambience", -5.0, 0.7)
	var eventos: Dictionary = {}
	if resultado != "morte":
		var rondas := maxi(1, estado.turno)
		for _i in rondas:
			if RunState.player.hp_atual <= 0.0:
				break
			var ev := RunState.survival.processar_turno(RunState.player, false, 0.0, false)
			for chave in ev:
				eventos[chave] = ev[chave]
			RunState.clock.avancar(1)
			_avancar_tempo_orbes(1)
			RunState.player.inventario.envelhecer_comidas(1)
	RunState.liberar_orbes_combate()
	RunState.metros_restantes = RunState.player.movimento_maximo_turno()
	if resultado == "fuga":
		_saque_pendente_combate = {}
		_mover_fuga(estado)
		hud.registrar_evento("Você rompe o cerco e recua dois metros na escuridão.")
	elif resultado == "vitoria":
		hud.registrar_evento("O combate terminou. A caverna volta a respirar.")
	if estado.mortos.size() > 0:
		hud.registrar_evento("%d inimigo(s) tombaram neste combate." % estado.mortos.size())
	_atualizar_tudo()
	_reagir_eventos(eventos)
	if resultado == "morte" or RunState.player.hp_atual <= 0.0:
		_fim = true
		_derrota()
		return
	if _verificar_fim():
		return
	_verificar_cerbero()
	_verificar_comida_automatica()
	if resultado == "vitoria" and not _saque_pendente_combate.is_empty() and _saque_painel != null:
		var pilha_abrir := _saque_pendente_combate
		_saque_pendente_combate = {}
		if not Array(pilha_abrir.get("itens", [])).is_empty():
			_saque_painel.abrir(RunState, pilha_abrir)
	hud.atualizar(RunState)


func _mover_fuga(estado: BattleState) -> void:
	var destino := _celula_fuga(2, estado)
	if destino == RunState.posicao:
		destino = _celula_fuga(1, estado)
	RunState.posicao = destino
	if RunState.expedition != null:
		RunState.expedition.reagrupar_em(destino, mapa)
	player_actor.configurar(mapa, destino)
	_sincronizar_party_mapa(false)
	camera.global_position = player_actor.global_position
	camera.reset_smoothing()
	for e in estado.inimigos:
		if e.vivo:
			e.imovel_turnos = maxi(e.imovel_turnos, 1)
			e.alertado = true
			e.alerta_turnos = maxi(e.alerta_turnos, 2)


func _celula_fuga(distancia: int, estado: BattleState) -> Vector2i:
	var perseguidores := estado.vivos()
	if perseguidores.is_empty():
		return RunState.posicao
	var ocupadas := {}
	for e in RunState.combate.vivos():
		ocupadas[e.celula] = true
	var fila: Array[Vector2i] = [RunState.posicao]
	var vistos := {RunState.posicao: 0}
	var melhor := RunState.posicao
	var melhor_nota := -INF
	var cabeca := 0
	while cabeca < fila.size():
		var c: Vector2i = fila[cabeca]
		cabeca += 1
		var d: int = int(vistos[c])
		if d > 0:
			var perto := INF
			for e in perseguidores:
				perto = minf(perto, float(maxi(absi(e.celula.x - c.x), absi(e.celula.y - c.y))))
			var nota := perto * 10.0 - float(d)
			if nota > melhor_nota:
				melhor_nota = nota
				melhor = c
		if d >= distancia:
			continue
		for dir in Caverna.DIRS:
			var n := c + dir
			if vistos.has(n) or not mapa.eh_andavel(n) or ocupadas.has(n):
				continue
			vistos[n] = d + 1
			fila.append(n)
	return melhor


func _texto_ferimento(id: String) -> String:
	match id:
		"sangramento":
			return "Ferimento: Sangramento. Você perde vida a cada turno."
		"fratura":
			return "Ferimento: Fratura. Seu alcance de movimento cai 1 metro."
		"infeccao":
			return "Ferimento: Infecção. Sua fome cai o dobro."
	return ""


func _verificar_armadilha(celula: Vector2i) -> Inimigo:
	var armadilha := RunState.combate.armadilha_em(celula)
	if armadilha == null:
		return null
	armadilha.ativa = false
	armadilha.revelada = true
	RunState.combate.armadilhas_disparadas += 1
	var dano := armadilha.dano_base if armadilha.dano_base > 0.0 else float(_rng.randi_range(4, 8)) * RunState.escala_inimigos()
	RunState.player.hp_atual = maxf(0.0, RunState.player.hp_atual - roundf(dano))
	var fer_id := "fratura" if armadilha.tipo == "urso" else armadilha.tipo
	RunState.player.aplicar_ferimento(fer_id, 4)
	if armadilha.tipo == "urso":
		var perna_alvo := "perna_esq" if RunState.player.membro_intacto("perna_esq") else ("perna_dir" if RunState.player.membro_intacto("perna_dir") else "")
		if perna_alvo != "":
			RunState.player.registrar_dano_membro(perna_alvo, 0.35, "fratura", 4)
			var chance_mut := 0.35 * (1.0 - RunState.player.resistencia_mutilacao_racial())
			if _rng.randf() < chance_mut:
				if RunState.player.amputar_membro(perna_alvo):
					hud.registrar_evento("⚠ A Armadilha de Urso estraçalhou sua %s!" % String(PlayerCharacter.NOMES_MEMBROS.get(perna_alvo, "perna")))
					_flutuar("PERNA MUTILADA!", Color(1.0, 0.22, 0.22))
	_flutuar("-%d  %s" % [roundi(dano), "Sangramento" if fer_id == "sangramento" else "Fratura"], Color(0.88, 0.36, 0.30))
	_tremer(5.0)
	hud.registrar_evento("%s dispara sob seus pés (-%d)." % [armadilha.descricao(), roundi(dano)])
	hud.registrar_evento(_texto_ferimento(fer_id))
	inimigos.esconder_armadilha(armadilha)
	var proximo := RunState.combate.inimigo_mais_proximo(celula, 3.0)
	if proximo != null:
		hud.registrar_evento("%s fareja o seu sangue." % proximo.nome)
	return proximo


func _revelar_armadilhas() -> void:
	var eh_anao := RunState.tem_raca_na_party("anao")
	var tem_patrulheiro_party := RunState.eh_patrulheiro()
	var maior_per := RunState.player.atributo_efetivo("PER")
	var raio_item := RunState.player.revela_armadilhas()
	for m in RunState.party_vivos():
		if m == null:
			continue
		if m.classe_id == "patrulheiro":
			tem_patrulheiro_party = true
		maior_per = maxi(maior_per, m.atributo_efetivo("PER"))
		raio_item = maxf(raio_item, m.revela_armadilhas())
	var percebe := maior_per >= 6 or RunState.eh_ladino() or tem_patrulheiro_party or eh_anao
	var alcance_max := maxi(3 if (eh_anao or tem_patrulheiro_party or maior_per >= 8) else 2, int(ceilf(raio_item)))
	if not percebe and raio_item <= 0.0:
		return
	for armadilha in RunState.combate.armadilhas:
		if not armadilha.ativa or armadilha.revelada:
			continue
		var d := maxi(absi(armadilha.celula.x - RunState.posicao.x), absi(armadilha.celula.y - RunState.posicao.y))
		if d > alcance_max:
			continue
		var por_item := raio_item > 0.0 and float(d) <= raio_item
		if not por_item and not percebe:
			continue
		if not por_item and not tem_patrulheiro_party and not RunState.nevoa.visivel_em(armadilha.celula):
			continue
		inimigos.revelar_armadilha(armadilha)
		if armadilha.tipo == "urso":
			hud.registrar_evento("Patrulheiro/Percepção detecta uma Armadilha de Urso oculta na trilha!")
		else:
			hud.registrar_evento("Você nota uma armadilha escondida no chão." if d > 1 else "Uma armadilha range ao seu lado.")


func _beber_pocao_pela_mochila() -> void:
	_beber_pocao(true)


func _beber_pocao(ignorar_bloqueio := false) -> void:
	if not ignorar_bloqueio and _bloqueado():
		return
	var p: PlayerCharacter = RunState.player
	if p.em_combate:
		hud.registrar_evento("Você só pode consumir poções após o combate.")
		_flutuar("Sem combate para beber", Color(0.90, 0.62, 0.48))
		return
	if p.pocoes <= 0:
		hud.registrar_evento("Você não tem mais poções de cura.")
		return
	p.pocoes -= 1
	AudioManager.tocar_pocao()
	var antes := p.hp_atual
	p.hp_atual = minf(p.hp_maximo(), p.hp_atual + CombatRules.dano_cura_pocao(p))
	var ganho := p.hp_atual - antes
	var estancou := p.curar_ferimento("sangramento")
	p.estabilizar_trauma()
	var sanidade := CombatRules.sanidade_pocao(RunState)
	RunState.survival.sanidade = maxf(0.0, RunState.survival.sanidade - sanidade)
	_flutuar("+%d Vida" % roundi(ganho), Color(0.55, 0.86, 0.56))
	hud.registrar_evento("Poção consumida: +%d Vida, -%d Sanidade.%s" % [roundi(ganho), roundi(sanidade), " Sangramento estancado." if estancou else ""])
	_atualizar_tudo()


func _usar_apoio_sacerdote() -> void:
	if _bloqueado():
		return
	if RunState.classe_id != "sacerdote":
		hud.registrar_evento("Só um Sacerdote sabe erguer essa prece.")
		return
	if RunState.player.em_combate:
		hud.registrar_evento("Você não consegue rezar em combate.")
		return
	if RunState.clock.turno < _recarga_sacerdote:
		hud.registrar_evento("A prece ainda não responde (%d turnos)." % (_recarga_sacerdote - RunState.clock.turno))
		return
	_recarga_sacerdote = RunState.clock.turno + 5
	var curado := RunState.player.curar_ferimento_leve()
	if curado != "":
		hud.registrar_evento("A prece fecha seus ferimentos: %s curado." % curado)
		_flutuar("Ferimento curado", Color(0.62, 0.88, 0.66))
	else:
		RunState.survival.sanidade = minf(100.0, RunState.survival.sanidade + 18.0)
		hud.registrar_evento("A prece acalma sua mente (+18 Sanidade).")
		_flutuar("+18 Sanidade", Color(0.55, 0.80, 0.82))
	_atualizar_tudo()


func _tremer(intensidade: float) -> void:
	_shake = maxf(_shake, intensidade)


func _traco_projetil(inimigo: Inimigo, cor: Color) -> void:
	var ator := inimigos.ator(inimigo)
	if ator == null:
		return
	var linha := Line2D.new()
	linha.width = 2.0
	linha.default_color = cor
	linha.z_index = 2
	linha.points = PackedVector2Array([ator.global_position, player_actor.global_position])
	$World.add_child(linha)
	var tw := create_tween()
	tw.tween_property(linha, "modulate:a", 0.0, 0.24)
	tw.tween_callback(linha.queue_free)


# ---------------------------------------------------------------- interação

func _interagir() -> void:
	if _movendo:
		return
	match _alvo_interacao():
		"essencia":
			_abrir_essencia()
		"mochila":
			_recolher_mochila()
		"saque":
			_abrir_saque()
		"fogueira":
			_abrir_fogueira()
		"poi":
			_interagir_poi(_poi_adjacente())
		"azul":
			_abrir_dialogo_portal("azul")
		"vermelho":
			_abrir_dialogo_portal("vermelho")
		"fenda":
			_tocar_fenda()
		"desarmar":
			_desarmar_armadilha()
		_:
			hud.registrar_evento("Não há nada ao seu alcance.")


func _abrir_saque() -> void:
	if _bloqueado() or _saque_painel == null:
		return
	var saque := RunState.saque_adjacente(RunState.posicao)
	if saque.is_empty():
		return
	_saque_painel.abrir(RunState, saque)
	_atualizar_prompt()


func _alvo_interacao() -> String:
	if mapa == null:
		return ""
	var c := RunState.posicao
	if not RunState.orbe_adjacente(c).is_empty():
		return "essencia"
	if RunState.mochila_em(c):
		return "mochila"
	if not RunState.saque_adjacente(c).is_empty():
		return "saque"
	if not RunState.fogueira_acesa_adjacente(c).is_empty():
		return "fogueira"
	if not _poi_adjacente().is_empty():
		return "poi"
	if _perto(c, mapa.portal_azul):
		return "azul"
	if _perto(c, mapa.portal_vermelho):
		return "vermelho"
	if RunState.fenda_ativa and mapa.sala_fenda >= 0 and _perto(c, mapa.celula_fenda):
		return "fenda"
	if _armadilha_adjacente() != null:
		return "desarmar"
	return ""


func _perto(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) + absi(a.y - b.y) <= 1


func _armadilha_adjacente() -> Armadilha:
	if RunState.combate == null:
		return null
	if not RunState.eh_ladino() and not RunState.eh_patrulheiro():
		return null
	for armadilha in RunState.combate.armadilhas:
		if not armadilha.ativa or not armadilha.revelada:
			continue
		var d := absi(armadilha.celula.x - RunState.posicao.x) + absi(armadilha.celula.y - RunState.posicao.y)
		if d == 1:
			return armadilha
	return null


func _desarmar_armadilha() -> void:
	var armadilha := _armadilha_adjacente()
	if armadilha == null:
		return
	armadilha.ativa = false
	inimigos.esconder_armadilha(armadilha)
	hud.registrar_evento("Você desarma %s com mãos firmes." % armadilha.descricao())
	_flutuar("Armadilha desarmada", Color(0.70, 0.84, 0.66))
	_atualizar_tudo()


func _atualizar_prompt() -> void:
	if _prompt == null:
		return
	match _alvo_interacao():
		"essencia":
			_prompt.text = "E  ·  examinar a Essência flutuante"
		"mochila":
			_prompt.text = "E  ·  recolher a mochila largada"
		"saque":
			_prompt.text = "E  ·  examinar saque no chão"
		"fogueira":
			_prompt.text = "E  ·  usar Fogueira Acesa (Assar / Apagar)"
		"poi":
			var poi := _poi_adjacente()
			match String(poi.get("tipo", "")):
				"cadaver":
					_prompt.text = "E  ·  vasculhar Cadáver de Explorador"
				"altar":
					_prompt.text = "E  ·  examinar Altar Profanado"
				"cogumelo":
					_prompt.text = "E  ·  examinar Colônia de Cogumelos"
				"acampamento":
					if bool(poi.get("usado", false)):
						_prompt.text = "E  ·  acender Fogueira no Acampamento (F)"
					else:
						_prompt.text = "E  ·  vasculhar Acampamento Abandonado"
				"pedestal":
					_prompt.text = "E  ·  examinar Pedestal Antigo (Ritual do Wyvern)"
				"fogueira_floresta":
					_prompt.text = "E / F  ·  acampar na Fogueira Segura da Clareira"
				"carcaca_wyvern":
					_prompt.text = "E  ·  vasculhar Carcaça deixada pelo Wyvern"
				"fonte_descanso":
					_prompt.text = "E  ·  beber na Fonte de Descanso (uso único)"
				"esqueleto_aventureiro":
					_prompt.text = "E  ·  vasculhar Esqueleto de Aventureiro"
				_:
					_prompt.text = "E  ·  examinar"
		"azul":
			_prompt.text = "E  ·  ativar Portal Azul (Escolher Andar 1, Andar 2 ou Cidade)"
		"vermelho":
			_prompt.text = "E  ·  ativar Portal Vermelho (Escolher Andar 1, Andar 2 ou Cidade)"
		"fenda":
			_prompt.text = "E  ·  tocar a Fenda Oculta"
		"desarmar":
			_prompt.text = "E  ·  desarmar armadilha"
		_:
			_prompt.text = ""
	_prompt.visible = not _prompt.text.is_empty() and not _bloqueado()


func _abrir_dialogo_portal(tipo: String) -> void:
	if _bloqueado():
		return
	_portal_pendente = tipo
	_abrir_modal_portal(tipo)


func _dialogo_confirmado() -> void:
	dialogo.fechar()
	var tipo := _portal_pendente
	_portal_pendente = ""
	match tipo:
		"azul":
			hud.registrar_evento("O Portal Azul engole você em um clarão frio.")
			_mostrar_transicao(
				"PORTAL AZUL — VERSÃO COMPLETA",
				"Novas profundezas além da Demo disponíveis na versão completa de No Return: Labyrinth.",
				"Explore livremente o Andar 1 (Cavernas dos Goblins) e o Andar 2 (Floresta Sombria) nesta Demo.",
				Color(0.42, 0.66, 1.0)
			)
		"vermelho":
			var andar := _rng.randi_range(3, 4)
			hud.registrar_evento("O Portal de Anomalia arranca você da caverna.")
			_mostrar_transicao(
				"PORTAL DE ANOMALIA — ANDAR %d" % andar,
				"Os andares profundos do Labirinto fazem parte da versão completa de No Return: Labyrinth.",
				"Conclua a Demo derrotando o Wyvern Noturno no Andar 2!",
				Color(1.0, 0.40, 0.32)
			)
		_:
			_ocupado = false


func _dialogo_cancelado() -> void:
	dialogo.fechar()
	_portal_pendente = ""
	_ocupado = false
	hud.registrar_evento("Você recua. O portal continua pulsando.")
	_atualizar_prompt()


func _tocar_fenda() -> void:
	if RunState.player.possui_chave_fenda:
		hud.registrar_evento("A chave lendária faz a fenda estremecer e revelar um vislumbre das câmaras secretas.")
		_mostrar_transicao(
			"SALA SECRETA DA FENDA",
			"A Câmara Secreta da Fenda Oculta é um conteúdo exclusivo da versão completa de No Return: Labyrinth.",
			"Você provou seu valor conquistando a Chave Lendária nesta Demo!",
			Color(0.92, 0.76, 0.40)
		)
		return
	hud.registrar_evento("A fenda ressoa, mas exige um catalisador de criatura Lendária ou do Chefe do andar para se abrir.")
	_flutuar("A fenda ressoa...", Color(0.92, 0.78, 0.46))
	_mostrar_banner("A FENDA RESSOA", "Ela exige um catalisador de criatura Lendária ou do Chefe do andar.", 3.2)


func _mostrar_transicao(titulo: String, corpo: String, detalhe: String, cor: Color) -> void:
	_ocupado = true
	fade.visible = true
	fade.color = Color(cor.r, cor.g, cor.b, 0.0)
	var tw := create_tween()
	tw.tween_property(fade, "color", Color(cor.r, cor.g, cor.b, 0.72), 0.22)
	tw.tween_property(fade, "color", Color(0.0, 0.0, 0.0, 1.0), 0.55)
	await tw.finished
	fade.visible = false
	transicao.mostrar(titulo, corpo, detalhe, cor)


func _transicao_continuar() -> void:
	transicao.fechar()
	_portal_pendente = ""
	_ocupado = false
	if RunState.expedition != null:
		RunState.expedition.reagrupar_em(RunState.posicao, mapa)
	hud.registrar_evento("Você permanece no Andar 1. A caverna ainda espera.")
	_atualizar_tudo()


# ---------------------------------------------------------------- giz e mapa

func _marcar_giz(ciclar := false) -> void:
	if _bloqueado():
		return
	if ciclar:
		RunState.giz_estilo = (RunState.giz_estilo + 1) % RunState.NOMES_GIZ.size()
		hud.registrar_evento("Símbolo de giz: %s." % RunState.NOMES_GIZ[RunState.giz_estilo])
		hud.atualizar(RunState)
		return
	var alvo := RunState.posicao
	var frente := RunState.posicao + player_actor.direcao()
	var tipo_frente := mapa.get_celula(frente)
	if tipo_frente == Caverna.Celula.ROCHA or tipo_frente == Caverna.Celula.ESTALAGMITE:
		alvo = frente

	if RunState.marcas.has(alvo):
		RunState.giz_estilo = (RunState.giz_estilo + 1) % RunState.NOMES_GIZ.size()
		RunState.marcas[alvo] = RunState.giz_estilo
		cave_view.reconstruir_marcas(RunState.marcas)
		hud.registrar_evento("Símbolo de giz trocado para %s." % RunState.NOMES_GIZ[RunState.giz_estilo])
		hud.atualizar(RunState)
		return

	if RunState.giz_usos <= 0:
		hud.registrar_evento("Seu giz está gasto. Nenhuma marca é possível.")
		return

	# Andar 2: inscrições cardeais ao redor do Pedestal Antigo (N, S, L, O)
	if mapa != null and mapa.bioma == "floresta" and not mapa.pedestal_cardeais.is_empty():
		var dir_encontrada := ""
		for dir_k in ["N", "S", "L", "O"]:
			var cel_k := Vector2i(mapa.pedestal_cardeais.get(dir_k, Vector2i(-99, -99)))
			if cel_k == RunState.posicao or cel_k == frente:
				dir_encontrada = dir_k
				alvo = cel_k
				break
		if dir_encontrada != "":
			RunState.giz_usos -= 1
			RunState.marcas[alvo] = RunState.giz_estilo
			cave_view.adicionar_marca(alvo, RunState.giz_estilo)
			if not RunState.pedestal_ordem_giz.has(dir_encontrada):
				RunState.pedestal_ordem_giz.append(dir_encontrada)
			cave_view.atualizar_runas_pedestal(RunState.pedestal_ordem_giz)
			AudioManager.tocar("giz", -5.0, 0.08)
			hud.registrar_evento("Runa cardeal [%s] inscrita no Pedestal! Sequência atual: %s (%d/4)." % [
				dir_encontrada, " → ".join(RunState.pedestal_ordem_giz), RunState.pedestal_ordem_giz.size()
			])
			_flutuar("Runa %s (%d/4)" % [dir_encontrada, RunState.pedestal_ordem_giz.size()], Color(0.84, 0.56, 1.0))
			hud.atualizar(RunState)
			return

	RunState.giz_usos -= 1
	RunState.marcas[alvo] = RunState.giz_estilo
	cave_view.adicionar_marca(alvo, RunState.giz_estilo)
	AudioManager.tocar("giz", -5.0, 0.08)
	hud.registrar_evento("Você marcou a rocha com giz.")
	if _tutorial != null:
		_tutorial.notificar_acao("caverna_giz")
	hud.atualizar(RunState)


func _alternar_minimapa() -> void:
	var mapas := _mapas_na_mochila()
	if RunState.eh_patrulheiro():
		if mapas.is_empty():
			hud.alternar_minimapa()
			hud.atualizar(RunState)
			return
		if RunState.mapa_ativo.is_empty():
			RunState.mapa_ativo = mapas[0]
		var est := hud.estado_minimapa()
		if not RunState.usar_pergaminho_patrulheiro:
			if est == 0:
				hud.definir_estado_minimapa(1)
			elif est == 1:
				RunState.usar_pergaminho_patrulheiro = true
				hud.definir_estado_minimapa(0)
				_checar_dreno_louco(RunState.mapa_ativo)
				_verificar_contradicoes_mapa()
				hud.registrar_evento("Consultando pergaminho: %s (seu mapa real permanece intacto)." % String(RunState.mapa_ativo.get("nome_exibicao", "Pergaminho")))
			else:
				hud.definir_estado_minimapa(0)
		else:
			if est == 0:
				hud.definir_estado_minimapa(1)
			else:
				RunState.usar_pergaminho_patrulheiro = false
				hud.definir_estado_minimapa(2)
				hud.registrar_evento("Pergaminho guardado. Pressione M para reabrir o Mapa de Giz.")
		hud.atualizar(RunState)
		return

	if mapas.is_empty():
		hud.registrar_evento("Sem mapa: encontre um pergaminho na caverna (só um Patrulheiro começa com mapa).")
		return
	if RunState.mapa_ativo.is_empty() or not mapas.has(RunState.mapa_ativo):
		_equipar_mapa_cadaver(mapas[0], true)
		return
	var est_np := hud.estado_minimapa()
	if est_np == 0:
		hud.definir_estado_minimapa(1)
	elif est_np == 1:
		var idx := mapas.find(RunState.mapa_ativo)
		if mapas.size() > 1 and idx >= 0 and idx + 1 < mapas.size():
			_equipar_mapa_cadaver(mapas[idx + 1], true)
			return
		hud.definir_estado_minimapa(2)
	else:
		_equipar_mapa_cadaver(mapas[0], true)
		return
	hud.atualizar(RunState)


# ---------------------------------------------------------------- sanidade, POIs e mapas de cadáver

func _processar_sanidade_turno() -> void:
	if RunState.survival == null or RunState.player == null or mapa == null:
		return
	var faixa := RunState.survival.faixa_sanidade()
	if faixa == 1:
		if _rng.randf() < 0.28:
			hud.registrar_evento(String(SUSSURROS_PARANOIA[_rng.randi_range(0, SUSSURROS_PARANOIA.size() - 1)]))
	elif faixa >= 2:
		# Limpa vultos muito distantes para manter ilusões frescas na borda da visão
		var mantidos: Array[Vector2i] = []
		for c_v in RunState.vultos_falsos:
			if maxi(absi(c_v.x - RunState.posicao.x), absi(c_v.y - RunState.posicao.y)) <= 10:
				mantidos.append(c_v)
		RunState.vultos_falsos = mantidos
		var chance_vulto := 0.55 if faixa >= 3 else 0.25
		var limite_vultos := 3 if faixa >= 3 else 2
		if RunState.vultos_falsos.size() < limite_vultos and _rng.randf() < chance_vulto:
			_spawnar_vulto_falso()
		if faixa >= 3:
			var corr := RunState.player.adicionar_corrupcao_fe(3)
			for msg in corr.get("mensagens", []):
				hud.registrar_evento(String(msg))


func _spawnar_vulto_falso() -> void:
	if mapa == null or RunState.nevoa == null:
		return
	var raio := maxi(3, int(ceilf(RunState.raio_visao())))
	var candidatos: Array[Vector2i] = []
	for dy in range(-raio, raio + 1):
		for dx in range(-raio, raio + 1):
			var dist := maxi(absi(dx), absi(dy))
			if dist < 3 or dist > raio:
				continue
			var c := RunState.posicao + Vector2i(dx, dy)
			if not mapa.eh_andavel(c) or not RunState.nevoa.visivel_em(c):
				continue
			if RunState.combate != null and RunState.combate.inimigo_em(c) != null:
				continue
			if RunState.vultos_falsos.has(c):
				continue
			candidatos.append(c)
	if candidatos.is_empty():
		return
	var escolhido: Vector2i = candidatos[_rng.randi_range(0, candidatos.size() - 1)]
	RunState.vultos_falsos.append(escolhido)


func _verificar_vultos_falsos() -> void:
	if RunState.vultos_falsos.is_empty() or RunState.survival == null:
		return
	var restantes: Array[Vector2i] = []
	var dissipou := false
	for c_v in RunState.vultos_falsos:
		var dist := maxi(absi(c_v.x - RunState.posicao.x), absi(c_v.y - RunState.posicao.y))
		if dist <= 2:
			dissipou = true
		else:
			restantes.append(c_v)
	if dissipou:
		RunState.vultos_falsos = restantes
		RunState.survival.sanidade = maxf(0.0, RunState.survival.sanidade - 3.0)
		_acionar_freio_movimento()
		_flutuar("Ilusão! -3 San", Color(0.76, 0.44, 0.92))
		hud.registrar_evento("Não havia nada ali... sua mente está pregando peças. (-3 Sanidade)")


func _poi_adjacente() -> Dictionary:
	if RunState.pois.is_empty():
		return {}
	var c := RunState.posicao
	for poi in RunState.pois:
		var cel: Vector2i = poi.get("celula", Vector2i(-1, -1))
		if not _perto(c, cel):
			continue
		var tipo := String(poi.get("tipo", ""))
		if tipo == "cadaver" or tipo == "esqueleto_aventureiro":
			if not bool(poi.get("usado", false)) or not Array(poi.get("itens", [])).is_empty():
				return poi
		elif tipo == "acampamento" or tipo == "fogueira_floresta":
			var fog_c := RunState.fogueira_em(cel)
			if fog_c.is_empty() or not bool(fog_c.get("acesa", false)):
				return poi
		elif tipo == "pedestal":
			return poi
		elif not bool(poi.get("usado", false)):
			return poi
	return {}


func _perto_acampamento() -> bool:
	for poi in RunState.pois:
		var t_ac := String(poi.get("tipo", ""))
		if t_ac != "acampamento" and t_ac != "fogueira_floresta":
			continue
		var cel: Vector2i = poi.get("celula", Vector2i(-1, -1))
		if maxi(absi(cel.x - RunState.posicao.x), absi(cel.y - RunState.posicao.y)) <= 2:
			return true
	return false


func _interagir_poi(poi: Dictionary) -> void:
	if poi.is_empty() or _bloqueado():
		return
	var tipo := String(poi.get("tipo", ""))
	match tipo:
		"pedestal":
			_abrir_modal_pedestal()
			return
		"fogueira_floresta":
			if not bool(poi.get("usado", false)):
				poi["usado"] = true
				var sup_f := String(poi.get("suprimento", "oleo_tocha"))
				if sup_f == "giz":
					RunState.giz_usos += 4
					hud.registrar_evento("Fogueira da Clareira: você recolhe +4 usos de Giz e prepara o acampamento.")
				else:
					RunState.player.inventario.adicionar("oleo_tocha", 1)
					RunState.player.atualizar_peso()
					hud.registrar_evento("Fogueira da Clareira: você encontra +1 Óleo de Tocha junto às pedras.")
			_iniciar_montar_fogueira(poi)
			return
		"carcaca_wyvern":
			if bool(poi.get("usado", false)):
				return
			poi["usado"] = true
			var qtd_c := int(poi.get("qtd_carne", 1))
			var ent_c := FoodDB.criar_entrada("carne_fresca", "Media", qtd_c)
			RunState.player.inventario.adicionar_entrada(ent_c)
			if _rng.randf() < 0.55:
				RunState.player.inventario.adicionar("pedra_magica", 1)
			RunState.player.atualizar_peso()
			AudioManager.tocar_moedas()
			hud.registrar_evento("Carcaça do Wyvern vasculhada: +%d Carne Fresca coletada!" % qtd_c)
			_flutuar("+%d Carne Fresca" % qtd_c, Color(0.96, 0.54, 0.42))
			if _rng.randf() < float(poi.get("chance_emboscada", 0.42)):
				var cel_emb := _celula_livre_proxima(RunState.posicao, 2)
				var pred := FlorestaDB.criar_emboscada(cel_emb, RunState.escala_inimigos(), RunState.eh_noite_floresta(), _rng)
				RunState.combate.inimigos.append(pred)
				inimigos.adicionar_inimigo(pred)
				hud.registrar_evento("⚠ O cheiro de carne fresca atrai um %s das árvores!" % pred.nome)
				_atualizar_tudo()
				_iniciar_batalha(pred, false)
				return
			_atualizar_tudo()
			return
		"fonte_descanso":
			if bool(poi.get("usado", false)):
				return
			poi["usado"] = true
			var ef_f := String(poi.get("efeito_fonte", "hp"))
			for m in RunState.party_vivos():
				if m == null:
					continue
				var sm_f := RunState.survival_de(m)
				if ef_f == "hp":
					m.hp_atual = minf(m.hp_maximo(), m.hp_atual + roundf(m.hp_maximo() * 0.45))
				elif ef_f == "estamina":
					m.estamina_atual = m.estamina_maxima()
					if sm_f != null:
						sm_f.cansaco = maxf(0.0, sm_f.cansaco - 35.0)
				else:
					if sm_f != null:
						sm_f.sanidade = minf(100.0, sm_f.sanidade + 40.0)
			AudioManager.tocar_pocao()
			var desc_ef := "Vida (+45%)" if ef_f == "hp" else ("Estamina (100% e -35% Cansaço)" if ef_f == "estamina" else "Sanidade (+40)")
			hud.registrar_evento("Fonte de Descanso: águas cristalinas restauram %s de todo o grupo! (Uso único)" % desc_ef)
			_flutuar("Fonte: " + desc_ef, Color(0.42, 0.92, 0.98))
			_atualizar_tudo()
			return
		"cadaver", "esqueleto_aventureiro":
			if not bool(poi.get("nota_lida", false)):
				poi["nota_lida"] = true
				hud.registrar_evento(String(poi.get("nota", "")))
			var ouro_b := int(poi.get("ouro_bonus", 0))
			if ouro_b > 0:
				poi["ouro_bonus"] = 0
				var partilha := RunState.distribuir_saque_ouro(ouro_b)
				var cota_prot := int(partilha.get("ouro_protagonista", ouro_b))
				var cota_ali := int(partilha.get("ouro_aliados", 0))
				AudioManager.tocar_moedas()
				if cota_ali > 0:
					hud.registrar_evento("Saque de %d Ouro dividido por Poder Total: +%d Gold para você e +%d Gold para os aliados." % [ouro_b, cota_prot, cota_ali])
				else:
					hud.registrar_evento("Você encontra +%d Ouro na bolsa do aventureiro caído." % ouro_b)
			var giz_b := int(poi.get("giz_bonus", 0))
			if giz_b > 0:
				poi["giz_bonus"] = 0
				RunState.giz_usos += giz_b
				hud.registrar_evento("Você recupera +%d usos de giz dos bolsos do explorador." % giz_b)
			var itens_cad: Array = poi.get("itens", [])
			if itens_cad.is_empty():
				poi["usado"] = true
				hud.registrar_evento("Não há mais nada útil junto aos restos.")
				_atualizar_tudo()
				return
			_cadaver_aberto = poi
			var orig_nome := "Esqueleto de Aventureiro" if tipo == "esqueleto_aventureiro" else "Cadáver de Explorador"
			_saque_painel.abrir(RunState, {"celula": poi["celula"], "origem": orig_nome, "itens": itens_cad})
			_atualizar_prompt()
		"altar":
			var ganho_san := 18 if RunState.classe_id == "sacerdote" else 10
			var opcoes := [
				{
					"acao": "altar_rezar",
					"rotulo": "Rezar / Purificar (1 turno)  —  +%d Sanidade" % ganho_san,
					"dica": "Dedica 1 turno para limpar a mente diante do altar profanado.",
					"destaque": true,
				},
				{
					"acao": "altar_profanar",
					"rotulo": "Profanar / Vasculhar  —  Recolher relíquia (-12 Sanidade)",
					"dica": "Arranca oferendas escondidas sob a pedra manchada.",
					"perigo": true,
				},
				{"acao": "fechar", "rotulo": "Afastar-se"},
			]
			_poi_modal.abrir(poi, "ALTAR PROFANADO", "Um altar de pedra manchado por rituais antigos emana um silêncio pesado.", opcoes)
			_atualizar_prompt()
		"cogumelo":
			var p: PlayerCharacter = RunState.player
			var sabe: bool = RunState.eh_patrulheiro() or p.atributo_efetivo("PER") >= 7
			var subtipo := String(poi.get("subtipo_cogumelo", "comestivel"))
			var qtd := int(poi.get("quantidade", 1))
			var desc := "Cogumelos pálidos crescem nas frestas úmidas da caverna. Sem olhar treinado, é impossível saber se são seguros."
			if sabe:
				var nome_real := String(PoiDB.NOMES_COGUMELO.get(subtipo, "Cogumelo"))
				var efeito_txt := "Comestível e seguro."
				if subtipo == "alucinogeno":
					efeito_txt = "PERIGO: Alucinógeno (-15 Sanidade ao comer)."
				elif subtipo == "venenoso":
					efeito_txt = "PERIGO: Venenoso (causa Infecção ao comer)."
				desc = "Seu olhar identifica a colônia antes da coleta: %s (x%d).\n%s" % [nome_real, qtd, efeito_txt]
			var opcoes_cog := [
				{
					"acao": "cogumelo_coletar",
					"rotulo": "Coletar (x%d)" % qtd,
					"destaque": not sabe or subtipo == "comestivel",
					"perigo": sabe and subtipo != "comestivel",
				},
				{"acao": "fechar", "rotulo": "Afastar-se"},
			]
			_poi_modal.abrir(poi, "COLÔNIA DE COGUMELOS", desc, opcoes_cog)
			_atualizar_prompt()
		"acampamento":
			if bool(poi.get("usado", false)):
				_iniciar_montar_fogueira(poi)
				return
			poi["usado"] = true
			var sup := String(poi.get("suprimento", "oleo_tocha"))
			if sup == "oleo_tocha":
				RunState.player.inventario.adicionar("oleo_tocha", 1)
				RunState.player.atualizar_peso()
				hud.registrar_evento("Acampamento Abandonado: você recolhe 1 Óleo de Tocha junto às cinzas frias.")
			else:
				RunState.giz_usos += 6
				hud.registrar_evento("Acampamento Abandonado: você encontra +6 usos de Giz junto às marcas antigas.")
			hud.registrar_evento("Pressione E ou F aqui para acender uma Fogueira (metade do custo e o dobro de duração). Dormir (R) a ≤2m é seguro.")
			_atualizar_tudo()


func _poi_escolha_feita(poi: Dictionary, acao: String) -> void:
	if poi.is_empty():
		return
	var p: PlayerCharacter = RunState.player
	match acao:
		"altar_rezar":
			poi["usado"] = true
			if RunState.classe_id == "sacerdote":
				RunState.survival.sanidade = minf(100.0, RunState.survival.sanidade + 18.0)
				p.reduzir_corrupcao_fe(10)
				hud.registrar_evento("Você purifica o altar com uma prece firme (+18 Sanidade). Um peso deixa seus ombros.")
				_flutuar("+18 Sanidade", Color(0.55, 0.85, 0.82))
			else:
				RunState.survival.sanidade = minf(100.0, RunState.survival.sanidade + 10.0)
				hud.registrar_evento("Você reza em silêncio e acalma o espírito (+10 Sanidade).")
				_flutuar("+10 Sanidade", Color(0.55, 0.85, 0.82))
			_atualizar_tudo()
			_encerrar_turno(true)
			return
		"altar_profanar":
			poi["usado"] = true
			RunState.survival.sanidade = maxf(0.0, RunState.survival.sanidade - 12.0)
			var premio := "pedra_magica" if _rng.randf() < 0.70 else "amuleto_escuro"
			if premio == "pedra_magica":
				p.inventario.adicionar("pedra_magica", 1)
			else:
				p.inventario.adicionar_entrada(ItemDB.criar_equipamento_com_durabilidade("amuleto_escuro", 1.0))
			p.atualizar_peso()
			hud.registrar_evento("Você vasculha o altar profanado e recolhe %s (-12 Sanidade)." % ItemDB.nome(premio))
			_flutuar("-12 Sanidade", Color(0.86, 0.36, 0.56))
			var corr := p.adicionar_corrupcao_fe(22)
			for msg in corr.get("mensagens", []):
				hud.registrar_evento(String(msg))
		"cogumelo_coletar":
			poi["usado"] = true
			var subtipo := String(poi.get("subtipo_cogumelo", "comestivel"))
			var qtd := int(poi.get("quantidade", 1))
			var revelado: bool = RunState.eh_patrulheiro() or p.atributo_efetivo("PER") >= 7
			for _i in qtd:
				var entrada := FoodDB.criar_entrada("cogumelo_caverna", "Pequena", 1)
				entrada["efeito_cogumelo"] = subtipo
				entrada["cogumelo_revelado"] = revelado
				p.inventario.adicionar_entrada(entrada)
			p.atualizar_peso()
			var nome_cog := String(PoiDB.NOMES_COGUMELO.get(subtipo, "Cogumelo da Caverna")) if revelado else "Cogumelo da Caverna"
			hud.registrar_evento("Você coleta %dx %s." % [qtd, nome_cog])
		"fogueira_oleo":
			_acender_fogueira(Vector2i(poi.get("celula", RunState.posicao)), bool(poi.get("em_acampamento", false)), "oleo")
			return
		"fogueira_tocha":
			_acender_fogueira(Vector2i(poi.get("celula", RunState.posicao)), bool(poi.get("em_acampamento", false)), "tocha")
			return
		"acampar_fogueira":
			var fog_adj := RunState.fogueira_acesa_adjacente(RunState.posicao)
			if not fog_adj.is_empty():
				_abrir_fogueira()
			else:
				_iniciar_montar_fogueira()
			return
		"acampar_dormir":
			_dormir()
			return
	_atualizar_tudo()


func _ao_acao_hotbar(acao_id: String) -> void:
	if _bloqueado():
		return
	match acao_id:
		"pocao":
			_beber_pocao()
		"giz":
			_marcar_giz(false)
		"acampar":
			_abrir_menu_acampar()
		"menu":
			if ficha.visible:
				ficha.fechar()
			inventario_tela.abrir(RunState, "equipamento")
			if _tutorial != null:
				_tutorial.notificar_acao("caverna_menu")
			_atualizar_prompt()
		"guia":
			if ficha.visible:
				ficha.fechar()
			inventario_tela.abrir(RunState, "guia")
			_atualizar_prompt()
		"encerrar_turno":
			_encerrar_turno(true)


func _abrir_menu_acampar() -> void:
	if _bloqueado() or _poi_modal == null:
		return
	AudioManager.play_sfx("fogueira", true, -4.0)
	if _tutorial != null:
		_tutorial.notificar_acao("caverna_acampar")
	var fog_adj := RunState.fogueira_acesa_adjacente(RunState.posicao)
	var rot_fog := "Usar Fogueira Acesa (Assar / Apagar)" if not fog_adj.is_empty() else "Acender Fogueira (Óleo ou Tocha)"
	var desc := "Escolha como preparar seu acampamento neste ponto do labirinto:\n• Fogueira: aquece o grupo, ilumina túneis e permite assar carne com segurança.\n• Descansar / Dormir: recupera cansaço e vigor (6 horas)."
	var opcoes: Array[Dictionary] = [
		{"acao": "acampar_fogueira", "rotulo": rot_fog, "destaque": true},
		{"acao": "acampar_dormir", "rotulo": "Descansar / Dormir (6h)"},
		{"acao": "fechar", "rotulo": "Cancelar"},
	]
	_poi_modal.abrir({"tipo": "menu_acampar"}, "ACAMPAR & DESCANSAR [F]", desc, opcoes)
	_atualizar_prompt()


# ---------------------------------------------------------------- fogueira, preparo e cheiro

func _acampamento_adjacente() -> Dictionary:
	for poi in RunState.pois:
		if String(poi.get("tipo", "")) == "acampamento":
			if _perto(RunState.posicao, Vector2i(poi.get("celula", Vector2i(-1, -1)))):
				return poi
	return {}


func _tem_inimigo_visivel_perto(distancia_exclusiva: int) -> bool:
	if RunState.combate == null or RunState.nevoa == null:
		return false
	for e in RunState.combate.vivos():
		if not RunState.nevoa.visivel_em(e.celula):
			continue
		var d := maxi(absi(e.celula.x - RunState.posicao.x), absi(e.celula.y - RunState.posicao.y))
		if d < distancia_exclusiva:
			return true
	return false


func _celula_para_fogueira(poi_acamp: Dictionary) -> Vector2i:
	if not poi_acamp.is_empty():
		return Vector2i(poi_acamp.get("celula", RunState.posicao))
	var c := RunState.posicao
	if c != mapa.portal_azul and c != mapa.portal_vermelho and c != mapa.celula_fenda:
		return c
	for dir in Caverna.DIRS:
		var cand := c + dir
		if mapa.eh_andavel(cand) and RunState.combate.inimigo_em(cand) == null:
			return cand
	return c


func _iniciar_montar_fogueira(poi_acamp := {}) -> void:
	if _bloqueado() or mapa == null:
		return
	var fog_adj := RunState.fogueira_acesa_adjacente(RunState.posicao)
	if not fog_adj.is_empty():
		_abrir_fogueira()
		return
	if RunState.player.em_combate or batalha.visible:
		hud.registrar_evento("Você não pode acender uma fogueira durante o combate!")
		return
	if _tem_inimigo_visivel_perto(4):
		hud.registrar_evento("Há inimigos visíveis a menos de 4 metros — impossível acender uma fogueira agora!")
		return
	if poi_acamp.is_empty():
		poi_acamp = _acampamento_adjacente()
	var em_acamp := not poi_acamp.is_empty()
	var celula := _celula_para_fogueira(poi_acamp)
	var qtd_oleo := RunState.player.inventario.contar("oleo_tocha")
	var custo_tocha := 20.0 if em_acamp else 40.0
	var tem_tocha := RunState.survival.tocha >= custo_tocha
	if qtd_oleo <= 0 and not tem_tocha:
		hud.registrar_evento("Recursos insuficientes para fogueira: exige 1 Óleo de Tocha ou %.0f%% de carga na Tocha." % custo_tocha)
		return

	var dur_t := 12 if em_acamp else 6
	var dur_h := 6 if em_acamp else 3
	var desc := "Acender uma fogueira gasta 1 turno (30 min), ilumina um raio de 8m e dura %d turnos (%dh).\n" % [dur_t, dur_h]
	if em_acamp:
		desc += "Bônus do Acampamento Abandonado: metade do custo e o dobro de duração (12 turnos / 6h)!\n"
	desc += "Atenção: o clarão pode atrair inimigos a até 14m."

	var opcoes: Array = []
	if qtd_oleo > 0:
		var rot_oleo := "Acender com Óleo de Tocha (Acampamento: +18%% Tocha sobra · 1 turno)" if em_acamp else "Acender com 1 Óleo de Tocha (1 turno)"
		opcoes.append({"acao": "fogueira_oleo", "rotulo": rot_oleo, "destaque": true})
	if tem_tocha:
		var rot_tocha := "Acender gastando %.0f%% da carga da Tocha (1 turno)" % custo_tocha
		opcoes.append({"acao": "fogueira_tocha", "rotulo": rot_tocha, "destaque": qtd_oleo <= 0})
	opcoes.append({"acao": "fechar", "rotulo": "Cancelar"})

	var payload := {"tipo": "montar_fogueira", "celula": celula, "em_acampamento": em_acamp}
	var titulo := "ACENDER FOGUEIRA (ACAMPAMENTO)" if em_acamp else "ACENDER FOGUEIRA"
	_poi_modal.abrir(payload, titulo, desc, opcoes)
	_atualizar_prompt()


func _acender_fogueira(celula: Vector2i, em_acampamento: bool, metodo: String) -> void:
	var p: PlayerCharacter = RunState.player
	var custo_tocha := 20.0 if em_acampamento else 40.0
	if metodo == "oleo":
		if not p.inventario.remover("oleo_tocha", 1):
			hud.registrar_evento("Você não tem Óleo de Tocha disponível.")
			return
		if em_acampamento:
			RunState.survival.tocha = minf(100.0, RunState.survival.tocha + 18.0)
		p.atualizar_peso()
	else:
		if RunState.survival.tocha < custo_tocha:
			hud.registrar_evento("Carga insuficiente na Tocha (exige %.0f%%)." % custo_tocha)
			return
		RunState.survival.tocha = maxf(0.0, RunState.survival.tocha - custo_tocha)

	var dur := 12 if em_acampamento else 6
	var existente := RunState.fogueira_em(celula)
	if not existente.is_empty():
		existente["turnos_restantes"] = dur
		existente["duracao_max"] = dur
		existente["em_acampamento"] = em_acampamento
		existente["acesa"] = true
	else:
		RunState.fogueiras.append({
			"celula": celula,
			"turnos_restantes": dur,
			"duracao_max": dur,
			"em_acampamento": em_acampamento,
			"acesa": true,
		})
	var horas_dur := 6 if em_acampamento else 3
	if RunState.expedition != null:
		RunState.expedition.reagrupar_em(RunState.posicao, mapa)
	hud.registrar_evento("Fogueira acesa (%d turnos / %dh, raio de luz 8m). Pressione E para assar ou apagar." % [dur, horas_dur])
	_flutuar("Fogueira acesa!", Color(1.0, 0.68, 0.28))
	_atualizar_tudo()
	_encerrar_turno(true)


func _abrir_fogueira() -> void:
	if _bloqueado() or _fogueira_modal == null:
		return
	var fog := RunState.fogueira_acesa_adjacente(RunState.posicao)
	if fog.is_empty():
		return
	_fogueira_modal.abrir(RunState, fog)
	_atualizar_prompt()


func _apagar_fogueira(fogueira: Dictionary) -> void:
	if fogueira.is_empty():
		return
	fogueira["acesa"] = false
	fogueira["turnos_restantes"] = 0
	var c := Vector2i(fogueira.get("celula", RunState.posicao))
	hud.registrar_evento("Você apaga a fogueira imediatamente (0 turnos). Restam brasas apagadas.")
	if RunState.tem_cheiro_ativo(c, 2):
		hud.registrar_evento("O cheiro de carne assada ainda permanece nos túneis...")
	_atualizar_tudo()


func _assar_item_fogueira(fogueira: Dictionary, entrada: Dictionary, usar_tempero: bool) -> void:
	if fogueira.is_empty() or not bool(fogueira.get("acesa", false)) or _ocupado:
		return
	var p: PlayerCharacter = RunState.player
	var tem_tempero := usar_tempero and p.inventario.contar("tempero_caro") > 0
	var alvo_assar: Dictionary = entrada.duplicate(true)
	Inventory.definir_quantidade(alvo_assar, 1)
	var res := FoodDB.assar_entrada(alvo_assar, tem_tempero)
	if not bool(res.get("ok", false)):
		hud.registrar_evento(String(res.get("texto", "Não foi possível assar.")))
		return
	if not p.inventario.remover_entrada(entrada, 1):
		hud.registrar_evento("Item não encontrado na mochila.")
		return
	p.inventario.adicionar_entrada(alvo_assar)
	if bool(res.get("tempero_usado", false)):
		p.inventario.remover("tempero_caro", 1)
	p.atualizar_peso()
	var cel := Vector2i(fogueira.get("celula", RunState.posicao))
	RunState.adicionar_cheiro(cel, 4)
	hud.registrar_evento(String(res.get("texto", "Item assado.")))
	hud.registrar_evento("O cheiro forte de carne assada se espalha pelos túneis... algo se move no escuro.")
	await _avancar_turno_de_fogueira()
	if _fogueira_modal != null and _fogueira_modal.visible:
		if _fim or batalha.visible or not bool(fogueira.get("acesa", false)):
			_fogueira_modal.fechar()
		else:
			_fogueira_modal.atualizar()


func _avancar_turno_de_fogueira() -> void:
	_ocupado = true
	var em_luz_fog := RunState.iluminado_por_fogueira(RunState.posicao)
	var em_luz_nat := RunState.iluminado_naturalmente(RunState.posicao)
	var perto_fog := not RunState.fogueira_acesa_perto(RunState.posicao, 2).is_empty()
	var eventos := RunState.survival.processar_turno(RunState.player, false, 0.0, true, em_luz_fog or em_luz_nat, perto_fog)
	RunState.clock.avancar(1)
	_avancar_tempo_orbes(1)
	RunState.player.inventario.envelhecer_comidas(1)
	RunState.metros_restantes = RunState.player.movimento_maximo_turno()
	var avisos := Combate.tick_ferimentos(RunState)
	for aviso in avisos:
		hud.registrar_evento(aviso)
	_processar_sanidade_turno()
	_processar_fogueiras_e_cheiros(1)
	var combate_iniciado: bool = await _turno_dos_inimigos()
	_atualizar_tudo()
	_reagir_eventos(eventos)
	if _verificar_fim():
		if _fogueira_modal != null:
			_fogueira_modal.fechar()
		return
	_verificar_cerbero()
	_ocupado = false
	if combate_iniciado and _fogueira_modal != null:
		_fogueira_modal.fechar()


func _processar_fogueiras_e_cheiros(turnos := 1) -> void:
	if turnos <= 0 or mapa == null or RunState.combate == null:
		return
	for _t in turnos:
		for fog in RunState.fogueiras:
			if not bool(fog.get("acesa", false)):
				continue
			var c := Vector2i(fog.get("celula", Vector2i.ZERO))
			RunState.combate.atrair_por_luz_fogueira(c, 14.0, mapa, _rng)
			fog["turnos_restantes"] = int(fog.get("turnos_restantes", 0)) - 1
			if int(fog["turnos_restantes"]) <= 0:
				fog["turnos_restantes"] = 0
				fog["acesa"] = false
				hud.registrar_evento("A fogueira se apaga, virando brasas apagadas.")
		var cheiros_vivos: Array[Dictionary] = []
		var avisou_cheiro := false
		for ch in RunState.cheiros:
			var rest := int(ch.get("turnos_restantes", 0))
			if rest <= 0:
				continue
			var c := Vector2i(ch.get("celula", Vector2i.ZERO))
			var atraidos := RunState.combate.atrair_por_cheiro(c, 20, mapa)
			if atraidos > 0 and not avisou_cheiro:
				avisou_cheiro = true
				hud.registrar_evento("O cheiro forte de carne assada se espalha pelos túneis... algo se move no escuro.")
			ch["turnos_restantes"] = rest - 1
			if int(ch["turnos_restantes"]) > 0:
				cheiros_vivos.append(ch)
		RunState.cheiros = cheiros_vivos


func _consumir_fogueiras_e_cheiros_no_sono(turnos: int) -> void:
	for fog in RunState.fogueiras:
		if not bool(fog.get("acesa", false)):
			continue
		var rest := int(fog.get("turnos_restantes", 0)) - turnos
		if rest <= 0:
			fog["turnos_restantes"] = 0
			fog["acesa"] = false
		else:
			fog["turnos_restantes"] = rest
	var cheiros_vivos: Array[Dictionary] = []
	for ch in RunState.cheiros:
		var rest := int(ch.get("turnos_restantes", 0)) - turnos
		if rest > 0:
			ch["turnos_restantes"] = rest
			cheiros_vivos.append(ch)
	RunState.cheiros = cheiros_vivos


func _verificar_inimigos_na_luz_fogueira() -> void:
	if RunState.combate == null or RunState.fogueiras.is_empty():
		_inimigos_na_luz_fogueira.clear()
		return
	var atuais: Array[Inimigo] = []
	for e in RunState.combate.vivos():
		if RunState.iluminado_por_fogueira(e.celula):
			atuais.append(e)
			if not _inimigos_na_luz_fogueira.has(e):
				_acionar_freio_movimento()
				hud.registrar_evento("Alerta! %s adentra o círculo iluminado da fogueira!" % e.nome)
	_inimigos_na_luz_fogueira = atuais


func _fogueira_modal_fechada() -> void:
	_atualizar_prompt()


func _poi_fechado() -> void:
	_atualizar_prompt()


func _mapas_na_mochila() -> Array:
	var lista: Array = []
	if RunState.player == null or RunState.player.inventario == null:
		return lista
	for e in RunState.player.inventario.mochila:
		if String(e.get("id", "")) == "mapa_cadaver":
			lista.append(e)
	return lista


func _ao_coletar_mapa_cadaver(entrada: Dictionary) -> void:
	if entrada.is_empty():
		return
	if RunState.mapa_ativo.is_empty():
		_equipar_mapa_cadaver(entrada, not RunState.eh_patrulheiro())


func _equipar_mapa_cadaver(entrada: Dictionary, exibir_agora := true) -> void:
	if entrada.is_empty():
		return
	RunState.mapa_ativo = entrada
	if RunState.eh_patrulheiro():
		if exibir_agora:
			RunState.usar_pergaminho_patrulheiro = true
	if exibir_agora:
		if hud.estado_minimapa() == 2:
			hud.definir_estado_minimapa(0)
		_checar_dreno_louco(entrada)
		_verificar_contradicoes_mapa()
		hud.registrar_evento("Pergaminho aberto no slot do mapa: %s (pressione M para alternar)." % String(entrada.get("nome_exibicao", "Pergaminho")))
	else:
		hud.registrar_evento("Pergaminho guardado (%s). Pressione M para alternar com seu Mapa de Giz." % String(entrada.get("nome_exibicao", "Pergaminho")))
	_atualizar_tudo()


func _checar_dreno_louco(entrada: Dictionary) -> void:
	if entrada.is_empty():
		return
	if String(entrada.get("tipo_mapa", "")) == "louco" and not bool(entrada.get("drenou_sanidade_louco", false)):
		entrada["drenou_sanidade_louco"] = true
		RunState.survival.sanidade = maxf(0.0, RunState.survival.sanidade - 5.0)
		_flutuar("-5 Sanidade", Color(0.76, 0.44, 0.92))
		hud.registrar_evento("Os rabiscos desconexos do pergaminho reviram sua mente... (-5 Sanidade)")


func _descartar_mapa_cadaver(entrada: Dictionary) -> void:
	if entrada.is_empty() or RunState.player == null:
		return
	var nome_m := String(entrada.get("nome_exibicao", "Pergaminho"))
	RunState.player.inventario.remover_entrada(entrada, 1)
	if RunState.mapa_ativo == entrada:
		RunState.mapa_ativo = {}
		RunState.usar_pergaminho_patrulheiro = false
	RunState.player.atualizar_peso()
	hud.registrar_evento("Você descarta %s." % nome_m)
	_atualizar_tudo()


func _verificar_contradicoes_mapa() -> void:
	if mapa == null or RunState.nevoa == null or RunState.mapa_ativo.is_empty():
		return
	if RunState.eh_patrulheiro() and not RunState.usar_pergaminho_patrulheiro:
		return
	var res := MapDB.verificar_contradicoes(RunState.mapa_ativo, mapa, RunState.nevoa, RunState.posicao, RunState.pois)
	if bool(res.get("nova_contradicao", false)):
		hud.registrar_evento(String(res.get("mensagem", "")))
		_flutuar("Mapa errado!", Color(0.95, 0.32, 0.28))


# ---------------------------------------------------------------- interface

func _flutuar(texto: String, cor: Color) -> void:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.add_theme_font_size_override("font_size", 13)
	rotulo.add_theme_color_override("font_color", cor)
	rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	rotulo.add_theme_constant_override("outline_size", 4)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.custom_minimum_size = Vector2(180, 0)
	rotulo.position = Vector2(-90, -38)
	rotulo.z_index = 20
	player_actor.add_child(rotulo)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(rotulo, "position:y", -66.0, 1.2).set_ease(Tween.EASE_OUT)
	tw.tween_property(rotulo, "modulate:a", 0.0, 1.0).set_delay(0.4)
	tw.set_parallel(false)
	tw.tween_interval(1.3)
	tw.tween_callback(rotulo.queue_free)


func _criar_banner(tema: Theme) -> void:
	var caixa := CenterContainer.new()
	caixa.name = "Banner"
	caixa.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	caixa.offset_top = 88
	caixa.offset_bottom = 190
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UILayer.add_child(caixa)

	_banner = PanelContainer.new()
	_banner.theme = tema
	_banner.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.030, 0.030, 0.038, 0.88), ThemeFactory.COR_BORDA))
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.visible = false
	caixa.add_child(_banner)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 2)
	_banner.add_child(col)

	_banner_titulo = ThemeFactory.titulo("", 17, ThemeFactory.COR_DESTAQUE, 3)
	_banner_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_banner_titulo)

	_banner_sub = ThemeFactory.rotulo("", 11, ThemeFactory.COR_TEXTO_FRACO)
	_banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_banner_sub)


func _mostrar_banner(titulo: String, subtitulo: String, duracao := 2.4) -> void:
	if _banner == null:
		return
	_banner_titulo.text = titulo
	_banner_sub.text = subtitulo
	_banner.visible = true
	_banner.modulate.a = 0.0
	if _banner_tween != null and _banner_tween.is_valid():
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.3)
	_banner_tween.tween_interval(duracao)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.5)
	_banner_tween.tween_callback(func(): _banner.visible = false)


func _criar_prompt(tema: Theme) -> void:
	var caixa := CenterContainer.new()
	caixa.name = "Prompt"
	caixa.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	caixa.offset_top = -188
	caixa.offset_bottom = -128
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$UILayer.add_child(caixa)

	_prompt = ThemeFactory.rotulo("", 14, ThemeFactory.COR_DESTAQUE)
	_prompt.theme = tema
	_prompt.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	_prompt.add_theme_constant_override("outline_size", 6)
	_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt.visible = false
	caixa.add_child(_prompt)


func _criar_descanso(tema: Theme) -> void:
	overlay_descanso.visible = false
	overlay_descanso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_descanso.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var fundo := ColorRect.new()
	fundo.color = Color(0.006, 0.006, 0.010, 0.985)
	fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_descanso.add_child(fundo)

	var centro := CenterContainer.new()
	centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay_descanso.add_child(centro)

	var col := VBoxContainer.new()
	col.theme = tema
	col.add_theme_constant_override("separation", 8)
	centro.add_child(col)

	var tit := ThemeFactory.titulo("VOCÊ DORME NO CHÃO", 22, ThemeFactory.COR_DESTAQUE, 5)
	tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(tit)
	var sub := ThemeFactory.rotulo("12 horas (24 turnos) passam na escuridão...", 13, ThemeFactory.COR_TEXTO_FRACO)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(sub)


func _criar_pausa(tema: Theme) -> void:
	_pausa = PauseMenu.new()
	_pausa.name = "Pausa"
	_pausa.z_index = 55
	_pausa.theme = tema
	_pausa.reiniciar.connect(_reiniciar)
	_pausa.voltar_menu.connect(_voltar_menu)
	_pausa.configuracao_alterada.connect(func():
		hud.registrar_evento("Configurações salvas (Auto-Ataque: %s · Auto-Comida: %s ≤%d%%)." % [
			"ON" if RunState.ataque_automatico else "OFF",
			"ON" if RunState.comida_automatica else "OFF",
			RunState.limiar_fome_auto,
		])
		_verificar_comida_automatica()
	)
	$UILayer.add_child(_pausa)


func _criar_saque(tema: Theme) -> void:
	_saque_painel = LootPanel.new()
	_saque_painel.name = "Saque"
	_saque_painel.z_index = 42
	_saque_painel.theme = tema
	_saque_painel.alterado.connect(func():
		RunState.aviso_sem_comida_auto_dado = false
		_atualizar_tudo()
	)
	_saque_painel.evento.connect(_registrar_evento_ui)
	_saque_painel.mapa_coletado.connect(_ao_coletar_mapa_cadaver)
	_saque_painel.fechado.connect(func():
		if not _cadaver_aberto.is_empty():
			if Array(_cadaver_aberto.get("itens", [])).is_empty():
				_cadaver_aberto["usado"] = true
			_cadaver_aberto = {}
		_atualizar_tudo()
		_verificar_comida_automatica()
	)
	$UILayer.add_child(_saque_painel)


func _criar_poi_modal(tema: Theme) -> void:
	_poi_modal = PoiModal.new()
	_poi_modal.name = "PoiModal"
	_poi_modal.z_index = 43
	_poi_modal.theme = tema
	_poi_modal.escolha_feita.connect(_poi_escolha_feita)
	_poi_modal.fechado.connect(_poi_fechado)
	$UILayer.add_child(_poi_modal)


func _criar_fogueira_modal(tema: Theme) -> void:
	_fogueira_modal = CampfireModal.new()
	_fogueira_modal.name = "FogueiraModal"
	_fogueira_modal.z_index = 44
	_fogueira_modal.theme = tema
	_fogueira_modal.assar_item.connect(_assar_item_fogueira)
	_fogueira_modal.apagar_fogueira.connect(_apagar_fogueira)
	_fogueira_modal.negociar_aliados.connect(_abrir_negociacao_fogueira)
	_fogueira_modal.fechado.connect(_fogueira_modal_fechada)
	$UILayer.add_child(_fogueira_modal)

	_negociacao_modal = NpcTradeModal.new()
	_negociacao_modal.name = "NegociacaoAliadosModal"
	_negociacao_modal.z_index = 46
	_negociacao_modal.theme = tema
	_negociacao_modal.negociacao_concluida.connect(func(res: Dictionary) -> void:
		hud.registrar_evento(String(res.get("texto", "Negociação concluída.")))
		_atualizar_tudo()
	)
	_negociacao_modal.fechado.connect(func() -> void:
		_atualizar_tudo()
		_atualizar_prompt()
	)
	$UILayer.add_child(_negociacao_modal)


func _abrir_negociacao_fogueira() -> void:
	if _negociacao_modal == null:
		return
	if _fogueira_modal != null and _fogueira_modal.visible:
		_fogueira_modal.fechar()
	_negociacao_modal.abrir(RunState)


func _reiniciar() -> void:
	if RunState.protagonista() != null and RunState.protagonista().esta_vivo() and RunState.party_pronta_da_cidade:
		get_tree().change_scene_to_file("res://scenes/city/city_hub.tscn")
	else:
		RunState.party_pronta_da_cidade = false
		get_tree().reload_current_scene()


func _voltar_menu() -> void:
	if RunState.motivo_fim == "":
		RunState.salvar_run()
	else:
		RunState.apagar_save_run()
	get_tree().change_scene_to_file(CENA_MENU)


func _sincronizar_party_mapa(animar := true) -> void:
	if player_actor != null:
		var prot: PlayerCharacter = RunState.protagonista()
		if prot != null:
			player_actor.definir_morto(not prot.esta_vivo())
			var mostrar_ind := RunState.party().size() > 1 or batalha.visible
			player_actor.definir_turno_ativo(mostrar_ind and RunState.player == prot)
	if party_field != null:
		party_field.sincronizar(RunState, animar)


func _selecionar_integrante_party(idx: int) -> void:
	if _bloqueado():
		return
	var grupo := RunState.party()
	if idx >= 0 and idx < grupo.size() and grupo[idx] != null and not grupo[idx].eh_protagonista:
		hud.registrar_evento("%s é controlado por IA e possui inventário autônomo." % grupo[idx].nome)
		return
	var escolhido := RunState.selecionar_integrante(0)
	if escolhido != null:
		_atualizar_tudo()


func debug_batalha(variantes := "comum,arqueiro,cacador") -> void:
	## Ferramenta temporaria de teste: monta uma batalha com as variantes pedidas.
	if RunState.player == null or batalha.visible or _fim:
		return
	if ficha.visible:
		ficha.fechar()
	inventario_tela.visible = false
	essencia_painel.visible = false
	var escala := GoblinDB.escala_de(RunState.dificuldade_id)
	var deslocamentos := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, -1), Vector2i(-1, -1)]
	var lista: Array[Inimigo] = []
	var i := 0
	for bruto in String(variantes).split(","):
		var id := bruto.strip_edges()
		if id == "":
			continue
		var e: Inimigo
		if id == "cerbero":
			e = CerberoDB.criar(escala)
		else:
			e = GoblinDB.criar(id, escala)
		e.celula = RunState.posicao + Vector2i(deslocamentos[i % deslocamentos.size()])
		RunState.combate.inimigos.append(e)
		inimigos.adicionar_inimigo(e)
		lista.append(e)
		i += 1
	if lista.is_empty():
		return
	_iniciar_batalha(lista[0], true)


func debug_essencia(id := "hobgoblin", qtd := "1") -> void:
	## Ferramenta temporaria de teste: absorve essencias direto nos slots.
	if RunState.player == null:
		return
	for _i in int(qtd):
		var r: Dictionary = RunState.player.absorver_essencia(id)
		hud.registrar_evento(String(r.get("texto", "")))
		if not bool(r.get("ok", false)):
			break
	RunState.player.atualizar_peso()
	_atualizar_tudo()


func debug_orbe(id := "cacador") -> void:
	## Ferramenta temporaria de teste: deixa uma essencia flutuando no chao do jogador.
	if RunState.player == null:
		return
	var orbe := RunState.adicionar_orbe(id, RunState.posicao)
	if itens != null:
		itens.sincronizar(RunState)
	_atualizar_tudo()
	hud.registrar_evento("Uma essencia flutua aqui (%s)." % String(orbe.get("nome", id)))


func debug_morte_cerbero() -> void:
	## Ferramenta temporaria de teste: exercita a recompensa real do Cerbero.
	if RunState.player == null:
		return
	var e := CerberoDB.criar(GoblinDB.escala_de(RunState.dificuldade_id))
	e.celula = RunState.posicao + Vector2i(2, 0)
	RunState.combate.inimigos.append(e)
	inimigos.adicionar_inimigo(e)
	e.vivo = false
	_registrar_morte_batalha(e)
	_atualizar_tudo()


func debug_dia7() -> void:
	## Ferramenta temporaria de teste: marca as 5 mutacoes e pula para o Dia 7.
	if RunState.player == null:
		return
	for v in ["comum", "arqueiro", "cacador", "xama", "hobgoblin"]:
		RunState.player.bestiario_abatidos[v] = maxi(1, int(RunState.player.bestiario_abatidos.get(v, 0)))
	RunState.clock.turno = 6 * Consts.TURNOS_POR_DIA + 4
	_verificar_cerbero()
	_atualizar_tudo()


func debug_estado() -> Dictionary:
	## Ferramenta temporaria de teste: devolve o estado chave para inspecao.
	var p: PlayerCharacter = RunState.player
	if p == null:
		return {}
	return {
		"classe": p.classe_base,
		"caminho_anciao": p.nome_caminho_anciao(),
		"slots": p.essencias_slots_max,
		"essencias": p.essencias.duplicate(),
		"nivel": p.nivel,
		"xp": p.xp,
		"dia": RunState.clock.dia(),
		"relogio": RunState.clock.texto_relogio(),
		"mochila": p.inventario.mochila.duplicate(true),
		"peso": p.peso_atual,
		"chave_fenda": p.possui_chave_fenda,
		"cerbero": RunState.cerbero_invocado,
		"cerbero_morto": RunState.cerbero_morto,
		"wyvern_invocado": RunState.wyvern_invocado,
		"wyvern_morto": RunState.wyvern_morto,
		"bestiario": p.bestiario_abatidos.duplicate(),
	}


# ---------------------------------------------------------------- Andar 2: Ciclo Dia/Neblina/Noite, Pedestal & Portais Livres

func _atualizar_ciclo_floresta(notificar_transicao: bool = true) -> void:
	if mapa == null or mapa.bioma != "floresta":
		return
	var fase: Dictionary = RunState.fase_dia_floresta()
	var fid := String(fase.get("id", "dia"))
	if _canvas_modulate != null:
		_canvas_modulate.color = Color(fase.get("cor_modulate", Color.WHITE))
	if _neblina_rect != null:
		var c_neb := Color(0.76, 0.86, 0.92, float(fase.get("alfa_neblina", 0.0)))
		if fid == "crepusculo":
			c_neb = Color(0.76, 0.44, 0.56, float(fase.get("alfa_neblina", 0.10)))
		elif fid == "noite":
			c_neb = Color(0.08, 0.10, 0.22, float(fase.get("alfa_neblina", 0.06)))
		_neblina_rect.color = c_neb
	if notificar_transicao and RunState.fase_dia_atual != fid:
		var anterior := RunState.fase_dia_atual
		RunState.fase_dia_atual = fid
		if anterior != "":
			if fid == "crepusculo" and RunState.aviso_crepusculo_dia != RunState.clock.dia():
				RunState.aviso_crepusculo_dia = RunState.clock.dia()
				hud.registrar_evento("⚠ CREPÚSCULO (17:30): O sol cai sobre a Floresta Sombria. Prepare sua Tocha — predadores noturnos despertam às 18:30!")
				_mostrar_banner("CREPÚSCULO — A NOITE SE APROXIMA", "Tocha obrigatória após 18:30. Predadores noturnos estão acordando.", 3.2)
			elif fid == "noite":
				hud.registrar_evento("☾ NOITE (18:30): Breu absoluto na floresta. Predadores Lunares e Espectros vagam pelas clareiras!")
			elif fid == "dia":
				hud.registrar_evento("☀ DIA LIMPO (09:00): A neblina dissipou. Visibilidade plena e consumo da Tocha pausado.")
			elif fid == "neblina":
				hud.registrar_evento("☁ NEBLINA MATINAL (06:00): Claridade fria com névoa densa reduzindo a visão.")
	var agora_noite := RunState.eh_noite_floresta()
	if agora_noite != _era_noite_floresta:
		_era_noite_floresta = agora_noite
		_repovoar_ciclo_floresta(agora_noite)


func _repovoar_ciclo_floresta(eh_noite: bool) -> void:
	if mapa == null or RunState.combate == null:
		return
	# Mantém vivos próximos / chefe / alertados, e gera 4 novas criaturas do pool do horário atual em clareiras distantes
	var ocupadas := {RunState.posicao: true, mapa.pedestal: true}
	for e in RunState.combate.vivos():
		ocupadas[e.celula] = true
	var escala := GoblinDB.escala_de(RunState.dificuldade_id)
	for _i in 4:
		var c := FlorestaDB._celula_livre_floresta(mapa, ocupadas, _rng, 12.0)
		if c == Vector2i(-1, -1):
			continue
		var v := FlorestaDB.sortear_variante_horario(_rng, eh_noite)
		var novo := FlorestaDB.criar(v, escala)
		novo.celula = c
		RunState.combate.inimigos.append(novo)
		inimigos.adicionar_inimigo(novo)
		ocupadas[c] = true


func _celula_livre_proxima(origem: Vector2i, dist_alvo: int = 2) -> Vector2i:
	if mapa == null:
		return origem
	for r in range(1, maxi(3, dist_alvo + 2)):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c := origem + Vector2i(dx, dy)
				if not mapa.eh_andavel(c) or c == RunState.posicao:
					continue
				if RunState.combate != null and RunState.combate.inimigo_em(c) != null:
					continue
				return c
	return origem


func _abrir_modal_pedestal() -> void:
	if _pedestal_modal != null and is_instance_valid(_pedestal_modal):
		_pedestal_modal.queue_free()
	var root := Control.new()
	root.name = "ModalPedestal"
	root.z_index = 62
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = _tema_ui
	$UILayer.add_child(root)
	_pedestal_modal = root

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.01, 0.01, 0.02, 0.78)
	root.add_child(bg)

	var cen := CenterContainer.new()
	cen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(cen)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(580, 0)
	painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.97))
	cen.add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	painel.add_child(col)

	col.add_child(ThemeFactory.titulo("PEDESTAL ANTIGO — ALTAR DO WYVERN", 16, Color(0.86, 0.60, 1.0), 3))
	var tem_boato := RunState.possui_boato("ritual_pedestal_floresta")
	var insc_txt := "Inscrição completa (Boato Raro da Taverna):  NORTE → SUL → LESTE → OESTE (N → S → L → O)." if tem_boato else "Inscrição gasta na pedra:  \"Primeiro o NORTE, depois o SUL... [trecho quebrado e ilegível]\""
	var l_insc := ThemeFactory.rotulo(insc_txt, 11, Color(0.82, 0.92, 0.80) if tem_boato else ThemeFactory.COR_TEXTO)
	l_insc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(l_insc)

	var seq_str := " → ".join(RunState.pedestal_ordem_giz) if not RunState.pedestal_ordem_giz.is_empty() else "(nenhuma runa inscrita — use Giz [X] nas células N, S, L, O ao redor)"
	var l_seq := ThemeFactory.rotulo("Runas de Giz inscritas (%d/4):  %s" % [RunState.pedestal_ordem_giz.size(), seq_str], 11, Color(0.88, 0.68, 1.0))
	l_seq.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(l_seq)

	var custo := RunState.custo_ritual_pedestal()
	var carnes_req := int(custo.get("carnes", 1))
	var carnes_disp := RunState.contar_carne_fresca_grupo()
	var pen_hp := roundi(float(custo.get("pct_hp", 0.0)) * 100.0)
	var pen_san := roundi(float(custo.get("pct_san", 0.0)) * 100.0)
	var txt_custo := "Horário atual (%s): %s\nOferenda exigida: %d Carne(s) Fresca(s) (você possui: %d)" % [
		RunState.clock.texto_relogio(), String(custo.get("faixa", "")), carnes_req, carnes_disp
	]
	if pen_hp > 0 or pen_san > 0:
		txt_custo += "\nSacrifício diurno do grupo: -%d%% HP (mín. 1 HP) · -%d%% Sanidade" % [pen_hp, pen_san]
	var l_custo := ThemeFactory.rotulo(txt_custo, 11, Color(0.98, 0.80, 0.40) if (pen_hp > 0 or pen_san > 0) else Color(0.62, 0.92, 0.72))
	l_custo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(l_custo)

	var botoes := HBoxContainer.new()
	botoes.add_theme_constant_override("separation", 8)
	col.add_child(botoes)

	var btn_ativar := Button.new()
	btn_ativar.name = "BtnAtivarRitual"
	btn_ativar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_ativar.custom_minimum_size = Vector2(0, 38)
	if RunState.wyvern_invocado:
		btn_ativar.text = "WYVERN JÁ DESPERTO NA CLAREIRA"
		btn_ativar.disabled = true
	else:
		btn_ativar.text = "Ativar Ritual (-%d Carne Fresca)" % carnes_req
		btn_ativar.disabled = RunState.pedestal_ordem_giz.size() < 4 or carnes_disp < carnes_req
	btn_ativar.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.22, 0.10, 0.30), Color(0.86, 0.56, 1.0)))
	btn_ativar.pressed.connect(func() -> void:
		_fechar_modal_pedestal()
		_executar_ritual_pedestal()
	)
	botoes.add_child(btn_ativar)

	var btn_limpar := Button.new()
	btn_limpar.name = "BtnLimparGizPedestal"
	btn_limpar.text = "Apagar Giz"
	btn_limpar.custom_minimum_size = Vector2(110, 38)
	btn_limpar.disabled = RunState.pedestal_ordem_giz.is_empty()
	btn_limpar.pressed.connect(func() -> void:
		_limpar_giz_pedestal()
		_fechar_modal_pedestal()
		_abrir_modal_pedestal()
	)
	botoes.add_child(btn_limpar)

	var btn_fechar := Button.new()
	btn_fechar.name = "BtnFecharPedestal"
	btn_fechar.text = "Fechar"
	btn_fechar.custom_minimum_size = Vector2(96, 38)
	btn_fechar.pressed.connect(_fechar_modal_pedestal)
	botoes.add_child(btn_fechar)
	_atualizar_prompt()


func _fechar_modal_pedestal() -> void:
	if _pedestal_modal != null and is_instance_valid(_pedestal_modal):
		_pedestal_modal.queue_free()
	_pedestal_modal = null
	_atualizar_prompt()


func _limpar_giz_pedestal() -> void:
	RunState.pedestal_ordem_giz.clear()
	if mapa != null:
		for k in mapa.pedestal_cardeais:
			RunState.marcas.erase(Vector2i(mapa.pedestal_cardeais[k]))
	if cave_view != null:
		cave_view.reconstruir_marcas(RunState.marcas)
		cave_view.atualizar_runas_pedestal(RunState.pedestal_ordem_giz)


func _executar_ritual_pedestal() -> void:
	if RunState.wyvern_invocado:
		return
	var ordem_correta: Array[String] = ["N", "S", "L", "O"]
	var acertou := RunState.pedestal_ordem_giz.size() == 4
	if acertou:
		for i in 4:
			if RunState.pedestal_ordem_giz[i] != ordem_correta[i]:
				acertou = false
				break
	if not acertou:
		RunState.consumir_carne_fresca_grupo(1)
		_limpar_giz_pedestal()
		AudioManager.play_sfx("dano", true, -2.0)
		_tremer(8.0)
		if _rng.randf() < 0.50:
			for m in RunState.party_vivos():
				var sm_e := RunState.survival_de(m)
				if sm_e != null:
					sm_e.sanidade = maxf(0.0, sm_e.sanidade - 15.0)
			hud.registrar_evento("✗ Ordem de giz incorreta! 1 Carne Fresca consumida, marcas apagadas e -15 Sanidade no grupo.")
			_mostrar_banner("RITUAL FALHOU", "As runas se apagam em chamas frias (-1 Carne, -15 Sanidade).", 3.0)
		else:
			var cel_amb := _celula_livre_proxima(mapa.pedestal, 2)
			var pred := FlorestaDB.criar_emboscada(cel_amb, RunState.escala_inimigos(), RunState.eh_noite_floresta(), _rng)
			RunState.combate.inimigos.append(pred)
			inimigos.adicionar_inimigo(pred)
			hud.registrar_evento("✗ Ordem de giz incorreta! 1 Carne Fresca perdida e um %s surge na clareira!" % pred.nome)
			_atualizar_tudo()
			_iniciar_batalha(pred, false)
			return
		_atualizar_tudo()
		return

	# Ordem correta (N -> S -> L -> O): cobra custo dinâmico por horário (nunca mata — HP mínimo 1.0)
	var custo := RunState.custo_ritual_pedestal()
	var carnes_req := int(custo.get("carnes", 1))
	if not RunState.consumir_carne_fresca_grupo(carnes_req):
		hud.registrar_evento("Carne Fresca insuficiente para completar o ritual (%d necessárias)." % carnes_req)
		return
	var pct_hp := float(custo.get("pct_hp", 0.0))
	var pct_san := float(custo.get("pct_san", 0.0))
	for m in RunState.party_vivos():
		if m == null:
			continue
		if pct_hp > 0.0:
			m.hp_atual = maxf(1.0, m.hp_atual - roundf(m.hp_maximo() * pct_hp))
		var sm_r := RunState.survival_de(m)
		if sm_r != null and pct_san > 0.0:
			sm_r.sanidade = maxf(0.0, sm_r.sanidade - 100.0 * pct_san)

	RunState.wyvern_invocado = true
	var cel_wyv := _celula_livre_proxima(mapa.pedestal, 2)
	var wyv := FlorestaDB.criar("wyvern_noturno", RunState.escala_inimigos())
	wyv.celula = cel_wyv
	wyv.alertado = true
	wyv.alerta_turnos = 20
	RunState.combate.inimigos.append(wyv)
	inimigos.adicionar_inimigo(wyv)
	AudioManager.play_sfx("mutilacao", false, -1.0)
	_tremer(12.0)
	hud.registrar_evento("✦ AS RUNAS N→S→L→O ARDEM! O WYVERN NOTURNO DESCE SOBRE A CLAREIRA!")
	_mostrar_banner("WYVERN NOTURNO INVOCADO!", "Corte as duas Asas para derrubá-lo e anular os 45% de mitigação de voo!", 4.0)
	_atualizar_tudo()


func _abrir_modal_portal(tipo: String) -> void:
	if _portal_modal != null and is_instance_valid(_portal_modal):
		_portal_modal.queue_free()
	var root := Control.new()
	root.name = "ModalPortalLivre"
	root.z_index = 62
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.theme = _tema_ui
	$UILayer.add_child(root)
	_portal_modal = root

	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.01, 0.01, 0.02, 0.78)
	root.add_child(bg)

	var cen := CenterContainer.new()
	cen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(cen)

	var painel := PanelContainer.new()
	painel.custom_minimum_size = Vector2(540, 0)
	painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.97))
	cen.add_child(painel)

	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	painel.add_child(col)

	var cor_tit := Color(0.42, 0.72, 1.0) if tipo == "azul" else Color(1.0, 0.44, 0.36)
	var nome_p := "PORTAL AZUL — TRAVESSIA LIVRE" if tipo == "azul" else "PORTAL VERMELHO — TRAVESSIA LIVRE"
	col.add_child(ThemeFactory.titulo(nome_p, 16, cor_tit, 3))
	var desc_p := ThemeFactory.rotulo(
		"Escolha livremente seu destino: farme no Andar 1, avance direto para a Floresta Sombria (Andar 2) ou retorne à Cidade com seu saque.",
		11, ThemeFactory.COR_TEXTO
	)
	desc_p.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(desc_p)

	var b_a1 := Button.new()
	b_a1.name = "BtnPortalAndar1"
	b_a1.text = "Andar 1 — Cavernas dos Goblins" + (" (Atual — Nova Caverna)" if RunState.andar == 1 else "")
	b_a1.custom_minimum_size = Vector2(0, 38)
	b_a1.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.10, 0.14, 0.22), Color(0.46, 0.72, 1.0)))
	b_a1.pressed.connect(func() -> void:
		_fechar_modal_portal()
		RunState.preparar_transicao_andar(1)
		get_tree().change_scene_to_file(CENA_ANDAR_1)
	)
	col.add_child(b_a1)

	var b_a2 := Button.new()
	b_a2.name = "BtnPortalAndar2"
	b_a2.text = "Andar 2 — Floresta Sombria" + (" (Atual — Nova Clareira)" if RunState.andar == 2 else " (Acesso Livre)")
	b_a2.custom_minimum_size = Vector2(0, 38)
	b_a2.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.08, 0.20, 0.12), Color(0.46, 0.88, 0.56)))
	b_a2.pressed.connect(func() -> void:
		_fechar_modal_portal()
		RunState.preparar_transicao_andar(2)
		get_tree().change_scene_to_file(CENA_ANDAR_2)
	)
	col.add_child(b_a2)

	var b_cid := Button.new()
	b_cid.name = "BtnPortalCidade"
	b_cid.text = "Retornar à Cidade — Refúgio" + (" ★ (Concluir Demo!)" if RunState.wyvern_morto and not RunState.demo_concluida_exibida else "")
	b_cid.custom_minimum_size = Vector2(0, 38)
	b_cid.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.20, 0.15, 0.06), ThemeFactory.COR_DESTAQUE))
	b_cid.pressed.connect(func() -> void:
		_fechar_modal_portal()
		RunState.sincronizar_fim_expedicao()
		get_tree().change_scene_to_file(CENA_CIDADE)
	)
	col.add_child(b_cid)

	var b_canc := Button.new()
	b_canc.name = "BtnCancelarPortal"
	b_canc.text = "Permanecer aqui"
	b_canc.custom_minimum_size = Vector2(0, 32)
	b_canc.pressed.connect(_fechar_modal_portal)
	col.add_child(b_canc)
	_atualizar_prompt()


func _fechar_modal_portal() -> void:
	if _portal_modal != null and is_instance_valid(_portal_modal):
		_portal_modal.queue_free()
	_portal_modal = null
	_portal_pendente = ""
	_atualizar_prompt()

extends Node2D
## Cena fixa da Caverna de Tutorial (sem geração procedural e sem contador de 7 dias).
## Ensina na prática usando os sistemas reais do jogo:
## 1. Movimentação na grade até a fogueira
## 2. Interação com fogueira e preparo de alimento (sobrevivência)
## 3. Combate tático por turnos (iniciativa, 1 ATACAR e mira anatômica)
## 4. Coleta e absorção da primeira Essência nos slots do personagem
## 5. Portal Azul de saída que conclui o tutorial e leva à Cidade (ou Menu em modo replay)

const CELULA_SPAWN := Vector2i(4, 6)
const CELULA_FOGUEIRA := Vector2i(12, 5)
const CELULA_GOBLIN := Vector2i(18, 6)
const CELULA_PORTAL := Vector2i(21, 6)

const ZOOM_CAMERA := 1.55
const REPETICAO_DELAY := 0.17
const REPETICAO_INTERVALO := 0.11

@onready var cave_view: CaveView = $World/CaveView
@onready var itens: ItensField = $World/Itens
@onready var player_actor: PlayerActor = $World/Player
@onready var inimigos: EnemyField = $World/Inimigos
@onready var camera: Camera2D = $World/Camera2D
@onready var hud: GameHUD = $UILayer/HUD
@onready var fogueira_modal: CampfireModal = $UILayer/FogueiraModal
@onready var essencia_painel: EssencePanel = $UILayer/Essencia
@onready var batalha: BattleOverlay = $UILayer/Batalha
@onready var fade: ColorRect = $UILayer/Fade
@onready var tutorial_overlay: TutorialOverlay = $TutorialOverlay

var mapa: Caverna
var _goblin: Inimigo
var _fogueira_dados: Dictionary = {}
var _batalha_estado: BattleState
var _rng := RandomNumberGenerator.new()

var _movendo := false
var _concluindo := false
var _dir_segurada := Vector2i.ZERO
var _tempo_segurada := 0.0
var _repetindo := false
var _prompt: Label = null
var _goblin_derrotado := false
var _alimento_assado := false
var _essencia_absorvida := false


func _ready() -> void:
	var tema := ThemeFactory.criar_tema()
	hud.theme = tema
	fogueira_modal.theme = tema
	essencia_painel.theme = tema
	batalha.theme = tema
	_criar_prompt(tema)

	_rng.seed = 2026
	_configurar_estado_tutorial()
	_construir_mapa_fixo()

	hud.definir_modo_tutorial(true)
	hud.configurar_minimapa(mapa, RunState)
	hud.definir_estado_minimapa(2) # minimapa recolhido para tela limpa
	hud.atualizar(RunState)
	hud.registrar_evento("Caverna de Treino: siga o guia passo a passo. O relógio de 7 dias está pausado.")

	AudioManager.play_music("cave_ambience", -5.0)

	# Conexões com os sinais reais dos painéis existentes
	fogueira_modal.assar_item.connect(_ao_assar_item)
	fogueira_modal.apagar_fogueira.connect(_ao_tentar_apagar_fogueira)
	fogueira_modal.fechado.connect(_ao_fechar_fogueira)

	batalha.acao_tutorial_combate.connect(_ao_acao_combate)
	batalha.inimigo_morto.connect(_ao_inimigo_morto)
	batalha.batalha_encerrada.connect(_ao_batalha_encerrada)

	essencia_painel.absorver.connect(_ao_absorver_essencia)
	essencia_painel.fechado.connect(_ao_fechar_essencia)

	fade.visible = false
	_atualizar_prompt()
	call_deferred("_iniciar_passos_tutorial")


func _configurar_estado_tutorial() -> void:
	# Inicializa um personagem limpo com a classe/raça atual (sem salvar no save principal)
	var cid := RunState.classe_id if RunState.classe_id != "" else "guerreiro"
	var rid := RunState.raca_id if RunState.raca_id != "" else "humano"
	var dif_id := RunState.dificuldade_id if RunState.dificuldade_id != "" else "facil"
	var p := PlayerCharacter.criar(cid, null, rid)
	p.inventario.adicionar("carne_goblin_pequena", 1)
	p.inventario.adicionar("racao_militar", 1)
	p.atualizar_peso()

	RunState.player = p
	RunState.survival = SurvivalState.new()
	RunState.survival.configurar(GameDB.dificuldade(dif_id))
	RunState.survival.fome = 74.0
	RunState.survival.tocha = 100.0
	RunState.survival.sanidade = 100.0
	RunState.survival.cansaco = 0.0
	RunState.clock = TurnClock.new()
	RunState.clock.turno = 0
	RunState.expedition = null
	RunState.andar = 1
	RunState.local_nome = "Caverna de Treino"
	RunState.em_cidade = false
	RunState.orbes.clear()
	RunState.saques.clear()
	RunState.pois.clear()
	RunState.fogueiras.clear()
	RunState.cheiros.clear()
	RunState.vultos_falsos.clear()
	RunState.marcas.clear()
	RunState.posicao = CELULA_SPAWN
	RunState.metros_restantes = p.movimento_maximo_turno()


func _construir_mapa_fixo() -> void:
	mapa = Caverna.criar_tutorial()
	RunState.caverna = mapa
	var nev := FogOfWar.new()
	nev.configurar(mapa)
	# Revela toda a pequena caverna de treino para o alvo no mapa ficar sempre visível
	for y in mapa.altura:
		for x in mapa.largura:
			var idx := y * mapa.largura + x
			nev.explorado[idx] = 1
			nev.visivel[idx] = 1
	RunState.nevoa = nev

	# Fogueira fixa acesa na Câmara 2
	_fogueira_dados = {
		"celula": CELULA_FOGUEIRA,
		"turnos_restantes": 99,
		"duracao_max": 99,
		"em_acampamento": true,
		"acesa": true,
	}
	RunState.fogueiras.append(_fogueira_dados)

	# Goblin Batedor fixo na Câmara 3 (ajustado para treino seguro sem risco de derrota)
	_goblin = Inimigo.new()
	_goblin.variante = "comum"
	_goblin.nome = "Goblin Batedor (Treino)"
	_goblin.mutacao = "Base"
	_goblin.celula = CELULA_GOBLIN
	_goblin.hp = 16.0
	_goblin.hp_maximo = 16.0
	_goblin.dano = 2.0
	_goblin.esquiva = 0
	_goblin.xp = 30
	_goblin.cor = Color(0.360, 0.520, 0.280)

	RunState.combate = CombatState.new()
	RunState.combate.inimigos = [_goblin]
	RunState.combate.armadilhas = []

	cave_view.construir(mapa, nev)
	cave_view.atualizar_nevoa(nev)
	player_actor.definir_classe(RunState.player.classe_id)
	player_actor.definir_morto(false)
	player_actor.configurar(mapa, CELULA_SPAWN)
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


func _iniciar_passos_tutorial() -> void:
	var tm := get_node_or_null("/root/TutorialManager")
	if tm == null:
		return

	var mover_keys := ["mover_cima", "mover_baixo", "mover_esquerda", "mover_direita"]
	var passos: Array[Dictionary] = [
		{
			"id": "move_to_campfire",
			"title": "Movimentação na Grade",
			"instruction": "Use WASD ou as Setas para atravessar o túnel até a Fogueira Acesa na próxima câmara.",
			"hint": "Controles ativos: [W][A][S][D] ou Setas",
			"arrow_dir": "down",
			"required_action": "reached_campfire",
			"target_resolver": func(): return _no_fogueira(),
			"world_box": Vector2(76.0, 76.0),
			"allow_keys": mover_keys,
			"block_outside_clicks": true,
		},
		{
			"id": "open_campfire",
			"title": "Sobrevivência & Fogueira",
			"instruction": "Pressione [E] ao lado da Fogueira Acesa para preparar alimentos e proteger sua Sanidade.",
			"hint": "Pressione [E] para interagir com a Fogueira",
			"arrow_dir": "down",
			"required_action": "campfire_opened",
			"target_resolver": func(): return _no_fogueira(),
			"world_box": Vector2(76.0, 76.0),
			"allow_keys": ["interagir", "mover_cima", "mover_baixo", "mover_esquerda", "mover_direita"],
			"block_outside_clicks": true,
		},
		{
			"id": "roast_food",
			"title": "Preparar Alimento",
			"instruction": "Clique em 'Assar (1t)' para assar a Carne de Goblin crua. Carne cozida evita nojo e vômito.",
			"hint": "Clique no botão destacado [Assar (1t)]",
			"arrow_dir": "left",
			"required_action": "food_roasted",
			"target_resolver": func(): return fogueira_modal.primeiro_botao_assar() if fogueira_modal.visible else null,
			"allow_keys": [],
			"block_outside_clicks": true,
		},
		{
			"id": "close_campfire",
			"title": "Fechar Fogueira",
			"instruction": "Alimento pronto na mochila! Clique em 'Fechar' para continuar explorando a caverna.",
			"hint": "Clique no botão destacado [Fechar]",
			"arrow_dir": "down",
			"required_action": "campfire_closed",
			"target_resolver": func(): return fogueira_modal.botao_fechar() if fogueira_modal.visible else null,
			"allow_keys": ["ui_cancel", "KEY_ESCAPE"],
			"block_outside_clicks": true,
		},
		{
			"id": "engage_goblin",
			"title": "Engajar Combate Tático",
			"instruction": "Siga para a câmara à direita e aproxime-se do Goblin Batedor para iniciar o combate por turnos.",
			"hint": "Aproxime-se do Goblin usando [W][A][S][D]",
			"arrow_dir": "down",
			"required_action": "combat_started",
			"target_resolver": func(): return _no_goblin(),
			"world_box": Vector2(76.0, 76.0),
			"allow_keys": mover_keys,
			"block_outside_clicks": true,
		},
		{
			"id": "combat_attack_btn",
			"title": "Iniciativa & Ação de Ataque",
			"instruction": "Você tem a Iniciativa! Clique em '1 ATACAR' para preparar seu golpe e mirar no inimigo.",
			"hint": "Clique em [1 ATACAR] ou pressione [1]",
			"arrow_dir": "down",
			"required_action": "combat_select_attack",
			"target_resolver": func(): return batalha.botao_acao("atacar") if batalha.visible else null,
			"allow_keys": ["KEY_1"],
			"block_outside_clicks": true,
		},
		{
			"id": "combat_aim_part",
			"title": "Mira Anatômica",
			"instruction": "Clique na parte destacada do Goblin para golpear! Cortar membros enfraquece e abre pontos vitais.",
			"hint": "Clique na parte anatômica destacada",
			"arrow_dir": "left",
			"required_action": "combat_attacked",
			"target_resolver": func(): return _alvo_combate_atual(),
			"allow_keys": [],
			"block_outside_clicks": true,
		},
		{
			"id": "combat_finish",
			"title": "Finalizar o Inimigo",
			"instruction": "Continue atacando a parte destacada (ou encerre o turno se acabar os ataques) até derrotar o Goblin!",
			"hint": "Clique no alvo destacado até vencer",
			"arrow_dir": "left",
			"required_action": "combat_victory",
			"target_resolver": func(): return _alvo_combate_atual(),
			"allow_keys": ["KEY_SPACE"],
			"block_outside_clicks": true,
		},
		{
			"id": "pickup_essence",
			"title": "Coletar Primeira Essência",
			"instruction": "O Goblin soltou uma Essência luminosa! Aproxime-se e pressione [E] sobre o orbe para inspecioná-lo.",
			"hint": "Pressione [E] ao lado do Orbe de Essência",
			"arrow_dir": "down",
			"required_action": "essence_opened",
			"target_resolver": func(): return _no_orbe(),
			"world_box": Vector2(74.0, 74.0),
			"allow_keys": ["interagir", "mover_cima", "mover_baixo", "mover_esquerda", "mover_direita"],
			"block_outside_clicks": true,
		},
		{
			"id": "absorb_essence",
			"title": "Absorver Essência",
			"instruction": "Clique em 'ABSORVER ESSÊNCIA' para selar permanentemente o poder do Goblin em um dos seus 5 slots.",
			"hint": "Clique em [ABSORVER ESSÊNCIA]",
			"arrow_dir": "down",
			"required_action": "essence_absorbed",
			"target_resolver": func(): return essencia_painel.botao_absorver() if essencia_painel.visible else null,
			"allow_keys": [],
			"block_outside_clicks": true,
		},
		{
			"id": "enter_portal",
			"title": "Portal Azul — Parte 2: Superfície",
			"instruction": "Excelente! Caminhe até o Portal Azul e pressione [E] para subir ao Tutorial da Superfície e dominar Inventário, Aliados IA, Negociação, Mercado e Caminho do Ancião.",
			"hint": "Vá até o Portal Azul e pressione [E]",
			"arrow_dir": "down",
			"required_action": "portal_entered",
			"target_resolver": func(): return _no_portal_azul(),
			"world_box": Vector2(84.0, 84.0),
			"allow_keys": ["interagir", "mover_cima", "mover_baixo", "mover_esquerda", "mover_direita"],
			"block_outside_clicks": true,
		},
	]

	tm.begin_sequence(passos, tutorial_overlay)


# ---------------------------------------------------------------- Resolvedores reais de alvo

func _no_fogueira() -> Node2D:
	return itens.get_node_or_null("Fogueira") as Node2D


func _no_goblin() -> Node2D:
	if _goblin == null or not _goblin.vivo:
		return null
	return inimigos.ator(_goblin)


func _no_orbe() -> Node2D:
	return itens.get_node_or_null("Orbe") as Node2D


func _no_portal_azul() -> Node2D:
	return cave_view.get_node_or_null("PortalAzul") as Node2D


func _alvo_combate_atual() -> Control:
	if not batalha.visible or _batalha_estado == null:
		return null
	if _batalha_estado.pode_atacar_no_turno():
		var b_parte := batalha.primeira_parte_viva_botao(0, ["tronco", "braco_adaga", "pernas", "cabeca"])
		if b_parte != null:
			return b_parte
	return batalha.botao_acao("encerrar")


# ---------------------------------------------------------------- Loop de movimento & interação

func _process(delta: float) -> void:
	if player_actor != null and camera != null:
		camera.global_position = player_actor.global_position
	_processar_movimento_continuo(delta)


func _unhandled_input(evento: InputEvent) -> void:
	if _concluindo or _modal_aberto():
		return
	if evento.is_action_pressed("mover_cima"):
		_iniciar_passo(Vector2i.UP)
	elif evento.is_action_pressed("mover_baixo"):
		_iniciar_passo(Vector2i.DOWN)
	elif evento.is_action_pressed("mover_esquerda"):
		_iniciar_passo(Vector2i.LEFT)
	elif evento.is_action_pressed("mover_direita"):
		_iniciar_passo(Vector2i.RIGHT)
	elif evento.is_action_pressed("interagir"):
		_interagir()


func _modal_aberto() -> bool:
	return fogueira_modal.visible or batalha.visible or essencia_painel.visible


func _direcao_atual() -> Vector2i:
	if Input.is_action_pressed("mover_cima"):
		return Vector2i.UP
	if Input.is_action_pressed("mover_baixo"):
		return Vector2i.DOWN
	if Input.is_action_pressed("mover_esquerda"):
		return Vector2i.LEFT
	if Input.is_action_pressed("mover_direita"):
		return Vector2i.RIGHT
	return Vector2i.ZERO


func _iniciar_passo(dir: Vector2i) -> void:
	_dir_segurada = dir
	_tempo_segurada = 0.0
	_repetindo = false
	if not _movendo:
		_executar_passo(dir)


func _processar_movimento_continuo(delta: float) -> void:
	if _concluindo or _modal_aberto():
		_dir_segurada = Vector2i.ZERO
		return
	var dir := _direcao_atual()
	if dir == Vector2i.ZERO:
		_dir_segurada = Vector2i.ZERO
		_tempo_segurada = 0.0
		_repetindo = false
		return
	if dir != _dir_segurada:
		_dir_segurada = dir
		_tempo_segurada = 0.0
		_repetindo = false
	if _movendo:
		return
	_tempo_segurada += delta
	var limiar := REPETICAO_INTERVALO if _repetindo else REPETICAO_DELAY
	if _tempo_segurada >= limiar:
		_tempo_segurada = 0.0
		_repetindo = true
		_executar_passo(dir)


func _executar_passo(dir: Vector2i) -> void:
	if _movendo or _concluindo or _modal_aberto() or mapa == null:
		return
	var destino := RunState.posicao + dir
	if not mapa.eh_andavel(destino):
		return
	# Não deixa atravessar para a sala do Goblin antes de concluir a fogueira
	if not _alimento_assado and destino.x >= 15:
		hud.registrar_evento("Conclua o preparo do alimento na Fogueira antes de avançar!")
		return
	# Não deixa pisar em cima do Goblin vivo: encostar inicia combate tático
	if _goblin != null and _goblin.vivo and destino == _goblin.celula:
		_iniciar_combate_tutorial()
		return
	# Não deixa sair pelo Portal antes de absorver a Essência
	if not _essencia_absorvida and destino == CELULA_PORTAL:
		hud.registrar_evento("Absorva a Essência do Goblin antes de atravessar o Portal!")
		return

	_movendo = true
	RunState.posicao = destino
	RunState.metros_restantes = RunState.player.movimento_maximo_turno()
	await player_actor.mover_para(destino, dir)
	_movendo = false

	_verificar_gatilhos_posicao()
	_atualizar_prompt()
	hud.atualizar(RunState)


func _verificar_gatilhos_posicao() -> void:
	var tm := get_node_or_null("/root/TutorialManager")
	var pos := RunState.posicao
	if _perto(pos, CELULA_FOGUEIRA) and tm != null:
		tm.notify_action("reached_campfire")
	if _goblin != null and _goblin.vivo and _perto(pos, _goblin.celula) and _alimento_assado:
		_iniciar_combate_tutorial()


func _interagir() -> void:
	if _movendo or _concluindo or _modal_aberto():
		return
	var tm := get_node_or_null("/root/TutorialManager")
	var pos := RunState.posicao
	# 1. Orbe de Essência
	var orbe := RunState.orbe_adjacente(pos)
	if not orbe.is_empty():
		essencia_painel.abrir(RunState, orbe)
		if tm != null:
			tm.notify_action("essence_opened")
		_atualizar_prompt()
		return
	# 2. Fogueira Acesa
	if _perto(pos, CELULA_FOGUEIRA) and not _alimento_assado:
		fogueira_modal.abrir(RunState, _fogueira_dados)
		if tm != null:
			tm.notify_action("campfire_opened")
		_atualizar_prompt()
		return
	# 3. Portal Azul de saída
	if _perto(pos, CELULA_PORTAL) and _essencia_absorvida:
		_concluir_no_portal()


# ---------------------------------------------------------------- Callbacks reais (Fogueira / Combate / Essência / Portal)

func _ao_assar_item(fogueira: Dictionary, entrada: Dictionary, usar_tempero: bool) -> void:
	if fogueira.is_empty():
		return
	var copia: Dictionary = entrada.duplicate(true)
	Inventory.definir_quantidade(copia, 1)
	var res := FoodDB.assar_entrada(copia, usar_tempero)
	if not bool(res.get("ok", false)):
		return
	RunState.player.inventario.remover_entrada(entrada, 1)
	RunState.player.inventario.adicionar_entrada(copia)
	_alimento_assado = true
	RunState.survival.fome = minf(100.0, RunState.survival.fome + 16.0)
	RunState.player.atualizar_peso()
	AudioManager.play_sfx("equip_item", false, -4.0)
	hud.registrar_evento("Você assou a carne na fogueira! Alimento seguro na mochila.")
	hud.atualizar(RunState)
	fogueira_modal.atualizar()
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null:
		tm.notify_action("food_roasted")


func _ao_tentar_apagar_fogueira(_fogueira: Dictionary) -> void:
	# Mantém a fogueira acesa durante o treino
	_fogueira_dados["acesa"] = true
	_fogueira_dados["turnos_restantes"] = 99
	itens.sincronizar(RunState)


func _ao_fechar_fogueira() -> void:
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null and _alimento_assado:
		tm.notify_action("campfire_closed")
	_atualizar_prompt()


func _iniciar_combate_tutorial() -> void:
	if batalha.visible or _goblin == null or not _goblin.vivo:
		return
	_movendo = false
	_dir_segurada = Vector2i.ZERO
	_batalha_estado = BattleState.new()
	_batalha_estado.iniciar(RunState, [_goblin], true, _rng)
	RunState.player.em_combate = true
	hud.visible = false
	if _prompt != null:
		_prompt.visible = false
	batalha.definir_modo_tutorial(true)
	batalha.abrir(_batalha_estado)
	AudioManager.play_music("battle_theme", -4.0, 0.35)
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null:
		tm.notify_action("combat_started")


func _ao_acao_combate(acao_id: String) -> void:
	var tm := get_node_or_null("/root/TutorialManager")
	if tm == null:
		return
	if acao_id == "selecionou_atacar":
		tm.notify_action("combat_select_attack")
	elif acao_id == "ataque" or acao_id == "habilidade":
		tm.notify_action("combat_attacked")
	# Mantém HP do jogador protegido no treino
	if RunState.player != null and RunState.player.hp_atual < RunState.player.hp_maximo() * 0.65:
		RunState.player.hp_atual = RunState.player.hp_maximo() * 0.85


func _ao_inimigo_morto(inimigo: Inimigo) -> void:
	if inimigo == null or inimigo.contabilizado:
		return
	inimigo.contabilizado = true
	_goblin_derrotado = true
	inimigos.derrubar(inimigo)
	# Drop 100% garantido da primeira Essência no tutorial (sem RNG)
	RunState.adicionar_orbe("comum", inimigo.celula, true)
	itens.sincronizar(RunState)
	hud.registrar_evento("O Goblin caiu e liberou sua primeira Essência luminosa!")


func _ao_batalha_encerrada(_resultado: String) -> void:
	RunState.player.em_combate = false
	batalha.definir_modo_tutorial(false)
	hud.visible = true
	AudioManager.play_music("cave_ambience", -5.0, 0.35)
	if not _goblin_derrotado and _goblin != null:
		# Caso improvável de fuga/término precoce, garante progressão limpa
		_goblin.vivo = false
		_ao_inimigo_morto(_goblin)
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null:
		# Se o jogador derrotou o Goblin em 1 golpe só, avança tanto combat_attacked quanto combat_victory
		tm.notify_action("combat_attacked")
		tm.notify_action("combat_victory")
	itens.sincronizar(RunState)
	hud.atualizar(RunState)
	_atualizar_prompt()


func _ao_absorver_essencia(orbe: Dictionary) -> void:
	var p: PlayerCharacter = RunState.player
	var id := String(orbe.get("id", "comum"))
	var res: Dictionary = p.absorver_essencia(id)
	if not bool(res.get("ok", false)):
		return
	_essencia_absorvida = true
	RunState.remover_orbe(orbe)
	AudioManager.play_sfx("essence_pickup", false, -2.0)
	itens.sincronizar(RunState)
	hud.registrar_evento("Primeira Essência selada! Slots ocupados: %d/%d." % [p.essencias_preenchidas(), p.essencias_slots_max])
	hud.atualizar(RunState)
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null:
		tm.notify_action("essence_absorbed")
	_atualizar_prompt()


func _ao_fechar_essencia() -> void:
	_atualizar_prompt()


func _concluir_no_portal() -> void:
	if _concluindo:
		return
	_concluindo = true
	var tm := get_node_or_null("/root/TutorialManager")
	if tm != null:
		tm.notify_action("portal_entered")
	AudioManager.play_sfx("level_up", false, -3.0)
	hud.registrar_evento("Você atravessa o Portal Azul — rumo ao Tutorial da Superfície!")
	fade.visible = true
	fade.color = Color(0.18, 0.42, 0.86, 0.0)
	var tw := create_tween()
	tw.tween_property(fade, "color", Color(0.0, 0.0, 0.0, 1.0), 0.55)
	await tw.finished
	if tm != null:
		tm.advance_to_surface_tutorial()


# ---------------------------------------------------------------- Auxiliares

func _perto(a: Vector2i, b: Vector2i) -> bool:
	return absi(a.x - b.x) <= 1 and absi(a.y - b.y) <= 1


func _criar_prompt(tema: Theme) -> void:
	var caixa := CenterContainer.new()
	caixa.name = "PromptTutorial"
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


func _atualizar_prompt() -> void:
	if _prompt == null:
		return
	if _modal_aberto() or _concluindo:
		_prompt.visible = false
		return
	var pos := RunState.posicao
	if not RunState.orbe_adjacente(pos).is_empty():
		_prompt.text = "[E] · Coletar Essência Luminosa"
	elif _perto(pos, CELULA_FOGUEIRA) and not _alimento_assado:
		_prompt.text = "[E] · Preparar alimento na Fogueira"
	elif _perto(pos, CELULA_PORTAL) and _essencia_absorvida:
		_prompt.text = "[E] · Atravessar Portal (Tutorial da Superfície)"
	else:
		_prompt.text = ""
	_prompt.visible = _prompt.text != ""

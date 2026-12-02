extends Node
## Autoload responsável por orquestrar o Tutorial Obrigatório guiado na Caverna Fixa.
## Controla passos sequenciais, integra-se ao TutorialOverlay bloqueador e persiste
## `tutorial_completed = true` no save atual sem quebrar o loop principal Cidade <-> Labirinto.

signal tutorial_started(is_replay: bool)
signal step_changed(step: Dictionary, index: int, total: int)
signal step_completed(step_id: String)
signal tutorial_finished(is_replay: bool)

const CENA_TUTORIAL_CAVE := "res://scenes/tutorial/tutorial_cave.tscn"
const CENA_TUTORIAL_SURFACE := "res://scenes/tutorial/tutorial_surface.tscn"
const CENA_CIDADE := "res://scenes/city/city_hub.tscn"
const CENA_MENU := "res://main.tscn"

var active: bool = false
var replay_mode: bool = false
var steps: Array[Dictionary] = []
var current_index: int = -1

var _overlay: TutorialOverlay = null
var _snapshot_run: Dictionary = {}
var _advancing: bool = false


func is_tutorial_completed() -> bool:
	var rs := _run_state()
	if rs != null:
		return bool(rs.tutorial_completed)
	return false


func should_run_mandatory_tutorial() -> bool:
	return not is_tutorial_completed()


func is_running() -> bool:
	return active and current_index >= 0 and current_index < steps.size()


func is_replay() -> bool:
	return replay_mode


func current_step() -> Dictionary:
	if not is_running():
		return {}
	return steps[current_index]


func set_tutorial_completed(value: bool = true) -> void:
	var rs := _run_state()
	if rs == null:
		return
	rs.tutorial_completed = value
	if value:
		rs.tutorial_ativo = false
		rs.tutorial_concluido = true
		rs.tutorial_superficie_realizado = false
		rs.tutorial_fase_kaelen = 7
		rs.tutorial_treino_vencido = true
		rs.tutorial_essencia_coletada = true
		rs.tutorial_xama_concluido = true
		rs.tutorial_boato_comprado = true
		rs.tutorial_mercado_concluido = true
		rs.tutorial_levelup_dado = true
	rs.salvar_configuracoes()
	if not replay_mode and rs.existe_save_ativo():
		rs.salvar_run()


func start_mandatory_tutorial() -> void:
	## Inicia o tutorial obrigatório após a criação de personagem (primeira vez do jogador).
	replay_mode = false
	_snapshot_run.clear()
	active = true
	steps.clear()
	current_index = -1
	tutorial_started.emit(false)
	get_tree().change_scene_to_file(CENA_TUTORIAL_CAVE)


func start_replay_tutorial() -> void:
	## Rejoga o tutorial completo (Caverna -> Superfície) sem sobrescrever nem resetar o progresso salvo.
	var rs := _run_state()
	replay_mode = true
	_snapshot_run = _capturar_snapshot_run(rs)
	if rs != null:
		if rs.classe_id == "":
			rs.classe_id = "guerreiro"
		if rs.raca_id == "":
			rs.raca_id = "humano"
		if rs.dificuldade_id == "":
			rs.dificuldade_id = "facil"
	active = true
	steps.clear()
	current_index = -1
	tutorial_started.emit(true)
	get_tree().change_scene_to_file(CENA_TUTORIAL_CAVE)


func start_surface_tutorial(as_replay: bool = true) -> void:
	## Inicia diretamente a cena isolada do Tutorial da Superfície (sem afetar a Cidade real ou o save).
	var rs := _run_state()
	replay_mode = as_replay
	if as_replay:
		_snapshot_run = _capturar_snapshot_run(rs)
	else:
		_snapshot_run.clear()
	if rs != null:
		if rs.classe_id == "":
			rs.classe_id = "guerreiro"
		if rs.raca_id == "":
			rs.raca_id = "humano"
		if rs.dificuldade_id == "":
			rs.dificuldade_id = "facil"
	active = true
	steps.clear()
	current_index = -1
	tutorial_started.emit(as_replay)
	get_tree().change_scene_to_file(CENA_TUTORIAL_SURFACE)


func advance_to_surface_tutorial() -> void:
	## Chamado pelo Portal Azul da Caverna de Tutorial para seguir à Parte 2 (Tutorial da Superfície).
	stop_sequence()
	active = true
	steps.clear()
	current_index = -1
	get_tree().change_scene_to_file(CENA_TUTORIAL_SURFACE)


func begin_sequence(step_list: Array[Dictionary], overlay: TutorialOverlay) -> void:
	## Registra a lista ordenada de passos da cena de tutorial e ativa o overlay bloqueador.
	steps = step_list
	_overlay = overlay
	active = not steps.is_empty()
	current_index = -1
	if _overlay != null:
		_overlay.vincular_gerenciador(self)
	if active:
		_entrar_passo(0)


func stop_sequence() -> void:
	active = false
	current_index = -1
	steps.clear()
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.encerrar_modo_bloqueador()
	_overlay = null


func notify_action(action_id: String, _payload: Variant = null) -> bool:
	## Chamado pelas cenas/UI quando o jogador executa a ação exigida no passo atual.
	if not is_running() or _advancing:
		return false
	var step := steps[current_index]
	var req := String(step.get("required_action", ""))
	if req == "" or req != action_id:
		return false
	_concluir_passo_atual()
	return true


func force_advance_step() -> void:
	## Proteção anti-softlock: permite avançar com segurança se um alvo ficar indisponível.
	if not is_running():
		return
	_concluir_passo_atual()


func refresh_current_target() -> void:
	if not is_running():
		return
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.atualizar_passo_bloqueador(steps[current_index], current_index, steps.size(), replay_mode)


func complete_tutorial() -> void:
	## Conclui o tutorial, salva `tutorial_completed = true` e leva à Cidade (ou ao Menu se replay).
	var era_replay := replay_mode
	stop_sequence()
	var rs := _run_state()
	if era_replay:
		_restaurar_snapshot_run(rs)
		if rs != null and not rs.tutorial_completed:
			set_tutorial_completed(true)
		replay_mode = false
		tutorial_finished.emit(true)
		get_tree().change_scene_to_file(CENA_MENU)
		return

	set_tutorial_completed(true)
	if rs != null:
		# Prepara entrada limpa na Cidade com a classe/raça/dificuldade escolhidas na criação.
		rs.carregando_save = false
		rs.party_pronta_da_cidade = false
		rs.expedition = null
		rs.party_records.clear()
		rs.party_manager = PartyManager.new()
		rs.orbes.clear()
		rs.saques.clear()
		rs.pois.clear()
		rs.fogueiras.clear()
		rs.cheiros.clear()
		rs.vultos_falsos.clear()
		rs.marcas.clear()
		rs.em_cidade = true
		rs.andar = 1
		rs.local_nome = "Cidade — Refúgio"
	tutorial_finished.emit(false)
	get_tree().change_scene_to_file(CENA_CIDADE)


func abort_replay() -> void:
	## Sai imediatamente do modo Rejogar Tutorial sem alterar o save principal.
	stop_sequence()
	var rs := _run_state()
	if replay_mode:
		_restaurar_snapshot_run(rs)
	replay_mode = false
	tutorial_finished.emit(true)
	get_tree().change_scene_to_file(CENA_MENU)


# ---------------------------------------------------------------- internos

func _concluir_passo_atual() -> void:
	if not is_running():
		return
	_advancing = true
	var done_id := String(steps[current_index].get("id", ""))
	var am := get_node_or_null("/root/AudioManager")
	if am != null and am.has_method("tocar_ui"):
		am.tocar_ui("tutorial_ok")
	step_completed.emit(done_id)
	var next_idx := current_index + 1
	_advancing = false
	if next_idx < steps.size():
		_entrar_passo(next_idx)
	else:
		# A cena do tutorial pode concluir no portal ou imediatamente ao encerrar o último passo.
		if _overlay != null and is_instance_valid(_overlay):
			_overlay.encerrar_modo_bloqueador()
		active = false
		current_index = -1


func _entrar_passo(idx: int) -> void:
	if idx < 0 or idx >= steps.size():
		return
	current_index = idx
	var step := steps[current_index]
	if _overlay != null and is_instance_valid(_overlay):
		_overlay.mostrar_passo_bloqueador(step, current_index, steps.size(), replay_mode)
	step_changed.emit(step, current_index, steps.size())


func _run_state() -> Node:
	if not is_inside_tree():
		return null
	return get_node_or_null("/root/RunState")


func _capturar_snapshot_run(rs: Node) -> Dictionary:
	if rs == null:
		return {}
	return {
		"dificuldade_id": rs.dificuldade_id,
		"classe_id": rs.classe_id,
		"raca_id": rs.raca_id,
		"em_cidade": rs.em_cidade,
		"andar": rs.andar,
		"local_nome": rs.local_nome,
		"ouro": rs.ouro,
		"tutorial_completed": rs.tutorial_completed,
		"tutorial_concluido": rs.tutorial_concluido,
		"tutorial_ativo": rs.tutorial_ativo,
		"party_pronta_da_cidade": rs.party_pronta_da_cidade,
		"carregando_save": rs.carregando_save,
	}


func _restaurar_snapshot_run(rs: Node) -> void:
	if rs == null or _snapshot_run.is_empty():
		return
	rs.dificuldade_id = String(_snapshot_run.get("dificuldade_id", "facil"))
	rs.classe_id = String(_snapshot_run.get("classe_id", "guerreiro"))
	rs.raca_id = String(_snapshot_run.get("raca_id", "humano"))
	rs.em_cidade = bool(_snapshot_run.get("em_cidade", true))
	rs.andar = int(_snapshot_run.get("andar", 1))
	rs.local_nome = String(_snapshot_run.get("local_nome", "Cidade — Refúgio"))
	rs.ouro = int(_snapshot_run.get("ouro", 120))
	rs.tutorial_completed = bool(_snapshot_run.get("tutorial_completed", false))
	rs.tutorial_concluido = bool(_snapshot_run.get("tutorial_concluido", false))
	rs.tutorial_ativo = bool(_snapshot_run.get("tutorial_ativo", true))
	rs.party_pronta_da_cidade = bool(_snapshot_run.get("party_pronta_da_cidade", false))
	rs.carregando_save = bool(_snapshot_run.get("carregando_save", false))
	rs.orbes.clear()
	rs.saques.clear()
	rs.pois.clear()
	rs.fogueiras.clear()
	rs.cheiros.clear()
	rs.vultos_falsos.clear()
	rs.marcas.clear()
	_snapshot_run.clear()

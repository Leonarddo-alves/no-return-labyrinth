class_name ExpeditionState
extends RefCounted
## Dados TEMPORÁRIOS da expedição ativa: party de até 4 integrantes,
## HP, posição, fome, fadiga (cansaço), sanidade, corrupção, sangramento e amputações.

const MAX_PARTY := 4
const GENERATOR_VERSION := "1.0"

var seed_mapa: int = 0
var generator_version: String = GENERATOR_VERSION
var andar: int = 1
var local_nome: String = "Cavernas dos Goblins"
var posicao: Vector2i = Vector2i.ZERO
var metros_restantes: int = 0

## Party ativa (índice 0 = protagonista, índices 1..3 = até 3 NPCs contratados).
var party: Array[PlayerCharacter] = []
var indice_ativo: int = 0

## SurvivalState individual indexado por character_id (fome, cansaco/fadiga, sanidade, tocha sincronizada).
var sobrevivencia_por_id: Dictionary = {}

## Posição individual opcional por character_id (padrão sincronizado com a posição do grupo).
var posicoes_por_id: Dictionary = {}

## Histórico de tiles percorridos pelo líder (para fila tática / caterpillar no labirinto).
var historico_posicoes: Array[Vector2i] = []

## Comportamento automático configurável por NPC em combate:
## "manual", "auto_ofensivo", "auto_defensivo", "auto_suporte"
var auto_aliados: Dictionary = {}

## Registros temporários de ferimentos/eventos sofridos nesta expedição (promovidos ao CharacterRecord ao finalizar).
var sangramento_por_id: Dictionary = {}
var amputacoes_na_run: Dictionary = {}
var corrupcao_ganha_na_run: Dictionary = {}

var passos_totais: int = 0
var desmaios: int = 0
var descansos: int = 0


func iniciar(records: Array[CharacterRecord], dificuldade: Dictionary, rng: RandomNumberGenerator) -> void:
	party.clear()
	sobrevivencia_por_id.clear()
	posicoes_por_id.clear()
	historico_posicoes.clear()
	auto_aliados.clear()
	sangramento_por_id.clear()
	amputacoes_na_run.clear()
	corrupcao_ganha_na_run.clear()
	indice_ativo = 0
	passos_totais = 0
	desmaios = 0
	descansos = 0

	var limite := mini(MAX_PARTY, records.size())
	for i in limite:
		var rec: CharacterRecord = records[i]
		if rec == null or not rec.vivo:
			continue
		adicionar_integrante(rec, dificuldade, rng)


func adicionar_integrante(rec: CharacterRecord, dificuldade: Dictionary, rng: RandomNumberGenerator) -> PlayerCharacter:
	if rec == null or not rec.vivo or party.size() >= MAX_PARTY:
		return null
	var p := PlayerCharacter.criar_de_record(rec, rng)
	party.append(p)
	var surv := SurvivalState.new()
	if not dificuldade.is_empty():
		surv.configurar(dificuldade)
	if not sobrevivencia_por_id.is_empty():
		var ref_surv := survival_ativo()
		if ref_surv != null:
			surv.tocha = ref_surv.tocha
	sobrevivencia_por_id[p.id] = surv
	posicoes_por_id[p.id] = posicao
	sangramento_por_id[p.id] = 0
	amputacoes_na_run[p.id] = []
	corrupcao_ganha_na_run[p.id] = 0
	if p.eh_protagonista:
		auto_aliados[p.id] = "manual"
	else:
		auto_aliados[p.id] = _modo_auto_padrao(p.classe_id)
	return p


func remover_integrante(char_id: String) -> bool:
	for i in party.size():
		var p: PlayerCharacter = party[i]
		if p != null and p.id == char_id:
			if p.eh_protagonista:
				return false
			party.remove_at(i)
			sobrevivencia_por_id.erase(char_id)
			posicoes_por_id.erase(char_id)
			auto_aliados.erase(char_id)
			sangramento_por_id.erase(char_id)
			amputacoes_na_run.erase(char_id)
			corrupcao_ganha_na_run.erase(char_id)
			indice_ativo = clampi(indice_ativo, 0, maxi(0, party.size() - 1))
			return true
	return false


static func _modo_auto_padrao(classe_id: String) -> String:
	match classe_id:
		"guerreiro":
			return "auto_defensivo"
		"sacerdote":
			return "auto_suporte"
		_:
			return "auto_ofensivo"


func definir_posicao(nova_pos: Vector2i) -> void:
	posicao = nova_pos
	for p in party:
		if p != null and p.esta_vivo():
			posicoes_por_id[p.id] = nova_pos


func iniciar_formacao(spawn: Vector2i, mapa = null) -> void:
	posicao = spawn
	historico_posicoes.clear()
	historico_posicoes.append(spawn)
	if party.is_empty():
		return
	var prot: PlayerCharacter = party[0]
	if prot != null:
		posicoes_por_id[prot.id] = spawn
	var usados := {spawn: true}
	var dirs := [Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]
	for i in range(1, party.size()):
		var aliado: PlayerCharacter = party[i]
		if aliado == null:
			continue
		if not aliado.esta_vivo():
			if not posicoes_por_id.has(aliado.id):
				posicoes_por_id[aliado.id] = spawn
			continue
		var escolhido := spawn
		if mapa != null:
			for d in dirs:
				var cand: Vector2i = spawn + d
				if not usados.has(cand) and mapa.eh_andavel(cand):
					escolhido = cand
					break
		usados[escolhido] = true
		posicoes_por_id[aliado.id] = escolhido
		historico_posicoes.append(escolhido)


func avancar_fila(novo_tile: Vector2i) -> void:
	if historico_posicoes.is_empty():
		historico_posicoes.append(posicao)
	if historico_posicoes[0] != novo_tile:
		historico_posicoes.push_front(novo_tile)
		while historico_posicoes.size() > MAX_PARTY + 4:
			historico_posicoes.pop_back()
	posicao = novo_tile
	var ordem_vivo := 0
	for p in party:
		if p == null or not p.esta_vivo():
			continue
		var idx := mini(ordem_vivo, historico_posicoes.size() - 1)
		posicoes_por_id[p.id] = historico_posicoes[idx]
		ordem_vivo += 1


func reagrupar_em(centro: Vector2i, mapa = null) -> void:
	posicao = centro
	historico_posicoes.clear()
	historico_posicoes.append(centro)
	var usados := {centro: true}
	var ordem_vivo := 0
	for p in party:
		if p == null or not p.esta_vivo():
			continue
		if ordem_vivo == 0:
			posicoes_por_id[p.id] = centro
		else:
			var alvo := _tile_livre_proximo(centro, mapa, usados)
			usados[alvo] = true
			posicoes_por_id[p.id] = alvo
			historico_posicoes.append(alvo)
		ordem_vivo += 1


func separar_para_combate(mapa, ocupadas_inimigos: Dictionary = {}) -> Dictionary:
	var usados: Dictionary = ocupadas_inimigos.duplicate()
	var ordem_vivo := 0
	for p in party:
		if p == null or not p.esta_vivo():
			continue
		var atual := posicao_de(p)
		if ordem_vivo == 0:
			atual = posicao
			posicoes_por_id[p.id] = atual
			usados[atual] = true
		else:
			if usados.has(atual) or (mapa != null and not mapa.eh_andavel(atual)):
				atual = _tile_livre_proximo(atual, mapa, usados)
			posicoes_por_id[p.id] = atual
			usados[atual] = true
		ordem_vivo += 1
	return posicoes_por_id.duplicate()


func _tile_livre_proximo(origem: Vector2i, mapa, ocupadas: Dictionary) -> Vector2i:
	if mapa == null:
		return origem
	if mapa.eh_andavel(origem) and not ocupadas.has(origem):
		return origem
	var fila: Array[Vector2i] = [origem]
	var vistos := {origem: true}
	var cab := 0
	var dirs := [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]
	while cab < fila.size() and cab < 48:
		var c: Vector2i = fila[cab]
		cab += 1
		for d in dirs:
			var n: Vector2i = c + d
			if vistos.has(n):
				continue
			vistos[n] = true
			if not mapa.eh_andavel(n):
				continue
			if not ocupadas.has(n):
				return n
			fila.append(n)
	return origem


func posicao_de(p: PlayerCharacter) -> Vector2i:
	if p == null:
		return posicao
	return Vector2i(posicoes_por_id.get(p.id, posicao))


func registrar_sangramento(p: PlayerCharacter, turnos: int, grave := false) -> void:
	if p == null or turnos <= 0:
		return
	var atual := int(sangramento_por_id.get(p.id, 0))
	sangramento_por_id[p.id] = maxi(atual, turnos)
	p.ferimentos["sangramento"] = maxi(int(p.ferimentos.get("sangramento", 0)), turnos)
	if grave:
		p.sangramento_grave = true


func estancar_sangramento(p: PlayerCharacter) -> void:
	if p == null:
		return
	sangramento_por_id[p.id] = 0
	p.curar_ferimento("sangramento")
	p.sangramento_grave = false
	p.estabilizar_trauma()


func registrar_amputacao(p: PlayerCharacter, membro: String) -> void:
	if p == null or membro == "":
		return
	var lista: Array = amputacoes_na_run.get(p.id, [])
	if not lista.has(membro):
		lista.append(membro)
	amputacoes_na_run[p.id] = lista


func registrar_corrupcao(p: PlayerCharacter, pontos: int) -> void:
	if p == null or pontos <= 0:
		return
	corrupcao_ganha_na_run[p.id] = int(corrupcao_ganha_na_run.get(p.id, 0)) + pontos


func protagonista() -> PlayerCharacter:
	if party.is_empty():
		return null
	return party[0]


func ativo() -> PlayerCharacter:
	if party.is_empty():
		return null
	indice_ativo = clampi(indice_ativo, 0, party.size() - 1)
	if not party[indice_ativo].esta_vivo():
		for i in party.size():
			if party[i].esta_vivo():
				indice_ativo = i
				break
	return party[indice_ativo]


func selecionar(idx: int) -> PlayerCharacter:
	## Apenas o protagonista pode ser selecionado manualmente pelo jogador.
	## Aliados NPCs são 100% controlados por IA e têm inventário privado.
	if party.is_empty():
		return null
	if idx >= 0 and idx < party.size() and party[idx] != null and party[idx].eh_protagonista and party[idx].esta_vivo():
		indice_ativo = idx
		return party[indice_ativo]
	for i in party.size():
		if party[i] != null and party[i].eh_protagonista and party[i].esta_vivo():
			indice_ativo = i
			return party[indice_ativo]
	return ativo()


func selecionar_para_ia(idx: int) -> PlayerCharacter:
	## Uso interno exclusivo da IA tática de combate durante o turno autônomo de um NPC aliado.
	if idx < 0 or idx >= party.size():
		return ativo()
	if not party[idx].esta_vivo():
		return ativo()
	indice_ativo = idx
	return party[indice_ativo]


func vivos() -> Array[PlayerCharacter]:
	var lista: Array[PlayerCharacter] = []
	for p in party:
		if p != null and p.esta_vivo():
			lista.append(p)
	return lista


func survival_de(p: PlayerCharacter) -> SurvivalState:
	if p == null:
		return null
	var s = sobrevivencia_por_id.get(p.id, null)
	if s == null:
		var novo := SurvivalState.new()
		sobrevivencia_por_id[p.id] = novo
		return novo
	return s as SurvivalState


func survival_ativo() -> SurvivalState:
	return survival_de(ativo())


func sincronizar_tocha_grupo(valor_tocha: float) -> void:
	for k in sobrevivencia_por_id:
		var s: SurvivalState = sobrevivencia_por_id[k]
		s.tocha = clampf(valor_tocha, 0.0, 100.0)


func modo_auto(p: PlayerCharacter) -> String:
	if p == null:
		return "manual"
	if p.eh_protagonista:
		return "manual"
	var m := String(auto_aliados.get(p.id, ""))
	if m == "" or m == "manual":
		m = _modo_auto_padrao(p.classe_id)
		auto_aliados[p.id] = m
	return m


func definir_modo_auto(p: PlayerCharacter, modo: String) -> void:
	if p == null:
		return
	if p.eh_protagonista:
		auto_aliados[p.id] = "manual"
		return
	var limpo := modo if modo in ["auto_ofensivo", "auto_defensivo", "auto_suporte"] else _modo_auto_padrao(p.classe_id)
	auto_aliados[p.id] = limpo


func alternar_modo_auto(p: PlayerCharacter) -> String:
	if p == null or p.eh_protagonista:
		return "manual"
	var atual := modo_auto(p)
	var ordem := ["auto_ofensivo", "auto_defensivo", "auto_suporte"]
	var idx := ordem.find(atual)
	var prox := String(ordem[(idx + 1) % ordem.size()])
	auto_aliados[p.id] = prox
	return prox


func tem_classe_viva(classe_id: String) -> bool:
	for p in vivos():
		if p.classe_id == classe_id:
			return true
	return false


func estado_integrante(p: PlayerCharacter) -> Dictionary:
	if p == null:
		return {}
	var surv := survival_de(p)
	var sang := maxi(int(sangramento_por_id.get(p.id, 0)), int(p.ferimentos.get("sangramento", 0)))
	var amps: Array = Array(amputacoes_na_run.get(p.id, [])).duplicate()
	return {
		"id": p.id,
		"nome": p.nome,
		"classe_id": p.classe_id,
		"eh_protagonista": p.eh_protagonista,
		"vivo": p.esta_vivo(),
		"hp": p.hp_atual,
		"hp_max": p.hp_maximo(),
		"estamina": p.estamina_atual,
		"estamina_max": p.estamina_maxima(),
		"posicao": posicao_de(p),
		"fome": surv.fome if surv != null else 0.0,
		"fadiga": surv.cansaco if surv != null else 0.0,
		"sanidade": surv.sanidade if surv != null else 0.0,
		"corrupcao_run": int(corrupcao_ganha_na_run.get(p.id, 0)),
		"corrupcao_total": p.corrupcao_fe,
		"sangramento": sang,
		"sangramento_grave": p.sangramento_grave,
		"amputacoes_run": amps,
		"membros_intactos": p.membros_intactos.duplicate(true),
		"anatomia": p.resumo_anatomia(),
		"modo_auto": modo_auto(p),
	}


func resumo_party() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	for p in party:
		if p != null:
			lista.append(estado_integrante(p))
	return lista


func sincronizar_para_records(dia_atual: int, local: String) -> void:
	for p in party:
		if p != null:
			p.sincronizar_para_record(dia_atual, local)

class_name ExpeditionState
extends RefCounted
## Dados TEMPORÁRIOS da expedição ativa: party de até 4 integrantes,
## sobrevivência individual (Fome/Cansaço/Sanidade), posição, ferimentos,
## amputações/corrupção ocorridas na run e estado dinâmico do andar.

const MAX_PARTY := 4
const GENERATOR_VERSION := "1.1-open-lit"

var seed_mapa: int = 0
var generator_version: String = GENERATOR_VERSION
var andar: int = 1
var local_nome: String = "Cavernas dos Goblins"
var posicao: Vector2i = Vector2i.ZERO
var metros_restantes: int = 0

## Party ativa (índice 0 = protagonista, índices 1..3 = até 3 NPCs contratados).
var party: Array[PlayerCharacter] = []
var indice_ativo: int = 0

## SurvivalState individual indexado por character_id (tocha compartilhada sincronizada).
var sobrevivencia_por_id: Dictionary = {}

## Comportamento automático configurável por NPC em combate:
## "manual", "auto_ofensivo", "auto_defensivo", "auto_suporte"
var auto_aliados: Dictionary = {}

## Registros temporários de eventos sofridos nesta expedição (promovidos ao CharacterRecord ao finalizar).
var amputacoes_na_run: Dictionary = {}
var corrupcao_ganha_na_run: Dictionary = {}

var passos_totais: int = 0
var desmaios: int = 0
var descansos: int = 0


func iniciar(records: Array[CharacterRecord], dificuldade: Dictionary, rng: RandomNumberGenerator) -> void:
	party.clear()
	sobrevivencia_por_id.clear()
	auto_aliados.clear()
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
		var p := PlayerCharacter.criar_de_record(rec, rng)
		party.append(p)
		var surv := SurvivalState.new()
		surv.configurar(dificuldade)
		sobrevivencia_por_id[p.id] = surv
		if p.eh_protagonista:
			auto_aliados[p.id] = "manual"
		else:
			auto_aliados[p.id] = _modo_auto_padrao(p.classe_id)


static func _modo_auto_padrao(classe_id: String) -> String:
	match classe_id:
		"guerreiro":
			return "auto_defensivo"
		"sacerdote":
			return "auto_suporte"
		_:
			return "auto_ofensivo"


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
	return String(auto_aliados.get(p.id, "manual"))


func definir_modo_auto(p: PlayerCharacter, modo: String) -> void:
	if p == null:
		return
	auto_aliados[p.id] = modo


func alternar_modo_auto(p: PlayerCharacter) -> String:
	if p == null:
		return "manual"
	var atual := modo_auto(p)
	var ordem := ["manual", "auto_ofensivo", "auto_defensivo", "auto_suporte"]
	var idx := ordem.find(atual)
	var prox := String(ordem[(idx + 1) % ordem.size()])
	auto_aliados[p.id] = prox
	return prox


func tem_classe_viva(classe_id: String) -> bool:
	for p in vivos():
		if p.classe_id == classe_id:
			return true
	return false


func sincronizar_para_records(dia_atual: int, local: String) -> void:
	for p in party:
		if p != null:
			p.sincronizar_para_record(dia_atual, local)

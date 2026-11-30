class_name PartyManager
extends RefCounted
## Gerenciador da party (protagonista + até 3 NPCs contratados = máx. 4 integrantes).
## Instanciado dentro de RunState (sem duplicar autoloads).
## Coordena CharacterRecord (dados permanentes) e ExpeditionState (dados temporários da run).

const MAX_PARTY := 4
const MAX_NPCS := 3

var records: Array[CharacterRecord] = []
var falecidos: Array[CharacterRecord] = []
var expedition: ExpeditionState = null
var _ultima_dificuldade: Dictionary = {}


func configurar_grupo(
	protagonista_classe: String,
	classes_aliados: Array[String] = [],
	rng_ref: RandomNumberGenerator = null,
	nome_protagonista := "",
	protagonista_raca := "humano"
) -> Array[CharacterRecord]:
	var rng := rng_ref
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var cid_prot := protagonista_classe if GameDB.classe_ativa(protagonista_classe) else GameDB.classe_padrao()
	var rid_prot := protagonista_raca if GameDB.raca_ativa(protagonista_raca) else GameDB.raca_padrao()
	records.clear()
	records.append(CharacterRecord.criar(cid_prot, nome_protagonista, true, rng, rid_prot))
	for cid in classes_aliados:
		if records.size() >= MAX_PARTY:
			break
		contratar_aliado(cid, "", rng)
	return records


func definir_records(lista: Array[CharacterRecord]) -> void:
	records.clear()
	for rec in lista:
		if rec == null or not rec.vivo:
			continue
		if records.size() >= MAX_PARTY:
			break
		records.append(rec)


func contratar_aliado(classe_id: String, nome := "", rng_ref: RandomNumberGenerator = null) -> CharacterRecord:
	if records.size() >= MAX_PARTY:
		return null
	if not GameDB.classe_ativa(classe_id):
		return null
	var rng := rng_ref
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var rec := CharacterRecord.criar(classe_id, nome, false, rng)
	rec.nome = _garantir_nome_unico(rec.nome)
	records.append(rec)
	if expedition != null:
		expedition.adicionar_integrante(rec, _ultima_dificuldade, rng)
	return rec


func contratar_record(rec: CharacterRecord, rng_ref: RandomNumberGenerator = null) -> bool:
	if rec == null or not rec.vivo or records.size() >= MAX_PARTY:
		return false
	if not GameDB.classe_ativa(rec.classe_id):
		return false
	for existente in records:
		if existente.id == rec.id:
			return false
	rec.eh_protagonista = false
	records.append(rec)
	if expedition != null:
		var rng := rng_ref
		if rng == null:
			rng = RandomNumberGenerator.new()
			rng.randomize()
		expedition.adicionar_integrante(rec, _ultima_dificuldade, rng)
	return true


func dispensar_aliado(char_id: String) -> bool:
	for i in records.size():
		var rec: CharacterRecord = records[i]
		if rec.id == char_id:
			if rec.eh_protagonista:
				return false
			records.remove_at(i)
			if expedition != null:
				expedition.remover_integrante(char_id)
			return true
	return false


func iniciar_expedicao(
	dificuldade: Dictionary,
	rng_ref: RandomNumberGenerator,
	andar := 1,
	local_nome := "Cavernas dos Goblins"
) -> ExpeditionState:
	_ultima_dificuldade = dificuldade.duplicate(true)
	expedition = ExpeditionState.new()
	expedition.andar = andar
	expedition.local_nome = local_nome
	expedition.iniciar(records, dificuldade, rng_ref)
	return expedition


func encerrar_expedicao(dia_atual: int, local: String) -> void:
	if expedition == null:
		return
	expedition.sincronizar_para_records(dia_atual, local)
	for rec in records:
		if rec != null and not rec.vivo:
			_registrar_falecido_unico(rec)


func registrar_morte(p: PlayerCharacter, causa: String, local: String, dia: int) -> void:
	if p == null:
		return
	p.hp_atual = 0.0
	p.sincronizar_para_record(dia, local)
	if p.record != null:
		p.record.vivo = false
		p.record.causa_morte = causa
		p.record.local_morte = local
		p.record.dia_morte = dia
		var entrada := "Dia %d — Morreu em %s (%s)." % [dia, local, causa]
		if not p.record.historico.has(entrada):
			p.record.historico.append(entrada)
		_registrar_falecido_unico(p.record)
	if expedition != null:
		expedition.ativo()


func tamanho() -> int:
	return records.size()


func vagas_disponiveis() -> int:
	return maxi(0, MAX_PARTY - records.size())


func party() -> Array[PlayerCharacter]:
	if expedition == null:
		return []
	return expedition.party


func party_vivos() -> Array[PlayerCharacter]:
	if expedition == null:
		return []
	return expedition.vivos()


func todos_mortos() -> bool:
	if expedition == null:
		return true
	return expedition.vivos().is_empty()


func protagonista() -> PlayerCharacter:
	if expedition == null:
		return null
	return expedition.protagonista()


func ativo() -> PlayerCharacter:
	if expedition == null:
		return null
	return expedition.ativo()


func selecionar(idx: int) -> PlayerCharacter:
	if expedition == null:
		return null
	return expedition.selecionar(idx)


func integrante_por_id(char_id: String) -> PlayerCharacter:
	if expedition == null:
		return null
	for p in expedition.party:
		if p != null and p.id == char_id:
			return p
	return null


func record_por_id(char_id: String) -> CharacterRecord:
	for rec in records:
		if rec != null and rec.id == char_id:
			return rec
	for morto in falecidos:
		if morto != null and morto.id == char_id:
			return morto
	return null


func tem_classe_viva(classe_id: String) -> bool:
	if expedition == null:
		return false
	return expedition.tem_classe_viva(classe_id)


func survival_de(p: PlayerCharacter) -> SurvivalState:
	if expedition == null:
		return null
	return expedition.survival_de(p)


func survival_ativo() -> SurvivalState:
	if expedition == null:
		return null
	return expedition.survival_ativo()


func to_dict() -> Dictionary:
	var recs_out: Array = []
	for rec in records:
		if rec != null:
			recs_out.append(rec.to_dict())
	var mortos_out: Array = []
	for morto in falecidos:
		if morto != null:
			mortos_out.append(morto.to_dict())
	return {
		"records": recs_out,
		"falecidos": mortos_out,
	}


func from_dict(d: Dictionary) -> void:
	records.clear()
	falecidos.clear()
	for raw in d.get("records", []):
		if raw is Dictionary:
			records.append(CharacterRecord.from_dict(raw))
	for raw_m in d.get("falecidos", []):
		if raw_m is Dictionary:
			falecidos.append(CharacterRecord.from_dict(raw_m))


func _garantir_nome_unico(base: String) -> String:
	var usados := {}
	for rec in records:
		if rec != null:
			usados[rec.nome] = true
	if not usados.has(base):
		return base
	var sufixos := ["II", "III", "IV"]
	for suf in sufixos:
		var candidato := "%s %s" % [base, suf]
		if not usados.has(candidato):
			return candidato
	return "%s #%d" % [base, records.size() + 1]


func _registrar_falecido_unico(rec: CharacterRecord) -> void:
	for existente in falecidos:
		if existente != null and existente.id == rec.id:
			return
	falecidos.append(rec)

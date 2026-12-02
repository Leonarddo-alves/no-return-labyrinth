class_name PartyManager
extends RefCounted
## Gerenciador da party (protagonista + até 3 NPCs contratados = máx. 4 integrantes).
## Instanciado dentro de RunState (sem duplicar autoloads).
## Coordena CharacterRecord (dados permanentes) e ExpeditionState (dados temporários da run).

const MAX_PARTY := 4
const MAX_NPCS := 3
const CUSTO_CANCELAMENTO_CONTRATO := 0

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
	# Contratos de aliados têm custo de cancelamento ZERO (CUSTO_CANCELAMENTO_CONTRATO == 0).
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


func renovar_contrato_aliado(char_id: String) -> Dictionary:
	for rec in records:
		if rec == null or rec.id != char_id:
			continue
		if rec.eh_protagonista:
			return {"ok": false, "custo_cancelamento": CUSTO_CANCELAMENTO_CONTRATO, "texto": "O protagonista não possui contrato de mercenário."}
		var nota := "Contrato renovado sem multa (partilha proporcional ao Poder Total)."
		if not rec.historico.has(nota):
			rec.historico.append(nota)
		var membro := integrante_por_id(char_id)
		var pt := membro.total_power() if membro != null else 0
		return {
			"ok": true,
			"id": rec.id,
			"nome": rec.nome,
			"total_power": pt,
			"custo_renovacao": 0,
			"custo_cancelamento": CUSTO_CANCELAMENTO_CONTRATO,
			"texto": "Contrato de %s renovado gratuitamente (sem custo de cancelamento · partilha proporcional ao Poder Total)." % rec.nome,
		}
	return {"ok": false, "custo_cancelamento": CUSTO_CANCELAMENTO_CONTRATO, "texto": "Aliado não encontrado no grupo."}


func calcular_partilha_saque(ouro_total: int) -> Dictionary:
	var montante := maxi(0, ouro_total)
	var vivos: Array[PlayerCharacter] = party_vivos()
	var poder_por_membro: Array[Dictionary] = []
	var soma_poder := 0
	for m in vivos:
		if m == null:
			continue
		var pt := maxi(1, m.total_power())
		soma_poder += pt
		poder_por_membro.append({
			"membro": m,
			"id": m.id,
			"nome": m.nome,
			"eh_protagonista": m.eh_protagonista,
			"total_power": pt,
		})
	if poder_por_membro.is_empty():
		return {
			"ouro_total": montante,
			"poder_total_grupo": 0,
			"partes": [],
			"ouro_protagonista": montante,
			"ouro_aliados": 0,
		}
	var partes: Array[Dictionary] = []
	var distribuido := 0
	var idx_prot := 0
	for i in poder_por_membro.size():
		var item: Dictionary = poder_por_membro[i]
		var pt := int(item["total_power"])
		var frac := float(pt) / float(maxi(1, soma_poder))
		var cota := int(floor(float(montante) * frac))
		distribuido += cota
		if bool(item["eh_protagonista"]):
			idx_prot = i
		partes.append({
			"id": String(item["id"]),
			"nome": String(item["nome"]),
			"eh_protagonista": bool(item["eh_protagonista"]),
			"total_power": pt,
			"percentual": frac * 100.0,
			"ouro": cota,
		})
	var sobra := montante - distribuido
	if sobra > 0 and idx_prot >= 0 and idx_prot < partes.size():
		partes[idx_prot]["ouro"] = int(partes[idx_prot]["ouro"]) + sobra
	var ouro_prot := 0
	for parte in partes:
		if bool(parte["eh_protagonista"]):
			ouro_prot += int(parte["ouro"])
	return {
		"ouro_total": montante,
		"poder_total_grupo": soma_poder,
		"partes": partes,
		"ouro_protagonista": ouro_prot,
		"ouro_aliados": montante - ouro_prot,
	}


func distribuir_saque_ouro(ouro_total: int) -> Dictionary:
	var res := calcular_partilha_saque(ouro_total)
	var partes: Array = res.get("partes", [])
	for parte_v in partes:
		var parte: Dictionary = parte_v
		if bool(parte.get("eh_protagonista", false)):
			continue
		var cota := int(parte.get("ouro", 0))
		if cota <= 0:
			continue
		var m := integrante_por_id(String(parte.get("id", "")))
		if m != null:
			m.ouro_pessoal += cota
			m.sincronizar_para_record()
	return res


func distribuir_saque_itens(itens_lista: Array, rng_ref: RandomNumberGenerator = null) -> Dictionary:
	## Partilha itens de saque proporcionalmente ao Total Power de cada membro vivo.
	## Itens críticos/missão/mapas ficam sempre com o protagonista; equipamentos superiores
	## entregues a um NPC são equipados automaticamente via IA.
	var vivos: Array[PlayerCharacter] = party_vivos()
	var itens_jogador: Array = []
	var itens_por_npc: Dictionary = {}
	var auto_equipados: Array[String] = []
	if vivos.size() <= 1 or itens_lista.is_empty():
		return {
			"itens_jogador": itens_lista.duplicate(true),
			"itens_por_npc": itens_por_npc,
			"auto_equipados": auto_equipados,
		}
	var rng := rng_ref
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()

	var soma_poder := 0
	var pesos: Array[int] = []
	for m in vivos:
		var pt := maxi(1, m.total_power())
		pesos.append(pt)
		soma_poder += pt

	for raw_item in itens_lista:
		var ent: Dictionary = Dictionary(raw_item).duplicate(true)
		var iid := String(ent.get("id", ""))
		var reservado_prot := (
			iid == "mapa_cadaver"
			or bool(ent.get("missao", false))
			or iid.find("chave") >= 0
			or iid.find("catalisador") >= 0
		)
		if reservado_prot:
			itens_jogador.append(ent)
			continue
		var roleta := rng.randi_range(1, maxi(1, soma_poder))
		var acum := 0
		var escolhido: PlayerCharacter = vivos[0]
		for k in vivos.size():
			acum += pesos[k]
			if roleta <= acum:
				escolhido = vivos[k]
				break
		if escolhido.eh_protagonista:
			itens_jogador.append(ent)
		else:
			var res_eq := escolhido.tentar_auto_equipar_ia(ent)
			if bool(res_eq.get("equipou", false)):
				auto_equipados.append(String(res_eq.get("texto", "")))
			else:
				escolhido.adicionar_saque_npc(ent)
			if not itens_por_npc.has(escolhido.id):
				itens_por_npc[escolhido.id] = []
			(itens_por_npc[escolhido.id] as Array).append(ent)

	return {
		"itens_jogador": itens_jogador,
		"itens_por_npc": itens_por_npc,
		"auto_equipados": auto_equipados,
	}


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

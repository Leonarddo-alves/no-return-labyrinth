class_name PlayerCharacter
extends RefCounted
## Instância ativa de um personagem (protagonista ou NPC da party), vinculada a CharacterRecord.
## Progressão ativa: apenas Essências (5 slots fixos) + Caminhos do Ancião (5 trilhas por classe base).

const CUSTO_REMOCAO_BASE := 120
const MAX_BONUS_ALCANCE_ESSENCIA := 3

var record: CharacterRecord = null
var id: String = ""
var nome: String = "Guerreiro"
var eh_protagonista: bool = true
var classe_id: String = "guerreiro"
var classe_base: String = "Guerreiro"
var raca_id: String = "humano"
var raca_nome: String = "Humano"

# Corrupção Oculta do Sacerdote (nunca exibida como barra/número na UI)
var corrupcao_fe: int = 0
var estagio_corrupcao: int = 0
var cargo_igreja: String = "Clérigo Reconhecido"
var prestigio_igreja: int = 100

# Paladar híbrido (classe + 1 gosto pessoal + 1 nojo pessoal)
var paladar_gostos: Array[String] = []
var paladar_nojos: Array[String] = []
var paladar_gosto_pessoal: String = ""
var paladar_nojo_pessoal: String = ""
var tolerancia_carne_monstro: float = 1.0

var forca: int = 0
var vitalidade: int = 0
var agilidade: int = 0
var inteligencia: int = 0
var percepcao: int = 0

var hp_atual: float = 0.0
var estamina_atual: float = 0.0

# Progressão: Caminho do Ancião (irreversível, níveis 1..5) + Essências (5 slots fixos)
var elder_path_id: String = ""
var elder_path_nivel: int = 0

var bonus_alcance_essencia: int = 0
var bonus_alcance_bosses: Dictionary = {}
var ataques_turno_base: int = 2
var bonus_ataques_item: int = 0
var bonus_ataques_essencia: int = 0
var ataques_turno_teto_absoluto: int = 5
var essencias_slots_max: int = Consts.ESSENCIAS_SLOTS
var essencias: Array = []
var essencias_conhecidas: Dictionary = {}
var regen_fora_combate: int = 0

var em_combate: bool = false
var possui_chave_fenda: bool = false
var nivel: int = 1
var xp: int = 0
var bestiario_abatidos: Dictionary = {}
var reputacao: int = 0
var ouro_pessoal: int = 80
var cicatrizes: Array[String] = []

var peso_atual: float = 0.0

var ferimentos: Dictionary = {}
var pocoes: int = 3
var pontos_atributo: int = 0
var reducao_movimento: int = 0

var inventario: Inventory = null
var saque_obtido: Array = []

var membros_intactos: Dictionary = {
	"braco_esq": true,
	"braco_dir": true,
	"perna_esq": true,
	"perna_dir": true,
}
var integridade_membros: Dictionary = {
	"cabeca": 1.0,
	"tronco": 1.0,
	"braco_esq": 1.0,
	"braco_dir": 1.0,
	"perna_esq": 1.0,
	"perna_dir": 1.0,
}
var ferimentos_por_membro: Dictionary = {}
var cicatrizes_membros: Dictionary = {}
var trauma_mutilacao: bool = false
var panico_party_aura: bool = false
var sangramento_grave: bool = false

const PARTES_ANATOMICAS := [
	"cabeca",
	"tronco",
	"braco_esq",
	"braco_dir",
	"perna_esq",
	"perna_dir",
]

const NOMES_MEMBROS := {
	"braco_esq": "Braço Esquerdo",
	"braco_dir": "Braço Direito",
	"perna_esq": "Perna Esquerda",
	"perna_dir": "Perna Direita",
}

const NOMES_ANATOMIA := {
	"cabeca": "Cabeça",
	"tronco": "Tronco",
	"braco_esq": "Braço Esquerdo",
	"braco_dir": "Braço Direito",
	"perna_esq": "Perna Esquerda",
	"perna_dir": "Perna Direita",
}


static func criar(classe_ref: String, rng_ref: RandomNumberGenerator = null, raca_ref: String = "humano") -> PlayerCharacter:
	var rec := CharacterRecord.criar(classe_ref, "", true, rng_ref, raca_ref)
	return criar_de_record(rec, rng_ref)


static func criar_de_record(rec: CharacterRecord, _rng_ref: RandomNumberGenerator = null) -> PlayerCharacter:
	var p := PlayerCharacter.new()
	p.record = rec
	p.id = rec.id
	p.nome = rec.nome
	p.eh_protagonista = rec.eh_protagonista
	p.classe_id = rec.classe_id
	p.classe_base = rec.classe_base
	p.raca_id = rec.raca_id
	p.raca_nome = rec.raca_nome
	p.forca = rec.forca
	p.vitalidade = rec.vitalidade
	p.agilidade = rec.agilidade
	p.inteligencia = rec.inteligencia
	p.percepcao = rec.percepcao
	p.nivel = rec.nivel
	p.xp = rec.xp
	p.pontos_atributo = rec.pontos_atributo
	p.bestiario_abatidos = rec.bestiario_abatidos.duplicate(true)
	p.elder_path_id = rec.elder_path_id
	p.elder_path_nivel = rec.elder_path_nivel
	p.essencias_slots_max = Consts.ESSENCIAS_SLOTS
	p.essencias = rec.essencias.duplicate(true)
	while p.essencias.size() < p.essencias_slots_max:
		p.essencias.append(null)
	p.essencias_conhecidas = rec.essencias_conhecidas.duplicate(true)
	p.bonus_alcance_essencia = rec.bonus_alcance_essencia
	p.bonus_alcance_bosses = rec.bonus_alcance_bosses.duplicate(true)
	p.membros_intactos = rec.membros_intactos.duplicate(true)
	for mid in ["braco_esq", "braco_dir", "perna_esq", "perna_dir"]:
		if not bool(p.membros_intactos.get(mid, true)):
			p.integridade_membros[mid] = 0.0
	p.corrupcao_fe = rec.corrupcao_fe
	p.estagio_corrupcao = rec.estagio_corrupcao
	p.cargo_igreja = rec.cargo_igreja
	p.prestigio_igreja = rec.prestigio_igreja
	p.cicatrizes = rec.cicatrizes.duplicate()
	p.cicatrizes_membros = rec.cicatrizes_membros.duplicate(true)
	p.reputacao = rec.reputacao
	p.ouro_pessoal = rec.ouro_pessoal
	p.paladar_gostos = rec.paladar_gostos.duplicate()
	p.paladar_nojos = rec.paladar_nojos.duplicate()
	p.paladar_gosto_pessoal = rec.paladar_gosto_pessoal
	p.paladar_nojo_pessoal = rec.paladar_nojo_pessoal
	p.tolerancia_carne_monstro = rec.tolerancia_carne_monstro
	p.pocoes = 3 if rec.eh_protagonista else 2
	p.inventario = Inventory.new()
	p.inventario.configurar_kit(p.classe_id)
	if not rec.equipamentos_persistentes.is_empty():
		for slot_p in ItemDB.SLOTS:
			if rec.equipamentos_persistentes.has(slot_p):
				var eq_raw = rec.equipamentos_persistentes[slot_p]
				if eq_raw is Dictionary and not Dictionary(eq_raw).is_empty():
					var eq_c := Dictionary(eq_raw).duplicate(true)
					Inventory.definir_quantidade(eq_c, 1)
					p.inventario.equipados[slot_p] = eq_c
	p.saque_obtido = []
	for s_raw in rec.saque_obtido:
		if s_raw is Dictionary and not Dictionary(s_raw).is_empty():
			p.adicionar_saque_npc(Dictionary(s_raw))
	p.atualizar_peso()
	p.hp_atual = p.hp_maximo()
	p.estamina_atual = p.estamina_maxima()
	return p


func sincronizar_para_record(dia_atual := 1, local := "Cavernas dos Goblins") -> void:
	if record == null:
		return
	record.nome = nome
	record.classe_base = classe_base
	record.raca_id = raca_id
	record.raca_nome = raca_nome
	record.forca = forca
	record.vitalidade = vitalidade
	record.agilidade = agilidade
	record.inteligencia = inteligencia
	record.percepcao = percepcao
	record.nivel = nivel
	record.xp = xp
	record.pontos_atributo = pontos_atributo
	record.bestiario_abatidos = bestiario_abatidos.duplicate(true)
	record.elder_path_id = elder_path_id
	record.elder_path_nivel = elder_path_nivel
	record.essencias = essencias.duplicate(true)
	record.essencias_conhecidas = essencias_conhecidas.duplicate(true)
	record.bonus_alcance_essencia = bonus_alcance_essencia
	record.bonus_alcance_bosses = bonus_alcance_bosses.duplicate(true)
	record.membros_intactos = membros_intactos.duplicate(true)
	record.corrupcao_fe = corrupcao_fe
	record.estagio_corrupcao = estagio_corrupcao
	record.cargo_igreja = cargo_igreja
	record.prestigio_igreja = prestigio_igreja
	record.cicatrizes = cicatrizes.duplicate()
	record.cicatrizes_membros = cicatrizes_membros.duplicate(true)
	record.reputacao = reputacao
	record.ouro_pessoal = ouro_pessoal
	if inventario != null:
		record.equipamentos_persistentes = inventario.equipados.duplicate(true)
	record.saque_obtido = saque_obtido.duplicate(true)
	record.dias_sobrevividos = maxi(record.dias_sobrevividos, dia_atual)
	if hp_atual <= 0.0:
		record.vivo = false
		record.dia_morte = dia_atual
		record.local_morte = local


func esta_vivo() -> bool:
	return hp_atual > 0.0 and (record == null or record.vivo)


func sortear_paladar(rng: RandomNumberGenerator) -> void:
	var pal := FoodDB.sortear_paladar(classe_id, rng)
	paladar_gostos = pal.get("gostos", [])
	paladar_nojos = pal.get("nojos", [])
	paladar_gosto_pessoal = String(pal.get("gosto_pessoal", ""))
	paladar_nojo_pessoal = String(pal.get("nojo_pessoal", ""))
	tolerancia_carne_monstro = float(pal.get("tolerancia_monstro", 1.0))


# ---------------------------------------------------------------- Caminhos do Ancião

func tem_caminho_anciao() -> bool:
	return elder_path_id != "" and elder_path_nivel > 0


func nome_caminho_anciao() -> String:
	if not tem_caminho_anciao():
		return "Nenhum (escolha irreversível)"
	return "%s (Nv %d/%d)" % [ElderPathDB.nome_trilha(classe_id, elder_path_id), elder_path_nivel, ElderPathDB.MAX_NIVEL]


func escolher_caminho_anciao(trilha_id: String, ouro_disponivel: int = -1) -> Dictionary:
	if tem_caminho_anciao():
		return {"ok": false, "custo_ouro": 0, "texto": "Seu Caminho do Ancião já foi selado de forma irreversível."}
	var d := ElderPathDB.dados_trilha(classe_id, trilha_id)
	if d.is_empty():
		return {"ok": false, "custo_ouro": 0, "texto": "Trilha inválida para a classe %s." % classe_base}
	var custo := ElderPathDB.custo_selar_nivel_1()
	if ouro_disponivel >= 0 and ouro_disponivel < custo:
		return {"ok": false, "custo_ouro": custo, "texto": "Ouro insuficiente para selar o Nível 1 (%d Ouro necessários)." % custo}
	elder_path_id = trilha_id
	elder_path_nivel = 1
	sincronizar_para_record()
	return {
		"ok": true,
		"custo_ouro": custo,
		"texto": "Caminho do Ancião selado: %s (Nível 1 · -%d Ouro)." % [String(d.get("nome", trilha_id)), custo],
	}


func pode_evoluir_caminho_anciao(ouro_disponivel: int) -> Dictionary:
	if not tem_caminho_anciao():
		return {"ok": false, "motivo": "Sele primeiro o Nível 1 de uma trilha.", "ouro": 0, "essencias": 0}
	if elder_path_nivel >= ElderPathDB.MAX_NIVEL:
		return {"ok": false, "motivo": "Maestria máxima atingida.", "ouro": 0, "essencias": 0}
	var prox := elder_path_nivel + 1
	var custo := ElderPathDB.custo_evolucao(prox)
	var req_ouro := int(custo.get("ouro", 150))
	var req_ess := int(custo.get("essencias", 1))
	var ess_atual := essencias_preenchidas()
	if ess_atual < req_ess:
		return {
			"ok": false,
			"motivo": "Requer %d Essência(s) absorvida(s) (atual: %d)." % [req_ess, ess_atual],
			"ouro": req_ouro,
			"essencias": req_ess,
		}
	if ouro_disponivel >= 0 and ouro_disponivel < req_ouro:
		return {
			"ok": false,
			"motivo": "Requer %d Ouro (atual: %d)." % [req_ouro, ouro_disponivel],
			"ouro": req_ouro,
			"essencias": req_ess,
		}
	return {"ok": true, "motivo": "", "ouro": req_ouro, "essencias": req_ess}


func evoluir_caminho_anciao(ouro_disponivel: int = -1) -> Dictionary:
	var check := pode_evoluir_caminho_anciao(ouro_disponivel)
	if not bool(check.get("ok", false)):
		return {"ok": false, "custo_ouro": 0, "texto": String(check.get("motivo", "Requisitos insuficientes."))}
	elder_path_nivel += 1
	sincronizar_para_record()
	var custo_ouro := int(check.get("ouro", 0))
	return {
		"ok": true,
		"custo_ouro": custo_ouro,
		"texto": "%s evoluiu para o Nível %d! (-%d Ouro)" % [ElderPathDB.nome_trilha(classe_id, elder_path_id), elder_path_nivel, custo_ouro],
	}


func bonus_anciao(tipo: String) -> float:
	return ElderPathDB.valor_bonus(classe_id, elder_path_id, elder_path_nivel, tipo)


# ---------------------------------------------------------------- atributos

func atributo_base(chave: String) -> int:
	match chave:
		"FOR":
			return forca
		"VIT":
			return vitalidade
		"AGI":
			return agilidade
		"INT":
			return inteligencia
		"PER":
			return percepcao
	return 0


func bonus_equipamento() -> Dictionary:
	var total := {"FOR": 0, "VIT": 0, "AGI": 0, "INT": 0, "PER": 0}
	if inventario == null:
		return total
	for slot in ItemDB.SLOTS:
		var entrada := inventario.entrada_equipada(slot)
		if entrada.is_empty() or Inventory.item_quebrado(entrada):
			continue
		var item_id := String(entrada.get("id", ""))
		var b := ItemDB.bonus(item_id)
		for chave in b:
			if total.has(chave):
				total[chave] = int(total[chave]) + int(b[chave])
	return total


func atributo_efetivo(chave: String) -> int:
	return atributo_base(chave) + int(bonus_equipamento().get(chave, 0))


func hp_maximo() -> float:
	return 60.0 + float(atributo_efetivo("VIT")) * 10.0


func estamina_maxima() -> float:
	return 40.0 + float(atributo_efetivo("AGI")) * 6.0


func capacidade_peso() -> float:
	var bonus_raca := 25.0 if raca_id == "barbaro" else 0.0
	return 50.0 + float(atributo_efetivo("FOR")) * 10.0 + bonus_raca


func multiplicador_perda_sanidade() -> float:
	return 0.85 if raca_id == "humano" else 1.0


func bonus_critico_racial() -> float:
	return 0.10 if raca_id == "elfo_cinzas" else 0.0


func chance_esquiva_racial() -> float:
	return 0.10 if raca_id == "elfo_cinzas" else 0.0


func resistencia_mutilacao_racial() -> float:
	return 0.20 if raca_id == "anao" else 0.0


func alcance_base_turno() -> int:
	return mini(Consts.MOVIMENTO_TETO, 2 + int(floor(float(atributo_efetivo("AGI")) / 2.0)))


func movimento_maximo_turno() -> int:
	var fator_perna := 1 if raca_id == "barbaro" else 2
	var penalidade_pernas := (2 - pernas_intactas()) * fator_perna
	var red_fratura := 0 if (raca_id == "barbaro" and reducao_movimento <= 1) else reducao_movimento
	var base := alcance_base_turno() + bonus_alcance_essencia - red_fratura - penalidade_pernas
	if sobrecarregado():
		base -= 2
	return maxi(1, base)


func get_max_ataques_turno() -> int:
	return mini(ataques_turno_teto_absoluto, ataques_turno_base + bonus_ataques_item + bonus_ataques_essencia)


# ---------------------------------------------------------------- equipamento

func item_equipado(slot: String) -> String:
	if inventario == null:
		return ""
	return inventario.item_equipado(slot)


func tem_equipado(item_id: String) -> bool:
	if inventario == null:
		return false
	return inventario.tem_equipado(item_id)


func aptidao_penalizada() -> bool:
	if inventario == null:
		return false
	for slot in ItemDB.SLOTS:
		var item_id := inventario.item_equipado(slot)
		if item_id == "":
			continue
		var apt := ItemDB.aptidao(item_id)
		if apt.is_empty():
			continue
		var chave := String(apt.get("atributo", "FOR"))
		if atributo_efetivo(chave) < int(apt.get("valor", 0)):
			return true
	return false


func multiplicador_durabilidade_arma() -> float:
	if inventario == null:
		return 1.0
	var e := inventario.entrada_equipada("mao_principal")
	if e.is_empty():
		return 0.55
	var est := Inventory.estado_durabilidade(e)
	var mult := float(est.get("mult", 1.0))
	return 0.45 if mult <= 0.0 else mult


func multiplicador_reducao_armadura() -> float:
	var reducao := bonus_anciao("defesa")
	if classe_id == "guerreiro":
		reducao += 0.08
	if inventario != null:
		for slot in ["elmo", "armadura", "mao_secundaria"]:
			var e := inventario.entrada_equipada(slot)
			if e.is_empty() or Inventory.item_quebrado(e):
				continue
			var def := ItemDB.defesa_item(String(e.get("id", "")))
			if def > 0.0:
				var est := Inventory.estado_durabilidade(e)
				reducao += def * float(est.get("mult", 1.0))
	if tem_essencia("javali_espinhos"):
		reducao += 0.05
	return clampf(1.0 - reducao, 0.40, 1.0)


func total_power() -> int:
	var soma_atrib := atributo_efetivo("FOR") + atributo_efetivo("VIT") + atributo_efetivo("AGI") + atributo_efetivo("INT") + atributo_efetivo("PER")
	var poder := float(soma_atrib) * 4.0 + float(nivel - 1) * 12.0 + float(elder_path_nivel) * 22.0
	if inventario != null:
		for slot in ItemDB.SLOTS:
			var e := inventario.entrada_equipada(slot)
			if e.is_empty() or Inventory.item_quebrado(e):
				continue
			var iid := String(e.get("id", ""))
			var dur := Inventory.durabilidade_ratio(e)
			poder += ItemDB.defesa_item(iid) * 180.0 * dur
			poder += float(ItemDB.valor_ouro(iid)) * 0.22 * dur
			if ItemDB.nomeado(iid):
				poder += 20.0
	for slot_ess in essencias:
		if slot_ess == null:
			continue
		var rank := EssenciaDB.rank(String(slot_ess))
		match rank:
			"Boss":
				poder += 65.0
			"Lendário":
				poder += 46.0
			"Épico":
				poder += 34.0
			"Raro":
				poder += 26.0
			_:
				poder += 18.0
	poder -= float(membros_perdidos()) * 12.0
	return maxi(1, roundi(poder))


func calcular_delta_total_power(entrada: Dictionary) -> Dictionary:
	var atual := total_power()
	if entrada == null or entrada.is_empty() or inventario == null:
		return {"valido": false, "atual": atual, "novo": atual, "delta": 0, "slot": ""}
	if not bool(entrada.get("identificado", true)):
		return {"valido": false, "atual": atual, "novo": atual, "delta": 0, "slot": ""}
	var iid := String(entrada.get("id", ""))
	if not ItemDB.equipavel(iid):
		return {"valido": false, "atual": atual, "novo": atual, "delta": 0, "slot": ""}
	var slot := ItemDB.slot(iid)
	if Inventory.slot_bloqueado_por_amputacao(slot, membros_intactos):
		return {"valido": false, "atual": atual, "novo": atual, "delta": 0, "slot": slot}
	if slot == "mao_principal" and ItemDB.maos(iid) == 2:
		if not membro_intacto("braco_dir") or not membro_intacto("braco_esq"):
			return {"valido": false, "atual": atual, "novo": atual, "delta": 0, "slot": slot}

	# Simulação pura sem mutar a mochila nem acionar efeitos colaterais
	var backup_equip := inventario.equipados.duplicate(false)
	if slot == "mao_principal" and ItemDB.maos(iid) == 2:
		inventario.equipados["mao_secundaria"] = null
	elif slot == "mao_secundaria":
		var princ := inventario.item_equipado("mao_principal")
		if princ != "" and ItemDB.maos(princ) == 2:
			inventario.equipados["mao_principal"] = null
	inventario.equipados[slot] = entrada
	var novo := total_power()
	inventario.equipados = backup_equip
	return {
		"valido": true,
		"atual": atual,
		"novo": novo,
		"delta": novo - atual,
		"slot": slot,
	}


func arma_quebrada() -> bool:
	if inventario == null:
		return false
	return Inventory.item_quebrado(inventario.entrada_equipada("mao_principal"))


func multiplicador_aptidao() -> float:
	return 0.85 if aptidao_penalizada() else 1.0


func tocha_na_mao() -> bool:
	return item_equipado("mao_secundaria") == "tocha"


func cobertura_luz() -> float:
	return 1.0 if tocha_na_mao() else 0.55


func reducao_sanidade_escuro() -> float:
	var mult := 1.0
	if tem_equipado("coleira_ferro"):
		mult *= 0.5
	if tem_essencia("espectro_bosque"):
		mult *= 0.75
	var prot := bonus_anciao("protecao_sanidade")
	if prot > 0.0:
		mult *= (1.0 - prot)
	return clampf(mult, 0.25, 1.0)


func revela_armadilhas() -> float:
	var raio := 0.0
	if inventario != null:
		for slot in ItemDB.SLOTS:
			var item_id := inventario.item_equipado(slot)
			if item_id != "":
				raio = maxf(raio, float(ItemDB.dados(item_id).get("revela_armadilhas", 0.0)))
	if bonus_anciao("armadilhas") > 0.0:
		raio = maxf(raio, 2.0 + minf(2.0, bonus_anciao("armadilhas")))
	if tem_essencia("cacador_sem_rosto"):
		raio = maxf(raio, 2.0) + 2.0
	return raio


func olho_avaliador() -> int:
	return 6 if tem_equipado("presa_trplice") else 0


func intimidacao_bonus() -> int:
	if inventario == null:
		return 0
	var total := 0
	for slot in ItemDB.SLOTS:
		var item_id := inventario.item_equipado(slot)
		if item_id != "":
			total += int(ItemDB.dados(item_id).get("intimidacao", 0))
	return total


func avisa_fenda() -> bool:
	return tem_equipado("cajado_totemico")


func critico_sangramento() -> bool:
	return tem_equipado("presa_trplice")


# ---------------------------------------------------------------- mochila

func peso_mochila() -> float:
	if inventario == null:
		return 0.0
	return inventario.peso_mochila()


func atualizar_peso() -> void:
	peso_atual = peso_mochila()


func sobrecarregado() -> bool:
	return peso_atual > capacidade_peso()


func cansaco_extra_sobrecarga(multiplicador: float) -> float:
	if not sobrecarregado():
		return 0.0
	return 0.6 * multiplicador


func dreno_sanidade_amaldicoado() -> float:
	if inventario == null:
		return 0.0
	var total := 0.0
	for slot in ItemDB.SLOTS:
		if inventario.slot_amaldicoado(slot):
			total += 2.0
	return total


# ---------------------------------------------------------------- membros

func membro_intacto(membro_id: String) -> bool:
	return bool(membros_intactos.get(membro_id, false))


func bracos_intactos() -> int:
	var total := 0
	for mid in ["braco_esq", "braco_dir"]:
		if membro_intacto(mid):
			total += 1
	return total


func pernas_intactas() -> int:
	var total := 0
	for mid in ["perna_esq", "perna_dir"]:
		if membro_intacto(mid):
			total += 1
	return total


func membros_perdidos() -> int:
	return 4 - bracos_intactos() - pernas_intactas()


func membros_lista_perdidos() -> Array[String]:
	var lista: Array[String] = []
	for mid in ["braco_esq", "braco_dir", "perna_esq", "perna_dir"]:
		if not membro_intacto(mid):
			lista.append(String(NOMES_MEMBROS[mid]))
	return lista


func membros_texto() -> String:
	var perdidos := membros_lista_perdidos()
	if perdidos.is_empty():
		return "Todos intactos"
	return "AMPUTADO: " + " · ".join(perdidos)


func pode_usar_armas() -> bool:
	return bracos_intactos() >= 1


func multiplicador_dano_arma() -> float:
	var bracos := bracos_intactos()
	if bracos <= 0:
		return 0.0
	if bracos == 1:
		return 0.65
	return 1.0


func multiplicador_luz_tocha() -> float:
	var bracos := bracos_intactos()
	var base := 1.0
	if bracos <= 0:
		base = 0.45
	elif bracos == 1:
		base = 0.65
	return base * cobertura_luz()


func multiplicador_fuga() -> float:
	var pernas := pernas_intactas()
	if pernas <= 0:
		return 0.0
	if pernas == 1:
		return 0.75 if raca_id == "barbaro" else 0.5
	return 1.0


func amputar_membro(membro_id: String) -> bool:
	if not membros_intactos.has(membro_id) or not membro_intacto(membro_id):
		return false
	membros_intactos[membro_id] = false
	integridade_membros[membro_id] = 0.0
	ferimentos_por_membro.erase(membro_id)
	trauma_mutilacao = true
	panico_party_aura = true
	sangramento_grave = true
	aplicar_ferimento("sangramento", 12, "tronco")
	if inventario != null:
		if membro_id == "braco_dir":
			if not inventario.entrada_equipada("mao_principal").is_empty():
				inventario.desequipar("mao_principal")
		elif membro_id == "braco_esq":
			if not inventario.entrada_equipada("mao_secundaria").is_empty():
				inventario.desequipar("mao_secundaria")
			var principal := inventario.item_equipado("mao_principal")
			if principal != "" and ItemDB.maos(principal) == 2:
				inventario.desequipar("mao_principal")
		atualizar_peso()
	return true


func estabilizar_trauma() -> void:
	if ferimentos.has("sangramento") and int(ferimentos.get("sangramento", 0)) > 0:
		return
	sangramento_grave = false
	trauma_mutilacao = false
	panico_party_aura = false


func atributos() -> Dictionary:
	return {
		"FOR": forca,
		"VIT": vitalidade,
		"AGI": agilidade,
		"INT": inteligencia,
		"PER": percepcao,
	}


func atributos_efetivos() -> Dictionary:
	var bonus := bonus_equipamento()
	return {
		"FOR": forca + int(bonus.get("FOR", 0)),
		"VIT": vitalidade + int(bonus.get("VIT", 0)),
		"AGI": agilidade + int(bonus.get("AGI", 0)),
		"INT": inteligencia + int(bonus.get("INT", 0)),
		"PER": percepcao + int(bonus.get("PER", 0)),
	}


# ---------------------------------------------------------------- corrupção oculta (Sacerdote)

func eh_sacerdote() -> bool:
	return classe_id == "sacerdote" or classe_base == "Sacerdote" or classe_base == "Sacerdote Corrompido"


func eh_sacerdote_corrompido() -> bool:
	return classe_base == "Sacerdote Corrompido"


func adicionar_corrupcao_fe(pontos: int) -> Dictionary:
	if not eh_sacerdote() or pontos <= 0:
		return {"subiu_estagio": false, "estagio": estagio_corrupcao, "mensagens": []}
	corrupcao_fe = clampi(corrupcao_fe + pontos, 0, 100)
	var novo_estagio := 0
	if corrupcao_fe >= 100:
		novo_estagio = 4
	elif corrupcao_fe >= 70:
		novo_estagio = 3
	elif corrupcao_fe >= 45:
		novo_estagio = 2
	elif corrupcao_fe >= 20:
		novo_estagio = 1
	var mensagens: Array[String] = []
	if novo_estagio > estagio_corrupcao:
		for est in range(estagio_corrupcao + 1, novo_estagio + 1):
			match est:
				1:
					cargo_igreja = "Clérigo Sob Suspeita"
					prestigio_igreja = 75
					mensagens.append("Seu reflexo na água parada assusta: olhos fundos e sem vida...")
				2:
					cargo_igreja = "Clérigo Rebaixado"
					prestigio_igreja = 40
					mensagens.append("Suas preces ecoam frias na caverna. A Ordem certamente notará a mancha em você.")
				3:
					cargo_igreja = "Clérigo Em Penitência"
					prestigio_igreja = 15
					mensagens.append("Um pressentimento sufocante: você está à beira da corrupção. Mais um passo nas trevas e será expulso da Catedral.")
				4:
					classe_base = "Sacerdote Corrompido"
					cargo_igreja = "Excomungado"
					prestigio_igreja = 0
					tolerancia_carne_monstro = 0.35
					paladar_nojos.erase("monstro")
					if not paladar_nojos.has("consagrada"):
						paladar_nojos.append("consagrada")
					paladar_gostos.erase("consagrada")
					mensagens.append("Sua fé se rompe nas trevas! A Catedral o expulsa — você se torna um Sacerdote Corrompido.")
		estagio_corrupcao = novo_estagio
		return {"subiu_estagio": true, "estagio": estagio_corrupcao, "mensagens": mensagens}
	return {"subiu_estagio": false, "estagio": estagio_corrupcao, "mensagens": mensagens}


func reduzir_corrupcao_fe(pontos: int) -> void:
	if not eh_sacerdote() or eh_sacerdote_corrompido() or pontos <= 0:
		return
	corrupcao_fe = maxi(0, corrupcao_fe - pontos)
	if corrupcao_fe < 20:
		estagio_corrupcao = 0
		cargo_igreja = "Clérigo Reconhecido"
		prestigio_igreja = 100
	elif corrupcao_fe < 45:
		estagio_corrupcao = 1
		cargo_igreja = "Clérigo Sob Suspeita"
		prestigio_igreja = 75
	elif corrupcao_fe < 70:
		estagio_corrupcao = 2
		cargo_igreja = "Clérigo Rebaixado"
		prestigio_igreja = 40
	else:
		estagio_corrupcao = 3
		cargo_igreja = "Clérigo Em Penitência"
		prestigio_igreja = 15


# ---------------------------------------------------------------- essências (5 slots fixos)

func essencias_preenchidas() -> int:
	var total := 0
	for e in essencias:
		if e != null:
			total += 1
	return total


func slots_livres() -> int:
	return essencias_slots_max - essencias_preenchidas()


func _indice_livre() -> int:
	for i in essencias.size():
		if essencias[i] == null:
			return i
	return -1


func quantidade_essencia(ess_id: String) -> int:
	var total := 0
	for e in essencias:
		if e != null and String(e) == ess_id:
			total += 1
	return total


func tem_essencia(ess_id: String) -> bool:
	return quantidade_essencia(ess_id) > 0


func essencia_em(slot: int) -> String:
	if slot < 0 or slot >= essencias.size() or essencias[slot] == null:
		return ""
	return String(essencias[slot])


func essencias_ativas() -> Array[Dictionary]:
	var lista: Array[Dictionary] = []
	var vistas: Dictionary = {}
	for e in essencias:
		if e == null:
			continue
		var ess_id := String(e)
		if vistas.has(ess_id):
			continue
		var ativa := EssenciaDB.ativa(ess_id)
		if ativa.is_empty():
			continue
		vistas[ess_id] = true
		lista.append({
			"id": ess_id,
			"nome": String(ativa.get("nome", "")),
			"custo": float(ativa.get("custo", 0.0)),
			"dica": String(ativa.get("dica", "")),
			"extracao": EssenciaDB.extracao(ess_id, self),
		})
	return lista


func conhece_essencia(ess_id: String) -> bool:
	return bool(essencias_conhecidas.get(ess_id, false))


func tem_passiva(nome_passiva: String) -> bool:
	for e in essencias:
		if e != null and EssenciaDB.passiva(String(e)) == nome_passiva:
			return true
	return false


func imune_panico() -> bool:
	return tem_essencia("cerbero")


func regenera_fora_combate() -> bool:
	return tem_essencia("cerbero")


func imune_veneno() -> bool:
	return tem_essencia("wyvern_noturno")


func imune_enraizamento() -> bool:
	return tem_essencia("ente_jovem")


func resistencia_sangramento_essencia() -> float:
	return 0.20 if tem_essencia("wyvern_noturno") else 0.0


func mitigacao_tronco_essencia() -> float:
	return 0.15 if tem_essencia("wyvern_noturno") else 0.0


func reflexo_corpo_a_corpo() -> float:
	return 0.15 if tem_essencia("javali_espinhos") else 0.0


func bonus_critico_membros_essencia() -> float:
	return 0.25 if tem_essencia("cacador_sem_rosto") else 0.0


func dano_espiritual_essencia() -> float:
	if not tem_essencia("espectro_bosque"):
		return 0.0
	return 3.0 + float(atributo_efetivo("INT")) * 0.35


func resistencia_sanidade_essencia() -> float:
	return 0.85 if tem_essencia("espectro_bosque") else 1.0


func absorver_essencia(ess_id: String) -> Dictionary:
	if not EssenciaDB.existe(ess_id):
		return {"ok": false, "texto": "Essência desconhecida."}
	var livre := _indice_livre()
	if livre < 0:
		return {"ok": false, "texto": "Todos os 5 slots estão selados. Só um Xamã na cidade remove essências."}
	var dados := EssenciaDB.dados(ess_id)
	var bonus: Dictionary = dados.get("bonus", {})
	for chave in bonus:
		match chave:
			"FOR":
				forca += int(bonus[chave])
			"VIT":
				vitalidade += int(bonus[chave])
			"AGI":
				agilidade += int(bonus[chave])
			"INT":
				inteligencia += int(bonus[chave])
			"PER":
				percepcao += int(bonus[chave])
	var ganho_alcance := 0
	var alc_ess := EssenciaDB.bonus_alcance(ess_id)
	if alc_ess > 0 and not bool(bonus_alcance_bosses.get(ess_id, false)) and bonus_alcance_essencia < MAX_BONUS_ALCANCE_ESSENCIA:
		ganho_alcance = mini(alc_ess, MAX_BONUS_ALCANCE_ESSENCIA - bonus_alcance_essencia)
		bonus_alcance_essencia += ganho_alcance
		bonus_alcance_bosses[ess_id] = true
	essencias[livre] = ess_id
	essencias_conhecidas[ess_id] = true
	hp_atual = minf(hp_maximo(), hp_atual + float(bonus.get("VIT", 0)) * 10.0)
	estamina_atual = minf(estamina_maxima(), estamina_atual + float(bonus.get("AGI", 0)) * 6.0)
	var corrupcao_msgs: Array = []
	if ess_id == "xama":
		corrupcao_msgs = adicionar_corrupcao_fe(15).get("mensagens", [])
	elif ess_id == "cerbero":
		corrupcao_msgs = adicionar_corrupcao_fe(25).get("mensagens", [])
	sincronizar_para_record()
	return {
		"ok": true,
		"slot": livre,
		"corrupcao_mensagens": corrupcao_msgs,
		"alcance": ganho_alcance,
		"texto": "%s absorve %s [%s]." % [nome, EssenciaDB.nome(ess_id), EssenciaDB.rank(ess_id)],
	}


func custo_remocao_essencia(ess_id: String) -> int:
	var copias := quantidade_essencia(ess_id)
	if copias <= 0:
		return 0
	return CUSTO_REMOCAO_BASE * int(pow(2.0, float(copias - 1)))


func remover_essencia_slot(slot_idx: int, ouro_disponivel: int, custo_override: int = -1) -> Dictionary:
	if slot_idx < 0 or slot_idx >= essencias.size() or essencias[slot_idx] == null:
		return {"ok": false, "custo_ouro": 0, "texto": "Slot vazio — nenhuma Essência para extrair."}
	var ess_id := String(essencias[slot_idx])
	var custo := custo_override if custo_override >= 0 else custo_remocao_essencia(ess_id)
	if ouro_disponivel >= 0 and ouro_disponivel < custo:
		return {"ok": false, "custo_ouro": custo, "texto": "Ouro insuficiente para extrair %s (%d Ouro)." % [EssenciaDB.nome(ess_id), custo]}
	var dados := EssenciaDB.dados(ess_id)
	var bonus: Dictionary = dados.get("bonus", {})
	for chave in bonus:
		match chave:
			"FOR":
				forca = maxi(1, forca - int(bonus[chave]))
			"VIT":
				vitalidade = maxi(1, vitalidade - int(bonus[chave]))
			"AGI":
				agilidade = maxi(1, agilidade - int(bonus[chave]))
			"INT":
				inteligencia = maxi(1, inteligencia - int(bonus[chave]))
			"PER":
				percepcao = maxi(1, percepcao - int(bonus[chave]))
	essencias[slot_idx] = null
	hp_atual = minf(hp_atual, hp_maximo())
	estamina_atual = minf(estamina_atual, estamina_maxima())
	sincronizar_para_record()
	return {
		"ok": true,
		"custo_ouro": custo,
		"essencia_id": ess_id,
		"slot": slot_idx,
		"texto": "Xamã extraiu %s do Slot %d de %s (-%d Ouro)." % [EssenciaDB.nome(ess_id), slot_idx + 1, nome, custo],
	}


func essencia_combina_build(ess_id: String) -> bool:
	if not EssenciaDB.existe(ess_id) or slots_livres() <= 0:
		return false
	if quantidade_essencia(ess_id) >= 2:
		return false
	match classe_id:
		"guerreiro":
			return ess_id in ["hobgoblin", "cerbero", "comum"]
		"ladino":
			return ess_id in ["comum", "cacador", "arqueiro"]
		"patrulheiro":
			return ess_id in ["arqueiro", "cacador", "comum"]
		"sacerdote":
			if ess_id == "xama":
				return eh_sacerdote_corrompido()
			return ess_id in ["arqueiro", "comum"]
	return ess_id == "comum"


func adicionar_saque_npc(entrada: Dictionary) -> Dictionary:
	if entrada == null or entrada.is_empty():
		return {}
	var copia := entrada.duplicate(true)
	var q := Inventory.quantidade(copia)
	Inventory.definir_quantidade(copia, q)
	for s in saque_obtido:
		if Inventory.podem_empilhar(s, copia):
			Inventory.definir_quantidade(s, Inventory.quantidade(s) + q)
			sincronizar_para_record()
			return s
	saque_obtido.append(copia)
	sincronizar_para_record()
	return copia


func remover_saque_npc(entrada: Dictionary, qtd := 1) -> bool:
	var idx := saque_obtido.find(entrada)
	if idx < 0:
		return false
	var atual := Inventory.quantidade(entrada)
	if atual <= qtd:
		saque_obtido.remove_at(idx)
	else:
		Inventory.definir_quantidade(entrada, atual - qtd)
	sincronizar_para_record()
	return true


func _atributos_chave_classe() -> Array[String]:
	match classe_id:
		"guerreiro":
			return ["FOR", "VIT"]
		"ladino":
			return ["AGI", "PER"]
		"patrulheiro":
			return ["PER", "AGI"]
		"sacerdote":
			return ["INT", "VIT"]
	return ["FOR", "VIT"]


func utilidade_item_para_classe(entrada: Dictionary) -> Dictionary:
	if entrada == null or entrada.is_empty():
		return {"util": false, "eh_upgrade": false, "delta_power": 0, "valor_base": 0, "valor_percebido": 0, "motivo": "Item inválido."}
	var iid := String(entrada.get("id", ""))
	if iid == "":
		return {"util": false, "eh_upgrade": false, "delta_power": 0, "valor_base": 0, "valor_percebido": 0, "motivo": "Item inválido."}
	if bool(entrada.get("amaldicoado", false)):
		return {"util": false, "eh_upgrade": false, "delta_power": 0, "valor_base": 0, "valor_percebido": 0, "motivo": "%s recusa itens amaldiçoados." % nome}
	if not bool(entrada.get("identificado", true)) or iid == "item_desconhecido":
		return {"util": false, "eh_upgrade": false, "delta_power": 0, "valor_base": 15, "valor_percebido": 10, "motivo": "%s prefere itens já identificados." % nome}

	var valor_base := ItemDB.valor_ouro(iid)
	if FoodDB.eh_comida(iid):
		var estado_c := String(entrada.get("estado", "Fresca"))
		if estado_c == "Estragada":
			return {"util": false, "eh_upgrade": false, "delta_power": 0, "valor_base": 1, "valor_percebido": 0, "motivo": "%s recusa comida estragada." % nome}
		if valor_base <= 0:
			valor_base = 16
		var mult_food := 1.0 if estado_c == "Fresca" else 0.70
		if bool(entrada.get("assada", false)):
			mult_food += 0.15
		var perc_f := maxi(4, roundi(float(valor_base) * mult_food * 0.75))
		return {"util": true, "eh_upgrade": false, "delta_power": 0, "valor_base": valor_base, "valor_percebido": perc_f, "motivo": ""}

	if iid == "pocao" and valor_base <= 0:
		valor_base = 35
	valor_base = maxi(5, valor_base)

	var dur_mult := Inventory.durabilidade_ratio(entrada) if ItemDB.tem_durabilidade(iid) else 1.0
	if Inventory.item_quebrado(entrada):
		dur_mult = 0.25
	var valor_ajustado := maxi(4, roundi(float(valor_base) * (0.45 + 0.55 * dur_mult)))

	if ItemDB.equipavel(iid):
		var slot_i := ItemDB.slot(iid)
		var req_cls: Array = ItemDB.dados(iid).get("classes", [])
		if not req_cls.is_empty() and not req_cls.has(classe_id):
			return {"util": false, "eh_upgrade": false, "delta_power": 0, "valor_base": valor_ajustado, "valor_percebido": roundi(float(valor_ajustado) * 0.45), "motivo": "%s (%s) não usa este equipamento." % [nome, classe_base]}
		if Inventory.slot_bloqueado_por_amputacao(slot_i, membros_intactos):
			return {"util": false, "eh_upgrade": false, "delta_power": 0, "valor_base": valor_ajustado, "valor_percebido": roundi(float(valor_ajustado) * 0.40), "motivo": "%s não pode equipar no slot %s." % [nome, String(ItemDB.NOMES_SLOTS.get(slot_i, slot_i))]}
		var delta_info := calcular_delta_total_power(entrada)
		var delta := int(delta_info.get("delta", 0))
		var eh_up := bool(delta_info.get("valido", false)) and delta > 0 and not Inventory.item_quebrado(entrada)
		var chaves_cls := _atributos_chave_classe()
		var bonus_i := ItemDB.bonus(iid)
		var afinidade := 0
		for ak in chaves_cls:
			afinidade += int(bonus_i.get(ak, 0))
		var mult_util := 0.80
		if eh_up:
			mult_util = 1.25 + clampf(float(delta) * 0.015, 0.0, 0.45) + float(afinidade) * 0.06
		elif afinidade > 0:
			mult_util = 0.95
		var valor_perc := maxi(5, roundi(float(valor_ajustado) * mult_util))
		return {
			"util": eh_up or afinidade > 0,
			"eh_upgrade": eh_up,
			"delta_power": delta,
			"valor_base": valor_ajustado,
			"valor_percebido": valor_perc,
			"motivo": "",
		}

	var mult_cons := 1.0 if (iid in ["pocao", "bandagem", "oleo_tocha", "tocha"]) else 0.70
	return {
		"util": iid in ["pocao", "bandagem", "oleo_tocha", "tocha"],
		"eh_upgrade": false,
		"delta_power": 0,
		"valor_base": valor_ajustado,
		"valor_percebido": maxi(4, roundi(float(valor_ajustado) * mult_cons)),
		"motivo": "",
	}


func tentar_auto_equipar_ia(entrada: Dictionary) -> Dictionary:
	if eh_protagonista or inventario == null or entrada == null or entrada.is_empty():
		return {"equipou": false, "delta_power": 0, "texto": ""}
	var iid := String(entrada.get("id", ""))
	if not ItemDB.equipavel(iid) or not bool(entrada.get("identificado", true)) or bool(entrada.get("amaldicoado", false)):
		return {"equipou": false, "delta_power": 0, "texto": ""}
	var util := utilidade_item_para_classe(entrada)
	if not bool(util.get("eh_upgrade", false)):
		return {"equipou": false, "delta_power": int(util.get("delta_power", 0)), "texto": ""}
	var slot_alvo := ItemDB.slot(iid)
	var antigo: Dictionary = inventario.entrada_equipada(slot_alvo).duplicate(true)
	var copia := entrada.duplicate(true)
	Inventory.definir_quantidade(copia, 1)
	inventario.mochila.append(copia)
	var res := inventario.equipar(copia, membros_intactos)
	if not bool(res.get("ok", false)):
		inventario.remover_entrada(copia, 1)
		return {"equipou": false, "delta_power": 0, "texto": ""}
	if not antigo.is_empty():
		var antigo_id := String(antigo.get("id", ""))
		for e_m in inventario.mochila:
			if String(e_m.get("id", "")) == antigo_id:
				var movido := inventario.extrair_unidade(e_m, 1)
				if not movido.is_empty():
					adicionar_saque_npc(movido)
				break
	atualizar_peso()
	sincronizar_para_record()
	var delta := int(util.get("delta_power", 0))
	return {
		"equipou": true,
		"delta_power": delta,
		"texto": "[IA] %s equipou automaticamente %s (+%d Total Power · agora %d)!" % [nome, ItemDB.nome(iid), delta, total_power()],
	}


func avaliar_proposta_negociacao(item_npc: Dictionary, itens_jogador: Array, ouro_jogador: int) -> Dictionary:
	var ouro_of := maxi(0, ouro_jogador)
	if item_npc == null or item_npc.is_empty():
		if itens_jogador.is_empty():
			return {"aceita": false, "modo": "invalido", "valor_pedido": 0, "valor_oferecido": 0, "delta_power_ganho": 0, "motivo": "Selecione um item para negociar."}
		if itens_jogador.size() > 1:
			return {"aceita": false, "modo": "venda", "valor_pedido": 0, "valor_oferecido": 0, "delta_power_ganho": 0, "motivo": "Para vender diretamente ao aliado, selecione 1 item por vez."}
		var ev := aceita_comprar_item(itens_jogador[0])
		var util_v := utilidade_item_para_classe(itens_jogador[0])
		return {
			"aceita": bool(ev.get("aceita", false)),
			"modo": "venda",
			"valor_pedido": int(ev.get("preco", 0)),
			"valor_oferecido": int(ev.get("preco", 0)),
			"delta_power_ganho": int(util_v.get("delta_power", 0)) if bool(util_v.get("eh_upgrade", false)) else 0,
			"motivo": String(ev.get("motivo", "")) if not bool(ev.get("aceita", false)) else "%s aceita comprar por %d Ouro." % [nome, int(ev.get("preco", 0))],
		}

	var util_npc := utilidade_item_para_classe(item_npc)
	var base_npc := maxi(5, int(util_npc.get("valor_base", ItemDB.valor_ouro(String(item_npc.get("id", ""))))))
	var mult_pedido := 1.15 if bool(util_npc.get("util", false)) else 0.90
	var valor_pedido := maxi(5, roundi(float(base_npc) * mult_pedido))

	var valor_oferecido := ouro_of
	var melhor_delta := 0
	for raw_it in itens_jogador:
		var it_j: Dictionary = raw_it
		if it_j.is_empty():
			continue
		if bool(it_j.get("amaldicoado", false)):
			return {"aceita": false, "modo": "troca", "valor_pedido": valor_pedido, "valor_oferecido": 0, "delta_power_ganho": 0, "motivo": "%s recusa receber itens amaldiçoados." % nome}
		var iid_j := String(it_j.get("id", ""))
		if FoodDB.eh_comida(iid_j) and String(it_j.get("estado", "Fresca")) == "Estragada":
			return {"aceita": false, "modo": "troca", "valor_pedido": valor_pedido, "valor_oferecido": 0, "delta_power_ganho": 0, "motivo": "%s recusa comida estragada na troca." % nome}
		var u_j := utilidade_item_para_classe(it_j)
		valor_oferecido += int(u_j.get("valor_percebido", 0))
		if bool(u_j.get("eh_upgrade", false)):
			melhor_delta = maxi(melhor_delta, int(u_j.get("delta_power", 0)))

	var modo_txt := "compra" if itens_jogador.is_empty() else "troca"
	if valor_oferecido <= 0:
		return {
			"aceita": false,
			"modo": modo_txt,
			"valor_pedido": valor_pedido,
			"valor_oferecido": 0,
			"delta_power_ganho": melhor_delta,
			"motivo": "%s avalia este item em ~%d Ouro. Ofereça ouro ou itens equivalentes." % [nome, valor_pedido],
		}

	if valor_oferecido >= valor_pedido:
		var extra_up := " (equipará upgrade +%d Poder!)" % melhor_delta if melhor_delta > 0 else ""
		return {
			"aceita": true,
			"modo": modo_txt,
			"valor_pedido": valor_pedido,
			"valor_oferecido": valor_oferecido,
			"delta_power_ganho": melhor_delta,
			"motivo": "%s considera a oferta justa (%d/%d g)%s." % [nome, valor_oferecido, valor_pedido, extra_up],
		}

	var falta := valor_pedido - valor_oferecido
	return {
		"aceita": false,
		"modo": modo_txt,
		"valor_pedido": valor_pedido,
		"valor_oferecido": valor_oferecido,
		"delta_power_ganho": melhor_delta,
		"motivo": "Oferta baixa para %s: avalia em %d g, mas sua oferta vale %d g (faltam +%d g)." % [nome, valor_pedido, valor_oferecido, falta],
	}


func aceita_comprar_item(entrada: Dictionary) -> Dictionary:
	if entrada.is_empty():
		return {"aceita": false, "preco": 0, "motivo": "Item inválido."}
	var iid := String(entrada.get("id", ""))
	if iid == "":
		return {"aceita": false, "preco": 0, "motivo": "Item desconhecido."}
	if bool(entrada.get("amaldicoado", false)):
		return {"aceita": false, "preco": 0, "motivo": "%s recusa comprar itens amaldiçoados." % nome}
	if FoodDB.eh_comida(iid):
		var estado_c := String(entrada.get("estado", "Fresca"))
		if estado_c == "Estragada":
			return {"aceita": false, "preco": 0, "motivo": "%s recusa comida estragada." % nome}
		var tags: Array = FoodDB.dados(iid).get("tags", [])
		for tg in tags:
			if paladar_nojos.has(String(tg)):
				return {"aceita": false, "preco": 0, "motivo": "%s tem nojo deste alimento." % nome}
	var preco := ItemDB.valor_ouro(iid)
	if preco <= 0 and FoodDB.eh_comida(iid):
		preco = 16
	elif preco <= 0 and iid == "pocao":
		preco = 35
	preco = maxi(4, preco)
	if ouro_pessoal < preco:
		return {"aceita": false, "preco": preco, "motivo": "%s só tem %d Ouro (precisa %d)." % [nome, ouro_pessoal, preco]}
	var slot_i := String(ItemDB.dados(iid).get("slot", ""))
	if slot_i != "":
		var req_cls: Array = ItemDB.dados(iid).get("classes", [])
		if not req_cls.is_empty() and not req_cls.has(classe_id):
			return {"aceita": false, "preco": preco, "motivo": "%s (%s) não usa este equipamento." % [nome, classe_base]}
		if slot_i == "mao_principal" and not membro_intacto("braco_dir"):
			return {"aceita": false, "preco": preco, "motivo": "%s não pode empunhar arma na mão principal." % nome}
		if slot_i == "mao_secundaria" and not membro_intacto("braco_esq"):
			return {"aceita": false, "preco": preco, "motivo": "%s não pode usar a mão secundária." % nome}
	return {"aceita": true, "preco": preco, "motivo": ""}


# ---------------------------------------------------------------- progressão

func xp_para_proximo() -> int:
	return 100 * nivel


func auto_distribuir_atributos_por_classe() -> String:
	if pontos_atributo <= 0:
		return ""
	var prioridades: Array[String] = ["VIT", "FOR"]
	match classe_id:
		"guerreiro":
			prioridades = ["VIT", "FOR"]
		"ladino":
			prioridades = ["AGI", "PER"]
		"patrulheiro":
			prioridades = ["PER", "AGI"]
		"sacerdote":
			prioridades = ["INT", "VIT"]
	var ganhos := {}
	var idx := 0
	while pontos_atributo > 0:
		var chave: String = prioridades[idx % prioridades.size()]
		if not gastar_ponto(chave):
			break
		ganhos[chave] = int(ganhos.get(chave, 0)) + 1
		idx += 1
	var partes: Array[String] = []
	for k in prioridades:
		if int(ganhos.get(k, 0)) > 0:
			partes.append("+%d %s" % [int(ganhos[k]), k])
	return ", ".join(partes)


func ganhar_xp(variante: String, valor_cheio: int) -> Dictionary:
	var conhecida := int(bestiario_abatidos.get(variante, 0))
	bestiario_abatidos[variante] = conhecida + 1
	var novo := conhecida == 0
	var ganho := valor_cheio if novo else 1
	if raca_id == "humano":
		ganho = maxi(ganho, roundi(float(ganho) * 1.15))
	xp += ganho
	var niveis := 0
	while xp >= xp_para_proximo():
		xp -= xp_para_proximo()
		nivel += 1
		pontos_atributo += 2
		hp_atual = minf(hp_maximo(), hp_atual + hp_maximo() * 0.25)
		estamina_atual = minf(estamina_maxima(), estamina_atual + estamina_maxima() * 0.25)
		niveis += 1
	var auto_upou := false
	var resumo_auto := ""
	if niveis > 0 and not eh_protagonista:
		resumo_auto = auto_distribuir_atributos_por_classe()
		auto_upou = true
	sincronizar_para_record()
	return {
		"ganho": ganho,
		"novo": novo,
		"niveis": niveis,
		"auto_upou": auto_upou,
		"resumo_auto": resumo_auto,
		"poder_total": total_power(),
	}


func gastar_ponto(chave: String) -> bool:
	if pontos_atributo <= 0:
		return false
	match chave:
		"FOR":
			forca += 1
		"VIT":
			vitalidade += 1
			hp_atual = minf(hp_maximo(), hp_atual + 10.0)
		"AGI":
			agilidade += 1
			estamina_atual = minf(estamina_maxima(), estamina_atual + 6.0)
		"INT":
			inteligencia += 1
		"PER":
			percepcao += 1
		_:
			return false
	pontos_atributo -= 1
	sincronizar_para_record()
	return true


# ---------------------------------------------------------------- ferimentos e anatomia (6 regiões)

func tem_ferimento(fer_id: String) -> bool:
	return ferimentos.has(fer_id)


func aplicar_ferimento(fer_id: String, turnos := 4, parte_id := "") -> void:
	var alvo := parte_id
	if alvo == "" or not PARTES_ANATOMICAS.has(alvo):
		if fer_id == "fratura":
			alvo = "perna_dir" if membro_intacto("perna_dir") else "tronco"
		else:
			alvo = "tronco"
	if fer_id == "sangramento":
		ferimentos["sangramento"] = maxi(int(ferimentos.get("sangramento", 0)), turnos)
		if not membros_intactos.has(alvo) or membro_intacto(alvo):
			var atual_m: Dictionary = ferimentos_por_membro.get(alvo, {})
			ferimentos_por_membro[alvo] = {"tipo": "sangramento", "turnos": maxi(int(atual_m.get("turnos", 0)), turnos)}
			integridade_membros[alvo] = minf(float(integridade_membros.get(alvo, 1.0)), 0.68)
	elif fer_id == "fratura":
		ferimentos["fratura"] = true
		reducao_movimento = 1
		if not membros_intactos.has(alvo) or membro_intacto(alvo):
			ferimentos_por_membro[alvo] = {"tipo": "fratura", "turnos": 0}
			integridade_membros[alvo] = minf(float(integridade_membros.get(alvo, 1.0)), 0.34)
	elif fer_id == "infeccao":
		ferimentos["infeccao"] = true
		if not membros_intactos.has(alvo) or membro_intacto(alvo):
			ferimentos_por_membro[alvo] = {"tipo": "infeccao", "turnos": 0}
			integridade_membros[alvo] = minf(float(integridade_membros.get(alvo, 1.0)), 0.58)


func registrar_dano_membro(parte_id: String, fracao_dano: float, ferimento_tipo := "", turnos := 4) -> void:
	var alvo := parte_id if PARTES_ANATOMICAS.has(parte_id) else "tronco"
	if membros_intactos.has(alvo) and not membro_intacto(alvo):
		alvo = "tronco"
	var atual := float(integridade_membros.get(alvo, 1.0))
	var novo := clampf(atual - clampf(fracao_dano, 0.05, 0.85), 0.10, 1.0)
	integridade_membros[alvo] = novo
	if ferimento_tipo != "":
		aplicar_ferimento(ferimento_tipo, turnos, alvo)


func curar_ferimento(fer_id: String) -> bool:
	var chaves_limpar: Array[String] = []
	for k in ferimentos_por_membro:
		var info: Dictionary = ferimentos_por_membro[k]
		if String(info.get("tipo", "")) == fer_id:
			chaves_limpar.append(String(k))
	for k in chaves_limpar:
		ferimentos_por_membro.erase(k)
	if fer_id == "fratura":
		if not ferimentos.has("fratura"):
			return false
		ferimentos.erase("fratura")
		reducao_movimento = 0
		return true
	if ferimentos.has(fer_id):
		ferimentos.erase(fer_id)
		return true
	return false


func curar_ferimento_leve() -> String:
	for fid in ["sangramento", "infeccao"]:
		if ferimentos.has(fid):
			curar_ferimento(fid)
			return fid
	return ""


func ferimentos_texto() -> String:
	var nomes: Array[String] = []
	if ferimentos.has("sangramento"):
		nomes.append("Sangramento (%dt)" % int(ferimentos["sangramento"]))
	if ferimentos.has("fratura"):
		nomes.append("Fratura")
	if ferimentos.has("infeccao"):
		nomes.append("Infecção")
	return "Nenhum" if nomes.is_empty() else ", ".join(nomes)


func contar_item_mochila(item_id: String) -> int:
	if inventario == null:
		return 0
	return inventario.contar(item_id)


func estado_anatomico(parte_id: String) -> Dictionary:
	var pid := parte_id if PARTES_ANATOMICAS.has(parte_id) else "tronco"
	var nome_p := String(NOMES_ANATOMIA.get(pid, pid))
	if membros_intactos.has(pid) and not membro_intacto(pid):
		var penalidade := ""
		if pid == "braco_dir":
			penalidade = " (Slot de Mão Principal bloqueado)"
		elif pid == "braco_esq":
			penalidade = " (Slot de Mão Secundária bloqueado)"
		elif pid == "perna_esq" or pid == "perna_dir":
			penalidade = " (Incapaz de usar botas/equipamentos de pé; -2m movimento)"
		return {
			"parte_id": pid,
			"nome": nome_p,
			"nivel": "amputado",
			"integridade": 0.0,
			"cor": Color(0.14, 0.14, 0.17, 0.96),
			"status_curto": "Amputado",
			"detalhe": "%s: Amputado%s" % [nome_p, penalidade],
			"pode_tratar": false,
			"ferimento": "",
			"turnos": 0,
			"cicatriz": "",
		}

	var integ := clampf(float(integridade_membros.get(pid, 1.0)), 0.0, 1.0)
	var fer_m: Dictionary = ferimentos_por_membro.get(pid, {})
	var tipo_fer := String(fer_m.get("tipo", ""))
	var turnos_fer := int(fer_m.get("turnos", 0))
	var cicatriz := String(cicatrizes_membros.get(pid, ""))
	var hp_ratio := hp_atual / maxf(1.0, hp_maximo())

	# Sincroniza ferimentos globais no tronco caso ainda não mapeados em membro específico
	if pid == "tronco" and tipo_fer == "":
		if ferimentos.has("sangramento"):
			tipo_fer = "sangramento"
			turnos_fer = int(ferimentos.get("sangramento", 0))
		elif ferimentos.has("infeccao"):
			tipo_fer = "infeccao"

	var nivel_estado := "intacto"
	var cor := Color(0.28, 0.66, 0.38, 0.94)
	var status_curto := "Intacto"
	var detalhes: Array[String] = []

	if tipo_fer == "sangramento":
		detalhes.append("Sangrando (%d turnos)" % maxi(1, turnos_fer))
	elif tipo_fer == "fratura":
		detalhes.append("Fraturado (-1m movimento)")
	elif tipo_fer == "infeccao":
		detalhes.append("Infectado")
	if cicatriz != "":
		detalhes.append("Cicatriz antiga: %s" % cicatriz)

	var eh_critico := integ <= 0.38 or tipo_fer == "fratura" or cicatriz != "" or (pid == "tronco" and (hp_ratio <= 0.30 or sangramento_grave))
	var eh_ferido := integ < 0.85 or tipo_fer != "" or (pid == "tronco" and hp_ratio < 0.72)

	if eh_critico:
		nivel_estado = "critico"
		cor = Color(0.84, 0.20, 0.18, 0.96)
		status_curto = "Crítico"
	elif eh_ferido:
		nivel_estado = "ferido"
		cor = Color(0.90, 0.60, 0.18, 0.96)
		status_curto = "Sangrando" if tipo_fer == "sangramento" else "Ferido"

	var pct := roundi(integ * 100.0)
	var detalhe_txt := ""
	if detalhes.is_empty():
		if nivel_estado == "intacto":
			detalhe_txt = "%s: Intacto (%d%% integridade)" % [nome_p, pct]
		else:
			detalhe_txt = "%s: %s (%d%% integridade)" % [nome_p, status_curto, pct]
	else:
		detalhe_txt = "%s: %s (%d%%)" % [nome_p, " · ".join(detalhes), pct]

	var pode_tratar := nivel_estado != "intacto"
	return {
		"parte_id": pid,
		"nome": nome_p,
		"nivel": nivel_estado,
		"integridade": integ,
		"cor": cor,
		"status_curto": status_curto,
		"detalhe": detalhe_txt,
		"pode_tratar": pode_tratar,
		"ferimento": tipo_fer,
		"turnos": turnos_fer,
		"cicatriz": cicatriz,
	}


func resumo_anatomia() -> Dictionary:
	var res := {}
	for pid in PARTES_ANATOMICAS:
		res[pid] = estado_anatomico(pid)
	return res


func aplicar_consumivel_no_membro(item_id: String, parte_id: String) -> Dictionary:
	if not PARTES_ANATOMICAS.has(parte_id):
		return {"ok": false, "texto": "Parte do corpo inválida."}
	var nome_p := String(NOMES_ANATOMIA.get(parte_id, parte_id))
	if membros_intactos.has(parte_id) and not membro_intacto(parte_id):
		return {"ok": false, "texto": "%s foi amputado — consumíveis não restauram membros decepados." % nome_p}

	var est := estado_anatomico(parte_id)
	if not bool(est.get("pode_tratar", false)):
		return {"ok": false, "texto": "%s já está intacto." % nome_p}

	if item_id == "bandagem":
		if inventario == null or inventario.contar("bandagem") <= 0:
			return {"ok": false, "texto": "Sem Bandagem Limpa na mochila."}
		inventario.remover("bandagem", 1)
		atualizar_peso()
		var fer_antigo: Dictionary = ferimentos_por_membro.get(parte_id, {})
		var tipo_antigo := String(fer_antigo.get("tipo", ""))
		ferimentos_por_membro.erase(parte_id)
		# Atualiza mapa global de ferimentos caso nenhum outro membro mantenha o mesmo ferimento
		if tipo_antigo != "":
			var ainda_tem := false
			for k in ferimentos_por_membro:
				if String(ferimentos_por_membro[k].get("tipo", "")) == tipo_antigo:
					ainda_tem = true
					break
			if not ainda_tem:
				curar_ferimento(tipo_antigo)
		elif parte_id == "tronco" and ferimentos.has("sangramento"):
			curar_ferimento("sangramento")
		estabilizar_trauma()
		integridade_membros[parte_id] = clampf(float(integridade_membros.get(parte_id, 1.0)) + 0.48, 0.0, 1.0)
		var cura_hp := minf(8.0, hp_maximo() - hp_atual)
		hp_atual = minf(hp_maximo(), hp_atual + cura_hp)
		var extra := " (sangramento estancado)" if tipo_antigo == "sangramento" else ""
		return {
			"ok": true,
			"item": "bandagem",
			"parte": parte_id,
			"texto": "%s aplicou Bandagem em %s%s (+%d Vida)." % [nome, nome_p, extra, roundi(cura_hp)],
		}

	if item_id == "pocao":
		if em_combate:
			return {"ok": false, "texto": "Poções só podem ser usadas fora de combate. Use Bandagem no membro!"}
		if pocoes <= 0:
			return {"ok": false, "texto": "Sem Poções de Cura disponíveis."}
		pocoes -= 1
		var cura := roundf(hp_maximo() * 0.40)
		hp_atual = minf(hp_maximo(), hp_atual + cura)
		ferimentos_por_membro.erase(parte_id)
		integridade_membros[parte_id] = 1.0
		for pid in PARTES_ANATOMICAS:
			if not membros_intactos.has(pid) or membro_intacto(pid):
				integridade_membros[pid] = clampf(float(integridade_membros.get(pid, 1.0)) + 0.30, 0.0, 1.0)
		curar_ferimento_leve()
		estabilizar_trauma()
		return {
			"ok": true,
			"item": "pocao",
			"parte": parte_id,
			"texto": "%s usou Poção de Cura em %s (+%d Vida)." % [nome, nome_p, roundi(cura)],
		}

	return {"ok": false, "texto": "Consumível incompatível para tratamento anatômico."}

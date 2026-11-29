extends SceneTree
## Simulador headless de balanceamento para No Return: Labyrinth (Andar 1).
## Execução:
##   Godot_v4.7.2-stable_win64_console.exe --headless --path . --script res://tools/BalanceSimulator.gd
## Gera: res://tools/balance_report.json

const TOTAL_EXPEDICOES := 1000
const DIFICULDADE_ID := "facil" # Baseline 1.0x (dreno 1.0, escala inimigos 1.0)
const SAIDA_JSON := "res://tools/balance_report.json"

const CLASSES_ATIVAS: Array[String] = ["guerreiro", "ladino", "patrulheiro", "sacerdote"]

const COMPOSICOES := [
	{"id": "solo_guerreiro", "protagonista": "guerreiro", "aliados": []},
	{"id": "solo_ladino", "protagonista": "ladino", "aliados": []},
	{"id": "solo_patrulheiro", "protagonista": "patrulheiro", "aliados": []},
	{"id": "solo_sacerdote", "protagonista": "sacerdote", "aliados": []},
	{"id": "duo_tanque_dps", "protagonista": "guerreiro", "aliados": ["ladino"]},
	{"id": "duo_util_suporte", "protagonista": "patrulheiro", "aliados": ["sacerdote"]},
	{"id": "trio_sem_suporte", "protagonista": "guerreiro", "aliados": ["ladino", "patrulheiro"]},
	{"id": "trio_sem_tanque", "protagonista": "ladino", "aliados": ["patrulheiro", "sacerdote"]},
	{"id": "party_completa_balanceada", "protagonista": "guerreiro", "aliados": ["ladino", "patrulheiro", "sacerdote"]},
	{"id": "party_duplo_dps", "protagonista": "guerreiro", "aliados": ["ladino", "ladino", "sacerdote"]},
]

const ATRIBUTO_PRIMARIO := {
	"guerreiro": ["VIT", "FOR", "AGI"],
	"ladino": ["AGI", "FOR", "PER"],
	"patrulheiro": ["PER", "AGI", "VIT"],
	"sacerdote": ["INT", "VIT", "FOR"],
}

var _run_script: GDScript = null


func _init() -> void:
	_run_script = load("res://scripts/core/run_state.gd") as GDScript
	var inicio_ms := Time.get_ticks_msec()
	var relatorio := _rodar_simulacao()
	relatorio["tempo_execucao_ms"] = Time.get_ticks_msec() - inicio_ms

	var json_str := JSON.stringify(relatorio, "\t")
	var arquivo := FileAccess.open(SAIDA_JSON, FileAccess.WRITE)
	if arquivo != null:
		arquivo.store_string(json_str)
		arquivo.close()
		print("[BalanceSimulator] Relatório gravado em %s (%d ms)." % [SAIDA_JSON, int(relatorio["tempo_execucao_ms"])])
	else:
		push_error("[BalanceSimulator] Falha ao gravar %s" % SAIDA_JSON)

	_imprimir_resumo(relatorio)
	quit(0)


func _rodar_simulacao() -> Dictionary:
	# Acumuladores globais
	var por_dia: Dictionary = {}
	for d in range(1, Consts.DIAS_TOTAL + 1):
		por_dia[str(d)] = {
			"alcancaram_dia": 0,
			"mortes_no_dia": 0,
			"vitorias_no_dia": 0,
			"fugas_combate_no_dia": 0,
			"combates_no_dia": 0,
			"taxa_sobrevivencia_dia_pct": 0.0,
			"taxa_morte_dia_pct": 0.0,
		}

	var por_classe: Dictionary = {}
	for cid in CLASSES_ATIVAS:
		por_classe[cid] = {
			"instancias_totais": 0,
			"mortes": 0,
			"sobreviventes": 0,
			"amputacoes_totais": 0,
			"taxa_mortalidade_pct": 0.0,
			"media_amputacoes": 0.0,
			"causas_morte": {
				"dano_direto": 0,
				"sangramento": 0,
				"fome": 0,
				"sanidade": 0,
				"cerbero": 0,
			},
		}

	var causas_expedicao := {
		"dano_direto": 0,
		"sangramento": 0,
		"fome": 0,
		"sanidade": 0,
		"cerbero": 0,
	}
	var causas_individuais := {
		"dano_direto": 0,
		"sangramento": 0,
		"fome": 0,
		"sanidade": 0,
		"cerbero": 0,
	}

	var por_composicao: Dictionary = {}
	for comp in COMPOSICOES:
		por_composicao[String(comp["id"])] = {
			"expedicoes": 0,
			"vitorias": 0,
			"fugas_estrategicas": 0,
			"mortes": 0,
			"cerbero_encontros": 0,
			"cerbero_derrotado": 0,
			"taxa_vitoria_pct": 0.0,
			"taxa_vitoria_ou_fuga_pct": 0.0,
			"media_dia_final": 0.0,
			"soma_dias": 0,
			"media_amputacoes_party": 0.0,
			"soma_amputacoes": 0,
			"media_essencias_party": 0.0,
			"soma_essencias": 0,
		}

	var total_vitorias := 0
	var total_fugas_estrategicas := 0
	var total_mortes := 0
	var total_combates := 0
	var total_turnos_combate := 0
	var combates_vitoria := 0
	var combates_fuga := 0
	var combates_derrota := 0
	var combates_por_tipo := {
		"goblin_comum_grupo": {"qtd": 0, "turnos": 0, "vitorias": 0, "fugas": 0, "derrotas": 0},
		"goblin_especial": {"qtd": 0, "turnos": 0, "vitorias": 0, "fugas": 0, "derrotas": 0},
		"hobgoblin": {"qtd": 0, "turnos": 0, "vitorias": 0, "fugas": 0, "derrotas": 0},
		"cerbero": {"qtd": 0, "turnos": 0, "vitorias": 0, "fugas": 0, "derrotas": 0},
	}

	var runs_por_comp := int(TOTAL_EXPEDICOES / COMPOSICOES.size())
	var seed_base := 20261129
	var run_idx := 0

	for comp in COMPOSICOES:
		var comp_id := String(comp["id"])
		var cstat: Dictionary = por_composicao[comp_id]
		for _k in runs_por_comp:
			run_idx += 1
			var res := _simular_expedicao(comp, seed_base + run_idx * 997)
			cstat["expedicoes"] = int(cstat["expedicoes"]) + 1
			var dia_fim := clampi(int(res["dia_final"]), 1, Consts.DIAS_TOTAL)
			cstat["soma_dias"] = int(cstat["soma_dias"]) + dia_fim
			cstat["soma_amputacoes"] = int(cstat["soma_amputacoes"]) + int(res["amputacoes_expedicao"])
			cstat["soma_essencias"] = int(cstat["soma_essencias"]) + int(res["essencias_absorvidas"])
			if bool(res["cerbero_encontrado"]):
				cstat["cerbero_encontros"] = int(cstat["cerbero_encontros"]) + 1
			if bool(res["cerbero_morto"]):
				cstat["cerbero_derrotado"] = int(cstat["cerbero_derrotado"]) + 1

			for d in range(1, dia_fim + 1):
				var dd: Dictionary = por_dia[str(d)]
				dd["alcancaram_dia"] = int(dd["alcancaram_dia"]) + 1

			var combate_dias: Dictionary = res["combates_por_dia"]
			var fuga_dias: Dictionary = res["fugas_por_dia"]
			for d_chave in combate_dias:
				var dd2: Dictionary = por_dia[String(d_chave)]
				dd2["combates_no_dia"] = int(dd2["combates_no_dia"]) + int(combate_dias[d_chave])
			for d_chave2 in fuga_dias:
				var dd3: Dictionary = por_dia[String(d_chave2)]
				dd3["fugas_combate_no_dia"] = int(dd3["fugas_combate_no_dia"]) + int(fuga_dias[d_chave2])

			var desfecho := String(res["desfecho"])
			match desfecho:
				"vitoria":
					total_vitorias += 1
					cstat["vitorias"] = int(cstat["vitorias"]) + 1
					var dd_v: Dictionary = por_dia[str(dia_fim)]
					dd_v["vitorias_no_dia"] = int(dd_v["vitorias_no_dia"]) + 1
				"fuga":
					total_fugas_estrategicas += 1
					cstat["fugas_estrategicas"] = int(cstat["fugas_estrategicas"]) + 1
					var dd_f: Dictionary = por_dia[str(dia_fim)]
					dd_f["vitorias_no_dia"] = int(dd_f["vitorias_no_dia"]) + 1
				_:
					total_mortes += 1
					cstat["mortes"] = int(cstat["mortes"]) + 1
					var dd_m: Dictionary = por_dia[str(dia_fim)]
					dd_m["mortes_no_dia"] = int(dd_m["mortes_no_dia"]) + 1
					var causa_exp := String(res["causa_morte_protagonista"])
					if causas_expedicao.has(causa_exp):
						causas_expedicao[causa_exp] = int(causas_expedicao[causa_exp]) + 1

			# Telemetria por integrante / classe
			for m_info in res["integrantes"]:
				var cid := String(m_info["classe_id"])
				if not por_classe.has(cid):
					continue
				var cl: Dictionary = por_classe[cid]
				cl["instancias_totais"] = int(cl["instancias_totais"]) + 1
				cl["amputacoes_totais"] = int(cl["amputacoes_totais"]) + int(m_info["amputacoes"])
				if bool(m_info["vivo"]):
					cl["sobreviventes"] = int(cl["sobreviventes"]) + 1
				else:
					cl["mortes"] = int(cl["mortes"]) + 1
					var c_ind := String(m_info["causa_morte"])
					if causas_individuais.has(c_ind):
						causas_individuais[c_ind] = int(causas_individuais[c_ind]) + 1
					var cl_causas: Dictionary = cl["causas_morte"]
					if cl_causas.has(c_ind):
						cl_causas[c_ind] = int(cl_causas[c_ind]) + 1

			# Telemetria de combates
			for c_log in res["combates"]:
				total_combates += 1
				var t_c := int(c_log["turnos"])
				total_turnos_combate += t_c
				var tipo_c := String(c_log["tipo"])
				var des_c := String(c_log["resultado"])
				if des_c == "vitoria":
					combates_vitoria += 1
				elif des_c == "fuga":
					combates_fuga += 1
				else:
					combates_derrota += 1
				if combates_por_tipo.has(tipo_c):
					var ct: Dictionary = combates_por_tipo[tipo_c]
					ct["qtd"] = int(ct["qtd"]) + 1
					ct["turnos"] = int(ct["turnos"]) + t_c
					if des_c == "vitoria":
						ct["vitorias"] = int(ct["vitorias"]) + 1
					elif des_c == "fuga":
						ct["fugas"] = int(ct["fugas"]) + 1
					else:
						ct["derrotas"] = int(ct["derrotas"]) + 1

	# Finalizar percentuais e médias
	for d_k in por_dia:
		var dd: Dictionary = por_dia[d_k]
		var alc := maxi(1, int(dd["alcancaram_dia"]))
		var mortes_d := int(dd["mortes_no_dia"])
		dd["taxa_morte_dia_pct"] = _arred(float(mortes_d) * 100.0 / float(alc))
		dd["taxa_sobrevivencia_dia_pct"] = _arred(float(alc - mortes_d) * 100.0 / float(alc))

	for cid in por_classe:
		var cl: Dictionary = por_classe[cid]
		var tot := maxi(1, int(cl["instancias_totais"]))
		cl["taxa_mortalidade_pct"] = _arred(float(cl["mortes"]) * 100.0 / float(tot))
		cl["media_amputacoes"] = _arred(float(cl["amputacoes_totais"]) / float(tot), 3)

	for comp_k in por_composicao:
		var cs: Dictionary = por_composicao[comp_k]
		var exps := maxi(1, int(cs["expedicoes"]))
		cs["taxa_vitoria_pct"] = _arred(float(cs["vitorias"]) * 100.0 / float(exps))
		cs["taxa_vitoria_ou_fuga_pct"] = _arred(float(int(cs["vitorias"]) + int(cs["fugas_estrategicas"])) * 100.0 / float(exps))
		cs["media_dia_final"] = _arred(float(cs["soma_dias"]) / float(exps))
		cs["media_amputacoes_party"] = _arred(float(cs["soma_amputacoes"]) / float(exps))
		cs["media_essencias_party"] = _arred(float(cs["soma_essencias"]) / float(exps))
		cs.erase("soma_dias")
		cs.erase("soma_amputacoes")
		cs.erase("soma_essencias")

	for tipo_k in combates_por_tipo:
		var ct: Dictionary = combates_por_tipo[tipo_k]
		var q := maxi(1, int(ct["qtd"]))
		ct["media_turnos"] = _arred(float(ct["turnos"]) / float(q))
		ct["taxa_vitoria_pct"] = _arred(float(ct["vitorias"]) * 100.0 / float(q))

	var principal_causa_exp := _maior_chave(causas_expedicao)
	var principal_causa_ind := _maior_chave(causas_individuais)

	return {
		"meta": {
			"total_expedicoes": run_idx,
			"dificuldade": DIFICULDADE_ID,
			"escala_inimigos": GoblinDB.escala_de(DIFICULDADE_ID),
			"dreno_sobrevivencia": float(GameDB.dificuldade(DIFICULDADE_ID).get("dreno", 1.0)),
			"dias_totais": Consts.DIAS_TOTAL,
			"turnos_por_dia": Consts.TURNOS_POR_DIA,
			"classes_ativas": CLASSES_ATIVAS,
			"composicoes_testadas": COMPOSICOES.size(),
		},
		"resumo_global": {
			"vitorias": total_vitorias,
			"fugas_estrategicas": total_fugas_estrategicas,
			"mortes": total_mortes,
			"taxa_vitoria_pct": _arred(float(total_vitorias) * 100.0 / float(maxi(1, run_idx))),
			"taxa_vitoria_ou_fuga_pct": _arred(float(total_vitorias + total_fugas_estrategicas) * 100.0 / float(maxi(1, run_idx))),
			"taxa_morte_pct": _arred(float(total_mortes) * 100.0 / float(maxi(1, run_idx))),
			"principal_causa_morte_expedicao": principal_causa_exp,
			"principal_causa_morte_individual": principal_causa_ind,
			"total_combates": total_combates,
			"media_turnos_por_combate": _arred(float(total_turnos_combate) / float(maxi(1, total_combates))),
			"combates_vitoria_pct": _arred(float(combates_vitoria) * 100.0 / float(maxi(1, total_combates))),
			"combates_fuga_pct": _arred(float(combates_fuga) * 100.0 / float(maxi(1, total_combates))),
			"combates_derrota_pct": _arred(float(combates_derrota) * 100.0 / float(maxi(1, total_combates))),
		},
		"por_dia": por_dia,
		"por_classe": por_classe,
		"causas_morte": {
			"expedicao_protagonista": causas_expedicao,
			"todos_integrantes": causas_individuais,
		},
		"combates_por_tipo": combates_por_tipo,
		"por_composicao": por_composicao,
	}


func _simular_expedicao(comp: Dictionary, semente: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = semente

	var run: Node = Node.new()
	run.set_script(_run_script)
	run.dificuldade_id = DIFICULDADE_ID
	run.classe_id = String(comp["protagonista"])
	var aliados: Array[String] = []
	for a in comp["aliados"]:
		aliados.append(String(a))
	run.aliados_classes = aliados
	run.iniciar_run()

	var cav := Caverna.criar(semente)
	run.caverna = cav
	run.posicao = cav.spawn
	if run.expedition != null:
		run.expedition.seed_mapa = semente
		run.expedition.definir_posicao(cav.spawn)

	var povoamento := GoblinDB.povoar(cav, rng, DIFICULDADE_ID)
	var pool_inimigos: Array[Inimigo] = []
	for raw_e in povoamento.get("inimigos", []):
		if raw_e is Inimigo:
			pool_inimigos.append(raw_e)
	var total_armadilhas := Array(povoamento.get("armadilhas", [])).size()

	# Calcular fração real de terreno iluminado naturalmente na caverna gerada
	var total_chao := maxi(1, cav.total_chao())
	var chao_iluminado := 0
	for y in cav.altura:
		for x in cav.largura:
			var c := Vector2i(x, y)
			if cav.eh_andavel(c) and cav.iluminado_naturalmente(c):
				chao_iluminado += 1
	var prob_luz_natural := clampf(float(chao_iluminado) / float(total_chao), 0.08, 0.45)

	# Rastreamento por integrante
	var causas_morte_id: Dictionary = {}
	var turnos_colapso_san: Dictionary = {}
	var grupo_inicial: Array[PlayerCharacter] = run.party().duplicate()
	for m in grupo_inicial:
		causas_morte_id[m.id] = ""
		turnos_colapso_san[m.id] = 0

	var combates_log: Array[Dictionary] = []
	var combates_por_dia: Dictionary = {}
	var fugas_por_dia: Dictionary = {}
	var cerbero_encontrado := false
	var cerbero_morto := false
	var essencias_absorvidas := 0
	var desfecho := ""
	var causa_protagonista := ""
	var turnos_desde_combate := 0
	var fogueira_ativa_turnos := 0

	# Loop de 7 dias (336 turnos)
	while not run.clock.finalizado():
		var prot: PlayerCharacter = run.protagonista()
		if prot == null or not prot.esta_vivo():
			desfecho = "morte"
			if causa_protagonista == "":
				causa_protagonista = String(causas_morte_id.get(prot.id, "dano_direto")) if prot != null else "dano_direto"
			break

		var dia_atual: int = run.clock.dia()

		# 1. Gestão pré-turno: óleo de tocha, comida, poções, apoio do sacerdote, descanso
		_gerenciar_suprimentos_e_cura(run, rng, fogueira_ativa_turnos > 0)

		# Verificar necessidade de descanso (12h = 24 turnos) quando cansaço >= 78%
		var surv_prot: SurvivalState = run.survival_de(prot)
		if surv_prot != null and surv_prot.cansaco >= 78.0:
			var perto_fog_desc := fogueira_ativa_turnos > 0
			if not perto_fog_desc and _consumir_oleo_grupo(run):
				perto_fog_desc = true
				fogueira_ativa_turnos = 6
			for m in run.party_vivos():
				var sm: SurvivalState = run.survival_de(m)
				if sm == null:
					continue
				var ev_d := sm.descansar(m, perto_fog_desc)
				if m.hp_atual <= 0.0:
					var cm := "fome" if bool(ev_d.get("fome_critica", false)) else "dano_direto"
					_registrar_baixa(run, m, cm, causas_morte_id)
				if m.inventario != null:
					m.inventario.envelhecer_comidas(SurvivalState.DESCANSO_TURNOS)
			run.sincronizar_tocha_grupo(surv_prot.tocha)
			run.clock.avancar(SurvivalState.DESCANSO_TURNOS)
			fogueira_ativa_turnos = maxi(0, fogueira_ativa_turnos - SurvivalState.DESCANSO_TURNOS)
			if not prot.esta_vivo():
				desfecho = "morte"
				causa_protagonista = String(causas_morte_id.get(prot.id, "fome"))
				break
			continue

		# 2. Passo de exploração (simula 1 turno andando pela caverna + luz natural)
		var em_luz_nat := rng.randf() < prob_luz_natural
		var perto_fog := fogueira_ativa_turnos > 0
		var passos_turno := prot.movimento_maximo_turno()
		for m in run.party_vivos():
			var sm: SurvivalState = run.survival_de(m)
			if sm == null:
				continue
			for _p in passos_turno:
				sm.gastar_fome_passo(m)
				m.estamina_atual = maxf(0.0, m.estamina_atual - Consts.ESTAMINA_POR_METRO)
			var ev := sm.processar_turno(m, true, 0.0, true, em_luz_nat or perto_fog, perto_fog)
			sm.recuperar_estamina_fim_turno(m)
			if m.inventario != null:
				m.inventario.envelhecer_comidas(1)
			if m.hp_atual <= 0.0:
				var c_surv := "fome" if bool(ev.get("fome_critica", false)) else "dano_direto"
				_registrar_baixa(run, m, c_surv, causas_morte_id)
				continue
			# Sangramento fora de combate
			if m.ferimentos.has("sangramento"):
				var dano_s := 5.0 if m.sangramento_grave else 3.0
				m.hp_atual = maxf(0.0, m.hp_atual - dano_s)
				var rest_s := int(m.ferimentos.get("sangramento", 0)) - 1
				if rest_s <= 0:
					m.ferimentos.erase("sangramento")
					m.estabilizar_trauma()
				else:
					m.ferimentos["sangramento"] = rest_s
				if m.hp_atual <= 0.0:
					_registrar_baixa(run, m, "sangramento", causas_morte_id)
					continue
			# Colapso de Sanidade prolongado (0% Sanidade sustentada leva ao colapso fatal)
			if sm.sanidade <= 0.0:
				turnos_colapso_san[m.id] = int(turnos_colapso_san.get(m.id, 0)) + 1
				if int(turnos_colapso_san[m.id]) >= 12 and rng.randf() < 0.25:
					_registrar_baixa(run, m, "sanidade", causas_morte_id)
					continue
			else:
				turnos_colapso_san[m.id] = 0

		run.sincronizar_tocha_grupo(surv_prot.tocha)
		run.clock.avancar(1)
		fogueira_ativa_turnos = maxi(0, fogueira_ativa_turnos - 1)
		turnos_desde_combate += 1

		if not prot.esta_vivo():
			desfecho = "morte"
			causa_protagonista = String(causas_morte_id.get(prot.id, "fome"))
			break

		# 3. POIs ocasionais (cadáveres, acampamentos, cogumelos -> suprimentos realistas do Andar 1)
		if rng.randf() < 0.045:
			_resolver_poi_simplificado(run, rng)

		# 4. Armadilhas (Patrulheiro/Ladino reduzem muito chance de cair)
		if total_armadilhas > 0 and rng.randf() < 0.020:
			var detectou: bool = (run.eh_patrulheiro() and rng.randf() < 0.85) or (run.eh_ladino() and rng.randf() < 0.70)
			if not detectou:
				var vitimas: Array[PlayerCharacter] = run.party_vivos()
				if not vitimas.is_empty():
					var alvo_arm: PlayerCharacter = vitimas[rng.randi_range(0, vitimas.size() - 1)]
					alvo_arm.hp_atual = maxf(0.0, alvo_arm.hp_atual - 8.0)
					if rng.randf() < 0.55:
						alvo_arm.aplicar_ferimento("sangramento", 4)
					else:
						alvo_arm.aplicar_ferimento("fratura", 6)
					if alvo_arm.hp_atual <= 0.0:
						_registrar_baixa(run, alvo_arm, "dano_direto", causas_morte_id)
						if not prot.esta_vivo():
							desfecho = "morte"
							causa_protagonista = "dano_direto"
							break

		# 5. Gatilho do Cérbero no Dia 7 (quando todas as 5 mutações foram enfrentadas ou no clímax do Dia 7)
		var dia_pos: int = run.clock.dia()
		if dia_pos == Consts.DIAS_TOTAL and not cerbero_encontrado and (run.variantes_abatidas() >= 5 or run.clock.turno >= Consts.TURNOS_TOTAL - 32):
			cerbero_encontrado = true
			var cerb := CerberoDB.criar(GoblinDB.escala_de(DIFICULDADE_ID))
			var res_cerb := _simular_combate(run, [cerb], "cerbero", dia_pos, rng, causas_morte_id)
			combates_log.append(res_cerb)
			combates_por_dia[str(dia_pos)] = int(combates_por_dia.get(str(dia_pos), 0)) + 1
			if String(res_cerb["resultado"]) == "fuga":
				fugas_por_dia[str(dia_pos)] = int(fugas_por_dia.get(str(dia_pos), 0)) + 1
			essencias_absorvidas += int(res_cerb["essencias"])
			if String(res_cerb["resultado"]) == "vitoria":
				cerbero_morto = true
				desfecho = "vitoria"
				break
			elif not prot.esta_vivo():
				desfecho = "morte"
				causa_protagonista = String(causas_morte_id.get(prot.id, "cerbero"))
				break
			continue

		# 6. Encontros com as 5 mutações de Goblins do Andar 1
		var chance_encontro := 0.095 if turnos_desde_combate >= 4 else 0.03
		if not pool_inimigos.is_empty() and rng.randf() < chance_encontro:
			turnos_desde_combate = 0
			var pack_info := _montar_encontro_goblin(pool_inimigos, dia_pos, rng)
			var grupo_e: Array[Inimigo] = pack_info["inimigos"]
			if not grupo_e.is_empty():
				var tipo_enc := String(pack_info["tipo"])
				var res_c := _simular_combate(run, grupo_e, tipo_enc, dia_pos, rng, causas_morte_id)
				combates_log.append(res_c)
				combates_por_dia[str(dia_pos)] = int(combates_por_dia.get(str(dia_pos), 0)) + 1
				if String(res_c["resultado"]) == "fuga":
					fugas_por_dia[str(dia_pos)] = int(fugas_por_dia.get(str(dia_pos), 0)) + 1
				essencias_absorvidas += int(res_c["essencias"])
				if not prot.esta_vivo():
					desfecho = "morte"
					causa_protagonista = String(causas_morte_id.get(prot.id, "dano_direto"))
					break

	# Desfecho ao completar os 7 dias vivo
	if desfecho == "":
		var prot_fim: PlayerCharacter = run.protagonista()
		if prot_fim != null and prot_fim.esta_vivo():
			var total_fugas_run := 0
			for fk in fugas_por_dia:
				total_fugas_run += int(fugas_por_dia[fk])
			desfecho = "fuga" if (total_fugas_run >= 2 and not cerbero_morto) else "vitoria"
		else:
			desfecho = "morte"
			causa_protagonista = "dano_direto"

	# Consolidar telemetria final da expedição
	var dia_final := clampi(run.clock.dia(), 1, Consts.DIAS_TOTAL)
	var integrantes_res: Array[Dictionary] = []
	var amputacoes_exp := 0
	for m in grupo_inicial:
		var amps := m.membros_perdidos()
		amputacoes_exp += amps
		var vivo_m := m.esta_vivo()
		var cm := "" if vivo_m else String(causas_morte_id.get(m.id, "dano_direto"))
		if not vivo_m and cm == "":
			cm = "dano_direto"
		integrantes_res.append({
			"classe_id": m.classe_id,
			"vivo": vivo_m,
			"amputacoes": amps,
			"causa_morte": cm,
		})

	run.free()
	return {
		"desfecho": desfecho,
		"dia_final": dia_final,
		"causa_morte_protagonista": causa_protagonista,
		"cerbero_encontrado": cerbero_encontrado,
		"cerbero_morto": cerbero_morto,
		"amputacoes_expedicao": amputacoes_exp,
		"essencias_absorvidas": essencias_absorvidas,
		"integrantes": integrantes_res,
		"combates": combates_log,
		"combates_por_dia": combates_por_dia,
		"fugas_por_dia": fugas_por_dia,
	}


func _simular_combate(
	run: Node,
	inimigos_lista: Array[Inimigo],
	tipo_enc: String,
	_dia_atual: int,
	rng: RandomNumberGenerator,
	causas_morte_id: Dictionary
) -> Dictionary:
	var bs := BattleState.new()
	var iniciativa := rng.randf() < (0.78 if run.eh_patrulheiro() else 0.62)
	bs.iniciar(run, inimigos_lista, iniciativa, rng)
	var eh_cerbero := tipo_enc == "cerbero"
	var essencias_ganhas := 0
	var max_turnos_seguranca := 45

	if not bs.turno_jogador and not bs.acabou():
		_rodar_turno_inimigo_sim(bs, eh_cerbero, causas_morte_id)

	while not bs.acabou() and bs.turno <= max_turnos_seguranca:
		# Ação automática do Protagonista (seguindo o papel da classe)
		var prot: PlayerCharacter = bs.selecionar_combatente(0)
		if prot != null and prot.esta_vivo():
			var hp_ratio := prot.hp_atual / maxf(1.0, prot.hp_maximo())
			# Cérbero não é feito para iniciantes do Andar 1: grupo tenta fugir taticamente;
			# nos demais combates, tenta fugir se HP < 24%.
			if (eh_cerbero or hp_ratio < 0.24) and bs.rede_turnos <= 0 and prot.estamina_atual >= bs.custo_fugir():
				if bs.fugir():
					break
			_agir_protagonista_auto(bs, prot, run)

		if bs.vivos().is_empty():
			break

		# Ação automática dos NPCs da party usando a IA real do jogo!
		bs.executar_turno_auto_aliados()
		if bs.vivos().is_empty():
			break

		bs.encerrar_turno()
		_rodar_turno_inimigo_sim(bs, eh_cerbero, causas_morte_id)

	# Limpar flag em_combate e processar recompensas (XP, Level Up, Caminho do Ancião, Saque, Essências)
	for m in run.party():
		m.em_combate = false

	var res_final := "derrota"
	if bs.resultado == "fuga":
		res_final = "fuga"
	elif bs.vivos().is_empty() and not bs.jogador_morto():
		res_final = "vitoria"
		var vivos_grupo: Array[PlayerCharacter] = run.party_vivos()
		for e_morto in bs.mortos:
			# XP e progressão distribuídos ao grupo vivo
			for m in vivos_grupo:
				var rxp := m.ganhar_xp(e_morto.variante, e_morto.xp)
				if int(rxp.get("subiu", 0)) > 0:
					_distribuir_pontos_e_anciao(m)
			# Saque (comida + equipamentos melhores)
			var saque := ItemDB.gerar_saque_inimigo(e_morto.variante, rng)
			_distribuir_saque(run, saque)
			# Drop de Essência (usando drop real de EssenciaDB)
			var ess_id := EssenciaDB.do_variante(e_morto.variante)
			if ess_id != "" and rng.randf() < EssenciaDB.drop_chance(e_morto.variante):
				# Absorve no integrante com slot livre que melhor aproveita
				for m in vivos_grupo:
					if m.slots_livres() > 0:
						var r_abs := m.absorver_essencia(ess_id)
						if bool(r_abs.get("ok", false)):
							essencias_ganhas += 1
						break
	else:
		# Garantir registro de causa para quem morreu no combate
		for m in run.party():
			if not m.esta_vivo() and String(causas_morte_id.get(m.id, "")) == "":
				causas_morte_id[m.id] = "cerbero" if eh_cerbero else "dano_direto"

	return {
		"tipo": tipo_enc,
		"turnos": maxi(1, bs.turno),
		"resultado": res_final,
		"essencias": essencias_ganhas,
	}


func _agir_protagonista_auto(bs: BattleState, prot: PlayerCharacter, run: Node) -> void:
	# Se há telegrafo de mutilação e pode defender -> defender!
	if bs.tem_inimigo_telegrafando() and prot.estamina_atual >= BattleState.CUSTO_DEFENDER:
		bs.defender()
		return
	match prot.classe_id:
		"sacerdote":
			var precisa_cura := false
			for m in bs.party_vivos():
				var sm: SurvivalState = run.survival_de(m)
				if m.ferimentos.has("sangramento") or (sm != null and sm.sanidade < 72.0):
					precisa_cura = true
					break
			if precisa_cura and prot.estamina_atual >= bs.custo_habilidade():
				bs.habilidade(0, "")
			while bs.pode_atacar_no_turno() and not bs.vivos().is_empty() and prot.estamina_atual >= BattleState.CUSTO_ATAQUE:
				var esc_s := bs.escolher_melhor_parte_auto()
				if esc_s.is_empty():
					break
				var rs := bs.atacar(int(esc_s["indice"]), String(esc_s["parte"]))
				if not bool(rs.get("ok", false)):
					break
		"guerreiro":
			var tem_aliados := bs.party_vivos().size() > 1
			var usou_hab_g := false
			while bs.pode_atacar_no_turno() and not bs.vivos().is_empty():
				var reserva := BattleState.CUSTO_DEFENDER if tem_aliados else 0.0
				var esc_g := bs.escolher_melhor_parte_auto()
				if esc_g.is_empty():
					break
				var rg: Dictionary
				if not usou_hab_g and prot.estamina_atual >= bs.custo_habilidade() + reserva:
					usou_hab_g = true
					rg = bs.habilidade(int(esc_g["indice"]), String(esc_g["parte"]))
				elif prot.estamina_atual >= BattleState.CUSTO_ATAQUE + reserva:
					rg = bs.atacar(int(esc_g["indice"]), String(esc_g["parte"]))
				else:
					break
				if not bool(rg.get("ok", false)):
					break
			if tem_aliados and not bs.vivos().is_empty() and prot.estamina_atual >= BattleState.CUSTO_DEFENDER:
				bs.defender()
		_:
			# Ladino e Patrulheiro: habilidade + ataques básicos
			var usou_hab := false
			while bs.pode_atacar_no_turno() and not bs.vivos().is_empty():
				var esc := bs.escolher_melhor_parte_auto()
				if esc.is_empty():
					break
				var r: Dictionary
				if not usou_hab and prot.estamina_atual >= bs.custo_habilidade():
					usou_hab = true
					r = bs.habilidade(int(esc["indice"]), String(esc["parte"]))
				elif prot.estamina_atual >= BattleState.CUSTO_ATAQUE:
					r = bs.atacar(int(esc["indice"]), String(esc["parte"]))
				else:
					break
				if not bool(r.get("ok", false)):
					break


func _rodar_turno_inimigo_sim(bs: BattleState, eh_cerbero: bool, causas_morte_id: Dictionary) -> void:
	var vivos_antes := {}
	for m in bs.party_vivos():
		vivos_antes[m.id] = m

	var acoes := bs.planejar_turno_inimigos()
	for acao in acoes:
		bs.aplicar_acao_inimiga(acao)
		for mid in vivos_antes:
			var m: PlayerCharacter = vivos_antes[mid]
			if not m.esta_vivo() and String(causas_morte_id.get(m.id, "")) == "":
				causas_morte_id[m.id] = "cerbero" if eh_cerbero else "dano_direto"
		if bs.jogador_morto():
			break

	if not bs.jogador_morto():
		var vivos_pre_fin := {}
		for m2 in bs.party_vivos():
			vivos_pre_fin[m2.id] = m2
		bs.finalizar_turno_inimigos()
		for mid2 in vivos_pre_fin:
			var m2: PlayerCharacter = vivos_pre_fin[mid2]
			if not m2.esta_vivo() and String(causas_morte_id.get(m2.id, "")) == "":
				# Morte durante iniciar_turno_jogador é por sangramento!
				causas_morte_id[m2.id] = "sangramento"


func _montar_encontro_goblin(pool: Array[Inimigo], dia: int, rng: RandomNumberGenerator) -> Dictionary:
	var escolhidos: Array[Inimigo] = []
	var tipo := "goblin_comum_grupo"

	# Filtra pool por progressão realista de dias (evitando Hobgoblin no Dia 1 salvo se só restar ele)
	var candidatos: Array[Inimigo] = []
	for e in pool:
		if not e.vivo:
			continue
		if dia <= 2 and e.variante == "hobgoblin":
			continue
		if dia == 1 and (e.variante == "xama" or e.variante == "cacador"):
			continue
		candidatos.append(e)
	if candidatos.is_empty():
		for e in pool:
			if e.vivo:
				candidatos.append(e)
	if candidatos.is_empty():
		return {"inimigos": escolhidos, "tipo": tipo}

	var lider: Inimigo = candidatos[rng.randi_range(0, candidatos.size() - 1)]
	escolhidos.append(lider)
	pool.erase(lider)

	if lider.variante == "hobgoblin":
		tipo = "hobgoblin"
	elif lider.variante == "comum":
		tipo = "goblin_comum_grupo"
		# Bandos de 2-3 comuns
		var extras := rng.randi_range(1, 2)
		for _i in extras:
			for idx in pool.size():
				if pool[idx].vivo and pool[idx].variante == "comum":
					escolhidos.append(pool[idx])
					pool.remove_at(idx)
					break
	else:
		tipo = "goblin_especial"
		# Especial pode vir acompanhado de 1 comum em 45% das vezes
		if rng.randf() < 0.45:
			for idx in pool.size():
				if pool[idx].vivo and pool[idx].variante == "comum":
					escolhidos.append(pool[idx])
					pool.remove_at(idx)
					break

	return {"inimigos": escolhidos, "tipo": tipo}


func _gerenciar_suprimentos_e_cura(run: Node, rng: RandomNumberGenerator, tem_fogueira: bool) -> void:
	var vivos: Array[PlayerCharacter] = run.party_vivos()
	# Reabastecer tocha se < 25%
	var surv_ref: SurvivalState = run.survival
	if surv_ref != null and surv_ref.tocha < 25.0:
		if _consumir_oleo_grupo(run):
			run.sincronizar_tocha_grupo(minf(100.0, surv_ref.tocha + 65.0))

	# Sacerdote fora de combate estabiliza sangramento e recupera sanidade
	if run.eh_sacerdote_na_party():
		for m in vivos:
			var sm: SurvivalState = run.survival_de(m)
			if m.ferimentos.has("sangramento") or (sm != null and sm.sanidade < 65.0):
				if m.ferimentos.has("sangramento"):
					m.ferimentos.erase("sangramento")
					m.estabilizar_trauma()
				if sm != null:
					sm.sanidade = minf(100.0, sm.sanidade + 10.0)
				break

	# Comida automática e poções por integrante
	for m in vivos:
		var sm: SurvivalState = run.survival_de(m)
		if sm != null and sm.fome < 42.0 and m.inventario != null:
			var entrada := FoodDB.escolher_comida_automatica(m, sm.fome < 25.0)
			if not entrada.is_empty():
				if tem_fogueira and FoodDB.pode_assar(entrada):
					FoodDB.assar_entrada(entrada, false)
				FoodDB.consumir(entrada, m, sm, rng)
				m.inventario.mochila.erase(entrada)
				m.atualizar_peso()
		if m.hp_atual < m.hp_maximo() * 0.55 and m.pocoes > 0:
			m.pocoes -= 1
			var cura := CombatRules.dano_cura_pocao(m)
			m.hp_atual = minf(m.hp_maximo(), m.hp_atual + cura)
			if sm != null:
				sm.sanidade = minf(100.0, sm.sanidade + 12.0 * sm.multiplicador)


func _consumir_oleo_grupo(run: Node) -> bool:
	for m in run.party_vivos():
		if m.inventario != null and m.inventario.contar("oleo_tocha") > 0:
			m.inventario.remover("oleo_tocha", 1)
			m.atualizar_peso()
			return true
	return false


func _distribuir_saque(run: Node, saque: Array) -> void:
	var vivos: Array[PlayerCharacter] = run.party_vivos()
	if vivos.is_empty():
		return
	for item in saque:
		if not (item is Dictionary):
			continue
		var id := String(item.get("id", ""))
		if FoodDB.eh_comida(id):
			# Entrega comida ao integrante com menos comida na mochila
			var alvo: PlayerCharacter = vivos[0]
			var menor_qtd := 999
			for m in vivos:
				var q := 0
				if m.inventario != null:
					for ent in m.inventario.mochila:
						if FoodDB.eh_comida(String(ent.get("id", ""))):
							q += 1
				if q < menor_qtd:
					menor_qtd = q
					alvo = m
			if alvo.inventario != null:
				alvo.inventario.mochila.append(item)
				alvo.atualizar_peso()


func _resolver_poi_simplificado(run: Node, rng: RandomNumberGenerator) -> void:
	var vivos: Array[PlayerCharacter] = run.party_vivos()
	if vivos.is_empty():
		return
	var prot: PlayerCharacter = vivos[0]
	var r := rng.randf()
	if r < 0.40:
		# Cadáver / Acampamento: ração + óleo ou poção
		if prot.inventario != null:
			prot.inventario.mochila.append(FoodDB.criar_entrada("racao_militar", "Media", 1))
			if rng.randf() < 0.55:
				prot.inventario.adicionar("oleo_tocha", 1)
			if rng.randf() < 0.35:
				prot.pocoes += 1
			prot.atualizar_peso()
	elif r < 0.70:
		# Colônia de cogumelos
		if prot.inventario != null:
			prot.inventario.mochila.append(FoodDB.criar_entrada("cogumelo_caverna", "Pequena", 1))
			prot.atualizar_peso()
	else:
		# Altar: pequeno ganho de sanidade para o grupo
		for m in vivos:
			var sm: SurvivalState = run.survival_de(m)
			if sm != null:
				sm.sanidade = minf(100.0, sm.sanidade + 8.0)


func _distribuir_pontos_e_anciao(m: PlayerCharacter) -> void:
	var ordem: Array = ATRIBUTO_PRIMARIO.get(m.classe_id, ["FOR", "VIT", "AGI"])
	var idx := 0
	while m.pontos_atributo > 0:
		var attr := String(ordem[idx % ordem.size()])
		if not m.gastar_ponto(attr):
			break
		idx += 1
	# A partir do nível 2, escolhe Caminho do Ancião (trilha 0 da classe) e evolui a cada nível até 5
	if m.nivel >= 2:
		if not m.tem_caminho_anciao():
			var trilhas := ElderPathDB.trilhas_da_classe(m.classe_id)
			if not trilhas.is_empty():
				m.escolher_caminho_anciao(String(trilhas[0]["id"]))
		elif m.elder_path_nivel < mini(ElderPathDB.MAX_NIVEL, m.nivel - 1):
			m.evoluir_caminho_anciao()


func _registrar_baixa(run: Node, m: PlayerCharacter, causa: String, causas_morte_id: Dictionary) -> void:
	if m == null:
		return
	if String(causas_morte_id.get(m.id, "")) == "":
		causas_morte_id[m.id] = causa
	run.registrar_morte_integrante(m, causa)


func _arred(v: float, casas := 2) -> float:
	var f := pow(10.0, float(casas))
	return roundf(v * f) / f


func _maior_chave(d: Dictionary) -> String:
	var melhor := ""
	var max_v := -1
	for k in d:
		var v := int(d[k])
		if v > max_v:
			max_v = v
			melhor = String(k)
	return melhor


func _imprimir_resumo(rel: Dictionary) -> void:
	var rg: Dictionary = rel["resumo_global"]
	print("=== RESUMO SIMULACAO (%d EXPEDICOES · Dificuldade: %s) ===" % [
		int(rel["meta"]["total_expedicoes"]), String(rel["meta"]["dificuldade"])
	])
	print("Vitória: %.1f%% | Vitória/Fuga: %.1f%% | Morte: %.1f%%" % [
		float(rg["taxa_vitoria_pct"]), float(rg["taxa_vitoria_ou_fuga_pct"]), float(rg["taxa_morte_pct"])
	])
	print("Média turnos/combate: %.2f | Principal causa (expedição): %s | (individual): %s" % [
		float(rg["media_turnos_por_combate"]),
		String(rg["principal_causa_morte_expedicao"]),
		String(rg["principal_causa_morte_individual"]),
	])

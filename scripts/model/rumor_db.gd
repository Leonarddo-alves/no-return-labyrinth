class_name RumorDB
extends RefCounted
## Banco de Boatos & Rumores da Taverna:
## 3 níveis com preço aleatório por run e efeito real no Mapa / Labirinto / Combate.

const COR_TIER := {
	"simples": Color(0.56, 0.86, 0.56),
	"intermediario": Color(0.95, 0.78, 0.36),
	"raro": Color(0.84, 0.54, 0.98),
}

const ROTULO_TIER := {
	"simples": "Simples",
	"intermediario": "Intermediário",
	"raro": "Raro",
}

const CATALOGO := [
	# --- SIMPLES (5 a 12 Gold) ---
	{
		"id": "acampamento_suprimentos",
		"tier": "simples",
		"preco_min": 5,
		"preco_max": 12,
		"titulo_isca": "Sussurro de um Refúgio no Andar 1",
		"descricao_isca": "Um sobrevivente rabiscou algo sobre recursos esquecidos em um canto das cavernas.",
		"titulo": "Acampamento de Suprimentos no Andar 1",
		"texto_revelado": "Localização de um Acampamento Abandonado / fogueira marcada no Mapa do Andar 1 (ponto verde). Bom ponto para assar carne e recuperar vigor.",
		"efeito": "revelar_acampamento",
		"cor_marcador": Color(0.32, 0.92, 0.44, 1.0),
	},
	{
		"id": "colonia_cogumelos",
		"tier": "simples",
		"preco_min": 5,
		"preco_max": 12,
		"titulo_isca": "Fofoca de Coleta nas Galerias Úmidas",
		"descricao_isca": "Batedores comentaram sobre algo útil para quem fica sem provisões lá embaixo.",
		"titulo": "Colônia de Cogumelos e Alerta de Recursos",
		"texto_revelado": "Marca uma Colônia de Cogumelos no Andar 1 (ponto verde) e alerta: gerencie tocha e rações antes do 3º dia, pois o breu drena Sanidade rapidamente.",
		"efeito": "revelar_cogumelos",
		"cor_marcador": Color(0.42, 0.90, 0.58, 1.0),
	},
	{
		"id": "rota_tocha_segura",
		"tier": "simples",
		"preco_min": 6,
		"preco_max": 12,
		"titulo_isca": "Nota sobre um Abrigo Afastado",
		"descricao_isca": "Um explorador mencionou um ponto discreto nos túneis, mas cobrou bebida para dizer onde.",
		"titulo": "Bolsão Protegido para Acampar",
		"texto_revelado": "Marca um bolsão seguro de acampamento no Andar 1 (ponto verde) e alerta sobre o consumo de óleo de tocha nos corredores fundos.",
		"efeito": "revelar_fogueira",
		"cor_marcador": Color(0.46, 0.94, 0.42, 1.0),
	},
	# --- INTERMEDIÁRIOS (15 a 28 Gold) ---
	{
		"id": "emboscada_goblins",
		"tier": "intermediario",
		"preco_min": 15,
		"preco_max": 28,
		"titulo_isca": "Alerta de Movimentação Hostil",
		"descricao_isca": "Mercenários juram que certos corredores do Andar 1 estão perigosos demais hoje.",
		"titulo": "Emboscada de Arqueiros e Caçadores",
		"texto_revelado": "Marca no Mapa do Andar 1 até 3 posições de Goblins Arqueiros/Caçadores (pontos vermelhos) para evitar cercos surpresa.",
		"efeito": "revelar_emboscada",
		"cor_marcador": Color(0.96, 0.30, 0.28, 1.0),
	},
	{
		"id": "trilha_armadilhas",
		"tier": "intermediario",
		"preco_min": 15,
		"preco_max": 28,
		"titulo_isca": "Rascunho de um Ladino Ferido",
		"descricao_isca": "Um mapa manchado de sangue indica perigos escondidos no piso — só entrego por ouro.",
		"titulo": "Trilha de Armadilhas Ocultas",
		"texto_revelado": "Revela antecipadamente até 5 armadilhas no Andar 1 (ficam visíveis no chão e marcadas em amarelo no Mapa).",
		"efeito": "revelar_armadilhas",
		"cor_marcador": Color(0.98, 0.84, 0.24, 1.0),
	},
	{
		"id": "cadaver_explorador",
		"tier": "intermediario",
		"preco_min": 16,
		"preco_max": 28,
		"titulo_isca": "Rumor de Expedição Desaparecida",
		"descricao_isca": "Alguém ouviu onde um antigo grupo caiu carregando pertences valiosos.",
		"titulo": "Cadáveres com Saque de Expedição",
		"texto_revelado": "Marca até 2 Cadáveres de Exploradores no Mapa do Andar 1 (pontos ciano) com equipamentos, suprimentos ou pergaminhos.",
		"efeito": "revelar_cadaveres",
		"cor_marcador": Color(0.32, 0.88, 0.98, 1.0),
	},
	# --- RAROS (30 a 45 Gold) ---
	{
		"id": "hobgoblin_lendario",
		"tier": "raro",
		"preco_min": 30,
		"preco_max": 45,
		"titulo_isca": "Segredo de um Veterano sobre uma Fera Colossal",
		"descricao_isca": "Um sobrevivente tremendo falou de um gigante imbatível — e de um segredo para derrubá-lo.",
		"titulo": "Posição e Fraqueza do Hobgoblin Lendário",
		"texto_revelado": "Marca o Hobgoblin Lendário no Mapa do Andar 1 (ponto roxo). Tática: seu tronco (~430 HP) mitiga até 50% do dano enquanto os braços estiverem intactos — mutile os braços primeiro! Bônus: +15% de dano contra os braços do Hobgoblin.",
		"efeito": "revelar_hobgoblin",
		"cor_marcador": Color(0.84, 0.42, 0.98, 1.0),
	},
	{
		"id": "cerbero_cabecas",
		"tier": "raro",
		"preco_min": 30,
		"preco_max": 45,
		"titulo_isca": "Pergaminho Proibido do Sétimo Dia",
		"descricao_isca": "Um relato selado guarda um segredo vital sobre o guardião que desperta no fim do ciclo.",
		"titulo": "Segredo das 3 Cabeças do Chefe Cérbero",
		"texto_revelado": "Marca a Fenda/Portal do Andar 1 (ponto roxo). Tática: cada uma das 3 Cabeças (~180 HP) regenera em 2 turnos; enquanto qualquer cabeça estiver ativa o tronco (~1000 HP) reduz 50% do dano, mas com as 3 neutralizadas simultaneamente o tronco sofre 1.5x de dano! Bônus: +15% de dano contra as cabeças do Cérbero.",
		"efeito": "revelar_cerbero",
		"cor_marcador": Color(0.92, 0.34, 0.88, 1.0),
	},
	{
		"id": "ritual_pedestal_floresta",
		"tier": "raro",
		"preco_min": 30,
		"preco_max": 45,
		"titulo_isca": "Inscrição Partida da Floresta Sombria",
		"descricao_isca": "Um cartógrafo sobrevivente copiou símbolos cardeais de um altar antigo no Andar 2 — só revela a ordem completa por ouro.",
		"titulo": "Ordem Completa do Ritual do Pedestal (Andar 2)",
		"texto_revelado": "Na Clareira Central da Floresta Sombria (Andar 2), marque com Giz [X] as 4 células cardeais ao redor do Pedestal na ordem exata: Norte → Sul → Leste → Oeste (N → S → L → O). Depois ative o Pedestal com Carne Fresca (à noite 18:30–05:30 custa apenas 1 Carne Fresca sem penalidade!).",
		"efeito": "revelar_ritual_pedestal",
		"cor_marcador": Color(0.84, 0.48, 1.0, 1.0),
	},
]


static func por_id(boato_id: String) -> Dictionary:
	for b in CATALOGO:
		if String(b["id"]) == boato_id:
			return Dictionary(b).duplicate(true)
	return {}


static func sortear_boatos_run(rng: RandomNumberGenerator = null, em_tutorial: bool = false) -> Array[Dictionary]:
	var r := rng
	if r == null:
		r = RandomNumberGenerator.new()
		r.randomize()
	var simples: Array[Dictionary] = []
	var intermed: Array[Dictionary] = []
	var raros: Array[Dictionary] = []
	for b in CATALOGO:
		var copia := Dictionary(b).duplicate(true)
		match String(copia["tier"]):
			"simples":
				simples.append(copia)
			"intermediario":
				intermed.append(copia)
			"raro":
				raros.append(copia)
	_embaralhar(simples, r)
	_embaralhar(intermed, r)
	_embaralhar(raros, r)

	var sorteados: Array[Dictionary] = []
	# 1) Primeiro boato simples (garantido acessível no tutorial: 5-8 Gold)
	if not simples.is_empty():
		var b0: Dictionary = simples[0]
		if em_tutorial:
			# Prioriza acampamento_suprimentos no tutorial para um ponto útil imediato no Andar 1
			for cand in simples:
				if String(cand["id"]) == "acampamento_suprimentos":
					b0 = cand
					break
			b0["preco"] = r.randi_range(5, 8)
			b0["eh_tutorial"] = true
		else:
			b0["preco"] = r.randi_range(int(b0["preco_min"]), int(b0["preco_max"]))
			b0["eh_tutorial"] = false
		b0["comprado"] = false
		sorteados.append(b0)

	# 2) Segundo boato simples (se houver) ou segundo intermediário (total de 4 boatos por run)
	var extra_simples := simples.size() > 1 and r.randf() < 0.45
	if extra_simples:
		for cand in simples:
			if String(cand["id"]) != String(sorteados[0]["id"]):
				cand["preco"] = r.randi_range(int(cand["preco_min"]), int(cand["preco_max"]))
				cand["comprado"] = false
				cand["eh_tutorial"] = false
				sorteados.append(cand)
				break

	# 3) 1 ou 2 intermediários para fechar 3 antes do raro
	var qtd_inter := 1 if sorteados.size() >= 2 else 2
	for i in mini(qtd_inter, intermed.size()):
		var bi: Dictionary = intermed[i]
		bi["preco"] = r.randi_range(int(bi["preco_min"]), int(bi["preco_max"]))
		bi["comprado"] = false
		bi["eh_tutorial"] = false
		sorteados.append(bi)

	# 4) 1 raro (30-45 Gold)
	if not raros.is_empty():
		var br: Dictionary = raros[0]
		br["preco"] = r.randi_range(int(br["preco_min"]), int(br["preco_max"]))
		br["comprado"] = false
		br["eh_tutorial"] = false
		sorteados.append(br)

	return sorteados


static func _embaralhar(lista: Array[Dictionary], r: RandomNumberGenerator) -> void:
	for i in range(lista.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var tmp := lista[i]
		lista[i] = lista[j]
		lista[j] = tmp


static func aplicar_boatos_na_caverna(run, mapa: Caverna) -> Array[String]:
	## Aplica marcadores e efeitos reais dos boatos comprados ao gerar o Andar 1.
	var logs: Array[String] = []
	if run == null or mapa == null:
		return logs
	run.marcadores_boatos.clear()
	if run.boatos_comprados.is_empty():
		return logs

	var nevoa: FogOfWar = run.nevoa
	for b_raw in run.boatos_comprados:
		var b: Dictionary = b_raw
		var bid := String(b.get("id", ""))
		var efeito := String(b.get("efeito", ""))
		var cor: Color = b.get("cor_marcador", COR_TIER.get(String(b.get("tier", "simples")), Color(0.5, 0.9, 0.5)))
		var tier := String(b.get("tier", "simples"))
		var marcados := 0

		match efeito:
			"revelar_acampamento", "revelar_fogueira":
				for poi in run.pois:
					if String(poi.get("tipo", "")) == "acampamento":
						var cel := Vector2i(poi.get("celula", Vector2i(-1, -1)))
						if cel.x >= 0:
							_registrar_marcador(run, nevoa, mapa, cel, cor, "Acampamento (Boato)", tier, bid)
							marcados += 1
							break
				if marcados == 0 and not mapa.acampamentos.is_empty():
					var cel_ac: Vector2i = mapa.acampamentos[0]
					_registrar_marcador(run, nevoa, mapa, cel_ac, cor, "Bolsão Seguro (Boato)", tier, bid)
					marcados = 1
				logs.append("Boato da Taverna: ponto seguro de suprimentos/fogueira marcado no Mapa (%d local)." % marcados)

			"revelar_cogumelos":
				for poi in run.pois:
					if String(poi.get("tipo", "")) == "cogumelo":
						var cel := Vector2i(poi.get("celula", Vector2i(-1, -1)))
						if cel.x >= 0:
							_registrar_marcador(run, nevoa, mapa, cel, cor, "Cogumelos (Boato)", tier, bid)
							marcados += 1
							if marcados >= 2:
								break
				logs.append("Boato da Taverna: colônia de cogumelos marcada no Mapa (%d locais)." % marcados)

			"revelar_emboscada":
				if run.combate != null:
					for e in run.combate.inimigos:
						if e != null and e.vivo and (e.variante == "arqueiro" or e.variante == "cacador"):
							_registrar_marcador(run, nevoa, mapa, e.celula, cor, "Emboscada Goblin (Boato)", tier, bid)
							marcados += 1
							if marcados >= 3:
								break
				logs.append("Boato da Taverna: %d emboscada(s) de Goblins Arqueiros/Caçadores marcadas no Mapa!" % marcados)

			"revelar_armadilhas":
				if run.combate != null:
					for arm in run.combate.armadilhas:
						if arm != null and not arm.disparada:
							arm.revelada = true
							_registrar_marcador(run, nevoa, mapa, arm.celula, cor, "Armadilha (Boato)", tier, bid)
							marcados += 1
							if marcados >= 5:
								break
				logs.append("Boato da Taverna: %d armadilha(s) oculta(s) reveladas e marcadas no Mapa!" % marcados)

			"revelar_cadaveres":
				for poi in run.pois:
					if String(poi.get("tipo", "")) == "cadaver":
						var cel := Vector2i(poi.get("celula", Vector2i(-1, -1)))
						if cel.x >= 0:
							_registrar_marcador(run, nevoa, mapa, cel, cor, "Cadáver com Saque (Boato)", tier, bid)
							marcados += 1
							if marcados >= 2:
								break
				logs.append("Boato da Taverna: %d cadáver(es) de explorador marcados no Mapa!" % marcados)

			"revelar_hobgoblin":
				if run.combate != null:
					for e in run.combate.inimigos:
						if e != null and e.vivo and e.variante == "hobgoblin":
							_registrar_marcador(run, nevoa, mapa, e.celula, cor, "Hobgoblin Lendário (Boato)", tier, bid)
							marcados += 1
							break
				logs.append("Boato Raro: Hobgoblin Lendário marcado no Mapa! (+15% dano nos braços; mutile-os para quebrar os 50% de mitigação do tronco).")

			"revelar_cerbero":
				var cel_alvo := mapa.celula_fenda if mapa.celula_fenda != Vector2i.ZERO else mapa.portal_vermelho
				if cel_alvo.x >= 0 and cel_alvo.y >= 0:
					_registrar_marcador(run, nevoa, mapa, cel_alvo, cor, "Selo do Cérbero (Boato)", tier, bid)
					marcados = 1
				logs.append("Boato Raro: ponto do Cérbero marcado no Mapa! (+15% dano nas 3 Cabeças; derrube todas para anular a redução de 50% do tronco).")

			"revelar_ritual_pedestal":
				if mapa.bioma == "floresta" and mapa.pedestal.x >= 0:
					_registrar_marcador(run, nevoa, mapa, mapa.pedestal, cor, "Pedestal do Wyvern: N → S → L → O", tier, bid)
					marcados = 1
					logs.append("Boato Raro: Pedestal Central marcado no Mapa! Ordem exata do Giz: Norte → Sul → Leste → Oeste (N → S → L → O).")

	return logs


static func _registrar_marcador(run, nevoa: FogOfWar, mapa: Caverna, cel: Vector2i, cor: Color, rotulo: String, tier: String, boato_id: String) -> void:
	run.marcadores_boatos.append({
		"celula": cel,
		"cor": cor,
		"rotulo": rotulo,
		"tier": tier,
		"boato_id": boato_id,
	})
	# Revela pequeno raio ao redor do ponto no mapa explorado para que o marcador fique visível
	if nevoa != null and mapa != null:
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var p := cel + Vector2i(dx, dy)
				if p.x >= 0 and p.y >= 0 and p.x < mapa.largura and p.y < mapa.altura:
					var idx := p.y * mapa.largura + p.x
					if nevoa.explorado[idx] == 0:
						nevoa.explorado[idx] = 1
						nevoa.explorados_total += 1

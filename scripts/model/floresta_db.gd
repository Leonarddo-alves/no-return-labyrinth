class_name FlorestaDB
extends RefCounted
## Bestiário Anatômico do Andar 2 ("Floresta Sombria"):
## Pool de Dia (06:00-17:30), Pool de Noite (18:30-05:30), Elite e Chefe Wyvern Noturno.

const VARIANTES := [
	"lobo_cinzento",
	"javali_espinhos",
	"ente_jovem",
	"predador_lunar",
	"espectro_bosque",
	"cacador_sem_rosto",
	"wyvern_noturno",
]

const POOL_DIA := ["lobo_cinzento", "javali_espinhos", "ente_jovem"]
const POOL_NOITE := ["predador_lunar", "espectro_bosque", "cacador_sem_rosto"]

const DEFS := {
	"lobo_cinzento": {
		"nome": "Lobo Cinzento",
		"mutacao": "Fera Diurna",
		"hp": 36.0,
		"dano": 7.0,
		"esquiva": 14,
		"xp": 55,
		"cor": Color(0.56, 0.58, 0.60),
		"pool": "dia",
	},
	"javali_espinhos": {
		"nome": "Javali de Espinhos",
		"mutacao": "Couro Espinhoso",
		"hp": 58.0,
		"dano": 9.0,
		"esquiva": 4,
		"xp": 72,
		"cor": Color(0.46, 0.36, 0.28),
		"pool": "dia",
	},
	"ente_jovem": {
		"nome": "Ente Jovem",
		"mutacao": "Raízes Vivas",
		"hp": 68.0,
		"dano": 8.0,
		"esquiva": 6,
		"xp": 95,
		"cor": Color(0.30, 0.48, 0.28),
		"pool": "dia",
	},
	"predador_lunar": {
		"nome": "Predador Lunar",
		"mutacao": "Besta Noturna",
		"hp": 110.0,
		"dano": 13.0,
		"esquiva": 16,
		"xp": 165,
		"cor": Color(0.38, 0.44, 0.58),
		"pool": "noite",
	},
	"espectro_bosque": {
		"nome": "Espectro do Bosque",
		"mutacao": "Máscara Etérea",
		"hp": 96.0,
		"dano": 11.0,
		"esquiva": 18,
		"xp": 175,
		"cor": Color(0.36, 0.72, 0.68),
		"pool": "noite",
	},
	"cacador_sem_rosto": {
		"nome": "Caçador Sem Rosto",
		"mutacao": "Elite da Clareira",
		"hp": 165.0,
		"dano": 15.0,
		"esquiva": 15,
		"xp": 280,
		"cor": Color(0.74, 0.56, 0.28),
		"pool": "elite",
	},
	"wyvern_noturno": {
		"nome": "Wyvern Noturno",
		"mutacao": "Chefe da Floresta",
		"hp": 1200.0,
		"dano": 22.0,
		"esquiva": 14,
		"xp": 900,
		"cor": Color(0.24, 0.42, 0.26),
		"pool": "chefe",
	},
}


static func eh_variante_floresta(variante: String) -> bool:
	return DEFS.has(variante)


static func eh_chefe_ou_elite(variante: String) -> bool:
	return variante == "wyvern_noturno" or variante == "cacador_sem_rosto"


static func criar(variante: String, escala: float = 1.0) -> Inimigo:
	var chave := variante if DEFS.has(variante) else "lobo_cinzento"
	var d: Dictionary = DEFS[chave]
	var e := Inimigo.new()
	e.variante = chave
	e.nome = String(d["nome"])
	e.mutacao = String(d["mutacao"])
	if chave == "wyvern_noturno":
		# Chefe tem HP anatômico exato (Tronco 1200, Asas 200 cada, Cauda 160, Cabeça 220)
		e.hp_maximo = 1200.0
		e.hp = 1200.0
		e.dano = maxf(14.0, roundf(float(d["dano"]) * clampf(escala, 0.85, 1.35)))
	else:
		e.hp_maximo = maxf(10.0, roundf(float(d["hp"]) * escala))
		e.hp = e.hp_maximo
		e.dano = maxf(3.0, roundf(float(d["dano"]) * escala))
	e.esquiva = int(d["esquiva"])
	e.xp = int(d["xp"])
	e.cor = Color(d["cor"])
	if chave == "cacador_sem_rosto":
		e.armadilhas_restantes = 3
	return e


static func partes_de(variante: String) -> Array:
	match variante:
		"lobo_cinzento":
			return [
				{"id": "cabeca", "nome": "Cabeça", "tipo": "cabeca", "frac": 0.40},
				{"id": "presas", "nome": "Mandíbula", "tipo": "braco", "frac": 0.42},
				{"id": "tronco", "nome": "Tronco", "tipo": "tronco", "frac": 1.00},
				{"id": "pernas", "nome": "Patas", "tipo": "pernas", "frac": 0.48},
			]
		"javali_espinhos":
			return [
				{"id": "cabeca", "nome": "Cabeça", "tipo": "cabeca", "frac": 0.45},
				{"id": "presas", "nome": "Presas", "tipo": "braco", "frac": 0.48},
				{"id": "tronco", "nome": "Couraça", "tipo": "tronco", "frac": 1.00},
				{"id": "pernas", "nome": "Patas", "tipo": "pernas", "frac": 0.50},
			]
		"ente_jovem":
			return [
				{"id": "cabeca", "nome": "Copa", "tipo": "cabeca", "frac": 0.42},
				{"id": "galhos", "nome": "Galhos", "tipo": "braco", "frac": 0.50},
				{"id": "tronco", "nome": "Tronco", "tipo": "tronco", "frac": 1.00},
				{"id": "pernas", "nome": "Raízes", "tipo": "pernas", "frac": 0.52},
			]
		"predador_lunar":
			return [
				{"id": "cabeca", "nome": "Cabeça", "tipo": "cabeca", "frac": 0.42},
				{"id": "garras", "nome": "Garras", "tipo": "braco", "frac": 0.50},
				{"id": "tronco", "nome": "Tronco", "tipo": "tronco", "frac": 1.00},
				{"id": "pernas", "nome": "Pernas", "tipo": "pernas", "frac": 0.48},
			]
		"espectro_bosque":
			return [
				{"id": "mascara", "nome": "Máscara", "tipo": "cabeca", "frac": 0.45},
				{"id": "maos_espectrais", "nome": "Mãos Espectrais", "tipo": "braco", "frac": 0.48},
				{"id": "tronco", "nome": "Vulto", "tipo": "tronco", "frac": 1.00},
				{"id": "pernas", "nome": "Rastro", "tipo": "pernas", "frac": 0.42},
			]
		"cacador_sem_rosto":
			return [
				{"id": "cabeca", "nome": "Capuz", "tipo": "cabeca", "frac": 0.42},
				{"id": "braco_arco", "nome": "Braço (Arco)", "tipo": "braco", "frac": 0.46},
				{"id": "braco_lamina", "nome": "Braço (Lâmina)", "tipo": "braco", "frac": 0.46},
				{"id": "tronco", "nome": "Tronco", "tipo": "tronco", "frac": 1.00},
				{"id": "pernas", "nome": "Pernas", "tipo": "pernas", "frac": 0.48},
			]
		"wyvern_noturno":
			return [
				{"id": "cabeca", "nome": "Cabeça", "tipo": "cabeca", "hp_fixo": 220.0},
				{"id": "asa_esq", "nome": "Asa Esquerda", "tipo": "braco", "hp_fixo": 200.0},
				{"id": "asa_dir", "nome": "Asa Direita", "tipo": "braco", "hp_fixo": 200.0},
				{"id": "cauda", "nome": "Cauda Venenosa", "tipo": "braco", "hp_fixo": 160.0},
				{"id": "tronco", "nome": "Tronco", "tipo": "tronco", "hp_fixo": 1200.0},
			]
		_:
			return GoblinDB.partes_de("comum")


static func sortear_variante_horario(rng: RandomNumberGenerator, eh_noite: bool) -> String:
	var r := rng.randf()
	if eh_noite:
		if r < 0.45:
			return "predador_lunar"
		if r < 0.85:
			return "espectro_bosque"
		return "cacador_sem_rosto"
	else:
		if r < 0.44:
			return "lobo_cinzento"
		if r < 0.78:
			return "javali_espinhos"
		return "ente_jovem"


static func criar_emboscada(celula: Vector2i, escala: float, eh_noite: bool, rng: RandomNumberGenerator) -> Inimigo:
	var v := "predador_lunar" if eh_noite else ("lobo_cinzento" if rng.randf() < 0.65 else "javali_espinhos")
	var e := criar(v, escala)
	e.celula = celula
	e.alertado = true
	e.alerta_turnos = 6
	return e


static func povoar_floresta(mapa: Caverna, rng: RandomNumberGenerator, dificuldade_id: String, eh_noite: bool = false) -> Dictionary:
	var inimigos: Array[Inimigo] = []
	var armadilhas: Array[Armadilha] = []
	if mapa == null:
		return {"inimigos": inimigos, "armadilhas": armadilhas}

	var escala := GoblinDB.escala_de(dificuldade_id)
	var ocupadas := {
		mapa.spawn: true,
		mapa.portal_azul: true,
		mapa.portal_vermelho: true,
		mapa.pedestal: true,
	}
	for dir: Vector2i in Caverna.DIRS:
		ocupadas[mapa.pedestal + dir] = true

	var qtd_inimigos := 18 if eh_noite else 16
	var elites_colocados := 0

	for _i in qtd_inimigos:
		var c := _celula_livre_floresta(mapa, ocupadas, rng, 10.0)
		if c == Vector2i(-1, -1):
			continue
		var v := sortear_variante_horario(rng, eh_noite)
		if v == "cacador_sem_rosto":
			if elites_colocados >= 2:
				v = "predador_lunar"
			else:
				elites_colocados += 1
		var e := criar(v, escala)
		e.celula = c
		inimigos.append(e)
		ocupadas[c] = true

	# Garante ao menos 1 Elite (Caçador Sem Rosto) espreitando nas clareiras distantes
	if elites_colocados == 0:
		var ce := _celula_livre_floresta(mapa, ocupadas, rng, 16.0)
		if ce != Vector2i(-1, -1):
			var elite := criar("cacador_sem_rosto", escala)
			elite.celula = ce
			inimigos.append(elite)
			ocupadas[ce] = true

	# 10 Armadilhas de Urso Ocultas espalhadas em trilhas e bordas de clareiras
	for _t in 10:
		var ct := _celula_livre_floresta(mapa, ocupadas, rng, 7.0)
		if ct == Vector2i(-1, -1):
			continue
		var arm := Armadilha.new()
		arm.celula = ct
		arm.tipo = "urso"
		arm.dono = "floresta"
		arm.revelada = false
		arm.ativa = true
		arm.dano_base = float(rng.randi_range(8, 13)) * escala
		armadilhas.append(arm)
		ocupadas[ct] = true

	return {"inimigos": inimigos, "armadilhas": armadilhas}


static func _celula_livre_floresta(mapa: Caverna, ocupadas: Dictionary, rng: RandomNumberGenerator, dist_min_spawn: float) -> Vector2i:
	for _t in 160:
		var x := rng.randi_range(Caverna.MARGEM + 1, mapa.largura - Caverna.MARGEM - 2)
		var y := rng.randi_range(Caverna.MARGEM + 1, mapa.altura - Caverna.MARGEM - 2)
		var c := Vector2i(x, y)
		if not mapa.eh_andavel(c) or ocupadas.has(c):
			continue
		if Vector2(c).distance_to(Vector2(mapa.spawn)) < dist_min_spawn:
			continue
		if Vector2(c).distance_to(Vector2(mapa.pedestal)) < 4.5:
			continue
		return c
	return Vector2i(-1, -1)

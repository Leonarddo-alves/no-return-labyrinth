class_name GameDB
extends RefCounted
## Tabelas de dados do jogo: 5 dificuldades e 4 classes base ativas com papéis de grupo.

const DIFICULDADES := [
	{
		"id": "muito_facil",
		"nome": "Chama Eterna",
		"dreno": 0.7,
		"limite_desmaio": 100.0,
		"descricao": "Dreno de sobrevivência 0.7x",
	},
	{
		"id": "facil",
		"nome": "Peregrino",
		"dreno": 1.0,
		"limite_desmaio": 100.0,
		"descricao": "Dreno de sobrevivência 1.0x",
		"recomendada": true,
	},
	{
		"id": "normal",
		"nome": "Sem Retorno",
		"dreno": 1.2,
		"limite_desmaio": 100.0,
		"descricao": "Dreno de sobrevivência 1.2x",
	},
	{
		"id": "dificil",
		"nome": "Abismo Faminto",
		"dreno": 1.35,
		"limite_desmaio": 100.0,
		"descricao": "Dreno de sobrevivência 1.35x",
	},
	{
		"id": "muito_dificil",
		"nome": "Morte Negra",
		"dreno": 1.5,
		"limite_desmaio": 90.0,
		"descricao": "Dreno 1.5x · desmaio a partir de 90% de cansaço",
	},
]

const RACAS := [
	{
		"id": "humano",
		"nome": "Humano",
		"resumo_bonus": "+1 VIT · +1 PER",
		"passiva": "+15% XP e -15% perda de Sanidade.",
		"bonus": {"FOR": 0, "VIT": 1, "AGI": 0, "INT": 0, "PER": 1},
	},
	{
		"id": "barbaro",
		"nome": "Bárbaro",
		"resumo_bonus": "+2 FOR · +2 VIT · -1 INT",
		"passiva": "+25 kg na mochila e menor penalidade por ferimento nas pernas e carne crua.",
		"bonus": {"FOR": 2, "VIT": 2, "AGI": 0, "INT": -1, "PER": 0},
	},
	{
		"id": "elfo_cinzas",
		"nome": "Elfo das Cinzas",
		"resumo_bonus": "+2 AGI · +2 INT · -1 VIT",
		"passiva": "Mantém visão mínima mesmo com Tocha a 0% e +10% crítico/esquiva.",
		"bonus": {"FOR": 0, "VIT": -1, "AGI": 2, "INT": 2, "PER": 0},
	},
	{
		"id": "anao",
		"nome": "Anão",
		"resumo_bonus": "+2 VIT · +1 FOR · +1 PER · -1 AGI",
		"passiva": "+20% resistência a mutilação/sangramento, bônus em armadilhas e fogueira.",
		"bonus": {"FOR": 1, "VIT": 2, "AGI": -1, "INT": 0, "PER": 1},
	},
]

const CLASSES := [
	{
		"id": "guerreiro",
		"nome": "Guerreiro",
		"papel": "Tanque",
		"descricao": "Defesa alta, escudo e proteção de aliados na linha de frente.",
		"for": 6, "vit": 8, "agi": 5, "int": 3, "per": 4,
	},
	{
		"id": "ladino",
		"nome": "Ladino",
		"papel": "DPS",
		"descricao": "Alto dano físico, críticos letais e precisão na mira por membros.",
		"for": 4, "vit": 5, "agi": 8, "int": 4, "per": 6,
	},
	{
		"id": "patrulheiro",
		"nome": "Patrulheiro",
		"papel": "Utilidade",
		"descricao": "Combate à distância, detecção de armadilhas e cartografia de POIs.",
		"for": 4, "vit": 5, "agi": 6, "int": 4, "per": 8,
	},
	{
		"id": "sacerdote",
		"nome": "Sacerdote",
		"papel": "Suporte",
		"descricao": "Estabilização de sangramentos e recuperação de sanidade do grupo.",
		"for": 4, "vit": 6, "agi": 4, "int": 7, "per": 5,
	},
]


static func dificuldade(id: String) -> Dictionary:
	for d in DIFICULDADES:
		if d["id"] == id:
			return d
	return DIFICULDADES[1]


static func classe(id: String) -> Dictionary:
	for c in CLASSES:
		if c["id"] == id:
			return c
	return CLASSES[0]


static func classe_ativa(id: String) -> bool:
	for c in CLASSES:
		if c["id"] == id:
			return true
	return false


static func dificuldade_padrao() -> String:
	return "facil"


static func classe_padrao() -> String:
	return "guerreiro"


static func raca(id: String) -> Dictionary:
	for r in RACAS:
		if String(r["id"]) == id:
			return r
	return RACAS[0]


static func raca_ativa(id: String) -> bool:
	for r in RACAS:
		if String(r["id"]) == id:
			return true
	return false


static func raca_padrao() -> String:
	return "humano"

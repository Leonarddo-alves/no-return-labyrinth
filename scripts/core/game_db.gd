class_name GameDB
extends RefCounted
## Tabelas de dados do jogo: 5 dificuldades e 4 classes base ativas com papéis de grupo.

const DIFICULDADES := [
	{
		"id": "muito_facil",
		"nome": "Muito Fácil",
		"dreno": 0.7,
		"limite_desmaio": 100.0,
		"descricao": "Dreno de sobrevivência 0.7x",
	},
	{
		"id": "facil",
		"nome": "Fácil",
		"dreno": 1.0,
		"limite_desmaio": 100.0,
		"descricao": "Dreno de sobrevivência 1.0x",
		"recomendada": true,
	},
	{
		"id": "normal",
		"nome": "Normal",
		"dreno": 1.2,
		"limite_desmaio": 100.0,
		"descricao": "Dreno de sobrevivência 1.2x",
	},
	{
		"id": "dificil",
		"nome": "Difícil",
		"dreno": 1.35,
		"limite_desmaio": 100.0,
		"descricao": "Dreno de sobrevivência 1.35x",
	},
	{
		"id": "muito_dificil",
		"nome": "Muito Difícil",
		"dreno": 1.5,
		"limite_desmaio": 90.0,
		"descricao": "Dreno 1.5x · desmaio a partir de 90% de cansaço",
	},
]

const CLASSES := [
	{
		"id": "guerreiro",
		"nome": "Guerreiro",
		"papel": "Tanque",
		"descricao": "Defesa alta, escudo e proteção de aliados na linha de frente.",
		"for": 6, "vit": 7, "agi": 5, "int": 3, "per": 4,
	},
	{
		"id": "ladino",
		"nome": "Ladino",
		"papel": "DPS",
		"descricao": "Alto dano físico, críticos letais e precisão na mira por membros.",
		"for": 3, "vit": 4, "agi": 8, "int": 4, "per": 6,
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

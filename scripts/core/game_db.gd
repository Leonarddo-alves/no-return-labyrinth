class_name GameDB
extends RefCounted
## Tabelas de dados do jogo: dificuldades e classes iniciais.
## Novas classes e dificuldades entram apenas nestas listas.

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
        "id": "barbaro",
        "nome": "Bárbaro",
        "descricao": "Fúria bruta, ossos duros.",
        "for": 8, "vit": 8, "agi": 4, "int": 2, "per": 3,
    },
    {
        "id": "guerreiro",
        "nome": "Guerreiro",
        "descricao": "Aço treinado, passo firme.",
        "for": 6, "vit": 7, "agi": 5, "int": 3, "per": 4,
    },
    {
        "id": "ladino",
        "nome": "Ladino",
        "descricao": "Leve, rápido, sempre atento.",
        "for": 3, "vit": 4, "agi": 8, "int": 4, "per": 6,
    },
    {
        "id": "patrulheiro",
        "nome": "Patrulheiro",
        "descricao": "Olhos que cortam a escuridão.",
        "for": 4, "vit": 5, "agi": 6, "int": 4, "per": 8,
    },
    {
        "id": "mago",
        "nome": "Mago",
        "descricao": "Saber proibido, corpo frágil.",
        "for": 2, "vit": 3, "agi": 4, "int": 9, "per": 6,
    },
    {
        "id": "sacerdote",
        "nome": "Sacerdote",
        "descricao": "Fé que sustenta a carne.",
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


static func dificuldade_padrao() -> String:
    return "facil"


static func classe_padrao() -> String:
    return "barbaro"

class_name EssenciaDB
extends RefCounted
## Catálogo das Essências do Andar 1: bônus, passivas, ativas, drops e extração.
## Dados puros: a absorção e os slots vivem em PlayerCharacter.

const RANKS := {
    "Base": Color(0.600, 0.640, 0.560),
    "Comum": Color(0.640, 0.720, 0.560),
    "Raro": Color(0.420, 0.640, 0.860),
    "Épico": Color(0.700, 0.460, 0.880),
    "Lendário": Color(0.880, 0.700, 0.320),
    "Boss": Color(0.920, 0.340, 0.300),
}

const DEFS := {
    "comum": {
        "nome": "Essência de Goblin Comum",
        "rank": "Base",
        "drop": 0.06,
        "atributo": "AGI",
        "ideal": 6,
        "bonus": {"AGI": 1},
        "passiva": "Instinto de Fuga",
        "passiva_texto": "+15% de chance ao usar Fugir.",
        "ativa": {},
    },
    "arqueiro": {
        "nome": "Essência de Goblin Arqueiro",
        "rank": "Comum",
        "drop": 0.10,
        "atributo": "PER",
        "ideal": 7,
        "bonus": {"PER": 1},
        "passiva": "Mira de Fresta",
        "passiva_texto": "+10% de precisão em ataques à distância e contra membros pequenos.",
        "ativa": {},
    },
    "cacador": {
        "nome": "Essência de Goblin Caçador",
        "rank": "Raro",
        "drop": 0.16,
        "atributo": "PER/AGI",
        "ideal": 8,
        "bonus": {"PER": 2},
        "passiva": "",
        "passiva_texto": "",
        "ativa": {"id": "lancar_rede", "nome": "Lançar Rede", "custo": 14.0, "dica": "Imobiliza as Pernas por 1t, abrindo a Cabeça (escala com PER/AGI)."},
    },
    "xama": {
        "nome": "Essência de Goblin Xamã",
        "rank": "Épico",
        "drop": 0.22,
        "atributo": "INT",
        "ideal": 10,
        "bonus": {"INT": 2},
        "passiva": "",
        "passiva_texto": "",
        "ativa": {"id": "sussurro_sombrio", "nome": "Sussurro Sombrio", "custo": 16.0, "dica": "Dano mágico e reduz a precisão inimiga."},
    },
    "hobgoblin": {
        "nome": "Essência de Hobgoblin",
        "rank": "Lendário",
        "drop": 0.45,
        "atributo": "FOR",
        "ideal": 10,
        "bonus": {"FOR": 2, "VIT": 2},
        "passiva": "Impacto Pesado",
        "passiva_texto": "Aumenta a chance de causar Fratura e romper membros inimigos.",
        "ativa": {},
    },
    "cerbero": {
        "nome": "Essência do Cérbero",
        "rank": "Boss",
        "drop": 0.75,
        "atributo": "FOR",
        "ideal": 12,
        "bonus": {"FOR": 4, "VIT": 4},
        "bonus_alcance": 1,
        "passiva": "Imunidade a Pânico",
        "passiva_texto": "Imune a pânico e regenera 2 Vida a cada 2 turnos fora de combate.",
        "ativa": {"id": "mordida_dilacerante", "nome": "Mordida Dilacerante", "custo": 20.0, "dica": "Golpe feroz com alta chance de amputar um membro inimigo."},
    },
}


static func dados(id: String) -> Dictionary:
    return DEFS.get(id, {})


static func existe(id: String) -> bool:
    return DEFS.has(id)


static func nome(id: String) -> String:
    return String(dados(id).get("nome", "Essência Desconhecida"))


static func rank(id: String) -> String:
    return String(dados(id).get("rank", "Base"))


static func cor_rank(id: String) -> Color:
    return RANKS.get(rank(id), Color(0.700, 0.700, 0.700))


static func do_variante(variante: String) -> String:
    if variante == "cerbero":
        return "cerbero"
    if DEFS.has(variante):
        return variante
    return ""


static func drop_chance(variante: String) -> float:
    var id := do_variante(variante)
    return float(dados(id).get("drop", 0.0))


static func bonus(id: String) -> Dictionary:
    return dados(id).get("bonus", {})


static func bonus_alcance(id: String) -> int:
    return int(dados(id).get("bonus_alcance", 0))


static func passiva(id: String) -> String:
    return String(dados(id).get("passiva", ""))


static func passiva_texto(id: String) -> String:
    return String(dados(id).get("passiva_texto", ""))


static func ativa(id: String) -> Dictionary:
    return dados(id).get("ativa", {})


static func atributo(id: String) -> String:
    return String(dados(id).get("atributo", "INT"))


static func extracao(id: String, p) -> float:
    if p == null:
        return 0.0
    var ideal := maxf(1.0, float(dados(id).get("ideal", 8)))
    var atr := atributo(id)
    var valor := 0.0
    if atr.contains("/"):
        for parte in atr.split("/"):
            valor = maxf(valor, float(p.atributo_efetivo(parte.strip_edges())))
    else:
        valor = float(p.atributo_efetivo(atr))
    return clampf(valor / ideal, 0.10, 1.0)


static func extracao_texto(id: String, p) -> String:
    var pct := roundi(extracao(id, p) * 100.0)
    var atr := atributo(id)
    if pct >= 100:
        return "Extração: 100% — maestria total"
    return "Extração: %d%% — requer mais %s" % [pct, atr]


static func resumo_bonus(id: String) -> String:
    var b := bonus(id)
    var partes: Array[String] = []
    for chave in ["FOR", "VIT", "AGI", "INT", "PER"]:
        if b.has(chave):
            partes.append("+%d %s" % [int(b[chave]), chave])
    if bonus_alcance(id) > 0:
        partes.append("+%d m de alcance" % bonus_alcance(id))
    return "  ·  ".join(partes)


static func efeitos_texto(id: String) -> String:
    var linhas: Array[String] = []
    var resumo := resumo_bonus(id)
    if resumo != "":
        linhas.append(resumo)
    var pas := passiva(id)
    if pas != "":
        linhas.append("Passiva — %s: %s" % [pas, passiva_texto(id)])
    var at := ativa(id)
    if not at.is_empty():
        linhas.append("Ativa — %s (%.0f Est): %s" % [String(at.get("nome", "")), float(at.get("custo", 0.0)), String(at.get("dica", ""))])
    return "  ·  ".join(linhas)
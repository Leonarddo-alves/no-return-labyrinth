class_name ItemDB
extends RefCounted
## Catálogo de itens do Andar 1: equipamentos, consumíveis, tesouros e itens nomeados.
## Sem trava de classe: cada peça apenas declara a aptidão recomendada.

const SLOTS := ["mao_principal", "mao_secundaria", "armadura", "colar", "anel"]

const NOMES_SLOTS := {
    "mao_principal": "Mão Principal",
    "mao_secundaria": "Mão Secundária",
    "armadura": "Armadura",
    "colar": "Colar",
    "anel": "Anel",
}

const DEFS := {
    "tocha": {
        "nome": "Tocha", "tipo": "tocha", "slot": "mao_secundaria", "peso": 0.6,
        "descricao": "Ilumina a caverna. Ocupe a mão secundária para manter a luz viva.",
    },
    "machado": {
        "nome": "Machado de Batalha", "tipo": "arma", "slot": "mao_principal", "peso": 3.5, "maos": 1,
        "aptidao": {"atributo": "FOR", "valor": 6}, "descricao": "Peso brutal em uma só mão.",
    },
    "espada_longa": {
        "nome": "Espada Longa", "tipo": "arma", "slot": "mao_principal", "peso": 2.8, "maos": 1,
        "aptidao": {"atributo": "FOR", "valor": 5}, "descricao": "Aço equilibrado, confiável.",
    },
    "adaga": {
        "nome": "Adaga Curta", "tipo": "arma", "slot": "mao_principal", "peso": 0.9, "maos": 1,
        "aptidao": {"atributo": "AGI", "valor": 5}, "descricao": "Rápida, silenciosa, cruel.",
    },
    "faca": {
        "nome": "Faca de Caça", "tipo": "arma", "slot": "mao_principal", "peso": 0.6, "maos": 1,
        "aptidao": {"atributo": "AGI", "valor": 3}, "descricao": "Uma lâmina simples e gasta.",
    },
    "maca": {
        "nome": "Maça Sagrada", "tipo": "arma", "slot": "mao_principal", "peso": 2.4, "maos": 1,
        "aptidao": {"atributo": "FOR", "valor": 4}, "descricao": "Ferro abençoado contra a carne.",
    },
    "cajado_curto": {
        "nome": "Cajado Curto", "tipo": "arma", "slot": "mao_principal", "peso": 1.4, "maos": 1,
        "aptidao": {"atributo": "INT", "valor": 5}, "descricao": "Um canal para a magia instável.",
    },
    "arco_curto": {
        "nome": "Arco Curto", "tipo": "arma", "slot": "mao_principal", "peso": 1.8, "maos": 2,
        "aptidao": {"atributo": "AGI", "valor": 5}, "descricao": "Ocupa as duas mãos; a tocha precisa ser guardada.",
    },
    "escudo": {
        "nome": "Escudo de Madeira", "tipo": "escudo", "slot": "mao_secundaria", "peso": 3.2,
        "aptidao": {"atributo": "FOR", "valor": 5}, "descricao": "Protege, mas a tocha fica guardada.",
    },
    "armadura_couro": {
        "nome": "Armadura de Couro", "tipo": "armadura", "slot": "armadura", "peso": 4.0,
        "bonus": {"VIT": 1},
        "aptidao": {"atributo": "VIT", "valor": 5}, "descricao": "Couro curtido sobre a pele.",
    },
    "manto_simples": {
        "nome": "Manto Simples", "tipo": "armadura", "slot": "armadura", "peso": 1.5,
        "bonus": {"INT": 1},
        "aptidao": {"atributo": "INT", "valor": 4}, "descricao": "Tecido gasto, cheiro de pó.",
    },
    "racao": {
        "nome": "Ração de Comida", "tipo": "racao", "peso": 0.5, "empilhavel": true, "usa": true,
        "descricao": "Recupera Fome fora de combate.",
    },
    "oleo_tocha": {
        "nome": "Óleo de Tocha", "tipo": "oleo", "peso": 0.6, "empilhavel": true, "usa": true,
        "descricao": "Recarrega o combustível da tocha.",
    },
    "pedra_magica": {
        "nome": "Pedra Mágica", "tipo": "tesouro", "peso": 0.3, "empilhavel": true,
        "descricao": "Fragmento luminoso. Vale ouro na cidade.",
    },
    "frasco_essencia": {
        "nome": "Frasco de Essência", "tipo": "frasco", "peso": 0.5,
        "descricao": "Só um Mago sabe guardar uma Essência sem absorvê-la.",
    },
    "essencia_guardada": {
        "nome": "Essência Engarrafada", "tipo": "essencia_guardada", "peso": 0.1,
        "descricao": "Uma Essência preservada no frasco.",
    },
    "item_desconhecido": {
        "nome": "Item Não-Identificado", "tipo": "desconhecido", "peso": 0.5,
        "descricao": "Não se sabe o que é. Pode estar amaldiçoado.",
    },
    "coleira_ferro": {
        "nome": "Coleira de Ferro do Cérbero", "tipo": "colar", "slot": "colar", "peso": 1.2,
        "nomeado": true, "bonus": {"VIT": 7}, "intimidacao": 8, "sanidade_escuro": 0.5,
        "descricao": "+7 VIT, +8 Intimidação. Reduz em 50% a perda de Sanidade no escuro.",
    },
    "presa_trplice": {
        "nome": "Presa Tríplice de Kael", "tipo": "arma", "slot": "mao_principal", "peso": 1.0, "maos": 1,
        "nomeado": true, "bonus": {"AGI": 10}, "olho_avaliador": 6, "critico_sangramento": true,
        "aptidao": {"atributo": "AGI", "valor": 6},
        "descricao": "+10 AGI, +6 Olho de Avaliador. Críticos aplicam Sangramento ou Veneno.",
    },
    "adaga_dentada": {
        "nome": "Adaga Dentada de Snik", "tipo": "arma", "slot": "mao_principal", "peso": 0.8, "maos": 1,
        "nomeado": true, "bonus": {"AGI": 9}, "passo_fantasma": 6, "revela_armadilhas": 2.0,
        "aptidao": {"atributo": "AGI", "valor": 6},
        "descricao": "+9 AGI, +6 Passo Fantasma. Revela armadilhas no escuro em até 2 m.",
    },
    "cajado_totemico": {
        "nome": "Cajado Totêmico de Grak", "tipo": "arma", "slot": "mao_principal", "peso": 2.2, "maos": 2,
        "nomeado": true, "bonus": {"INT": 11}, "senso_magico": 6, "detecao_magica": 4, "avisa_fenda": true,
        "aptidao": {"atributo": "INT", "valor": 7},
        "descricao": "+11 INT, +6 Senso Mágico, +4 Detecção Mágica. Avisa a direção de Fendas Instáveis.",
    },
}

const EQUIPAVEIS_ALEATORIOS := ["espada_longa", "adaga", "arco_curto", "escudo", "armadura_couro", "manto_simples"]


static func dados(id: String) -> Dictionary:
    return DEFS.get(id, {})


static func existe(id: String) -> bool:
    return DEFS.has(id)


static func nome(id: String) -> String:
    return String(dados(id).get("nome", "Item"))


static func tipo(id: String) -> String:
    return String(dados(id).get("tipo", "misc"))


static func slot(id: String) -> String:
    return String(dados(id).get("slot", ""))


static func peso(id: String) -> float:
    return float(dados(id).get("peso", 0.0))


static func nomeado(id: String) -> bool:
    return bool(dados(id).get("nomeado", false))


static func maos(id: String) -> int:
    return int(dados(id).get("maos", 1))


static func bonus(id: String) -> Dictionary:
    return dados(id).get("bonus", {})


static func aptidao(id: String) -> Dictionary:
    return dados(id).get("aptidao", {})


static func descricao(id: String) -> String:
    return String(dados(id).get("descricao", ""))


static func empilhavel(id: String) -> bool:
    return bool(dados(id).get("empilhavel", false))


static func equipavel(id: String) -> bool:
    return SLOTS.has(slot(id))


static func usa(id: String) -> bool:
    return bool(dados(id).get("usa", false))


static func kit_inicial(classe_id: String) -> Dictionary:
    var equipados := {
        "mao_principal": "faca",
        "mao_secundaria": "tocha",
        "armadura": "",
        "colar": "",
        "anel": "",
    }
    var extra: Array = []
    match classe_id:
        "barbaro":
            equipados["mao_principal"] = "machado"
        "guerreiro":
            equipados["mao_principal"] = "espada_longa"
            extra.append("escudo")
        "ladino":
            equipados["mao_principal"] = "adaga"
            extra.append("faca")
        "rastreador":
            equipados["mao_principal"] = "faca"
            extra.append("arco_curto")
        "mago":
            equipados["mao_principal"] = "cajado_curto"
            extra.append("frasco_essencia")
            extra.append("manto_simples")
        "sacerdote":
            equipados["mao_principal"] = "maca"
    var mochila: Array = []
    for id in extra:
        mochila.append({"id": id, "qtd": 1, "identificado": true, "amaldicoado": false})
    mochila.append({"id": "racao", "qtd": 3, "identificado": true, "amaldicoado": false})
    mochila.append({"id": "oleo_tocha", "qtd": 2, "identificado": true, "amaldicoado": false})
    mochila.append({"id": "pedra_magica", "qtd": 2, "identificado": true, "amaldicoado": false})
    return {"equipados": equipados, "mochila": mochila}
class_name ItemDB
extends RefCounted
## Catálogo de itens do Andar 1: equipamentos, consumíveis, tesouros, saques e itens nomeados.
## Sem trava de classe: cada peça apenas declara a aptidão recomendada.

const SLOTS := ["elmo", "colar", "armadura", "mao_principal", "mao_secundaria", "anel"]

const NOMES_SLOTS := {
    "elmo": "Elmo",
    "colar": "Colar",
    "armadura": "Armadura",
    "mao_principal": "Mão Principal",
    "mao_secundaria": "Mão Secundária",
    "anel": "Anel",
}

const CORES_RARIDADE := {
    "comum": Color(0.46, 0.45, 0.42, 1.0),
    "incomum": Color(0.36, 0.68, 0.44, 1.0),
    "raro": Color(0.36, 0.60, 0.88, 1.0),
    "nomeado": Color(0.92, 0.72, 0.28, 1.0),
}

const NOMES_RARIDADE := {
    "comum": "Comum",
    "incomum": "Incomum",
    "raro": "Raro",
    "nomeado": "Nomeado",
}

const DEFS := {
    "tocha": {
        "nome": "Tocha", "tipo": "tocha", "slot": "mao_secundaria", "peso": 0.6, "valor_ouro": 5,
        "descricao": "Ilumina a caverna. Ocupe a mão secundária para manter a luz viva.",
    },
    "machado": {
        "nome": "Machado de Batalha", "tipo": "arma", "slot": "mao_principal", "peso": 3.5, "maos": 1,
        "durabilidade_max": 75, "valor_ouro": 55,
        "aptidao": {"atributo": "FOR", "valor": 6}, "descricao": "Peso brutal em uma só mão.",
    },
    "espada_longa": {
        "nome": "Espada Longa", "tipo": "arma", "slot": "mao_principal", "peso": 2.8, "maos": 1,
        "durabilidade_max": 75, "valor_ouro": 60,
        "aptidao": {"atributo": "FOR", "valor": 5}, "descricao": "Aço equilibrado, confiável.",
    },
    "adaga": {
        "nome": "Adaga Curta", "tipo": "arma", "slot": "mao_principal", "peso": 0.9, "maos": 1,
        "durabilidade_max": 55, "valor_ouro": 40,
        "aptidao": {"atributo": "AGI", "valor": 5}, "descricao": "Rápida, silenciosa, cruel.",
    },
    "faca": {
        "nome": "Faca de Caça", "tipo": "arma", "slot": "mao_principal", "peso": 0.6, "maos": 1,
        "durabilidade_max": 48, "valor_ouro": 30,
        "aptidao": {"atributo": "AGI", "valor": 3}, "descricao": "Uma lâmina simples e gasta.",
    },
    "maca": {
        "nome": "Maça Sagrada", "tipo": "arma", "slot": "mao_principal", "peso": 2.4, "maos": 1,
        "durabilidade_max": 70, "valor_ouro": 52,
        "aptidao": {"atributo": "FOR", "valor": 4}, "descricao": "Ferro abençoado contra a carne.",
    },
    "cajado_curto": {
        "nome": "Cajado Curto", "tipo": "arma", "slot": "mao_principal", "peso": 1.4, "maos": 1,
        "durabilidade_max": 55, "valor_ouro": 45,
        "aptidao": {"atributo": "INT", "valor": 5}, "descricao": "Um canal para a magia instável.",
    },
    "arco_curto": {
        "nome": "Arco Curto", "tipo": "arma", "slot": "mao_principal", "peso": 1.8, "maos": 2,
        "durabilidade_max": 60, "valor_ouro": 50,
        "aptidao": {"atributo": "AGI", "valor": 5}, "descricao": "Ocupa as duas mãos; a tocha precisa ser guardada.",
    },
    "escudo": {
        "nome": "Escudo de Madeira", "tipo": "escudo", "slot": "mao_secundaria", "peso": 3.2,
        "durabilidade_max": 65, "valor_ouro": 42, "defesa": 0.14,
        "aptidao": {"atributo": "FOR", "valor": 5}, "descricao": "Protege, mas a tocha fica guardada.",
    },
    "armadura_couro": {
        "nome": "Armadura de Couro", "tipo": "armadura", "slot": "armadura", "peso": 4.0,
        "durabilidade_max": 70, "valor_ouro": 65, "defesa": 0.12,
        "bonus": {"VIT": 1},
        "aptidao": {"atributo": "VIT", "valor": 5}, "descricao": "Couro curtido sobre a pele.",
    },
    "manto_simples": {
        "nome": "Manto Simples", "tipo": "armadura", "slot": "armadura", "peso": 1.5,
        "durabilidade_max": 50, "valor_ouro": 36, "defesa": 0.06,
        "bonus": {"INT": 1},
        "aptidao": {"atributo": "INT", "valor": 4}, "descricao": "Tecido gasto, cheiro de pó.",
    },
    "capuz_couro": {
        "nome": "Capuz de Couro", "tipo": "elmo", "slot": "elmo", "peso": 0.7,
        "durabilidade_max": 55, "valor_ouro": 38, "defesa": 0.05, "raridade": "incomum",
        "bonus": {"PER": 1},
        "descricao": "Protege a cabeça nas galerias e apura a visão no escuro.",
    },
    "elmo_ferro": {
        "nome": "Elmo de Ferro Batido", "tipo": "elmo", "slot": "elmo", "peso": 2.2,
        "durabilidade_max": 72, "valor_ouro": 68, "defesa": 0.09, "raridade": "raro",
        "bonus": {"VIT": 1},
        "aptidao": {"atributo": "VIT", "valor": 5}, "descricao": "Casco forjado que absorve golpes pesados na cabeça.",
    },
    # Equipamentos dropados por monstros do Andar 1
    "adaga_enferrujada": {
        "nome": "Adaga Enferrujada", "tipo": "arma", "slot": "mao_principal", "peso": 0.8, "maos": 1,
        "durabilidade_max": 36, "valor_ouro": 22, "sucata": true,
        "aptidao": {"atributo": "AGI", "valor": 3}, "descricao": "Lâmina corroída de goblin comum.",
    },
    "espada_curta_lascada": {
        "nome": "Espada Curta Lascada", "tipo": "arma", "slot": "mao_principal", "peso": 1.8, "maos": 1,
        "durabilidade_max": 42, "valor_ouro": 30, "sucata": true,
        "aptidao": {"atributo": "FOR", "valor": 4}, "descricao": "Fio denteado, mas ainda corta carne.",
    },
    "arco_curto_gasto": {
        "nome": "Arco Curto Gasto", "tipo": "arma", "slot": "mao_principal", "peso": 1.7, "maos": 2,
        "durabilidade_max": 40, "valor_ouro": 36, "sucata": true,
        "aptidao": {"atributo": "AGI", "valor": 4}, "descricao": "Madeira ressecada. Ocupa as duas mãos.",
    },
    "adaga_leve": {
        "nome": "Adaga Leve", "tipo": "arma", "slot": "mao_principal", "peso": 0.6, "maos": 1,
        "durabilidade_max": 44, "valor_ouro": 32, "sucata": true,
        "aptidao": {"atributo": "AGI", "valor": 4}, "descricao": "Lâmina secundária dos arqueiros goblins.",
    },
    "couro_remendado": {
        "nome": "Armadura de Couro Remendado", "tipo": "armadura", "slot": "armadura", "peso": 3.8,
        "durabilidade_max": 52, "valor_ouro": 48, "defesa": 0.10,
        "bonus": {"VIT": 1},
        "aptidao": {"atributo": "VIT", "valor": 4}, "descricao": "Retalhos costurados com tendões de caça.",
    },
    "cajado_osso": {
        "nome": "Cajado de Osso", "tipo": "arma", "slot": "mao_principal", "peso": 1.5, "maos": 1,
        "durabilidade_max": 45, "valor_ouro": 52,
        "bonus": {"INT": 1},
        "aptidao": {"atributo": "INT", "valor": 5}, "descricao": "Entalhado em fêmur escurecido por rituais.",
    },
    "amuleto_tosco": {
        "nome": "Amuleto Tosco", "tipo": "colar", "slot": "colar", "peso": 0.4, "valor_ouro": 42,
        "bonus": {"PER": 1},
        "descricao": "Dentes e pedra polida pendurados em cordão de couro.",
    },
    "clava_pesada": {
        "nome": "Clava Pesada", "tipo": "arma", "slot": "mao_principal", "peso": 5.5, "maos": 2,
        "durabilidade_max": 68, "valor_ouro": 85,
        "bonus": {"FOR": 2},
        "aptidao": {"atributo": "FOR", "valor": 7}, "descricao": "Tronco ferrado de Hobgoblin. Ocupa as duas mãos.",
    },
    "escudo_ferro_amassado": {
        "nome": "Escudo de Ferro Amassado", "tipo": "escudo", "slot": "mao_secundaria", "peso": 4.5,
        "durabilidade_max": 64, "valor_ouro": 75, "defesa": 0.20,
        "bonus": {"VIT": 1},
        "aptidao": {"atributo": "FOR", "valor": 6}, "descricao": "Pesado e marcado por golpes, mas aguenta impacto.",
    },
    "armadura_pesada_gasta": {
        "nome": "Armadura Pesada Gasta", "tipo": "armadura", "slot": "armadura", "peso": 7.5,
        "durabilidade_max": 76, "valor_ouro": 115, "defesa": 0.22,
        "bonus": {"VIT": 2},
        "aptidao": {"atributo": "VIT", "valor": 6}, "descricao": "Placas amassadas de ferro bruto.",
    },
    "presas_cerbero": {
        "nome": "Presas do Cérbero", "tipo": "tesouro", "peso": 1.4, "valor_ouro": 220,
        "descricao": "Troféu raro de três presas gigantes. Vale uma fortuna na cidade.",
    },
    # Consumíveis e tesouros
    "bandagem": {
        "nome": "Bandagem Limpa", "tipo": "bandagem", "peso": 0.2, "empilhavel": true, "usa": true, "valor_ouro": 18,
        "descricao": "Estanca sangramento e trata um membro ferido (pode ser aplicada clicando direto na silhueta anatômica).",
    },
    "oleo_tocha": {
        "nome": "Óleo de Tocha", "tipo": "oleo", "peso": 0.6, "empilhavel": true, "usa": true, "valor_ouro": 14,
        "descricao": "Recarrega o combustível da tocha ou acende uma fogueira (F).",
    },
    "tempero_caro": {
        "nome": "Tempero Caro", "tipo": "tempero", "peso": 0.2, "empilhavel": true, "valor_ouro": 95,
        "descricao": "Especiarias raras da cidade. Ao assar carne na fogueira, corta em mais 50% a perda de Sanidade e bloqueia vômito por nojo.",
    },
    "pedra_magica_pequena": {
        "nome": "Pedra Mágica Pequena", "tipo": "tesouro", "peso": 0.2, "empilhavel": true, "valor_ouro": 15, "sucata": true,
        "descricao": "Lasca luminosa pequena. Vale ouro na cidade.",
    },
    "pedra_magica": {
        "nome": "Pedra Mágica", "tipo": "tesouro", "peso": 0.3, "empilhavel": true, "valor_ouro": 30, "sucata": true,
        "descricao": "Fragmento luminoso. Vale ouro na cidade.",
    },
    "pedra_magica_media": {
        "nome": "Pedra Mágica Média", "tipo": "tesouro", "peso": 0.5, "empilhavel": true, "valor_ouro": 60,
        "descricao": "Núcleo mágico polido. Bom valor na cidade.",
    },
    "pedra_magica_grande": {
        "nome": "Pedra Mágica Grande", "tipo": "tesouro", "peso": 0.9, "empilhavel": true, "valor_ouro": 140,
        "descricao": "Gema mágica densa de criatura lendária.",
    },
    "frasco_essencia": {
        "nome": "Frasco de Essência", "tipo": "frasco", "peso": 0.5, "valor_ouro": 300,
        "descricao": "Recipiente alquímico selado de alto valor comercial.",
    },
    "essencia_guardada": {
        "nome": "Essência Engarrafada", "tipo": "essencia_guardada", "peso": 0.1, "valor_ouro": 500,
        "descricao": "Uma Essência preservada no frasco.",
    },
    "item_desconhecido": {
        "nome": "Item Não-Identificado", "tipo": "desconhecido", "peso": 0.5, "valor_ouro": 40,
        "descricao": "Não se sabe o que é. Pode estar amaldiçoado.",
    },
    "mapa_cadaver": {
        "nome": "Mapa Rabiscado de Explorador", "tipo": "mapa", "peso": 0.2, "valor_ouro": 18,
        "descricao": "Um pergaminho encontrado em um cadáver. Pode ser equipado no slot inferior (M) — mas nem todo mapa é confiável.",
    },
    # Itens Nomeados do Andar 1
    "coleira_ferro": {
        "nome": "Coleira de Ferro do Cérbero", "tipo": "colar", "slot": "colar", "peso": 1.2, "valor_ouro": 450,
        "nomeado": true, "bonus": {"VIT": 7}, "intimidacao": 8, "sanidade_escuro": 0.5,
        "descricao": "+7 VIT, +8 Intimidação. Reduz em 50% a perda de Sanidade no escuro.",
    },
    "presa_trplice": {
        "nome": "Presa Tríplice de Kael", "tipo": "arma", "slot": "mao_principal", "peso": 1.0, "maos": 1,
        "durabilidade_max": 95, "valor_ouro": 520,
        "nomeado": true, "bonus": {"AGI": 10}, "olho_avaliador": 6, "critico_sangramento": true,
        "aptidao": {"atributo": "AGI", "valor": 6},
        "descricao": "+10 AGI, +6 Olho de Avaliador. Críticos aplicam Sangramento ou Veneno.",
    },
    "adaga_dentada": {
        "nome": "Adaga Dentada de Snik", "tipo": "arma", "slot": "mao_principal", "peso": 0.8, "maos": 1,
        "durabilidade_max": 90, "valor_ouro": 420,
        "nomeado": true, "bonus": {"AGI": 9}, "passo_fantasma": 6, "revela_armadilhas": 2.0,
        "aptidao": {"atributo": "AGI", "valor": 6},
        "descricao": "+9 AGI, +6 Passo Fantasma. Revela armadilhas no escuro em até 2 m.",
    },
    "cajado_totemico": {
        "nome": "Cajado Totêmico de Grak", "tipo": "arma", "slot": "mao_principal", "peso": 2.2, "maos": 2,
        "durabilidade_max": 95, "valor_ouro": 460,
        "nomeado": true, "bonus": {"INT": 11}, "senso_magico": 6, "detecao_magica": 4, "avisa_fenda": true,
        "aptidao": {"atributo": "INT", "valor": 7},
        "descricao": "+11 INT, +6 Senso Mágico, +4 Detecção Mágica. Avisa a direção de Fendas Instáveis.",
    },
}

const EQUIPAVEIS_ALEATORIOS := [
    "espada_longa", "adaga", "arco_curto", "escudo", "armadura_couro", "manto_simples", "amuleto_tosco",
]


static func dados(id: String) -> Dictionary:
    if DEFS.has(id):
        return DEFS[id]
    if FoodDB.eh_comida(id):
        return FoodDB.dados(id)
    return {}


static func existe(id: String) -> bool:
    return DEFS.has(id) or FoodDB.eh_comida(id)


static func nome(id: String) -> String:
    return String(dados(id).get("nome", "Item"))


static func tipo(id: String) -> String:
    if FoodDB.eh_comida(id):
        return "comida"
    return String(dados(id).get("tipo", "misc"))


static func slot(id: String) -> String:
    return String(dados(id).get("slot", ""))


static func peso(id: String, entrada := {}) -> float:
    if FoodDB.eh_comida(id):
        var tam := String(entrada.get("tamanho", FoodDB.dados(id).get("tamanho", "Media")))
        return FoodDB.peso_tamanho(tam)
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
    if FoodDB.eh_comida(id):
        return false
    return bool(dados(id).get("empilhavel", false))


static func equipavel(id: String) -> bool:
    return SLOTS.has(slot(id))


static func usa(id: String) -> bool:
    if FoodDB.eh_comida(id):
        return true
    return bool(dados(id).get("usa", false))


static func tem_durabilidade(id: String) -> bool:
    var t := tipo(id)
    return (t == "arma" or t == "escudo" or t == "armadura" or t == "elmo") and int(dados(id).get("durabilidade_max", 0)) > 0


static func raridade(id: String) -> String:
    if nomeado(id):
        return "nomeado"
    var d := dados(id)
    if d.has("raridade"):
        return String(d["raridade"])
    var val := int(d.get("valor_ouro", 0))
    if val >= 80:
        return "raro"
    if val >= 45 or not Dictionary(d.get("bonus", {})).is_empty():
        return "incomum"
    return "comum"


static func nome_raridade(rar: String) -> String:
    return String(NOMES_RARIDADE.get(rar, "Comum"))


static func cor_raridade(id: String) -> Color:
    return CORES_RARIDADE.get(raridade(id), CORES_RARIDADE["comum"])


## Filtragem segura para "Vender Sucata": retorna true APENAS para sucata/espólio comum
## ou comida estragada (1 gold), protegendo estritamente itens úteis, raros, favoritos,
## equipados, não-identificados, de missão, médicos, comidas frescas/rações, tochas, giz e essências.
static func eh_sucata_vendavel(entrada: Dictionary) -> bool:
    if entrada.is_empty():
        return false
    var id := String(entrada.get("id", ""))
    if id == "":
        return false
    # Proteções estritas prioritárias
    if bool(entrada.get("equipado", false)) or bool(entrada.get("favorito", false)) or bool(entrada.get("missao", false)):
        return false
    if not bool(entrada.get("identificado", true)) or id == "item_desconhecido":
        return false
    if nomeado(id):
        return false
    var t := tipo(id)
    if t in ["tocha", "oleo", "bandagem", "pocao", "giz", "mapa", "tempero", "frasco", "essencia_guardada", "essencia", "desconhecido", "missao"]:
        return false
    if id in ["tocha", "oleo_tocha", "bandagem", "pocao", "giz", "tempero_caro", "mapa_cadaver", "frasco_essencia", "essencia_guardada"]:
        return false
    if id.find("chave") >= 0 or id.find("catalisador") >= 0:
        return false
    # Comidas: protege estritamente comidas frescas/passadas/rações; libera APENAS carne/comida podre (Estragada = 1 gold)
    if FoodDB.eh_comida(id):
        return String(entrada.get("estado", "Fresca")) == "Estragada"
    # Protege qualquer raridade superior a Comum (Incomum/Verde, Raro/Azul, Épico/Roxo, Lendário/Laranja, Nomeado)
    var rar := String(entrada.get("raridade", raridade(id))).to_lower()
    if rar != "comum":
        return false
    # Elegíveis: marcados como sucata/espólio ou tesouro comum de venda
    if bool(entrada.get("sucata", false)) or bool(dados(id).get("sucata", false)):
        return true
    if t in ["sucata", "espolio", "tesouro"]:
        return true
    return false


static func sigla_item(id: String) -> String:
    if id == "item_desconhecido":
        return "???"
    if FoodDB.eh_comida(id):
        return "COM"
    match tipo(id):
        "elmo":
            return "ELM"
        "armadura":
            return "ARM"
        "escudo":
            return "ESC"
        "colar":
            return "COL"
        "anel":
            return "ANL"
        "tocha":
            return "TOC"
        "oleo":
            return "OLE"
        "bandagem":
            return "BND"
        "mapa":
            return "MAP"
        "tesouro":
            return "TES"
        "tempero":
            return "TMP"
        "arma":
            if id.begins_with("arco"):
                return "ARC"
            if id.begins_with("adaga") or id.begins_with("faca") or id == "presa_trplice":
                return "ADG"
            if id.begins_with("maca") or id.begins_with("clava"):
                return "MAC"
            if id.begins_with("cajado"):
                return "CAJ"
            return "ESP"
        _:
            return "ITM"


static func durabilidade_max(id: String) -> int:
    return int(dados(id).get("durabilidade_max", 0))


static func valor_ouro(id: String) -> int:
    return int(dados(id).get("valor_ouro", 25))


static func defesa_item(id: String) -> float:
    return float(dados(id).get("defesa", 0.0))


static func criar_equipamento_com_durabilidade(id: String, frac_dur := 1.0) -> Dictionary:
    var entrada := {"id": id, "qtd": 1, "identificado": true, "amaldicoado": false}
    if tem_durabilidade(id):
        var dmax := durabilidade_max(id)
        var atual := clampi(roundi(float(dmax) * frac_dur), 1, dmax)
        entrada["durabilidade_max"] = dmax
        entrada["durabilidade_atual"] = atual
        var r := float(atual) / float(dmax)
        entrada["aviso_50"] = r < 0.50
        entrada["aviso_25"] = r < 0.25
        entrada["aviso_5"] = r < 0.05
        entrada["quebrado"] = atual <= 0
    return entrada


static func gerar_saque_inimigo(variante: String, rng: RandomNumberGenerator) -> Array:
    var itens: Array = []
    match variante:
        "comum":
            var arma := "adaga_enferrujada" if rng.randf() < 0.55 else "espada_curta_lascada"
            itens.append(criar_equipamento_com_durabilidade(arma, rng.randf_range(0.30, 0.75)))
            itens.append(FoodDB.criar_entrada("carne_goblin_pequena", "Pequena", 1))
            if rng.randf() < 0.60:
                itens.append({"id": "pedra_magica_pequena", "qtd": 1, "identificado": true, "amaldicoado": false})
        "arqueiro":
            var arma := "arco_curto_gasto" if rng.randf() < 0.55 else "adaga_leve"
            itens.append(criar_equipamento_com_durabilidade(arma, rng.randf_range(0.30, 0.75)))
            itens.append(FoodDB.criar_entrada("carne_goblin_pequena", "Pequena", 1))
            itens.append({"id": "pedra_magica", "qtd": 1, "identificado": true, "amaldicoado": false})
        "cacador":
            var eq := "faca" if rng.randf() < 0.50 else "couro_remendado"
            itens.append(criar_equipamento_com_durabilidade(eq, rng.randf_range(0.30, 0.75)))
            var carne := "carne_goblin_media" if rng.randf() < 0.50 else "carne_goblin_pequena"
            itens.append(FoodDB.criar_entrada(carne, "", 1))
            itens.append({"id": "pedra_magica", "qtd": 1, "identificado": true, "amaldicoado": false})
            if rng.randf() < 0.05:
                itens.append(criar_equipamento_com_durabilidade("adaga_dentada", rng.randf_range(0.55, 0.85)))
        "xama":
            var eq := "cajado_osso" if rng.randf() < 0.55 else "amuleto_tosco"
            itens.append(criar_equipamento_com_durabilidade(eq, rng.randf_range(0.30, 0.75)))
            itens.append(FoodDB.criar_entrada("carne_goblin_pequena", "Pequena", 1))
            itens.append({"id": "pedra_magica_media", "qtd": 1, "identificado": true, "amaldicoado": false})
            if rng.randf() < 0.06:
                itens.append(criar_equipamento_com_durabilidade("cajado_totemico", rng.randf_range(0.55, 0.85)))
        "hobgoblin":
            var opcoes := ["clava_pesada", "escudo_ferro_amassado", "armadura_pesada_gasta"]
            var eq := String(opcoes[rng.randi_range(0, opcoes.size() - 1)])
            itens.append(criar_equipamento_com_durabilidade(eq, rng.randf_range(0.30, 0.75)))
            itens.append(FoodDB.criar_entrada("carne_hobgoblin_media", "Media", 1))
            itens.append({"id": "pedra_magica_grande", "qtd": 1, "identificado": true, "amaldicoado": false})
        "cerbero":
            itens.append({"id": "presas_cerbero", "qtd": 1, "identificado": true, "amaldicoado": false})
            itens.append(FoodDB.criar_entrada("carne_cerbero_grande", "Grande", 1))
            var nomeado_id := CerberoDB.nomeado_aleatorio(rng)
            itens.append(criar_equipamento_com_durabilidade(nomeado_id, 1.0))
        "lobo_cinzento":
            itens.append(FoodDB.criar_entrada("carne_fresca", "Media", 1))
            if rng.randf() < 0.65:
                itens.append({"id": "pedra_magica", "qtd": 1, "identificado": true, "amaldicoado": false})
        "javali_espinhos":
            itens.append(FoodDB.criar_entrada("carne_fresca", "Media", rng.randi_range(1, 2)))
            itens.append({"id": "pedra_magica", "qtd": 1, "identificado": true, "amaldicoado": false})
            if rng.randf() < 0.30:
                itens.append(criar_equipamento_com_durabilidade("armadura_couro", rng.randf_range(0.45, 0.85)))
        "ente_jovem":
            itens.append({"id": "pedra_magica_media", "qtd": 1, "identificado": true, "amaldicoado": false})
            if rng.randf() < 0.55:
                itens.append({"id": "bandagem", "qtd": 1, "identificado": true, "amaldicoado": false})
            if rng.randf() < 0.35:
                itens.append(criar_equipamento_com_durabilidade("cajado_curto", rng.randf_range(0.55, 0.90)))
        "predador_lunar":
            itens.append(FoodDB.criar_entrada("carne_fresca", "Media", 2))
            itens.append({"id": "pedra_magica_media", "qtd": 2, "identificado": true, "amaldicoado": false})
            if rng.randf() < 0.45:
                itens.append(criar_equipamento_com_durabilidade("adaga", rng.randf_range(0.65, 0.95)))
        "espectro_bosque":
            itens.append({"id": "pedra_magica_grande", "qtd": 1, "identificado": true, "amaldicoado": false})
            itens.append({"id": "oleo_tocha", "qtd": 1, "identificado": true, "amaldicoado": false})
            if rng.randf() < 0.45:
                itens.append(criar_equipamento_com_durabilidade("manto_simples", rng.randf_range(0.65, 0.95)))
        "cacador_sem_rosto":
            itens.append({"id": "pedra_magica_grande", "qtd": 2, "identificado": true, "amaldicoado": false})
            itens.append(criar_equipamento_com_durabilidade("arco_curto" if rng.randf() < 0.55 else "capuz_couro", rng.randf_range(0.75, 1.0)))
            itens.append({"id": "pocao", "qtd": 1, "identificado": true, "amaldicoado": false})
        "wyvern_noturno":
            itens.append(FoodDB.criar_entrada("carne_fresca", "Grande", 2))
            itens.append({"id": "pedra_magica_grande", "qtd": 3, "identificado": true, "amaldicoado": false})
            itens.append(criar_equipamento_com_durabilidade(CerberoDB.nomeado_aleatorio(rng), 1.0))
    if variante != "cerbero" and variante != "wyvern_noturno" and rng.randf() < 0.14:
        var amaldicoado := rng.randf() < 0.28
        var resultado := String(EQUIPAVEIS_ALEATORIOS[rng.randi_range(0, EQUIPAVEIS_ALEATORIOS.size() - 1)])
        itens.append({"id": "item_desconhecido", "qtd": 1, "identificado": false, "amaldicoado": amaldicoado, "resultado": resultado})
    return itens


static func kit_inicial(classe_id: String) -> Dictionary:
    var equipados := {
        "elmo": "",
        "colar": "",
        "armadura": "",
        "mao_principal": "faca",
        "mao_secundaria": "tocha",
        "anel": "",
    }
    var extra: Array = []
    match classe_id:
        "guerreiro":
            equipados["mao_principal"] = "espada_longa"
            equipados["armadura"] = "armadura_couro"
            extra.append("escudo")
        "ladino":
            equipados["mao_principal"] = "adaga"
            extra.append("faca")
        "patrulheiro":
            equipados["mao_principal"] = "faca"
            extra.append("arco_curto")
        "sacerdote":
            equipados["mao_principal"] = "maca"
        _:
            equipados["mao_principal"] = "espada_longa"
            extra.append("escudo")
    var mochila: Array = []
    for id in extra:
        mochila.append(criar_equipamento_com_durabilidade(String(id), 1.0))
    for comida in FoodDB.entradas_iniciais(classe_id):
        mochila.append(comida)
    mochila.append({"id": "bandagem", "qtd": 2, "identificado": true, "amaldicoado": false})
    mochila.append({"id": "oleo_tocha", "qtd": 2, "identificado": true, "amaldicoado": false})
    mochila.append({"id": "pedra_magica", "qtd": 2, "identificado": true, "amaldicoado": false})
    return {"equipados": equipados, "mochila": mochila}

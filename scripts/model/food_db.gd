class_name FoodDB
extends RefCounted
## Comidas por tamanho, estado (validade), paladar híbrido (classe + sorteio) e vômito por nojo.
## Estrutura reutilizável para o jogador e futuros NPCs aliados/rivais.

const TODAS_TAGS := [
    "carne", "crua", "assada", "seca", "salgada", "doce", "pao", "queijo",
    "frutas", "ervas", "caca", "racao", "viscosa", "monstro", "consagrada", "nobre",
]

const TAGS_SORTEIO_GOSTO := [
    "carne", "assada", "seca", "salgada", "doce", "pao", "queijo", "frutas", "ervas", "caca", "nobre",
]

const TAGS_SORTEIO_NOJO := [
    "crua", "seca", "salgada", "doce", "queijo", "ervas", "racao", "viscosa", "nobre",
]

const NOMES_TAGS := {
    "carne": "Carne",
    "crua": "Crua",
    "assada": "Assada",
    "seca": "Seca",
    "salgada": "Salgada",
    "doce": "Doce",
    "pao": "Pão",
    "queijo": "Queijo",
    "frutas": "Frutas",
    "ervas": "Ervas",
    "caca": "Caça",
    "racao": "Ração",
    "viscosa": "Viscosa",
    "monstro": "Monstro",
    "consagrada": "Consagrada",
    "nobre": "Nobre",
}

const TAMANHOS := {
    "Pequena": {"fome": 18.0, "peso": 0.3, "san_monstro": 12.0, "corrupcao": 12},
    "Media": {"fome": 38.0, "peso": 0.7, "san_monstro": 18.0, "corrupcao": 18},
    "Grande": {"fome": 68.0, "peso": 1.4, "san_monstro": 26.0, "corrupcao": 25},
}

const PALADAR_CLASSE := {
    "barbaro": {
        "gostos": ["carne", "assada"],
        "nojos": ["doce", "nobre"],
        "tolerancia_monstro": 0.60,
        "comida_inicial": "carne_seca",
        "iniciais": [{"tamanho": "Media", "qtd": 2}, {"tamanho": "Pequena", "qtd": 1}],
    },
    "guerreiro": {
        "gostos": ["pao", "assada"],
        "nojos": ["crua", "viscosa"],
        "tolerancia_monstro": 1.00,
        "comida_inicial": "racao_militar",
        "iniciais": [{"tamanho": "Media", "qtd": 2}, {"tamanho": "Pequena", "qtd": 1}],
    },
    "ladino": {
        "gostos": ["frutas", "queijo"],
        "nojos": ["racao", "crua"],
        "tolerancia_monstro": 1.00,
        "comida_inicial": "pao_queijo_frutas",
        "iniciais": [{"tamanho": "Pequena", "qtd": 3}],
    },
    "patrulheiro": {
        "gostos": ["caca", "assada"],
        "nojos": ["doce", "nobre"],
        "tolerancia_monstro": 0.25,
        "comida_inicial": "tiras_caca",
        "iniciais": [{"tamanho": "Media", "qtd": 2}, {"tamanho": "Pequena", "qtd": 1}],
    },
    "mago": {
        "gostos": ["doce", "ervas", "frutas"],
        "nojos": ["crua", "carne", "viscosa"],
        "tolerancia_monstro": 1.50,
        "comida_inicial": "pao_mel_ervas",
        "iniciais": [{"tamanho": "Media", "qtd": 2}, {"tamanho": "Pequena", "qtd": 1}],
    },
    "sacerdote": {
        "gostos": ["pao", "frutas", "ervas"],
        "nojos": ["monstro", "crua"],
        "tolerancia_monstro": 1.75,
        "comida_inicial": "pao_consagrado",
        "iniciais": [{"tamanho": "Media", "qtd": 2}, {"tamanho": "Pequena", "qtd": 1}],
    },
}

const COMIDAS := {
    "carne_seca": {
        "nome": "Carne Seca Defumada",
        "tamanho": "Media",
        "tags": ["carne", "seca"],
        "eh_carne_monstro": false,
        "validade_passada": 96,
        "validade_estragada": 192,
        "descricao": "Tiras defumadas de carne curada. Sustenta bem.",
    },
    "racao_militar": {
        "nome": "Ração Militar",
        "tamanho": "Media",
        "tags": ["racao", "seca", "salgada"],
        "eh_carne_monstro": false,
        "validade_passada": 192,
        "validade_estragada": 336,
        "descricao": "Ração de campanha de alta validade. Dura quase a semana toda.",
    },
    "pao_queijo_frutas": {
        "nome": "Pão com Queijo e Frutas Secas",
        "tamanho": "Pequena",
        "tags": ["pao", "queijo", "frutas"],
        "eh_carne_monstro": false,
        "validade_passada": 72,
        "validade_estragada": 144,
        "descricao": "Porção leve e prática de viagem.",
    },
    "tiras_caca": {
        "nome": "Tiras de Caça e Castanhas",
        "tamanho": "Media",
        "tags": ["caca", "seca"],
        "eh_carne_monstro": false,
        "validade_passada": 120,
        "validade_estragada": 240,
        "descricao": "Carne de caça curada com castanhas da floresta.",
    },
    "pao_mel_ervas": {
        "nome": "Pão de Mel e Ervas",
        "tamanho": "Media",
        "tags": ["doce", "pao", "ervas"],
        "eh_carne_monstro": false,
        "validade_passada": 84,
        "validade_estragada": 168,
        "descricao": "Aromático e doce; mantém a mente desperta.",
    },
    "pao_consagrado": {
        "nome": "Pão Consagrado e Frutas",
        "tamanho": "Media",
        "tags": ["consagrada", "pao", "frutas"],
        "eh_carne_monstro": false,
        "sanidade_fresca": 3.0,
        "validade_passada": 72,
        "validade_estragada": 144,
        "descricao": "Abençoado na Catedral (+3 Sanidade se fresco).",
    },
    "racao": {
        "nome": "Ração de Comida",
        "tamanho": "Media",
        "tags": ["racao", "seca"],
        "eh_carne_monstro": false,
        "validade_passada": 120,
        "validade_estragada": 240,
        "descricao": "Ração simples de viagem.",
    },
    "carne_goblin_pequena": {
        "nome": "Carne de Goblin",
        "tamanho": "Pequena",
        "tags": ["carne", "crua", "monstro", "viscosa"],
        "eh_carne_monstro": true,
        "validade_passada": 24,
        "validade_estragada": 48,
        "descricao": "Carne esverdeada e crua de goblin. Cheira a podridão.",
    },
    "carne_goblin_media": {
        "nome": "Carne de Goblin Caçador",
        "tamanho": "Media",
        "tags": ["carne", "crua", "monstro", "viscosa"],
        "eh_carne_monstro": true,
        "validade_passada": 24,
        "validade_estragada": 48,
        "descricao": "Corte fibroso de goblin caçador. Cru e viscoso.",
    },
    "carne_hobgoblin_media": {
        "nome": "Carne de Hobgoblin",
        "tamanho": "Media",
        "tags": ["carne", "crua", "monstro"],
        "eh_carne_monstro": true,
        "validade_passada": 30,
        "validade_estragada": 60,
        "descricao": "Carne densa e sangrenta de Hobgoblin.",
    },
    "carne_cerbero_grande": {
        "nome": "Carne de Cérbero",
        "tamanho": "Grande",
        "tags": ["carne", "crua", "monstro"],
        "eh_carne_monstro": true,
        "validade_passada": 36,
        "validade_estragada": 72,
        "descricao": "Corte colossal e quente de Cérbero. Pulsa com energia sombria.",
    },
    "cogumelo_caverna": {
        "nome": "Cogumelo de Caverna",
        "tamanho": "Pequena",
        "tags": ["ervas", "crua"],
        "eh_carne_monstro": false,
        "validade_passada": 48,
        "validade_estragada": 96,
        "descricao": "Fungo colhido nas paredes úmidas. Pode ser comestível, alucinógeno ou venenoso.",
    },
}


static func eh_comida(id: String) -> bool:
    return COMIDAS.has(id)


static func dados(id: String) -> Dictionary:
    return COMIDAS.get(id, {})


static func peso_tamanho(tamanho: String) -> float:
    return float(TAMANHOS.get(tamanho, TAMANHOS["Media"]).get("peso", 0.7))


static func fome_base_tamanho(tamanho: String) -> float:
    return float(TAMANHOS.get(tamanho, TAMANHOS["Media"]).get("fome", 38.0))


static func criar_entrada(id: String, tamanho_override := "", qtd := 1) -> Dictionary:
    var d := dados(id)
    var tam := tamanho_override if tamanho_override != "" else String(d.get("tamanho", "Media"))
    var tags: Array = Array(d.get("tags", [])).duplicate()
    return {
        "id": id,
        "qtd": maxi(1, qtd),
        "identificado": true,
        "amaldicoado": false,
        "tamanho": tam,
        "estado": "Fresca",
        "idade_turnos": 0,
        "tags": tags,
        "eh_carne_monstro": bool(d.get("eh_carne_monstro", false)),
    }


static func entradas_iniciais(classe_id: String) -> Array:
    var cfg: Dictionary = PALADAR_CLASSE.get(classe_id, PALADAR_CLASSE["guerreiro"])
    var comida_id := String(cfg.get("comida_inicial", "racao_militar"))
    var lista: Array = []
    for item in cfg.get("iniciais", []):
        var tam := String(item.get("tamanho", "Media"))
        var qtd := int(item.get("qtd", 1))
        for _i in qtd:
            lista.append(criar_entrada(comida_id, tam, 1))
    return lista


static func sortear_paladar(classe_id: String, rng: RandomNumberGenerator) -> Dictionary:
    var cfg: Dictionary = PALADAR_CLASSE.get(classe_id, PALADAR_CLASSE["guerreiro"])
    var gostos: Array[String] = []
    for t in cfg.get("gostos", []):
        gostos.append(String(t))
    var nojos: Array[String] = []
    for t in cfg.get("nojos", []):
        nojos.append(String(t))

    var comida_id := String(cfg.get("comida_inicial", ""))
    var tags_inicial: Array = Array(dados(comida_id).get("tags", []))

    var cand_gosto: Array[String] = []
    for tag in TAGS_SORTEIO_GOSTO:
        if not gostos.has(tag) and not nojos.has(tag):
            cand_gosto.append(tag)
    var gosto_pessoal := ""
    if not cand_gosto.is_empty():
        gosto_pessoal = cand_gosto[rng.randi_range(0, cand_gosto.size() - 1)]
        gostos.append(gosto_pessoal)

    var cand_nojo: Array[String] = []
    for tag in TAGS_SORTEIO_NOJO:
        if not gostos.has(tag) and not nojos.has(tag) and not tags_inicial.has(tag):
            cand_nojo.append(tag)
    var nojo_pessoal := ""
    if not cand_nojo.is_empty():
        nojo_pessoal = cand_nojo[rng.randi_range(0, cand_nojo.size() - 1)]
        nojos.append(nojo_pessoal)

    return {
        "gostos": gostos,
        "nojos": nojos,
        "gosto_pessoal": gosto_pessoal,
        "nojo_pessoal": nojo_pessoal,
        "tolerancia_monstro": float(cfg.get("tolerancia_monstro", 1.0)),
    }


static func envelhecer_entrada(entrada: Dictionary, turnos: int) -> void:
    if turnos <= 0 or entrada == null or entrada.is_empty():
        return
    var id := String(entrada.get("id", ""))
    if not eh_comida(id):
        return
    var d := dados(id)
    var idade := int(entrada.get("idade_turnos", 0)) + turnos
    entrada["idade_turnos"] = idade
    var lim_passada := int(d.get("validade_passada", 72))
    var lim_estragada := int(d.get("validade_estragada", 144))
    if idade >= lim_estragada:
        entrada["estado"] = "Estragada"
    elif idade >= lim_passada:
        entrada["estado"] = "Passada"
    else:
        entrada["estado"] = "Fresca"


static func afinidade(entrada: Dictionary, p) -> String:
    if p == null or entrada == null:
        return "neutra"
    var tags: Array = entrada.get("tags", dados(String(entrada.get("id", ""))).get("tags", []))
    for t in tags:
        if p.paladar_nojos.has(String(t)):
            return "nojo"
    for t in tags:
        if p.paladar_gostos.has(String(t)):
            return "favorita"
    return "neutra"


static func texto_tags(tags: Array[String]) -> String:
    var nomes: Array[String] = []
    for t in tags:
        nomes.append(String(NOMES_TAGS.get(t, t.capitalize())))
    return ", ".join(nomes)


static func rotulo_comida(entrada: Dictionary) -> String:
    var id := String(entrada.get("id", ""))
    var base := String(dados(id).get("nome", "Comida"))
    if id == "cogumelo_caverna" and bool(entrada.get("cogumelo_revelado", false)):
        var sub := String(entrada.get("efeito_cogumelo", "comestivel"))
        base = String(PoiDB.NOMES_COGUMELO.get(sub, base))
    var tam := String(entrada.get("tamanho", dados(id).get("tamanho", "Media")))
    var tam_txt := "Média" if tam == "Media" else tam
    var estado := String(entrada.get("estado", "Fresca"))
    return "%s (%s · %s)" % [base, tam_txt, estado]


static func turnos_ate_estragar(entrada: Dictionary) -> int:
    if entrada == null or entrada.is_empty():
        return 999999
    var id := String(entrada.get("id", ""))
    var d := dados(id)
    var lim := int(d.get("validade_estragada", 144))
    var idade := int(entrada.get("idade_turnos", 0))
    return maxi(0, lim - idade)


static func escolher_comida_automatica(p, permitir_arriscada: bool) -> Dictionary:
    if p == null or p.inventario == null:
        return {}
    var melhor: Dictionary = {}
    var melhor_tier := 999
    var melhor_validade := 999999
    for entrada in p.inventario.mochila:
        var id := String(entrada.get("id", ""))
        if not eh_comida(id):
            continue
        var d := dados(id)
        var estado := String(entrada.get("estado", "Fresca"))
        var af := afinidade(entrada, p)
        var monstro := bool(entrada.get("eh_carne_monstro", d.get("eh_carne_monstro", false)))
        var cog_arriscado := false
        if id == "cogumelo_caverna":
            var rev := bool(entrada.get("cogumelo_revelado", false))
            var ef := String(entrada.get("efeito_cogumelo", ""))
            cog_arriscado = (not rev) or (ef != "comestivel")
        var segura := (estado != "Estragada") and (af != "nojo") and (not monstro) and (not cog_arriscado)
        if not permitir_arriscada and not segura:
            continue
        var tier := 999
        if segura and estado == "Fresca":
            tier = 0
        elif segura and estado == "Passada":
            tier = 1
        elif estado != "Estragada" and monstro and af != "nojo" and estado == "Fresca":
            tier = 2
        elif estado != "Estragada" and monstro and af != "nojo":
            tier = 3
        elif estado != "Estragada" and af == "nojo" and estado == "Fresca":
            tier = 4
        elif estado != "Estragada" and af == "nojo":
            tier = 5
        elif estado == "Estragada" and not monstro and af != "nojo":
            tier = 6
        elif estado == "Estragada":
            tier = 7
        var val := turnos_ate_estragar(entrada)
        if tier < melhor_tier or (tier == melhor_tier and val < melhor_validade):
            melhor_tier = tier
            melhor_validade = val
            melhor = entrada
    return melhor


static func consumir(entrada: Dictionary, p, survival: SurvivalState, rng: RandomNumberGenerator) -> Dictionary:
    var id := String(entrada.get("id", ""))
    var d := dados(id)
    var nome_comida := String(d.get("nome", "Comida"))
    var tam := String(entrada.get("tamanho", d.get("tamanho", "Media")))
    var estado := String(entrada.get("estado", "Fresca"))
    var carne_monstro := bool(entrada.get("eh_carne_monstro", d.get("eh_carne_monstro", false)))
    var af := afinidade(entrada, p)
    var logs: Array[String] = []
    var ruido := 0.0

    # Vômito por nojo
    if af == "nojo":
        var chance_vomito := 0.25 if estado == "Fresca" else 0.45
        if p.classe_id == "patrulheiro" and carne_monstro:
            chance_vomito *= 0.5
        if rng.randf() < chance_vomito:
            survival.fome = maxf(0.0, survival.fome - 14.0)
            survival.sanidade = maxf(0.0, survival.sanidade - 12.0)
            ruido = 4.0
            logs.append("Seu estômago rejeita %s! Você vomita violentamente (-14 Fome, -12 Sanidade)." % nome_comida)
            return {"ok": true, "vomitou": true, "ruido": ruido, "logs": logs}

    # Cálculo base de fome pelo tamanho e estado
    var fome_ganho := fome_base_tamanho(tam)
    var san_delta := 0.0
    var chance_infeccao := 0.0

    match estado:
        "Passada":
            fome_ganho *= 0.75
            san_delta -= 4.0
        "Estragada":
            fome_ganho *= 0.40
            san_delta -= 12.0
            chance_infeccao = 0.50

    if af == "favorita" and estado == "Fresca":
        fome_ganho *= 1.15
        san_delta += 8.0
        logs.append("Comida favorita (%s): sabor reconfortante (+8 Sanidade)." % nome_comida)
    elif af == "nojo":
        fome_ganho *= 0.75
        san_delta -= 10.0
        logs.append("Você engole %s à força, com náusea (-10 Sanidade)." % nome_comida)

    if estado == "Fresca" and float(d.get("sanidade_fresca", 0.0)) > 0.0 and af != "nojo":
        san_delta += float(d.get("sanidade_fresca", 0.0))

    if carne_monstro:
        var san_base := float(TAMANHOS.get(tam, TAMANHOS["Media"]).get("san_monstro", 18.0))
        var tol := float(p.tolerancia_carne_monstro)
        san_delta -= san_base * tol
        if p.classe_id == "patrulheiro":
            chance_infeccao *= 0.5
        var corr_pts := int(TAMANHOS.get(tam, TAMANHOS["Media"]).get("corrupcao", 18))
        var res_corr: Dictionary = p.adicionar_corrupcao_fe(corr_pts)
        for msg in res_corr.get("mensagens", []):
            logs.append(String(msg))

    var efeito_cog := String(entrada.get("efeito_cogumelo", ""))
    if efeito_cog == "alucinogeno":
        san_delta -= 15.0
        logs.append("O cogumelo era alucinógeno! As paredes parecem respirar (-15 Sanidade).")
    elif efeito_cog == "venenoso":
        p.aplicar_ferimento("infeccao")
        logs.append("O cogumelo era venenoso! Você contraiu uma Infecção.")

    survival.fome = clampf(survival.fome + fome_ganho, 0.0, 100.0)
    survival.sanidade = clampf(survival.sanidade + san_delta, 0.0, 100.0)

    if chance_infeccao > 0.0 and rng.randf() < chance_infeccao:
        p.aplicar_ferimento("infeccao")
        logs.append("A comida estragada provoca uma Infecção!")

    var resumo := "Você come %s: +%.0f Fome" % [rotulo_comida(entrada), fome_ganho]
    if san_delta > 0.1:
        resumo += ", +%.0f Sanidade." % san_delta
    elif san_delta < -0.1:
        resumo += ", %.0f Sanidade." % san_delta
    else:
        resumo += "."
    logs.push_front(resumo)
    return {"ok": true, "vomitou": false, "ruido": ruido, "logs": logs}

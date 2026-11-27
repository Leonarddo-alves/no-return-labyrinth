class_name PoiDB
extends RefCounted
## Pontos de Interesse (POIs) da Caverna 90x90:
## 5 Cadáveres de Exploradores, 2 Altares Profanados, 3 Colônias de Cogumelos e 2 Acampamentos Abandonados.

const NOTAS_CADAVER := [
    "Bilhete rasgado: '...não acenda fogo perto demais dos túneis fundos. Os caçadores sentem o cheiro antes de você ouvir as passadas.'",
    "Bilhete manchado: '...matei todas as castas de goblin antes do sétimo dia. Quando a meia-noite virou, os sobreviventes fugiram uivando. Algo de três cabeças acordou.'",
    "Bilhete trêmulo: '...comprei este mapa na taverna antes do portal abrir. O desgraçado me mandou direto para um beco sem saída.'",
    "Bilhete seco de sangue: '...minha perna não aguenta mais. Corte a pata primeiro se encontrar a fera, senão os dentes nunca param de voltar.'",
    "Bilhete dobrado: '...no escuro a mente mente. Se vir um vulto parado na borda da chama, não corra — pode nem estar ali.'",
    "Bilhete rasgado: '...os cogumelos azuis parecem doces, mas fazem a pedra respirar. Só o patrulheiro sabia separar o veneno.'",
]

const TIPOS_COGUMELO := ["comestivel", "alucinogeno", "venenoso"]

const NOMES_COGUMELO := {
    "comestivel": "Cogumelo Comestível",
    "alucinogeno": "Cogumelo Alucinógeno",
    "venenoso": "Cogumelo Venenoso",
}


static func gerar_pois(mapa: Caverna, rng: RandomNumberGenerator) -> Array[Dictionary]:
    var lista: Array[Dictionary] = []
    if mapa == null:
        return lista
    var proibidas := {
        mapa.spawn: true,
        mapa.portal_azul: true,
        mapa.portal_vermelho: true,
        mapa.celula_fenda: true,
    }
    var usados: Array[Vector2i] = []

    # 1. Acampamentos Abandonados (2) — prioriza bolsões de acampamento fora da zona segura
    var acamp_colocados := 0
    for c in mapa.acampamentos:
        if acamp_colocados >= 2:
            break
        if _celula_valida_poi(c, mapa, proibidas, usados):
            usados.append(c)
            lista.append(_criar_acampamento(c, rng))
            acamp_colocados += 1
    while acamp_colocados < 2:
        var c := _sortear_celula_poi(mapa, proibidas, usados, rng)
        if c == Vector2i(-1, -1):
            break
        usados.append(c)
        lista.append(_criar_acampamento(c, rng))
        acamp_colocados += 1

    # 2. Altares Profanados (2)
    for _i in 2:
        var c := _sortear_celula_poi(mapa, proibidas, usados, rng)
        if c == Vector2i(-1, -1):
            break
        usados.append(c)
        lista.append({
            "tipo": "altar",
            "nome": "Altar Profanado",
            "celula": c,
            "usado": false,
        })

    # 3. Colônias de Cogumelos (3)
    for _i in 3:
        var c := _sortear_celula_poi(mapa, proibidas, usados, rng)
        if c == Vector2i(-1, -1):
            break
        usados.append(c)
        var subtipo := String(TIPOS_COGUMELO[rng.randi_range(0, TIPOS_COGUMELO.size() - 1)])
        lista.append({
            "tipo": "cogumelo",
            "nome": "Colônia de Cogumelos",
            "celula": c,
            "usado": false,
            "subtipo_cogumelo": subtipo,
            "quantidade": rng.randi_range(1, 2),
        })

    # 4. Cadáveres de Exploradores (5) — criados por último para que mapas Tipo A possam apontar outros POIs
    for _i in 5:
        var c := _sortear_celula_poi(mapa, proibidas, usados, rng)
        if c == Vector2i(-1, -1):
            break
        usados.append(c)
        lista.append(_criar_cadaver(c, mapa, lista, rng))

    return lista


static func _criar_acampamento(c: Vector2i, rng: RandomNumberGenerator) -> Dictionary:
    var suprimento := "oleo_tocha" if rng.randf() < 0.55 else "giz"
    return {
        "tipo": "acampamento",
        "nome": "Acampamento Abandonado",
        "celula": c,
        "usado": false,
        "suprimento": suprimento,
    }


static func _criar_cadaver(c: Vector2i, mapa: Caverna, pois_existentes: Array, rng: RandomNumberGenerator) -> Dictionary:
    var itens: Array = []
    # 1 equipamento desgastado (20%-60% durabilidade, pequena chance de não-identificado/amaldiçoado)
    if rng.randf() < 0.22:
        var res_id := String(ItemDB.EQUIPAVEIS_ALEATORIOS[rng.randi_range(0, ItemDB.EQUIPAVEIS_ALEATORIOS.size() - 1)])
        var amald := rng.randf() < 0.30
        var ent := ItemDB.criar_equipamento_com_durabilidade(res_id, rng.randf_range(0.20, 0.60))
        ent["id"] = "item_desconhecido"
        ent["resultado"] = res_id
        ent["identificado"] = false
        ent["amaldicoado"] = amald
        itens.append(ent)
    else:
        var eq_pool := ["espada_longa", "adaga", "faca", "arco_curto", "escudo", "armadura_couro", "manto_simples", "cajado_curto"]
        var eq_id := String(eq_pool[rng.randi_range(0, eq_pool.size() - 1)])
        itens.append(ItemDB.criar_equipamento_com_durabilidade(eq_id, rng.randf_range(0.20, 0.60)))

    # Suprimentos variados (óleo, giz extra ou comida Passada)
    var sup_roll := rng.randf()
    var giz_bonus := 0
    if sup_roll < 0.35:
        itens.append({"id": "oleo_tocha", "qtd": 1, "identificado": true, "amaldicoado": false})
    elif sup_roll < 0.68:
        var com := FoodDB.criar_entrada("racao_militar" if rng.randf() < 0.5 else "carne_seca", "Pequena", 1)
        com["estado"] = "Passada"
        com["idade_turnos"] = 96
        itens.append(com)
    else:
        giz_bonus = rng.randi_range(4, 8)

    # 65% de chance de conter um Mapa de Cadáver
    if rng.randf() < 0.65:
        itens.append(MapDB.gerar_mapa(mapa, pois_existentes, rng))

    # Chance rara de conter Tempero Caro (25%)
    if rng.randf() < 0.25:
        itens.append({"id": "tempero_caro", "qtd": 1, "identificado": true, "amaldicoado": false})

    var nota := String(NOTAS_CADAVER[rng.randi_range(0, NOTAS_CADAVER.size() - 1)])
    return {
        "tipo": "cadaver",
        "nome": "Cadáver de Explorador",
        "celula": c,
        "usado": false,
        "nota": nota,
        "nota_lida": false,
        "giz_bonus": giz_bonus,
        "itens": itens,
    }


static func _celula_valida_poi(c: Vector2i, mapa: Caverna, proibidas: Dictionary, usados: Array[Vector2i]) -> bool:
    if not mapa.eh_andavel(c) or proibidas.has(c):
        return false
    if Vector2(c).distance_to(Vector2(mapa.spawn)) < 10.5:
        return false
    for u in usados:
        if Vector2(c).distance_to(Vector2(u)) < 6.0:
            return false
    return true


static func _sortear_celula_poi(mapa: Caverna, proibidas: Dictionary, usados: Array[Vector2i], rng: RandomNumberGenerator) -> Vector2i:
    for _t in 180:
        var x := rng.randi_range(Caverna.MARGEM + 1, mapa.largura - Caverna.MARGEM - 2)
        var y := rng.randi_range(Caverna.MARGEM + 1, mapa.altura - Caverna.MARGEM - 2)
        var c := Vector2i(x, y)
        if _celula_valida_poi(c, mapa, proibidas, usados):
            return c
    for y in range(Caverna.MARGEM + 1, mapa.altura - Caverna.MARGEM - 2):
        for x in range(Caverna.MARGEM + 1, mapa.largura - Caverna.MARGEM - 2):
            var c := Vector2i(x, y)
            if mapa.eh_andavel(c) and not proibidas.has(c) and Vector2(c).distance_to(Vector2(mapa.spawn)) >= 10.0:
                var ok := true
                for u in usados:
                    if u == c:
                        ok = false
                        break
                if ok:
                    return c
    return Vector2i(-1, -1)

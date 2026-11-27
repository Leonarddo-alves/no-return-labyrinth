class_name MapDB
extends RefCounted
## Mapas de Cadáver: Tipo A (Incompleto 45%), Tipo B (Errado/Falso 35%), Tipo C (Rabisco de Louco 20%).
## NUNCA revela o tipo no nome — a descoberta de erros é orgânica ao explorar.

const NOMES_NEUTROS := [
    "Mapa Rabiscado de Explorador",
    "Pergaminho Manchado",
    "Carta Rasgada da Caverna",
    "Rascunho de Túneis",
]

# Valores em celulas_mapa (PackedByteArray 90x90):
# 0 = em branco / rasgado, 1 = chão desenhado, 2 = parede desenhada
const MAPA_VAZIO := 0
const MAPA_CHAO := 1
const MAPA_PAREDE := 2


static func gerar_mapa(mapa: Caverna, pois: Array, rng: RandomNumberGenerator) -> Dictionary:
    var rolo := rng.randf()
    var tipo := "incompleto"
    if rolo >= 0.80:
        tipo = "louco"
    elif rolo >= 0.45:
        tipo = "errado"

    var nome_neutro := String(NOMES_NEUTROS[rng.randi_range(0, NOMES_NEUTROS.size() - 1)])
    var total := mapa.largura * mapa.altura
    var grade := PackedByteArray()
    grade.resize(total)
    grade.fill(MAPA_VAZIO)
    var marcadores: Array[Vector2i] = []

    match tipo:
        "incompleto":
            _construir_incompleto(mapa, pois, grade, marcadores, rng)
        "errado":
            _construir_errado(mapa, grade, marcadores, rng)
        "louco":
            _construir_louco(mapa, grade, marcadores, rng)

    return {
        "id": "mapa_cadaver",
        "qtd": 1,
        "identificado": true,
        "amaldicoado": false,
        "nome_exibicao": nome_neutro,
        "tipo_mapa": tipo,
        "largura": mapa.largura,
        "altura": mapa.altura,
        "celulas_mapa": grade,
        "marcadores": marcadores,
        "discrepancias": {},
        "contradicao_avisada": false,
        "drenou_sanidade_louco": false,
    }


static func _construir_incompleto(mapa: Caverna, pois: Array, grade: PackedByteArray, marcadores: Array[Vector2i], rng: RandomNumberGenerator) -> void:
    # Escolhe um alvo real (Portal Azul, Portal Vermelho ou POI) e revela ~35% da caverna ao redor.
    var alvos: Array[Vector2i] = [mapa.portal_azul, mapa.portal_vermelho]
    for poi in pois:
        alvos.append(Vector2i(poi.get("celula", Vector2i.ZERO)))
    var foco: Vector2i = alvos[rng.randi_range(0, alvos.size() - 1)]
    marcadores.append(foco)

    var centro := Vector2(foco).lerp(Vector2(mapa.spawn), 0.35)
    var raio_base := 26.0
    var seed_ruido := rng.randi_range(1, 999)
    for y in mapa.altura:
        for x in mapa.largura:
            var d := Vector2(float(x), float(y)).distance_to(centro)
            var n := NoiseUtil.fbm(float(x) * 0.14 + float(seed_ruido), float(y) * 0.14, 3) - 0.5
            if d <= raio_base + n * 16.0:
                var idx := y * mapa.largura + x
                grade[idx] = MAPA_CHAO if mapa.celulas[idx] == Caverna.Celula.CHAO else MAPA_PAREDE


static func _construir_errado(mapa: Caverna, grade: PackedByteArray, marcadores: Array[Vector2i], rng: RandomNumberGenerator) -> void:
    # Copia uma região real para parecer legítimo, mas distorce deliberadamente túneis e paredes.
    var centro := Vector2(float(mapa.spawn.x), float(mapa.spawn.y)).lerp(Vector2(float(mapa.largura) * 0.5, float(mapa.altura) * 0.5), 0.4)
    var raio_base := 32.0
    for y in mapa.altura:
        for x in mapa.largura:
            var d := Vector2(float(x), float(y)).distance_to(centro)
            if d <= raio_base:
                var idx := y * mapa.largura + x
                grade[idx] = MAPA_CHAO if mapa.celulas[idx] == Caverna.Celula.CHAO else MAPA_PAREDE

    # Distorce: abre corredores falsos onde existe rocha sólida e fecha passagens reais.
    for _c in 9:
        var ax := clampi(int(centro.x) + rng.randi_range(-24, 24), 4, mapa.largura - 5)
        var ay := clampi(int(centro.y) + rng.randi_range(-24, 24), 4, mapa.altura - 5)
        var dx := rng.randi_range(-1, 1)
        var dy := 0 if dx != 0 else (1 if rng.randf() < 0.5 else -1)
        var compr := rng.randi_range(6, 16)
        for s in compr:
            var cx := clampi(ax + dx * s, 2, mapa.largura - 3)
            var cy := clampi(ay + dy * s, 2, mapa.altura - 3)
            grade[cy * mapa.largura + cx] = MAPA_CHAO
            if cy + 1 < mapa.altura - 2:
                grade[(cy + 1) * mapa.largura + cx] = MAPA_CHAO
        if marcadores.size() < 3:
            var fim := Vector2i(clampi(ax + dx * compr, 3, mapa.largura - 4), clampi(ay + dy * compr, 3, mapa.altura - 4))
            if fim != mapa.portal_azul and fim != mapa.portal_vermelho:
                marcadores.append(fim)

    # Fecha algumas passagens reais desenhando parede falsa por cima.
    for _b in 8:
        var bx := clampi(int(centro.x) + rng.randi_range(-22, 22), 4, mapa.largura - 5)
        var by := clampi(int(centro.y) + rng.randi_range(-22, 22), 4, mapa.altura - 5)
        for oy in range(-1, 2):
            for ox in range(-1, 2):
                var idx := (by + oy) * mapa.largura + (bx + ox)
                if mapa.celulas[idx] == Caverna.Celula.CHAO:
                    grade[idx] = MAPA_PAREDE


static func _construir_louco(mapa: Caverna, grade: PackedByteArray, marcadores: Array[Vector2i], rng: RandomNumberGenerator) -> void:
    # Rabiscos caóticos totalmente desconexos da caverna real.
    for _s in 16:
        var x := rng.randi_range(6, mapa.largura - 7)
        var y := rng.randi_range(6, mapa.altura - 7)
        for _p in rng.randi_range(8, 22):
            var dir: Vector2i = Caverna.DIRS[rng.randi_range(0, 3)]
            x = clampi(x + dir.x, 3, mapa.largura - 4)
            y = clampi(y + dir.y, 3, mapa.altura - 4)
            grade[y * mapa.largura + x] = MAPA_CHAO if rng.randf() < 0.72 else MAPA_PAREDE
        if marcadores.size() < 5 and rng.randf() < 0.45:
            marcadores.append(Vector2i(x, y))


static func verificar_contradicoes(mapa_item: Dictionary, mapa_real: Caverna, nevoa: FogOfWar, pos_jogador: Vector2i, pois: Array) -> Dictionary:
    if mapa_item.is_empty() or mapa_real == null or nevoa == null:
        return {"nova_contradicao": false, "mensagem": ""}
    var grade: PackedByteArray = mapa_item.get("celulas_mapa", PackedByteArray())
    if grade.size() != mapa_real.largura * mapa_real.altura:
        return {"nova_contradicao": false, "mensagem": ""}

    var disc: Dictionary = mapa_item.get("discrepancias", {})
    var encontrou := false
    var motivo := ""
    var r := 6

    for dy in range(-r, r + 1):
        for dx in range(-r, r + 1):
            var c := pos_jogador + Vector2i(dx, dy)
            if c.x < 0 or c.y < 0 or c.x >= mapa_real.largura or c.y >= mapa_real.altura:
                continue
            if not nevoa.visivel_em(c):
                continue
            var idx := c.y * mapa_real.largura + c.x
            var desenhado := int(grade[idx])
            if desenhado == MAPA_VAZIO:
                continue
            var real_chao := mapa_real.celulas[idx] == Caverna.Celula.CHAO
            if desenhado == MAPA_CHAO and not real_chao:
                disc[c] = true
                encontrou = true
                if motivo == "":
                    motivo = "parede"
            elif desenhado == MAPA_PAREDE and real_chao:
                disc[c] = true
                encontrou = true
                if motivo == "":
                    motivo = "passagem"

    # Checa se o jogador alcançou um "X" que não tem nada real ali.
    var marcadores: Array = mapa_item.get("marcadores", [])
    for m_raw in marcadores:
        var m: Vector2i = Vector2i(m_raw)
        if absi(m.x - pos_jogador.x) + absi(m.y - pos_jogador.y) <= 1 and nevoa.visivel_em(m):
            if not _tem_alvo_real_em(m, mapa_real, pois):
                disc[m] = true
                encontrou = true
                motivo = "marcador_vazio"

    mapa_item["discrepancias"] = disc
    if encontrou and not bool(mapa_item.get("contradicao_avisada", false)):
        mapa_item["contradicao_avisada"] = true
        var msg := "Algo não bate... o mapa mostra passagem aqui, mas há só parede. Este mapa está errado!"
        if motivo == "marcador_vazio":
            msg = "Você chega ao 'X' marcado no pergaminho... e não há nada aqui. Este mapa está errado!"
        elif motivo == "passagem":
            msg = "Algo não bate... o mapa escondia uma passagem aberta bem na sua frente. Este mapa está errado!"
        return {"nova_contradicao": true, "mensagem": msg}
    return {"nova_contradicao": false, "mensagem": ""}


static func _tem_alvo_real_em(c: Vector2i, mapa_real: Caverna, pois: Array) -> bool:
    if c == mapa_real.portal_azul or c == mapa_real.portal_vermelho or c == mapa_real.celula_fenda:
        return true
    for poi in pois:
        if Vector2i(poi.get("celula", Vector2i(-1, -1))) == c:
            return true
    return false

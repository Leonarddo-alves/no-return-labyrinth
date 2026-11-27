class_name Combate
extends RefCounted
## Inteligência dos Goblins no mapa: patrulha, ruído, cerco e emboscadas.
## Golpes não acontecem mais no mapa: ao encostar, a tela de combate abre.

const VISAO_INIMIGO := 9
const ZONA_SEGURA := 10.0


static func campo_distancias(mapa: Caverna, origem: Vector2i) -> PackedInt32Array:
    var total := mapa.largura * mapa.altura
    var dist := PackedInt32Array()
    dist.resize(total)
    dist.fill(-1)
    var inicio := origem.y * mapa.largura + origem.x
    if inicio < 0 or inicio >= total:
        return dist
    dist[inicio] = 0
    var fila: Array[int] = [inicio]
    var cabeca := 0
    while cabeca < fila.size():
        var idx: int = fila[cabeca]
        cabeca += 1
        var x := idx % mapa.largura
        var y := int(floor(float(idx) / float(mapa.largura)))
        var atual: int = dist[idx]
        for dir in Caverna.DIRS:
            var nx := x + dir.x
            var ny := y + dir.y
            if nx < 0 or ny < 0 or nx >= mapa.largura or ny >= mapa.altura:
                continue
            var ni := ny * mapa.largura + nx
            if dist[ni] != -1:
                continue
            if mapa.celulas[ni] != Caverna.Celula.CHAO:
                continue
            dist[ni] = atual + 1
            fila.append(ni)
    return dist


static func enxerga_jogador(mapa: Caverna, inimigo: Inimigo, posicao: Vector2i) -> bool:
    var d := maxi(absi(inimigo.celula.x - posicao.x), absi(inimigo.celula.y - posicao.y))
    if d > VISAO_INIMIGO:
        return false
    return mapa.tem_linha_visao(inimigo.celula, posicao)


static func turno_inimigos(run, rng: RandomNumberGenerator) -> Array[Dictionary]:
    var acoes: Array[Dictionary] = []
    var mapa: Caverna = run.caverna
    var combate: CombatState = run.combate
    var p: PlayerCharacter = run.player
    if mapa == null or combate == null or p == null or p.hp_atual <= 0.0:
        return acoes

    var campo := campo_distancias(mapa, run.posicao)
    var campos := {run.posicao: campo}
    var ocupadas := {}
    for i in combate.vivos():
        ocupadas[i.celula] = true
    ocupadas[run.posicao] = true
    combate.atualizar_cerco(run.posicao)

    for inimigo in combate.vivos():
        if not inimigo.vivo:
            continue
        if inimigo.imovel_turnos > 0:
            inimigo.imovel_turnos -= 1
            acoes.append({"tipo": "imovel", "inimigo": inimigo})
            continue
        if inimigo.atordoado > 0:
            inimigo.atordoado -= 1
            acoes.append({"tipo": "atordoado", "inimigo": inimigo})
            continue
        if inimigo.turnos_buff > 0:
            inimigo.turnos_buff -= 1
            if inimigo.turnos_buff <= 0:
                inimigo.bonus_dano = 0.0
        if inimigo.recarga_ritual > 0:
            inimigo.recarga_ritual -= 1

        var enxerga := enxerga_jogador(mapa, inimigo, run.posicao)
        if inimigo.variante == "cerbero":
            inimigo.alertado = true
            inimigo.alerta_turnos = 9999
            inimigo.alvo_som = run.posicao
            inimigo.tem_alvo_som = true
        elif enxerga:
            inimigo.alertado = true
            inimigo.alerta_turnos = 7
            inimigo.alvo_som = run.posicao
            inimigo.tem_alvo_som = true
        elif inimigo.alertado:
            inimigo.alerta_turnos -= 1
            if inimigo.alerta_turnos <= 0:
                inimigo.alertado = false
                inimigo.tem_alvo_som = false
                inimigo.fugindo = false
        if not inimigo.alertado:
            if rng.randf() < 0.24:
                var passeio := _vagar(mapa, inimigo, ocupadas, rng)
                if not passeio.is_empty():
                    acoes.append(passeio)
            continue

        if _adjacente(inimigo.celula, run.posicao):
            acoes.append({"tipo": "encontro", "inimigo": inimigo, "emboscada": not enxerga})
            return acoes

        var alvo: Vector2i = run.posicao if (enxerga or inimigo.variante == "cerbero") else inimigo.alvo_som
        var campo_alvo := _campo_para(mapa, alvo, campos)
        var indice_atual := inimigo.celula.y * mapa.largura + inimigo.celula.x
        if indice_atual < 0 or indice_atual >= campo_alvo.size() or campo_alvo[indice_atual] < 0:
            campo_alvo = campo
        var passos := 1 if (inimigo.variante == "arqueiro" or inimigo.variante == "xama") else 2
        for _passo in passos:
            var acao := _agir_mapa(run, inimigo, enxerga, campo_alvo, ocupadas, rng)
            if acao.is_empty():
                break
            acoes.append(acao)
            if String(acao.get("tipo", "")) != "mover":
                break
            if _adjacente(inimigo.celula, run.posicao):
                acoes.append({"tipo": "encontro", "inimigo": inimigo, "emboscada": not enxerga})
                return acoes
    return acoes


static func _campo_para(mapa: Caverna, origem: Vector2i, cache: Dictionary) -> PackedInt32Array:
    if cache.has(origem):
        var guardado: PackedInt32Array = cache[origem]
        return guardado
    var campo := campo_distancias(mapa, origem)
    cache[origem] = campo
    return campo


static func _agir_mapa(run, e: Inimigo, enxerga: bool, campo: PackedInt32Array, ocupadas: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
    var dist_p := maxi(absi(e.celula.x - run.posicao.x), absi(e.celula.y - run.posicao.y))
    match e.variante:
        "arqueiro":
            if enxerga and dist_p < 3:
                var recuo := _mover(run, e, false, campo, ocupadas)
                if not recuo.is_empty():
                    return recuo
            return _mover(run, e, true, campo, ocupadas)
        "cacador":
            if enxerga and dist_p >= 3 and e.armadilhas_restantes > 0 and rng.randf() < 0.35:
                var armadilha := _colocar_armadilha(run, e, rng)
                if not armadilha.is_empty():
                    return armadilha
            return _mover(run, e, true, campo, ocupadas)
        "xama":
            if rng.randf() < 0.28:
                var aliado := _aliado_para_buff(run, e)
                if aliado != null:
                    aliado.receber_buff(2.0, 3)
                    return {"tipo": "buff", "inimigo": e, "alvo": aliado}
            if enxerga and dist_p <= 3:
                var recuo_x := _mover(run, e, false, campo, ocupadas)
                if not recuo_x.is_empty():
                    return recuo_x
            return _mover(run, e, true, campo, ocupadas)
        "hobgoblin":
            _alertar_vizinhos(run, e, run.posicao)
            return _mover(run, e, true, campo, ocupadas)
        "cerbero":
            _alertar_vizinhos(run, e, run.posicao)
            return _mover(run, e, true, campo, ocupadas)
        _:
            if enxerga and e.hp_ratio() < 0.30:
                e.fugindo = true
                var fuga := _mover(run, e, false, campo, ocupadas)
                if not fuga.is_empty():
                    return fuga
            e.fugindo = false
            return _mover(run, e, true, campo, ocupadas)


static func _adjacente(a: Vector2i, b: Vector2i) -> bool:
    return absi(a.x - b.x) + absi(a.y - b.y) == 1


static func _mover(run, e: Inimigo, aproximar: bool, campo: PackedInt32Array, ocupadas: Dictionary) -> Dictionary:
    var mapa: Caverna = run.caverna
    var nevoa: FogOfWar = run.nevoa
    if mapa == null:
        return {}
    var melhor := e.celula
    var pontuacao := INF
    for dir in Caverna.DIRS:
        var c := e.celula + dir
        if not mapa.eh_andavel(c):
            continue
        if ocupadas.has(c):
            continue
        var idx := c.y * mapa.largura + c.x
        if idx < 0 or idx >= campo.size():
            continue
        var d: int = campo[idx]
        if d < 0:
            continue
        var valor := float(d)
        if not aproximar:
            valor = -float(d)
            if nevoa != null and not nevoa.visivel_em(c):
                valor -= 2.0
        if valor < pontuacao:
            pontuacao = valor
            melhor = c
    if melhor == e.celula:
        return {}
    var antiga := e.celula
    ocupadas.erase(antiga)
    e.celula = melhor
    ocupadas[melhor] = true
    return {"tipo": "mover", "inimigo": e, "de": antiga, "para": melhor}


static func _vagar(mapa: Caverna, e: Inimigo, ocupadas: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
    var opcoes: Array[Vector2i] = []
    for dir in Caverna.DIRS:
        var c := e.celula + dir
        if not mapa.eh_andavel(c) or ocupadas.has(c):
            continue
        if Vector2(c).distance_to(Vector2(mapa.spawn)) < ZONA_SEGURA:
            continue
        opcoes.append(c)
    if opcoes.is_empty():
        return {}
    var destino: Vector2i = opcoes[rng.randi_range(0, opcoes.size() - 1)]
    var antiga := e.celula
    ocupadas.erase(antiga)
    e.celula = destino
    ocupadas[destino] = true
    return {"tipo": "mover", "inimigo": e, "de": antiga, "para": destino}


static func _aliado_para_buff(run, xama: Inimigo) -> Inimigo:
    var combate: CombatState = run.combate
    var melhor: Inimigo = null
    for outro in combate.vivos():
        if outro == xama or outro.turnos_buff > 0:
            continue
        if Vector2(outro.celula).distance_to(Vector2(xama.celula)) > 5.0:
            continue
        if melhor == null or outro.hp_ratio() < melhor.hp_ratio():
            melhor = outro
    return melhor


static func _alertar_vizinhos(run, e: Inimigo, alvo: Vector2i) -> void:
    var combate: CombatState = run.combate
    for outro in combate.vivos():
        if outro == e:
            continue
        if Vector2(outro.celula).distance_to(Vector2(e.celula)) > 6.0:
            continue
        outro.alertado = true
        outro.alerta_turnos = maxi(outro.alerta_turnos, 6)
        outro.alvo_som = alvo
        outro.tem_alvo_som = true


static func _colocar_armadilha(run, e: Inimigo, rng: RandomNumberGenerator) -> Dictionary:
    var mapa: Caverna = run.caverna
    var combate: CombatState = run.combate
    if mapa == null or combate == null:
        return {}
    for _tentativa in 16:
        var c := e.celula + Vector2i(rng.randi_range(-3, 3), rng.randi_range(-3, 3))
        if not mapa.eh_andavel(c):
            continue
        if maxi(absi(c.x - run.posicao.x), absi(c.y - run.posicao.y)) < 2:
            continue
        if combate.armadilha_em(c) != null:
            continue
        if Vector2(c).distance_to(Vector2(mapa.spawn)) < ZONA_SEGURA:
            continue
        var armadilha := Armadilha.new()
        armadilha.celula = c
        armadilha.tipo = "sangramento" if rng.randf() < 0.55 else "fratura"
        combate.armadilhas.append(armadilha)
        e.armadilhas_restantes -= 1
        return {"tipo": "armadilha", "inimigo": e, "celula": c}
    return {}


static func tick_ferimentos(run) -> Array[String]:
    var avisos: Array[String] = []
    var p: PlayerCharacter = run.player
    if p == null:
        return avisos
    if p.ferimentos.has("sangramento"):
        var restantes := int(p.ferimentos["sangramento"]) - 1
        var dano := 5.0 if p.sangramento_grave else 3.0
        p.hp_atual = maxf(0.0, p.hp_atual - dano)
        if restantes <= 0:
            p.ferimentos.erase("sangramento")
            p.estabilizar_trauma()
            avisos.append("O sangramento finalmente parou.")
        else:
            p.ferimentos["sangramento"] = restantes
    return avisos

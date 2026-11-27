class_name Combate
extends RefCounted
## Inteligencia e resolucao do turno dos Gobins do Andar 1.
## Devolve acoes para a cena animar; o dano no jogador ja e aplicado aqui.

const VISAO_INIMIGO := 9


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
        var y := idx / mapa.largura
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
        if inimigo.turnos_buff > 0:
            inimigo.turnos_buff -= 1
            if inimigo.turnos_buff <= 0:
                inimigo.bonus_dano = 0.0

        var enxerga := enxerga_jogador(mapa, inimigo, run.posicao)
        if enxerga:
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
            continue

        var alvo: Vector2i = run.posicao if enxerga else inimigo.alvo_som
        var campo_alvo := _campo_para(mapa, alvo, campos)
        var indice_atual := inimigo.celula.y * mapa.largura + inimigo.celula.x
        if indice_atual < 0 or indice_atual >= campo_alvo.size() or campo_alvo[indice_atual] < 0:
            campo_alvo = campo
        for _passo in _passos_do_turno(inimigo):
            var acao := _agir(run, inimigo, alvo, enxerga, campo_alvo, ocupadas, rng)
            if acao.is_empty():
                break
            acoes.append(acao)
            if String(acao.get("tipo", "")) != "mover":
                break
            if p.hp_atual <= 0.0:
                break
        if p.hp_atual <= 0.0:
            break
    return acoes


static func _campo_para(mapa: Caverna, origem: Vector2i, cache: Dictionary) -> PackedInt32Array:
    if cache.has(origem):
        var guardado: PackedInt32Array = cache[origem]
        return guardado
    var campo := campo_distancias(mapa, origem)
    cache[origem] = campo
    return campo


static func _passos_do_turno(inimigo: Inimigo) -> int:
    match inimigo.variante:
        "arqueiro", "xama":
            return 1
        "hobgoblin":
            return 2
        _:
            return 2


static func _agir(run, e: Inimigo, alvo: Vector2i, enxerga: bool, campo: PackedInt32Array, ocupadas: Dictionary, rng: RandomNumberGenerator) -> Dictionary:
    var combate: CombatState = run.combate
    var dist_p := maxi(absi(e.celula.x - run.posicao.x), absi(e.celula.y - run.posicao.y))
    match e.variante:
        "arqueiro":
            if enxerga and dist_p >= 3 and dist_p <= 5:
                return _atacar_jogador(run, e, rng, "flecha")
            if enxerga and dist_p < 3:
                var recuo := _mover(run, e, false, campo, ocupadas)
                if not recuo.is_empty():
                    return recuo
                return _atacar_jogador(run, e, rng, "flecha")
            return _mover(run, e, true, campo, ocupadas)
        "cacador":
            if enxerga and dist_p == 1:
                return _atacar_jogador(run, e, rng, "corpo")
            if enxerga and dist_p >= 3 and e.armadilhas_restantes > 0 and rng.randf() < 0.40:
                var armadilha := _colocar_armadilha(run, e, rng)
                if not armadilha.is_empty():
                    return armadilha
            return _mover(run, e, true, campo, ocupadas)
        "xama":
            var aliado := _aliado_para_buff(run, e)
            if aliado != null:
                aliado.receber_buff(2.0, 3)
                return {"tipo": "buff", "inimigo": e, "alvo": aliado}
            if enxerga and dist_p <= 5:
                return _maldicao(run, e, rng)
            if enxerga and dist_p < 3:
                var fuga := _mover(run, e, false, campo, ocupadas)
                if not fuga.is_empty():
                    return fuga
            return _mover(run, e, true, campo, ocupadas)
        "hobgoblin":
            _alertar_vizinhos(run, e, run.posicao if enxerga else alvo)
            if enxerga and dist_p == 1:
                return _atacar_jogador(run, e, rng, "pesado")
            return _mover(run, e, true, campo, ocupadas)
        _:
            if enxerga and dist_p == 1:
                return _atacar_jogador(run, e, rng, "corpo")
            if enxerga and e.hp_ratio() < 0.30:
                e.fugindo = true
                var fuga_comum := _mover(run, e, false, campo, ocupadas)
                if not fuga_comum.is_empty():
                    return fuga_comum
            e.fugindo = false
            if combate == null:
                return {}
            return _mover(run, e, true, campo, ocupadas)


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


static func _atacar_jogador(run, e: Inimigo, rng: RandomNumberGenerator, tipo: String) -> Dictionary:
    var p: PlayerCharacter = run.player
    var combate: CombatState = run.combate
    combate.atualizar_cerco(run.posicao)
    var esquiva := CombatRules.esquiva_com_cerco(CombatRules.esquiva_player(p), combate.adjacentes)
    var acertou := rng.randi_range(1, 100) > esquiva
    var dano := 0.0
    var ferimento := ""
    if acertou:
        var mult := CombatRules.multiplicador_cerco(combate.adjacentes)
        dano = maxf(1.0, roundf(e.dano_efetivo() * rng.randf_range(0.90, 1.10) * mult))
        p.hp_atual = maxf(0.0, p.hp_atual - dano)
        ferimento = _sorteia_ferimento(e, tipo, combate, rng)
        if ferimento != "":
            p.aplicar_ferimento(ferimento, 4)
    return {"tipo": "ataque", "inimigo": e, "dano": dano, "acertou": acertou, "ferimento": ferimento}


static func _maldicao(run, e: Inimigo, rng: RandomNumberGenerator) -> Dictionary:
    var p: PlayerCharacter = run.player
    var esquiva := int(CombatRules.esquiva_player(p) * 0.5)
    var acertou := rng.randi_range(1, 100) > esquiva
    var dano := 0.0
    var sanidade := 0.0
    if acertou:
        dano = maxf(1.0, roundf(e.dano_efetivo() * 1.1))
        p.hp_atual = maxf(0.0, p.hp_atual - dano)
        sanidade = 5.0 * float(run.survival.multiplicador)
        run.survival.sanidade = maxf(0.0, run.survival.sanidade - sanidade)
    return {"tipo": "maldicao", "inimigo": e, "dano": dano, "sanidade": sanidade, "acertou": acertou}


static func _sorteia_ferimento(e: Inimigo, tipo: String, combate: CombatState, rng: RandomNumberGenerator) -> String:
    var chance := 0.0
    var ferimento := ""
    match e.variante:
        "hobgoblin":
            chance = 0.45
            ferimento = "fratura"
        "cacador":
            chance = 0.20
            ferimento = "fratura"
        "arqueiro":
            chance = 0.18
            ferimento = "sangramento"
        "comum":
            chance = 0.10
            ferimento = "sangramento"
    if tipo == "pesado":
        chance = maxf(chance, 0.55)
        ferimento = "fratura"
    if ferimento == "":
        return ""
    if combate.cercado:
        chance *= 2.0
    return ferimento if rng.randf() < chance else ""


static func _aliado_para_buff(run, xama: Inimigo) -> Inimigo:
    var combate: CombatState = run.combate
    var melhor: Inimigo = null
    for outro in combate.vivos():
        if outro == xama or outro.turnos_buff > 0:
            continue
        if Vector2(outro.celula).distance_to(Vector2(xama.celula)) > 3.0:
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
        if Vector2(c).distance_to(Vector2(mapa.spawn)) < 10.0:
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
        p.hp_atual = maxf(0.0, p.hp_atual - 3.0)
        if restantes <= 0:
            p.ferimentos.erase("sangramento")
            avisos.append("O sangramento finalmente parou.")
        else:
            p.ferimentos["sangramento"] = restantes
    return avisos

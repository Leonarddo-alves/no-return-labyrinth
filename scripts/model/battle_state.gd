class_name BattleState
extends RefCounted
## Combate frontal estilo Fear & Hunger: mira por partes do corpo, estamina,
## telegrafias e amputação do jogador. Nenhum nó de cena aqui.

const CUSTO_ATAQUE := 12.0
const CUSTO_DEFENDER := 8.0
const CUSTO_INTIMIDAR := 10.0
const CUSTO_FUGIR := 15.0
const CUSTOS_HABILIDADE := {
    "barbaro": 20.0,
    "guerreiro": 18.0,
    "ladino": 18.0,
    "rastreador": 18.0,
    "mago": 22.0,
    "sacerdote": 20.0,
}

const HABILIDADES := {
    "barbaro": {"nome": "Corte Devastador", "dica": "Ataca o Tronco e um membro adjacente."},
    "guerreiro": {"nome": "Estocada Precisa", "dica": "+35% de precisão contra Braços ou Cabeça."},
    "ladino": {"nome": "Corte de Tendão", "dica": "Dano alto nas Pernas e aplica Sangramento."},
    "rastreador": {"nome": "Tiro Certeiro", "dica": "Ignora penalidades de precisão e acerta qualquer parte."},
    "mago": {"nome": "Chama Arcana", "dica": "Dano mágico que queima o alvo por 2 turnos."},
    "sacerdote": {"nome": "Prece de Clareza", "dica": "Restaura Sanidade e estanca Sangramento."},
}

const NOMES_PARTE := {
    "cabeca": "cabeça",
    "tronco": "tronco",
    "pernas": "pernas",
    "braco": "braço",
    "mao": "mão",
}

var run
var rng: RandomNumberGenerator
var inimigos: Array[Inimigo] = []
var iniciativa_jogador := true
var iniciativa_texto := ""
var turno := 1
var turno_jogador := true
var defesa_ativa := false
var rede_turnos := 0
var resultado := ""
var log_linhas: Array[String] = []
var mortos: Array[Inimigo] = []


func iniciar(run_ref, lista: Array, jogador_iniciativa: bool, rng_ref: RandomNumberGenerator) -> void:
    run = run_ref
    rng = rng_ref
    inimigos.clear()
    var limite := mini(3, lista.size())
    for i in limite:
        var e: Inimigo = lista[i]
        if e == null or not e.vivo:
            continue
        if inimigos.size() >= 3:
            break
        inimigos.append(e)
        _montar_partes(e)
        e.telegrafo.clear()
        e.atordoado = 0
        e.sangramento_turnos = 0
        e.queimando_turnos = 0
        e.imovel_turnos = 0
    iniciativa_jogador = jogador_iniciativa
    iniciativa_texto = "Você tomou a iniciativa!" if jogador_iniciativa else "Emboscada inimiga!"
    turno = 1
    turno_jogador = jogador_iniciativa
    resultado = ""
    defesa_ativa = false
    rede_turnos = 0
    log_linhas.clear()
    mortos.clear()
    registrar(iniciativa_texto)
    run.player.em_combate = true
    if jogador_iniciativa:
        iniciar_turno_jogador(true)
    else:
        registrar("Os goblins se lançam sobre você na escuridão.")


func _montar_partes(e: Inimigo) -> void:
    # Mantem o dano anatômico entre encontros: fugir e voltar nao cura o goblin.
    if not e.partes.is_empty():
        for chave in e.partes:
            var existente: Dictionary = e.partes[chave]
            existente['telegrafo'] = false
            e.partes[chave] = existente
        return
    e.partes.clear()
    e.regeneracao.clear()
    var lista_partes := CerberoDB.partes_de() if e.variante == "cerbero" else GoblinDB.partes_de(e.variante)
    for parte in lista_partes:
        var f := float(parte.get("frac", 0.4))
        var vida := maxf(1.0, roundf(e.hp_maximo * f))
        parte["hp_max"] = vida
        parte["hp"] = vida
        parte["viva"] = true
        parte["telegrafo"] = false
        e.partes[String(parte["id"])] = parte


func registrar(texto: String) -> void:
    log_linhas.append(texto)
    while log_linhas.size() > 7:
        log_linhas.pop_front()


func registrar_silencioso(texto: String) -> void:
    log_linhas.append(texto)
    while log_linhas.size() > 7:
        log_linhas.pop_front()


func vivos() -> Array[Inimigo]:
    var lista: Array[Inimigo] = []
    for e in inimigos:
        if e.vivo:
            lista.append(e)
    return lista


func acabou() -> bool:
    return jogador_morto() or vivos().is_empty() or resultado != ""


func jogador_morto() -> bool:
    return run == null or run.player == null or run.player.hp_atual <= 0.0


func vivo(indice: int) -> Inimigo:
    if indice < 0 or indice >= inimigos.size():
        return null
    var e: Inimigo = inimigos[indice]
    return e if e.vivo else null


func multiplicador_cerco() -> float:
    var n := vivos().size()
    if n >= 3:
        return 1.5
    if n == 2:
        return 1.25
    return 1.0


func status_cerco() -> String:
    var n := vivos().size()
    if n >= 3:
        return "CERCADO!"
    if n == 2:
        return "FLANQUEADO!"
    return ""


func custo_habilidade() -> float:
    return float(CUSTOS_HABILIDADE.get(run.classe_id, 20.0))


func habilidade_info() -> Dictionary:
    var base: Dictionary = HABILIDADES.get(run.classe_id, HABILIDADES["barbaro"])
    return {"nome": String(base["nome"]), "dica": String(base["dica"]), "custo": custo_habilidade()}


func dano_base_jogador() -> float:
    var p: PlayerCharacter = run.player
    var base := 6.0
    match run.classe_id:
        "barbaro":
            base = 6.0 + float(p.atributo_efetivo("FOR")) * 1.05
        "guerreiro":
            base = 6.0 + float(p.atributo_efetivo("FOR")) * 0.95
        "ladino":
            base = 5.0 + float(p.atributo_efetivo("AGI")) * 0.80
        "rastreador":
            base = 5.0 + float(p.atributo_efetivo("PER")) * 0.65 + float(p.atributo_efetivo("AGI")) * 0.20
        "mago":
            base = 5.0 + float(p.atributo_efetivo("INT")) * 0.75
        "sacerdote":
            base = 5.0 + float(p.atributo_efetivo("FOR")) * 0.55 + float(p.atributo_efetivo("INT")) * 0.50
    return base * p.multiplicador_dano_arma() * p.multiplicador_aptidao()


func dano_chute() -> float:
    var p: PlayerCharacter = run.player
    return 3.0 + float(p.atributo_efetivo("FOR")) * 0.35 + float(p.atributo_efetivo("AGI")) * 0.25


func chance_acerto(e: Inimigo, parte_id: String, modo := "basico") -> int:
    var p: PlayerCharacter = run.player
    var parte: Dictionary = e.parte(parte_id)
    var tipo := String(parte.get("tipo", "tronco"))
    var chance := 70
    match tipo:
        "cabeca":
            chance = 25
            if e.pernas_cortadas() or e.imovel_turnos > 0:
                chance = 85
        "tronco":
            chance = 88
        "pernas":
            chance = 70
        "braco":
            chance = 62
        "mao":
            chance = 58
    if e.variante == "cerbero":
        if e.parte_viva("patas"):
            chance -= e.esquiva
        elif tipo == "tronco" or tipo == "cabeca":
            chance += 10
    if modo == "guerreiro" and (tipo == "cabeca" or tipo == "braco"):
        chance += 35
    if modo == "rastreador":
        chance = 100
    if p.bracos_intactos() == 0:
        chance -= 15
    elif p.bracos_intactos() == 1:
        chance -= 5
    if p.atributo_efetivo("PER") >= 7:
        chance += 3
    if p.tem_passiva("Mira de Fresta") and (tipo == "mao" or tipo == "cabeca" or modo == "rastreador"):
        chance += roundi(10.0 * EssenciaDB.extracao("arqueiro", p))
    return clampi(chance, 5, 100)


func atacar(indice: int, parte_id: String) -> Dictionary:
    var e := vivo(indice)
    var p: PlayerCharacter = run.player
    if e == null:
        return {"ok": false, "texto": "O alvo já está morto."}
    if not e.parte_viva(parte_id):
        return {"ok": false, "texto": "Essa parte já foi destruída."}
    if p.estamina_atual < CUSTO_ATAQUE:
        return {"ok": false, "texto": "Sem fôlego para atacar (12 de Estamina)."}
    p.estamina_atual = maxf(0.0, p.estamina_atual - CUSTO_ATAQUE)
    registrar("Você ataca %s." % String(e.parte(parte_id).get("nome", "o corpo")))
    if p.bracos_intactos() == 0:
        return _resolver_golpe(e, parte_id, dano_chute(), "basico", 1.0, "Você chuta")
    return _resolver_golpe(e, parte_id, dano_base_jogador(), "basico", 1.0, "Você golpeia")


func habilidade(indice: int, parte_id: String) -> Dictionary:
    var e := vivo(indice)
    var p: PlayerCharacter = run.player
    var custo := custo_habilidade()
    if run.classe_id == "sacerdote":
        if p.estamina_atual < custo:
            return {"ok": false, "texto": "Sem fôlego para a prece (20 de Estamina)."}
        p.estamina_atual = maxf(0.0, p.estamina_atual - custo)
        run.survival.sanidade = minf(100.0, run.survival.sanidade + 22.0)
        if p.ferimentos.has("sangramento"):
            p.ferimentos.erase("sangramento")
            p.estabilizar_trauma()
        registrar("Prece de Clareza: +22 Sanidade e sangramento estancado.")
        return {"ok": true, "texto": "A prece acalma sua mente.", "matou": false}
    if e == null:
        return {"ok": false, "texto": "Escolha um alvo para a habilidade."}
    if not e.parte_viva(parte_id):
        return {"ok": false, "texto": "Essa parte já foi destruída."}
    if p.bracos_intactos() == 0:
        return {"ok": false, "texto": "Sem braços, você não consegue usar a habilidade."}
    if p.estamina_atual < custo:
        return {"ok": false, "texto": "Sem fôlego para a habilidade (%.0f de Estamina)." % custo}
    p.estamina_atual = maxf(0.0, p.estamina_atual - custo)
    match run.classe_id:
        "barbaro":
            return _habilidade_barbaro(e, parte_id)
        "guerreiro":
            registrar("Estocada Precisa!")
            return _resolver_golpe(e, parte_id, dano_base_jogador() * 1.15, "guerreiro", 1.0, "Você estoca")
        "ladino":
            return _habilidade_ladino(e)
        "rastreador":
            registrar("Tiro Certeiro!")
            return _resolver_golpe(e, parte_id, dano_base_jogador() * 1.20, "rastreador", 1.0, "Sua flecha crava")
        "mago":
            return _habilidade_mago(e, parte_id)
        _:
            return _resolver_golpe(e, parte_id, dano_base_jogador(), "basico", 1.0, "Você golpeia")


func _habilidade_barbaro(e: Inimigo, parte_id: String) -> Dictionary:
    var alvo := parte_id
    if String(e.parte(parte_id).get("tipo", "")) != "tronco":
        alvo = e.id_tronco()
    var resultado_principal := _resolver_golpe(e, alvo, dano_base_jogador() * 1.05, "basico", 1.0, "Corte Devastador")
    var extra := ""
    for id in e.partes:
        var parte: Dictionary = e.partes[id]
        var tipo := String(parte.get("tipo", ""))
        if id == alvo or (tipo != "braco" and tipo != "pernas"):
            continue
        if e.parte_viva(id):
            extra = id
            break
    if extra != "" and e.vivo:
        var segundo := _resolver_golpe(e, extra, dano_base_jogador() * 0.8, "basico", 1.0, "O corte alcança")
        resultado_principal["matou"] = bool(resultado_principal.get("matou", false)) or bool(segundo.get("matou", false))
    return resultado_principal


func _habilidade_ladino(e: Inimigo) -> Dictionary:
    registrar("Corte de Tendão!")
    var resultado_ataque := _resolver_golpe(e, e.id_pernas(), dano_base_jogador() * 1.35, "basico", 1.0, "Você rasga")
    if bool(resultado_ataque.get("acertou", false)) and e.vivo:
        e.sangramento_turnos = maxi(e.sangramento_turnos, 4)
        registrar("O tendão cede: %s sangra por 4 turnos." % e.nome)
    return resultado_ataque


func _habilidade_mago(e: Inimigo, parte_id: String) -> Dictionary:
    registrar("Chama Arcana!")
    var resultado_ataque := _resolver_golpe(e, parte_id, dano_base_jogador() * 1.35, "magia", 1.0, "A chama arcana queima")
    if bool(resultado_ataque.get("acertou", false)) and e.vivo:
        e.queimando_turnos = maxi(e.queimando_turnos, 2)
        registrar("O fogo arcano arde por 2 turnos.")
    return resultado_ataque


func _resolver_golpe(e: Inimigo, parte_id: String, dano: float, modo: String, multiplicador: float, verbo: String) -> Dictionary:
    var parte: Dictionary = e.parte(parte_id)
    if parte.is_empty():
        return {"ok": false, "texto": "Parte inválida."}
    var chance := chance_acerto(e, parte_id, modo)
    var rolagem := rng.randi_range(1, 100)
    if rolagem > chance:
        registrar("%s e erra por pouco (%d%%)." % [verbo, chance])
        return {"ok": true, "acertou": false, "dano": 0.0, "matou": false, "alvo": e, "texto": "Errou"}
    var tipo := String(parte.get("tipo", "tronco"))
    var fator := 1.0
    match tipo:
        "cabeca":
            fator = 1.9
        "tronco":
            fator = 1.0
        "braco":
            fator = 0.92
        "pernas":
            fator = 0.95
        "mao":
            fator = 0.85
    var p: PlayerCharacter = run.player
    var mult_alvo := multiplicador
    if e.variante == "cerbero" and parte_id == "corpo" and corpo_vulneravel(e):
        mult_alvo *= 1.5
    if p.tem_passiva("Impacto Pesado") and (tipo == "braco" or tipo == "pernas" or tipo == "mao"):
        mult_alvo *= 1.0 + 0.30 * EssenciaDB.extracao("hobgoblin", p)
    var critico := false
    if p.critico_sangramento():
        var chance_crit := clampf(0.15 + float(p.atributo_efetivo("AGI")) * 0.008, 0.15, 0.40)
        if rng.randf() < chance_crit:
            critico = true
            mult_alvo *= 1.35
    var real := maxf(1.0, roundf(dano * fator * mult_alvo * rng.randf_range(0.94, 1.06)))
    parte["hp"] = maxf(0.0, float(parte.get("hp", 0.0)) - real)
    e.partes[parte_id] = parte
    registrar("%s %s (-%d%s)." % [verbo, String(parte.get("nome", "o corpo")), roundi(real), " CRÍTICO" if critico else ""])
    if critico and e.vivo:
        if rng.randf() < 0.5:
            e.sangramento_turnos = maxi(e.sangramento_turnos, 3)
            registrar("Presa Tríplice abre um corte profundo (Sangramento 3t)!")
        else:
            e.queimando_turnos = maxi(e.queimando_turnos, 3)
            registrar("Presa Tríplice injeta peçonha letal (Veneno 3t)!")
    var cortou := false
    if float(parte["hp"]) <= 0.0:
        parte["viva"] = false
        parte["telegrafo"] = false
        e.partes[parte_id] = parte
        cortou = true
        registrar("%s CORTADO!" % String(parte.get("nome", "Parte")).to_upper())
        if e.telegrafo.get("parte", "") == parte_id:
            e.telegrafo.clear()
            registrar("O golpe telegrafado se desfaz com o membro cortado!")
    var matou := false
    if cortou and e.variante == "cerbero":
        if tipo == "tronco":
            matou = true
            _matar(e, String(parte.get("nome", "corpo")))
        elif tipo == "cabeca":
            e.regeneracao[parte_id] = 2
            registrar("%s CORTADA — Regenera em 2t" % String(parte.get("nome", "Cabeça")))
    elif cortou and (tipo == "cabeca" or tipo == "tronco"):
        matou = true
        _matar(e, String(parte.get("nome", "corpo")))
    return {"ok": true, "acertou": true, "dano": real, "cortou": cortou, "matou": matou, "alvo": e, "texto": "Acertou"}


func _matar(e: Inimigo, causa: String) -> void:
    if e == null or mortos.has(e):
        return
    e.hp = 0.0
    e.vivo = false
    e.alertado = false
    e.telegrafo.clear()
    for chave in e.partes:
        var parte: Dictionary = e.partes[chave]
        parte["hp"] = 0.0
        parte["viva"] = false
        parte["telegrafo"] = false
        e.partes[chave] = parte
    if not mortos.has(e):
        mortos.append(e)
    registrar("%s tomba. (%s)" % [e.nome.to_upper(), causa])


func defender() -> Dictionary:
    var p: PlayerCharacter = run.player
    if p.estamina_atual < CUSTO_DEFENDER:
        return {"ok": false, "texto": "Sem fôlego para defender (8 de Estamina)."}
    p.estamina_atual = maxf(0.0, p.estamina_atual - CUSTO_DEFENDER)
    defesa_ativa = true
    registrar("Você se protege: -60% de dano e bloqueia amputações neste turno.")
    return {"ok": true, "texto": "Postura defensiva."}


func intimidar() -> Dictionary:
    var p: PlayerCharacter = run.player
    if p.estamina_atual < CUSTO_INTIMIDAR:
        return {"ok": false, "texto": "Sem fôlego para intimidar (10 de Estamina)."}
    var alvo: Inimigo = null
    var melhor := INF
    for e in vivos():
        var valor := e.integridade_partes()
        if e.variante == "hobgoblin":
            valor += 1.0
        if valor < melhor:
            melhor = valor
            alvo = e
    if alvo == null:
        return {"ok": false, "texto": "Não há ninguém para intimidar."}
    if alvo.variante == "cerbero":
        registrar("O Cérbero não conhece pânico. Seu grito morre na caverna.")
        return {"ok": false, "texto": "Imune ao pânico."}
    p.estamina_atual = maxf(0.0, p.estamina_atual - CUSTO_INTIMIDAR)
    var chance := 0.50 + float(p.atributo_efetivo("FOR")) * 0.02 + float(p.intimidacao_bonus()) * 0.02 - alvo.integridade_partes() * 0.35
    if alvo.variante == "hobgoblin":
        chance -= 0.35
    elif alvo.variante == "xama":
        chance -= 0.12
    chance = clampf(chance, 0.03, 0.90)
    if rng.randf() < chance:
        alvo.atordoado = maxi(alvo.atordoado, 1)
        if not alvo.telegrafo.is_empty():
            alvo.telegrafo.clear()
        registrar("%s entra em pânico e perde o próximo turno!" % alvo.nome)
        return {"ok": true, "texto": "Pânico!", "alvo": alvo}
    registrar("%s range, mas não recua." % alvo.nome)
    return {"ok": true, "texto": "Resistiu", "alvo": alvo}


func fugir() -> bool:
    var p: PlayerCharacter = run.player
    if rede_turnos > 0:
        registrar("Você está preso na rede do Caçador e não pode fugir!")
        return false
    if p.estamina_atual < CUSTO_FUGIR:
        registrar("Sem fôlego para fugir (15 de Estamina).")
        return false
    var mult := p.multiplicador_fuga()
    if mult <= 0.0:
        registrar("Sem as duas pernas, a fuga é impossível.")
        return false
    p.estamina_atual = maxf(0.0, p.estamina_atual - CUSTO_FUGIR)
    var chance := 0.30 + float(p.atributo_efetivo("AGI")) * 0.045 + float(p.atributo_efetivo("PER")) * 0.01 - float(vivos().size()) * 0.05
    if p.tem_passiva("Instinto de Fuga"):
        chance += 0.15 * EssenciaDB.extracao("comum", p)
    chance = clampf(chance * mult, 0.03, 0.92)
    if rng.randf() < chance:
        resultado = "fuga"
        registrar("Você rompe o cerco e foge para a escuridão!")
        return true
    registrar("Você tenta fugir, mas os inimigos bloqueiam a saída.")
    return false


func encerrar_turno() -> void:
    turno_jogador = false
    if rede_turnos > 0:
        rede_turnos -= 1
    registrar("Turno dos inimigos...")


func iniciar_turno_jogador(primeiro := false) -> void:
    var p: PlayerCharacter = run.player
    turno_jogador = true
    defesa_ativa = false
    if not primeiro:
        turno += 1
    var ganho := 18.0 + float(p.atributo_efetivo("VIT")) * 2.0
    if run.survival.fome < 20.0:
        ganho *= 0.5
    p.estamina_atual = minf(p.estamina_maxima(), p.estamina_atual + ganho)
    if p.trauma_mutilacao and not p.imune_panico():
        var dreno_choque := 0.12 * float(run.survival.multiplicador) * 2.5
        run.survival.sanidade = maxf(0.0, run.survival.sanidade - dreno_choque)
        registrar("O choque da mutilação corrói sua mente (-%.1f Sanidade)." % dreno_choque)
    if p.ferimentos.has("sangramento"):
        var dano := 5.0 if p.sangramento_grave else 3.0
        p.hp_atual = maxf(0.0, p.hp_atual - dano)
        var restantes := int(p.ferimentos.get("sangramento", 0)) - 1
        if restantes <= 0:
            p.ferimentos.erase("sangramento")
            p.estabilizar_trauma()
            registrar("O sangramento para. Você respira.")
        else:
            p.ferimentos["sangramento"] = restantes
            registrar("Sangramento: -%d Vida." % roundi(dano))
    if p.hp_atual <= 0.0:
        resultado = "morte"
        registrar("A escuridão o envolve...")
        return
    registrar("Seu turno. +%d Estamina." % roundi(ganho))


func _escolher_membro_intacto() -> String:
    var p: PlayerCharacter = run.player
    var ordem := ["braco_dir", "braco_esq", "perna_esq", "perna_dir"]
    var disponiveis: Array[String] = []
    for id in ordem:
        if p.membro_intacto(id):
            disponiveis.append(id)
    if disponiveis.is_empty():
        return ""
    return disponiveis[rng.randi_range(0, disponiveis.size() - 1)]


func _telegrafo_mutilacao(e: Inimigo, parte_arma: String = "braco_clava", mult: float = 1.7, rotulo: String = "O Hobgoblin ergue a clava") -> Dictionary:
    var membro := _escolher_membro_intacto()
    var parte := e.parte(parte_arma)
    var alerta := "%s mirando seu %s!" % [rotulo, String(PlayerCharacter.NOMES_MEMBROS.get(membro, "corpo")).to_lower()]
    e.telegrafo = {
        "tipo": "mutilacao",
        "parte": parte_arma,
        "membro": membro,
        "dano": roundf(e.dano_efetivo() * mult),
        "texto_final": "O Hobgoblin desce a clava!" if parte_arma == "braco_clava" else "A lâmina do caçador desce!",
    }
    if not parte.is_empty():
        parte["telegrafo"] = true
        e.partes[parte_arma] = parte
    return {"tipo": "telegrafo_mutilacao", "e": e, "texto": alerta, "parte": parte_arma}


func _telegrafo_ritual(e: Inimigo) -> Dictionary:
    var cajado := e.parte("braco_cajado")
    var cabeca := e.parte("cabeca")
    e.telegrafo = {
        "tipo": "ritual",
        "parte": "braco_cajado",
        "hp_cajado": float(cajado.get("hp", 0.0)),
        "hp_cabeca": float(cabeca.get("hp", 0.0)),
    }
    e.recarga_ritual = 3
    if not cajado.is_empty():
        cajado["telegrafo"] = true
        e.partes["braco_cajado"] = cajado
    return {"tipo": "telegrafo_ritual", "e": e, "texto": "O Goblin Xamã ergue o cajado: um cântico sombrio se acumula!", "parte": "braco_cajado"}


func planejar_turno_inimigos() -> Array[Dictionary]:
    var acoes: Array[Dictionary] = []
    var p: PlayerCharacter = run.player
    for e in inimigos:
        if not e.vivo:
            continue
        if e.sangramento_turnos > 0:
            acoes.append({"tipo": "dot_sangramento", "e": e, "dano": 3.0, "texto": "%s sangra (-3 Vida)." % e.nome})
        if e.queimando_turnos > 0:
            acoes.append({"tipo": "dot_fogo", "e": e, "dano": 4.0, "texto": "%s queima (-4 Vida)." % e.nome})
        if not e.vivo:
            continue
        if e.atordoado > 0:
            var tinha := not e.telegrafo.is_empty()
            acoes.append({"tipo": "atordoado", "e": e, "texto": "%s está em pânico e perde o turno." % e.nome, "cancelou": tinha})
            continue
        if e.variante == "cerbero":
            for acao_cerbero in _acoes_cerbero(e):
                acoes.append(acao_cerbero)
            if jogador_morto():
                break
            continue
        if not e.telegrafo.is_empty():
            acoes.append(_resolver_telegrafo(e))
            if jogador_morto():
                break
            continue
        var acao := _acao_padrao(e)
        if not acao.is_empty():
            acoes.append(acao)
        if jogador_morto():
            break
    return acoes


func _resolver_telegrafo(e: Inimigo) -> Dictionary:
    var t: Dictionary = e.telegrafo.duplicate(true)
    var tipo := String(t.get("tipo", ""))
    var parte_id := String(t.get("parte", ""))
    var parte: Dictionary = e.parte(parte_id)
    if not parte.is_empty():
        parte["telegrafo"] = false
        e.partes[parte_id] = parte
    if e.parte_cortada(parte_id):
        e.telegrafo.clear()
        return {"tipo": "cancelado", "e": e, "texto": "O golpe telegrafado de %s se desfaz: o membro foi cortado." % e.nome}
    if tipo == "ritual":
        var cajado: Dictionary = e.parte("braco_cajado")
        var cabeca: Dictionary = e.parte("cabeca")
        var cajado_atingido := float(cajado.get("hp", 0.0)) < float(t.get("hp_cajado", 0.0))
        var cabeca_atingida := float(cabeca.get("hp", 0.0)) < float(t.get("hp_cabeca", 0.0))
        e.telegrafo.clear()
        if cajado_atingido or cabeca_atingida or e.parte_cortada("braco_cajado"):
            return {"tipo": "cancelado", "e": e, "texto": "O cântico é rompido antes de se completar!"}
        return {"tipo": "ritual", "e": e, "sanidade": 18.0, "dano": 0.0, "texto": "O cântico sombrio drena sua mente (-18 Sanidade)."}
    if tipo == "mutilacao":
        e.telegrafo.clear()
        var dano := float(t.get("dano", e.dano_efetivo() * 1.7))
        var defendeu := defesa_ativa
        if defendeu:
            dano *= 0.4
        return {
            "tipo": "mutilacao",
            "e": e,
            "dano": roundf(dano * multiplicador_cerco()),
            "amputar": "" if defendeu else String(t.get("membro", "")),
            "defendido": defendeu,
            "texto": String(t.get("texto_final", "O golpe pesado desce!")),
        }
    e.telegrafo.clear()
    return {"tipo": "cancelado", "e": e, "texto": "O golpe telegrafado se perde."}


func _acao_padrao(e: Inimigo) -> Dictionary:
    var p: PlayerCharacter = run.player
    match e.variante:
        "arqueiro":
            if e.parte_cortada("braco_arco"):
                return {"tipo": "ataque", "e": e, "dano": roundf(e.dano_efetivo() * 0.45 * multiplicador_cerco()), "texto": "%s chuta e morde sem o arco." % e.nome}
            return {"tipo": "ataque", "e": e, "dano": roundf(e.dano_efetivo() * 1.05 * multiplicador_cerco()), "ferimento": "sangramento", "chance_ferimento": 0.50, "texto": "%s dispara uma flecha!" % e.nome}
        "cacador":
            if not e.parte_cortada("braco_faca") and _escolher_membro_intacto() != "" and rng.randf() < 0.22:
                return _telegrafo_mutilacao(e, "braco_faca", 1.25, "O Goblin Caçador ergue a faca")
            if not e.parte_cortada("mao_armadilhas") and rede_turnos <= 0 and rng.randf() < 0.38:
                return {"tipo": "rede", "e": e, "turnos": 2, "texto": "%s arremessa uma rede! Você está preso (2 turnos)." % e.nome}
            if not e.parte_cortada("braco_faca"):
                return {"tipo": "ataque", "e": e, "dano": roundf(e.dano_efetivo() * 0.95 * multiplicador_cerco()), "ferimento": "fratura", "chance_ferimento": 0.15, "texto": "%s golpeia com a faca de caça." % e.nome}
            return {"tipo": "ataque", "e": e, "dano": roundf(e.dano_efetivo() * 0.45 * multiplicador_cerco()), "texto": "%s chuta sem a faca." % e.nome}
        "xama":
            if not e.parte_cortada("braco_cajado") and e.recarga_ritual <= 0 and rng.randf() < 0.55:
                return _telegrafo_ritual(e)
            var aliado := _aliado_para_buff(e)
            if aliado != null and rng.randf() < 0.45:
                aliado.receber_buff(2.0, 2)
                return {"tipo": "buff", "e": e, "aliado": aliado, "texto": "%s fortalece %s." % [e.nome, aliado.nome]}
            return {"tipo": "maldicao", "e": e, "dano": roundf(e.dano_efetivo() * 0.55 * multiplicador_cerco()), "sanidade": 7.0, "texto": "%s sussurra uma maldição (-Sanidade)." % e.nome}
        "hobgoblin":
            if not e.parte_cortada("braco_clava") and rng.randf() < 0.62 and _escolher_membro_intacto() != "":
                return _telegrafo_mutilacao(e)
            if not e.parte_cortada("braco_escudo"):
                return {"tipo": "ataque", "e": e, "dano": roundf(e.dano_efetivo() * 1.15 * multiplicador_cerco()), "ferimento": "fratura", "chance_ferimento": 0.35, "texto": "%s esmaga com o escudo!" % e.nome}
            return {"tipo": "ataque", "e": e, "dano": roundf(e.dano_efetivo() * 0.7 * multiplicador_cerco()), "texto": "%s chuta com fúria." % e.nome}
        _:
            if e.parte_cortada("braco_adaga") or e.integridade_partes() < 0.30:
                if rng.randf() < 0.55:
                    return {"tipo": "panico", "e": e, "texto": "%s entra em pânico e recua." % e.nome}
                return {"tipo": "ataque", "e": e, "dano": roundf(e.dano_efetivo() * 0.45 * multiplicador_cerco()), "texto": "%s morde desesperado." % e.nome}
            return {"tipo": "ataque", "e": e, "dano": roundf(e.dano_efetivo() * 1.10 * multiplicador_cerco()), "ferimento": "sangramento", "chance_ferimento": 0.12, "texto": "%s apunhala com a adaga." % e.nome}


func _aliado_para_buff(xama: Inimigo) -> Inimigo:
    var melhor: Inimigo = null
    for outro in vivos():
        if outro == xama or outro.turnos_buff > 0:
            continue
        if melhor == null or outro.integridade_partes() < melhor.integridade_partes():
            melhor = outro
    return melhor


func aplicar_acao_inimiga(acao: Dictionary) -> Dictionary:
    var tipo := String(acao.get("tipo", ""))
    var e: Inimigo = acao.get("e")
    var p: PlayerCharacter = run.player
    var info := {"matou": false, "dano": 0.0, "sanidade": 0.0, "amputou": "", "texto": String(acao.get("texto", ""))}
    match tipo:
        "dot_sangramento":
            if e != null and e.vivo:
                e.sangramento_turnos = maxi(0, e.sangramento_turnos - 1)
                e.receber_dano(float(acao.get("dano", 3.0)))
                if not e.vivo:
                    _matar(e, "sangramento")
                    info["matou"] = true
        "dot_fogo":
            if e != null and e.vivo:
                e.queimando_turnos = maxi(0, e.queimando_turnos - 1)
                e.receber_dano(float(acao.get("dano", 4.0)))
                if not e.vivo:
                    _matar(e, "fogo arcano")
                    info["matou"] = true
        "atordoado":
            if e != null:
                e.atordoado = maxi(0, e.atordoado - 1)
                if bool(acao.get("cancelou", false)):
                    e.telegrafo.clear()
        "telegrafo_mutilacao", "telegrafo_ritual":
            pass
        "cancelado", "panico", "buff":
            pass
        "rede":
            rede_turnos = maxi(rede_turnos, int(acao.get("turnos", 2)))
        "ritual":
            var san := float(acao.get("sanidade", 18.0))
            run.survival.sanidade = maxf(0.0, run.survival.sanidade - san)
            info["sanidade"] = san
        "maldicao":
            var dano_m := float(acao.get("dano", 0.0))
            if defesa_ativa:
                dano_m *= 0.4
            p.hp_atual = maxf(0.0, p.hp_atual - roundf(dano_m))
            var san_m := float(acao.get("sanidade", 0.0))
            run.survival.sanidade = maxf(0.0, run.survival.sanidade - san_m)
            info["dano"] = roundf(dano_m)
            info["sanidade"] = san_m
        "mutilacao":
            var dano := float(acao.get("dano", 0.0))
            p.hp_atual = maxf(0.0, p.hp_atual - roundf(dano))
            info["dano"] = roundf(dano)
            if bool(acao.get("defendido", false)):
                registrar("Você bloqueia a mutilação com a guarda erguida!")
            else:
                var membro := String(acao.get("amputar", ""))
                if membro != "" and p.membro_intacto(membro):
                    if p.amputar_membro(membro):
                        run.survival.sanidade = maxf(0.0, run.survival.sanidade - 25.0)
                        info["amputou"] = membro
                        info["sanidade"] = 25.0
                        registrar("SEU %s FOI AMPUTADO! -25 Sanidade. O choque toma conta." % String(PlayerCharacter.NOMES_MEMBROS.get(membro, "membro")).to_upper())
        "aura_pavor":
            if p.imune_panico():
                info["texto"] = "Aura de Pavor: sua Essência do Cérbero repele o pânico!"
            else:
                var san_aura := float(acao.get("sanidade", 6.0))
                run.survival.sanidade = maxf(0.0, run.survival.sanidade - san_aura)
                p.panico_party_aura = true
                info["sanidade"] = san_aura
        "veneno":
            if e != null and e.precisao_reduzida > 0 and rng.randf() < 0.35:
                registrar("%s erra a investida (precisão reduzida)!" % e.nome)
            else:
                var dano_v := float(acao.get("dano", 0.0))
                if defesa_ativa:
                    dano_v *= 0.4
                var real_v := roundf(dano_v)
                p.hp_atual = maxf(0.0, p.hp_atual - real_v)
                p.estamina_atual = maxf(0.0, p.estamina_atual - 6.0)
                p.aplicar_ferimento("infeccao")
                info["dano"] = real_v
        "olhar_abissal":
            var san_o := float(acao.get("sanidade", 15.0))
            run.survival.sanidade = maxf(0.0, run.survival.sanidade - san_o)
            run.survival.tocha = maxf(0.0, run.survival.tocha - float(acao.get("tocha", 12.0)))
            info["sanidade"] = san_o
        "ataque":
            if e != null and e.precisao_reduzida > 0 and rng.randf() < 0.35:
                registrar("%s erra o golpe (precisão reduzida)!" % e.nome)
            else:
                var dano_a := float(acao.get("dano", 0.0))
                if defesa_ativa:
                    dano_a *= 0.4
                var real := roundf(dano_a * rng.randf_range(0.92, 1.08))
                p.hp_atual = maxf(0.0, p.hp_atual - real)
                info["dano"] = real
                var ferimento := String(acao.get("ferimento", ""))
                if ferimento != "" and not defesa_ativa and rng.randf() < float(acao.get("chance_ferimento", 0.0)):
                    p.aplicar_ferimento(ferimento, 4)
                    info["ferimento"] = ferimento
    if p.hp_atual <= 0.0:
        resultado = "morte"
        info["morte"] = true
    return info


func finalizar_turno_inimigos() -> void:
    for e in inimigos:
        if e.precisao_reduzida > 0:
            e.precisao_reduzida -= 1
    avancar_regeneracao()
    if jogador_morto():
        resultado = "morte"
        return
    iniciar_turno_jogador(false)


func resumo_partes(e: Inimigo) -> Array[Dictionary]:
    var lista: Array[Dictionary] = []
    for chave in e.partes:
        lista.append(e.partes[chave])
    return lista

# ---------------------------------------------------------------- Cérberus

func corpo_vulneravel(e: Inimigo) -> bool:
    if e == null:
        return false
    var cabecas_cortadas := true
    for id in CerberoDB.CABECAS:
        if e.parte_viva(id):
            cabecas_cortadas = false
            break
    return cabecas_cortadas or e.parte_cortada("patas")


func _telegrafo_cerbero(e: Inimigo) -> Dictionary:
    var membro := _escolher_membro_intacto()
    var parte := e.parte("cabeca_rubra")
    e.telegrafo = {
        "tipo": "mutilacao",
        "parte": "cabeca_rubra",
        "membro": membro,
        "dano": roundf(e.dano_efetivo() * 1.9),
        "texto_final": "A Cabeça Rubra desce as presas!",
    }
    if not parte.is_empty():
        parte["telegrafo"] = true
        e.partes["cabeca_rubra"] = parte
    return {
        "tipo": "telegrafo_mutilacao",
        "e": e,
        "texto": "A Cabeça Rubra ergue a presa mirando seu %s!" % String(PlayerCharacter.NOMES_MEMBROS.get(membro, "corpo")).to_lower(),
        "parte": "cabeca_rubra",
    }


func _acoes_cerbero(e: Inimigo) -> Array[Dictionary]:
    var acoes: Array[Dictionary] = []
    acoes.append({
        "tipo": "aura_pavor",
        "e": e,
        "sanidade": 6.0,
        "texto": "Aura de Pavor: -6 Sanidade. Pânico nos Fracos!",
    })
    if not e.telegrafo.is_empty():
        acoes.append(_resolver_telegrafo(e))
    elif e.parte_viva("cabeca_rubra") and _escolher_membro_intacto() != "" and rng.randf() < 0.55:
        acoes.append(_telegrafo_cerbero(e))
    elif e.parte_viva("cabeca_rubra"):
        acoes.append({
            "tipo": "ataque",
            "e": e,
            "dano": roundf(e.dano_efetivo() * 1.30 * multiplicador_cerco()),
            "ferimento": "sangramento" if rng.randf() < 0.5 else "fratura",
            "chance_ferimento": 0.40,
            "texto": "A Cabeça Rubra rasga sua carne!",
        })
    if e.parte_viva("cabeca_putrida"):
        acoes.append({
            "tipo": "veneno",
            "e": e,
            "dano": roundf(e.dano_efetivo() * 0.85 * multiplicador_cerco()),
            "texto": "A Cabeça Pútrida morde: peçonha queima suas veias.",
        })
    if e.parte_viva("cabeca_sombria"):
        acoes.append({
            "tipo": "olhar_abissal",
            "e": e,
            "sanidade": 15.0,
            "tocha": 12.0,
            "texto": "O Olhar Abissal atravessa sua mente (-15 Sanidade, tocha -12%).",
        })
    if e.parte_viva("patas") and rng.randf() < 0.6:
        acoes.append({
            "tipo": "ataque",
            "e": e,
            "dano": roundf(e.dano_efetivo() * 0.90 * multiplicador_cerco()),
            "ferimento": "fratura",
            "chance_ferimento": 0.20,
            "texto": "As patas do Cérbero varrem o chão!",
        })
    return acoes


func avancar_regeneracao() -> void:
    for e in inimigos:
        if e.variante != "cerbero" or e.regeneracao.is_empty():
            continue
        var concluidas: Array[String] = []
        for id in e.regeneracao:
            var restante := int(e.regeneracao[id]) - 1
            e.regeneracao[id] = restante
            if restante > 0:
                continue
            concluidas.append(String(id))
        for id in concluidas:
            e.regeneracao.erase(id)
            var parte: Dictionary = e.parte(id)
            if parte.is_empty():
                continue
            parte["hp"] = float(parte.get("hp_max", 1.0))
            parte["viva"] = true
            parte["telegrafo"] = false
            e.partes[id] = parte
            registrar("A %s se regenera em meio a ossos e sangue!" % String(parte.get("nome", "Cabeça")))


# ---------------------------------------------------------------- essências ativas

func essencias_ativas_info() -> Array[Dictionary]:
    var vazio: Array[Dictionary] = []
    if run == null or run.player == null:
        return vazio
    return run.player.essencias_ativas()


func usar_essencia(ess_id: String, indice: int, parte_id: String) -> Dictionary:
    var p: PlayerCharacter = run.player
    var dados := EssenciaDB.ativa(ess_id)
    if dados.is_empty():
        return {"ok": false, "texto": "Essa Essência não tem habilidade ativa."}
    var custo := float(dados.get("custo", 16.0))
    if p.estamina_atual < custo:
        return {"ok": false, "texto": "Sem fôlego para %s (%.0f de Estamina)." % [String(dados.get("nome", "")), custo]}
    var extracao := EssenciaDB.extracao(ess_id, p)
    var e := vivo(indice)
    var hab_id := String(dados.get("id", ""))
    p.estamina_atual = maxf(0.0, p.estamina_atual - custo)
    match hab_id:
        "lancar_rede":
            if e == null:
                return {"ok": false, "texto": "Escolha um alvo para a rede."}
            var turnos_rede := 2 if extracao >= 0.85 else 1
            e.imovel_turnos = maxi(e.imovel_turnos, turnos_rede)
            registrar("Lançar Rede! As pernas de %s ficam presas (%dt): a cabeça está aberta." % [e.nome, turnos_rede])
            return {"ok": true, "texto": "Rede lançada.", "matou": false}
        "sussurro_sombrio":
            if e == null:
                return {"ok": false, "texto": "Escolha um alvo para o sussurro."}
            var alvo_parte := parte_id if e.parte_viva(parte_id) else e.id_tronco()
            var res := _resolver_golpe(e, alvo_parte, dano_base_jogador() * (0.9 + 0.7 * extracao), "magia", 1.0, "O sussurro sombrio corrói")
            if e.vivo:
                e.precisao_reduzida = maxi(e.precisao_reduzida, 2 if extracao >= 0.9 else 1)
                registrar("%s cambaleia: precisão reduzida." % e.nome)
            return res
        "mordida_dilacerante":
            if e == null:
                return {"ok": false, "texto": "Escolha um alvo para a mordida."}
            var parte_alvo := parte_id if e.parte_viva(parte_id) else e.id_tronco()
            var res2 := _resolver_golpe(e, parte_alvo, dano_base_jogador() * (1.2 + 0.9 * extracao), "basico", 1.0, "A Mordida Dilacerante rasga")
            if e.vivo and bool(res2.get("acertou", false)) and rng.randf() < 0.55 * extracao:
                var parte: Dictionary = e.parte(parte_alvo)
                if not parte.is_empty() and e.parte_viva(parte_alvo):
                    parte["hp"] = 0.0
                    parte["viva"] = false
                    parte["telegrafo"] = false
                    e.partes[parte_alvo] = parte
                    res2["cortou"] = true
                    registrar("%s ARRANCADO pela mordida!" % String(parte.get("nome", "Membro")).to_upper())
                    if e.telegrafo.get("parte", "") == parte_alvo:
                        e.telegrafo.clear()
                    var tipo_parte := String(parte.get("tipo", ""))
                    if e.variante == "cerbero":
                        if tipo_parte == "tronco":
                            _matar(e, String(parte.get("nome", "corpo")))
                            res2["matou"] = true
                        elif tipo_parte == "cabeca":
                            e.regeneracao[parte_alvo] = 2
                            registrar("%s CORTADA — Regenera em 2t" % String(parte.get("nome", "Cabeça")))
                    elif tipo_parte == "cabeca" or tipo_parte == "tronco":
                        _matar(e, String(parte.get("nome", "corpo")))
                        res2["matou"] = true
            return res2
    return {"ok": false, "texto": "Habilidade desconhecida."}

class_name BattleState
extends RefCounted
## Combate frontal estilo Fear & Hunger: mira por partes do corpo, estamina,
## telegrafias e amputação do jogador. Nenhum nó de cena aqui.

const CUSTO_ATAQUE := 22.0
const CUSTO_DEFENDER := 12.0
const CUSTO_INTIMIDAR := 12.0
const CUSTO_FUGIR := 18.0
const CUSTOS_HABILIDADE := {
    "guerreiro": 28.0,
    "ladino": 30.0,
    "patrulheiro": 30.0,
    "sacerdote": 28.0,
}

const HABILIDADES := {
    "guerreiro": {"nome": "Estocada Precisa", "dica": "+35% de precisão contra Braços ou Cabeça."},
    "ladino": {"nome": "Corte de Tendão", "dica": "Dano alto nas Pernas e aplica Sangramento."},
    "patrulheiro": {"nome": "Tiro Certeiro", "dica": "Ignora penalidades de precisão e acerta qualquer parte."},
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
var ataques_usados: int = 0
var defesa_ativa := false
var rede_turnos := 0
var resultado := ""
var log_linhas: Array[String] = []
var mortos: Array[Inimigo] = []
var pausar_auto_durabilidade := false
var motivo_durabilidade := ""
var pausar_auto_panico := false
var ataques_usados_por_id: Dictionary = {}
var defesa_ativa_por_id: Dictionary = {}
var agiu_no_turno: Dictionary = {}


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
    ataques_usados = 0
    resultado = ""
    defesa_ativa = false
    rede_turnos = 0
    log_linhas.clear()
    mortos.clear()
    pausar_auto_durabilidade = false
    motivo_durabilidade = ""
    pausar_auto_panico = false
    ataques_usados_por_id.clear()
    defesa_ativa_por_id.clear()
    agiu_no_turno.clear()
    registrar(iniciativa_texto)
    for m in party_vivos():
        m.em_combate = true
    if jogador_iniciativa:
        iniciar_turno_jogador(true)
    else:
        registrar("Os goblins se lançam sobre o grupo na escuridão.")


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
    var lista_partes: Array = []
    if e.variante == "cerbero":
        lista_partes = CerberoDB.partes_de()
    elif FlorestaDB.eh_variante_floresta(e.variante):
        lista_partes = FlorestaDB.partes_de(e.variante)
    else:
        lista_partes = GoblinDB.partes_de(e.variante)
    for parte_raw in lista_partes:
        var parte: Dictionary = Dictionary(parte_raw).duplicate(true)
        var vida := 1.0
        if parte.has("hp_fixo"):
            vida = maxf(1.0, float(parte["hp_fixo"]))
        else:
            var f := float(parte.get("frac", 0.4))
            vida = maxf(1.0, roundf(e.hp_maximo * f))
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
    if run == null or run.player == null:
        return true
    var prot: PlayerCharacter = run.protagonista()
    if prot != null and not prot.esta_vivo():
        return true
    return party_vivos().is_empty()


func party_vivos() -> Array[PlayerCharacter]:
    var lista: Array[PlayerCharacter] = []
    if run == null:
        return lista
    if run.expedition != null:
        return run.party_vivos()
    if run.player != null and run.player.esta_vivo():
        lista.append(run.player)
    return lista


func selecionar_combatente(idx: int) -> PlayerCharacter:
    ## Jogador controla apenas o protagonista; NPCs aliados agem exclusivamente por IA.
    if run == null:
        return null
    var p: PlayerCharacter = run.selecionar_integrante(idx)
    _sincronizar_estado_combatente(p)
    return p


func _selecionar_combatente_ia(idx: int) -> PlayerCharacter:
    if run == null or run.expedition == null:
        return null
    var p: PlayerCharacter = run.expedition.selecionar_para_ia(idx)
    run._sincronizar_fachada_ativo()
    _sincronizar_estado_combatente(p)
    return p


func _sincronizar_estado_combatente(p: PlayerCharacter) -> void:
    if p == null:
        ataques_usados = 0
        defesa_ativa = false
        return
    ataques_usados = int(ataques_usados_por_id.get(p.id, 0))
    defesa_ativa = bool(defesa_ativa_por_id.get(p.id, false))


func _marcar_ataque_combatente(p: PlayerCharacter) -> void:
    if p == null:
        return
    ataques_usados += 1
    ataques_usados_por_id[p.id] = ataques_usados
    agiu_no_turno[p.id] = true


func ataques_restantes_de(p: PlayerCharacter) -> int:
    if p == null:
        return 0
    return maxi(0, p.get_max_ataques_turno() - int(ataques_usados_por_id.get(p.id, 0)))


func vivo(indice: int) -> Inimigo:
    if indice < 0 or indice >= inimigos.size():
        return null
    var e: Inimigo = inimigos[indice]
    return e if e.vivo else null


func multiplicador_cerco() -> float:
    var excesso := vivos().size() - maxi(1, party_vivos().size())
    if excesso >= 2:
        return 1.25
    if excesso == 1:
        return 1.12
    return 1.0


func status_cerco() -> String:
    var n := vivos().size()
    if n >= 3:
        return "CERCADO!"
    if n == 2:
        return "FLANQUEADO!"
    return ""


func custo_habilidade() -> float:
    return float(CUSTOS_HABILIDADE.get(run.classe_id, 28.0))


func custo_fugir() -> float:
    if run != null and run.player != null and run.player.eh_protagonista and run.survival != null and run.survival.faixa_sanidade() >= 3:
        return CUSTO_FUGIR * 2.0
    return CUSTO_FUGIR


func max_ataques_turno() -> int:
    if run == null or run.player == null:
        return 2
    return run.player.get_max_ataques_turno()


func ataques_restantes() -> int:
    return maxi(0, max_ataques_turno() - ataques_usados)


func pode_atacar_no_turno() -> bool:
    return ataques_restantes() > 0


func tem_inimigo_telegrafando() -> bool:
    for e in vivos():
        if not e.telegrafo.is_empty():
            return true
        for chave in e.partes:
            var parte: Dictionary = e.partes[chave]
            if bool(parte.get("telegrafo", false)):
                return true
    return false


func escolher_melhor_parte_auto() -> Dictionary:
    var melhor := {}
    var melhor_chance := -1
    var melhor_letal := -1
    var melhor_hp_parte := INF
    var melhor_hp_inimigo := INF
    for i in inimigos.size():
        var e: Inimigo = inimigos[i]
        if e == null or not e.vivo:
            continue
        var hp_inimigo := e.integridade_partes()
        for chave in e.partes:
            var id_parte := String(chave)
            if not e.parte_viva(id_parte):
                continue
            var parte: Dictionary = e.partes[id_parte]
            var chance := chance_acerto(e, id_parte, "basico")
            var tipo := String(parte.get("tipo", ""))
            var letal := 0
            if tipo == "tronco" or (tipo == "cabeca" and e.variante != "cerbero"):
                var def_auto := multiplicador_defesa_anatomica(e, id_parte)
                if float(def_auto.get("mult", 1.0)) < 0.99:
                    letal = 0
                else:
                    letal = 2
            elif tipo == "cabeca" or (e.variante == "hobgoblin" and tipo == "braco"):
                letal = 1
            var hp_parte := float(parte.get("hp", 0.0))
            var supera := false
            if chance > melhor_chance:
                supera = true
            elif chance == melhor_chance:
                if letal > melhor_letal:
                    supera = true
                elif letal == melhor_letal:
                    if hp_parte < melhor_hp_parte - 0.01:
                        supera = true
                    elif absf(hp_parte - melhor_hp_parte) <= 0.01 and hp_inimigo < melhor_hp_inimigo:
                        supera = true
            if supera:
                melhor_chance = chance
                melhor_letal = letal
                melhor_hp_parte = hp_parte
                melhor_hp_inimigo = hp_inimigo
                melhor = {"indice": i, "parte": id_parte, "chance": chance}
    return melhor


func habilidade_info() -> Dictionary:
    if run != null and run.player != null and run.player.eh_sacerdote_corrompido():
        return {
            "nome": "Prece Profana",
            "dica": "Custa 12 Vida + 16 Est: restaura Sanidade e fere todos os inimigos nas trevas.",
            "custo": 16.0,
            "custo_hp": 12.0,
        }
    var base: Dictionary = HABILIDADES.get(run.classe_id, HABILIDADES["guerreiro"])
    return {"nome": String(base["nome"]), "dica": String(base["dica"]), "custo": custo_habilidade()}


func dano_base_jogador() -> float:
    var p: PlayerCharacter = run.player
    var base := 6.0
    match run.classe_id:
        "guerreiro":
            base = 6.0 + float(p.atributo_efetivo("FOR")) * 0.95
        "ladino":
            base = 6.0 + float(p.atributo_efetivo("AGI")) * 0.95
        "patrulheiro":
            base = 5.0 + float(p.atributo_efetivo("PER")) * 0.65 + float(p.atributo_efetivo("AGI")) * 0.20
        "sacerdote":
            base = 5.0 + float(p.atributo_efetivo("FOR")) * 0.55 + float(p.atributo_efetivo("INT")) * 0.50
    return base * p.multiplicador_dano_arma() * p.multiplicador_aptidao() * p.multiplicador_durabilidade_arma()


func _desgastar_equipamento(slot: String, minimo: int, maximo: int) -> void:
    if run == null or run.player == null or run.player.inventario == null:
        return
    var pontos := rng.randi_range(minimo, maximo)
    var res: Dictionary = run.player.inventario.desgastar_slot(slot, pontos)
    for aviso in res.get("avisos", []):
        registrar(String(aviso))
    if bool(res.get("pausar_auto", false)):
        pausar_auto_durabilidade = true
        motivo_durabilidade = "equipamento quebrou" if bool(res.get("quebrou", false)) else "durabilidade crítica (<5%)"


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
    elif e.variante == "wyvern_noturno":
        if asas_wyvern_ativas(e) > 0:
            chance -= e.esquiva
        elif tipo == "tronco" or tipo == "cabeca":
            chance += 12
    if modo == "guerreiro" and (tipo == "cabeca" or tipo == "braco"):
        chance += 35
    if p.tem_essencia("lobo_cinzento") and tipo != "tronco" and e.integridade_partes() < 0.99:
        chance += 10
    if p.bracos_intactos() == 0:
        chance -= 15
    elif p.bracos_intactos() == 1:
        chance -= 5
    if p.atributo_efetivo("PER") >= 7:
        chance += 3
    if p.tem_passiva("Mira de Fresta") and (tipo == "mao" or tipo == "cabeca" or modo == "patrulheiro"):
        chance += roundi(10.0 * EssenciaDB.extracao("arqueiro", p))
    var faixa_san: int = 0
    if p != null and p.eh_protagonista and run != null and run.survival != null:
        faixa_san = run.survival.faixa_sanidade()
    if faixa_san == 1 and (tipo == "cabeca" or tipo == "braco" or tipo == "mao"):
        chance -= 10
    elif faixa_san == 2:
        chance -= 20
    elif faixa_san >= 3:
        chance -= 30
    if modo == "patrulheiro":
        chance = 100
    return clampi(chance, 5, 100)


func atacar(indice: int, parte_id: String) -> Dictionary:
    var e := vivo(indice)
    var p: PlayerCharacter = run.player
    if e == null:
        return {"ok": false, "texto": "O alvo já está morto."}
    if not e.parte_viva(parte_id):
        return {"ok": false, "texto": "Essa parte já foi destruída."}
    if not pode_atacar_no_turno():
        return {"ok": false, "texto": "Limite de ataques do turno atingido (%d/%d)." % [ataques_restantes(), max_ataques_turno()]}
    if p.estamina_atual < CUSTO_ATAQUE:
        return {"ok": false, "texto": "Sem fôlego para atacar (%.0f de Estamina)." % CUSTO_ATAQUE}
    p.estamina_atual = maxf(0.0, p.estamina_atual - CUSTO_ATAQUE)
    _marcar_ataque_combatente(p)
    if run.survival.gastar_fome_acao_combate(p):
        registrar("Fome crítica (<20%): recuperação de Estamina caiu pela metade!")
    registrar("%s ataca %s." % [p.nome, String(e.parte(parte_id).get("nome", "o corpo"))])
    if p.bracos_intactos() == 0:
        return _resolver_golpe(e, parte_id, dano_chute(), "basico", 1.0, "Você chuta")
    var res_atk := _resolver_golpe(e, parte_id, dano_base_jogador(), "basico", 1.0, "Você golpeia")
    _desgastar_equipamento("mao_principal", 1, 2)
    return res_atk


func habilidade(indice: int, parte_id: String) -> Dictionary:
    var e := vivo(indice)
    var p: PlayerCharacter = run.player
    var custo := custo_habilidade()
    if run.classe_id == "sacerdote":
        if p.eh_sacerdote_corrompido():
            var custo_est := 16.0
            var custo_hp := 12.0
            if p.estamina_atual < custo_est:
                return {"ok": false, "texto": "Sem fôlego para a Prece Profana (16 de Estamina)."}
            if p.hp_atual <= custo_hp:
                return {"ok": false, "texto": "Vida insuficiente para sacrificar na Prece Profana (12 Vida)."}
            p.estamina_atual = maxf(0.0, p.estamina_atual - custo_est)
            p.hp_atual = maxf(1.0, p.hp_atual - custo_hp)
            agiu_no_turno[p.id] = true
            if run.survival.gastar_fome_acao_combate(p):
                registrar("Fome crítica (<20%): recuperação de Estamina caiu pela metade!")
            for m in party_vivos():
                var sm: SurvivalState = run.survival_de(m)
                if sm != null:
                    sm.sanidade = minf(100.0, sm.sanidade + 24.0)
                if m.ferimentos.has("sangramento"):
                    m.ferimentos.erase("sangramento")
                    m.estabilizar_trauma()
                    if run.expedition != null:
                        run.expedition.estancar_sangramento(m)
            var dano_sombrio := roundf(10.0 + float(p.atributo_efetivo("INT")) * 1.1)
            var matou_algum := false
            var ultimo_morto: Inimigo = null
            for alvo_e in vivos():
                var id_tr := alvo_e.id_tronco()
                var parte_tr: Dictionary = alvo_e.parte(id_tr)
                if not parte_tr.is_empty():
                    var def_pr := multiplicador_defesa_anatomica(alvo_e, id_tr)
                    var dano_tr := maxf(1.0, roundf(dano_sombrio * float(def_pr.get("mult", 1.0))))
                    parte_tr["hp"] = maxf(0.0, float(parte_tr.get("hp", 0.0)) - dano_tr)
                    alvo_e.partes[id_tr] = parte_tr
                    if float(parte_tr["hp"]) <= 0.0:
                        _matar(alvo_e, "prece profana")
                        matou_algum = true
                        ultimo_morto = alvo_e
            registrar("Prece Profana (-12 Vida): +24 Sanidade ao grupo e onda sombria (-%d nos inimigos)!" % roundi(dano_sombrio))
            return {"ok": true, "texto": "O sangue responde à prece profana.", "matou": matou_algum, "alvo": ultimo_morto}
        if p.estamina_atual < custo:
            return {"ok": false, "texto": "Sem fôlego para a prece (%.0f de Estamina)." % custo}
        p.estamina_atual = maxf(0.0, p.estamina_atual - custo)
        agiu_no_turno[p.id] = true
        if run.survival.gastar_fome_acao_combate(p):
            registrar("Fome crítica (<20%): recuperação de Estamina caiu pela metade!")
        for m in party_vivos():
            var sm: SurvivalState = run.survival_de(m)
            if sm != null:
                sm.sanidade = minf(100.0, sm.sanidade + 22.0)
            if m.ferimentos.has("sangramento"):
                m.ferimentos.erase("sangramento")
                m.estabilizar_trauma()
                if run.expedition != null:
                    run.expedition.estancar_sangramento(m)
        registrar("%s entoa Prece de Clareza: +22 Sanidade e sangramentos do grupo estancados." % p.nome)
        return {"ok": true, "texto": "A prece acalma o grupo.", "matou": false}
    if e == null:
        return {"ok": false, "texto": "Escolha um alvo para a habilidade."}
    if not e.parte_viva(parte_id):
        return {"ok": false, "texto": "Essa parte já foi destruída."}
    if not pode_atacar_no_turno():
        return {"ok": false, "texto": "Limite de ataques do turno atingido (%d/%d)." % [ataques_restantes(), max_ataques_turno()]}
    if p.bracos_intactos() == 0:
        return {"ok": false, "texto": "Sem braços, você não consegue usar a habilidade."}
    if p.estamina_atual < custo:
        return {"ok": false, "texto": "Sem fôlego para a habilidade (%.0f de Estamina)." % custo}
    p.estamina_atual = maxf(0.0, p.estamina_atual - custo)
    _marcar_ataque_combatente(p)
    if run.survival.gastar_fome_acao_combate(p):
        registrar("Fome crítica (<20%): recuperação de Estamina caiu pela metade!")
    var res_hab: Dictionary
    match run.classe_id:
        "guerreiro":
            registrar("Estocada Precisa!")
            res_hab = _resolver_golpe(e, parte_id, dano_base_jogador() * 1.15, "guerreiro", 1.0, "Você estoca")
            if bool(res_hab.get("acertou", false)) and e.vivo:
                e.precisao_reduzida = maxi(e.precisao_reduzida, 1)
                registrar("%s perde o equilíbrio sob a pressão do Guerreiro (-precisão 1t)." % e.nome)
            _desgastar_equipamento("mao_principal", 1, 2)
        "ladino":
            res_hab = _habilidade_ladino(e)
            _desgastar_equipamento("mao_principal", 1, 2)
        "patrulheiro":
            registrar("Tiro Certeiro!")
            res_hab = _resolver_golpe(e, parte_id, dano_base_jogador() * 1.20, "patrulheiro", 1.0, "Sua flecha crava")
            _desgastar_equipamento("mao_principal", 1, 2)
        _:
            res_hab = _resolver_golpe(e, parte_id, dano_base_jogador(), "basico", 1.0, "Você golpeia")
            _desgastar_equipamento("mao_principal", 1, 2)
    return res_hab


func _habilidade_ladino(e: Inimigo) -> Dictionary:
    registrar("Corte de Tendão!")
    var resultado_ataque := _resolver_golpe(e, e.id_pernas(), dano_base_jogador() * 1.35, "basico", 1.0, "Você rasga")
    if bool(resultado_ataque.get("acertou", false)) and e.vivo:
        e.sangramento_turnos = maxi(e.sangramento_turnos, 4)
        registrar("O tendão cede: %s sangra por 4 turnos." % e.nome)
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
    var def_anat := multiplicador_defesa_anatomica(e, parte_id)
    var mult_def_anat := float(def_anat.get("mult", 1.0))
    mult_alvo *= mult_def_anat
    if p.tem_passiva("Impacto Pesado") and (tipo == "braco" or tipo == "pernas" or tipo == "mao"):
        mult_alvo *= 1.0 + 0.30 * EssenciaDB.extracao("hobgoblin", p)
    if p.tem_essencia("predador_lunar") and e.sangramento_turnos > 0:
        mult_alvo *= 1.20
    if e.variante == "hobgoblin" and tipo == "braco" and run != null and run.possui_boato("hobgoblin_lendario"):
        mult_alvo *= 1.15
    elif e.variante == "cerbero" and tipo == "cabeca" and run != null and run.possui_boato("cerbero_cabecas"):
        mult_alvo *= 1.15
    var critico := false
    var crit_sang := p.critico_sangramento()
    var bonus_crit_raca := p.bonus_critico_racial()
    var bonus_crit_membro := p.bonus_critico_membros_essencia() if tipo != "tronco" else 0.0
    if crit_sang or bonus_crit_raca > 0.0 or bonus_crit_membro > 0.0 or (p.classe_id == "ladino" and tipo != "tronco"):
        var base_crit := bonus_crit_raca + bonus_crit_membro
        if crit_sang or (p.classe_id == "ladino" and tipo != "tronco"):
            base_crit += 0.15 + float(p.atributo_efetivo("AGI")) * 0.008
        if crit_sang and p.classe_id == "ladino" and tipo != "tronco":
            base_crit += 0.10
        var chance_crit := clampf(base_crit, 0.05, 0.70)
        if rng.randf() < chance_crit:
            critico = true
            mult_alvo *= 1.35
    var dano_extra_esp := p.dano_espiritual_essencia()
    var real := maxf(1.0, roundf((dano * fator * mult_alvo + dano_extra_esp) * rng.randf_range(0.94, 1.06)))
    parte["hp"] = maxf(0.0, float(parte.get("hp", 0.0)) - real)
    e.partes[parte_id] = parte
    var tag_def := ""
    if mult_def_anat < 0.99:
        tag_def = " [RESISTIDO -%d%%]" % roundi((1.0 - mult_def_anat) * 100.0)
    elif mult_def_anat > 1.01:
        tag_def = " [VULNERÁVEL +%d%%]" % roundi((mult_def_anat - 1.0) * 100.0)
    registrar("%s %s (-%d%s)%s." % [verbo, String(parte.get("nome", "o corpo")), roundi(real), " CRÍTICO" if critico else "", tag_def])
    if critico and crit_sang and e.vivo:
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
        if e.variante == "hobgoblin" and tipo == "braco":
            var br_rest := bracos_hobgoblin_ativos(e)
            if br_rest == 0:
                registrar("GUARDA QUEBRADA! O Tronco do Hobgoblin perdeu toda a armadura física!")
            else:
                registrar("A guarda do Hobgoblin cede (resistência do Tronco caiu para -25%).")
        elif e.variante == "wyvern_noturno" and (parte_id == "asa_esq" or parte_id == "asa_dir"):
            var asas_rest := asas_wyvern_ativas(e)
            if asas_rest == 0:
                registrar("WYVERN NO CHÃO! Ambas as asas mutiladas — mitigação de voo (-45%) removida!")
            else:
                registrar("Uma asa do Wyvern foi rasgada! Mutile a outra asa para derrubá-lo no chão.")
        elif e.variante == "espectro_bosque" and parte_id == "mascara":
            registrar("MÁSCARA QUEBRADA! O Espectro do Bosque perdeu a resistência física (-50%)!")
        elif e.variante == "cacador_sem_rosto" and parte_id == "braco_arco":
            registrar("Braço do arco mutilado! O Caçador Sem Rosto é forçado ao combate corpo a corpo.")
    var matou := false
    if cortou and e.variante == "cerbero":
        if tipo == "tronco":
            matou = true
            _matar(e, String(parte.get("nome", "corpo")))
        elif tipo == "cabeca":
            e.regeneracao[parte_id] = 2
            registrar("%s CORTADA — Regenera em 2t" % String(parte.get("nome", "Cabeça")))
            if cabecas_cerbero_ativas(e) == 0:
                registrar("COURAÇA ROMPIDA! Todas as 3 cabeças neutralizadas — o Corpo do Cérbero está VULNERÁVEL (+50% dano)!")
    elif cortou and e.variante == "wyvern_noturno":
        if tipo == "tronco":
            matou = true
            _matar(e, String(parte.get("nome", "Tronco")))
        elif tipo == "cabeca":
            registrar("Cabeça do Wyvern destruída! Mordida mutiladora e rugido de Sanidade neutralizados!")
    elif cortou and e.variante == "espectro_bosque" and parte_id == "mascara":
        # Quebrar a máscara expõe o espectro (não mata instantaneamente; mate o Vulto)
        pass
    elif cortou and (tipo == "cabeca" or tipo == "tronco"):
        matou = true
        _matar(e, String(parte.get("nome", "corpo")))
    return {"ok": true, "acertou": true, "dano": real, "critico": critico, "cortou": cortou, "matou": matou, "alvo": e, "texto": "Acertou"}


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
        return {"ok": false, "texto": "Sem fôlego para defender (%.0f de Estamina)." % CUSTO_DEFENDER}
    p.estamina_atual = maxf(0.0, p.estamina_atual - CUSTO_DEFENDER)
    defesa_ativa = true
    defesa_ativa_por_id[p.id] = true
    agiu_no_turno[p.id] = true
    _desgastar_equipamento("mao_secundaria", 1, 2)
    _desgastar_equipamento("armadura", 1, 2)
    if p.classe_id == "guerreiro" and party_vivos().size() > 1:
        registrar("%s ergue o escudo e protege o grupo (-60%% dano e atrai ataques)." % p.nome)
    else:
        registrar("%s se protege: -60%% de dano e bloqueia amputações neste turno." % p.nome)
    return {"ok": true, "texto": "Postura defensiva."}


func intimidar() -> Dictionary:
    var p: PlayerCharacter = run.player
    if p.estamina_atual < CUSTO_INTIMIDAR:
        return {"ok": false, "texto": "Sem fôlego para intimidar (%.0f de Estamina)." % CUSTO_INTIMIDAR}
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
    var custo := custo_fugir()
    if p.estamina_atual < custo:
        registrar("Sem fôlego para fugir (%.0f de Estamina)." % custo)
        return false
    var mult := p.multiplicador_fuga()
    if mult <= 0.0:
        registrar("Sem as duas pernas, a fuga é impossível.")
        return false
    p.estamina_atual = maxf(0.0, p.estamina_atual - custo)
    if run.survival.gastar_fome_acao_combate(p):
        registrar("Fome crítica (<20%): recuperação de Estamina caiu pela metade!")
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


const MAX_ACOES_OFENSIVAS_NPC := 2


func _ordem_iniciativa_aliados(grupo: Array[PlayerCharacter]) -> Array[int]:
    var indices: Array[int] = []
    for idx in grupo.size():
        var m: PlayerCharacter = grupo[idx]
        if m != null and m.esta_vivo() and not m.eh_protagonista:
            indices.append(idx)
    indices.sort_custom(func(a: int, b: int) -> bool:
        var pa: PlayerCharacter = grupo[a]
        var pb: PlayerCharacter = grupo[b]
        var score_a: float = float(pa.atributo_efetivo("AGI")) * 2.0 + float(pa.atributo_efetivo("PER")) * 0.5
        var score_b: float = float(pb.atributo_efetivo("AGI")) * 2.0 + float(pb.atributo_efetivo("PER")) * 0.5
        if not is_equal_approx(score_a, score_b):
            return score_a > score_b
        return a < b
    )
    return indices


func _escolher_alvo_tatico_npc(m: PlayerCharacter, modo: String) -> Dictionary:
    ## Seleciona inimigo + parte anatômica conforme o papel/classe do NPC.
    var melhor := {}
    var melhor_score := -99999.0
    var papel := m.classe_id if m != null else "guerreiro"
    for i in inimigos.size():
        var e: Inimigo = inimigos[i]
        if e == null or not e.vivo:
            continue
        var tem_tele := not e.telegrafo.is_empty()
        var eh_fragil_dist := e.variante in ["xama", "arqueiro", "cacador", "espectro", "goblin_xama", "goblin_arqueiro"]
        var pernas_caidas := e.pernas_cortadas() or e.imovel_turnos > 0
        var integ := e.integridade_partes()
        for chave in e.partes:
            var id_parte := String(chave)
            if not e.parte_viva(id_parte):
                continue
            var parte: Dictionary = e.partes[id_parte]
            var tipo := String(parte.get("tipo", "tronco"))
            var modo_hab := "patrulheiro" if papel == "patrulheiro" else ("guerreiro" if papel == "guerreiro" else "basico")
            var chance := chance_acerto(e, id_parte, modo_hab)
            var def_anat := multiplicador_defesa_anatomica(e, id_parte)
            var mult_def := float(def_anat.get("mult", 1.0))
            var score := float(chance) * 0.9 + (1.0 - integ) * 28.0
            if bool(parte.get("telegrafo", false)) or tem_tele:
                score += 24.0
            if mult_def < 0.99:
                score -= 28.0
            match papel:
                "guerreiro":
                    # Linha de frente: desarma braços de arma / garras e pressiona inimigos telegrafando
                    if tipo == "braco" or tipo == "mao":
                        score += 36.0
                    elif tipo == "tronco":
                        score += 22.0
                    if tem_tele:
                        score += 18.0
                "ladino":
                    # Assassino/controle: corta pernas primeiro para abrir cabeça letal!
                    if not pernas_caidas and tipo == "pernas":
                        score += 42.0
                    elif pernas_caidas and tipo == "cabeca":
                        score += 56.0
                    elif tipo == "tronco":
                        score += 16.0
                "patrulheiro":
                    # Atirador de precisão: prioriza alvos à distância/mágicos e pontos críticos (cabeça/asas/arcos)
                    if eh_fragil_dist:
                        score += 26.0
                    if tipo == "cabeca":
                        score += 38.0
                    elif id_parte.find("arco") >= 0 or id_parte.find("cajado") >= 0 or id_parte.find("asa") >= 0:
                        score += 34.0
                    elif tipo == "braco":
                        score += 20.0
                "sacerdote":
                    # Suporte tático: finaliza inimigos enfraquecidos no tronco ou desarma braços
                    if tipo == "tronco":
                        score += 24.0
                    elif tipo == "braco":
                        score += 18.0
            if modo == "auto_defensivo" and (tipo == "braco" or tipo == "mao"):
                score += 14.0
            if score > melhor_score:
                melhor_score = score
                melhor = {"indice": i, "parte": id_parte, "tipo": tipo, "chance": chance}
    return melhor


func executar_turno_auto_aliados() -> Array[Inimigo]:
    ## Executa autonomamente o turno de TODOS os NPCs aliados vivos em ordem de iniciativa,
    ## respeitando máximo de 2 ações ofensivas por turno, estamina e papel tático.
    var abatidos: Array[Inimigo] = []
    if run == null or run.expedition == null or vivos().is_empty():
        return abatidos
    var grupo: Array[PlayerCharacter] = run.party()
    var ordem_iniciativa := _ordem_iniciativa_aliados(grupo)
    for idx in ordem_iniciativa:
        if vivos().is_empty():
            break
        var m: PlayerCharacter = grupo[idx]
        if m == null or not m.esta_vivo() or m.eh_protagonista:
            continue
        if bool(agiu_no_turno.get(m.id, false)):
            continue
        var modo: String = run.expedition.modo_auto(m)
        _selecionar_combatente_ia(idx)

        # 1. Autopreservação autônoma (NPC gerencia próprios recursos sem acesso do jogador)
        if m.hp_atual <= m.hp_maximo() * 0.35 and m.pocoes > 0:
            m.pocoes -= 1
            var cura_auto := roundf(m.hp_maximo() * 0.40)
            m.hp_atual = minf(m.hp_maximo(), m.hp_atual + cura_auto)
            registrar("[IA · %s] %s bebe uma poção própria (+%d Vida)." % [m.classe_base, m.nome, roundi(cura_auto)])

        var limite_ofensivo := mini(MAX_ACOES_OFENSIVAS_NPC, m.get_max_ataques_turno())
        var acoes_ofensivas := 0
        var usou_habilidade := false

        # 2. Ação prioritária de Suporte (Sacerdote ou postura Suporte)
        if m.classe_id == "sacerdote" or modo == "auto_suporte":
            var precisa_suporte := false
            var mais_ferido: PlayerCharacter = null
            var pior_ratio := 1.0
            for ali in party_vivos():
                var ratio := ali.hp_atual / maxf(1.0, ali.hp_maximo())
                if ratio < pior_ratio:
                    pior_ratio = ratio
                    mais_ferido = ali
                if ali.ferimentos.has("sangramento") or ratio < 0.65:
                    precisa_suporte = true
                elif ali.eh_protagonista:
                    var sa_p: SurvivalState = run.survival_de(ali)
                    if sa_p != null and sa_p.sanidade < 65.0:
                        precisa_suporte = true
            if m.classe_id == "sacerdote" and precisa_suporte and m.estamina_atual >= custo_habilidade():
                var rh := habilidade(0, "")
                usou_habilidade = true
                if mais_ferido != null and mais_ferido.esta_vivo() and mais_ferido.hp_atual < mais_ferido.hp_maximo():
                    var cura_prece := roundf(10.0 + float(m.atributo_efetivo("INT")) * 1.4)
                    mais_ferido.hp_atual = minf(mais_ferido.hp_maximo(), mais_ferido.hp_atual + cura_prece)
                    registrar("[IA · Sacerdote] %s restaura +%d Vida de %s." % [m.nome, roundi(cura_prece), mais_ferido.nome])
                if bool(rh.get("matou", false)) and rh.get("alvo") != null:
                    abatidos.append(rh.get("alvo"))

        # 3. Ações ofensivas táticas (estritamente limitadas a MAX_ACOES_OFENSIVAS_NPC = 2 por turno)
        var max_ofensivo_turno := 1 if (modo == "auto_defensivo" and m.hp_atual < m.hp_maximo() * 0.60) else limite_ofensivo
        while acoes_ofensivas < max_ofensivo_turno and pode_atacar_no_turno() and not vivos().is_empty():
            var esc := _escolher_alvo_tatico_npc(m, modo)
            if esc.is_empty():
                break
            var ind_t := int(esc["indice"])
            var parte_t := String(esc["parte"])
            var tipo_t := String(esc.get("tipo", "tronco"))
            var querer_hab := (not usou_habilidade and m.classe_id != "sacerdote" and m.estamina_atual >= custo_habilidade() and (
                (m.classe_id == "guerreiro" and (tipo_t == "braco" or tipo_t == "cabeca"))
                or (m.classe_id == "ladino" and tipo_t == "pernas")
                or (m.classe_id == "patrulheiro" and (tipo_t == "cabeca" or tipo_t == "braco" or tipo_t == "mao"))
            ))
            var res_acao: Dictionary
            if querer_hab:
                usou_habilidade = true
                res_acao = habilidade(ind_t, parte_t)
            elif m.estamina_atual >= CUSTO_ATAQUE:
                res_acao = atacar(ind_t, parte_t)
            else:
                break
            if not bool(res_acao.get("ok", false)):
                break
            acoes_ofensivas += 1
            if bool(res_acao.get("matou", false)) and res_acao.get("alvo") != null:
                abatidos.append(res_acao.get("alvo"))

        # 4. Postura defensiva autônoma para Tanque / baixo HP / fim de estamina
        if not vivos().is_empty() and (modo == "auto_defensivo" or m.hp_atual < m.hp_maximo() * 0.45) and m.estamina_atual >= CUSTO_DEFENDER:
            defender()
        agiu_no_turno[m.id] = true

    # Restaura sempre o foco ativo para o protagonista
    selecionar_combatente(0)
    return abatidos


func encerrar_turno() -> void:
    turno_jogador = false
    if rede_turnos > 0:
        rede_turnos -= 1
    registrar("Turno dos inimigos...")


func iniciar_turno_jogador(primeiro := false) -> void:
    turno_jogador = true
    defesa_ativa = false
    ataques_usados = 0
    ataques_usados_por_id.clear()
    defesa_ativa_por_id.clear()
    agiu_no_turno.clear()
    pausar_auto_panico = false
    if not primeiro:
        turno += 1

    var ganho_prot := 0.0
    var membros := party_vivos()
    for m in membros:
        var surv_m: SurvivalState = run.survival_de(m) if run.expedition != null else run.survival
        var eh_prot := m.eh_protagonista
        if eh_prot and surv_m != null and surv_m.gastar_fome_rodada_combate(m):
            registrar("%s: fome crítica (<20%%) reduziu recuperação de Estamina pela metade!" % m.nome)
        var ganho := 16.0 + float(m.atributo_efetivo("VIT"))
        if eh_prot and surv_m != null and surv_m.fome < 20.0:
            ganho *= 0.5
        m.estamina_atual = minf(m.estamina_maxima(), m.estamina_atual + ganho)
        if eh_prot or ganho_prot <= 0.0:
            ganho_prot = ganho
        # NPCs aliados são imunes a debuffs de fome, sono/cansaço e paranoia/sanidade
        if eh_prot:
            var faixa_san: int = surv_m.faixa_sanidade() if surv_m != null else 0
            if not primeiro:
                if faixa_san >= 3:
                    var res_colapso := m.adicionar_corrupcao_fe(5)
                    for msg in res_colapso.get("mensagens", []):
                        registrar(String(msg))
                elif surv_m != null and surv_m.sanidade < 15.0:
                    var res_corr := m.adicionar_corrupcao_fe(2)
                    for msg in res_corr.get("mensagens", []):
                        registrar(String(msg))
            if faixa_san >= 2 and not m.imune_panico() and rng.randf() < 0.15:
                ataques_usados_por_id[m.id] = int(ataques_usados_por_id.get(m.id, 0)) + 1
                pausar_auto_panico = true
                registrar("Pânico! %s hesita (-1 ataque neste turno)." % m.nome)
            if m.trauma_mutilacao and not m.imune_panico() and surv_m != null:
                var dreno_choque := 0.12 * float(surv_m.multiplicador) * 2.5
                surv_m.sanidade = maxf(0.0, surv_m.sanidade - dreno_choque)
                registrar("O choque da mutilação corrói %s (-%.1f Sanidade)." % [m.nome, dreno_choque])
        if m.ferimentos.has("sangramento"):
            var dano := 5.0 if m.sangramento_grave else 3.0
            m.hp_atual = maxf(0.0, m.hp_atual - dano)
            var restantes := int(m.ferimentos.get("sangramento", 0)) - 1
            if restantes <= 0:
                m.ferimentos.erase("sangramento")
                m.estabilizar_trauma()
                if run.expedition != null:
                    run.expedition.estancar_sangramento(m)
                registrar("O sangramento de %s estancou." % m.nome)
            else:
                m.ferimentos["sangramento"] = restantes
                if run.expedition != null:
                    run.expedition.sangramento_por_id[m.id] = restantes
                registrar("Sangramento (%s): -%d Vida." % [m.nome, roundi(dano)])
        if m.hp_atual <= 0.0:
            _registrar_morte_combatente(m, "sangramento em combate")

    if jogador_morto():
        resultado = "morte"
        registrar("A escuridão o envolve...")
        return
    selecionar_combatente(0)
    registrar("Seu turno. +%d Estamina." % roundi(ganho_prot))


func _registrar_morte_combatente(m: PlayerCharacter, causa: String) -> void:
    if m == null:
        return
    m.hp_atual = 0.0
    m.em_combate = false
    if run != null and run.expedition != null:
        run.registrar_morte_integrante(m, causa)
    registrar("%s TOMBOU EM COMBATE!" % m.nome.to_upper())


func _escolher_alvo_aliado() -> PlayerCharacter:
    var candidatos := party_vivos()
    if candidatos.is_empty():
        return run.player
    if candidatos.size() == 1:
        return candidatos[0]
    var tanques_guarda: Array[PlayerCharacter] = []
    var tanques: Array[PlayerCharacter] = []
    for m in candidatos:
        if m.classe_id == "guerreiro":
            tanques.append(m)
            if bool(defesa_ativa_por_id.get(m.id, false)):
                tanques_guarda.append(m)
    if not tanques_guarda.is_empty() and rng.randf() < 0.80:
        return tanques_guarda[rng.randi_range(0, tanques_guarda.size() - 1)]
    if not tanques.is_empty() and rng.randf() < 0.48:
        return tanques[rng.randi_range(0, tanques.size() - 1)]
    return candidatos[rng.randi_range(0, candidatos.size() - 1)]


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
        if e.variante == "wyvern_noturno":
            for acao_wyv in _acoes_wyvern(e):
                acoes.append(acao_wyv)
            if jogador_morto():
                break
            continue
        if e.variante == "predador_lunar":
            for acao_pl in _acoes_predador_lunar(e):
                acoes.append(acao_pl)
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
        "lobo_cinzento":
            if not e.parte_cortada("presas"):
                return {"tipo": "ataque", "e": e, "dano": roundf(e.dano_efetivo() * 1.05 * multiplicador_cerco()), "ferimento": "sangramento", "chance_ferimento": 0.52, "alvo_parte": "perna_esq", "texto": "%s avança veloz mirando as pernas!" % e.nome}
            return {"tipo": "ataque", "e": e, "dano": roundf(e.dano_efetivo() * 0.55 * multiplicador_cerco()), "texto": "%s tenta derrubar com as patas." % e.nome}
        "javali_espinhos":
            if not e.parte_cortada("presas") and rng.randf() < 0.45 and _escolher_membro_intacto() != "":
                return _telegrafo_mutilacao(e, "presas", 1.55, "O Javali de Espinhos prepara uma investida em linha")
            return {"tipo": "ataque", "e": e, "dano": roundf(e.dano_efetivo() * 1.15 * multiplicador_cerco()), "ferimento": "fratura", "chance_ferimento": 0.32, "texto": "%s investe com espinhos rígidos!" % e.nome}
        "ente_jovem":
            if not e.parte_cortada("pernas") and rede_turnos <= 0 and rng.randf() < 0.48:
                return {"tipo": "rede", "e": e, "turnos": 2, "texto": "%s faz raízes brotarem do solo prendendo suas pernas (2 turnos)!" % e.nome}
            return {"tipo": "ataque", "e": e, "dano": roundf(e.dano_efetivo() * 1.05 * multiplicador_cerco()), "ferimento": "fratura", "chance_ferimento": 0.25, "texto": "%s golpeia com galhos pesados!" % e.nome}
        "espectro_bosque":
            if rng.randf() < 0.58:
                return {"tipo": "olhar_abissal", "e": e, "sanidade": 13.0, "tocha": 12.0, "texto": "%s sopra um lamento gélido (-13 Sanidade, tocha -12%%)!" % e.nome}
            return {"tipo": "maldicao", "e": e, "dano": roundf(e.dano_efetivo() * 0.85 * multiplicador_cerco()), "sanidade": 9.0, "texto": "%s toca sua mente com mãos espectrais (-Sanidade)!" % e.nome}
        "cacador_sem_rosto":
            if not e.parte_cortada("braco_arco"):
                if rng.randf() < 0.35 and rede_turnos <= 0:
                    return {"tipo": "rede", "e": e, "turnos": 2, "texto": "%s dispara um laço de caça prendendo seus passos!" % e.nome}
                return {"tipo": "ataque", "e": e, "dano": roundf(e.dano_efetivo() * 1.20 * multiplicador_cerco()), "ferimento": "sangramento", "chance_ferimento": 0.50, "distancia": true, "texto": "%s dispara uma flecha precisa das sombras!" % e.nome}
            if not e.parte_cortada("braco_lamina"):
                return {"tipo": "ataque", "e": e, "dano": roundf(e.dano_efetivo() * 0.92 * multiplicador_cerco()), "ferimento": "sangramento", "chance_ferimento": 0.35, "texto": "%s avança em corpo a corpo com a lâmina curta!" % e.nome}
            return {"tipo": "ataque", "e": e, "dano": roundf(e.dano_efetivo() * 0.50 * multiplicador_cerco()), "texto": "%s investe sem armas." % e.nome}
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


func _sortear_parte_anatomica_viva(p: PlayerCharacter) -> String:
    var candidatas: Array[String] = ["cabeca", "tronco"]
    if p != null:
        for mid in ["braco_esq", "braco_dir", "perna_esq", "perna_dir"]:
            if p.membro_intacto(mid):
                candidatas.append(mid)
    return candidatas[rng.randi_range(0, candidatas.size() - 1)]


func aplicar_acao_inimiga(acao: Dictionary) -> Dictionary:
    var tipo := String(acao.get("tipo", ""))
    var e: Inimigo = acao.get("e")
    var p: PlayerCharacter = _escolher_alvo_aliado()
    var surv_p: SurvivalState = run.survival_de(p) if (run != null and run.expedition != null) else run.survival
    var def_p: bool = bool(defesa_ativa_por_id.get(p.id, defesa_ativa)) if p != null else defesa_ativa
    var mult_tanque: float = 0.80 if (p != null and p.classe_id == "guerreiro") else 1.0
    var mult_def: float = (0.30 if (p != null and p.classe_id == "guerreiro") else 0.40) if def_p else 1.0
    var info := {"matou": false, "dano": 0.0, "sanidade": 0.0, "amputou": "", "alvo_aliado": p.nome if p != null else "", "texto": String(acao.get("texto", ""))}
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
            if p != null and p.imune_enraizamento():
                registrar("%s (Raízes da Clareira) resiste ao enraizamento!" % p.nome)
            else:
                rede_turnos = maxi(rede_turnos, int(acao.get("turnos", 2)))
        "ritual":
            var san := float(acao.get("sanidade", 18.0))
            if p != null and p.eh_protagonista and surv_p != null:
                surv_p.sanidade = maxf(0.0, surv_p.sanidade - san)
                info["sanidade"] = san
        "maldicao":
            var dano_m := float(acao.get("dano", 0.0)) * mult_tanque * mult_def
            var real_m := roundf(dano_m)
            p.hp_atual = maxf(0.0, p.hp_atual - real_m)
            if real_m > 0.0:
                p.registrar_dano_membro("cabeca", real_m / maxf(1.0, p.hp_maximo()) * 1.25)
            var san_m := float(acao.get("sanidade", 0.0))
            if p != null and p.eh_protagonista and surv_p != null:
                surv_p.sanidade = maxf(0.0, surv_p.sanidade - san_m)
                info["sanidade"] = san_m
            info["dano"] = real_m
        "mutilacao":
            if p != null and p.chance_esquiva_racial() > 0.0 and rng.randf() < p.chance_esquiva_racial():
                registrar("%s (Elfo das Cinzas) esquiva agilmente do golpe mutilador!" % p.nome)
                return info
            var dano := float(acao.get("dano", 0.0)) * p.multiplicador_reducao_armadura() * mult_tanque * mult_def
            var real_mut := roundf(dano)
            p.hp_atual = maxf(0.0, p.hp_atual - real_mut)
            info["dano"] = real_mut
            _desgastar_equipamento("armadura", 1, 3)
            _desgastar_equipamento("mao_secundaria", 1, 2)
            if bool(acao.get("defendido", false)) or def_p:
                p.registrar_dano_membro("braco_esq", real_mut / maxf(1.0, p.hp_maximo()) * 1.15)
                registrar("%s bloqueia a mutilação com a guarda erguida!" % p.nome)
            elif p.resistencia_mutilacao_racial() > 0.0 and rng.randf() < p.resistencia_mutilacao_racial():
                p.registrar_dano_membro("tronco", real_mut / maxf(1.0, p.hp_maximo()) * 0.9)
                registrar("%s (Anão) resiste à mutilação com constituição pétrea!" % p.nome)
            else:
                var membro := String(acao.get("amputar", ""))
                if membro != "" and p.membro_intacto(membro):
                    if p.amputar_membro(membro):
                        if run.expedition != null:
                            run.expedition.registrar_amputacao(p, membro)
                            run.expedition.registrar_sangramento(p, 12, true)
                        info["amputou"] = membro
                        if p.eh_protagonista and surv_p != null:
                            surv_p.sanidade = maxf(0.0, surv_p.sanidade - 25.0)
                            info["sanidade"] = 25.0
                            registrar("%s PERDEU O %s! -25 Sanidade. O choque toma conta." % [p.nome.to_upper(), String(PlayerCharacter.NOMES_MEMBROS.get(membro, "membro")).to_upper()])
                        else:
                            registrar("%s PERDEU O %s!" % [p.nome.to_upper(), String(PlayerCharacter.NOMES_MEMBROS.get(membro, "membro")).to_upper()])
        "aura_pavor":
            if p == null or not p.eh_protagonista:
                info["texto"] = "Aura de Pavor: %s mantém a compostura (imune a paranoia)." % (p.nome if p != null else "Aliado")
            elif p.imune_panico():
                info["texto"] = "Aura de Pavor: a Essência do Cérbero repele o pânico!"
            else:
                var san_aura := float(acao.get("sanidade", 6.0))
                if surv_p != null:
                    surv_p.sanidade = maxf(0.0, surv_p.sanidade - san_aura)
                p.panico_party_aura = true
                info["sanidade"] = san_aura
        "veneno":
            if p != null and p.imune_veneno():
                var dano_v_im := roundf(float(acao.get("dano", 0.0)) * 0.50 * p.multiplicador_reducao_armadura() * mult_tanque * mult_def)
                p.hp_atual = maxf(0.0, p.hp_atual - dano_v_im)
                info["dano"] = dano_v_im
                registrar("%s (Sangue do Wyvern) é imune ao veneno! (-%d físico)" % [p.nome, roundi(dano_v_im)])
            elif e != null and e.precisao_reduzida > 0 and rng.randf() < 0.35:
                registrar("%s erra a investida (precisão reduzida)!" % e.nome)
            else:
                var dano_v := float(acao.get("dano", 0.0)) * p.multiplicador_reducao_armadura() * mult_tanque * mult_def
                var real_v := roundf(dano_v)
                p.hp_atual = maxf(0.0, p.hp_atual - real_v)
                p.estamina_atual = maxf(0.0, p.estamina_atual - 6.0)
                var parte_v := _sortear_parte_anatomica_viva(p)
                p.registrar_dano_membro(parte_v, real_v / maxf(1.0, p.hp_maximo()) * 1.35, "infeccao", 0)
                _desgastar_equipamento("armadura", 1, 2)
                info["dano"] = real_v
        "olhar_abissal":
            var san_o := float(acao.get("sanidade", 15.0)) * (p.resistencia_sanidade_essencia() if p != null else 1.0)
            if surv_p != null:
                if p != null and p.eh_protagonista:
                    surv_p.sanidade = maxf(0.0, surv_p.sanidade - san_o)
                    info["sanidade"] = san_o
                run.sincronizar_tocha_grupo(maxf(0.0, surv_p.tocha - float(acao.get("tocha", 12.0))))
            var dano_o := roundf(float(acao.get("dano", 0.0)) * p.multiplicador_reducao_armadura() * mult_tanque * mult_def)
            if dano_o > 0.0 and p != null:
                p.hp_atual = maxf(0.0, p.hp_atual - dano_o)
                info["dano"] = dano_o
        "ataque":
            if p != null and p.chance_esquiva_racial() > 0.0 and rng.randf() < p.chance_esquiva_racial():
                registrar("%s (Elfo das Cinzas) esquiva do ataque!" % p.nome)
            elif e != null and e.precisao_reduzida > 0 and rng.randf() < 0.35:
                registrar("%s erra o golpe (precisão reduzida)!" % e.nome)
            else:
                var parte_hit := String(acao.get("alvo_parte", ""))
                if parte_hit == "" or (p != null and not p.membro_intacto(parte_hit)):
                    parte_hit = _sortear_parte_anatomica_viva(p)
                var mult_tronco_ess := (1.0 - p.mitigacao_tronco_essencia()) if (p != null and parte_hit == "tronco") else 1.0
                var dano_a := float(acao.get("dano", 0.0)) * p.multiplicador_reducao_armadura() * mult_tanque * mult_def * mult_tronco_ess
                var real := roundf(dano_a * rng.randf_range(0.92, 1.08))
                p.hp_atual = maxf(0.0, p.hp_atual - real)
                _desgastar_equipamento("armadura", 1, 3)
                _desgastar_equipamento("mao_secundaria", 1, 2)
                info["dano"] = real
                # Reflexo corpo a corpo (Essência Couraça de Espinhos)
                if p != null and e != null and e.vivo and not bool(acao.get("distancia", false)) and p.reflexo_corpo_a_corpo() > 0.0 and real > 0.0:
                    var ref_dano := maxf(1.0, roundf(real * p.reflexo_corpo_a_corpo()))
                    var tr_id := e.id_tronco()
                    var tr_p: Dictionary = e.parte(tr_id)
                    if not tr_p.is_empty():
                        tr_p["hp"] = maxf(0.0, float(tr_p.get("hp", 0.0)) - ref_dano)
                        e.partes[tr_id] = tr_p
                        if float(tr_p["hp"]) <= 0.0:
                            _matar(e, "Couraça de Espinhos")
                            info["matou"] = true
                    registrar("Couraça de Espinhos reflete -%d em %s!" % [roundi(ref_dano), e.nome])
                var ferimento := String(acao.get("ferimento", ""))
                var aplicou_fer := ""
                var chance_f := float(acao.get("chance_ferimento", 0.0))
                if ferimento == "sangramento" and p != null:
                    chance_f = maxf(0.0, chance_f - p.resistencia_sangramento_essencia())
                if ferimento != "" and not def_p and rng.randf() < chance_f:
                    if ferimento == "sangramento" and p.resistencia_mutilacao_racial() > 0.0 and rng.randf() < p.resistencia_mutilacao_racial():
                        registrar("%s (Anão) resistiu ao sangramento!" % p.nome)
                    else:
                        aplicou_fer = ferimento
                        if ferimento == "sangramento" and run.expedition != null:
                            run.expedition.registrar_sangramento(p, 4, bool(acao.get("grave", false)))
                        info["ferimento"] = ferimento
                p.registrar_dano_membro(parte_hit, real / maxf(1.0, p.hp_maximo()) * 1.45, aplicou_fer, 4)
    if p != null and p.hp_atual <= 0.0:
        var causa_m := "abatido por %s" % (e.nome if e != null else "inimigo")
        _registrar_morte_combatente(p, causa_m)
        if jogador_morto():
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

# ---------------------------------------------------------------- Defesa Anatômica (Hobgoblin & Cérberus)

func bracos_hobgoblin_ativos(e: Inimigo) -> int:
    if e == null or e.variante != "hobgoblin":
        return 0
    var ativos := 0
    if e.parte_viva("braco_clava"):
        ativos += 1
    if e.parte_viva("braco_escudo"):
        ativos += 1
    return ativos


func cabecas_cerbero_ativas(e: Inimigo) -> int:
    if e == null or e.variante != "cerbero":
        return 0
    var ativas := 0
    for id in CerberoDB.CABECAS:
        if e.parte_viva(id):
            ativas += 1
    return ativas


func multiplicador_defesa_anatomica(e: Inimigo, parte_id: String) -> Dictionary:
    if e == null:
        return {"mult": 1.0, "tag": "", "dica": ""}
    if e.variante == "hobgoblin" and parte_id == "tronco":
        var br := bracos_hobgoblin_ativos(e)
        if br >= 2:
            return {
                "mult": 0.50,
                "tag": "[-50%]",
                "dica": "Armadura de Guarda (-50% dano): corte os braços para romper a proteção do Tronco.",
            }
        if br == 1:
            return {
                "mult": 0.75,
                "tag": "[-25%]",
                "dica": "Guarda Parcial (-25% dano): corte o braço restante para expor o Tronco.",
            }
        return {
            "mult": 1.0,
            "tag": "",
            "dica": "Tronco exposto (sem braços intactos — dano físico integral).",
        }
    if e.variante == "cerbero" and parte_id == "corpo":
        var cab := cabecas_cerbero_ativas(e)
        if cab > 0:
            return {
                "mult": 0.50,
                "tag": "[-50%]",
                "dica": "Couraça das 3 Cabeças (-50%% dano · %d/3 cabeças ativas): neutralize todas as 3 cabeças ao mesmo tempo!" % cab,
            }
        return {
            "mult": 1.50,
            "tag": "[+50%]",
            "dica": "VULNERÁVEL (+50% dano)! Todas as 3 cabeças neutralizadas — ataque o Corpo agora!",
        }
    if e.variante == "wyvern_noturno" and parte_id == "tronco":
        var asas := asas_wyvern_ativas(e)
        if asas > 0:
            return {
                "mult": 0.55,
                "tag": "[-45%]",
                "dica": "Voo Noturno (-45%% dano · %d/2 asas ativas): mutile as duas asas para derrubar o Wyvern!" % asas,
            }
        return {
            "mult": 1.0,
            "tag": "",
            "dica": "NO CHÃO! Asas mutiladas — mitigação de voo removida (dano integral no Tronco).",
        }
    if e.variante == "espectro_bosque" and parte_id != "mascara":
        if e.parte_viva("mascara"):
            return {
                "mult": 0.50,
                "tag": "[-50%]",
                "dica": "Véu da Máscara (-50% dano físico): quebre a Máscara primeiro!",
            }
        return {
            "mult": 1.0,
            "tag": "",
            "dica": "Máscara quebrada — vulnerável a ataques físicos.",
        }
    return {"mult": 1.0, "tag": "", "dica": ""}


func asas_wyvern_ativas(e: Inimigo) -> int:
    if e == null or e.variante != "wyvern_noturno":
        return 0
    var total := 0
    if e.parte_viva("asa_esq"):
        total += 1
    if e.parte_viva("asa_dir"):
        total += 1
    return total


func _acoes_predador_lunar(e: Inimigo) -> Array[Dictionary]:
    var acoes: Array[Dictionary] = []
    # Regenera à noite na Floresta Sombria
    if run != null and run.clock != null and run.eh_noite_floresta():
        var tr: Dictionary = e.parte("tronco")
        if not tr.is_empty():
            var max_hp := float(tr.get("hp_max", e.hp_maximo))
            tr["hp"] = minf(max_hp, float(tr.get("hp", 0.0)) + 8.0)
            e.partes["tronco"] = tr
            registrar("Sob a lua, %s regenera +8 Vida!" % e.nome)
    # 2 ações rápidas por turno com sangramento grave
    var mult_g := 1.0 if not e.parte_cortada("garras") else 0.55
    acoes.append({
        "tipo": "ataque",
        "e": e,
        "dano": roundf(e.dano_efetivo() * 0.90 * mult_g * multiplicador_cerco()),
        "ferimento": "sangramento",
        "chance_ferimento": 0.60,
        "grave": true,
        "texto": "%s rasga com a primeira investida lunar!" % e.nome,
    })
    if not e.parte_cortada("pernas"):
        acoes.append({
            "tipo": "ataque",
            "e": e,
            "dano": roundf(e.dano_efetivo() * 0.85 * mult_g * multiplicador_cerco()),
            "ferimento": "sangramento",
            "chance_ferimento": 0.55,
            "grave": true,
            "texto": "%s emenda um segundo golpe feroz (2ª ação)!" % e.nome,
        })
    return acoes


func _telegrafo_wyvern(e: Inimigo) -> Dictionary:
    var membro := _escolher_membro_intacto()
    var parte := e.parte("cabeca")
    e.telegrafo = {
        "tipo": "mutilacao",
        "parte": "cabeca",
        "membro": membro,
        "dano": roundf(e.dano_efetivo() * 1.85),
        "texto_final": "As mandíbulas do Wyvern Noturno fecham com brutalidade!",
    }
    if not parte.is_empty():
        parte["telegrafo"] = true
        e.partes["cabeca"] = parte
    return {
        "tipo": "telegrafo_mutilacao",
        "e": e,
        "texto": "O Wyvern Noturno abre a mandíbula mirando seu %s!" % String(PlayerCharacter.NOMES_MEMBROS.get(membro, "corpo")).to_lower(),
        "parte": "cabeca",
    }


func _acoes_wyvern(e: Inimigo) -> Array[Dictionary]:
    var acoes: Array[Dictionary] = []
    # Cabeça: mordida mutiladora telegrafada ou rugido de Sanidade
    if not e.telegrafo.is_empty():
        acoes.append(_resolver_telegrafo(e))
    elif e.parte_viva("cabeca"):
        if _escolher_membro_intacto() != "" and rng.randf() < 0.48:
            acoes.append(_telegrafo_wyvern(e))
        else:
            acoes.append({
                "tipo": "olhar_abissal",
                "e": e,
                "sanidade": 14.0,
                "tocha": 6.0,
                "dano": roundf(e.dano_efetivo() * 0.45),
                "texto": "O Wyvern Noturno solta um rugido ensurdecedor (-14 Sanidade)!",
            })
    # Asas: rajada de vento que drena a Tocha enquanto puder voar
    if asas_wyvern_ativas(e) > 0:
        acoes.append({
            "tipo": "olhar_abissal",
            "e": e,
            "sanidade": 4.0,
            "tocha": 15.0,
            "dano": roundf(e.dano_efetivo() * 0.55),
            "texto": "Rajada de Asas do Wyvern varre a clareira (tocha -15%)!",
        })
    # Cauda Venenosa: chicotada venenosa (alcance 2 células)
    if e.parte_viva("cauda"):
        acoes.append({
            "tipo": "veneno",
            "e": e,
            "dano": roundf(e.dano_efetivo() * 0.95 * multiplicador_cerco()),
            "texto": "A Cauda Venenosa do Wyvern chicoteia e injeta toxina!",
        })
    # Fallback se todas as extremidades foram mutiladas
    if acoes.is_empty():
        acoes.append({
            "tipo": "ataque",
            "e": e,
            "dano": roundf(e.dano_efetivo() * 0.80),
            "texto": "O Wyvern ferido investe desesperadamente com o tronco!",
        })
    return acoes


func corpo_vulneravel(e: Inimigo) -> bool:
    if e == null or e.variante != "cerbero":
        return false
    return cabecas_cerbero_ativas(e) == 0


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
    if not pode_atacar_no_turno():
        return {"ok": false, "texto": "Limite de ataques do turno atingido (%d/%d)." % [ataques_restantes(), max_ataques_turno()]}
    var custo := float(dados.get("custo", 16.0))
    if p.estamina_atual < custo:
        return {"ok": false, "texto": "Sem fôlego para %s (%.0f de Estamina)." % [String(dados.get("nome", "")), custo]}
    var extracao := EssenciaDB.extracao(ess_id, p)
    var e := vivo(indice)
    var hab_id := String(dados.get("id", ""))
    p.estamina_atual = maxf(0.0, p.estamina_atual - custo)
    _marcar_ataque_combatente(p)
    if run.survival.gastar_fome_acao_combate(p):
        registrar("Fome crítica (<20%): recuperação de Estamina caiu pela metade!")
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
            if e.vivo and bool(res2.get("acertou", false)):
                var parte: Dictionary = e.parte(parte_alvo)
                var tipo_parte := String(parte.get("tipo", ""))
                var eh_membro := tipo_parte == "braco" or tipo_parte == "mao" or tipo_parte == "pernas"
                if eh_membro and not parte.is_empty() and e.parte_viva(parte_alvo) and rng.randf() < 0.55 * extracao:
                    parte["hp"] = 0.0
                    parte["viva"] = false
                    parte["telegrafo"] = false
                    e.partes[parte_alvo] = parte
                    res2["cortou"] = true
                    registrar("%s ARRANCADO pela mordida!" % String(parte.get("nome", "Membro")).to_upper())
                    if e.telegrafo.get("parte", "") == parte_alvo:
                        e.telegrafo.clear()
                elif not eh_membro and rng.randf() < 0.55 * extracao:
                    e.sangramento_turnos = maxi(e.sangramento_turnos, 3)
                    registrar("A mordida rasga fundo: %s sangra por 3 turnos!" % e.nome)
            return res2
    return {"ok": false, "texto": "Habilidade desconhecida."}

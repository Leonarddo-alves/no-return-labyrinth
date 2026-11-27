class_name SurvivalState
extends RefCounted
## Sobrevivência: fome, cansaço, combustível da tocha e sanidade.
## Todas as taxas por turno são escaladas pelo multiplicador da dificuldade.

const FOME_POR_TURNO := 0.15
const CANSACO_POR_TURNO := 1.2
const CANSACO_PASSO_EXTRA := 0.7
const TOCHA_POR_TURNO := 0.9
const SANIDADE_POR_TURNO := 0.12
const SANIDADE_BREU_MULT := 3.0

const LIMIAR_FOME_CRITICA := 20.0
const DANO_FOME_CRITICA := 2.0
const LIMIAR_EXAUSTAO := 85.0

const RECUPERACAO_ESTAMINA := 8.0
const DESCANSO_TURNOS := 20
const DESCANSO_REDUCAO_CANSACO := 45.0
const DESMAIO_TURNOS := 3
const DESMAIO_REDUCAO_CANSACO := 12.0

var fome := 100.0
var cansaco := 0.0
var tocha := 100.0
var sanidade := 100.0

var multiplicador := 1.0
var limite_desmaio := 100.0


func configurar(dificuldade: Dictionary) -> void:
    multiplicador = float(dificuldade.get("dreno", 1.0))
    limite_desmaio = float(dificuldade.get("limite_desmaio", 100.0))


func processar_turno(jogador: PlayerCharacter, andou_todos: bool, cansaco_extra := 0.0) -> Dictionary:
    var eventos := {}

    var dreno_fome := FOME_POR_TURNO * multiplicador
    if jogador.ferimentos.has("infeccao"):
        dreno_fome *= 2.0
    fome = maxf(0.0, fome - dreno_fome)

    var ganho := CANSACO_POR_TURNO
    if andou_todos:
        ganho += CANSACO_PASSO_EXTRA
    if jogador.sobrecarregado():
        ganho *= 1.5
    cansaco = clampf(cansaco + ganho * multiplicador + cansaco_extra, 0.0, 100.0)

    var tocha_antes := tocha
    tocha = maxf(0.0, tocha - TOCHA_POR_TURNO * multiplicador)
    if tocha_antes > 0.0 and tocha <= 0.0:
        eventos["tocha_apagada"] = true

    var dreno_sanidade := SANIDADE_POR_TURNO + jogador.dreno_sanidade_amaldicoado()
    if tocha <= 0.0:
        dreno_sanidade *= SANIDADE_BREU_MULT * jogador.reducao_sanidade_escuro()
    if jogador.trauma_mutilacao and not jogador.imune_panico():
        dreno_sanidade *= 2.5
    sanidade = maxf(0.0, sanidade - dreno_sanidade * multiplicador)

    if fome < LIMIAR_FOME_CRITICA:
        jogador.hp_atual = maxf(0.0, jogador.hp_atual - DANO_FOME_CRITICA)
        eventos["fome_critica"] = true

    if cansaco >= LIMIAR_EXAUSTAO:
        eventos["exaustao_severa"] = true

    if jogador.regenera_fora_combate():
        jogador.regen_fora_combate += 1
        if jogador.regen_fora_combate >= 2:
            jogador.regen_fora_combate = 0
            if jogador.hp_atual > 0.0:
                jogador.hp_atual = minf(jogador.hp_maximo(), jogador.hp_atual + 2.0)
                eventos["regen_cerbero"] = true

    return eventos


func processar_turno_inconsciente(jogador: PlayerCharacter) -> Dictionary:
    var eventos := processar_turno(jogador, false, -DESMAIO_REDUCAO_CANSACO)
    jogador.estamina_atual = minf(jogador.estamina_maxima(), jogador.estamina_atual + 6.0)
    return eventos


func recuperar_estamina_fim_turno(jogador: PlayerCharacter) -> float:
    var recuperacao := RECUPERACAO_ESTAMINA + float(jogador.atributo_efetivo("VIT"))
    if fome < LIMIAR_FOME_CRITICA:
        recuperacao *= 0.5
    var antes := jogador.estamina_atual
    jogador.estamina_atual = minf(jogador.estamina_maxima(), jogador.estamina_atual + recuperacao)
    return jogador.estamina_atual - antes


func descansar(jogador: PlayerCharacter) -> Dictionary:
    var turnos := 0
    var eventos := {}
    var cancelar_ganho := -CANSACO_POR_TURNO * multiplicador
    for i in DESCANSO_TURNOS:
        var ev := processar_turno(jogador, false, cancelar_ganho)
        for chave in ev:
            eventos[chave] = ev[chave]
        turnos += 1
        if jogador.hp_atual <= 0.0:
            break
    cansaco = maxf(0.0, cansaco - DESCANSO_REDUCAO_CANSACO)
    jogador.estamina_atual = jogador.estamina_maxima()
    jogador.curar_ferimento("fratura")
    jogador.curar_ferimento("infeccao")
    return {"turnos": turnos, "eventos": eventos}


func pode_desmaiar() -> bool:
    return cansaco >= limite_desmaio


func em_exaustao_severa() -> bool:
    return cansaco >= LIMIAR_EXAUSTAO


func fome_critica() -> bool:
    return fome < LIMIAR_FOME_CRITICA


func tocha_ratio() -> float:
    return clampf(tocha / 100.0, 0.0, 1.0)

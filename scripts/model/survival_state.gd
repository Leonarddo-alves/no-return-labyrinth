class_name SurvivalState
extends RefCounted
## Sobrevivência: fome, cansaço, combustível da tocha e sanidade.
## Todas as taxas por turno são escaladas pelo multiplicador da dificuldade.

const FOME_POR_TURNO := 1.5
const FOME_POR_METRO := 0.4
const FOME_POR_METRO_SOBRECARGA := 0.8
const FOME_RODADA_COMBATE := 2.0
const FOME_ACAO_COMBATE := 1.5
const CANSACO_POR_TURNO := 2.8
const CANSACO_PASSO_EXTRA := 1.4
const TOCHA_POR_TURNO := 2.2
const SANIDADE_POR_TURNO := 0.30
const SANIDADE_BREU_MULT := 3.0

const LIMIAR_FOME_CRITICA := 20.0
const DANO_FOME_CRITICA := 2.0
const LIMIAR_EXAUSTAO := 85.0

const RECUPERACAO_ESTAMINA := 10.0
const DESCANSO_TURNOS := 24
const DESCANSO_REDUCAO_CANSACO := 75.0
const DESCANSO_FOME := 25.0
const DESCANSO_TOCHA := 30.0
const DESCANSO_SANIDADE := 4.0
const DESMAIO_TURNOS := 3
const DESMAIO_REDUCAO_CANSACO := 18.0

var fome := 100.0
var cansaco := 0.0
var tocha := 100.0
var sanidade := 100.0

var multiplicador := 1.0
var limite_desmaio := 100.0


func configurar(dificuldade: Dictionary) -> void:
    multiplicador = float(dificuldade.get("dreno", 1.0))
    limite_desmaio = float(dificuldade.get("limite_desmaio", 100.0))


static func _eh_npc(jogador: PlayerCharacter) -> bool:
    return jogador != null and not jogador.eh_protagonista


func _garantir_imunidade_npc() -> void:
    fome = 100.0
    cansaco = 0.0
    sanidade = 100.0


func consumir_fome(jogador: PlayerCharacter, quantidade: float) -> bool:
    if _eh_npc(jogador):
        _garantir_imunidade_npc()
        return false
    var antes := fome
    var dreno := quantidade * multiplicador
    if jogador != null and jogador.ferimentos.has("infeccao"):
        dreno *= 2.0
    fome = maxf(0.0, fome - dreno)
    return antes >= LIMIAR_FOME_CRITICA and fome < LIMIAR_FOME_CRITICA


func gastar_fome_passo(jogador: PlayerCharacter) -> bool:
    if _eh_npc(jogador):
        _garantir_imunidade_npc()
        return false
    var base := FOME_POR_METRO_SOBRECARGA if (jogador != null and jogador.sobrecarregado()) else FOME_POR_METRO
    return consumir_fome(jogador, base)


func gastar_fome_acao_combate(jogador: PlayerCharacter) -> bool:
    if _eh_npc(jogador):
        _garantir_imunidade_npc()
        return false
    return consumir_fome(jogador, FOME_ACAO_COMBATE)


func gastar_fome_rodada_combate(jogador: PlayerCharacter) -> bool:
    if _eh_npc(jogador):
        _garantir_imunidade_npc()
        return false
    return consumir_fome(jogador, FOME_RODADA_COMBATE)


func processar_turno(jogador: PlayerCharacter, andou_todos: bool, cansaco_extra := 0.0, cobrar_fome := true, em_luz_fogueira := false, perto_fogueira := false, mult_tocha := 1.0, mult_sanidade := 1.0) -> Dictionary:
    var eventos := {}
    if _eh_npc(jogador):
        # NPCs aliados são totalmente imunes a fome, sono/cansaço e paranoia/sanidade.
        _garantir_imunidade_npc()
        if not andou_todos and jogador.tem_essencia("ente_jovem"):
            jogador.estamina_atual = minf(jogador.estamina_maxima(), jogador.estamina_atual + jogador.estamina_maxima() * 0.10)
        if jogador.regenera_fora_combate():
            jogador.regen_fora_combate += 1
            if jogador.regen_fora_combate >= 2:
                jogador.regen_fora_combate = 0
                if jogador.hp_atual > 0.0:
                    jogador.hp_atual = minf(jogador.hp_maximo(), jogador.hp_atual + 2.0)
                    eventos["regen_cerbero"] = true
        return eventos

    if cobrar_fome:
        var entrou_critica := consumir_fome(jogador, FOME_POR_TURNO)
        if entrou_critica:
            eventos["alerta_fome"] = true

    var ganho := CANSACO_POR_TURNO
    if andou_todos:
        ganho += CANSACO_PASSO_EXTRA
    if jogador.sobrecarregado():
        ganho *= 1.5
    if jogador.tem_essencia("predador_lunar"):
        ganho *= 1.12
    if perto_fogueira:
        ganho *= 0.80
    cansaco = clampf(cansaco + ganho * multiplicador + cansaco_extra, 0.0, 100.0)

    if not andou_todos and jogador.tem_essencia("ente_jovem"):
        jogador.estamina_atual = minf(jogador.estamina_maxima(), jogador.estamina_atual + jogador.estamina_maxima() * 0.10)

    var tocha_antes := tocha
    tocha = maxf(0.0, tocha - TOCHA_POR_TURNO * multiplicador * maxf(0.0, mult_tocha))
    if tocha_antes > 0.0 and tocha <= 0.0:
        eventos["tocha_apagada"] = true

    var dreno_sanidade := SANIDADE_POR_TURNO + jogador.dreno_sanidade_amaldicoado()
    if em_luz_fogueira:
        dreno_sanidade *= 0.80
    elif tocha <= 0.0 and mult_tocha > 0.05:
        dreno_sanidade *= SANIDADE_BREU_MULT * jogador.reducao_sanidade_escuro()
    if jogador.trauma_mutilacao and not jogador.imune_panico():
        dreno_sanidade *= 2.5
    dreno_sanidade *= jogador.multiplicador_perda_sanidade() * jogador.resistencia_sanidade_essencia() * maxf(0.0, mult_sanidade)
    sanidade = maxf(0.0, sanidade - dreno_sanidade * multiplicador)
    if perto_fogueira and sanidade < 60.0:
        sanidade = minf(60.0, sanidade + 3.0)
        eventos["conforto_fogueira"] = true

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
    if _eh_npc(jogador):
        _garantir_imunidade_npc()
    elif fome < LIMIAR_FOME_CRITICA:
        recuperacao *= 0.5
    var antes := jogador.estamina_atual
    jogador.estamina_atual = minf(jogador.estamina_maxima(), jogador.estamina_atual + recuperacao)
    return jogador.estamina_atual - antes


func descansar(jogador: PlayerCharacter, perto_fogueira := false) -> Dictionary:
    var eventos := {}
    if _eh_npc(jogador):
        _garantir_imunidade_npc()
        if perto_fogueira and jogador.hp_atual > 0.0:
            var cura_hp_npc := maxf(10.0, roundf(jogador.hp_maximo() * 0.15)) + (8.0 if jogador.raca_id == "anao" else 0.0)
            jogador.hp_atual = minf(jogador.hp_maximo(), jogador.hp_atual + cura_hp_npc)
        if jogador.regenera_fora_combate() and jogador.hp_atual > 0.0:
            jogador.hp_atual = minf(jogador.hp_maximo(), jogador.hp_atual + float(DESCANSO_TURNOS))
            eventos["regen_cerbero"] = true
        jogador.estamina_atual = jogador.estamina_maxima()
        jogador.curar_ferimento("fratura")
        jogador.curar_ferimento("infeccao")
        return {"turnos": DESCANSO_TURNOS, "eventos": eventos}
    var entrou_critica := consumir_fome(jogador, DESCANSO_FOME)
    if entrou_critica:
        eventos["alerta_fome"] = true

    var tocha_antes := tocha
    tocha = maxf(0.0, tocha - DESCANSO_TOCHA * multiplicador)
    if tocha_antes > 0.0 and tocha <= 0.0:
        eventos["tocha_apagada"] = true

    var dreno_san := DESCANSO_SANIDADE + jogador.dreno_sanidade_amaldicoado() * 4.0
    if tocha <= 0.0 and not perto_fogueira:
        dreno_san *= SANIDADE_BREU_MULT * jogador.reducao_sanidade_escuro()
    if jogador.trauma_mutilacao and not jogador.imune_panico():
        dreno_san *= 2.0
    dreno_san *= jogador.multiplicador_perda_sanidade()
    sanidade = maxf(0.0, sanidade - dreno_san * multiplicador)
    if perto_fogueira:
        var bonus_san_fog := 26.0 if jogador.raca_id == "anao" else 20.0
        sanidade = minf(100.0, sanidade + bonus_san_fog)
        eventos["sono_fogueira"] = true

    if fome < LIMIAR_FOME_CRITICA:
        jogador.hp_atual = maxf(0.0, jogador.hp_atual - DANO_FOME_CRITICA * 3.0)
        eventos["fome_critica"] = true

    if perto_fogueira and jogador.hp_atual > 0.0:
        var cura_hp := maxf(10.0, roundf(jogador.hp_maximo() * 0.15)) + (8.0 if jogador.raca_id == "anao" else 0.0)
        jogador.hp_atual = minf(jogador.hp_maximo(), jogador.hp_atual + cura_hp)

    if jogador.regenera_fora_combate() and jogador.hp_atual > 0.0:
        jogador.hp_atual = minf(jogador.hp_maximo(), jogador.hp_atual + float(DESCANSO_TURNOS))
        eventos["regen_cerbero"] = true

    var red_cansaco := 90.0 if perto_fogueira else DESCANSO_REDUCAO_CANSACO
    cansaco = maxf(0.0, cansaco - red_cansaco)
    jogador.estamina_atual = jogador.estamina_maxima()
    jogador.curar_ferimento("fratura")
    jogador.curar_ferimento("infeccao")
    return {"turnos": DESCANSO_TURNOS, "eventos": eventos}


func pode_desmaiar() -> bool:
    return cansaco >= limite_desmaio


func em_exaustao_severa() -> bool:
    return cansaco >= LIMIAR_EXAUSTAO


func fome_critica() -> bool:
    return fome < LIMIAR_FOME_CRITICA


func tocha_ratio() -> float:
    return clampf(tocha / 100.0, 0.0, 1.0)


## 0 = Estável (>40%), 1 = Abalado (21-40%), 2 = Delírio (1-20%), 3 = Colapso (0%)
func faixa_sanidade() -> int:
    if sanidade <= 0.0:
        return 3
    if sanidade <= 20.0:
        return 2
    if sanidade <= 40.0:
        return 1
    return 0


func nome_faixa_sanidade() -> String:
    match faixa_sanidade():
        1:
            return "Abalado"
        2:
            return "Delírio"
        3:
            return "Colapso"
    return ""


func cor_faixa_sanidade() -> Color:
    match faixa_sanidade():
        1:
            return Color(0.900, 0.740, 0.340)
        2:
            return Color(0.760, 0.440, 0.920)
        3:
            return Color(0.950, 0.280, 0.260)
    return Color(0.280, 0.540, 0.540)

class_name CombatRules
extends RefCounted
## Formulas do combate tatico: dano, esquiva, cerco e ferimentos.

const CA = 4.0


static func dano_corpo_a_corpo(p: PlayerCharacter, rng: RandomNumberGenerator) -> float:
    var base := 4.0 + float(p.forca)
    match RunState.classe_id:
        "barbaro":
            base = 6.0 + float(p.forca) * 1.5
        "guerreiro":
            base = 5.0 + float(p.forca) * 1.45
        "ladino":
            base = 5.0 + float(p.agilidade) * 1.4
        "sacerdote":
            base = 4.0 + float(p.forca) * 1.1 + float(p.inteligencia) * 0.3
        "patrulheiro":
            base = 4.0 + float(p.forca) * 0.9 + float(p.agilidade) * 0.6
        "mago":
            base = 3.0 + float(p.forca) * 0.8 + float(p.inteligencia) * 0.25
    return maxf(1.0, roundf(base * rng.randf_range(0.90, 1.10)))


static func dano_distancia(p: PlayerCharacter, rng: RandomNumberGenerator) -> float:
    var base := 4.0 + float(p.forca)
    match RunState.classe_id:
        "patrulheiro":
            base = 6.0 + float(p.percepcao) * 1.2 + float(p.agilidade) * 0.4
        "mago":
            base = 7.0 + float(p.inteligencia) * 1.4
    return maxf(1.0, roundf(base * rng.randf_range(0.90, 1.10)))


static func pode_atacar_a_distancia() -> bool:
    return RunState.classe_id == "patrulheiro" or RunState.classe_id == "mago"


static func alcance_distancia() -> int:
    return 4


static func esquiva_player(p: PlayerCharacter) -> int:
    return clampi(3 + p.agilidade + int(floorf(float(p.percepcao) * 0.5)), 0, 45)


static func multiplicador_cerco(adjacentes: int) -> float:
    if adjacentes >= 3:
        return 1.5
    if adjacentes == 2:
        return 1.25
    return 1.0


static func esquiva_com_cerco(esquiva: int, adjacentes: int) -> int:
    if adjacentes >= 3:
        return 0
    if adjacentes == 2:
        return int(esquiva * 0.5)
    return esquiva


static func custo_estamina_corpo() -> float:
    return 4.0


static func custo_estamina_distancia() -> float:
    return 6.0


static func dano_cura_pocao(p: PlayerCharacter) -> float:
    return roundf(p.hp_maximo() * 0.40)


static func sanidade_pocao(run) -> float:
    return 12.0 * float(run.survival.multiplicador)

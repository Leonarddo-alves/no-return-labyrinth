class_name Inimigo
extends RefCounted
## Entidade de combate pura: dados e estado, sem nos de cena.

var variante := "comum"
var nome := "Goblin"
var mutacao := "Base"
var celula := Vector2i.ZERO

var hp := 10.0
var hp_maximo := 10.0
var dano := 3.0
var esquiva := 5
var xp := 30
var cor := Color(0.42, 0.55, 0.32)

var vivo := true
var alertado := false
var alerta_turnos := 0
var alvo_som := Vector2i.ZERO
var tem_alvo_som := false
var fugindo := false

var turnos_buff := 0
var bonus_dano := 0.0
var armadilhas_restantes := 0


func receber_dano(quantidade: float) -> float:
    var real := minf(hp, maxf(0.0, quantidade))
    hp = maxf(0.0, hp - maxf(0.0, quantidade))
    if hp <= 0.0:
        vivo = false
    return real


func dano_efetivo() -> float:
    return maxf(1.0, dano + bonus_dano)


func hp_ratio() -> float:
    if hp_maximo <= 0.0:
        return 0.0
    return clampf(hp / hp_maximo, 0.0, 1.0)


func barra_visivel() -> bool:
    return vivo and hp < hp_maximo - 0.01


func receber_buff(quantidade: float, turnos: int) -> void:
    bonus_dano = quantidade
    turnos_buff = turnos

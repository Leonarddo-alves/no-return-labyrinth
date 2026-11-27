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

var atordoado := 0
var precisao_reduzida := 0
var telegrafo: Dictionary = {}
var recarga_ritual := 0
var contabilizado := false

# Estado do combate anatômico (preenchido por BattleState ao iniciar a luta).
var partes: Dictionary = {}
var sangramento_turnos := 0
var queimando_turnos := 0
var imovel_turnos := 0
var regeneracao: Dictionary = {}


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


func parte(id: String) -> Dictionary:
    return partes.get(id, {})


func parte_viva(id: String) -> bool:
    var p: Dictionary = partes.get(id, {})
    return not p.is_empty() and float(p.get("hp", 0.0)) > 0.0 and bool(p.get("viva", true))


func parte_cortada(id: String) -> bool:
    var p: Dictionary = partes.get(id, {})
    return p.is_empty() or float(p.get("hp", 0.0)) <= 0.0


func id_pernas() -> String:
    return "patas" if variante == "cerbero" else "pernas"


func id_tronco() -> String:
    return "corpo" if variante == "cerbero" else "tronco"


func pernas_cortadas() -> bool:
    return parte_cortada(id_pernas())


func integridade_partes() -> float:
    var atual := 0.0
    var total := 0.0
    for chave in partes:
        var p: Dictionary = partes[chave]
        atual += maxf(0.0, float(p.get("hp", 0.0)))
        total += maxf(1.0, float(p.get("hp_max", 1.0)))
    if total <= 0.0:
        return hp_ratio()
    return clampf(atual / total, 0.0, 1.0)

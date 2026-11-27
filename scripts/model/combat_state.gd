class_name CombatState
extends RefCounted
## Estado do combate do Andar 1: inimigos, armadilhas, ruido e cerco.

const RUIDO_PASSO := 3.0
const RUIDO_GOLPE := 8.0

var inimigos: Array[Inimigo] = []
var armadilhas: Array[Armadilha] = []

var adjacentes := 0
var flanqueado := false
var cercado := false

var ruido_raio := 0.0
var ruido_origem := Vector2i.ZERO
var mortes := 0
var armadilhas_disparadas := 0


func vivos() -> Array[Inimigo]:
    var lista: Array[Inimigo] = []
    for i in inimigos:
        if i.vivo:
            lista.append(i)
    return lista


func inimigo_em(celula: Vector2i) -> Inimigo:
    for i in inimigos:
        if i.vivo and i.celula == celula:
            return i
    return null


func armadilha_em(celula: Vector2i) -> Armadilha:
    for a in armadilhas:
        if a.ativa and a.celula == celula:
            return a
    return null


func atualizar_cerco(posicao: Vector2i) -> void:
    var total := 0
    for i in vivos():
        if absi(i.celula.x - posicao.x) + absi(i.celula.y - posicao.y) == 1:
            total += 1
    adjacentes = total
    flanqueado = total == 2
    cercado = total >= 3


func em_combate(nevoa = null) -> bool:
    # Combate ativo enquanto houver goblin alertado ou dentro da visao atual do jogador.
    for i in vivos():
        if i.alertado:
            return true
        if nevoa != null and nevoa.visivel_em(i.celula):
            return true
    return false


func emitir_ruido(origem: Vector2i, raio: float) -> int:
    ruido_origem = origem
    ruido_raio = raio
    var alertados := 0
    for i in vivos():
        if Vector2(i.celula).distance_to(Vector2(origem)) > raio:
            continue
        i.alertado = true
        i.alerta_turnos = maxi(i.alerta_turnos, 8)
        i.alvo_som = origem
        i.tem_alvo_som = true
        alertados += 1
    return alertados

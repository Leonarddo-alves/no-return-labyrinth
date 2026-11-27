class_name CombatState
extends RefCounted
## Estado do combate do Andar 1: inimigos, armadilhas, ruido e cerco.

const RUIDO_PASSO := 3.0
const RUIDO_GOLPE := 6.0
const RUIDO_BARULHENTO := 10.0

var inimigos: Array[Inimigo] = []
var armadilhas: Array[Armadilha] = []

var adjacentes := 0
var flanqueado := false
var cercado := false

var ruido_raio := 0.0
var ruido_origem := Vector2i.ZERO
var mortes := 0
var armadilhas_disparadas := 0

var recargas: Dictionary = {}
var postura_ferro := 0
var critico_garantido := false
var contra_ataques := 0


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


func inimigo_mais_proximo(origem: Vector2i, raio: float) -> Inimigo:
    var melhor: Inimigo = null
    var melhor_dist := INF
    for i in vivos():
        var d := float(maxi(absi(i.celula.x - origem.x), absi(i.celula.y - origem.y)))
        if d <= raio and d < melhor_dist:
            melhor_dist = d
            melhor = i
    return melhor


func inimigos_proximos(origem: Vector2i, raio: float, maximo := 3) -> Array[Inimigo]:
    var candidatos: Array[Inimigo] = []
    for i in vivos():
        var d := float(maxi(absi(i.celula.x - origem.x), absi(i.celula.y - origem.y)))
        if d <= raio:
            candidatos.append(i)
    candidatos.sort_custom(func(a: Inimigo, b: Inimigo) -> bool:
        var da := maxi(absi(a.celula.x - origem.x), absi(a.celula.y - origem.y))
        var db := maxi(absi(b.celula.x - origem.x), absi(b.celula.y - origem.y))
        return da < db
    )
    var lista: Array[Inimigo] = []
    for i in candidatos:
        if lista.size() >= maximo:
            break
        lista.append(i)
    return lista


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


func atrair_por_luz_fogueira(origem: Vector2i, raio: float, mapa: Caverna, rng: RandomNumberGenerator) -> int:
    var atraidos := 0
    for i in vivos():
        var d := Vector2(i.celula).distance_to(Vector2(origem))
        if d > raio:
            continue
        var tem_los := mapa != null and mapa.tem_linha_visao(i.celula, origem)
        var chance := 0.95 if tem_los else 0.65
        if rng.randf() < chance:
            i.alertado = true
            i.alerta_turnos = maxi(i.alerta_turnos, 6)
            i.alvo_som = origem
            i.tem_alvo_som = true
            atraidos += 1
    return atraidos


func atrair_por_cheiro(origem: Vector2i, raio: int, mapa: Caverna) -> int:
    if mapa == null:
        return 0
    var campo := Combate.campo_distancias(mapa, origem)
    var atraidos := 0
    for i in vivos():
        var idx := i.celula.y * mapa.largura + i.celula.x
        if idx < 0 or idx >= campo.size():
            continue
        var d := int(campo[idx])
        if d < 0 or d > raio:
            continue
        i.alertado = true
        i.alerta_turnos = maxi(i.alerta_turnos, 8)
        i.alvo_som = origem
        i.tem_alvo_som = true
        atraidos += 1
    return atraidos


func recarga_restante(hab_id: String, turno: int) -> int:
    var pronto := int(recargas.get(hab_id, 0))
    return maxi(0, pronto - turno)


func definir_recarga(hab_id: String, turno_pronto: int) -> void:
    recargas[hab_id] = turno_pronto


func inimigos_em(celulas: Array[Vector2i]) -> Array[Inimigo]:
    var lista: Array[Inimigo] = []
    for i in vivos():
        if celulas.has(i.celula):
            lista.append(i)
    return lista


func armadilha_de_jogador_em(celula: Vector2i) -> Armadilha:
    for a in armadilhas:
        if a.ativa and a.dono == "jogador" and a.celula == celula:
            return a
    return null

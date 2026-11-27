class_name FogOfWar
extends RefCounted
## Névoa de guerra em três estados, com linha de visão real (shadowcasting)
## bloqueada por rocha e estalagmites. O terreno visível é memorizado para sempre.

const OCTANTES := [
    [1, 0, 0, 1],
    [0, 1, 1, 0],
    [0, -1, 1, 0],
    [-1, 0, 0, 1],
    [-1, 0, 0, -1],
    [0, -1, -1, 0],
    [0, 1, -1, 0],
    [1, 0, 0, -1],
]

var largura := 0
var altura := 0
var visivel := PackedByteArray()
var explorado := PackedByteArray()
var raio := 0.0
var origem := Vector2i.ZERO
var explorados_total := 0


func configurar(mapa: Caverna) -> void:
    largura = mapa.largura
    altura = mapa.altura
    visivel.resize(largura * altura)
    visivel.fill(0)
    explorado.resize(largura * altura)
    explorado.fill(0)
    explorados_total = 0


func atualizar(posicao: Vector2i, mapa: Caverna, raio_ref: float) -> void:
    if largura != mapa.largura or altura != mapa.altura:
        configurar(mapa)
    origem = posicao
    raio = maxf(0.5, raio_ref)
    visivel.fill(0)
    _marcar_visivel(posicao.x, posicao.y)
    var distancia := int(ceil(raio))
    for o in OCTANTES:
        _iluminar(posicao.x, posicao.y, 1, 1.0, 0.0, int(o[0]), int(o[1]), int(o[2]), int(o[3]), mapa, distancia)


func adicionar_luz_extra(origem_luz: Vector2i, mapa: Caverna, raio_extra: float) -> void:
    if largura != mapa.largura or altura != mapa.altura:
        return
    var raio_anterior := raio
    raio = maxf(0.5, raio_extra)
    _marcar_visivel(origem_luz.x, origem_luz.y)
    var distancia := int(ceil(raio))
    for o in OCTANTES:
        _iluminar(origem_luz.x, origem_luz.y, 1, 1.0, 0.0, int(o[0]), int(o[1]), int(o[2]), int(o[3]), mapa, distancia)
    raio = raio_anterior


func _iluminar(cx: int, cy: int, linha: int, inicio: float, fim: float, xx: int, xy: int, yx: int, yy: int, mapa: Caverna, distancia_max: int) -> void:
    if inicio < fim:
        return
    var novo_inicio := 0.0
    var bloqueado := false
    var raio2 := raio * raio
    var dist := linha
    while dist <= distancia_max and not bloqueado:
        var dy := -dist
        var dx := -dist
        while dx <= 0:
            var x := cx + dx * xx + dy * xy
            var y := cy + dx * yx + dy * yy
            var esquerda := (float(dx) - 0.5) / (float(dy) + 0.5)
            var direita := (float(dx) + 0.5) / (float(dy) - 0.5)

            if not _dentro(x, y) or inicio < direita:
                dx += 1
                continue
            elif fim > esquerda:
                break

            if float(dx * dx + dy * dy) <= raio2:
                _marcar_visivel(x, y)

            var bloqueia := mapa.bloqueia_visao(Vector2i(x, y))
            if bloqueado:
                if bloqueia:
                    novo_inicio = direita
                    dx += 1
                    continue
                else:
                    bloqueado = false
                    inicio = novo_inicio
            elif bloqueia and dist < distancia_max:
                bloqueado = true
                _iluminar(cx, cy, dist + 1, inicio, esquerda, xx, xy, yx, yy, mapa, distancia_max)
                novo_inicio = direita
            dx += 1
        dist += 1


func _dentro(x: int, y: int) -> bool:
    return x >= 0 and y >= 0 and x < largura and y < altura


func _marcar_visivel(x: int, y: int) -> void:
    if not _dentro(x, y):
        return
    var idx := y * largura + x
    visivel[idx] = 1
    if explorado[idx] == 0:
        explorado[idx] = 1
        explorados_total += 1


func visivel_em(c: Vector2i) -> bool:
    if not _dentro(c.x, c.y):
        return false
    return visivel[c.y * largura + c.x] == 1


func explorado_em(c: Vector2i) -> bool:
    if not _dentro(c.x, c.y):
        return false
    return explorado[c.y * largura + c.x] == 1


func percentual_explorado(total_chao: int) -> float:
    if total_chao <= 0:
        return 0.0
    return clampf(float(explorados_total) / float(total_chao), 0.0, 1.0)

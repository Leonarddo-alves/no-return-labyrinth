class_name CaveMap
extends RefCounted
## Caverna de testes do Andar 1. Layout fixo e determinístico (nada aleatório por run).

enum Celula { ROCHA, CHAO, ESTALAGMITE }

const LOBOS := [
    {"cx": 17.5, "cy": 17.5, "rx": 11.4, "ry": 10.2},
    {"cx": 7.5, "cy": 9.0, "rx": 5.0, "ry": 5.8},
    {"cx": 27.0, "cy": 26.0, "rx": 5.8, "ry": 5.8},
    {"cx": 28.0, "cy": 8.5, "rx": 4.2, "ry": 4.0},
    {"cx": 8.0, "cy": 28.5, "rx": 4.6, "ry": 4.0},
]

const TUNEIS := [
    [17.5, 17.5, 7.5, 9.0, 2.1],
    [17.5, 17.5, 27.0, 26.0, 2.1],
    [17.5, 17.5, 28.0, 8.5, 1.9],
    [7.5, 9.0, 8.0, 28.5, 1.6],
]

const ILHAS := [
    {"cx": 12.0, "cy": 12.5, "rx": 2.0, "ry": 1.6},
    {"cx": 22.4, "cy": 21.4, "rx": 2.6, "ry": 2.0},
    {"cx": 19.6, "cy": 8.4, "rx": 1.6, "ry": 1.3},
    {"cx": 24.4, "cy": 12.6, "rx": 1.4, "ry": 1.6},
    {"cx": 10.4, "cy": 20.6, "rx": 1.6, "ry": 1.2},
    {"cx": 29.2, "cy": 19.8, "rx": 1.2, "ry": 1.2},
    {"cx": 13.8, "cy": 26.4, "rx": 1.4, "ry": 1.2},
]

var largura := Consts.MAP_LARGURA
var altura := Consts.MAP_ALTURA
var celulas := PackedByteArray()
var estalagmites: Array[Vector2i] = []
var spawn := Vector2i(17, 17)
var portal := Vector2i(17, 17)


func _init() -> void:
    celulas.resize(largura * altura)
    celulas.fill(Celula.ROCHA)
    for y in altura:
        for x in largura:
            var p := Vector2(float(x) + 0.5, float(y) + 0.5)
            if eh_chao(p):
                celulas[y * largura + x] = Celula.CHAO
    portal = _chao_mais_proximo(Vector2(17.5, 17.5))
    spawn = portal
    _abrir_area(portal, 2)
    _espalhar_estalagmites()


func valor_interior(p: Vector2) -> float:
    var melhor := -10.0
    for lobo in LOBOS:
        var dx := (p.x - float(lobo["cx"])) / float(lobo["rx"])
        var dy := (p.y - float(lobo["cy"])) / float(lobo["ry"])
        melhor = maxf(melhor, 1.0 - Vector2(dx, dy).length())
    for t in TUNEIS:
        var a := Vector2(float(t[0]), float(t[1]))
        var b := Vector2(float(t[2]), float(t[3]))
        var d := _dist_segmento(p, a, b) / float(t[4])
        melhor = maxf(melhor, 1.0 - d)
    return melhor


func ruido_borda(p: Vector2) -> float:
    var n1 := NoiseUtil.fbm(p.x * 0.55, p.y * 0.55, 7) - 0.5
    var n2 := NoiseUtil.fbm(p.x * 1.7, p.y * 1.7, 19) - 0.5
    return n1 * 0.34 + n2 * 0.12


func dentro_ilha(p: Vector2) -> bool:
    for ilha in ILHAS:
        var dx := (p.x - float(ilha["cx"])) / float(ilha["rx"])
        var dy := (p.y - float(ilha["cy"])) / float(ilha["ry"])
        var v := Vector2(dx, dy).length()
        if v < 0.92 + ruido_borda(p) * 1.4:
            return true
    return false


func valor_rocha(p: Vector2) -> float:
    return valor_rocha_com_ruido(p, ruido_borda(p))


func valor_rocha_com_ruido(p: Vector2, ruido: float) -> float:
    # Positivo = rocha, negativo = chão. Magnitude ~ distância da borda.
    var rocha := ruido - valor_interior(p)
    for ilha in ILHAS:
        var dx := (p.x - float(ilha["cx"])) / float(ilha["rx"])
        var dy := (p.y - float(ilha["cy"])) / float(ilha["ry"])
        var v := Vector2(dx, dy).length()
        rocha = maxf(rocha, (0.92 + ruido * 1.4) - v)
    if p.x < 1.7 or p.y < 1.7 or p.x > float(largura) - 1.7 or p.y > float(altura) - 1.7:
        rocha = maxf(rocha, 0.8)
    return rocha


func eh_chao(p: Vector2) -> bool:
    return valor_rocha(p) <= 0.0


func eh_rocha_em(p: Vector2) -> bool:
    return valor_rocha(p) > 0.0


func get_celula(c: Vector2i) -> int:
    if c.x < 0 or c.y < 0 or c.x >= largura or c.y >= altura:
        return Celula.ROCHA
    return celulas[c.y * largura + c.x]


func definir(c: Vector2i, valor: int) -> void:
    if c.x < 0 or c.y < 0 or c.x >= largura or c.y >= altura:
        return
    celulas[c.y * largura + c.x] = valor


func eh_andavel(c: Vector2i) -> bool:
    return get_celula(c) == Celula.CHAO


func bloqueia_visao(c: Vector2i) -> bool:
    var tipo := get_celula(c)
    return tipo == Celula.ROCHA or tipo == Celula.ESTALAGMITE


func celula_para_mundo(c: Vector2i) -> Vector2:
    return Vector2(float(c.x) * Consts.TILE + Consts.TILE * 0.5, float(c.y) * Consts.TILE + Consts.TILE * 0.5)


func total_chao() -> int:
    var total := 0
    for v in celulas:
        if v != Celula.ROCHA:
            total += 1
    return total


func _chao_mais_proximo(p: Vector2) -> Vector2i:
    var centro := Vector2i(int(p.x), int(p.y))
    for raio in range(0, 12):
        for dy in range(-raio, raio + 1):
            for dx in range(-raio, raio + 1):
                var c := centro + Vector2i(dx, dy)
                if eh_andavel(c):
                    return c
    return centro


func _abrir_area(centro: Vector2i, raio: int) -> void:
    for dy in range(-raio, raio + 1):
        for dx in range(-raio, raio + 1):
            var c := centro + Vector2i(dx, dy)
            if c.x < 1 or c.y < 1 or c.x >= largura - 1 or c.y >= altura - 1:
                continue
            definir(c, Celula.CHAO)


func _espalhar_estalagmites() -> void:
    estalagmites.clear()
    var rng := RandomNumberGenerator.new()
    rng.seed = 20261126
    for y in range(2, altura - 2):
        for x in range(2, largura - 2):
            var c := Vector2i(x, y)
            if get_celula(c) != Celula.CHAO:
                continue
            if Vector2(c).distance_to(Vector2(portal)) < 4.5:
                continue
            if not _vizinhos_abertos(c):
                continue
            if _perto_de_estalagmite(c):
                continue
            if rng.randf() > 0.075:
                continue
            definir(c, Celula.ESTALAGMITE)
            estalagmites.append(c)


func _vizinhos_abertos(c: Vector2i) -> bool:
    for dy in range(-1, 2):
        for dx in range(-1, 2):
            if dx == 0 and dy == 0:
                continue
            if get_celula(c + Vector2i(dx, dy)) != Celula.CHAO:
                return false
    return true


func _perto_de_estalagmite(c: Vector2i) -> bool:
    for e in estalagmites:
        if absi(e.x - c.x) <= 1 and absi(e.y - c.y) <= 1:
            return true
    return false


func _dist_segmento(p: Vector2, a: Vector2, b: Vector2) -> float:
    var ab := b - a
    var tam := ab.length_squared()
    if tam <= 0.0001:
        return p.distance_to(a)
    var t := clampf((p - a).dot(ab) / tam, 0.0, 1.0)
    return p.distance_to(a + ab * t)

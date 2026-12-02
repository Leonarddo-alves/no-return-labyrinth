class_name Caverna
extends RefCounted
## Caverna procedural do Andar 1: salas amplas, túneis estreitos, becos e bolsões
## de acampamento. Gerada uma única vez por run (semente fixa durante a semana),
## sempre conectada: todo chão e todo portal são alcançáveis a partir do spawn.

enum Celula { ROCHA, CHAO, ESTALAGMITE }

const LARGURA := 90
const ALTURA := 90
const MARGEM := 3

const DIRS: Array[Vector2i] = [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]

var largura := LARGURA
var altura := ALTURA
var semente := 0
var celulas := PackedByteArray()
var estalagmites: Array[Vector2i] = []
var salas: Array[Dictionary] = []
var acampamentos: Array[Vector2i] = []
var claraboias: Array[Dictionary] = []
var campo_borda := PackedFloat32Array()
var luz_natural := PackedFloat32Array()

var spawn := Vector2i.ZERO
var sala_spawn := 0
var portal_azul := Vector2i.ZERO
var portal_vermelho := Vector2i.ZERO
var celula_fenda := Vector2i.ZERO
var sala_fenda := -1
var bioma := "caverna"
var pedestal := Vector2i(-1, -1)
var pedestal_cardeais: Dictionary = {}

var _rng := RandomNumberGenerator.new()


static func criar(semente_run: int) -> Caverna:
    var caverna := Caverna.new()
    caverna._gerar_garantida(semente_run)
    return caverna


static func criar_floresta(semente_run: int) -> Caverna:
    var floresta := Caverna.new()
    floresta.bioma = "floresta"
    floresta.largura = 76
    floresta.altura = 76
    floresta._gerar_floresta_garantida(semente_run)
    return floresta


static func criar_tutorial() -> Caverna:
    ## Caverna fixa e determinística (sem geração procedural) exclusiva do tutorial inicial.
    var cav := Caverna.new()
    cav.bioma = "caverna"
    cav.largura = 26
    cav.altura = 14
    cav._preparar(1337)
    # 3 salas curtas conectadas em linha reta: Spawn -> Fogueira -> Goblin/Essência/Portal
    var salas_fixas := [
        Rect2i(3, 5, 5, 4),   # Sala 1: Spawn (4,6)
        Rect2i(10, 4, 5, 6),  # Sala 2: Fogueira (12,5)
        Rect2i(17, 4, 6, 6),  # Sala 3: Goblin (18,6) + Portal de Saída (21,6)
    ]
    for r in salas_fixas:
        cav.salas.append({
            "ret": r,
            "centro": Vector2i(r.position.x + int(r.size.x * 0.5), r.position.y + int(r.size.y * 0.5)),
            "aberta": true,
        })
        for y in range(r.position.y, r.position.y + r.size.y):
            for x in range(r.position.x, r.position.x + r.size.x):
                cav.celulas[y * cav.largura + x] = Celula.CHAO
    # Corredores retos de 2 tiles de altura conectando as 3 salas
    for x in range(7, 11):
        cav.celulas[6 * cav.largura + x] = Celula.CHAO
        cav.celulas[7 * cav.largura + x] = Celula.CHAO
    for x in range(14, 18):
        cav.celulas[6 * cav.largura + x] = Celula.CHAO
        cav.celulas[7 * cav.largura + x] = Celula.CHAO

    cav.spawn = Vector2i(4, 6)
    cav.sala_spawn = 0
    cav.portal_azul = Vector2i(21, 6)
    cav.portal_vermelho = Vector2i(-10, -10)
    cav.celula_fenda = Vector2i(-10, -10)
    cav.sala_fenda = -1
    cav.acampamentos = [Vector2i(12, 5)]

    # Iluminação natural suave nas 3 câmaras para legibilidade clara do tutorial
    for centro_luz in [Vector2i(5, 6), Vector2i(12, 6), Vector2i(19, 6)]:
        cav.claraboias.append({"celula": centro_luz, "raio": 4})
        for y in cav.altura:
            for x in cav.largura:
                if cav.celulas[y * cav.largura + x] == Celula.CHAO:
                    var d := Vector2(x, y).distance_to(Vector2(centro_luz))
                    if d <= 4.5:
                        var idx := y * cav.largura + x
                        cav.luz_natural[idx] = maxf(cav.luz_natural[idx], clampf(1.0 - d / 5.0, 0.0, 0.85))
    cav._calcular_campo_borda()
    return cav


func _gerar_garantida(semente_run: int) -> void:
    for tentativa in 14:
        _preparar(semente_run + tentativa * 7919)
        _gerar_salas()
        if salas.size() < 10:
            continue
        _conectar_salas()
        _cavar_becos()
        _escolher_spawn_e_portais()
        _espalhar_estalagmites()
        _gerar_luz_natural()
        _calcular_campo_borda()
        if _validar():
            _escolher_fenda()
            return
        # Segunda chance: sem estalagmites (o layout base já é conectado).
        _remover_estalagmites()
        _gerar_luz_natural()
        if _validar():
            _escolher_fenda()
            return
    # Rede de segurança: liga todas as salas em cadeia e remove bloqueios.
    _remover_estalagmites()
    for i in range(1, salas.size()):
        _cavar_corredor(salas[i - 1]["centro"], salas[i]["centro"])
    _gerar_luz_natural()
    _calcular_campo_borda()
    _escolher_fenda()


func _preparar(s: int) -> void:
    semente = s
    _rng.seed = s
    celulas.resize(largura * altura)
    celulas.fill(Celula.ROCHA)
    luz_natural.resize(largura * altura)
    luz_natural.fill(0.0)
    salas.clear()
    estalagmites.clear()
    acampamentos.clear()
    claraboias.clear()


# ---------------------------------------------------------------- geração

func _gerar_salas() -> void:
    # Primeiro: 4 a 6 grandes salões/clareiras subterrâneas bem abertas.
    var grandes_alvo := _rng.randi_range(4, 6)
    var tentativas := 0
    while salas.size() < grandes_alvo and tentativas < 420:
        tentativas += 1
        var w := _rng.randi_range(11, 17)
        var h := _rng.randi_range(9, 14)
        var x := _rng.randi_range(MARGEM + 2, largura - w - MARGEM - 2)
        var y := _rng.randi_range(MARGEM + 2, altura - h - MARGEM - 2)
        var r := Rect2i(x, y, w, h)
        var livre := true
        for outra in salas:
            var rr: Rect2i = outra["ret"]
            if rr.grow(2).intersects(r):
                livre = false
                break
        if not livre:
            continue
        salas.append({
            "ret": r,
            "centro": Vector2i(x + int(w * 0.5), y + int(h * 0.5)),
            "aberta": true,
        })
        _cavar_sala(r, true)

    # Em seguida: salas médias e galerias amplas que podem se fundir organicamente.
    tentativas = 0
    while salas.size() < 28 and tentativas < 950:
        tentativas += 1
        var w := _rng.randi_range(6, 13)
        var h := _rng.randi_range(5, 10)
        var x := _rng.randi_range(MARGEM + 1, largura - w - MARGEM - 1)
        var y := _rng.randi_range(MARGEM + 1, altura - h - MARGEM - 1)
        var r := Rect2i(x, y, w, h)
        var livre := true
        for outra in salas:
            var rr: Rect2i = outra["ret"]
            if rr.grow(1).intersects(r):
                livre = false
                break
        if not livre:
            continue
        salas.append({
            "ret": r,
            "centro": Vector2i(x + int(w * 0.5), y + int(h * 0.5)),
            "aberta": w >= 10 or h >= 8,
        })
        _cavar_sala(r, false)


func _cavar_sala(r: Rect2i, grande := false) -> void:
    var cx := float(r.position.x) + float(r.size.x) * 0.5
    var cy := float(r.position.y) + float(r.size.y) * 0.5
    var rx := maxf(float(r.size.x) * 0.5, 0.5)
    var ry := maxf(float(r.size.y) * 0.5, 0.5)
    var limiar := 0.96 if grande else 0.92
    for y in range(r.position.y - 1, r.position.y + r.size.y + 1):
        for x in range(r.position.x - 1, r.position.x + r.size.x + 1):
            var p := Vector2(float(x) + 0.5, float(y) + 0.5)
            var d := Vector2((p.x - cx) / rx, (p.y - cy) / ry).length()
            var n := NoiseUtil.fbm(p.x * 0.24 + float(semente % 131), p.y * 0.24, 7) - 0.5
            if d <= limiar + n * 0.32:
                _cavar(x, y)
    # Núcleo garantido: mantém a sala sempre ampla e conectada.
    for y in range(r.position.y + 1, r.position.y + r.size.y - 1):
        for x in range(r.position.x + 1, r.position.x + r.size.x - 1):
            _cavar(x, y)


func _conectar_salas() -> void:
    var n := salas.size()
    if n < 2:
        return
    var conectado: Array[int] = [0]
    var restantes: Array[int] = []
    for i in range(1, n):
        restantes.append(i)
    while not restantes.is_empty():
        var melhor_a := 0
        var melhor_b := restantes[0]
        var melhor_d := INF
        for a in conectado:
            var pa := Vector2(salas[a]["centro"])
            for b in restantes:
                var d := pa.distance_squared_to(Vector2(salas[b]["centro"]))
                if d < melhor_d:
                    melhor_d = d
                    melhor_a = a
                    melhor_b = b
        _cavar_corredor(salas[melhor_a]["centro"], salas[melhor_b]["centro"])
        conectado.append(melhor_b)
        restantes.erase(melhor_b)
    # Laços extras deixam a caverna mais aberta, ramificada e cheia de rotas táticas.
    for i in 7:
        var a := _rng.randi_range(0, n - 1)
        var b := _rng.randi_range(0, n - 1)
        if a != b:
            _cavar_corredor(salas[a]["centro"], salas[b]["centro"])


func _cavar_corredor(a: Vector2i, b: Vector2i) -> void:
    var atual := a
    var horizontal := _rng.randf() < 0.5
    var largo := _rng.randf() < 0.68
    var passos := 0
    while atual != b and passos < 900:
        passos += 1
        var dx := signi(b.x - atual.x)
        var dy := signi(b.y - atual.y)
        var dir := Vector2i.ZERO
        if horizontal:
            if dx != 0:
                dir = Vector2i(dx, 0)
            elif dy != 0:
                dir = Vector2i(0, dy)
                horizontal = false
        else:
            if dy != 0:
                dir = Vector2i(0, dy)
            elif dx != 0:
                dir = Vector2i(dx, 0)
                horizontal = true
        if dir == Vector2i.ZERO:
            break
        atual += dir
        _cavar(atual.x, atual.y)
        var lado := Vector2i(dir.y, dir.x)
        if largo or _rng.randf() < 0.32:
            _cavar(atual.x + lado.x, atual.y + lado.y)
        if largo and _rng.randf() < 0.25:
            _cavar(atual.x - lado.x, atual.y - lado.y)


func _cavar_becos() -> void:
    var bordas: Array = []
    for y in range(MARGEM, altura - MARGEM):
        for x in range(MARGEM, largura - MARGEM):
            var c := Vector2i(x, y)
            if get_celula(c) != Celula.CHAO:
                continue
            for d in DIRS:
                var viz := c + d
                if _dentro_margem(viz) and get_celula(viz) == Celula.ROCHA:
                    bordas.append([c, d])
                    break
    if bordas.is_empty():
        return
    for i in 9:
        var par: Array = bordas[_rng.randi_range(0, bordas.size() - 1)]
        var c: Vector2i = par[0]
        var dir: Vector2i = par[1]
        var comprimento := _rng.randi_range(8, 17)
        for j in comprimento:
            if _rng.randf() < 0.24:
                dir = _girar(dir)
            var prox := c + dir
            if not _dentro_margem(prox):
                break
            if get_celula(prox) != Celula.ROCHA:
                break
            _cavar(prox.x, prox.y)
            c = prox
            if _rng.randf() < 0.08:
                var lado := Vector2i(dir.y, dir.x)
                if _rng.randf() < 0.5:
                    lado = -lado
                _cavar(prox.x + lado.x, prox.y + lado.y)
        if _rng.randf() < 0.62:
            _cavar_bolsao(c)
            acampamentos.append(c)


func _cavar_bolsao(centro: Vector2i) -> void:
    for dy in range(-1, 2):
        for dx in range(-1, 2):
            if absi(dx) == 1 and absi(dy) == 1:
                continue
            _cavar(centro.x + dx, centro.y + dy)
    _cavar(centro.x - 1, centro.y)
    _cavar(centro.x + 1, centro.y)


func _girar(dir: Vector2i) -> Vector2i:
    if dir == Vector2i.UP or dir == Vector2i.DOWN:
        return Vector2i.LEFT if _rng.randf() < 0.5 else Vector2i.RIGHT
    return Vector2i.UP if _rng.randf() < 0.5 else Vector2i.DOWN


func _cavar(x: int, y: int) -> void:
    if not _dentro_margem(Vector2i(x, y)):
        return
    celulas[y * largura + x] = Celula.CHAO


func _dentro_margem(c: Vector2i) -> bool:
    return c.x >= MARGEM and c.y >= MARGEM and c.x < largura - MARGEM and c.y < altura - MARGEM


# ---------------------------------------------------------------- povoamento

func _escolher_spawn_e_portais() -> void:
    var n := salas.size()
    sala_spawn = _rng.randi_range(0, n - 1)
    spawn = _celula_chao_proxima(salas[sala_spawn]["centro"])

    var dist_spawn: Array[float] = []
    for i in n:
        dist_spawn.append(Vector2(salas[i]["centro"]).distance_to(Vector2(spawn)))

    var azul := -1
    var opcoes: Array[int] = []
    for i in n:
        if i != sala_spawn and dist_spawn[i] >= 45.0:
            opcoes.append(i)
    if opcoes.is_empty():
        for i in n:
            if i == sala_spawn:
                continue
            if azul == -1 or dist_spawn[i] > dist_spawn[azul]:
                azul = i
    else:
        azul = opcoes[_rng.randi_range(0, opcoes.size() - 1)]
    portal_azul = _celula_chao_proxima(salas[azul]["centro"])

    var vermelho := -1
    var opcoes_red: Array[int] = []
    for i in n:
        if i == sala_spawn or i == azul:
            continue
        var d_spawn := Vector2(salas[i]["centro"]).distance_to(Vector2(spawn))
        var d_azul := Vector2(salas[i]["centro"]).distance_to(Vector2(portal_azul))
        if d_spawn >= 28.0 and d_azul >= 20.0:
            opcoes_red.append(i)
    if opcoes_red.is_empty():
        var melhor := 0.0
        for i in n:
            if i == sala_spawn or i == azul:
                continue
            var d := minf(Vector2(salas[i]["centro"]).distance_to(Vector2(spawn)), Vector2(salas[i]["centro"]).distance_to(Vector2(portal_azul)))
            if d > melhor:
                melhor = d
                vermelho = i
        if vermelho == -1:
            vermelho = azul
    else:
        vermelho = opcoes_red[_rng.randi_range(0, opcoes_red.size() - 1)]
    portal_vermelho = _celula_chao_proxima(salas[vermelho]["centro"])
    if portal_vermelho == portal_azul:
        portal_vermelho = _celula_chao_proxima(portal_azul + Vector2i(2, 0))


func _escolher_fenda() -> void:
    var opcoes: Array[int] = []
    for i in salas.size():
        if i == sala_spawn:
            continue
        var d := Vector2(salas[i]["centro"]).distance_to(Vector2(spawn))
        if d >= 14.0:
            opcoes.append(i)
    if opcoes.is_empty():
        sala_fenda = 0 if salas.size() > 1 else -1
    else:
        sala_fenda = opcoes[_rng.randi_range(0, opcoes.size() - 1)]
    if sala_fenda >= 0:
        celula_fenda = _celula_chao_proxima(salas[sala_fenda]["centro"])
        if celula_fenda == spawn or celula_fenda == portal_azul or celula_fenda == portal_vermelho:
            for d in DIRS:
                var alternativa := celula_fenda + d
                if eh_andavel(alternativa) and alternativa != spawn and alternativa != portal_azul and alternativa != portal_vermelho:
                    celula_fenda = alternativa
                    break


func _espalhar_estalagmites() -> void:
    estalagmites.clear()
    var reservadas: Array[Vector2i] = [spawn, portal_azul, portal_vermelho]
    for y in range(MARGEM, altura - MARGEM):
        for x in range(MARGEM, largura - MARGEM):
            var c := Vector2i(x, y)
            if get_celula(c) != Celula.CHAO:
                continue
            if not _vizinhanca_aberta(c):
                continue
            if not _dentro_de_sala(c):
                continue
            if _perto_de_reservada(c, reservadas, 4.5):
                continue
            if _perto_de_estalagmite(c, 2):
                continue
            if _rng.randf() > 0.058:
                continue
            definir(c, Celula.ESTALAGMITE)
            estalagmites.append(c)
    # Pequenos aglomerados junto às paredes dão volume à caverna.
    for i in 26:
        if estalagmites.is_empty():
            break
        var base: Vector2i = estalagmites[_rng.randi_range(0, estalagmites.size() - 1)]
        for k in 2:
            var alvo := base + DIRS[_rng.randi_range(0, 3)] * _rng.randi_range(1, 2)
            if not _dentro_margem(alvo) or get_celula(alvo) != Celula.CHAO:
                continue
            if not _vizinhanca_aberta(alvo) or _perto_de_reservada(alvo, reservadas, 4.5):
                continue
            if _perto_de_estalagmite(alvo, 1):
                continue
            definir(alvo, Celula.ESTALAGMITE)
            estalagmites.append(alvo)


func _remover_estalagmites() -> void:
    for c in estalagmites:
        definir(c, Celula.CHAO)
    estalagmites.clear()


func _vizinhanca_aberta(c: Vector2i) -> bool:
    for dy in range(-1, 2):
        for dx in range(-1, 2):
            if dx == 0 and dy == 0:
                continue
            if get_celula(c + Vector2i(dx, dy)) != Celula.CHAO:
                return false
    return true


func _perto_de_estalagmite(c: Vector2i, raio: int) -> bool:
    for e in estalagmites:
        if absi(e.x - c.x) <= raio and absi(e.y - c.y) <= raio:
            return true
    return false


func _perto_de_reservada(c: Vector2i, reservadas: Array[Vector2i], raio: float) -> bool:
    for r in reservadas:
        if Vector2(c).distance_to(Vector2(r)) < raio:
            return true
    return false


func _dentro_de_sala(c: Vector2i) -> bool:
    for s in salas:
        var r: Rect2i = s["ret"]
        if r.has_point(c):
            return true
    return false


func _validar() -> bool:
    if salas.size() < 10:
        return false
    if get_celula(spawn) != Celula.CHAO:
        return false
    if get_celula(portal_azul) != Celula.CHAO or get_celula(portal_vermelho) != Celula.CHAO:
        return false
    if Vector2(portal_azul).distance_to(Vector2(spawn)) < 44.0:
        return false
    var vistos := _flood(spawn)
    for s in salas:
        var centro: Vector2i = _celula_chao_proxima(s["centro"])
        if not _alcancavel(vistos, centro):
            return false
    return _alcancavel(vistos, portal_azul) and _alcancavel(vistos, portal_vermelho)


func _alcancavel(vistos: PackedByteArray, c: Vector2i) -> bool:
    if c.x < 0 or c.y < 0 or c.x >= largura or c.y >= altura:
        return false
    return vistos[c.y * largura + c.x] == 1


func _flood(origem: Vector2i) -> PackedByteArray:
    var vistos := PackedByteArray()
    vistos.resize(largura * altura)
    vistos.fill(0)
    if get_celula(origem) != Celula.CHAO:
        return vistos
    var fila: Array[Vector2i] = [origem]
    vistos[origem.y * largura + origem.x] = 1
    var i := 0
    while i < fila.size():
        var c := fila[i]
        i += 1
        for d in DIRS:
            var n := c + d
            if n.x < 0 or n.y < 0 or n.x >= largura or n.y >= altura:
                continue
            var idx := n.y * largura + n.x
            if vistos[idx] == 1:
                continue
            if celulas[idx] != Celula.CHAO:
                continue
            vistos[idx] = 1
            fila.append(n)
    return vistos


func _calcular_campo_borda() -> void:
    var total := largura * altura
    campo_borda.resize(total)
    var dist := PackedInt32Array()
    dist.resize(total)
    dist.fill(-1)
    var fila: Array[Vector2i] = []
    for y in altura:
        for x in largura:
            var idx := y * largura + x
            if celulas[idx] != Celula.ROCHA:
                dist[idx] = 0
                fila.append(Vector2i(x, y))
    var i := 0
    while i < fila.size():
        var c := fila[i]
        i += 1
        var base := dist[c.y * largura + c.x]
        for d in DIRS:
            var n := c + d
            if n.x < 0 or n.y < 0 or n.x >= largura or n.y >= altura:
                continue
            var idx := n.y * largura + n.x
            if dist[idx] != -1:
                continue
            dist[idx] = base + 1
            fila.append(n)
    for idx in total:
        if dist[idx] <= 0:
            campo_borda[idx] = -0.5
        else:
            campo_borda[idx] = float(dist[idx]) - 0.5


# ---------------------------------------------------------------- consultas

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


func mundo_para_celula(p: Vector2) -> Vector2i:
    return Vector2i(floori(p.x / Consts.TILE), floori(p.y / Consts.TILE))


func tem_linha_visao(a: Vector2i, b: Vector2i) -> bool:
    # Bresenham: rocha e estalagmite bloqueiam a linha de visao.
    var dx := absi(b.x - a.x)
    var dy := absi(b.y - a.y)
    var sx := 1 if a.x < b.x else -1
    var sy := 1 if a.y < b.y else -1
    var erro := dx - dy
    var x := a.x
    var y := a.y
    while true:
        if x == b.x and y == b.y:
            return true
        if not (x == a.x and y == a.y) and bloqueia_visao(Vector2i(x, y)):
            return false
        var e2 := 2 * erro
        if e2 > -dy:
            erro -= dy
            x += sx
        if e2 < dx:
            erro += dx
            y += sy
    return true


func valor_rocha(p: Vector2) -> float:
    # Campo de distância suavizado (positivo = rocha), amostrado bilinearmente.
    var gx := p.x - 0.5
    var gy := p.y - 0.5
    var x0 := clampi(int(floor(gx)), 0, largura - 1)
    var y0 := clampi(int(floor(gy)), 0, altura - 1)
    var x1 := mini(x0 + 1, largura - 1)
    var y1 := mini(y0 + 1, altura - 1)
    var fx := clampf(gx - float(x0), 0.0, 1.0)
    var fy := clampf(gy - float(y0), 0.0, 1.0)
    var v00 := campo_borda[y0 * largura + x0]
    var v10 := campo_borda[y0 * largura + x1]
    var v01 := campo_borda[y1 * largura + x0]
    var v11 := campo_borda[y1 * largura + x1]
    return lerpf(lerpf(v00, v10, fx), lerpf(v01, v11, fx), fy)


func ruido_borda(p: Vector2) -> float:
    var n1 := NoiseUtil.fbm(p.x * 0.55, p.y * 0.55, 7) - 0.5
    var n2 := NoiseUtil.fbm(p.x * 1.7, p.y * 1.7, 19) - 0.5
    return n1 * 0.34 + n2 * 0.12


func _celula_chao_proxima(p: Vector2i) -> Vector2i:
    if eh_andavel(p):
        return p
    for raio in range(1, 16):
        for dy in range(-raio, raio + 1):
            for dx in range(-raio, raio + 1):
                var c := p + Vector2i(dx, dy)
                if eh_andavel(c):
                    return c
    return p


func total_chao() -> int:
    var total := 0
    for v in celulas:
        if v != Celula.ROCHA:
            total += 1
    return total


func _gerar_luz_natural() -> void:
    claraboias.clear()
    luz_natural.resize(largura * altura)
    luz_natural.fill(0.0)
    var usadas := {}
    # Garante uma fenda de luz suave na sala inicial ou adjacente para apresentar a ambientação.
    if sala_spawn >= 0 and sala_spawn < salas.size():
        var centro_sp := _celula_chao_proxima(Vector2i(salas[sala_spawn]["centro"]) + Vector2i(1, -1))
        if eh_andavel(centro_sp):
            claraboias.append({
                "celula": centro_sp,
                "raio": 4.8,
                "tipo": "claraboia",
            })
            usadas[sala_spawn] = true
    for i in salas.size():
        if usadas.has(i):
            continue
        var sala: Dictionary = salas[i]
        var eh_aberta := bool(sala.get("aberta", false))
        if eh_aberta:
            var r: Rect2i = sala["ret"]
            var c1 := _celula_chao_proxima(Vector2i(sala["centro"]))
            if eh_andavel(c1):
                claraboias.append({
                    "celula": c1,
                    "raio": _rng.randf_range(5.0, 6.8),
                    "tipo": "claraboia",
                })
            if r.size.x >= 13 or r.size.y >= 11:
                var desloc := Vector2i(_rng.randi_range(-3, 3), _rng.randi_range(-2, 2))
                var c2 := _celula_chao_proxima(Vector2i(sala["centro"]) + desloc)
                if eh_andavel(c2) and c2.distance_to(c1) >= 3.0:
                    claraboias.append({
                        "celula": c2,
                        "raio": _rng.randf_range(3.6, 5.0),
                        "tipo": "musgo_luminescente" if _rng.randf() < 0.45 else "claraboia",
                    })
        elif _rng.randf() < 0.28:
            var cm := _celula_chao_proxima(Vector2i(sala["centro"]))
            if eh_andavel(cm):
                claraboias.append({
                    "celula": cm,
                    "raio": _rng.randf_range(3.2, 4.4),
                    "tipo": "musgo_luminescente",
                })

    for cl in claraboias:
        var origem: Vector2i = cl["celula"]
        var raio := float(cl["raio"])
        var ri := int(ceilf(raio))
        for dy in range(-ri, ri + 1):
            for dx in range(-ri, ri + 1):
                var c := origem + Vector2i(dx, dy)
                if c.x < 0 or c.y < 0 or c.x >= largura or c.y >= altura:
                    continue
                var dist := Vector2(dx, dy).length()
                if dist > raio:
                    continue
                if not tem_linha_visao(origem, c):
                    continue
                var intensidade := clampf(1.0 - (dist / raio), 0.0, 1.0)
                var idx := c.y * largura + c.x
                if intensidade > luz_natural[idx]:
                    luz_natural[idx] = intensidade


func luz_natural_em(c: Vector2i) -> float:
    if c.x < 0 or c.y < 0 or c.x >= largura or c.y >= altura:
        return 0.0
    if luz_natural.size() != largura * altura:
        return 0.0
    return luz_natural[c.y * largura + c.x]


func iluminado_naturalmente(c: Vector2i) -> bool:
    return luz_natural_em(c) >= 0.22


func eh_area_aberta(c: Vector2i) -> bool:
    if not eh_andavel(c):
        return false
    var livres := 0
    for dy in range(-1, 2):
        for dx in range(-1, 2):
            if eh_andavel(c + Vector2i(dx, dy)):
                livres += 1
    return livres >= 7


# ---------------------------------------------------------------- geração da Floresta Sombria (Andar 2)

func _gerar_floresta_garantida(semente_run: int) -> void:
    _preparar(semente_run + 4201)
    var cx := int(largura * 0.5)
    var cy := int(altura * 0.5)
    pedestal = Vector2i(cx, cy)

    # 1. Clareira Central do Pedestal (ampla e circular)
    var ret_centro := Rect2i(cx - 8, cy - 8, 17, 17)
    salas.append({"ret": ret_centro, "centro": pedestal, "aberta": true, "central": true})
    _cavar_clareira_organica(pedestal, 8.5)

    # 2. 8 Clareiras periféricas distribuídas ao redor, todas convergindo para a Clareira Central
    var anel_raio := 23.0
    var centros_perifericos: Array[Vector2i] = []
    for i in 8:
        var ang := (TAU * float(i) / 8.0) + _rng.randf_range(-0.18, 0.18)
        var r_dist := anel_raio + _rng.randf_range(-3.0, 4.0)
        var px := clampi(roundi(float(cx) + cos(ang) * r_dist), MARGEM + 7, largura - MARGEM - 8)
        var py := clampi(roundi(float(cy) + sin(ang) * r_dist), MARGEM + 7, altura - MARGEM - 8)
        var centro_c := Vector2i(px, py)
        var raio_c := _rng.randf_range(5.2, 7.2)
        var ri := int(ceilf(raio_c))
        salas.append({
            "ret": Rect2i(px - ri, py - ri, ri * 2 + 1, ri * 2 + 1),
            "centro": centro_c,
            "aberta": true,
        })
        _cavar_clareira_organica(centro_c, raio_c)
        centros_perifericos.append(centro_c)

    # 3. Trilhas sinuosas conectando cada clareira vizinha (anel externo) E convergindo ao Pedestal Central
    for i in centros_perifericos.size():
        var a: Vector2i = centros_perifericos[i]
        var b: Vector2i = centros_perifericos[(i + 1) % centros_perifericos.size()]
        _cavar_trilha_floresta(a, b, 1)
        _cavar_trilha_floresta(a, pedestal, 2 if i % 2 == 0 else 1)

    # 4. Garante entorno imediato do Pedestal 100% livre (incluindo as 4 células cardeais N/S/L/O)
    for dy in range(-3, 4):
        for dx in range(-3, 4):
            _cavar(pedestal.x + dx, pedestal.y + dy)
    pedestal_cardeais = {
        "N": pedestal + Vector2i(0, -1),
        "S": pedestal + Vector2i(0, 1),
        "L": pedestal + Vector2i(1, 0),
        "O": pedestal + Vector2i(-1, 0),
    }

    # 5. Spawn na clareira sul (índice 2 => sin ~ +1), Portais nas clareiras norte/leste
    spawn = centros_perifericos[2]
    sala_spawn = 3
    portal_azul = centros_perifericos[6]
    portal_vermelho = centros_perifericos[0]
    celula_fenda = Vector2i(-1, -1)
    sala_fenda = -1

    # Garante pontos de acampamento (fogueiras seguras) em 3 clareiras laterais
    for idx_ac: int in [1, 4, 7]:
        if idx_ac < centros_perifericos.size():
            acampamentos.append(centros_perifericos[idx_ac])

    # 6. Pequenos troncos caídos / pedras musgosas decorativas sem bloquear caminhos críticos
    var protegidas := {spawn: true, portal_azul: true, portal_vermelho: true, pedestal: true}
    for k in pedestal_cardeais:
        protegidas[Vector2i(pedestal_cardeais[k])] = true
    for _obs in 28:
        var ox := _rng.randi_range(MARGEM + 2, largura - MARGEM - 3)
        var oy := _rng.randi_range(MARGEM + 2, altura - MARGEM - 3)
        var oc := Vector2i(ox, oy)
        if protegidas.has(oc) or get_celula(oc) != Celula.CHAO:
            continue
        if Vector2(oc).distance_to(Vector2(pedestal)) < 5.5 or Vector2(oc).distance_to(Vector2(spawn)) < 4.5:
            continue
        if eh_area_aberta(oc):
            celulas[oy * largura + ox] = Celula.ESTALAGMITE
            estalagmites.append(oc)

    # 7. Luz natural plena de floresta aberta em todas as clareiras
    for y in altura:
        for x in largura:
            if celulas[y * largura + x] == Celula.CHAO:
                luz_natural[y * largura + x] = 0.85
    _calcular_campo_borda()


func _cavar_clareira_organica(centro: Vector2i, raio: float) -> void:
    var ri := int(ceilf(raio)) + 2
    for dy in range(-ri, ri + 1):
        for dx in range(-ri, ri + 1):
            var nx := centro.x + dx
            var ny := centro.y + dy
            if nx <= MARGEM or ny <= MARGEM or nx >= largura - MARGEM - 1 or ny >= altura - MARGEM - 1:
                continue
            var dist := Vector2(float(dx), float(dy)).length()
            var ruido := (NoiseUtil.fbm(float(nx) * 0.20 + float(semente % 97), float(ny) * 0.20, 4) - 0.5) * 2.4
            if dist <= raio + ruido:
                _cavar(nx, ny)


func _cavar_trilha_floresta(origem: Vector2i, destino: Vector2i, largura_extra: int = 1) -> void:
    var atual := Vector2(origem)
    var alvo := Vector2(destino)
    var passos := int(atual.distance_to(alvo) * 2.2) + 8
    var perp := (alvo - atual).normalized().rotated(PI * 0.5)
    var fase := _rng.randf_range(0.0, TAU)
    for i in range(passos + 1):
        var t := float(i) / maxf(1.0, float(passos))
        var base := atual.lerp(alvo, t)
        var curva := sin(t * PI) * sin(t * PI * 2.0 + fase) * 2.4
        var p := base + perp * curva
        var gx := clampi(roundi(p.x), MARGEM + 1, largura - MARGEM - 2)
        var gy := clampi(roundi(p.y), MARGEM + 1, altura - MARGEM - 2)
        for dy in range(-largura_extra, largura_extra + 1):
            for dx in range(-largura_extra, largura_extra + 1):
                if absf(float(dx)) + absf(float(dy)) <= float(largura_extra) + 0.6:
                    _cavar(gx + dx, gy + dy)

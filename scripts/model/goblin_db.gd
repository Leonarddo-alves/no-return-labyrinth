class_name GoblinDB
extends RefCounted
## Familia Goblin do Andar 1: variantes, escala por dificuldade e povoamento da caverna.

const ESCALA_POR_DIFICULDADE := {
    "muito_facil": 0.75,
    "facil": 1.0,
    "normal": 1.2,
    "dificil": 1.4,
    "muito_dificil": 1.6,
}

const VARIANTES := {
    "comum": {
        "nome": "Goblin Comum",
        "mutacao": "Base",
        "hp": 26.0,
        "dano": 5.0,
        "esquiva": 6,
        "xp": 30,
        "cor": Color(0.360, 0.520, 0.280),
    },
    "arqueiro": {
        "nome": "Goblin Arqueiro",
        "mutacao": "Comum",
        "hp": 20.0,
        "dano": 6.0,
        "esquiva": 9,
        "xp": 50,
        "cor": Color(0.440, 0.560, 0.320),
    },
    "cacador": {
        "nome": "Goblin Caçador",
        "mutacao": "Raro",
        "hp": 24.0,
        "dano": 5.0,
        "esquiva": 8,
        "xp": 80,
        "cor": Color(0.520, 0.440, 0.260),
    },
    "xama": {
        "nome": "Goblin Xamã",
        "mutacao": "Épico",
        "hp": 18.0,
        "dano": 3.0,
        "esquiva": 7,
        "xp": 120,
        "cor": Color(0.520, 0.380, 0.640),
    },
    "hobgoblin": {
        "nome": "Hobgoblin",
        "mutacao": "Lendário",
        "hp": 430.0,
        "dano": 12.0,
        "esquiva": 5,
        "xp": 220,
        "cor": Color(0.640, 0.340, 0.280),
    },
}

const ORDEM_VARIANTES := ["comum", "arqueiro", "cacador", "xama", "hobgoblin"]

## Partes do corpo e frações de vida da criatura usadas na tela de combate.
const PARTES := {
    "comum": [
        {"id": "braco_adaga", "nome": "Braço da Adaga", "tipo": "braco", "frac": 0.38, "arma": true},
        {"id": "pernas", "nome": "Pernas", "tipo": "pernas", "frac": 0.42},
        {"id": "tronco", "nome": "Tronco", "tipo": "tronco", "frac": 0.85},
        {"id": "cabeca", "nome": "Cabeça", "tipo": "cabeca", "frac": 0.35},
    ],
    "arqueiro": [
        {"id": "braco_arco", "nome": "Braço do Arco", "tipo": "braco", "frac": 0.40, "arma": true},
        {"id": "pernas", "nome": "Pernas", "tipo": "pernas", "frac": 0.42},
        {"id": "tronco", "nome": "Tronco", "tipo": "tronco", "frac": 0.82},
        {"id": "cabeca", "nome": "Cabeça", "tipo": "cabeca", "frac": 0.32},
    ],
    "cacador": [
        {"id": "mao_armadilhas", "nome": "Mão das Armadilhas", "tipo": "mao", "frac": 0.30, "arma": true},
        {"id": "braco_faca", "nome": "Braço da Faca", "tipo": "braco", "frac": 0.38, "arma": true},
        {"id": "pernas", "nome": "Pernas", "tipo": "pernas", "frac": 0.42},
        {"id": "tronco", "nome": "Tronco", "tipo": "tronco", "frac": 0.84},
        {"id": "cabeca", "nome": "Cabeça", "tipo": "cabeca", "frac": 0.33},
    ],
    "xama": [
        {"id": "braco_cajado", "nome": "Braço do Cajado", "tipo": "braco", "frac": 0.42, "arma": true},
        {"id": "cabeca", "nome": "Cabeça", "tipo": "cabeca", "frac": 0.34},
        {"id": "tronco", "nome": "Tronco", "tipo": "tronco", "frac": 0.90},
    ],
    "hobgoblin": [
        {"id": "braco_clava", "nome": "Braço da Clava", "tipo": "braco", "frac": 0.26, "arma": true},
        {"id": "braco_escudo", "nome": "Braço do Escudo", "tipo": "braco", "frac": 0.27, "arma": true},
        {"id": "pernas", "nome": "Pernas", "tipo": "pernas", "frac": 0.27},
        {"id": "tronco", "nome": "Tronco", "tipo": "tronco", "frac": 1.00},
        {"id": "cabeca", "nome": "Cabeça", "tipo": "cabeca", "frac": 0.42},
    ],
}


static func partes_de(variante: String) -> Array:
    var base: Array = PARTES.get(variante, PARTES["comum"])
    var lista: Array = []
    for parte in base:
        lista.append(parte.duplicate(true))
    return lista


static func escala_de(dificuldade_id: String) -> float:
    return float(ESCALA_POR_DIFICULDADE.get(dificuldade_id, 1.0))


static func dados(variante: String) -> Dictionary:
    return VARIANTES.get(variante, VARIANTES["comum"])


static func nome(variante: String) -> String:
    return String(dados(variante).get("nome", "Goblin"))


static func criar(variante: String, escala: float) -> Inimigo:
    var d := dados(variante)
    var inimigo := Inimigo.new()
    inimigo.variante = variante
    inimigo.nome = String(d.get("nome", "Goblin"))
    inimigo.mutacao = String(d.get("mutacao", "Base"))
    inimigo.hp_maximo = maxf(1.0, roundf(float(d.get("hp", 10.0)) * escala))
    inimigo.hp = inimigo.hp_maximo
    inimigo.dano = float(d.get("dano", 3.0)) * escala
    inimigo.esquiva = int(d.get("esquiva", 5))
    inimigo.xp = int(d.get("xp", 30))
    inimigo.cor = d.get("cor", Color(0.36, 0.52, 0.28))
    inimigo.armadilhas_restantes = 2 if variante == "cacador" else 0
    return inimigo


static func povoar(mapa: Caverna, rng: RandomNumberGenerator, dificuldade_id: String) -> Dictionary:
    var escala := escala_de(dificuldade_id)
    var inimigos: Array[Inimigo] = []
    var armadilhas: Array[Armadilha] = []
    var ocupadas := {}
    ocupadas[mapa.spawn] = true
    ocupadas[mapa.portal_azul] = true
    ocupadas[mapa.portal_vermelho] = true
    if mapa.celula_fenda.x >= 0:
        ocupadas[mapa.celula_fenda] = true

    var centros: Array[Vector2i] = []
    for i in mapa.salas.size():
        if i == mapa.sala_spawn:
            continue
        var centro: Vector2i = mapa.salas[i]["centro"]
        if Vector2(centro).distance_to(Vector2(mapa.spawn)) < 12.0:
            continue
        centros.append(centro)
    if centros.is_empty():
        return {"inimigos": inimigos, "armadilhas": armadilhas}

    _embaralhar(centros, rng)
    var indice := 0

    # Bandos de goblins comuns correndo em grupos de 2 a 3.
    for _g in 7:
        var centro: Vector2i = centros[indice % centros.size()]
        indice += 1
        for _k in rng.randi_range(2, 3):
            var c := celula_livre(mapa, centro, ocupadas, rng, 4)
            if c.x < 0:
                continue
            var goblin := criar("comum", escala)
            goblin.celula = c
            ocupadas[c] = true
            inimigos.append(goblin)

    var plano := [
        ["arqueiro", 5],
        ["cacador", 3],
        ["xama", 2],
        ["hobgoblin", rng.randi_range(1, 2)],
    ]
    for item in plano:
        var variante: String = item[0]
        var quantidade: int = int(item[1])
        for _k in quantidade:
            var centro: Vector2i = centros[indice % centros.size()]
            indice += 1
            var c := celula_livre(mapa, centro, ocupadas, rng, 3)
            if c.x < 0:
                continue
            var inimigo := criar(variante, escala)
            inimigo.celula = c
            ocupadas[c] = true
            inimigos.append(inimigo)
            if variante == "cacador":
                for _t in 2:
                    var ct := celula_livre(mapa, centro, ocupadas, rng, 6)
                    if ct.x < 0:
                        continue
                    var armadilha := Armadilha.new()
                    armadilha.celula = ct
                    armadilha.tipo = "sangramento" if rng.randf() < 0.55 else "fratura"
                    ocupadas[ct] = true
                    armadilhas.append(armadilha)

    return {"inimigos": inimigos, "armadilhas": armadilhas}


static func celula_livre(mapa: Caverna, centro: Vector2i, ocupadas: Dictionary, rng: RandomNumberGenerator, raio: int) -> Vector2i:
    for _tentativa in 60:
        var c := centro + Vector2i(rng.randi_range(-raio, raio), rng.randi_range(-raio, raio))
        if not mapa.eh_andavel(c):
            continue
        if ocupadas.has(c):
            continue
        if Vector2(c).distance_to(Vector2(mapa.spawn)) < 10.0:
            continue
        if c == mapa.portal_azul or c == mapa.portal_vermelho or c == mapa.celula_fenda:
            continue
        return c
    return Vector2i(-1, -1)


static func _embaralhar(lista: Array[Vector2i], rng: RandomNumberGenerator) -> void:
    for i in range(lista.size() - 1, 0, -1):
        var j := rng.randi_range(0, i)
        var temp := lista[i]
        lista[i] = lista[j]
        lista[j] = temp

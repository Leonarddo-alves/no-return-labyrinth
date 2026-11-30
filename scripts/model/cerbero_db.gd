class_name CerberoDB
extends RefCounted
## Cérberus da Caverna: o boss opcional do Andar 1 (gatilho oculto no Dia 7).

const VARIANTE := "cerbero"

const DADOS := {
    "nome": "Cérbero da Caverna",
    "mutacao": "Boss do Andar",
    "hp": 1000.0,
    "dano": 13.0,
    "esquiva": 6,
    "xp": 500,
    "cor": Color(0.520, 0.240, 0.220),
}

## As três cabeças regeneram 2 turnos inimigos depois de cortadas.
## Enquanto qualquer cabeça estiver ativa, o Corpo recebe -50% de dano.
## Neutralizar todas as 3 cabeças ao mesmo tempo expõe o Corpo (+50% de dano).
## Destruir o Corpo mata; as cabeças sozinhas nunca matam.
const PARTES := [
    {"id": "cabeca_rubra", "nome": "Cabeça Rubra", "tipo": "cabeca", "frac": 0.18},
    {"id": "cabeca_putrida", "nome": "Cabeça Pútrida", "tipo": "cabeca", "frac": 0.18},
    {"id": "cabeca_sombria", "nome": "Cabeça Sombria", "tipo": "cabeca", "frac": 0.18},
    {"id": "patas", "nome": "Patas", "tipo": "pernas", "frac": 0.28},
    {"id": "corpo", "nome": "Corpo", "tipo": "tronco", "frac": 1.00},
]

const CABECAS := ["cabeca_rubra", "cabeca_putrida", "cabeca_sombria"]


static func criar(escala: float) -> Inimigo:
    var inimigo := Inimigo.new()
    inimigo.variante = VARIANTE
    inimigo.nome = String(DADOS["nome"])
    inimigo.mutacao = String(DADOS["mutacao"])
    inimigo.hp_maximo = maxf(1.0, roundf(float(DADOS["hp"]) * escala))
    inimigo.hp = inimigo.hp_maximo
    inimigo.dano = float(DADOS["dano"]) * escala
    inimigo.esquiva = int(DADOS["esquiva"])
    inimigo.xp = int(DADOS["xp"])
    inimigo.cor = DADOS["cor"]
    return inimigo


static func partes_de() -> Array:
    var lista: Array = []
    for parte in PARTES:
        lista.append(parte.duplicate(true))
    return lista


static func nomeado_aleatorio(rng: RandomNumberGenerator) -> String:
    return "coleira_ferro" if rng.randf() < 0.5 else "presa_trplice"
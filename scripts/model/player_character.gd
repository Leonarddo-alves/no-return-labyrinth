class_name PlayerCharacter
extends RefCounted
## Ficha modular do personagem. Só dados e fórmulas: nenhuma regra de cena aqui.

const CLASSE_SECRETA_VAZIA := "Nenhuma"

var classe_base := "Nenhuma"
var classe_secreta := CLASSE_SECRETA_VAZIA

var forca := 0
var vitalidade := 0
var agilidade := 0
var inteligencia := 0
var percepcao := 0

var hp_atual := 0.0
var estamina_atual := 0.0

var bonus_alcance_essencia := 0
var essencias_slots_max := Consts.ESSENCIAS_SLOTS
var essencias: Array = []

var em_combate := false
var possui_chave_fenda := false
var nivel := 1
var xp := 0
var bestiario_abatidos := {}
var reputacao := 0

var peso_atual := 0.0


static func criar(classe_id: String) -> PlayerCharacter:
    var personagem := PlayerCharacter.new()
    var dados := GameDB.classe(classe_id)
    personagem.classe_base = String(dados.get("nome", "Nenhuma"))
    personagem.classe_secreta = CLASSE_SECRETA_VAZIA
    personagem.forca = int(dados.get("for", 0))
    personagem.vitalidade = int(dados.get("vit", 0))
    personagem.agilidade = int(dados.get("agi", 0))
    personagem.inteligencia = int(dados.get("int", 0))
    personagem.percepcao = int(dados.get("per", 0))
    personagem.essencias_slots_max = Consts.ESSENCIAS_SLOTS
    personagem.essencias = []
    for i in personagem.essencias_slots_max:
        personagem.essencias.append(null)
    personagem.hp_atual = personagem.hp_maximo()
    personagem.estamina_atual = personagem.estamina_maxima()
    return personagem


func hp_maximo() -> float:
    return 60.0 + float(vitalidade) * 10.0


func estamina_maxima() -> float:
    return 40.0 + float(agilidade) * 6.0


func capacidade_peso() -> float:
    return 50.0 + float(forca) * 10.0


func alcance_base_turno() -> int:
    return mini(Consts.MOVIMENTO_TETO, 2 + int(floor(float(agilidade) / 2.0)))


func movimento_maximo_turno() -> int:
    return alcance_base_turno() + bonus_alcance_essencia


func atributos() -> Dictionary:
    return {
        "FOR": forca,
        "VIT": vitalidade,
        "AGI": agilidade,
        "INT": inteligencia,
        "PER": percepcao,
    }


func essencias_preenchidas() -> int:
    var total := 0
    for e in essencias:
        if e != null:
            total += 1
    return total

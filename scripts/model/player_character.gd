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

var ferimentos := {}
var pocoes := 3
var pontos_atributo := 0
var reducao_movimento := 0

var membros_intactos := {
    "braco_esq": true,
    "braco_dir": true,
    "perna_esq": true,
    "perna_dir": true,
}
var trauma_mutilacao := false
var panico_party_aura := false
var sangramento_grave := false

const NOMES_MEMBROS := {
    "braco_esq": "Braço Esquerdo",
    "braco_dir": "Braço Direito",
    "perna_esq": "Perna Esquerda",
    "perna_dir": "Perna Direita",
}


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
    var penalidade_pernas := (2 - pernas_intactas()) * 2
    return maxi(1, alcance_base_turno() + bonus_alcance_essencia - reducao_movimento - penalidade_pernas)


func membro_intacto(id: String) -> bool:
    return bool(membros_intactos.get(id, false))


func bracos_intactos() -> int:
    var total := 0
    for id in ["braco_esq", "braco_dir"]:
        if membro_intacto(id):
            total += 1
    return total


func pernas_intactas() -> int:
    var total := 0
    for id in ["perna_esq", "perna_dir"]:
        if membro_intacto(id):
            total += 1
    return total


func membros_perdidos() -> int:
    return 4 - bracos_intactos() - pernas_intactas()


func membros_lista_perdidos() -> Array[String]:
    var lista: Array[String] = []
    for id in ["braco_esq", "braco_dir", "perna_esq", "perna_dir"]:
        if not membro_intacto(id):
            lista.append(String(NOMES_MEMBROS[id]))
    return lista


func membros_texto() -> String:
    var perdidos := membros_lista_perdidos()
    if perdidos.is_empty():
        return "Todos intactos"
    return "AMPUTADO: " + " · ".join(perdidos)


func pode_usar_armas() -> bool:
    return bracos_intactos() >= 1


func multiplicador_dano_arma() -> float:
    var bracos := bracos_intactos()
    if bracos <= 0:
        return 0.0
    if bracos == 1:
        return 0.65
    return 1.0


func multiplicador_luz_tocha() -> float:
    var bracos := bracos_intactos()
    if bracos <= 0:
        return 0.45
    if bracos == 1:
        return 0.65
    return 1.0


func multiplicador_fuga() -> float:
    var pernas := pernas_intactas()
    if pernas <= 0:
        return 0.0
    if pernas == 1:
        return 0.5
    return 1.0


func amputar_membro(id: String) -> bool:
    if not membros_intactos.has(id) or not membro_intacto(id):
        return false
    membros_intactos[id] = false
    trauma_mutilacao = true
    panico_party_aura = true
    sangramento_grave = true
    aplicar_ferimento("sangramento", 12)
    return true


func estabilizar_trauma() -> void:
    if ferimentos.has("sangramento") and int(ferimentos.get("sangramento", 0)) > 0:
        return
    sangramento_grave = false
    trauma_mutilacao = false
    panico_party_aura = false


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


func xp_para_proximo() -> int:
    return 100 * nivel


func ganhar_xp(variante: String, valor_cheio: int) -> Dictionary:
    var conhecida := int(bestiario_abatidos.get(variante, 0))
    bestiario_abatidos[variante] = conhecida + 1
    var novo := conhecida == 0
    var ganho := valor_cheio if novo else 1
    xp += ganho
    var niveis := 0
    while xp >= xp_para_proximo():
        xp -= xp_para_proximo()
        nivel += 1
        pontos_atributo += 2
        hp_atual = minf(hp_maximo(), hp_atual + hp_maximo() * 0.25)
        estamina_atual = minf(estamina_maxima(), estamina_atual + estamina_maxima() * 0.25)
        niveis += 1
    return {"ganho": ganho, "novo": novo, "niveis": niveis}


func gastar_ponto(chave: String) -> bool:
    if pontos_atributo <= 0:
        return false
    match chave:
        "FOR":
            forca += 1
        "VIT":
            vitalidade += 1
            hp_atual = minf(hp_maximo(), hp_atual + 10.0)
        "AGI":
            agilidade += 1
            estamina_atual = minf(estamina_maxima(), estamina_atual + 6.0)
        "INT":
            inteligencia += 1
        "PER":
            percepcao += 1
        _:
            return false
    pontos_atributo -= 1
    return true


func tem_ferimento(id: String) -> bool:
    return ferimentos.has(id)


func aplicar_ferimento(id: String, turnos := 4) -> void:
    if id == "sangramento":
        ferimentos["sangramento"] = maxi(int(ferimentos.get("sangramento", 0)), turnos)
    elif id == "fratura":
        ferimentos["fratura"] = true
        reducao_movimento = 1
    elif id == "infeccao":
        ferimentos["infeccao"] = true


func curar_ferimento(id: String) -> bool:
    if id == "fratura":
        if not ferimentos.has("fratura"):
            return false
        ferimentos.erase("fratura")
        reducao_movimento = 0
        return true
    if ferimentos.has(id):
        ferimentos.erase(id)
        return true
    return false


func curar_ferimento_leve() -> String:
    for id in ["sangramento", "infeccao"]:
        if ferimentos.has(id):
            ferimentos.erase(id)
            return id
    return ""


func ferimentos_texto() -> String:
    var nomes: Array[String] = []
    if ferimentos.has("sangramento"):
        nomes.append("Sangramento Grave" if sangramento_grave else "Sangramento")
    if ferimentos.has("fratura"):
        nomes.append("Fratura")
    if ferimentos.has("infeccao"):
        nomes.append("Infecção")
    if nomes.is_empty():
        return "Nenhum"
    return " - ".join(nomes)

class_name PlayerCharacter
extends RefCounted
## Ficha modular do personagem. Só dados e fórmulas: nenhuma regra de cena aqui.

const CLASSE_SECRETA_VAZIA := "Nenhuma"
const CLASSE_SECRETA_QUIMERA := "Quimera"
const CUSTO_REMOCAO_BASE := 120

var classe_id := ""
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
var essencias_conhecidas: Dictionary = {}
var regen_fora_combate := 0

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

var inventario: Inventory = null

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


static func criar(classe_ref: String) -> PlayerCharacter:
    var personagem := PlayerCharacter.new()
    var dados := GameDB.classe(classe_ref)
    personagem.classe_id = classe_ref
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
    personagem.pocoes = 3
    personagem.inventario = Inventory.new()
    personagem.inventario.configurar_kit(classe_ref)
    if classe_ref == "mago" and personagem.inventario.contar("frasco_essencia") <= 0:
        personagem.inventario.adicionar("frasco_essencia", 1)
    personagem.atualizar_peso()
    personagem.hp_atual = personagem.hp_maximo()
    personagem.estamina_atual = personagem.estamina_maxima()
    return personagem


# ---------------------------------------------------------------- atributos

func atributo_base(chave: String) -> int:
    match chave:
        "FOR":
            return forca
        "VIT":
            return vitalidade
        "AGI":
            return agilidade
        "INT":
            return inteligencia
        "PER":
            return percepcao
    return 0


func bonus_equipamento() -> Dictionary:
    var total := {"FOR": 0, "VIT": 0, "AGI": 0, "INT": 0, "PER": 0}
    if inventario == null:
        return total
    for slot in ItemDB.SLOTS:
        var id := inventario.item_equipado(slot)
        if id == "":
            continue
        var b := ItemDB.bonus(id)
        for chave in b:
            if total.has(chave):
                total[chave] = int(total[chave]) + int(b[chave])
    return total


func atributo_efetivo(chave: String) -> int:
    return atributo_base(chave) + int(bonus_equipamento().get(chave, 0))


func hp_maximo() -> float:
    return 60.0 + float(atributo_efetivo("VIT")) * 10.0


func estamina_maxima() -> float:
    return 40.0 + float(atributo_efetivo("AGI")) * 6.0


func capacidade_peso() -> float:
    return 50.0 + float(atributo_efetivo("FOR")) * 10.0


func alcance_base_turno() -> int:
    return mini(Consts.MOVIMENTO_TETO, 2 + int(floor(float(atributo_efetivo("AGI")) / 2.0)))


func movimento_maximo_turno() -> int:
    var penalidade_pernas := (2 - pernas_intactas()) * 2
    var base := alcance_base_turno() + bonus_alcance_essencia - reducao_movimento - penalidade_pernas
    if sobrecarregado():
        base -= 2
    return maxi(1, base)


# ---------------------------------------------------------------- equipamento

func item_equipado(slot: String) -> String:
    if inventario == null:
        return ""
    return inventario.item_equipado(slot)


func tem_equipado(id: String) -> bool:
    if inventario == null:
        return false
    return inventario.tem_equipado(id)


func aptidao_penalizada() -> bool:
    if inventario == null:
        return false
    for slot in ItemDB.SLOTS:
        var id := inventario.item_equipado(slot)
        if id == "":
            continue
        var apt := ItemDB.aptidao(id)
        if apt.is_empty():
            continue
        var chave := String(apt.get("atributo", "FOR"))
        if atributo_efetivo(chave) < int(apt.get("valor", 0)):
            return true
    return false


func multiplicador_aptidao() -> float:
    return 0.85 if aptidao_penalizada() else 1.0


func tocha_na_mao() -> bool:
    return item_equipado("mao_secundaria") == "tocha"


func cobertura_luz() -> float:
    return 1.0 if tocha_na_mao() else 0.55


func reducao_sanidade_escuro() -> float:
    if tem_equipado("coleira_ferro"):
        return 0.5
    return 1.0


func revela_armadilhas() -> float:
    if inventario == null:
        return 0.0
    for slot in ItemDB.SLOTS:
        var id := inventario.item_equipado(slot)
        if id == "":
            continue
        var raio := float(ItemDB.dados(id).get("revela_armadilhas", 0.0))
        if raio > 0.0:
            return raio
    return 0.0


func olho_avaliador() -> int:
    return 6 if tem_equipado("presa_trplice") else 0


func intimidacao_bonus() -> int:
    if inventario == null:
        return 0
    var total := 0
    for slot in ItemDB.SLOTS:
        var id := inventario.item_equipado(slot)
        if id != "":
            total += int(ItemDB.dados(id).get("intimidacao", 0))
    return total


func avisa_fenda() -> bool:
    return tem_equipado("cajado_totemico")


func critico_sangramento() -> bool:
    return tem_equipado("presa_trplice")


# ---------------------------------------------------------------- mochila

func peso_mochila() -> float:
    if inventario == null:
        return 0.0
    return inventario.peso_mochila()


func atualizar_peso() -> void:
    peso_atual = peso_mochila()


func sobrecarregado() -> bool:
    return peso_atual > capacidade_peso()


func cansaco_extra_sobrecarga(multiplicador: float) -> float:
    if not sobrecarregado():
        return 0.0
    return 0.6 * multiplicador


func dreno_sanidade_amaldicoado() -> float:
    if inventario == null:
        return 0.0
    var total := 0.0
    for slot in ItemDB.SLOTS:
        if inventario.slot_amaldicoado(slot):
            total += 2.0
    return total


# ---------------------------------------------------------------- membros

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
    var base := 1.0
    if bracos <= 0:
        base = 0.45
    elif bracos == 1:
        base = 0.65
    return base * cobertura_luz()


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


func atributos_efetivos() -> Dictionary:
    var bonus := bonus_equipamento()
    return {
        "FOR": forca + int(bonus.get("FOR", 0)),
        "VIT": vitalidade + int(bonus.get("VIT", 0)),
        "AGI": agilidade + int(bonus.get("AGI", 0)),
        "INT": inteligencia + int(bonus.get("INT", 0)),
        "PER": percepcao + int(bonus.get("PER", 0)),
    }


# ---------------------------------------------------------------- essências

func essencias_preenchidas() -> int:
    var total := 0
    for e in essencias:
        if e != null:
            total += 1
    return total


func slots_livres() -> int:
    return essencias_slots_max - essencias_preenchidas()


func _indice_livre() -> int:
    for i in essencias.size():
        if essencias[i] == null:
            return i
    return -1


func quantidade_essencia(id: String) -> int:
    var total := 0
    for e in essencias:
        if e != null and String(e) == id:
            total += 1
    return total


func tem_essencia(id: String) -> bool:
    return quantidade_essencia(id) > 0


func essencia_em(slot: int) -> String:
    if slot < 0 or slot >= essencias.size() or essencias[slot] == null:
        return ""
    return String(essencias[slot])


func essencias_ativas() -> Array[Dictionary]:
    var lista: Array[Dictionary] = []
    for e in essencias:
        if e == null:
            continue
        var id := String(e)
        var ativa := EssenciaDB.ativa(id)
        if ativa.is_empty():
            continue
        lista.append({
            "id": id,
            "nome": String(ativa.get("nome", "")),
            "custo": float(ativa.get("custo", 0.0)),
            "dica": String(ativa.get("dica", "")),
            "extracao": EssenciaDB.extracao(id, self),
        })
    return lista


func conhece_essencia(id: String) -> bool:
    return bool(essencias_conhecidas.get(id, false))


func tem_passiva(nome_passiva: String) -> bool:
    for e in essencias:
        if e != null and EssenciaDB.passiva(String(e)) == nome_passiva:
            return true
    return false


func imune_panico() -> bool:
    return tem_essencia("cerbero")


func regenera_fora_combate() -> bool:
    return tem_essencia("cerbero")


func absorver_essencia(id: String) -> Dictionary:
    if not EssenciaDB.existe(id):
        return {"ok": false, "texto": "Essência desconhecida."}
    var livre := _indice_livre()
    if livre < 0:
        return {"ok": false, "texto": "Todos os slots estão selados. Só um Xamã na cidade remove essências."}
    var dados := EssenciaDB.dados(id)
    var bonus: Dictionary = dados.get("bonus", {})
    for chave in bonus:
        match chave:
            "FOR":
                forca += int(bonus[chave])
            "VIT":
                vitalidade += int(bonus[chave])
            "AGI":
                agilidade += int(bonus[chave])
            "INT":
                inteligencia += int(bonus[chave])
            "PER":
                percepcao += int(bonus[chave])
    var ganho_alcance := EssenciaDB.bonus_alcance(id)
    bonus_alcance_essencia += ganho_alcance
    essencias[livre] = id
    essencias_conhecidas[id] = true
    hp_atual = minf(hp_maximo(), hp_atual + float(bonus.get("VIT", 0)) * 10.0)
    estamina_atual = minf(estamina_maxima(), estamina_atual + float(bonus.get("AGI", 0)) * 6.0)
    var quimera := _verificar_quimera()
    return {
        "ok": true,
        "slot": livre,
        "quimera": quimera,
        "alcance": ganho_alcance,
        "texto": "Você absorve %s [%s]." % [EssenciaDB.nome(id), EssenciaDB.rank(id)],
    }


func _verificar_quimera() -> bool:
    if classe_secreta == CLASSE_SECRETA_QUIMERA:
        return false
    if essencias_preenchidas() < 5:
        return false
    var contagem := {}
    var lendario_id := ""
    var boss := 0
    for e in essencias:
        if e == null:
            return false
        var id := String(e)
        contagem[id] = int(contagem.get(id, 0)) + 1
        var rank := EssenciaDB.rank(id)
        if rank == "Lendário":
            lendario_id = id
        elif rank == "Boss":
            boss += 1
    if boss < 1 or lendario_id == "":
        return false
    if int(contagem.get(lendario_id, 0)) < 4:
        return false
    classe_secreta = CLASSE_SECRETA_QUIMERA
    essencias_slots_max = 9
    while essencias.size() < essencias_slots_max:
        essencias.append(null)
    return true


func custo_remocao_essencia(id: String) -> int:
    var copias := quantidade_essencia(id)
    if copias <= 0:
        return 0
    return CUSTO_REMOCAO_BASE * int(pow(2.0, float(copias - 1)))


# ---------------------------------------------------------------- progressão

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


# ---------------------------------------------------------------- ferimentos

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
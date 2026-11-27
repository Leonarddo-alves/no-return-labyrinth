class_name Inventory
extends RefCounted
## Mochila e equipamentos do jogador. Itens são dicionários:
## {"id": String, "qtd": int, "identificado": bool, "amaldicoado": bool, "resultado": String?}

var equipados: Dictionary = {}
var mochila: Array = []


func _init() -> void:
    for slot in ItemDB.SLOTS:
        equipados[slot] = null


func configurar_kit(classe_id: String) -> void:
    var kit := ItemDB.kit_inicial(classe_id)
    var iniciais: Dictionary = kit.get("equipados", {})
    for slot in ItemDB.SLOTS:
        var id := String(iniciais.get(slot, ""))
        if id == "":
            equipados[slot] = null
        else:
            equipados[slot] = _entrada(id, 1, true, false)
    mochila.clear()
    for e in kit.get("mochila", []):
        mochila.append(Dictionary(e).duplicate(true))


func _entrada(id: String, qtd := 1, identificado := true, amaldicoado := false) -> Dictionary:
    return {"id": id, "qtd": maxi(1, qtd), "identificado": identificado, "amaldicoado": amaldicoado}


func adicionar(id: String, qtd := 1, identificado := true, amaldicoado := false, extras := {}) -> Dictionary:
    if ItemDB.empilhavel(id) and identificado and not amaldicoado:
        for e in mochila:
            if String(e.get("id", "")) == id and bool(e.get("identificado", true)) and not bool(e.get("amaldicoado", false)):
                e["qtd"] = int(e.get("qtd", 1)) + qtd
                return e
    var entrada := _entrada(id, qtd, identificado, amaldicoado)
    for chave in extras:
        entrada[chave] = extras[chave]
    mochila.append(entrada)
    return entrada


func adicionar_entrada(entrada: Dictionary) -> void:
    if entrada == null or entrada.is_empty():
        return
    var id := String(entrada.get("id", ""))
    var qtd := int(entrada.get("qtd", 1))
    var identificado := bool(entrada.get("identificado", true))
    var amaldicoado := bool(entrada.get("amaldicoado", false))
    if ItemDB.empilhavel(id) and identificado and not amaldicoado:
        for e in mochila:
            if String(e.get("id", "")) == id and bool(e.get("identificado", true)) and not bool(e.get("amaldicoado", false)):
                e["qtd"] = int(e.get("qtd", 1)) + qtd
                return
    var copia := entrada.duplicate(true)
    copia["qtd"] = qtd
    mochila.append(copia)


func contar(id: String) -> int:
    var total := 0
    for e in mochila:
        if String(e.get("id", "")) == id:
            total += int(e.get("qtd", 1))
    return total


func remover(id: String, qtd := 1) -> bool:
    for e in mochila:
        if String(e.get("id", "")) == id:
            return remover_entrada(e, qtd)
    return false


func remover_entrada(entrada: Dictionary, qtd := 1) -> bool:
    var idx := mochila.find(entrada)
    if idx < 0:
        return false
    var atual := int(entrada.get("qtd", 1))
    if atual <= qtd:
        mochila.remove_at(idx)
    else:
        entrada["qtd"] = atual - qtd
    return true


func peso_mochila() -> float:
    var total := 0.0
    for e in mochila:
        total += ItemDB.peso(String(e.get("id", ""))) * float(e.get("qtd", 1))
    return total


func peso_equipado() -> float:
    var total := 0.0
    for slot in equipados:
        var e = equipados[slot]
        if e != null:
            total += ItemDB.peso(String(e.get("id", "")))
    return total


func entrada_equipada(slot: String) -> Dictionary:
    var e = equipados.get(slot, null)
    return e if e != null else {}


func item_equipado(slot: String) -> String:
    var e := entrada_equipada(slot)
    return String(e.get("id", ""))


func tem_equipado(id: String) -> bool:
    for slot in equipados:
        if item_equipado(slot) == id:
            return true
    return false


func equipar(entrada: Dictionary) -> Dictionary:
    if entrada == null or entrada.is_empty():
        return {"ok": false, "texto": "Item inválido."}
    var id := String(entrada.get("id", ""))
    var desconhecido := id == "item_desconhecido"
    if desconhecido:
        id = String(entrada.get("resultado", ""))
        if id == "" or not ItemDB.equipavel(id):
            return {"ok": false, "texto": "O item não se deixa reconhecer."}
    if not ItemDB.equipavel(id):
        return {"ok": false, "texto": "%s não pode ser equipado." % ItemDB.nome(id)}
    var slot := ItemDB.slot(id)
    if slot_amaldicoado(slot):
        return {"ok": false, "texto": "O slot %s está travado por um item amaldiçoado." % String(ItemDB.NOMES_SLOTS.get(slot, slot))}
    if slot == "mao_principal" and ItemDB.maos(id) == 2 and slot_amaldicoado("mao_secundaria"):
        return {"ok": false, "texto": "A Mão Secundária está travada por uma maldição: impossível equipar arma de duas mãos."}
    if slot == "mao_secundaria":
        var principal_atual := item_equipado("mao_principal")
        if principal_atual != "" and ItemDB.maos(principal_atual) == 2 and slot_amaldicoado("mao_principal"):
            return {"ok": false, "texto": "A Mão Principal está travada por uma maldição."}
    var guardou_tocha := false
    if slot == "mao_principal" and ItemDB.maos(id) == 2:
        if equipados.get("mao_secundaria", null) != null:
            guardou_tocha = item_equipado("mao_secundaria") == "tocha"
            _devolver_slot("mao_secundaria")
    if slot == "mao_secundaria":
        var principal := item_equipado("mao_principal")
        if principal != "" and ItemDB.maos(principal) == 2:
            guardou_tocha = principal == "tocha"
            _devolver_slot("mao_principal")
        elif item_equipado("mao_secundaria") == "tocha":
            guardou_tocha = true
    if not remover_entrada(entrada, 1):
        return {"ok": false, "texto": "O item não está na mochila."}
    _devolver_slot(slot)
    var nova := entrada.duplicate(true)
    nova["id"] = id
    nova["qtd"] = 1
    equipados[slot] = nova
    var texto := "%s equipado em %s." % [ItemDB.nome(id), String(ItemDB.NOMES_SLOTS.get(slot, slot))]
    if desconhecido and bool(entrada.get("amaldicoado", false)):
        texto = "Um frio sobe pelo seu braço: o item se prende ao slot!"
    return {
        "ok": true,
        "texto": texto,
        "tocha_guardada": guardou_tocha or (slot == "mao_principal" and ItemDB.maos(id) == 2),
    }


func _devolver_slot(slot: String) -> void:
    var atual = equipados.get(slot, null)
    if atual != null:
        adicionar_entrada(atual)
        equipados[slot] = null


func desequipar(slot: String) -> Dictionary:
    var e := entrada_equipada(slot)
    if e.is_empty():
        return {"ok": false, "texto": "Não há nada nesse slot."}
    if slot_amaldicoado(slot):
        return {"ok": false, "texto": "O item está travado: identifique-o antes de removê-lo."}
    var id := String(e.get("id", ""))
    adicionar_entrada(e)
    equipados[slot] = null
    return {"ok": true, "texto": "%s guardado na mochila." % ItemDB.nome(id)}


func slot_amaldicoado(slot: String) -> bool:
    var e := entrada_equipada(slot)
    return not e.is_empty() and bool(e.get("amaldicoado", false)) and not bool(e.get("identificado", true))


func identificar(entrada: Dictionary) -> Dictionary:
    if entrada == null or entrada.is_empty():
        return {"ok": false, "texto": "Nada a identificar."}
    if bool(entrada.get("identificado", true)):
        return {"ok": false, "texto": "Esse item já foi identificado."}
    if String(entrada.get("id", "")) == "item_desconhecido":
        var resultado := String(entrada.get("resultado", ""))
        if resultado == "":
            resultado = String(ItemDB.EQUIPAVEIS_ALEATORIOS[randi() % ItemDB.EQUIPAVEIS_ALEATORIOS.size()])
        entrada["id"] = resultado
    entrada["identificado"] = true
    var nome := ItemDB.nome(String(entrada.get("id", "")))
    if bool(entrada.get("amaldicoado", false)):
        return {"ok": true, "texto": "Você identifica: %s — AMALDIÇOADO!" % nome, "amaldicoado": true}
    return {"ok": true, "texto": "Você identifica: %s." % nome}


func identificar_slot(slot: String) -> Dictionary:
    var e := entrada_equipada(slot)
    if e.is_empty():
        return {"ok": false, "texto": "Não há nada nesse slot."}
    return identificar(e)


func esvaziar_mochila() -> Array:
    var itens := mochila.duplicate(true)
    mochila.clear()
    return itens


func restaurar_mochila(itens: Array) -> void:
    for e in itens:
        mochila.append(Dictionary(e).duplicate(true))


func total_itens() -> int:
    var total := 0
    for e in mochila:
        total += int(e.get("qtd", 1))
    return total


func descricao_slot(slot: String) -> String:
    var e := entrada_equipada(slot)
    if e.is_empty():
        return "— vazio —"
    var texto := ItemDB.nome(String(e.get("id", "")))
    if not bool(e.get("identificado", true)):
        texto += " (não identificado)"
    return texto

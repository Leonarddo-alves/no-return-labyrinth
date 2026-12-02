class_name Inventory
extends RefCounted
## Mochila, equipamentos, durabilidade e validade de comidas.
## Itens são dicionários com metadados de durabilidade/estado/maldição.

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
            var eq := ItemDB.criar_equipamento_com_durabilidade(id, 1.0)
            definir_quantidade(eq, 1)
            equipados[slot] = eq
    mochila.clear()
    for e in kit.get("mochila", []):
        var copia := Dictionary(e).duplicate(true)
        _garantir_durabilidade(copia)
        adicionar_entrada(copia)


static func quantidade(entrada: Dictionary) -> int:
    if entrada == null or entrada.is_empty():
        return 0
    return maxi(1, int(entrada.get("quantity", entrada.get("qtd", 1))))


static func definir_quantidade(entrada: Dictionary, q: int) -> void:
    if entrada == null:
        return
    var valor := maxi(1, q)
    entrada["qtd"] = valor
    entrada["quantity"] = valor


static func _assinatura_atributos(entrada: Dictionary) -> String:
    var rolls: Dictionary = entrada.get("atributos_rolados", {})
    var bonus_ex: Dictionary = entrada.get("bonus_extra", {})
    var afixos: Array = entrada.get("afixos", [])
    var uid_i := String(entrada.get("uid_instancia", ""))
    var partes: Array[String] = []
    if uid_i != "":
        partes.append("uid:" + uid_i)
    if not rolls.is_empty():
        var ks := rolls.keys()
        ks.sort()
        for k in ks:
            partes.append("r_%s=%s" % [String(k), str(rolls[k])])
    if not bonus_ex.is_empty():
        var ks2 := bonus_ex.keys()
        ks2.sort()
        for k2 in ks2:
            partes.append("b_%s=%s" % [String(k2), str(bonus_ex[k2])])
    if not afixos.is_empty():
        var af_s: Array[String] = []
        for a in afixos:
            af_s.append(str(a))
        af_s.sort()
        partes.append("af:" + ",".join(af_s))
    return "|".join(partes)


static func podem_empilhar(a: Dictionary, b: Dictionary) -> bool:
    if a == null or b == null or a.is_empty() or b.is_empty():
        return false
    var id_a := String(a.get("id", ""))
    var id_b := String(b.get("id", ""))
    if id_a == "" or id_a != id_b:
        return false
    # Mapas, favoritos e itens de missão permanecem separados
    if id_a == "mapa_cadaver":
        return false
    if bool(a.get("favorito", false)) or bool(b.get("favorito", false)):
        return false
    if bool(a.get("missao", false)) or bool(b.get("missao", false)):
        return false
    # Mesmo status de identificação e maldição
    var ident_a := bool(a.get("identificado", true))
    var ident_b := bool(b.get("identificado", true))
    if ident_a != ident_b:
        return false
    if bool(a.get("amaldicoado", false)) != bool(b.get("amaldicoado", false)):
        return false
    # Itens desconhecidos só empilham se tiverem o mesmo resultado oculto
    if id_a == "item_desconhecido" or not ident_a:
        if String(a.get("resultado", "")) != String(b.get("resultado", "")):
            return false
    # Mesmo nome/raridade/rolagem de atributos
    if String(a.get("nome_override", "")) != String(b.get("nome_override", "")):
        return false
    if String(a.get("raridade", "")) != String(b.get("raridade", "")):
        return false
    var sig_a := _assinatura_atributos(a)
    var sig_b := _assinatura_atributos(b)
    if sig_a != sig_b:
        return false
    # Itens únicos/nomeados já identificados com atributos/rolagens distintas nunca se misturam
    if ItemDB.nomeado(id_a) and ident_a and (sig_a != "" or a.has("uid_instancia") or b.has("uid_instancia")):
        return false
    # Comidas: mesmo estado (Crua vs Assada, Fresca vs Passada vs Estragada, Temperada, Tamanho, Cogumelo)
    if FoodDB.eh_comida(id_a):
        if String(a.get("estado", "Fresca")) != String(b.get("estado", "Fresca")):
            return false
        if bool(a.get("assada", false)) != bool(b.get("assada", false)):
            return false
        if bool(a.get("temperada", false)) != bool(b.get("temperada", false)):
            return false
        if String(a.get("tamanho", "")) != String(b.get("tamanho", "")):
            return false
        if String(a.get("efeito_cogumelo", "")) != String(b.get("efeito_cogumelo", "")):
            return false
        if bool(a.get("cogumelo_revelado", false)) != bool(b.get("cogumelo_revelado", false)):
            return false
        if bool(a.get("alucinogeno_reduzido", false)) != bool(b.get("alucinogeno_reduzido", false)):
            return false
        return true
    # Equipamentos com durabilidade: só empilham se tiverem a mesma durabilidade e estado quebrado
    if ItemDB.tem_durabilidade(id_a):
        if int(a.get("durabilidade_max", 0)) != int(b.get("durabilidade_max", 0)):
            return false
        if int(a.get("durabilidade_atual", 0)) != int(b.get("durabilidade_atual", 0)):
            return false
        if bool(a.get("quebrado", false)) != bool(b.get("quebrado", false)):
            return false
    return true


func _entrada(id: String, qtd := 1, identificado := true, amaldicoado := false) -> Dictionary:
    if FoodDB.eh_comida(id):
        var cf := FoodDB.criar_entrada(id, "", qtd)
        definir_quantidade(cf, qtd)
        return cf
    var e := {"id": id, "qtd": maxi(1, qtd), "quantity": maxi(1, qtd), "identificado": identificado, "amaldicoado": amaldicoado}
    _garantir_durabilidade(e)
    return e


func _garantir_durabilidade(e: Dictionary) -> void:
    var id := String(e.get("id", ""))
    if not ItemDB.tem_durabilidade(id):
        return
    if not e.has("durabilidade_max"):
        var dmax := ItemDB.durabilidade_max(id)
        e["durabilidade_max"] = dmax
        e["durabilidade_atual"] = dmax
        e["aviso_50"] = false
        e["aviso_25"] = false
        e["aviso_5"] = false
        e["quebrado"] = false


func adicionar(id: String, qtd := 1, identificado := true, amaldicoado := false, extras := {}) -> Dictionary:
    var entrada := _entrada(id, qtd, identificado, amaldicoado)
    for chave in extras:
        entrada[chave] = extras[chave]
    _garantir_durabilidade(entrada)
    definir_quantidade(entrada, qtd)
    return adicionar_entrada(entrada)


func adicionar_entrada(entrada: Dictionary) -> Dictionary:
    if entrada == null or entrada.is_empty():
        return {}
    var copia := entrada.duplicate(true)
    var q := quantidade(copia)
    definir_quantidade(copia, q)
    _garantir_durabilidade(copia)
    for e in mochila:
        if podem_empilhar(e, copia):
            definir_quantidade(e, quantidade(e) + q)
            return e
    mochila.append(copia)
    return copia


func extrair_unidade(entrada: Dictionary, qtd := 1) -> Dictionary:
    var q := maxi(1, qtd)
    if entrada == null or entrada.is_empty():
        return {}
    if not remover_entrada(entrada, q):
        return {}
    var copia := entrada.duplicate(true)
    definir_quantidade(copia, q)
    return copia


func contar(id: String) -> int:
    var total := 0
    for e in mochila:
        if String(e.get("id", "")) == id:
            total += quantidade(e)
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
    var atual := quantidade(entrada)
    if atual <= qtd:
        mochila.remove_at(idx)
    else:
        definir_quantidade(entrada, atual - qtd)
    return true


func peso_mochila() -> float:
    var total := 0.0
    for e in mochila:
        total += ItemDB.peso(String(e.get("id", "")), e) * float(quantidade(e))
    return total


func peso_equipado() -> float:
    var total := 0.0
    for slot in equipados:
        var e = equipados[slot]
        if e != null:
            total += ItemDB.peso(String(e.get("id", "")), e)
    return total


func entrada_equipada(slot: String) -> Dictionary:
    var e = equipados.get(slot, null)
    return e if e != null else {}


func item_equipado(slot: String) -> String:
    var e := entrada_equipada(slot)
    return String(e.get("id", ""))


func tem_equipado(id: String) -> bool:
    for slot in equipados:
        if item_equipado(slot) == id and not item_quebrado(entrada_equipada(slot)):
            return true
    return false


# ---------------------------------------------------------------- durabilidade

static func durabilidade_ratio(entrada: Dictionary) -> float:
    if entrada == null or entrada.is_empty():
        return 1.0
    var dmax := int(entrada.get("durabilidade_max", 0))
    if dmax <= 0:
        return 1.0
    return clampf(float(entrada.get("durabilidade_atual", dmax)) / float(dmax), 0.0, 1.0)


static func item_quebrado(entrada: Dictionary) -> bool:
    if entrada == null or entrada.is_empty():
        return false
    var dmax := int(entrada.get("durabilidade_max", 0))
    if dmax <= 0:
        return false
    return bool(entrada.get("quebrado", false)) or int(entrada.get("durabilidade_atual", dmax)) <= 0


static func estado_durabilidade(entrada: Dictionary) -> Dictionary:
    if entrada == null or entrada.is_empty() or int(entrada.get("durabilidade_max", 0)) <= 0:
        return {"tag": "", "cor": Color(0.84, 0.80, 0.72), "mult": 1.0, "nivel": 0}
    if item_quebrado(entrada):
        return {"tag": "[QUEBRADO]", "cor": Color(0.95, 0.24, 0.22), "mult": 0.0, "nivel": 4}
    var r := durabilidade_ratio(entrada)
    if r < 0.05:
        return {"tag": "[Crítico]", "cor": Color(0.95, 0.28, 0.24), "mult": 0.50, "nivel": 3}
    if r < 0.25:
        return {"tag": "[Danificado]", "cor": Color(0.95, 0.56, 0.22), "mult": 0.65, "nivel": 2}
    if r < 0.50:
        return {"tag": "[Desgastado]", "cor": Color(0.92, 0.80, 0.28), "mult": 0.80, "nivel": 1}
    return {"tag": "", "cor": Color(0.84, 0.80, 0.72), "mult": 1.0, "nivel": 0}


static func texto_durabilidade(entrada: Dictionary) -> String:
    if entrada == null or entrada.is_empty():
        return ""
    var dmax := int(entrada.get("durabilidade_max", 0))
    if dmax <= 0:
        return ""
    var atual := int(entrada.get("durabilidade_atual", dmax))
    var pct := roundi(durabilidade_ratio(entrada) * 100.0)
    var est := estado_durabilidade(entrada)
    var tag := String(est.get("tag", ""))
    if tag != "":
        return "%d%% (%d/%d) %s" % [pct, atual, dmax, tag]
    return "%d%% (%d/%d)" % [pct, atual, dmax]


static func calcular_custo_reparo(entrada: Dictionary) -> int:
    if entrada == null or entrada.is_empty():
        return 0
    var id := String(entrada.get("id", ""))
    var dmax := int(entrada.get("durabilidade_max", 0))
    if dmax <= 0:
        return 0
    var atual := int(entrada.get("durabilidade_atual", dmax))
    if atual >= dmax:
        return 0
    var faltante := 1.0 - (float(atual) / float(dmax))
    var base := float(ItemDB.valor_ouro(id)) * 0.65 * faltante
    if item_quebrado(entrada):
        base *= 2.2
    return maxi(5, roundi(base))


static func reparar_completo(entrada: Dictionary) -> void:
    if entrada == null or entrada.is_empty():
        return
    var dmax := int(entrada.get("durabilidade_max", 0))
    if dmax <= 0:
        return
    entrada["durabilidade_atual"] = dmax
    entrada["aviso_50"] = false
    entrada["aviso_25"] = false
    entrada["aviso_5"] = false
    entrada["quebrado"] = false


func desgastar_slot(slot: String, pontos: int) -> Dictionary:
    var e := entrada_equipada(slot)
    if e.is_empty() or pontos <= 0:
        return {"avisos": [], "pausar_auto": false, "quebrou": false}
    var dmax := int(e.get("durabilidade_max", 0))
    if dmax <= 0 or item_quebrado(e):
        return {"avisos": [], "pausar_auto": false, "quebrou": false}
    var atual := maxi(0, int(e.get("durabilidade_atual", dmax)) - pontos)
    e["durabilidade_atual"] = atual
    var r := float(atual) / float(dmax)
    var nome := ItemDB.nome(String(e.get("id", "")))
    var avisos: Array[String] = []
    var pausar := false
    var quebrou := false

    if atual <= 0:
        e["quebrado"] = true
        e["aviso_5"] = true
        e["aviso_25"] = true
        e["aviso_50"] = true
        pausar = true
        quebrou = true
        avisos.append("%s QUEBROU! Visite o Ferreiro da cidade para reparar." % nome)
    elif r < 0.05 and not bool(e.get("aviso_5", false)):
        e["aviso_5"] = true
        e["aviso_25"] = true
        e["aviso_50"] = true
        pausar = true
        avisos.append("CRÍTICO (<5%%): %s está prestes a quebrar (-50%% eficácia)!" % nome)
    elif r < 0.25 and not bool(e.get("aviso_25", false)):
        e["aviso_25"] = true
        e["aviso_50"] = true
        avisos.append("Danificado (<25%%): %s perdeu 35%% de eficácia." % nome)
    elif r < 0.50 and not bool(e.get("aviso_50", false)):
        e["aviso_50"] = true
        avisos.append("Desgastado (<50%%): %s perdeu 20%% de eficácia." % nome)
    return {"avisos": avisos, "pausar_auto": pausar, "quebrou": quebrou}


func pior_alerta_durabilidade() -> Dictionary:
    var pior_nivel := 0
    var texto := ""
    var cor := Color(0.84, 0.80, 0.72)
    for slot in ItemDB.SLOTS:
        var e := entrada_equipada(slot)
        if e.is_empty():
            continue
        var est := estado_durabilidade(e)
        var nivel := int(est.get("nivel", 0))
        if nivel > pior_nivel:
            pior_nivel = nivel
            texto = "%s %s" % [ItemDB.nome(String(e.get("id", ""))), String(est.get("tag", ""))]
            cor = est.get("cor", cor)
    return {"nivel": pior_nivel, "texto": texto, "cor": cor}


# ---------------------------------------------------------------- validade comida

func envelhecer_comidas(turnos: int) -> void:
    if turnos <= 0:
        return
    for e in mochila:
        FoodDB.envelhecer_entrada(e, turnos)


# ---------------------------------------------------------------- equipar / desequipar

static func slot_bloqueado_por_amputacao(slot: String, membros_intactos: Dictionary) -> bool:
    if membros_intactos == null or membros_intactos.is_empty():
        return false
    if slot == "mao_principal":
        return not bool(membros_intactos.get("braco_dir", true))
    if slot == "mao_secundaria":
        return not bool(membros_intactos.get("braco_esq", true))
    return false


func equipar(entrada: Dictionary, membros_intactos := {}) -> Dictionary:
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
    if slot_bloqueado_por_amputacao(slot, membros_intactos):
        var braco_txt := "Braço Direito" if slot == "mao_principal" else "Braço Esquerdo"
        return {"ok": false, "texto": "%s amputado: o slot %s está bloqueado." % [braco_txt, String(ItemDB.NOMES_SLOTS.get(slot, slot))]}
    if slot == "mao_principal" and ItemDB.maos(id) == 2 and not membros_intactos.is_empty():
        if not bool(membros_intactos.get("braco_dir", true)) or not bool(membros_intactos.get("braco_esq", true)):
            return {"ok": false, "texto": "Armas de duas mãos exigem os dois braços intactos."}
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
    definir_quantidade(nova, 1)
    _garantir_durabilidade(nova)
    equipados[slot] = nova
    var equipou_amaldicoado := bool(nova.get("amaldicoado", false))
    var texto := "%s equipado em %s." % [ItemDB.nome(id), String(ItemDB.NOMES_SLOTS.get(slot, slot))]
    if desconhecido and equipou_amaldicoado:
        texto = "Um frio sobe pelo seu braço: o item se prende ao slot!"
    return {
        "ok": true,
        "texto": texto,
        "amaldicoado": equipou_amaldicoado,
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
    var na_mochila := mochila.has(entrada)
    var alvo: Dictionary = entrada
    if na_mochila and quantidade(entrada) > 1:
        alvo = extrair_unidade(entrada, 1)
    if String(alvo.get("id", "")) == "item_desconhecido":
        var resultado := String(alvo.get("resultado", ""))
        if resultado == "":
            resultado = String(ItemDB.EQUIPAVEIS_ALEATORIOS[randi() % ItemDB.EQUIPAVEIS_ALEATORIOS.size()])
        alvo["id"] = resultado
        _garantir_durabilidade(alvo)
    alvo["identificado"] = true
    if na_mochila:
        if alvo != entrada:
            adicionar_entrada(alvo)
        else:
            # Reagrupa caso já exista pilha idêntica já identificada na mochila
            var idx_e := mochila.find(alvo)
            if idx_e >= 0:
                mochila.remove_at(idx_e)
                adicionar_entrada(alvo)
    var nome := ItemDB.nome(String(alvo.get("id", "")))
    if bool(alvo.get("amaldicoado", false)):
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
        adicionar_entrada(Dictionary(e))


func total_itens() -> int:
    var total := 0
    for e in mochila:
        total += quantidade(e)
    return total


func descricao_slot(slot: String) -> String:
    var e := entrada_equipada(slot)
    if e.is_empty():
        return "— vazio —"
    var texto := ItemDB.nome(String(e.get("id", "")))
    if not bool(e.get("identificado", true)):
        texto += " (não identificado)"
    return texto

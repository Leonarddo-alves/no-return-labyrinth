class_name PlayerCharacter
extends RefCounted
## Ficha modular do personagem. Só dados e fórmulas: nenhuma regra de cena aqui.

const CLASSE_SECRETA_VAZIA := "Nenhuma"
const CLASSE_SECRETA_QUIMERA := "Quimera"
const MAX_CLASSES_SECRETAS_OCULTO: int = 3
const CUSTO_REMOCAO_BASE := 120

var classe_id := ""
var classe_base := "Nenhuma"
var classes_secretas: Array[String] = []
var alinhamentos_secretas: Dictionary = {}

# Corrupção Oculta do Sacerdote (nunca exibida como barra/número na UI)
var corrupcao_fe: int = 0
var estagio_corrupcao: int = 0
var cargo_igreja: String = "Clérigo Reconhecido"
var prestigio_igreja: int = 100

# Paladar híbrido (classe + 1 gosto pessoal + 1 nojo pessoal)
var paladar_gostos: Array[String] = []
var paladar_nojos: Array[String] = []
var paladar_gosto_pessoal: String = ""
var paladar_nojo_pessoal: String = ""
var tolerancia_carne_monstro: float = 1.0

var forca := 0
var vitalidade := 0
var agilidade := 0
var inteligencia := 0
var percepcao := 0

var hp_atual := 0.0
var estamina_atual := 0.0

var bonus_alcance_essencia := 0
var ataques_turno_base: int = 2
var bonus_ataques_item: int = 0
var bonus_ataques_essencia: int = 0
var ataques_turno_teto_absoluto: int = 5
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


static func criar(classe_ref: String, rng_ref: RandomNumberGenerator = null) -> PlayerCharacter:
    var personagem := PlayerCharacter.new()
    var dados := GameDB.classe(classe_ref)
    personagem.classe_id = classe_ref
    personagem.classe_base = String(dados.get("nome", "Nenhuma"))
    personagem.classes_secretas.clear()
    personagem.alinhamentos_secretas.clear()
    personagem.corrupcao_fe = 0
    personagem.estagio_corrupcao = 0
    personagem.cargo_igreja = "Clérigo Reconhecido"
    personagem.prestigio_igreja = 100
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
    var rng := rng_ref
    if rng == null:
        rng = RandomNumberGenerator.new()
        rng.randomize()
    personagem.sortear_paladar(rng)
    personagem.atualizar_peso()
    personagem.hp_atual = personagem.hp_maximo()
    personagem.estamina_atual = personagem.estamina_maxima()
    return personagem


func sortear_paladar(rng: RandomNumberGenerator) -> void:
    var pal := FoodDB.sortear_paladar(classe_id, rng)
    paladar_gostos = pal.get("gostos", [])
    paladar_nojos = pal.get("nojos", [])
    paladar_gosto_pessoal = String(pal.get("gosto_pessoal", ""))
    paladar_nojo_pessoal = String(pal.get("nojo_pessoal", ""))
    tolerancia_carne_monstro = float(pal.get("tolerancia_monstro", 1.0))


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
        var entrada := inventario.entrada_equipada(slot)
        if entrada.is_empty() or Inventory.item_quebrado(entrada):
            continue
        var id := String(entrada.get("id", ""))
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


func get_max_ataques_turno() -> int:
    return mini(ataques_turno_teto_absoluto, ataques_turno_base + bonus_ataques_item + bonus_ataques_essencia)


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


func multiplicador_durabilidade_arma() -> float:
    if inventario == null:
        return 1.0
    var e := inventario.entrada_equipada("mao_principal")
    if e.is_empty():
        return 0.55
    var est := Inventory.estado_durabilidade(e)
    var mult := float(est.get("mult", 1.0))
    return 0.45 if mult <= 0.0 else mult


func multiplicador_reducao_armadura() -> float:
    if inventario == null:
        return 1.0
    var reducao := 0.0
    for slot in ["armadura", "mao_secundaria"]:
        var e := inventario.entrada_equipada(slot)
        if e.is_empty() or Inventory.item_quebrado(e):
            continue
        var def := ItemDB.defesa_item(String(e.get("id", "")))
        if def > 0.0:
            var est := Inventory.estado_durabilidade(e)
            reducao += def * float(est.get("mult", 1.0))
    return clampf(1.0 - reducao, 0.55, 1.0)


func arma_quebrada() -> bool:
    if inventario == null:
        return false
    return Inventory.item_quebrado(inventario.entrada_equipada("mao_principal"))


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


# ---------------------------------------------------------------- classes secretas e corrupção

func tem_classe_secreta(id_classe: String) -> bool:
    return classes_secretas.has(id_classe)


func classes_secretas_texto() -> String:
    if classes_secretas.is_empty():
        return CLASSE_SECRETA_VAZIA
    return " · ".join(classes_secretas)


func tentar_desbloquear_classe_secreta(id_classe: String, alinhamento: String = "neutro") -> Dictionary:
    if classes_secretas.has(id_classe):
        return {"ok": false, "motivo": "ja_possui", "texto": ""}
    var ali := alinhamento.to_lower()
    if ali == "sagrado" or ali == "profano":
        var oposto := "profano" if ali == "sagrado" else "sagrado"
        for existente in alinhamentos_secretas.values():
            if String(existente) == oposto:
                return {"ok": false, "motivo": "conflito_alinhamento", "texto": "As forças que você carrega rejeitam esse caminho."}
    if classes_secretas.size() >= MAX_CLASSES_SECRETAS_OCULTO:
        return {
            "ok": false,
            "motivo": "limite",
            "texto": "Sua alma já carrega fardos profundos demais para abraçar outro caminho.",
        }
    classes_secretas.append(id_classe)
    alinhamentos_secretas[id_classe] = ali
    return {"ok": true, "motivo": "", "texto": "CLASSE SECRETA DESBLOQUEADA: %s!" % id_classe}


func eh_sacerdote() -> bool:
    return classe_base == "Sacerdote" or classe_base == "Sacerdote Corrompido"


func eh_sacerdote_corrompido() -> bool:
    return classe_base == "Sacerdote Corrompido"


func adicionar_corrupcao_fe(pontos: int) -> Dictionary:
    if not eh_sacerdote() or pontos <= 0:
        return {"subiu_estagio": false, "estagio": estagio_corrupcao, "mensagens": []}
    corrupcao_fe = clampi(corrupcao_fe + pontos, 0, 100)
    var novo_estagio := 0
    if corrupcao_fe >= 100:
        novo_estagio = 4
    elif corrupcao_fe >= 70:
        novo_estagio = 3
    elif corrupcao_fe >= 45:
        novo_estagio = 2
    elif corrupcao_fe >= 20:
        novo_estagio = 1
    var mensagens: Array[String] = []
    if novo_estagio > estagio_corrupcao:
        for est in range(estagio_corrupcao + 1, novo_estagio + 1):
            match est:
                1:
                    cargo_igreja = "Clérigo Sob Suspeita"
                    prestigio_igreja = 75
                    mensagens.append("Seu reflexo na água parada assusta: olhos fundos e sem vida...")
                2:
                    cargo_igreja = "Clérigo Rebaixado"
                    prestigio_igreja = 40
                    mensagens.append("Suas preces ecoam frias na caverna. A Ordem certamente notará a mancha em você.")
                3:
                    cargo_igreja = "Clérigo Em Penitência"
                    prestigio_igreja = 15
                    mensagens.append("Um pressentimento sufocante: você está à beira da corrupção. Mais um passo nas trevas e será expulso da Catedral.")
                4:
                    classe_base = "Sacerdote Corrompido"
                    cargo_igreja = "Excomungado"
                    prestigio_igreja = 0
                    tolerancia_carne_monstro = 0.35
                    paladar_nojos.erase("monstro")
                    if not paladar_nojos.has("consagrada"):
                        paladar_nojos.append("consagrada")
                    paladar_gostos.erase("consagrada")
                    mensagens.append("Sua fé se rompe nas trevas! A Catedral o expulsa — você se torna um Sacerdote Corrompido.")
        estagio_corrupcao = novo_estagio
        return {"subiu_estagio": true, "estagio": estagio_corrupcao, "mensagens": mensagens}
    return {"subiu_estagio": false, "estagio": estagio_corrupcao, "mensagens": mensagens}


func reduzir_corrupcao_fe(pontos: int) -> void:
    if not eh_sacerdote() or eh_sacerdote_corrompido() or pontos <= 0:
        return
    corrupcao_fe = maxi(0, corrupcao_fe - pontos)
    if corrupcao_fe < 20:
        estagio_corrupcao = 0
        cargo_igreja = "Clérigo Reconhecido"
        prestigio_igreja = 100
    elif corrupcao_fe < 45:
        estagio_corrupcao = 1
        cargo_igreja = "Clérigo Sob Suspeita"
        prestigio_igreja = 75
    elif corrupcao_fe < 70:
        estagio_corrupcao = 2
        cargo_igreja = "Clérigo Rebaixado"
        prestigio_igreja = 40
    else:
        estagio_corrupcao = 3
        cargo_igreja = "Clérigo Em Penitência"
        prestigio_igreja = 15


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
    var res_quimera := _verificar_quimera()
    var corrupcao_msgs: Array = []
    if id == "xama":
        corrupcao_msgs = adicionar_corrupcao_fe(15).get("mensagens", [])
    elif id == "cerbero":
        corrupcao_msgs = adicionar_corrupcao_fe(25).get("mensagens", [])
    return {
        "ok": true,
        "slot": livre,
        "quimera": bool(res_quimera.get("ok", false)),
        "quimera_aviso": String(res_quimera.get("texto", "")) if not bool(res_quimera.get("ok", false)) else "",
        "corrupcao_mensagens": corrupcao_msgs,
        "alcance": ganho_alcance,
        "texto": "Você absorve %s [%s]." % [EssenciaDB.nome(id), EssenciaDB.rank(id)],
    }


func _verificar_quimera() -> Dictionary:
    if tem_classe_secreta(CLASSE_SECRETA_QUIMERA):
        return {"ok": false, "texto": ""}
    if essencias_preenchidas() < 5:
        return {"ok": false, "texto": ""}
    var contagem := {}
    var lendario_id := ""
    var boss := 0
    for e in essencias:
        if e == null:
            return {"ok": false, "texto": ""}
        var id := String(e)
        contagem[id] = int(contagem.get(id, 0)) + 1
        var rank := EssenciaDB.rank(id)
        if rank == "Lendário":
            lendario_id = id
        elif rank == "Boss":
            boss += 1
    if boss < 1 or lendario_id == "":
        return {"ok": false, "texto": ""}
    if int(contagem.get(lendario_id, 0)) < 4:
        return {"ok": false, "texto": ""}
    var desbloqueio := tentar_desbloquear_classe_secreta(CLASSE_SECRETA_QUIMERA, "neutro")
    if not bool(desbloqueio.get("ok", false)):
        return desbloqueio
    essencias_slots_max = 9
    while essencias.size() < essencias_slots_max:
        essencias.append(null)
    return desbloqueio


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
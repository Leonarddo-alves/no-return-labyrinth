class_name BattleOverlay
extends Control
## Tela de combate frontal: silhuetas com partes anatômicas, estamina e telegrafias.

signal batalha_encerrada(resultado: String)
signal inimigo_morto(inimigo: Inimigo)

const NOMES_CURTOS := {
    "braco_adaga": "Braço Adaga",
    "braco_arco": "Braço Arco",
    "mao_armadilhas": "Mão Armadilhas",
    "braco_faca": "Braço Faca",
    "braco_cajado": "Braço Cajado",
    "braco_clava": "Braço Clava",
    "braco_escudo": "Braço Escudo",
}

const NOMES_MEMBROS_CURTOS := {
    "braco_esq": "Braço Esq.",
    "braco_dir": "Braço Dir.",
    "perna_esq": "Perna Esq.",
    "perna_dir": "Perna Dir.",
}

var _run
var _estado: BattleState
var _aberto := false
var _ocupado := false
var _modo := "ataque"
var _mortos_emitidos: Array[Inimigo] = []

var _subtitulo: Label
var _titulo_turno: Label
var _area_inimigos: HBoxContainer
var _cartoes: Array = []
var _log_labels: Array[Label] = []
var _dica_alvo: Label
var _hs: ProgressBar
var _hs_txt: Label
var _est: ProgressBar
var _est_txt: Label
var _san: ProgressBar
var _san_txt: Label
var _membros_labels := {}
var _status: Label
var _hab_nome: Label
var _hab_bloqueada: Button
var _botoes := {}
var _flash: ColorRect


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    visible = false
    _montar()


func _input(event: InputEvent) -> void:
    if not visible:
        return
    if event is InputEventKey:
        var tecla := event as InputEventKey
        if not tecla.pressed or tecla.echo:
            return
        match tecla.keycode:
            KEY_1, KEY_KP_1:
                _botao_atacar()
            KEY_2, KEY_KP_2:
                _botao_habilidade()
            KEY_3, KEY_KP_3:
                _botao_defender()
            KEY_4, KEY_KP_4:
                _botao_intimidar()
            KEY_5, KEY_KP_5:
                _botao_fugir()
            KEY_6, KEY_KP_6, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
                _botao_encerrar()
            KEY_ESCAPE:
                _modo = "ataque"
                _dica_alvo.text = "Seu turno. Clique numa parte do corpo para atacar."
                _atualizar()
            KEY_Q:
                _logar("Você só pode consumir poções após o combate.")
            _:
                return
        get_viewport().set_input_as_handled()


func _montar() -> void:
    var fundo := ColorRect.new()
    fundo.color = Color(0.008, 0.009, 0.014, 0.965)
    fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fundo.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(fundo)

    var margem := MarginContainer.new()
    margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margem.add_theme_constant_override("margin_left", 18)
    margem.add_theme_constant_override("margin_right", 18)
    margem.add_theme_constant_override("margin_top", 12)
    margem.add_theme_constant_override("margin_bottom", 12)
    add_child(margem)

    var raiz := VBoxContainer.new()
    raiz.add_theme_constant_override("separation", 6)
    margem.add_child(raiz)

    var cabecalho := HBoxContainer.new()
    cabecalho.add_theme_constant_override("separation", 16)
    raiz.add_child(cabecalho)
    var titulo := ThemeFactory.titulo("COMBATE", 20, ThemeFactory.COR_ALERTA, 5)
    cabecalho.add_child(titulo)
    _subtitulo = ThemeFactory.rotulo("", 12, ThemeFactory.COR_DESTAQUE)
    _subtitulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _subtitulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    cabecalho.add_child(_subtitulo)
    _titulo_turno = ThemeFactory.titulo("SEU TURNO", 15, ThemeFactory.COR_TEXTO, 3)
    _titulo_turno.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    cabecalho.add_child(_titulo_turno)

    raiz.add_child(HSeparator.new())

    _area_inimigos = HBoxContainer.new()
    _area_inimigos.alignment = BoxContainer.ALIGNMENT_CENTER
    _area_inimigos.add_theme_constant_override("separation", 14)
    _area_inimigos.size_flags_vertical = Control.SIZE_EXPAND_FILL
    raiz.add_child(_area_inimigos)

    _dica_alvo = ThemeFactory.rotulo("Seu turno. Clique numa parte do corpo para atacar.", 11, Color(0.720, 0.660, 0.520))
    _dica_alvo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _dica_alvo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    raiz.add_child(_dica_alvo)

    _montar_painel_jogador(raiz)
    _montar_habilidades(raiz)
    _montar_acoes(raiz)

    _flash = ColorRect.new()
    _flash.color = Color(0.55, 0.02, 0.02, 0.0)
    _flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _flash.z_index = 5
    add_child(_flash)

    var dica := ThemeFactory.rotulo(
        "1 Atacar · 2 Habilidade · 3 Defender · 4 Intimidar · 5 Fugir · 6 Encerrar",
        9, Color(0.470, 0.450, 0.410)
    )
    dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    raiz.add_child(dica)


func _montar_painel_jogador(raiz: VBoxContainer) -> void:
    var painel := PanelContainer.new()
    painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.96))
    raiz.add_child(painel)

    var linha := HBoxContainer.new()
    linha.add_theme_constant_override("separation", 18)
    painel.add_child(linha)

    var stats := VBoxContainer.new()
    stats.add_theme_constant_override("separation", 3)
    stats.custom_minimum_size = Vector2(270, 0)
    linha.add_child(stats)
    _hs_txt = _adicionar_barra(stats, "VIDA", Color(0.630, 0.200, 0.200))
    _hs = _barras_ultima
    _est_txt = _adicionar_barra(stats, "ESTAMINA", Color(0.700, 0.580, 0.260))
    _est = _barras_ultima
    _san_txt = _adicionar_barra(stats, "SANIDADE", Color(0.280, 0.540, 0.540))
    _san = _barras_ultima

    var membros := VBoxContainer.new()
    membros.add_theme_constant_override("separation", 2)
    membros.custom_minimum_size = Vector2(190, 0)
    linha.add_child(membros)
    var titulo_membros := ThemeFactory.rotulo("MEMBROS", 9, ThemeFactory.COR_TEXTO_FRACO)
    membros.add_child(titulo_membros)
    for id in ["braco_esq", "braco_dir", "perna_esq", "perna_dir"]:
        var l := ThemeFactory.rotulo("", 10, ThemeFactory.COR_TEXTO)
        membros.add_child(l)
        _membros_labels[id] = l

    var direita := VBoxContainer.new()
    direita.add_theme_constant_override("separation", 2)
    direita.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    linha.add_child(direita)

    _status = ThemeFactory.rotulo("", 11, ThemeFactory.COR_ALERTA)
    _status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    direita.add_child(_status)

    var painel_log := PanelContainer.new()
    painel_log.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.020, 0.021, 0.028, 0.94), ThemeFactory.COR_BORDA))
    painel_log.custom_minimum_size = Vector2(0, 72)
    direita.add_child(painel_log)
    var col_log := VBoxContainer.new()
    col_log.add_theme_constant_override("separation", 0)
    painel_log.add_child(col_log)
    for i in 5:
        var l := ThemeFactory.rotulo("", 10, Color(0.610, 0.585, 0.530))
        l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        l.custom_minimum_size = Vector2(0, 13)
        col_log.add_child(l)
        _log_labels.append(l)


var _barras_ultima: ProgressBar


func _adicionar_barra(pai: VBoxContainer, nome: String, cor: Color) -> Label:
    var h := HBoxContainer.new()
    h.add_theme_constant_override("separation", 8)
    pai.add_child(h)
    var rot := ThemeFactory.rotulo(nome, 9, ThemeFactory.COR_TEXTO_FRACO)
    rot.custom_minimum_size = Vector2(68, 0)
    h.add_child(rot)
    var barra := ProgressBar.new()
    barra.show_percentage = false
    barra.custom_minimum_size = Vector2(120, 8)
    barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    barra.add_theme_stylebox_override("background", ThemeFactory.estilo_barra(Color(0.018, 0.018, 0.026)))
    barra.add_theme_stylebox_override("fill", ThemeFactory.estilo_barra(cor))
    h.add_child(barra)
    _barras_ultima = barra
    var valor := ThemeFactory.rotulo("", 10, ThemeFactory.COR_TEXTO)
    valor.custom_minimum_size = Vector2(74, 0)
    valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    h.add_child(valor)
    return valor


func _montar_habilidades(raiz: VBoxContainer) -> void:
    var linha := HBoxContainer.new()
    linha.add_theme_constant_override("separation", 8)
    raiz.add_child(linha)
    var painel := PanelContainer.new()
    painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.030, 0.026, 0.022, 0.94), ThemeFactory.COR_BORDA))
    painel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    linha.add_child(painel)
    _hab_nome = ThemeFactory.rotulo("", 11, ThemeFactory.COR_DESTAQUE)
    painel.add_child(_hab_nome)

    _hab_bloqueada = Button.new()
    _hab_bloqueada.text = "Regenerar Membro  [BLOQUEADA — Requer alta reserva de Mana]"
    _hab_bloqueada.disabled = true
    _hab_bloqueada.custom_minimum_size = Vector2(390, 28)
    _hab_bloqueada.add_theme_font_size_override("font_size", 10)
    linha.add_child(_hab_bloqueada)


func _montar_acoes(raiz: VBoxContainer) -> void:
    var linha := HBoxContainer.new()
    linha.add_theme_constant_override("separation", 6)
    raiz.add_child(linha)
    var acoes := [
        ["atacar", "1  ATACAR"],
        ["habilidade", "2  HABILIDADE"],
        ["defender", "3  DEFENDER"],
        ["intimidar", "4  INTIMIDAR"],
        ["fugir", "5  FUGIR"],
        ["encerrar", "6  ENCERRAR TURNO"],
    ]
    for item in acoes:
        var b := Button.new()
        b.text = String(item[1])
        b.custom_minimum_size = Vector2(0, 34)
        b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        b.add_theme_font_size_override("font_size", 11)
        match String(item[0]):
            "atacar":
                b.pressed.connect(_botao_atacar)
            "habilidade":
                b.pressed.connect(_botao_habilidade)
            "defender":
                b.pressed.connect(_botao_defender)
            "intimidar":
                b.pressed.connect(_botao_intimidar)
            "fugir":
                b.pressed.connect(_botao_fugir)
            "encerrar":
                b.pressed.connect(_botao_encerrar)
        linha.add_child(b)
        _botoes[String(item[0])] = b


# ---------------------------------------------------------------- abertura

func abrir(estado: BattleState) -> void:
    _estado = estado
    _run = estado.run
    _aberto = true
    _ocupado = false
    _modo = "ataque"
    _mortos_emitidos.clear()
    _construir_cartoes()
    _subtitulo.text = estado.iniciativa_texto
    _hab_nome.text = "Habilidade — %s (%.0f Est): %s" % [
        estado.habilidade_info()["nome"], estado.custo_habilidade(), estado.habilidade_info()["dica"]
    ]
    for etiqueta in _log_labels:
        etiqueta.text = ""
    _dica_alvo.text = estado.iniciativa_texto
    _atualizar()
    _sincronizar_log()
    visible = true
    modulate.a = 0.0
    var tw := create_tween()
    tw.tween_property(self, "modulate:a", 1.0, 0.35)
    if not estado.turno_jogador:
        await get_tree().create_timer(0.7).timeout
        if _aberto:
            _executar_turno_inimigos()


func _construir_cartoes() -> void:
    for filho in _area_inimigos.get_children():
        filho.queue_free()
    _cartoes.clear()
    if _estado == null:
        return
    for indice in _estado.inimigos.size():
        var e: Inimigo = _estado.inimigos[indice]
        var dados := _criar_cartao(indice, e)
        _area_inimigos.add_child(dados["painel"])
        _cartoes.append(dados)


func _criar_cartao(indice: int, e: Inimigo) -> Dictionary:
    var painel := PanelContainer.new()
    painel.custom_minimum_size = Vector2(250, 280)
    painel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.034, 0.034, 0.042, 0.96), ThemeFactory.COR_BORDA))

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 3)
    painel.add_child(col)

    var nome := ThemeFactory.rotulo(e.nome, 13, ThemeFactory.COR_TEXTO)
    nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(nome)
    var mut := ThemeFactory.rotulo("[%s]" % e.mutacao, 9, Color(0.760, 0.560, 0.360))
    mut.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(mut)

    var barra := ProgressBar.new()
    barra.show_percentage = false
    barra.custom_minimum_size = Vector2(0, 6)
    barra.add_theme_stylebox_override("background", ThemeFactory.estilo_barra(Color(0.018, 0.018, 0.026)))
    barra.add_theme_stylebox_override("fill", ThemeFactory.estilo_barra(Color(0.660, 0.240, 0.200)))
    col.add_child(barra)

    var corpo := Control.new()
    corpo.custom_minimum_size = Vector2(248, 196)
    corpo.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
    corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
    col.add_child(corpo)

    var sil := TextureRect.new()
    sil.texture = GoblinArt.gerar(e.variante)
    sil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    sil.mouse_filter = Control.MOUSE_FILTER_IGNORE
    sil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    sil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    sil.modulate = Color(0.98, 0.86, 0.72, 0.82)
    if e.variante == "hobgoblin":
        sil.position = Vector2(48, 8)
        sil.size = Vector2(152, 152)
    else:
        sil.position = Vector2(50, 12)
        sil.size = Vector2(148, 148)
    corpo.add_child(sil)

    var widgets := {}
    var contagem_braco := 0
    for chave in e.partes:
        var parte: Dictionary = e.partes[chave]
        var tipo := String(parte.get("tipo", "tronco"))
        var rect := Rect2(75, 2, 98, 30)
        match tipo:
            "cabeca":
                rect = Rect2(75, 2, 98, 30)
            "tronco":
                rect = Rect2(88, 52, 72, 90)
            "pernas":
                rect = Rect2(66, 146, 116, 30)
            "braco":
                if contagem_braco == 0:
                    rect = Rect2(0, 52, 88, 34)
                else:
                    rect = Rect2(160, 52, 88, 34)
                contagem_braco += 1
            "mao":
                rect = Rect2(0, 112, 96, 30)
        var widget := _criar_widget_parte(indice, String(chave), parte, rect)
        corpo.add_child(widget["raiz"])
        widgets[String(chave)] = widget
    return {"painel": painel, "nome": nome, "barra": barra, "corpo": corpo, "partes": widgets, "inimigo": e}


func _criar_widget_parte(indice: int, chave: String, parte: Dictionary, rect: Rect2) -> Dictionary:
    var raiz := VBoxContainer.new()
    raiz.position = rect.position
    raiz.size = rect.size
    raiz.custom_minimum_size = Vector2(rect.size.x, 0)
    raiz.add_theme_constant_override("separation", 1)
    raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE

    var botao := Button.new()
    botao.text = String(NOMES_CURTOS.get(chave, parte.get("nome", chave)))
    botao.tooltip_text = String(parte.get("nome", chave))
    botao.clip_text = true
    botao.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    botao.custom_minimum_size = Vector2(rect.size.x, 0)
    botao.add_theme_font_size_override("font_size", 9)
    botao.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.045, 0.044, 0.052, 0.80), ThemeFactory.COR_BORDA))
    botao.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.100, 0.088, 0.062, 0.96), ThemeFactory.COR_DESTAQUE))
    botao.add_theme_stylebox_override("disabled", ThemeFactory.estilo_botao(Color(0.024, 0.022, 0.026, 0.75), Color(0.160, 0.130, 0.120)))
    botao.mouse_entered.connect(_ao_passar_parte.bind(indice, chave, true))
    botao.mouse_exited.connect(_ao_passar_parte.bind(indice, chave, false))
    botao.pressed.connect(_ao_clicar_parte.bind(indice, chave))
    raiz.add_child(botao)

    var barra := ProgressBar.new()
    barra.show_percentage = false
    barra.custom_minimum_size = Vector2(rect.size.x, 4)
    barra.add_theme_stylebox_override("background", ThemeFactory.estilo_barra(Color(0.014, 0.014, 0.018)))
    barra.add_theme_stylebox_override("fill", ThemeFactory.estilo_barra(Color(0.680, 0.330, 0.240)))
    raiz.add_child(barra)
    return {"raiz": raiz, "botao": botao, "barra": barra}


func _ao_passar_parte(indice: int, chave: String, dentro: bool) -> void:
    if not _aberto or _estado == null:
        return
    var e := _estado.vivo(indice)
    if e == null:
        return
    if not dentro:
        _dica_alvo.text = "Seu turno. Clique numa parte do corpo para atacar." if _estado.turno_jogador else "Turno dos inimigos..."
        return
    var parte: Dictionary = e.parte(chave)
    var chance := _estado.chance_acerto(e, chave, "basico")
    var visivel := "CORTADO" if not e.parte_viva(chave) else "%d/%d" % [roundi(parte.get("hp", 0)), roundi(parte.get("hp_max", 0))]
    var extra := ""
    if String(parte.get("tipo", "")) == "cabeca":
        extra = "  ·  dano letal" if e.pernas_cortadas() else "  ·  alvo difícil"
    _dica_alvo.text = "%s — %s  ·  acerto %d%%%s" % [String(parte.get("nome", chave)), visivel, chance, extra]


func _ao_clicar_parte(indice: int, chave: String) -> void:
    if not _aberto or _ocupado or _estado == null or not _estado.turno_jogador:
        return
    if _estado.resultado != "":
        return
    var e := _estado.vivo(indice)
    if e == null:
        return
    var resultado: Dictionary
    if _modo == "habilidade":
        resultado = _estado.habilidade(indice, chave)
    else:
        resultado = _estado.atacar(indice, chave)
    _consumir_resultado(indice, chave, resultado)


func _consumir_resultado(indice: int, chave: String, resultado: Dictionary) -> void:
    if not bool(resultado.get("ok", false)):
        _logar(String(resultado.get("texto", "")))
        _atualizar()
        return
    if bool(resultado.get("acertou", false)):
        var dano := float(resultado.get("dano", 0.0))
        var cor := Color(1.0, 0.72, 0.36)
        if String(_estado.inimigos[indice].parte(chave).get("tipo", "")) == "cabeca":
            cor = Color(1.0, 0.36, 0.28)
        _flutuar_no_cartao(indice, "-%d" % roundi(dano), cor)
        _piscar_cartao(indice, false)
    if bool(resultado.get("matou", false)):
        var alvo: Inimigo = resultado.get("alvo")
        _emitir_morte(alvo)
    _modo = "ataque"
    _atualizar()
    _verificar_fim()


func _emitir_morte(e) -> void:
    if e == null or _mortos_emitidos.has(e):
        return
    _mortos_emitidos.append(e)
    inimigo_morto.emit(e)


# ---------------------------------------------------------------- botoes

func _botao_atacar() -> void:
    if not _pode_agir():
        return
    _modo = "ataque"
    _dica_alvo.text = "ATACAR (12 Est): clique numa parte do corpo do inimigo."
    _atualizar()


func _botao_habilidade() -> void:
    if not _pode_agir():
        return
    if _estado.run.classe_id == "sacerdote":
        var resultado := _estado.habilidade(-1, "")
        _consumir_resultado(0, "", resultado)
        return
    if not _estado.run.player.pode_usar_armas():
        _logar("Sem braços, você não consegue usar a habilidade.")
        return
    _modo = "habilidade"
    var info := _estado.habilidade_info()
    _dica_alvo.text = "HABILIDADE — %s (%.0f Est): clique no alvo." % [info["nome"], _estado.custo_habilidade()]
    _atualizar()


func _botao_defender() -> void:
    if not _pode_agir():
        return
    var resultado := _estado.defender()
    if not bool(resultado.get("ok", false)):
        _logar(String(resultado.get("texto", "")))
        _atualizar()
        return
    _modo = "ataque"
    _atualizar()
    _executar_turno_inimigos()


func _botao_intimidar() -> void:
    if not _pode_agir():
        return
    var resultado := _estado.intimidar()
    _logar(String(resultado.get("texto", "")))
    _atualizar()


func _botao_fugir() -> void:
    if not _pode_agir():
        return
    if _estado.fugir():
        _finalizar("fuga")
        return
    _atualizar()
    _verificar_fim()


func _botao_encerrar() -> void:
    if not _pode_agir():
        return
    _estado.encerrar_turno()
    _modo = "ataque"
    _atualizar()
    _executar_turno_inimigos()


func _pode_agir() -> bool:
    if not _aberto or _ocupado or _estado == null or not _estado.turno_jogador:
        return false
    if _estado.resultado != "":
        return false
    return true


# ---------------------------------------------------------------- turno inimigo

func _executar_turno_inimigos() -> void:
    if _ocupado or not _aberto or _estado == null:
        return
    _ocupado = true
    _modo = "ataque"
    _dica_alvo.text = "Turno dos inimigos..."
    _atualizar()
    await get_tree().create_timer(0.35).timeout
    var acoes := _estado.planejar_turno_inimigos()
    for acao in acoes:
        if not _aberto:
            return
        var info := _estado.aplicar_acao_inimiga(acao)
        _logar(String(acao.get("texto", "")))
        if float(info.get("dano", 0.0)) > 0.0:
            _flutuar_player("-%d Vida" % roundi(info["dano"]), Color(0.95, 0.38, 0.32))
            _flash_dano(Color(0.55, 0.02, 0.02, 0.22))
        if float(info.get("sanidade", 0.0)) > 0.0:
            _flutuar_player("-%d Sanidade" % roundi(info["sanidade"]), Color(0.72, 0.48, 1.0))
        if String(info.get("amputou", "")) != "":
            _flash_dano(Color(0.75, 0.02, 0.02, 0.40))
            _dica_alvo.text = "MUTILAÇÃO! Seu %s foi perdido." % String(PlayerCharacter.NOMES_MEMBROS.get(String(info["amputou"]), "membro")).to_lower()
        if String(info.get("ferimento", "")) != "":
            _logar("Ferimento aplicado: %s." % String(info["ferimento"]).capitalize())
        if bool(info.get("matou", false)):
            _emitir_morte(acao.get("e"))
        _atualizar()
        if _estado.jogador_morto():
            break
        await get_tree().create_timer(0.48).timeout
    if not _estado.jogador_morto():
        _estado.finalizar_turno_inimigos()
    _ocupado = false
    _atualizar()
    if _verificar_fim():
        return
    _dica_alvo.text = "Seu turno. Clique numa parte do corpo para atacar."
    _atualizar()


func _verificar_fim() -> bool:
    if _estado == null or not _aberto:
        return true
    if _estado.jogador_morto() or _estado.resultado == "morte":
        _finalizar("morte")
        return true
    if _estado.vivos().is_empty():
        _finalizar("vitoria")
        return true
    if _estado.resultado == "fuga":
        _finalizar("fuga")
        return true
    return false


func _finalizar(resultado: String) -> void:
    if not _aberto:
        return
    _aberto = false
    _ocupado = true
    for chave in _botoes:
        (_botoes[chave] as Button).disabled = true
    _dica_alvo.text = _texto_final(resultado)
    await get_tree().create_timer(0.75).timeout
    visible = false
    batalha_encerrada.emit(resultado)


func _texto_final(resultado: String) -> String:
    match resultado:
        "vitoria":
            return "Silêncio. Os corpos ficam para trás."
        "fuga":
            return "Você escapa para a escuridão, longe do cerco."
        "morte":
            return "A escuridão o consome."
    return ""


# ---------------------------------------------------------------- atualizacao

func _atualizar() -> void:
    if _estado == null:
        return
    var p: PlayerCharacter = _estado.run.player
    _titulo_turno.text = "SEU TURNO" if _estado.turno_jogador else "TURNO INIMIGO"
    _titulo_turno.add_theme_color_override("font_color", ThemeFactory.COR_TEXTO if _estado.turno_jogador else ThemeFactory.COR_ALERTA)

    _definir_barra(_hs, _hs_txt, p.hp_atual, p.hp_maximo(), "%d/%d" % [roundi(p.hp_atual), roundi(p.hp_maximo())])
    _definir_barra(_est, _est_txt, p.estamina_atual, p.estamina_maxima(), "%d/%d" % [roundi(p.estamina_atual), roundi(p.estamina_maxima())])
    _definir_barra(_san, _san_txt, _estado.run.survival.sanidade, 100.0, "%d%%" % roundi(_estado.run.survival.sanidade))

    for id in _membros_labels:
        var label: Label = _membros_labels[id]
        var intacto := p.membro_intacto(id)
        label.text = "%s: %s" % [NOMES_MEMBROS_CURTOS[id], "Intacto" if intacto else "AMPUTADO"]
        label.add_theme_color_override("font_color", Color(0.560, 0.700, 0.520) if intacto else Color(0.930, 0.330, 0.280))

    var estados: Array[String] = []
    var cerco := _estado.status_cerco()
    if cerco != "":
        estados.append(cerco)
    if _estado.rede_turnos > 0:
        estados.append("Preso na rede (%d)" % _estado.rede_turnos)
    if _estado.defesa_ativa:
        estados.append("Defendendo")
    if p.trauma_mutilacao:
        estados.append("Choque de mutilação")
    if p.ferimentos.has("sangramento"):
        estados.append("Sangrando")
    _status.text = "  ·  ".join(estados)

    for i in _cartoes.size():
        _atualizar_cartao(i, _cartoes[i])
    _atualizar_botoes()
    _sincronizar_log()


func _definir_barra(barra: ProgressBar, texto: Label, valor: float, maximo: float, txt: String) -> void:
    if barra == null:
        return
    barra.max_value = maxf(1.0, maximo)
    barra.value = clampf(valor, 0.0, maximo)
    texto.text = txt


func _atualizar_cartao(indice: int, dados: Dictionary) -> void:
    var e: Inimigo = dados["inimigo"]
    var vivo := e.vivo
    var barra: ProgressBar = dados["barra"]
    barra.value = e.integridade_partes() * 100.0 if vivo else 0.0
    var nome: Label = dados["nome"]
    nome.text = e.nome if vivo else "%s — MORTO" % e.nome
    nome.add_theme_color_override("font_color", ThemeFactory.COR_TEXTO if vivo else Color(0.440, 0.400, 0.380))
    var partes: Dictionary = dados["partes"]
    for chave in partes:
        var widget: Dictionary = partes[chave]
        var parte: Dictionary = e.parte(String(chave))
        var botao: Button = widget["botao"]
        var pbar: ProgressBar = widget["barra"]
        if parte.is_empty():
            continue
        var viva := e.parte_viva(String(chave))
        var telegrafo := bool(parte.get("telegrafo", false))
        var hp := float(parte.get("hp", 0.0))
        var hp_max := maxf(1.0, float(parte.get("hp_max", 1.0)))
        pbar.max_value = hp_max
        pbar.value = maxf(0.0, hp)
        if not viva or not vivo:
            botao.text = "CORTADO"
            botao.disabled = true
            botao.add_theme_color_override("font_color", Color(0.820, 0.280, 0.240))
        else:
            var prefixo := "! " if telegrafo else ""
            botao.text = prefixo + String(NOMES_CURTOS.get(String(chave), parte.get("nome", chave)))
            botao.tooltip_text = "%s  ·  %d/%d" % [String(parte.get("nome", chave)), roundi(hp), roundi(hp_max)]
            botao.disabled = not vivo or _ocupado or not _estado.turno_jogador
            botao.add_theme_color_override("font_color", Color(0.960, 0.360, 0.280) if telegrafo else ThemeFactory.COR_TEXTO)
        if telegrafo and vivo:
            botao.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.170, 0.040, 0.035, 0.95), Color(0.960, 0.240, 0.200)))
            botao.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.240, 0.060, 0.045, 0.98), Color(1.0, 0.420, 0.300)))
        else:
            botao.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.045, 0.044, 0.052, 0.80), ThemeFactory.COR_BORDA))
            botao.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.100, 0.088, 0.062, 0.96), ThemeFactory.COR_DESTAQUE))
    (dados["painel"] as Control).modulate = Color(1, 1, 1, 1) if vivo else Color(0.60, 0.56, 0.54, 1.0)


func _atualizar_botoes() -> void:
    var pode := _estado.turno_jogador and not _ocupado and _estado.resultado == ""
    for chave in _botoes:
        (_botoes[chave] as Button).disabled = not pode
    if _botoes.has("atacar"):
        var b: Button = _botoes["atacar"]
        b.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(
            Color(0.120, 0.080, 0.050, 0.96) if _modo == "ataque" else Color(0.048, 0.051, 0.062, 0.93),
            ThemeFactory.COR_DESTAQUE if _modo == "ataque" else ThemeFactory.COR_BORDA
        ))
    if _botoes.has("habilidade"):
        var bh: Button = _botoes["habilidade"]
        bh.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(
            Color(0.090, 0.060, 0.120, 0.96) if _modo == "habilidade" else Color(0.048, 0.051, 0.062, 0.93),
            ThemeFactory.COR_DESTAQUE if _modo == "habilidade" else ThemeFactory.COR_BORDA
        ))


# ---------------------------------------------------------------- feedback

func _logar(texto: String) -> void:
    if _estado == null or texto == "":
        return
    _estado.registrar(texto)
    _sincronizar_log()


func _sincronizar_log() -> void:
    if _estado == null:
        return
    var inicio := maxi(0, _estado.log_linhas.size() - _log_labels.size())
    for i in _log_labels.size():
        var idx := inicio + i
        _log_labels[i].text = _estado.log_linhas[idx] if idx < _estado.log_linhas.size() else ""
        _log_labels[i].add_theme_color_override("font_color", Color(0.780, 0.720, 0.600) if i == _log_labels.size() - 1 else Color(0.610, 0.585, 0.530))


func _flutuar_no_cartao(indice: int, texto: String, cor: Color) -> void:
    if indice < 0 or indice >= _cartoes.size():
        return
    var dados: Dictionary = _cartoes[indice]
    var corpo: Control = dados["corpo"]
    var rotulo := Label.new()
    rotulo.text = texto
    rotulo.add_theme_font_size_override("font_size", 18)
    rotulo.add_theme_color_override("font_color", cor)
    rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
    rotulo.add_theme_constant_override("outline_size", 5)
    rotulo.position = Vector2(94, 72)
    rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    rotulo.z_index = 8
    corpo.add_child(rotulo)
    var tw := create_tween()
    tw.set_parallel(true)
    tw.tween_property(rotulo, "position:y", 34.0, 0.85).set_ease(Tween.EASE_OUT)
    tw.tween_property(rotulo, "modulate:a", 0.0, 0.7).set_delay(0.25)
    tw.set_parallel(false)
    tw.tween_interval(1.0)
    tw.tween_callback(rotulo.queue_free)


func _flutuar_player(texto: String, cor: Color) -> void:
    var rotulo := Label.new()
    rotulo.text = texto
    rotulo.add_theme_font_size_override("font_size", 16)
    rotulo.add_theme_color_override("font_color", cor)
    rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
    rotulo.add_theme_constant_override("outline_size", 5)
    rotulo.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
    rotulo.position = Vector2(-60, 40)
    rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    rotulo.z_index = 6
    add_child(rotulo)
    var tw := create_tween()
    tw.set_parallel(true)
    tw.tween_property(rotulo, "position:y", -10.0, 0.9).set_ease(Tween.EASE_OUT)
    tw.tween_property(rotulo, "modulate:a", 0.0, 0.75).set_delay(0.3)
    tw.set_parallel(false)
    tw.tween_interval(1.1)
    tw.tween_callback(rotulo.queue_free)


func _piscar_cartao(indice: int, _forte: bool) -> void:
    if indice < 0 or indice >= _cartoes.size():
        return
    var painel: Control = _cartoes[indice]["painel"]
    painel.modulate = Color(1.7, 0.9, 0.8, 1.0)
    var tw := create_tween()
    tw.tween_property(painel, "modulate", Color(1, 1, 1, 1), 0.18)


func _flash_dano(cor: Color) -> void:
    if _flash == null:
        return
    _flash.color = cor
    var tw := create_tween()
    tw.tween_property(_flash, "color:a", 0.0, 0.28)

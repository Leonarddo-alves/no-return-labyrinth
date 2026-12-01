class_name BattleOverlay
extends Control
## Tela de combate (Fear & Hunger) em tres zonas fixas que nunca cortam a janela:
## esquerda = jogador e aliados, centro-direita = cards dos inimigos, base = log e acoes.

signal batalha_encerrada(resultado: String)
signal inimigo_morto(inimigo: Inimigo)
signal estado_atualizado
signal acao_tutorial_combate(acao_id: String)

const MARGEM := 16.0
const TOPO := 58.0
const ALTURA_RODAPE := 150.0
const ALTURA_HABILIDADES := 200.0
const CENA_ANATOMIA := preload("res://scenes/ui/anatomy_ui.tscn")

const NOMES_CURTOS := {
    "braco_adaga": "Braço Adaga",
    "braco_arco": "Braço Arco",
    "mao_armadilhas": "Mão Armadilhas",
    "braco_faca": "Braço Faca",
    "braco_cajado": "Braço Cajado",
    "braco_clava": "Braço Clava",
    "braco_escudo": "Braço Escudo",
    "cabeca_rubra": "Cabeça Rubra",
    "cabeca_putrida": "Cabeça Pútrida",
    "cabeca_sombria": "Cabeça Sombria",
    "patas": "Patas",
    "corpo": "Corpo",
    "asa_esq": "Asa Esq.",
    "asa_dir": "Asa Dir.",
    "cauda": "Cauda Ven.",
    "mascara": "Máscara",
    "maos_espectrais": "Mãos Esp.",
    "garras": "Garras",
    "galhos": "Galhos",
    "presas": "Presas",
    "braco_lamina": "Braço Lâmina",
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
var _essencia_id := ""
var _mortos_emitidos: Array[Inimigo] = []
var _auto_rodando := false
var _auto_indice := -1
var _auto_parte := ""
var _membros_perdidos_inicio_auto := 0
var _modo_tutorial := false

var _cabecalho: PanelContainer
var _subtitulo: Label
var _titulo_turno: Label
var _ataques_label: Label
var _zona_jogador: PanelContainer
var _zona_inimigos: PanelContainer
var _zona_inferior: PanelContainer
var _menu_habilidades: PanelContainer
var _lista_habilidades: VBoxContainer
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
var _anatomia: AnatomyUI
var _status: Label
var _retrato: TextureRect
var _retrato_classe_id := ""
var _tempo_idle := 0.0
var _animando_retrato := false
var _nome_classe: Label
var _nivel: Label
var _lista_aliados: VBoxContainer
var _botoes := {}
var _flash: ColorRect
var _barras_ultima: ProgressBar


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    visible = false
    _montar()


func _process(delta: float) -> void:
    if not visible or not _aberto:
        return
    _tempo_idle += delta
    # Respiração idle contínua no retrato do personagem ativo (preserva filtro Nearest)
    if _retrato != null and not _animando_retrato and _retrato.size.x > 1.0:
        _retrato.pivot_offset = _retrato.size * 0.5
        var onda_p := sin(_tempo_idle * 2.5)
        _retrato.scale = Vector2(1.0 - onda_p * 0.010, 1.0 + onda_p * 0.022)
    # Respiração idle contínua nos sprites de inimigos e chefes vivos
    for i in _cartoes.size():
        var d: Dictionary = _cartoes[i]
        var e: Inimigo = d.get("inimigo") as Inimigo
        var spr: TextureRect = d.get("sprite") as TextureRect
        if spr == null or e == null or not e.vivo:
            continue
        if bool(d.get("em_anim", false)) or spr.size.x <= 1.0:
            continue
        spr.pivot_offset = spr.size * 0.5
        var vel := 2.0 if e.variante == "cerbero" else 2.7
        var onda_e := sin(_tempo_idle * vel + float(i) * 1.35)
        spr.scale = Vector2(1.0 - onda_e * 0.011, 1.0 + onda_e * 0.024)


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
                _cancelar_modo()
            KEY_Q:
                _logar("Voce so pode consumir pocoes apos o combate.")
            _:
                return
        get_viewport().set_input_as_handled()


func _posicionar(no: Control, a_esq: float, a_dir: float, a_topo: float, a_base: float, esq: float, dir: float, topo: float, base: float) -> void:
    no.anchor_left = a_esq
    no.anchor_top = a_topo
    no.anchor_right = a_dir
    no.anchor_bottom = a_base
    no.offset_left = esq
    no.offset_top = topo
    no.offset_right = dir
    no.offset_bottom = base


func _montar() -> void:
    var fundo := ColorRect.new()
    fundo.color = Color(0.006, 0.007, 0.011, 0.78)
    fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fundo.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(fundo)

    var limite := -ALTURA_RODAPE - MARGEM
    var desloc := -ALTURA_RODAPE - MARGEM - 8.0

    _cabecalho = PanelContainer.new()
    _cabecalho.name = "Topo"
    _cabecalho.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.020, 0.021, 0.028, 0.94), ThemeFactory.COR_BORDA))
    _posicionar(_cabecalho, 0.0, 1.0, 0.0, 0.0, MARGEM, -MARGEM, 16.0, TOPO - 6.0)
    add_child(_cabecalho)

    var linha_topo := HBoxContainer.new()
    linha_topo.add_theme_constant_override("separation", 14)
    _cabecalho.add_child(linha_topo)
    var titulo := ThemeFactory.titulo("COMBATE", 18, ThemeFactory.COR_ALERTA, 5)
    titulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    linha_topo.add_child(titulo)
    _subtitulo = ThemeFactory.rotulo("", 12, ThemeFactory.COR_DESTAQUE)
    _subtitulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _subtitulo.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _subtitulo.clip_text = true
    linha_topo.add_child(_subtitulo)
    _ataques_label = ThemeFactory.rotulo("Ataques: 2/2", 12, ThemeFactory.COR_DESTAQUE)
    _ataques_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    linha_topo.add_child(_ataques_label)
    _titulo_turno = ThemeFactory.titulo("SEU TURNO", 14, ThemeFactory.COR_TEXTO, 3)
    _titulo_turno.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    linha_topo.add_child(_titulo_turno)

    # ZONA ESQUERDA (0-30%): painel fixo do jogador e espaco dos aliados.
    _zona_jogador = PanelContainer.new()
    _zona_jogador.name = "ZonaJogador"
    _zona_jogador.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.94))
    _posicionar(_zona_jogador, 0.0, 0.30, 0.0, 1.0, MARGEM, -8.0, TOPO, limite)
    add_child(_zona_jogador)
    _montar_jogador(_zona_jogador)

    # ZONA CENTRO-DIREITA (30-100%): cards compactos dos inimigos.
    _zona_inimigos = PanelContainer.new()
    _zona_inimigos.name = "ZonaInimigos"
    _zona_inimigos.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.94))
    _posicionar(_zona_inimigos, 0.30, 1.0, 0.0, 1.0, 8.0, -MARGEM, TOPO, limite)
    add_child(_zona_inimigos)

    var col_inimigos := VBoxContainer.new()
    col_inimigos.add_theme_constant_override("separation", 4)
    _zona_inimigos.add_child(col_inimigos)
    var titulo_zona := ThemeFactory.rotulo("INIMIGOS EM COMBATE", 9, ThemeFactory.COR_TEXTO_FRACO)
    col_inimigos.add_child(titulo_zona)
    _area_inimigos = HBoxContainer.new()
    _area_inimigos.alignment = BoxContainer.ALIGNMENT_CENTER
    _area_inimigos.add_theme_constant_override("separation", 10)
    _area_inimigos.size_flags_vertical = Control.SIZE_EXPAND_FILL
    col_inimigos.add_child(_area_inimigos)

    # ZONA INFERIOR (altura fixa ancorada na base): log e acoes sempre visiveis.
    _zona_inferior = PanelContainer.new()
    _zona_inferior.name = "ZonaAcoes"
    _zona_inferior.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.96))
    _posicionar(_zona_inferior, 0.0, 1.0, 1.0, 1.0, MARGEM, -MARGEM, limite, -MARGEM)
    add_child(_zona_inferior)
    _montar_rodape(_zona_inferior)

    # Menu de habilidades, logo acima da barra de acoes.
    _menu_habilidades = PanelContainer.new()
    _menu_habilidades.name = "MenuHabilidades"
    _menu_habilidades.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.030, 0.026, 0.034, 0.98), ThemeFactory.COR_DESTAQUE))
    _posicionar(_menu_habilidades, 0.30, 1.0, 1.0, 1.0, 8.0, -MARGEM, desloc - ALTURA_HABILIDADES, desloc)
    _menu_habilidades.visible = false
    add_child(_menu_habilidades)

    var rolagem := ScrollContainer.new()
    _menu_habilidades.add_child(rolagem)
    _lista_habilidades = VBoxContainer.new()
    _lista_habilidades.add_theme_constant_override("separation", 4)
    _lista_habilidades.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rolagem.add_child(_lista_habilidades)

    _flash = ColorRect.new()
    _flash.color = Color(0.55, 0.02, 0.02, 0.0)
    _flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _flash.z_index = 20
    add_child(_flash)


func _montar_jogador(pai: PanelContainer) -> void:
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 5)
    pai.add_child(col)

    var titulo := ThemeFactory.rotulo("VOCÊ", 10, ThemeFactory.COR_TEXTO_FRACO)
    col.add_child(titulo)

    var cabeca := HBoxContainer.new()
    cabeca.add_theme_constant_override("separation", 8)
    col.add_child(cabeca)

    var moldura := PanelContainer.new()
    moldura.custom_minimum_size = Vector2(58, 58)
    moldura.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.040, 0.041, 0.050, 0.95), ThemeFactory.COR_BORDA))
    cabeca.add_child(moldura)
    _retrato = TextureRect.new()
    _retrato.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    _retrato.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    _retrato.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _retrato.mouse_filter = Control.MOUSE_FILTER_IGNORE
    moldura.add_child(_retrato)

    var dados := VBoxContainer.new()
    dados.add_theme_constant_override("separation", 1)
    dados.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cabeca.add_child(dados)
    _nome_classe = ThemeFactory.rotulo("", 15, ThemeFactory.COR_TEXTO)
    _nome_classe.clip_text = true
    dados.add_child(_nome_classe)
    _nivel = ThemeFactory.rotulo("", 10, ThemeFactory.COR_TEXTO_FRACO)
    dados.add_child(_nivel)
    _status = ThemeFactory.rotulo("", 10, ThemeFactory.COR_ALERTA)
    _status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    dados.add_child(_status)

    col.add_child(HSeparator.new())

    _hs_txt = _adicionar_barra(col, "VIDA", Color(0.630, 0.200, 0.200))
    _hs = _barras_ultima
    _est_txt = _adicionar_barra(col, "ESTAMINA", Color(0.700, 0.580, 0.260))
    _est = _barras_ultima
    _san_txt = _adicionar_barra(col, "SANIDADE", Color(0.280, 0.540, 0.540))
    _san = _barras_ultima

    col.add_child(HSeparator.new())

    _anatomia = CENA_ANATOMIA.instantiate() as AnatomyUI
    _anatomia.name = "AnatomyUI"
    _anatomia.configurar_compacto(true)
    _anatomia.tratamento_aplicado.connect(_ao_tratar_anatomia)
    col.add_child(_anatomia)

    col.add_child(HSeparator.new())

    var titulo_aliados := ThemeFactory.rotulo("EQUIPE (CLIQUE PARA CONTROLAR)", 9, ThemeFactory.COR_TEXTO_FRACO)
    col.add_child(titulo_aliados)
    _lista_aliados = VBoxContainer.new()
    _lista_aliados.add_theme_constant_override("separation", 3)
    col.add_child(_lista_aliados)


func _adicionar_barra(pai: VBoxContainer, nome: String, cor: Color) -> Label:
    var h := HBoxContainer.new()
    h.add_theme_constant_override("separation", 6)
    pai.add_child(h)
    var rot := ThemeFactory.rotulo(nome, 9, ThemeFactory.COR_TEXTO_FRACO)
    rot.custom_minimum_size = Vector2(60, 0)
    h.add_child(rot)
    var barra := ProgressBar.new()
    barra.show_percentage = false
    barra.custom_minimum_size = Vector2(90, 8)
    barra.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    barra.add_theme_stylebox_override("background", ThemeFactory.estilo_barra(Color(0.018, 0.018, 0.026)))
    barra.add_theme_stylebox_override("fill", ThemeFactory.estilo_barra(cor))
    h.add_child(barra)
    _barras_ultima = barra
    var valor := ThemeFactory.rotulo("", 10, ThemeFactory.COR_TEXTO)
    valor.custom_minimum_size = Vector2(88, 0)
    valor.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    h.add_child(valor)
    return valor


func _montar_rodape(pai: PanelContainer) -> void:
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 4)
    pai.add_child(col)

    var linha_dica := HBoxContainer.new()
    linha_dica.add_theme_constant_override("separation", 10)
    col.add_child(linha_dica)
    _dica_alvo = ThemeFactory.rotulo("Seu turno. Clique numa parte do corpo para atacar.", 11, Color(0.760, 0.690, 0.540))
    _dica_alvo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    _dica_alvo.clip_text = true
    linha_dica.add_child(_dica_alvo)

    var log_caixa := PanelContainer.new()
    log_caixa.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.018, 0.019, 0.024, 0.92), ThemeFactory.COR_BORDA))
    col.add_child(log_caixa)
    var col_log := VBoxContainer.new()
    col_log.add_theme_constant_override("separation", 0)
    log_caixa.add_child(col_log)
    for i in 3:
        var l := ThemeFactory.rotulo("", 10, Color(0.615, 0.585, 0.520))
        l.autowrap_mode = TextServer.AUTOWRAP_OFF
        l.clip_text = true
        l.custom_minimum_size = Vector2(0, 13)
        col_log.add_child(l)
        _log_labels.append(l)

    var linha_botoes := HBoxContainer.new()
    linha_botoes.add_theme_constant_override("separation", 6)
    col.add_child(linha_botoes)
    var acoes := [
        ["atacar", "1 ATACAR", "%.0f" % BattleState.CUSTO_ATAQUE],
        ["habilidade", "2 HABILIDADE", "%.0f" % float(BattleState.CUSTOS_HABILIDADE.get("guerreiro", 28.0))],
        ["defender", "3 DEFENDER", "%.0f" % BattleState.CUSTO_DEFENDER],
        ["intimidar", "4 INTIMIDAR", "%.0f" % BattleState.CUSTO_INTIMIDAR],
        ["fugir", "5 FUGIR", "%.0f" % BattleState.CUSTO_FUGIR],
        ["encerrar", "6 ENCERRAR", ""],
        ["auto", "Auto: OFF", ""],
    ]
    for item in acoes:
        var b := Button.new()
        b.text = String(item[1]) if String(item[2]) == "" else "%s | %s" % [String(item[1]), String(item[2])]
        b.custom_minimum_size = Vector2(96 if String(item[0]) == "auto" else 0, 32)
        b.size_flags_horizontal = Control.SIZE_SHRINK_END if String(item[0]) == "auto" else Control.SIZE_EXPAND_FILL
        b.add_theme_font_size_override("font_size", 10)
        b.clip_text = true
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
            "auto":
                b.tooltip_text = "Ataque Automático: repete ataques básicos na parte selecionada e encerra o turno. Pausa em telégrafos, morte/corte, HP < 35% ou amputação."
                b.pressed.connect(_botao_auto)
        linha_botoes.add_child(b)
        _botoes[String(item[0])] = b
# ---------------------------------------------------------------- cartoes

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
    var total_inimigos := _estado.inimigos.size() if _estado != null else 1
    var largura_card := 220.0 if total_inimigos >= 3 else 270.0
    var lado_sprite := 88.0 if total_inimigos >= 3 else 104.0
    var painel := PanelContainer.new()
    painel.custom_minimum_size = Vector2(largura_card, 238)
    painel.size_flags_horizontal = Control.SIZE_EXPAND_FILL if total_inimigos >= 3 else Control.SIZE_FILL
    painel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.034, 0.034, 0.042, 0.96), ThemeFactory.COR_BORDA))

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 3)
    painel.add_child(col)

    var nome := ThemeFactory.rotulo(e.nome, 12, ThemeFactory.COR_TEXTO)
    nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    nome.clip_text = true
    col.add_child(nome)
    var mut := ThemeFactory.rotulo("[%s]" % e.mutacao, 9, Color(0.760, 0.560, 0.360))
    mut.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(mut)

    var barra := ProgressBar.new()
    barra.show_percentage = false
    barra.custom_minimum_size = Vector2(0, 7)
    barra.add_theme_stylebox_override("background", ThemeFactory.estilo_barra(Color(0.018, 0.018, 0.026)))
    barra.add_theme_stylebox_override("fill", ThemeFactory.estilo_barra(Color(0.660, 0.240, 0.200)))
    col.add_child(barra)

    var corpo := HBoxContainer.new()
    corpo.add_theme_constant_override("separation", 8)
    corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
    col.add_child(corpo)

    var moldura := PanelContainer.new()
    moldura.custom_minimum_size = Vector2(lado_sprite, lado_sprite)
    moldura.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    moldura.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.050, 0.045, 0.046, 0.92), ThemeFactory.COR_BORDA))
    corpo.add_child(moldura)

    var sil := TextureRect.new()
    if e.variante == "cerbero":
        sil.texture = CerberoArt.gerar()
    elif FlorestaDB.eh_variante_floresta(e.variante):
        sil.texture = FlorestaArt.gerar(e.variante)
    else:
        sil.texture = GoblinArt.gerar(e.variante)
    sil.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    sil.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
    sil.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
    sil.mouse_filter = Control.MOUSE_FILTER_IGNORE
    sil.modulate = Color(0.99, 0.90, 0.80, 0.96)
    moldura.add_child(sil)

    var partes_col := VBoxContainer.new()
    partes_col.add_theme_constant_override("separation", 2)
    partes_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    partes_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
    corpo.add_child(partes_col)

    var widgets := {}
    for chave in e.partes:
        var parte: Dictionary = e.partes[chave]
        var widget := _criar_widget_parte(indice, String(chave), parte)
        partes_col.add_child(widget["raiz"])
        widgets[String(chave)] = widget
    return {"painel": painel, "nome": nome, "barra": barra, "corpo": corpo, "sprite": sil, "moldura": moldura, "partes": widgets, "inimigo": e, "em_anim": false}


func _criar_widget_parte(indice: int, chave: String, parte: Dictionary) -> Dictionary:
    var raiz := VBoxContainer.new()
    raiz.add_theme_constant_override("separation", 1)
    raiz.mouse_filter = Control.MOUSE_FILTER_IGNORE

    var botao := Button.new()
    botao.text = String(NOMES_CURTOS.get(chave, parte.get("nome", chave)))
    botao.tooltip_text = String(parte.get("nome", chave))
    botao.clip_text = true
    botao.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
    botao.custom_minimum_size = Vector2(0, 22)
    botao.add_theme_font_size_override("font_size", 9)
    botao.mouse_entered.connect(_ao_passar_parte.bind(indice, chave, true))
    botao.mouse_exited.connect(_ao_passar_parte.bind(indice, chave, false))
    botao.pressed.connect(_ao_clicar_parte.bind(indice, chave))
    raiz.add_child(botao)

    var barra := ProgressBar.new()
    barra.show_percentage = false
    barra.custom_minimum_size = Vector2(0, 4)
    barra.add_theme_stylebox_override("background", ThemeFactory.estilo_barra(Color(0.014, 0.014, 0.018)))
    barra.add_theme_stylebox_override("fill", ThemeFactory.estilo_barra(Color(0.680, 0.330, 0.240)))
    raiz.add_child(barra)
    return {"raiz": raiz, "botao": botao, "barra": barra}


func _ao_passar_parte(indice: int, chave: String, dentro: bool) -> void:
    if not _aberto or _estado == null:
        return
    var e := _estado.vivo(indice)
    if e == null or not dentro:
        _restaurar_dica()
        return
    var parte: Dictionary = e.parte(chave)
    if parte.is_empty():
        return
    var chance := _estado.chance_acerto(e, chave, _modo_chance())
    var estado_parte := "CORTADO"
    if e.parte_viva(chave):
        estado_parte = "%d/%d" % [roundi(parte.get("hp", 0)), roundi(parte.get("hp_max", 0))]
    var extra := ""
    var def_anat := _estado.multiplicador_defesa_anatomica(e, chave)
    var dica_def := String(def_anat.get("dica", ""))
    if dica_def != "":
        extra = " - " + dica_def
    elif String(parte.get("tipo", "")) == "cabeca":
        extra = " - dano letal" if e.pernas_cortadas() else " - alvo dificil"
    _dica_alvo.text = "%s - %s - acerto %d%%%s" % [String(parte.get("nome", chave)), estado_parte, chance, extra]


func _ao_clicar_parte(indice: int, chave: String) -> void:
    if not _pode_agir():
        return
    var e := _estado.vivo(indice)
    if e == null:
        return
    if not _modo_tutorial and _modo == "ataque" and _run != null and bool(_run.ataque_automatico):
        _auto_indice = indice
        _auto_parte = chave
        _membros_perdidos_inicio_auto = _estado.run.player.membros_perdidos()
        _executar_ciclo_automatico()
        return
    var resultado: Dictionary
    var modo_exec := _modo
    match _modo:
        "habilidade":
            resultado = _estado.habilidade(indice, chave)
        "essencia":
            resultado = _estado.usar_essencia(_essencia_id, indice, chave)
        _:
            resultado = _estado.atacar(indice, chave)
    _consumir_resultado(indice, chave, resultado, modo_exec)


func _consumir_resultado(indice: int, chave: String, resultado: Dictionary, modo_exec: String = "ataque") -> void:
    if not bool(resultado.get("ok", false)):
        AudioManager.play_sfx("ui_error", false, -4.5)
        _logar(String(resultado.get("texto", "")))
        _cancelar_modo()
        _atualizar()
        return
    if indice >= 0:
        _animar_ataque_jogador()
        var cid_atq: String = String(_estado.jogador.classe_id) if (_estado != null and _estado.jogador != null) else "guerreiro"
        AudioManager.tocar_ataque_classe(cid_atq, bool(resultado.get("acertou", false)), bool(resultado.get("critico", false)), bool(resultado.get("cortou", false)), modo_exec == "habilidade")
    if bool(resultado.get("acertou", false)):
        var dano := float(resultado.get("dano", 0.0))
        var critico := bool(resultado.get("critico", false))
        var cortou := bool(resultado.get("cortou", false))
        var cor := Color(1.0, 0.72, 0.36)
        var nome_parte := ""
        if indice >= 0 and indice < _estado.inimigos.size():
            var alvo := _estado.inimigos[indice]
            var pt_d := alvo.parte(chave)
            nome_parte = String(pt_d.get("nome", ""))
            if String(pt_d.get("tipo", "")) == "cabeca":
                cor = Color(1.0, 0.36, 0.28)
        var txt_dano := "-%d" % roundi(dano)
        if cortou:
            cor = Color(1.0, 0.24, 0.22)
            txt_dano = "MUTILADO! -%d (%s)" % [roundi(dano), nome_parte] if nome_parte != "" else "MUTILADO! -%d" % roundi(dano)
        elif critico:
            cor = Color(1.0, 0.88, 0.26)
            txt_dano = "CRÍTICO! -%d" % roundi(dano)
        _flutuar_no_cartao(indice, txt_dano, cor)
        _piscar_cartao(indice, critico, cortou)
        if cortou:
            _flash_dano(Color(0.72, 0.06, 0.04, 0.26))
        elif critico:
            _flash_dano(Color(0.85, 0.65, 0.12, 0.14))
    if bool(resultado.get("matou", false)):
        _emitir_morte(resultado.get("alvo"))
    _cancelar_modo()
    _atualizar()
    acao_tutorial_combate.emit("habilidade" if modo_exec == "habilidade" else "ataque")
    _verificar_fim()


func _emitir_morte(e) -> void:
    if e == null or _mortos_emitidos.has(e):
        return
    _mortos_emitidos.append(e)
    if e.variante == "cerbero" or e.variante == "wyvern_noturno":
        AudioManager.play_sfx("boss_roar", false, -1.5)
    else:
        AudioManager.play_sfx("enemy_death", true, -2.5)
    inimigo_morto.emit(e)


# ---------------------------------------------------------------- botoes

func _botao_atacar() -> void:
    if not _pode_agir():
        return
    _modo = "ataque"
    _essencia_id = ""
    _menu_habilidades.visible = false
    _dica_alvo.text = "ATACAR (%.0f Est): clique numa parte do corpo do inimigo." % BattleState.CUSTO_ATAQUE
    _atualizar()


func _botao_habilidade() -> void:
    if not _pode_agir():
        return
    _menu_habilidades.visible = not _menu_habilidades.visible
    if _menu_habilidades.visible:
        _reconstruir_habilidades()
    _atualizar()
    acao_tutorial_combate.emit("menu_habilidade")


func _reconstruir_habilidades() -> void:
    for filho in _lista_habilidades.get_children():
        filho.queue_free()
    if _estado == null:
        return
    var p: PlayerCharacter = _estado.run.player
    var info := _estado.habilidade_info()

    var tit := ThemeFactory.rotulo("HABILIDADES — %s" % p.classe_base, 10, ThemeFactory.COR_DESTAQUE)
    _lista_habilidades.add_child(tit)

    var sem_ataques := not _estado.pode_atacar_no_turno()
    var b_classe := Button.new()
    b_classe.name = "BtnHabilidadeClasse"
    b_classe.text = "%s  |  %.0f Est  |  %s" % [info["nome"], info["custo"], info["dica"]]
    b_classe.alignment = HORIZONTAL_ALIGNMENT_LEFT
    b_classe.clip_text = true
    b_classe.custom_minimum_size = Vector2(0, 30)
    b_classe.add_theme_font_size_override("font_size", 10)
    var ofensiva_classe: bool = String(_estado.run.classe_id) != "sacerdote"
    b_classe.disabled = p.estamina_atual < float(info["custo"]) or (ofensiva_classe and sem_ataques)
    b_classe.pressed.connect(_escolher_habilidade_classe)
    _lista_habilidades.add_child(b_classe)

    var ativas := _estado.essencias_ativas_info()
    if not ativas.is_empty():
        var subt := ThemeFactory.rotulo("ESSÊNCIAS", 10, ThemeFactory.COR_TEXTO_FRACO)
        _lista_habilidades.add_child(subt)
    for ativa in ativas:
        var id := String(ativa.get("id", ""))
        var custo := float(ativa.get("custo", 0.0))
        var bt := Button.new()
        bt.text = "%s  |  %.0f Est  |  extração %d%%" % [String(ativa.get("nome", "")), custo, roundi(float(ativa.get("extracao", 0.0)) * 100.0)]
        bt.tooltip_text = String(ativa.get("dica", ""))
        bt.alignment = HORIZONTAL_ALIGNMENT_LEFT
        bt.clip_text = true
        bt.custom_minimum_size = Vector2(0, 28)
        bt.add_theme_font_size_override("font_size", 10)
        bt.disabled = p.estamina_atual < custo or sem_ataques
        bt.pressed.connect(_escolher_essencia.bind(id))
        _lista_habilidades.add_child(bt)

    if _estado.run.classe_id == "sacerdote":
        var bloq := Button.new()
        bloq.text = "Regenerar Membro  [BLOQUEADA - Requer alta reserva de Mana]"
        bloq.disabled = true
        bloq.alignment = HORIZONTAL_ALIGNMENT_LEFT
        bloq.custom_minimum_size = Vector2(0, 28)
        bloq.add_theme_font_size_override("font_size", 10)
        _lista_habilidades.add_child(bloq)


func _escolher_habilidade_classe() -> void:
    if not _pode_agir():
        return
    _menu_habilidades.visible = false
    if _estado.run.classe_id == "sacerdote":
        var resultado := _estado.habilidade(-1, "")
        _consumir_resultado(-1, "", resultado, "habilidade")
        return
    if not _estado.run.player.pode_usar_armas():
        _logar("Sem bracos, voce nao consegue usar a habilidade.")
        _atualizar()
        return
    _modo = "habilidade"
    var info := _estado.habilidade_info()
    _dica_alvo.text = "HABILIDADE - %s (%.0f Est): clique no alvo." % [info["nome"], _estado.custo_habilidade()]
    _atualizar()
    acao_tutorial_combate.emit("selecionou_habilidade")


func _escolher_essencia(id: String) -> void:
    if not _pode_agir():
        return
    _menu_habilidades.visible = false
    _modo = "essencia"
    _essencia_id = id
    var ativa := EssenciaDB.ativa(id)
    _dica_alvo.text = "ESSENCIA - %s (%.0f Est): clique no alvo." % [String(ativa.get("nome", "")), float(ativa.get("custo", 0.0))]
    _atualizar()


func _botao_defender() -> void:
    if not _pode_agir():
        return
    var resultado := _estado.defender()
    if not bool(resultado.get("ok", false)):
        _logar(String(resultado.get("texto", "")))
        _atualizar()
        return
    _cancelar_modo()
    _atualizar()
    acao_tutorial_combate.emit("defender")
    if _estado.party_vivos().size() <= 1:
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
    var abatidos_auto := _estado.executar_turno_auto_aliados()
    for e_morto in abatidos_auto:
        _emitir_morte(e_morto)
    _atualizar()
    if _verificar_fim():
        return
    _estado.encerrar_turno()
    _cancelar_modo()
    _atualizar()
    acao_tutorial_combate.emit("encerrar")
    _executar_turno_inimigos()


func botao_acao(chave: String) -> Button:
    return _botoes.get(chave) as Button


func botao_parte_alvo(indice: int, chave: String) -> Button:
    if indice < 0 or indice >= _cartoes.size():
        return null
    var partes_dict: Dictionary = _cartoes[indice].get("partes", {})
    var w: Dictionary = partes_dict.get(chave, {})
    return w.get("botao") as Button


func primeira_parte_viva_botao(indice: int, preferencias: Array) -> Button:
    if _estado == null or indice < 0 or indice >= _cartoes.size():
        return null
    var e := _estado.vivo(indice)
    if e == null:
        return null
    for pref_v in preferencias:
        var pref := String(pref_v)
        if e.parte_viva(pref):
            var b := botao_parte_alvo(indice, pref)
            if b != null:
                return b
    for chave in e.partes:
        var cid := String(chave)
        if e.parte_viva(cid):
            var b2 := botao_parte_alvo(indice, cid)
            if b2 != null:
                return b2
    return null


func botao_habilidade_classe() -> Button:
    if _lista_habilidades == null:
        return null
    return _lista_habilidades.find_child("BtnHabilidadeClasse", true, false) as Button


func menu_habilidades_aberto() -> bool:
    return _menu_habilidades != null and _menu_habilidades.visible


func modo_atual() -> String:
    return _modo


func definir_modo_tutorial(ativo: bool) -> void:
    _modo_tutorial = ativo
    if ativo:
        _auto_rodando = false
    if _aberto and _estado != null:
        _atualizar_botoes()


func _botao_auto() -> void:
    if _run == null or not _aberto:
        return
    if _modo_tutorial:
        _auto_rodando = false
        _logar("Auto-combate desativado durante o tutorial — selecione a parte e ataque manualmente!")
        _dica_alvo.text = "Auto-combate bloqueado no tutorial. Clique numa parte do inimigo!"
        _atualizar_botoes()
        return
    _run.ataque_automatico = not bool(_run.ataque_automatico)
    _run.salvar_configuracoes()
    if not bool(_run.ataque_automatico):
        _auto_rodando = false
        _logar("Ataque automático desativado.")
        _atualizar()
        return
    _modo = "ataque"
    _essencia_id = ""
    _menu_habilidades.visible = false
    _membros_perdidos_inicio_auto = _estado.run.player.membros_perdidos()
    _logar("Ataque automático ativado (mirando maior % de acerto).")
    _atualizar()
    if _pode_agir():
        _executar_ciclo_automatico()


func _alvo_auto_valido() -> bool:
    if _estado == null or _auto_indice < 0 or _auto_parte == "":
        return false
    var e := _estado.vivo(_auto_indice)
    return e != null and e.parte_viva(_auto_parte)


func _motivo_interrupcao_auto() -> String:
    if _estado == null or not _aberto:
        return "Combate encerrado."
    var p: PlayerCharacter = _estado.run.player
    if p.hp_atual < p.hp_maximo() * 0.35:
        return "HP abaixo de 35%"
    if p.membros_perdidos() > _membros_perdidos_inicio_auto:
        return "amputação sofrida"
    if _estado.pausar_auto_panico:
        _estado.pausar_auto_panico = false
        return "hesitação por pânico (Sanidade baixa)"
    if _estado.pausar_auto_durabilidade:
        var m := _estado.motivo_durabilidade
        _estado.pausar_auto_durabilidade = false
        _estado.motivo_durabilidade = ""
        return m if m != "" else "equipamento em estado crítico"
    if p.arma_quebrada():
        return "arma quebrada (0%)"
    var arma := p.inventario.entrada_equipada("mao_principal") if p.inventario != null else {}
    if not arma.is_empty() and int(arma.get("durabilidade_max", 0)) > 0 and Inventory.durabilidade_ratio(arma) < 0.05:
        return "arma com durabilidade crítica (<5%)"
    if _estado.tem_inimigo_telegrafando():
        return "inimigo telegrafando golpe pesado"
    return ""


func _interromper_auto(motivo: String) -> void:
    _auto_rodando = false
    if _run != null:
        _run.ataque_automatico = false
        _run.salvar_configuracoes()
    if motivo != "":
        _logar("Auto-ataque pausado (%s)." % motivo)
        _dica_alvo.text = "Auto-ataque pausado: %s." % motivo
    _atualizar()


func _executar_ciclo_automatico() -> void:
    if _modo_tutorial or _auto_rodando or not _pode_agir():
        return
    var motivo_inicial := _motivo_interrupcao_auto()
    if motivo_inicial != "":
        _interromper_auto(motivo_inicial)
        return
    _auto_rodando = true
    _atualizar()
    while _aberto and _estado != null and _estado.turno_jogador and _run != null and bool(_run.ataque_automatico):
        var motivo := _motivo_interrupcao_auto()
        if motivo != "":
            _interromper_auto(motivo)
            return
        if _estado.vivos().is_empty():
            break
        if not _estado.pode_atacar_no_turno() or _estado.run.player.estamina_atual < BattleState.CUSTO_ATAQUE:
            break
        var melhor := _estado.escolher_melhor_parte_auto()
        if melhor.is_empty():
            break
        _auto_indice = int(melhor["indice"])
        _auto_parte = String(melhor["parte"])
        var resultado := _estado.atacar(_auto_indice, _auto_parte)
        _consumir_resultado(_auto_indice, _auto_parte, resultado)
        if not _aberto or _estado == null or _estado.acabou():
            _auto_rodando = false
            return
        await get_tree().create_timer(0.35).timeout
        if not _aberto or _estado == null or not bool(_run.ataque_automatico):
            _auto_rodando = false
            return
        var motivo_pos := _motivo_interrupcao_auto()
        if motivo_pos != "":
            _interromper_auto(motivo_pos)
            return
    _auto_rodando = false
    if _aberto and _estado != null and _estado.turno_jogador and not _estado.acabou() and _run != null and bool(_run.ataque_automatico):
        _botao_encerrar()


func _cancelar_modo() -> void:
    _modo = "ataque"
    _essencia_id = ""
    if _menu_habilidades != null:
        _menu_habilidades.visible = false
    _restaurar_dica()


func _restaurar_dica() -> void:
    if _dica_alvo == null or _estado == null:
        return
    if not _estado.turno_jogador:
        _dica_alvo.text = "Turno dos inimigos..."
    elif _estado.turno_jogador:
        _dica_alvo.text = "Seu turno. Clique numa parte do corpo para atacar."


func _pode_agir() -> bool:
    if not _aberto or _ocupado or _auto_rodando or _estado == null or not _estado.turno_jogador:
        return false
    if _estado.resultado != "":
        return false
    return true


func _modo_chance() -> String:
    if _modo == "habilidade":
        if _estado.run.classe_id == "guerreiro":
            return "guerreiro"
        if _estado.run.classe_id == "patrulheiro":
            return "patrulheiro"
    return "basico"
# ---------------------------------------------------------------- abertura

func abrir(estado: BattleState) -> void:
    _estado = estado
    _run = estado.run
    _aberto = true
    _ocupado = false
    _auto_rodando = false
    _auto_indice = -1
    _auto_parte = ""
    _membros_perdidos_inicio_auto = estado.run.player.membros_perdidos()
    _modo = "ataque"
    _essencia_id = ""
    _mortos_emitidos.clear()
    _menu_habilidades.visible = false
    _construir_cartoes()
    _subtitulo.text = estado.iniciativa_texto
    for etiqueta in _log_labels:
        etiqueta.text = ""
    _restaurar_dica()
    _atualizar()
    _sincronizar_log()
    visible = true
    modulate.a = 0.0
    var tw := create_tween()
    tw.tween_property(self, "modulate:a", 1.0, 0.32)
    if not estado.turno_jogador:
        await get_tree().create_timer(0.7).timeout
        if _aberto:
            _executar_turno_inimigos()
    elif not _modo_tutorial and _run != null and bool(_run.ataque_automatico):
        await get_tree().create_timer(0.35).timeout
        if _aberto and not _modo_tutorial and bool(_run.ataque_automatico):
            _executar_ciclo_automatico()


# ---------------------------------------------------------------- turno inimigo

func _executar_turno_inimigos() -> void:
    if _ocupado or not _aberto or _estado == null:
        return
    _ocupado = true
    _cancelar_modo()
    _dica_alvo.text = "Turno dos inimigos..."
    _atualizar()
    await get_tree().create_timer(0.35).timeout
    var acoes := _estado.planejar_turno_inimigos()
    for acao in acoes:
        if not _aberto:
            return
        var info := _estado.aplicar_acao_inimiga(acao)
        _animar_ataque_inimigo(acao.get("e"))
        _logar(String(acao.get("texto", "")))
        var amputou_p := String(info.get("amputou", "")) != ""
        if float(info.get("dano", 0.0)) > 0.0:
            AudioManager.tocar("dano_jogador", -3.0, 0.06)
            _flutuar_player("-%d Vida" % roundi(info["dano"]), Color(0.95, 0.38, 0.32))
            _flash_dano(Color(0.55, 0.02, 0.02, 0.24))
            _animar_impacto_jogador(amputou_p)
        if float(info.get("sanidade", 0.0)) > 0.0:
            _flutuar_player("-%d Sanidade" % roundi(info["sanidade"]), Color(0.72, 0.48, 1.0))
        if amputou_p:
            _flash_dano(Color(0.75, 0.02, 0.02, 0.42))
            _flutuar_player("MUTILAÇÃO!", Color(1.0, 0.22, 0.20))
            _dica_alvo.text = "MUTILACAO! Seu %s foi perdido." % String(PlayerCharacter.NOMES_MEMBROS.get(String(info["amputou"]), "membro")).to_lower()
        if String(info.get("ferimento", "")) != "":
            _logar("Ferimento aplicado: %s." % String(info["ferimento"]).capitalize())
        if bool(info.get("matou", false)):
            _emitir_morte(acao.get("e"))
        _atualizar()
        if _estado.jogador_morto():
            break
        await get_tree().create_timer(0.46).timeout
    if not _estado.jogador_morto():
        _estado.finalizar_turno_inimigos()
    _ocupado = false
    _atualizar()
    if _verificar_fim():
        return
    _restaurar_dica()
    _atualizar()
    acao_tutorial_combate.emit("turno_jogador")
    if not _modo_tutorial and _run != null and bool(_run.ataque_automatico):
        var motivo := _motivo_interrupcao_auto()
        if motivo != "":
            _interromper_auto(motivo)
        else:
            await get_tree().create_timer(0.25).timeout
            if _aberto and not _modo_tutorial and bool(_run.ataque_automatico):
                _executar_ciclo_automatico()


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
    _menu_habilidades.visible = false
    for chave in _botoes:
        (_botoes[chave] as Button).disabled = true
    _dica_alvo.text = _texto_final(resultado)
    await get_tree().create_timer(0.75).timeout
    visible = false
    batalha_encerrada.emit(resultado)


func _texto_final(resultado: String) -> String:
    match resultado:
        "vitoria":
            return "Silencio. Os corpos ficam para tras."
        "fuga":
            return "Voce escapa para a escuridao, longe do cerco."
        "morte":
            return "A escuridao o consome."
    return ""


# ---------------------------------------------------------------- atualizacao

func _atualizar() -> void:
    if _estado == null:
        return
    var p: PlayerCharacter = _estado.run.player
    _titulo_turno.text = "SEU TURNO" if _estado.turno_jogador else "TURNO INIMIGO"
    _titulo_turno.add_theme_color_override("font_color", ThemeFactory.COR_TEXTO if _estado.turno_jogador else ThemeFactory.COR_ALERTA)
    if _ataques_label != null:
        var rest := _estado.ataques_restantes()
        var mx := _estado.max_ataques_turno()
        _ataques_label.text = "Ataques: %d/%d" % [rest, mx]
        _ataques_label.add_theme_color_override("font_color", Color(0.930, 0.420, 0.320) if rest <= 0 else ThemeFactory.COR_DESTAQUE)

    if _retrato.texture == null or _retrato_classe_id != p.classe_id:
        _retrato.texture = CharacterArt.textura_classe(p.classe_id)
        _retrato_classe_id = p.classe_id
    _nome_classe.text = "%s (%s) · Nv %d" % [p.nome, p.classe_base, p.nivel]
    _nivel.text = "XP %d/%d  |  Poções %d (fora de combate)" % [p.xp, p.xp_para_proximo(), p.pocoes]

    _definir_barra(_hs, _hs_txt, p.hp_atual, p.hp_maximo(), "%d/%d" % [roundi(p.hp_atual), roundi(p.hp_maximo())])
    _definir_barra(_est, _est_txt, p.estamina_atual, p.estamina_maxima(), "%d/%d" % [roundi(p.estamina_atual), roundi(p.estamina_maxima())])
    var s: SurvivalState = _estado.run.survival
    var nome_san: String = s.nome_faixa_sanidade()
    var txt_san := "%d%% %s" % [roundi(s.sanidade), nome_san] if nome_san != "" else "%d%%" % roundi(s.sanidade)
    _definir_barra(_san, _san_txt, s.sanidade, 100.0, txt_san)
    _san_txt.add_theme_color_override("font_color", s.cor_faixa_sanidade() if nome_san != "" else ThemeFactory.COR_TEXTO)

    if _anatomia != null:
        _anatomia.atualizar(p)

    var estados: Array[String] = []
    var cerco := _estado.status_cerco()
    if cerco != "":
        estados.append(cerco)
    if _estado.rede_turnos > 0:
        estados.append("Preso na rede (%d)" % _estado.rede_turnos)
    if _estado.defesa_ativa:
        estados.append("Defendendo")
    if p.panico_party_aura and not p.imune_panico():
        estados.append("Pânico nos Fracos")
    if p.trauma_mutilacao:
        estados.append("Choque de mutilação")
    if p.ferimentos.has("sangramento"):
        estados.append("Sangrando")
    _status.text = "  ·  ".join(estados)

    for i in _cartoes.size():
        _atualizar_cartao(_cartoes[i])
    _atualizar_lista_aliados()
    _atualizar_botoes()
    _sincronizar_log()
    estado_atualizado.emit()


func _ao_tratar_anatomia(_parte_id: String, res: Dictionary) -> void:
    if _estado == null:
        return
    var texto := String(res.get("texto", ""))
    if texto != "":
        _estado.registrar(texto)
    if bool(res.get("ok", false)) and _estado.run != null:
        var p: PlayerCharacter = _estado.run.player
        if p != null and not p.ferimentos.has("sangramento") and _estado.run.expedition != null:
            _estado.run.expedition.estancar_sangramento(p)
    _atualizar()


func _atualizar_lista_aliados() -> void:
    if _lista_aliados == null or _estado == null or _estado.run == null:
        return
    for filho in _lista_aliados.get_children():
        filho.queue_free()
    var grupo: Array[PlayerCharacter] = _estado.run.party()
    if grupo.size() <= 1:
        var vazio := ThemeFactory.rotulo("- solo (sem aliados) -", 10, Color(0.400, 0.385, 0.355))
        _lista_aliados.add_child(vazio)
        return
    for i in grupo.size():
        var m: PlayerCharacter = grupo[i]
        var linha := HBoxContainer.new()
        linha.add_theme_constant_override("separation", 4)
        _lista_aliados.add_child(linha)
        var ativo: bool = m == _estado.run.player
        var vivo: bool = m.esta_vivo()
        var rest := _estado.ataques_restantes_de(m)
        var b_sel := Button.new()
        b_sel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        b_sel.custom_minimum_size = Vector2(0, 22)
        b_sel.add_theme_font_size_override("font_size", 9)
        b_sel.clip_text = true
        b_sel.icon = CharacterArt.textura_classe(m.classe_id)
        b_sel.expand_icon = true
        b_sel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        b_sel.disabled = not vivo or _ocupado or not _estado.turno_jogador
        if vivo:
            b_sel.text = "%s · %d/%d HP · %d/%d" % [m.nome.left(9), roundi(m.hp_atual), roundi(m.hp_maximo()), rest, m.get_max_ataques_turno()]
        else:
            b_sel.text = "%s · MORTO" % m.nome.left(10)
        if not vivo:
            b_sel.add_theme_stylebox_override("disabled", ThemeFactory.estilo_botao(Color(0.08, 0.04, 0.04, 0.85), Color(0.32, 0.14, 0.14)))
        elif ativo:
            b_sel.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.18, 0.14, 0.07, 0.96), ThemeFactory.COR_DESTAQUE))
        else:
            b_sel.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.05, 0.06, 0.08, 0.90), ThemeFactory.COR_BORDA))
        var idx_alvo := i
        b_sel.pressed.connect(func() -> void:
            if not _pode_agir():
                return
            _estado.selecionar_combatente(idx_alvo)
            _menu_habilidades.visible = false
            _atualizar()
        )
        linha.add_child(b_sel)

        if not m.eh_protagonista and vivo and _estado.run.expedition != null:
            var modo: String = _estado.run.expedition.modo_auto(m)
            var b_modo := Button.new()
            b_modo.custom_minimum_size = Vector2(48, 22)
            b_modo.add_theme_font_size_override("font_size", 9)
            b_modo.text = _sigla_modo_auto(modo)
            b_modo.tooltip_text = "Modo de comportamento do aliado (clique para alternar: Manual / Ofensivo / Defensivo / Suporte)"
            b_modo.disabled = _ocupado
            var alvo_m := m
            b_modo.pressed.connect(func() -> void:
                if _estado != null and _estado.run != null and _estado.run.expedition != null:
                    var novo: String = _estado.run.expedition.alternar_modo_auto(alvo_m)
                    _logar("%s agora está em modo %s." % [alvo_m.nome, _nome_modo_auto(novo)])
                    _atualizar()
            )
            linha.add_child(b_modo)


static func _sigla_modo_auto(modo: String) -> String:
    match modo:
        "manual":
            return "MAN"
        "auto_defensivo":
            return "DEF"
        "auto_suporte":
            return "SUP"
        _:
            return "OFEN"


static func _nome_modo_auto(modo: String) -> String:
    match modo:
        "manual":
            return "Manual"
        "auto_defensivo":
            return "Auto Defensivo"
        "auto_suporte":
            return "Auto Suporte"
        _:
            return "Auto Ofensivo"


func _definir_barra(barra: ProgressBar, texto: Label, valor: float, maximo: float, txt: String) -> void:
    if barra == null:
        return
    barra.max_value = maxf(1.0, maximo)
    barra.value = clampf(valor, 0.0, maximo)
    texto.text = txt


func _atualizar_cartao(dados: Dictionary) -> void:
    var e: Inimigo = dados["inimigo"]
    var vivo := e.vivo
    var barra: ProgressBar = dados["barra"]
    barra.value = e.integridade_partes() * 100.0 if vivo else 0.0
    var nome: Label = dados["nome"]
    nome.text = e.nome if vivo else "%s - MORTO" % e.nome
    nome.add_theme_color_override("font_color", ThemeFactory.COR_TEXTO if vivo else Color(0.440, 0.400, 0.380))
    var partes: Dictionary = dados["partes"]
    for chave in partes:
        var widget: Dictionary = partes[chave]
        var parte: Dictionary = e.parte(String(chave))
        if parte.is_empty():
            continue
        var botao: Button = widget["botao"]
        var pbar: ProgressBar = widget["barra"]
        var viva := e.parte_viva(String(chave))
        var telegrafo := bool(parte.get("telegrafo", false))
        var hp := float(parte.get("hp", 0.0))
        var hp_max := maxf(1.0, float(parte.get("hp_max", 1.0)))
        pbar.max_value = hp_max
        pbar.value = maxf(0.0, hp)
        var nome_parte := String(NOMES_CURTOS.get(String(chave), parte.get("nome", chave)))
        if not vivo:
            botao.text = nome_parte
            botao.disabled = true
            botao.add_theme_color_override("font_color", Color(0.430, 0.400, 0.380))
            botao.add_theme_stylebox_override("disabled", ThemeFactory.estilo_botao(Color(0.022, 0.021, 0.024, 0.80), Color(0.150, 0.130, 0.120)))
            continue
        if not viva:
            var reg := int(e.regeneracao.get(String(chave), 0))
            if reg > 0:
                botao.text = "%s CORTADA (%dt)" % [nome_parte, reg]
                botao.tooltip_text = "%s: CORTADA — Regenera em %dt" % [String(parte.get("nome", chave)), reg]
            else:
                botao.text = "%s CORTADO" % nome_parte
                botao.tooltip_text = "%s: destruída" % String(parte.get("nome", chave))
            botao.disabled = true
            botao.add_theme_color_override("font_color", Color(0.820, 0.280, 0.240))
            botao.add_theme_stylebox_override("disabled", ThemeFactory.estilo_botao(Color(0.060, 0.030, 0.030, 0.85), Color(0.480, 0.180, 0.160)))
            continue
        var chance := _estado.chance_acerto(e, String(chave), _modo_chance())
        var def_anat := _estado.multiplicador_defesa_anatomica(e, String(chave))
        var tag_def := String(def_anat.get("tag", ""))
        var dica_def := String(def_anat.get("dica", ""))
        var prefixo := "! " if telegrafo else ""
        var sufixo_def := (" " + tag_def) if tag_def != "" else ""
        botao.text = "%s%s%s %d%%" % [prefixo, nome_parte, sufixo_def, chance]
        botao.tooltip_text = "%s  -  %d/%d  -  acerto %d%%%s" % [
            String(parte.get("nome", chave)), roundi(hp), roundi(hp_max), chance,
            ("\n" + dica_def) if dica_def != "" else ""
        ]
        botao.disabled = _ocupado or _auto_rodando or not _estado.turno_jogador or (_modo == "ataque" and not _estado.pode_atacar_no_turno())
        if telegrafo:
            botao.add_theme_color_override("font_color", Color(0.980, 0.400, 0.300))
            botao.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.190, 0.045, 0.038, 0.96), Color(0.960, 0.240, 0.200)))
            botao.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.260, 0.065, 0.050, 0.98), Color(1.0, 0.440, 0.320)))
        else:
            botao.add_theme_color_override("font_color", ThemeFactory.COR_TEXTO)
            botao.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.048, 0.046, 0.054, 0.86), ThemeFactory.COR_BORDA))
            botao.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.105, 0.092, 0.064, 0.96), ThemeFactory.COR_DESTAQUE))
    (dados["painel"] as Control).modulate = Color(1, 1, 1, 1) if vivo else Color(0.62, 0.58, 0.56, 1.0)


func _atualizar_botoes() -> void:
    var pode := _estado.turno_jogador and not _ocupado and not _auto_rodando and _estado.resultado == ""
    var pode_ofensivo := pode and _estado.pode_atacar_no_turno()
    for chave in _botoes:
        if chave == "auto":
            (_botoes[chave] as Button).disabled = _modo_tutorial or not _aberto or _estado.resultado != ""
        elif chave == "atacar":
            (_botoes[chave] as Button).disabled = not pode_ofensivo
        else:
            (_botoes[chave] as Button).disabled = not pode
    if _botoes.has("habilidade"):
        var bh: Button = _botoes["habilidade"]
        bh.text = "2 HABILIDADE | %.0f" % _estado.custo_habilidade()
    if _botoes.has("fugir"):
        var bf: Button = _botoes["fugir"]
        bf.text = "5 FUGIR | %.0f" % _estado.custo_fugir()
    if _botoes.has("auto") and _run != null:
        var ba: Button = _botoes["auto"]
        if _modo_tutorial:
            ba.text = "Auto: BLOQ."
            ba.tooltip_text = "Auto-combate desativado durante o tutorial."
            ba.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.055, 0.045, 0.050, 0.86), Color(0.36, 0.24, 0.24)))
        else:
            var ligado := bool(_run.ataque_automatico)
            ba.text = "Auto: ON" if ligado else "Auto: OFF"
            ba.tooltip_text = "Ataque Automático: repete ataques básicos na parte selecionada e encerra o turno. Pausa em telégrafos, morte/corte, HP < 35% ou amputação."
            ba.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(
                Color(0.145, 0.115, 0.055, 0.96) if ligado else Color(0.048, 0.051, 0.062, 0.93),
                ThemeFactory.COR_DESTAQUE if ligado else ThemeFactory.COR_BORDA
            ))
    for chave in ["atacar", "habilidade", "defender", "intimidar", "fugir"]:
        if not _botoes.has(chave):
            continue
        var b: Button = _botoes[chave]
        var ativo := false
        if chave == "atacar" and _modo == "ataque" and _estado.pode_atacar_no_turno():
            ativo = true
        elif chave == "habilidade" and (_modo == "habilidade" or _modo == "essencia" or _menu_habilidades.visible):
            ativo = true
        b.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(
            Color(0.120, 0.085, 0.050, 0.96) if ativo else Color(0.048, 0.051, 0.062, 0.93),
            ThemeFactory.COR_DESTAQUE if ativo else ThemeFactory.COR_BORDA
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
        _log_labels[i].add_theme_color_override("font_color", Color(0.800, 0.735, 0.600) if i == _log_labels.size() - 1 else Color(0.600, 0.575, 0.520))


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
    rotulo.position = Vector2(30, 40)
    rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    rotulo.z_index = 8
    corpo.add_child(rotulo)
    var tw := create_tween()
    tw.set_parallel(true)
    tw.tween_property(rotulo, "position:y", 10.0, 0.85).set_ease(Tween.EASE_OUT)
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
    rotulo.position = Vector2(-60, -40)
    rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    rotulo.z_index = 6
    add_child(rotulo)
    var tw := create_tween()
    tw.set_parallel(true)
    tw.tween_property(rotulo, "position:y", -90.0, 0.9).set_ease(Tween.EASE_OUT)
    tw.tween_property(rotulo, "modulate:a", 0.0, 0.75).set_delay(0.3)
    tw.set_parallel(false)
    tw.tween_interval(1.1)
    tw.tween_callback(rotulo.queue_free)


func _animar_ataque_jogador() -> void:
    if _retrato == null or not is_instance_valid(_retrato):
        return
    _animando_retrato = true
    var base_x := _retrato.position.x
    _retrato.pivot_offset = _retrato.size * 0.5
    var tw := create_tween()
    tw.tween_property(_retrato, "position:x", base_x + 14.0, 0.065).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
    tw.parallel().tween_property(_retrato, "scale", Vector2(1.08, 0.94), 0.065)
    tw.tween_property(_retrato, "position:x", base_x, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
    tw.parallel().tween_property(_retrato, "scale", Vector2.ONE, 0.11)
    tw.tween_callback(func() -> void: _animando_retrato = false)


func _animar_ataque_inimigo(inimigo_ref: Variant) -> void:
    if inimigo_ref == null:
        return
    for i in _cartoes.size():
        var d: Dictionary = _cartoes[i]
        if d.get("inimigo") != inimigo_ref:
            continue
        var spr: TextureRect = d.get("sprite") as TextureRect
        if spr == null or not is_instance_valid(spr):
            return
        d["em_anim"] = true
        var base_x := spr.position.x
        spr.pivot_offset = spr.size * 0.5
        var tw := create_tween()
        tw.tween_property(spr, "position:x", base_x - 14.0, 0.07).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
        tw.parallel().tween_property(spr, "scale", Vector2(1.10, 0.93), 0.07)
        tw.tween_property(spr, "position:x", base_x, 0.12).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
        tw.parallel().tween_property(spr, "scale", Vector2.ONE, 0.12)
        tw.tween_callback(func() -> void: d["em_anim"] = false)
        return


func _animar_impacto_jogador(mutilacao: bool = false) -> void:
    if _retrato == null or not is_instance_valid(_retrato):
        return
    _animando_retrato = true
    var base_pos := _retrato.position
    var amp := 7.0 if mutilacao else 4.0
    _retrato.modulate = Color(2.8, 0.55, 0.45, 1.0) if mutilacao else Color(2.2, 1.2, 1.1, 1.0)
    var tw := create_tween()
    for step_i in (5 if mutilacao else 3):
        var s := -1.0 if (step_i % 2 == 0) else 1.0
        tw.tween_property(_retrato, "position:x", base_pos.x + s * amp, 0.032)
    tw.tween_property(_retrato, "position", base_pos, 0.06)
    tw.parallel().tween_property(_retrato, "modulate", Color.WHITE, 0.12)
    tw.tween_callback(func() -> void: _animando_retrato = false)


func _piscar_cartao(indice: int, critico: bool = false, mutilacao: bool = false) -> void:
    if indice < 0 or indice >= _cartoes.size():
        return
    var d: Dictionary = _cartoes[indice]
    var painel: Control = d["painel"]
    var spr: TextureRect = d.get("sprite") as TextureRect
    var cor_p := Color(2.4, 0.65, 0.55, 1.0) if mutilacao else (Color(2.2, 1.8, 0.75, 1.0) if critico else Color(1.8, 1.05, 0.95, 1.0))
    painel.modulate = cor_p
    var tw := create_tween()
    tw.tween_property(painel, "modulate", Color(1, 1, 1, 1), 0.24 if mutilacao else 0.18)
    if spr != null and is_instance_valid(spr):
        d["em_anim"] = true
        var base_pos := spr.position
        var amp := 8.0 if mutilacao else (5.5 if critico else 3.5)
        var pop := 1.18 if mutilacao else (1.12 if critico else 1.06)
        spr.pivot_offset = spr.size * 0.5
        spr.scale = Vector2(pop, pop)
        spr.modulate = Color(3.0, 0.60, 0.50, 1.0) if mutilacao else (Color(2.8, 2.2, 0.7, 1.0) if critico else Color(2.3, 2.3, 2.3, 1.0))
        var tw_s := create_tween()
        for step_i in (5 if mutilacao else 3):
            var s := -1.0 if (step_i % 2 == 0) else 1.0
            tw_s.tween_property(spr, "position:x", base_pos.x + s * amp, 0.032)
        tw_s.tween_property(spr, "position", base_pos, 0.06)
        tw_s.parallel().tween_property(spr, "scale", Vector2.ONE, 0.10)
        tw_s.parallel().tween_property(spr, "modulate", Color(0.99, 0.90, 0.80, 0.96), 0.12)
        tw_s.tween_callback(func() -> void:
            if is_instance_valid(spr):
                spr.scale = Vector2.ONE
            d["em_anim"] = false
        )


func _flash_dano(cor: Color) -> void:
    if _flash == null:
        return
    _flash.color = cor
    var tw := create_tween()
    tw.tween_property(_flash, "color:a", 0.0, 0.28)

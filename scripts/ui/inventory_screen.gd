class_name InventoryScreen
extends Control
## Inventário (tecla I): equipado no corpo à esquerda, mochila à direita.

signal alterado
signal evento(texto: String)
signal pedir_pocao

var _run
var _col_equip: VBoxContainer
var _col_mochila: VBoxContainer
var _peso: Label
var _estado: Label
var _tocha: Label
var _dica: Label


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    visible = false
    _montar()


func _montar() -> void:
    var fundo := ColorRect.new()
    fundo.color = Color(0.006, 0.006, 0.010, 0.80)
    fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    add_child(fundo)

    var margem := MarginContainer.new()
    margem.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    margem.add_theme_constant_override("margin_left", 40)
    margem.add_theme_constant_override("margin_right", 40)
    margem.add_theme_constant_override("margin_top", 32)
    margem.add_theme_constant_override("margin_bottom", 32)
    margem.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(margem)

    var painel := PanelContainer.new()
    painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.985))
    margem.add_child(painel)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 10)
    painel.add_child(col)

    var cabecalho := HBoxContainer.new()
    cabecalho.add_theme_constant_override("separation", 12)
    col.add_child(cabecalho)
    var tit := ThemeFactory.titulo("MOCHILA E EQUIPAMENTOS", 18, ThemeFactory.COR_DESTAQUE, 3)
    tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cabecalho.add_child(tit)
    var fechar := Button.new()
    fechar.text = "I  fechar"
    fechar.custom_minimum_size = Vector2(110, 30)
    fechar.add_theme_font_size_override("font_size", 11)
    fechar.pressed.connect(fechar_tela)
    cabecalho.add_child(fechar)

    col.add_child(HSeparator.new())

    var corpo := HBoxContainer.new()
    corpo.add_theme_constant_override("separation", 18)
    corpo.size_flags_vertical = Control.SIZE_EXPAND_FILL
    col.add_child(corpo)

    var painel_equip := PanelContainer.new()
    painel_equip.custom_minimum_size = Vector2(400, 0)
    painel_equip.size_flags_vertical = Control.SIZE_EXPAND_FILL
    painel_equip.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.030, 0.032, 0.040, 0.90), ThemeFactory.COR_BORDA))
    corpo.add_child(painel_equip)
    var col_equip := VBoxContainer.new()
    col_equip.add_theme_constant_override("separation", 6)
    painel_equip.add_child(col_equip)
    col_equip.add_child(ThemeFactory.rotulo("EQUIPADO NO CORPO  (isento de imposto futuro)", 11, ThemeFactory.COR_TEXTO_FRACO))
    _col_equip = VBoxContainer.new()
    _col_equip.add_theme_constant_override("separation", 6)
    _col_equip.size_flags_vertical = Control.SIZE_EXPAND_FILL
    col_equip.add_child(_col_equip)

    var painel_mochila := PanelContainer.new()
    painel_mochila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    painel_mochila.size_flags_vertical = Control.SIZE_EXPAND_FILL
    painel_mochila.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.030, 0.032, 0.040, 0.90), ThemeFactory.COR_BORDA))
    corpo.add_child(painel_mochila)
    var col_mochila := VBoxContainer.new()
    col_mochila.add_theme_constant_override("separation", 6)
    painel_mochila.add_child(col_mochila)
    col_mochila.add_child(ThemeFactory.rotulo("MOCHILA  (sujeita ao imposto futuro de 25%)", 11, ThemeFactory.COR_TEXTO_FRACO))
    var rolagem := ScrollContainer.new()
    rolagem.size_flags_vertical = Control.SIZE_EXPAND_FILL
    rolagem.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    col_mochila.add_child(rolagem)
    _col_mochila = VBoxContainer.new()
    _col_mochila.add_theme_constant_override("separation", 5)
    _col_mochila.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rolagem.add_child(_col_mochila)

    col.add_child(HSeparator.new())

    var rodape := HBoxContainer.new()
    rodape.add_theme_constant_override("separation", 18)
    col.add_child(rodape)
    _peso = ThemeFactory.rotulo("", 12, ThemeFactory.COR_TEXTO)
    _peso.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rodape.add_child(_peso)
    _tocha = ThemeFactory.rotulo("", 12, ThemeFactory.COR_TEXTO_FRACO)
    rodape.add_child(_tocha)

    _estado = ThemeFactory.rotulo("", 12, ThemeFactory.COR_ALERTA)
    col.add_child(_estado)

    _dica = ThemeFactory.rotulo("Clique para equipar, guardar, identificar ou usar. B larga a mochila no chão da caverna.", 10, ThemeFactory.COR_TEXTO_FRACO)
    _dica.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    col.add_child(_dica)


func _input(evento: InputEvent) -> void:
    if not visible:
        return
    if evento.is_action_pressed("ui_cancel") or evento.is_action_pressed("inventario"):
        fechar_tela()
        get_viewport().set_input_as_handled()


func alternar(run) -> void:
    if visible:
        fechar_tela()
    else:
        abrir(run)


func abrir(run) -> void:
    _run = run
    atualizar()
    visible = true


func fechar_tela() -> void:
    visible = false


func atualizar() -> void:
    if _col_equip == null:
        return
    for filho in _col_equip.get_children():
        _col_equip.remove_child(filho)
        filho.queue_free()
    for filho in _col_mochila.get_children():
        _col_mochila.remove_child(filho)
        filho.queue_free()
    if _run == null or _run.player == null:
        return
    var p: PlayerCharacter = _run.player
    p.atualizar_peso()
    var inv: Inventory = p.inventario

    for slot in ItemDB.SLOTS:
        var linha := HBoxContainer.new()
        linha.add_theme_constant_override("separation", 8)
        _col_equip.add_child(linha)
        var nome_slot := ThemeFactory.rotulo(String(ItemDB.NOMES_SLOTS.get(slot, slot)), 11, ThemeFactory.COR_TEXTO_FRACO)
        nome_slot.custom_minimum_size = Vector2(126, 0)
        linha.add_child(nome_slot)
        var entrada := inv.entrada_equipada(slot)
        if entrada.is_empty():
            var vazio := ThemeFactory.rotulo("— vazio —", 11, Color(0.420, 0.405, 0.380))
            vazio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            linha.add_child(vazio)
            continue
        var id := String(entrada.get("id", ""))
        var identificado := bool(entrada.get("identificado", true))
        var cor := ThemeFactory.COR_DESTAQUE if ItemDB.nomeado(id) else ThemeFactory.COR_TEXTO
        if inv.slot_amaldicoado(slot):
            cor = Color(0.930, 0.330, 0.280)
        var botao := Button.new()
        botao.text = ItemDB.nome(id) if identificado else "Item Não-Identificado"
        botao.alignment = HORIZONTAL_ALIGNMENT_LEFT
        botao.clip_text = true
        botao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        botao.add_theme_font_size_override("font_size", 11)
        botao.add_theme_color_override("font_color", cor)
        if identificado:
            botao.tooltip_text = "%s\n%s" % [ItemDB.descricao(id), "Clique para guardar na mochila."]
            botao.pressed.connect(_desequipar.bind(slot))
        else:
            botao.tooltip_text = "Equipado sem identificação. Clique para identificar e destravar o slot."
            botao.pressed.connect(_identificar_slot.bind(slot))
        linha.add_child(botao)
        var peso := ThemeFactory.rotulo("%.1f kg" % ItemDB.peso(id), 10, ThemeFactory.COR_TEXTO_FRACO)
        linha.add_child(peso)

    var linha_pocao := HBoxContainer.new()
    linha_pocao.add_theme_constant_override("separation", 8)
    _col_equip.add_child(linha_pocao)
    var nome_pocao := ThemeFactory.rotulo("Poções de Cura", 11, ThemeFactory.COR_TEXTO_FRACO)
    nome_pocao.custom_minimum_size = Vector2(126, 0)
    linha_pocao.add_child(nome_pocao)
    var qtd_pocao := ThemeFactory.rotulo("x%d" % p.pocoes, 12, Color(0.640, 0.800, 0.600))
    qtd_pocao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    linha_pocao.add_child(qtd_pocao)
    var beber := Button.new()
    beber.text = "Beber (Q)"
    beber.add_theme_font_size_override("font_size", 10)
    beber.disabled = p.pocoes <= 0 or p.em_combate
    beber.tooltip_text = "Só fora de combate."
    beber.pressed.connect(func(): pedir_pocao.emit())
    linha_pocao.add_child(beber)

    for entrada in inv.mochila:
        _criar_linha_item(entrada, p)

    var total := inv.peso_mochila() + inv.peso_equipado()
    _peso.text = "Mochila: %.1f / %d kg  ·  Equipado: %.1f kg  ·  Total: %.1f kg" % [
        inv.peso_mochila(), roundi(p.capacidade_peso()), inv.peso_equipado(), total
    ]
    _tocha.text = "Tocha na mão: sim — luz plena" if p.tocha_na_mao() else "Tocha guardada — penumbra/escuro"
    _tocha.add_theme_color_override("font_color", Color(0.850, 0.620, 0.320) if p.tocha_na_mao() else Color(0.780, 0.400, 0.300))
    var avisos: Array[String] = []
    if p.sobrecarregado():
        avisos.append("SOBRECARREGADO: -2m de movimento e +50% de cansaço por turno.")
    if p.aptidao_penalizada():
        avisos.append("Aptidão reduzida: -15% de dano — algum equipamento exige mais atributo.")
    if p.dreno_sanidade_amaldicoado() > 0.0:
        avisos.append("Item amaldiçoado equipado: drena Sanidade por turno.")
    _estado.text = "  ·  ".join(avisos)


func _criar_linha_item(entrada: Dictionary, p: PlayerCharacter) -> void:
    var id := String(entrada.get("id", ""))
    var linha := HBoxContainer.new()
    linha.add_theme_constant_override("separation", 6)
    _col_mochila.add_child(linha)

    var nome := ItemDB.nome(id)
    if id == "essencia_guardada" and String(entrada.get("nome", "")) != "":
        nome = "Frasco: %s [%s]" % [String(entrada.get("nome", "")), String(entrada.get("rank", "?"))]
    var cor := ThemeFactory.COR_TEXTO
    if ItemDB.nomeado(id):
        cor = ThemeFactory.COR_DESTAQUE
    if bool(entrada.get("amaldicoado", false)) and not bool(entrada.get("identificado", true)):
        cor = Color(0.930, 0.330, 0.280)
    var rotulo := ThemeFactory.rotulo(nome, 11, cor)
    rotulo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rotulo.clip_text = true
    rotulo.tooltip_text = ItemDB.descricao(id)
    linha.add_child(rotulo)

    var qtd := int(entrada.get("qtd", 1))
    if qtd > 1:
        linha.add_child(ThemeFactory.rotulo("x%d" % qtd, 10, ThemeFactory.COR_TEXTO_FRACO))

    if not bool(entrada.get("identificado", true)):
        var ident := Button.new()
        ident.text = "Identificar"
        ident.add_theme_font_size_override("font_size", 10)
        ident.pressed.connect(_identificar.bind(entrada))
        linha.add_child(ident)
        if ItemDB.equipavel(String(entrada.get("resultado", ""))):
            var cego := Button.new()
            cego.text = "Equipar às Cegas"
            cego.add_theme_font_size_override("font_size", 10)
            cego.tooltip_text = "Equipar sem identificar. Se estiver amaldiçoado, o item trava no slot."
            cego.pressed.connect(_equipar.bind(entrada))
            linha.add_child(cego)
        return

    if ItemDB.equipavel(id):
        var equipar := Button.new()
        equipar.text = "Equipar"
        equipar.add_theme_font_size_override("font_size", 10)
        equipar.pressed.connect(_equipar.bind(entrada))
        linha.add_child(equipar)
    elif ItemDB.usa(id):
        var usar := Button.new()
        usar.text = "Usar"
        usar.add_theme_font_size_override("font_size", 10)
        usar.disabled = p.em_combate
        usar.pressed.connect(_usar.bind(entrada))
        linha.add_child(usar)


func _equipar(entrada: Dictionary) -> void:
    if _run == null:
        return
    var resultado: Dictionary = _run.player.inventario.equipar(entrada)
    evento.emit(String(resultado.get("texto", "")))
    if bool(resultado.get("tocha_guardada", false)):
        evento.emit("A tocha foi guardada. Sua visão cai para penumbra.")
    _depois()


func _desequipar(slot: String) -> void:
    if _run == null:
        return
    var resultado: Dictionary = _run.player.inventario.desequipar(slot)
    evento.emit(String(resultado.get("texto", "")))
    _depois()


func _identificar(entrada: Dictionary) -> void:
    if _run == null:
        return
    var resultado: Dictionary = _run.player.inventario.identificar(entrada)
    evento.emit(String(resultado.get("texto", "")))
    _depois()


func _identificar_slot(slot: String) -> void:
    if _run == null:
        return
    var resultado: Dictionary = _run.player.inventario.identificar_slot(slot)
    evento.emit(String(resultado.get("texto", "")))
    _depois()


func _usar(entrada: Dictionary) -> void:
    if _run == null:
        return
    var p: PlayerCharacter = _run.player
    if p.em_combate:
        evento.emit("Você não pode usar isso em combate.")
        return
    var id := String(entrada.get("id", ""))
    if id == "racao":
        p.inventario.remover_entrada(entrada, 1)
        _run.survival.fome = minf(100.0, _run.survival.fome + 25.0)
        evento.emit("Você come a ração. Fome +25.")
    elif id == "oleo_tocha":
        p.inventario.remover_entrada(entrada, 1)
        _run.survival.tocha = minf(100.0, _run.survival.tocha + 35.0)
        evento.emit("Você reabastece a tocha. Combustível +35.")
    else:
        evento.emit("Esse item ainda não tem uso.")
        return
    _depois()


func _depois() -> void:
    if _run != null and _run.player != null:
        _run.player.atualizar_peso()
    atualizar()
    alterado.emit()

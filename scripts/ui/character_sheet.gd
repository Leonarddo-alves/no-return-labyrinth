class_name CharacterSheet
extends Control
## Ficha do personagem (tecla C).

signal atributo_alterado

var _valores := {}
var _slots_box: VBoxContainer
var _ess_contagem: Label
var _ess_nota: Label
var _botoes_atributo := {}
var _pontos: Label
var _run
var _membros_labels := {}


func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    mouse_filter = Control.MOUSE_FILTER_STOP
    visible = false
    _montar()


func _montar() -> void:
    var fundo := ColorRect.new()
    fundo.color = Color(0.0, 0.0, 0.0, 0.62)
    fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fundo.mouse_filter = Control.MOUSE_FILTER_STOP
    add_child(fundo)

    var centro := CenterContainer.new()
    centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_child(centro)

    var painel := PanelContainer.new()
    painel.custom_minimum_size = Vector2(660, 0)
    painel.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(ThemeFactory.COR_PAINEL, ThemeFactory.COR_BORDA_CLARA))
    centro.add_child(painel)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 10)
    painel.add_child(col)

    var cabecalho := HBoxContainer.new()
    col.add_child(cabecalho)
    var tit := ThemeFactory.titulo("FICHA DO PERSONAGEM", 18, ThemeFactory.COR_DESTAQUE, 3)
    tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    cabecalho.add_child(tit)
    var dica_fechar := ThemeFactory.rotulo("C  fechar", 11, ThemeFactory.COR_TEXTO_FRACO)
    dica_fechar.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    cabecalho.add_child(dica_fechar)

    col.add_child(HSeparator.new())

    var corpo := HBoxContainer.new()
    corpo.add_theme_constant_override("separation", 28)
    col.add_child(corpo)

    var esquerda := VBoxContainer.new()
    esquerda.add_theme_constant_override("separation", 6)
    esquerda.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    corpo.add_child(esquerda)

    _adicionar_linha(esquerda, "classe_base", "Classe Base", "—")
    _adicionar_linha(esquerda, "classe_secreta", "Classes Secretas", "—")
    _adicionar_linha(esquerda, "nivel", "Nível / XP", "—")
    _adicionar_linha(esquerda, "pocoes", "Poções", "—")
    _adicionar_linha(esquerda, "ferimentos", "Ferimentos", "—")
    _adicionar_linha(esquerda, "peso", "Peso", "—")
    _adicionar_linha(esquerda, "movimento", "Movimento Máximo", "—")
    _adicionar_linha(esquerda, "paladar_gosta", "Paladar (Gosta)", "—")
    _adicionar_linha(esquerda, "paladar_nojo", "Paladar (Nojo)", "—")

    var titulo_membros := ThemeFactory.rotulo("MEMBROS", 11, ThemeFactory.COR_TEXTO_FRACO)
    esquerda.add_child(titulo_membros)
    for id in ["braco_esq", "braco_dir", "perna_esq", "perna_dir"]:
        var linha_membro := HBoxContainer.new()
        esquerda.add_child(linha_membro)
        var nome_membro := ThemeFactory.rotulo(PlayerCharacter.NOMES_MEMBROS[id], 11, ThemeFactory.COR_TEXTO_FRACO)
        nome_membro.custom_minimum_size = Vector2(150, 0)
        linha_membro.add_child(nome_membro)
        var estado := ThemeFactory.rotulo("Intacto", 11, Color(0.560, 0.700, 0.520))
        estado.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        estado.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        linha_membro.add_child(estado)
        _membros_labels[id] = estado

    var direita := VBoxContainer.new()
    direita.add_theme_constant_override("separation", 6)
    direita.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    corpo.add_child(direita)

    var tit_atributos := ThemeFactory.rotulo("ATRIBUTOS", 11, ThemeFactory.COR_TEXTO_FRACO)
    direita.add_child(tit_atributos)
    _pontos = ThemeFactory.rotulo("", 11, ThemeFactory.COR_DESTAQUE)
    direita.add_child(_pontos)
    for chave in ["FOR", "VIT", "AGI", "INT", "PER"]:
        var h := HBoxContainer.new()
        direita.add_child(h)
        var nome := ThemeFactory.rotulo(chave, 12, ThemeFactory.COR_TEXTO_FRACO)
        nome.custom_minimum_size = Vector2(52, 0)
        h.add_child(nome)
        var valor := ThemeFactory.rotulo("0", 15, ThemeFactory.COR_TEXTO)
        valor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        h.add_child(valor)
        _valores["atrib_" + chave] = valor
        var mais := Button.new()
        mais.text = "+"
        mais.custom_minimum_size = Vector2(30, 24)
        mais.add_theme_font_size_override("font_size", 14)
        mais.tooltip_text = "Gastar 1 ponto em " + chave
        mais.pressed.connect(_gastar_ponto.bind(chave))
        h.add_child(mais)
        _botoes_atributo[chave] = mais

    col.add_child(HSeparator.new())

    var linha_tit_ess := HBoxContainer.new()
    col.add_child(linha_tit_ess)
    var tit_ess := ThemeFactory.rotulo("ESSÊNCIAS", 11, ThemeFactory.COR_TEXTO_FRACO)
    tit_ess.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    linha_tit_ess.add_child(tit_ess)
    _ess_contagem = ThemeFactory.rotulo("0/5", 11, ThemeFactory.COR_DESTAQUE)
    linha_tit_ess.add_child(_ess_contagem)
    var rolagem_ess := ScrollContainer.new()
    rolagem_ess.custom_minimum_size = Vector2(0, 130)
    rolagem_ess.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
    col.add_child(rolagem_ess)
    _slots_box = VBoxContainer.new()
    _slots_box.add_theme_constant_override("separation", 3)
    _slots_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    rolagem_ess.add_child(_slots_box)
    _ess_nota = ThemeFactory.rotulo("Selada — só pode ser removida pagando um Xamã na cidade, com perda de Sanidade.", 9, Color(0.560, 0.500, 0.420))
    _ess_nota.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    col.add_child(_ess_nota)


func _adicionar_linha(pai: VBoxContainer, chave: String, nome: String, inicial: String) -> void:
    var h := HBoxContainer.new()
    pai.add_child(h)
    var rot := ThemeFactory.rotulo(nome, 12, ThemeFactory.COR_TEXTO_FRACO)
    rot.custom_minimum_size = Vector2(150, 0)
    h.add_child(rot)
    var valor := ThemeFactory.rotulo(inicial, 15, ThemeFactory.COR_TEXTO)
    valor.size_flags_horizontal = Control.SIZE_EXPAND_FILL
    h.add_child(valor)
    _valores[chave] = valor


func alternar(run) -> void:
    if visible:
        fechar()
    else:
        abrir(run)


func abrir(run) -> void:
    _run = run
    atualizar(run)
    visible = true


func fechar() -> void:
    visible = false


func atualizar(run) -> void:
    if run == null or run.player == null:
        return
    _run = run
    var p: PlayerCharacter = run.player
    _valores["classe_base"].text = p.classe_base
    _valores["classe_secreta"].text = p.classes_secretas_texto()
    _valores["nivel"].text = "Nível %d  ·  %d/%d XP" % [p.nivel, p.xp, p.xp_para_proximo()]
    _valores["pocoes"].text = "%d  (Q fora de combate)" % p.pocoes
    _valores["ferimentos"].text = p.ferimentos_texto()
    _pontos.text = ("Pontos livres: %d" % p.pontos_atributo) if p.pontos_atributo > 0 else ""
    for chave in _botoes_atributo:
        var botao: Button = _botoes_atributo[chave]
        botao.disabled = p.pontos_atributo <= 0
    _valores["peso"].text = "%.1f / %d kg" % [p.peso_atual, roundi(p.capacidade_peso())]
    _valores["movimento"].text = "%d m por turno" % p.movimento_maximo_turno()
    _valores["paladar_gosta"].text = FoodDB.texto_tags(p.paladar_gostos)
    _valores["paladar_gosta"].add_theme_font_size_override("font_size", 11)
    _valores["paladar_nojo"].text = FoodDB.texto_tags(p.paladar_nojos)
    _valores["paladar_nojo"].add_theme_font_size_override("font_size", 11)
    for id in _membros_labels:
        var label: Label = _membros_labels[id]
        if p.membro_intacto(id):
            label.text = "Intacto"
            label.add_theme_color_override("font_color", Color(0.560, 0.700, 0.520))
        else:
            label.text = "AMPUTADO (Regenerável na Catedral da Cidade ou por Sacerdote avançado)"
            label.add_theme_color_override("font_color", Color(0.930, 0.330, 0.280))
    var bonus_eq := p.bonus_equipamento()
    for chave in ["FOR", "VIT", "AGI", "INT", "PER"]:
        var base_val := int(p.atributos()[chave])
        var extra_eq := int(bonus_eq.get(chave, 0))
        _valores["atrib_" + chave].text = "%d (+%d)" % [base_val, extra_eq] if extra_eq > 0 else str(base_val)
    _atualizar_essencias(p)



func _gastar_ponto(chave: String) -> void:
    if _run == null or _run.player == null:
        return
    if _run.player.gastar_ponto(chave):
        atualizar(_run)
        atributo_alterado.emit()


func _atualizar_essencias(p: PlayerCharacter) -> void:
    if _slots_box == null:
        return
    for filho in _slots_box.get_children():
        filho.queue_free()
    _ess_contagem.text = "%d/%d slots" % [p.essencias_preenchidas(), p.essencias_slots_max]
    var custo := 0
    for i in p.essencias_slots_max:
        var linha := VBoxContainer.new()
        linha.add_theme_constant_override("separation", 0)
        _slots_box.add_child(linha)
        var topo := HBoxContainer.new()
        topo.add_theme_constant_override("separation", 8)
        linha.add_child(topo)
        var numero := ThemeFactory.rotulo("%d" % (i + 1), 10, ThemeFactory.COR_TEXTO_FRACO)
        numero.custom_minimum_size = Vector2(18, 0)
        topo.add_child(numero)
        var id := p.essencia_em(i)
        if id == "":
            var vazio := ThemeFactory.rotulo("Vazio", 11, ThemeFactory.COR_TEXTO_FRACO)
            vazio.size_flags_horizontal = Control.SIZE_EXPAND_FILL
            topo.add_child(vazio)
            continue
        var nome := ThemeFactory.rotulo("%s  [%s]" % [EssenciaDB.nome(id), EssenciaDB.rank(id)], 11, EssenciaDB.cor_rank(id))
        nome.size_flags_horizontal = Control.SIZE_EXPAND_FILL
        nome.clip_text = true
        topo.add_child(nome)
        var extra := ThemeFactory.rotulo(EssenciaDB.extracao_texto(id, p), 9, Color(0.620, 0.570, 0.470))
        topo.add_child(extra)
        var efeitos := ThemeFactory.rotulo(EssenciaDB.efeitos_texto(id), 9, Color(0.650, 0.610, 0.520))
        efeitos.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
        linha.add_child(efeitos)
        custo = maxi(custo, p.custo_remocao_essencia(id))
    if p.tem_classe_secreta(PlayerCharacter.CLASSE_SECRETA_QUIMERA):
        _ess_nota.text = "Quimera desperta: 9 slots. Seladas — só um Xamã na cidade as remove, com perda de Sanidade. Custo atual: %d de ouro (dobra por cópia)." % custo
    elif p.essencias_preenchidas() > 0:
        _ess_nota.text = "Selada — só pode ser removida pagando um Xamã na cidade, com perda de Sanidade. Custo atual: %d de ouro (dobra por cópia)." % custo
    else:
        _ess_nota.text = "Selada — só pode ser removida pagando um Xamã na cidade, com perda de Sanidade."
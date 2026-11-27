extends Node2D
## Controlador do Andar 1: caverna procedural, turnos, visão, giz, portais e sobrevivência.
## O mapa é gerado uma única vez por run e nunca é regenerado durante a semana.

const CENA_MENU := "res://main.tscn"
const ZOOM_CAMERA := 1.4

@onready var cave_view: CaveView = $World/CaveView
@onready var player_actor: PlayerActor = $World/Player
@onready var camera: Camera2D = $World/Camera2D
@onready var hud: GameHUD = $UILayer/HUD
@onready var ficha: CharacterSheet = $UILayer/Ficha
@onready var tela_fim: EndScreen = $UILayer/TelaFim
@onready var fade: ColorRect = $UILayer/Fade
@onready var overlay_descanso: Control = $UILayer/Descanso
@onready var dialogo: DialogModal = $UILayer/Dialogo
@onready var transicao: TransitionScreen = $UILayer/Transicao

var mapa: Caverna
var _movendo := false
var _ocupado := false
var _fim := false
var _rng := RandomNumberGenerator.new()
var _buffer_direcao := Vector2i.ZERO
var _buffer_tempo := 0.0
var _portal_pendente := ""
var _banner: PanelContainer
var _banner_titulo: Label
var _banner_sub: Label
var _banner_tween: Tween
var _prompt: Label


func _ready() -> void:
    var tema := ThemeFactory.criar_tema()
    hud.theme = tema
    ficha.theme = tema
    tela_fim.theme = tema
    dialogo.theme = tema
    transicao.theme = tema
    _criar_banner(tema)
    _criar_descanso(tema)
    _criar_prompt(tema)

    _rng.randomize()
    RunState.iniciar_run()
    _iniciar_caverna()
    hud.configurar_minimapa(mapa, RunState)

    tela_fim.reiniciar.connect(_reiniciar)
    tela_fim.voltar_menu.connect(_voltar_menu)
    dialogo.confirmado.connect(_dialogo_confirmado)
    dialogo.cancelado.connect(_dialogo_cancelado)
    transicao.continuar.connect(_transicao_continuar)
    transicao.reiniciar.connect(_reiniciar)
    fade.visible = false

    _atualizar_tudo()
    hud.registrar_evento("Você desperta sobre um portal apagado. A tocha é tudo que resta.")
    hud.registrar_evento("Túneis e salas se abrem na escuridão à sua volta.")
    _mostrar_banner("ANDAR 1 — CAVERNAS DOS GOBLINS", "Seu portal está apagado. A tocha é tudo que resta.", 3.4)


func _iniciar_caverna() -> void:
    var semente := int(_rng.randi())
    RunState.semente_caverna = semente
    mapa = Caverna.criar(semente)
    RunState.caverna = mapa
    var nev := FogOfWar.new()
    nev.configurar(mapa)
    RunState.nevoa = nev

    RunState.posicao = mapa.spawn
    RunState.metros_restantes = RunState.player.movimento_maximo_turno()
    RunState.fenda_ativa = false
    # Abre entre o início do Dia 2 (turno 144) e o fim do Dia 6 (turno 828),
    # ficando aberta por 36 turnos (6 horas).
    RunState.fenda_turno_agendado = _rng.randi_range(Consts.TURNOS_POR_DIA, Consts.TURNOS_POR_DIA * 5 + 108)
    RunState.fenda_turno_abertura = RunState.fenda_turno_agendado

    cave_view.construir(mapa, nev)
    player_actor.configurar(mapa, mapa.spawn)

    var largura_mundo := float(mapa.largura) * Consts.TILE
    var altura_mundo := float(mapa.altura) * Consts.TILE
    camera.limit_left = 0
    camera.limit_top = 0
    camera.limit_right = int(largura_mundo)
    camera.limit_bottom = int(altura_mundo)
    camera.zoom = Vector2(ZOOM_CAMERA, ZOOM_CAMERA)
    camera.global_position = player_actor.global_position
    camera.reset_smoothing()


func _process(delta: float) -> void:
    if player_actor != null:
        camera.global_position = player_actor.global_position
    _buffer_tempo = maxf(0.0, _buffer_tempo - delta)


func _unhandled_input(evento: InputEvent) -> void:
    if _fim:
        return
    # Tecla segurada não repete a ação: cada quadrado exige um toque novo.
    if evento is InputEventKey and evento.echo:
        return
    if dialogo.visible:
        if evento.is_action_pressed("ui_cancel"):
            _dialogo_cancelado()
            get_viewport().set_input_as_handled()
        return
    if transicao.visible:
        return
    if evento.is_action_pressed("ficha"):
        ficha.alternar(RunState)
        get_viewport().set_input_as_handled()
        return
    if evento.is_action_pressed("ui_cancel"):
        if ficha.visible:
            ficha.fechar()
        else:
            _voltar_menu()
        get_viewport().set_input_as_handled()
        return
    if _bloqueado():
        return
    if evento.is_action_pressed("interagir"):
        _interagir()
        get_viewport().set_input_as_handled()
    elif evento.is_action_pressed("giz"):
        _marcar_giz(evento is InputEventKey and evento.shift_pressed)
        get_viewport().set_input_as_handled()
    elif evento.is_action_pressed("minimapa"):
        _alternar_minimapa()
        get_viewport().set_input_as_handled()
    elif evento.is_action_pressed("encerrar_turno"):
        _encerrar_turno(true)
    elif evento.is_action_pressed("descansar"):
        _dormir()
    elif evento.is_action_pressed("mover_cima"):
        _passo(Vector2i.UP)
    elif evento.is_action_pressed("mover_baixo"):
        _passo(Vector2i.DOWN)
    elif evento.is_action_pressed("mover_esquerda"):
        _passo(Vector2i.LEFT)
    elif evento.is_action_pressed("mover_direita"):
        _passo(Vector2i.RIGHT)


func _bloqueado() -> bool:
    return _fim or _ocupado or ficha.visible or dialogo.visible or transicao.visible


func _passo(direcao: Vector2i) -> void:
    if _bloqueado():
        return
    if _movendo:
        _buffer_direcao = direcao
        _buffer_tempo = 0.12
        return
    if RunState.metros_restantes <= 0:
        return
    if RunState.player.estamina_atual < Consts.ESTAMINA_POR_METRO:
        _flutuar("Sem fôlego", Color(0.90, 0.68, 0.45))
        return
    var destino: Vector2i = RunState.posicao + direcao
    if not mapa.eh_andavel(destino):
        player_actor.bater(direcao)
        return

    RunState.posicao = destino
    RunState.metros_restantes -= 1
    RunState.passos_totais += 1
    RunState.player.estamina_atual = maxf(0.0, RunState.player.estamina_atual - Consts.ESTAMINA_POR_METRO)
    if destino == mapa.spawn:
        _mostrar_banner("O PORTAL ESTÁ APAGADO", "Você ainda não pode voltar à superfície.", 2.0)
    elif destino == mapa.portal_azul:
        hud.registrar_evento("O Portal Azul pulsa sob seus pés. Pressione E.")
    elif destino == mapa.portal_vermelho:
        hud.registrar_evento("O Portal Vermelho crepita. Pressione E — se tiver coragem.")
    elif RunState.fenda_ativa and destino == mapa.celula_fenda:
        hud.registrar_evento("A Fenda Oculta vibra ao seu lado.")

    _atualizar_tudo()
    _movendo = true
    player_actor.mover_para(destino, direcao)
    await player_actor.movimento_concluido
    _movendo = false
    if _buffer_tempo > 0.0 and not _bloqueado() and RunState.metros_restantes > 0:
        var proxima := _buffer_direcao
        _buffer_direcao = Vector2i.ZERO
        _buffer_tempo = 0.0
        _passo(proxima)
        return
    if RunState.metros_restantes <= 0 and not _fim:
        _encerrar_turno(false)


func _encerrar_turno(manual: bool) -> void:
    if _fim or _ocupado or ficha.visible or dialogo.visible or transicao.visible:
        return
    _ocupado = true
    var andou_todos := RunState.metros_restantes <= 0
    if manual and RunState.metros_restantes > 0:
        RunState.survival.recuperar_estamina_fim_turno(RunState.player)
    var eventos := RunState.survival.processar_turno(RunState.player, andou_todos)
    RunState.clock.avancar(1)
    RunState.metros_restantes = RunState.player.movimento_maximo_turno()
    _atualizar_tudo()
    _reagir_eventos(eventos)
    if _verificar_fim():
        return
    await get_tree().create_timer(0.05).timeout
    _ocupado = false
    await _verificar_desmaio()


func _dormir() -> void:
    if _bloqueado() or RunState.player.em_combate:
        return
    _ocupado = true
    RunState.descansos += 1
    overlay_descanso.visible = true
    overlay_descanso.modulate.a = 0.0
    var entrada := create_tween()
    entrada.tween_property(overlay_descanso, "modulate:a", 1.0, 0.3)
    await get_tree().create_timer(0.45).timeout

    var resultado: Dictionary = RunState.survival.descansar(RunState.player)
    var turnos := int(resultado.get("turnos", 0))
    RunState.clock.avancar(turnos)
    RunState.metros_restantes = RunState.player.movimento_maximo_turno()
    _atualizar_tudo()
    _reagir_eventos(resultado.get("eventos", {}))

    await get_tree().create_timer(0.9).timeout
    var saida := create_tween()
    saida.tween_property(overlay_descanso, "modulate:a", 0.0, 0.35)
    await saida.finished
    overlay_descanso.visible = false
    _ocupado = false
    _verificar_fim()


func _verificar_desmaio() -> void:
    if _fim or not RunState.survival.pode_desmaiar():
        return
    if _rng.randf() > 0.35:
        return
    _ocupado = true
    RunState.desmaios += 1
    _flutuar("Desmaiou de cansaço!", Color(0.92, 0.60, 0.52))
    _mostrar_banner("DESMAIO", "O cansaço apaga seus sentidos por 3 turnos.", 1.6)
    hud.registrar_evento("Você desmaiou de cansaço. Três turnos se perdem.")
    await get_tree().create_timer(0.8).timeout
    for i in SurvivalState.DESMAIO_TURNOS:
        var eventos := RunState.survival.processar_turno_inconsciente(RunState.player)
        RunState.clock.avancar(1)
        RunState.metros_restantes = RunState.player.movimento_maximo_turno()
        _atualizar_tudo()
        _reagir_eventos(eventos)
        if _verificar_fim():
            return
        await get_tree().create_timer(0.6).timeout
    _ocupado = false


func _verificar_fim() -> bool:
    if RunState.player.hp_atual <= 0.0:
        _fim = true
        _derrota()
        return true
    if RunState.clock.finalizado():
        _fim = true
        _puxao_portal()
        return true
    return false


func _puxao_portal() -> void:
    _fim = true
    fade.visible = true
    fade.color = Color(1.0, 0.96, 0.88, 0.0)
    var tw := create_tween()
    tw.tween_property(fade, "color", Color(1.0, 0.96, 0.88, 0.90), 0.20)
    tw.tween_property(fade, "color", Color(0.0, 0.0, 0.0, 1.0), 0.95)
    await tw.finished
    fade.visible = false
    tela_fim.mostrar_puxao(RunState)


func _derrota() -> void:
    fade.visible = true
    fade.color = Color(0.0, 0.0, 0.0, 0.0)
    var tw := create_tween()
    tw.tween_property(fade, "color", Color(0.0, 0.0, 0.0, 1.0), 0.9)
    await tw.finished
    fade.visible = false
    tela_fim.mostrar_derrota(RunState)


func _atualizar_tudo() -> void:
    _verificar_fenda()
    _atualizar_visao()
    if cave_view != null:
        cave_view.mostrar_fenda(RunState.fenda_ativa)
    hud.atualizar(RunState)
    if ficha.visible:
        ficha.atualizar(RunState)
    _atualizar_prompt()


func _atualizar_visao() -> void:
    if mapa == null or RunState.nevoa == null or RunState.survival == null:
        return
    var raio := RunState.raio_visao()
    RunState.nevoa.atualizar(RunState.posicao, mapa, raio)
    cave_view.atualizar_nevoa(RunState.nevoa)
    player_actor.aplicar_tocha(RunState.survival.tocha_ratio(), raio)


func _verificar_fenda() -> void:
    if mapa == null or RunState.fenda_turno_agendado < 0:
        return
    var estava := RunState.fenda_ativa
    var turno := RunState.clock.turno
    var agendado := RunState.fenda_turno_agendado
    RunState.fenda_ativa = turno >= agendado and turno < agendado + RunState.FENDA_DURACAO
    if RunState.fenda_ativa and not estava:
        hud.registrar_evento("Você ouve uma distorção arcana ecoar pela caverna...")
        _mostrar_banner("UMA FENDA SE ABRE", "Algo dourado e roxo pulsa em algum lugar da caverna.", 2.8)
    elif estava and not RunState.fenda_ativa:
        hud.registrar_evento("A Fenda Oculta se fechou.")


func _reagir_eventos(eventos: Dictionary) -> void:
    if eventos.get("tocha_apagada", false):
        _mostrar_banner("A TOCHA SE APAGOU", "A escuridão se fecha. Sua sanidade cai mais rápido.", 2.6)
        hud.registrar_evento("A tocha se apagou. O breu avança.")
    if eventos.get("fome_critica", false):
        _flutuar("-2 Vida (fome)", Color(0.88, 0.42, 0.36))


# ---------------------------------------------------------------- interação

func _interagir() -> void:
    if _movendo:
        return
    match _alvo_interacao():
        "azul":
            _abrir_dialogo_portal("azul")
        "vermelho":
            _abrir_dialogo_portal("vermelho")
        "fenda":
            _tocar_fenda()
        _:
            hud.registrar_evento("Não há nada ao seu alcance.")


func _alvo_interacao() -> String:
    if mapa == null:
        return ""
    var c := RunState.posicao
    if _perto(c, mapa.portal_azul):
        return "azul"
    if _perto(c, mapa.portal_vermelho):
        return "vermelho"
    if RunState.fenda_ativa and mapa.sala_fenda >= 0 and _perto(c, mapa.celula_fenda):
        return "fenda"
    return ""


func _perto(a: Vector2i, b: Vector2i) -> bool:
    return absi(a.x - b.x) + absi(a.y - b.y) <= 1


func _atualizar_prompt() -> void:
    if _prompt == null:
        return
    match _alvo_interacao():
        "azul":
            _prompt.text = "E  ·  entrar no Portal Azul"
        "vermelho":
            _prompt.text = "E  ·  arriscar o Portal de Anomalia"
        "fenda":
            _prompt.text = "E  ·  tocar a Fenda Oculta"
        _:
            _prompt.text = ""
    _prompt.visible = not _prompt.text.is_empty() and not _bloqueado()


func _abrir_dialogo_portal(tipo: String) -> void:
    if _bloqueado():
        return
    _portal_pendente = tipo
    _ocupado = true
    _atualizar_prompt()
    if tipo == "azul":
        dialogo.mostrar(
            "PORTAL AZUL",
            "Atenção: Uma vez que descer para o Andar 2, não há retorno até o final do 7º dia. Deseja entrar?",
            "DESCER PARA O ANDAR 2"
        )
    else:
        dialogo.mostrar(
            "PORTAL DE ANOMALIA",
            "Portal de Anomalia: Atalho aleatório e extremamente hostil (pode levar direto até o Andar 3). Sem retorno. Deseja arriscar?",
            "ARRISCAR"
        )


func _dialogo_confirmado() -> void:
    dialogo.fechar()
    var tipo := _portal_pendente
    _portal_pendente = ""
    match tipo:
        "azul":
            hud.registrar_evento("O Portal Azul engole você em um clarão frio.")
            _mostrar_transicao(
                "VOCÊ DESCEU PARA O ANDAR 2",
                "Você desceu para o Andar 2 — Em desenvolvimento",
                "Uma vez no Andar 2, não há retorno até o final do 7º dia.",
                Color(0.42, 0.66, 1.0)
            )
        "vermelho":
            var andar := _rng.randi_range(2, 3)
            hud.registrar_evento("O Portal de Anomalia arranca você da caverna.")
            _mostrar_transicao(
                "O PORTAL DE ANOMALIA SE ABRE",
                "A anomalia arremessa você para o Andar %d — Em desenvolvimento" % andar,
                "Nenhum caminho de volta foi deixado.",
                Color(1.0, 0.40, 0.32)
            )
        _:
            _ocupado = false


func _dialogo_cancelado() -> void:
    dialogo.fechar()
    _portal_pendente = ""
    _ocupado = false
    hud.registrar_evento("Você recua. O portal continua pulsando.")
    _atualizar_prompt()


func _tocar_fenda() -> void:
    if RunState.player.possui_chave_fenda:
        hud.registrar_evento("A chave lendária faz a fenda estremecer e se abrir.")
        _mostrar_transicao(
            "SALA SECRETA DA FENDA",
            "A Fenda Oculta se abre para a Sala Secreta — Em desenvolvimento",
            "Um lugar que não deveria existir dentro da caverna.",
            Color(0.92, 0.76, 0.40)
        )
        return
    hud.registrar_evento("A fenda ressoa, mas exige um catalisador de criatura Lendária ou do Chefe do andar para se abrir.")
    _flutuar("A fenda ressoa...", Color(0.92, 0.78, 0.46))
    _mostrar_banner("A FENDA RESSOA", "Ela exige um catalisador de criatura Lendária ou do Chefe do andar.", 3.2)


func _mostrar_transicao(titulo: String, corpo: String, detalhe: String, cor: Color) -> void:
    _ocupado = true
    fade.visible = true
    fade.color = Color(cor.r, cor.g, cor.b, 0.0)
    var tw := create_tween()
    tw.tween_property(fade, "color", Color(cor.r, cor.g, cor.b, 0.72), 0.22)
    tw.tween_property(fade, "color", Color(0.0, 0.0, 0.0, 1.0), 0.55)
    await tw.finished
    fade.visible = false
    transicao.mostrar(titulo, corpo, detalhe, cor)


func _transicao_continuar() -> void:
    transicao.fechar()
    _portal_pendente = ""
    _ocupado = false
    hud.registrar_evento("Você permanece no Andar 1. A caverna ainda espera.")
    _atualizar_tudo()


# ---------------------------------------------------------------- giz e mapa

func _marcar_giz(ciclar := false) -> void:
    if _bloqueado():
        return
    if ciclar:
        RunState.giz_estilo = (RunState.giz_estilo + 1) % RunState.NOMES_GIZ.size()
        hud.registrar_evento("Símbolo de giz: %s." % RunState.NOMES_GIZ[RunState.giz_estilo])
        hud.atualizar(RunState)
        return
    var alvo := RunState.posicao
    var frente := RunState.posicao + player_actor.direcao()
    var tipo_frente := mapa.get_celula(frente)
    if tipo_frente == Caverna.Celula.ROCHA or tipo_frente == Caverna.Celula.ESTALAGMITE:
        alvo = frente

    if RunState.marcas.has(alvo):
        RunState.giz_estilo = (RunState.giz_estilo + 1) % RunState.NOMES_GIZ.size()
        RunState.marcas[alvo] = RunState.giz_estilo
        cave_view.reconstruir_marcas(RunState.marcas)
        hud.registrar_evento("Símbolo de giz trocado para %s." % RunState.NOMES_GIZ[RunState.giz_estilo])
        hud.atualizar(RunState)
        return

    if RunState.giz_usos <= 0:
        hud.registrar_evento("Seu giz está gasto. Nenhuma marca é possível.")
        return

    RunState.giz_usos -= 1
    RunState.marcas[alvo] = RunState.giz_estilo
    cave_view.adicionar_marca(alvo, RunState.giz_estilo)
    hud.registrar_evento("Você marcou a rocha com giz.")
    hud.atualizar(RunState)


func _alternar_minimapa() -> void:
    var estado := hud.alternar_minimapa()
    if estado < 0:
        hud.registrar_evento("Sem mapa: só um Rastreador sabe ler a caverna.")
        return
    hud.atualizar(RunState)


# ---------------------------------------------------------------- interface

func _flutuar(texto: String, cor: Color) -> void:
    var rotulo := Label.new()
    rotulo.text = texto
    rotulo.add_theme_font_size_override("font_size", 13)
    rotulo.add_theme_color_override("font_color", cor)
    rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
    rotulo.add_theme_constant_override("outline_size", 4)
    rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    rotulo.custom_minimum_size = Vector2(180, 0)
    rotulo.position = Vector2(-90, -38)
    rotulo.z_index = 20
    player_actor.add_child(rotulo)
    var tw := create_tween()
    tw.set_parallel(true)
    tw.tween_property(rotulo, "position:y", -66.0, 1.2).set_ease(Tween.EASE_OUT)
    tw.tween_property(rotulo, "modulate:a", 0.0, 1.0).set_delay(0.4)
    tw.set_parallel(false)
    tw.tween_interval(1.3)
    tw.tween_callback(rotulo.queue_free)


func _criar_banner(tema: Theme) -> void:
    var caixa := CenterContainer.new()
    caixa.name = "Banner"
    caixa.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
    caixa.offset_top = 88
    caixa.offset_bottom = 190
    caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
    $UILayer.add_child(caixa)

    _banner = PanelContainer.new()
    _banner.theme = tema
    _banner.add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.030, 0.030, 0.038, 0.88), ThemeFactory.COR_BORDA))
    _banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _banner.visible = false
    caixa.add_child(_banner)

    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 2)
    _banner.add_child(col)

    _banner_titulo = ThemeFactory.titulo("", 17, ThemeFactory.COR_DESTAQUE, 3)
    _banner_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(_banner_titulo)

    _banner_sub = ThemeFactory.rotulo("", 11, ThemeFactory.COR_TEXTO_FRACO)
    _banner_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(_banner_sub)


func _mostrar_banner(titulo: String, subtitulo: String, duracao := 2.4) -> void:
    if _banner == null:
        return
    _banner_titulo.text = titulo
    _banner_sub.text = subtitulo
    _banner.visible = true
    _banner.modulate.a = 0.0
    if _banner_tween != null and _banner_tween.is_valid():
        _banner_tween.kill()
    _banner_tween = create_tween()
    _banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.3)
    _banner_tween.tween_interval(duracao)
    _banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.5)
    _banner_tween.tween_callback(func(): _banner.visible = false)


func _criar_prompt(tema: Theme) -> void:
    var caixa := CenterContainer.new()
    caixa.name = "Prompt"
    caixa.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
    caixa.offset_top = -188
    caixa.offset_bottom = -128
    caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
    $UILayer.add_child(caixa)

    _prompt = ThemeFactory.rotulo("", 14, ThemeFactory.COR_DESTAQUE)
    _prompt.theme = tema
    _prompt.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
    _prompt.add_theme_constant_override("outline_size", 6)
    _prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    _prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _prompt.visible = false
    caixa.add_child(_prompt)


func _criar_descanso(tema: Theme) -> void:
    overlay_descanso.visible = false
    overlay_descanso.mouse_filter = Control.MOUSE_FILTER_IGNORE
    overlay_descanso.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

    var fundo := ColorRect.new()
    fundo.color = Color(0.006, 0.006, 0.010, 0.985)
    fundo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    fundo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    overlay_descanso.add_child(fundo)

    var centro := CenterContainer.new()
    centro.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    centro.mouse_filter = Control.MOUSE_FILTER_IGNORE
    overlay_descanso.add_child(centro)

    var col := VBoxContainer.new()
    col.theme = tema
    col.add_theme_constant_override("separation", 8)
    centro.add_child(col)

    var tit := ThemeFactory.titulo("VOCÊ DORME NO CHÃO", 22, ThemeFactory.COR_DESTAQUE, 5)
    tit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(tit)
    var sub := ThemeFactory.rotulo("20 turnos passam na escuridão...", 13, ThemeFactory.COR_TEXTO_FRACO)
    sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(sub)


func _reiniciar() -> void:
    get_tree().reload_current_scene()


func _voltar_menu() -> void:
    get_tree().change_scene_to_file(CENA_MENU)

extends Node2D
## Controlador do Andar 1: turnos, movimento tático, descanso, desmaio e portal.

const CENA_MENU := "res://main.tscn"

@onready var cave_view: CaveView = $World/CaveView
@onready var player_actor: PlayerActor = $World/Player
@onready var camera: Camera2D = $World/Camera2D
@onready var hud: GameHUD = $UILayer/HUD
@onready var ficha: CharacterSheet = $UILayer/Ficha
@onready var tela_fim: EndScreen = $UILayer/TelaFim
@onready var fade: ColorRect = $UILayer/Fade
@onready var overlay_descanso: Control = $UILayer/Descanso

var mapa: CaveMap
var _movendo := false
var _ocupado := false
var _fim := false
var _rng := RandomNumberGenerator.new()
var _buffer_direcao := Vector2i.ZERO
var _buffer_tempo := 0.0
var _banner: PanelContainer
var _banner_titulo: Label
var _banner_sub: Label
var _banner_tween: Tween


func _ready() -> void:
    var tema := ThemeFactory.criar_tema()
    hud.theme = tema
    ficha.theme = tema
    tela_fim.theme = tema
    _criar_banner(tema)
    _criar_descanso(tema)

    _rng.randomize()
    RunState.iniciar_run()
    mapa = CaveMap.new()
    cave_view.construir(mapa)
    player_actor.configurar(mapa, mapa.spawn)
    RunState.posicao = mapa.spawn
    RunState.metros_restantes = RunState.player.movimento_maximo_turno()

    camera.global_position = player_actor.global_position
    camera.reset_smoothing()
    _atualizar_tudo()
    player_actor.aplicar_tocha(RunState.survival.tocha_ratio())

    tela_fim.reiniciar.connect(_reiniciar)
    tela_fim.voltar_menu.connect(_voltar_menu)
    fade.visible = false
    _mostrar_banner("ANDAR 1 — CAVERNAS DOS GOBLINS", "Seu portal está apagado. A tocha é tudo que resta.", 3.0)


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
    if evento.is_action_pressed("encerrar_turno"):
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
    return _fim or _ocupado or ficha.visible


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
    if destino == mapa.portal:
        _mostrar_banner("O PORTAL ESTÁ APAGADO", "Você ainda não pode voltar à superfície.", 2.0)
    _movendo = true
    hud.atualizar(RunState)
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
    if _fim or _ocupado or ficha.visible:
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
    player_actor.aplicar_tocha(RunState.survival.tocha_ratio())
    hud.atualizar(RunState)
    if ficha.visible:
        ficha.atualizar(RunState)


func _reagir_eventos(eventos: Dictionary) -> void:
    if eventos.get("tocha_apagada", false):
        _mostrar_banner("A TOCHA SE APAGOU", "A escuridão se fecha. Sua sanidade cai mais rápido.", 2.6)
    if eventos.get("fome_critica", false):
        _flutuar("-2 Vida (fome)", Color(0.88, 0.42, 0.36))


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

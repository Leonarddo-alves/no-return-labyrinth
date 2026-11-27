extends Node2D
## Controlador do Andar 1: caverna procedural, turnos, visão, giz, portais e sobrevivência.
## O mapa é gerado uma única vez por run e nunca é regenerado durante a semana.

const CENA_MENU := "res://main.tscn"
const ZOOM_CAMERA := 1.4

@onready var cave_view: CaveView = $World/CaveView
@onready var player_actor: PlayerActor = $World/Player
@onready var inimigos: EnemyField = $World/Inimigos
@onready var camera: Camera2D = $World/Camera2D
@onready var hud: GameHUD = $UILayer/HUD
@onready var ficha: CharacterSheet = $UILayer/Ficha
@onready var tela_fim: EndScreen = $UILayer/TelaFim
@onready var fade: ColorRect = $UILayer/Fade
@onready var overlay_descanso: Control = $UILayer/Descanso
@onready var dialogo: DialogModal = $UILayer/Dialogo
@onready var transicao: TransitionScreen = $UILayer/Transicao
@onready var batalha: BattleOverlay = $UILayer/Batalha
@onready var itens: ItensField = $World/Itens
@onready var inventario_tela: InventoryScreen = $UILayer/Inventario
@onready var essencia_painel: EssencePanel = $UILayer/Essencia

var mapa: Caverna
var _movendo := false
var _ocupado := false
var _fim := false
var _rng := RandomNumberGenerator.new()
var _buffer_direcao := Vector2i.ZERO
var _buffer_tempo := 0.0
var _portal_pendente := ""
var _recarga_sacerdote := 0
var _shake := 0.0
var _banner: PanelContainer
var _banner_titulo: Label
var _banner_sub: Label
var _banner_tween: Tween
var _prompt: Label
var _batalha_estado: BattleState


func _ready() -> void:
    var tema := ThemeFactory.criar_tema()
    hud.theme = tema
    ficha.theme = tema
    tela_fim.theme = tema
    dialogo.theme = tema
    transicao.theme = tema
    batalha.theme = tema
    inventario_tela.theme = tema
    essencia_painel.theme = tema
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
    batalha.batalha_encerrada.connect(_batalha_encerrada)
    batalha.inimigo_morto.connect(_registrar_morte_batalha)
    inventario_tela.alterado.connect(_atualizar_tudo)
    inventario_tela.evento.connect(_registrar_evento_ui)
    inventario_tela.pedir_pocao.connect(_beber_pocao_pela_mochila)
    essencia_painel.absorver.connect(_absorver_essencia)
    essencia_painel.guardar.connect(_guardar_essencia)
    essencia_painel.fechado.connect(_essencia_fechada)
    ficha.atributo_alterado.connect(_atualizar_tudo)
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
    RunState.combate = CombatState.new()
    var povoamento := GoblinDB.povoar(mapa, _rng, RunState.dificuldade_id)
    var lista: Array[Inimigo] = povoamento.get("inimigos", [])
    var armadilhas: Array[Armadilha] = povoamento.get("armadilhas", [])
    RunState.combate.inimigos = lista
    RunState.combate.armadilhas = armadilhas
    RunState.fenda_ativa = false
    # Abre entre o início do Dia 2 (turno 144) e o fim do Dia 6 (turno 828),
    # ficando aberta por 36 turnos (6 horas).
    RunState.fenda_turno_agendado = _rng.randi_range(Consts.TURNOS_POR_DIA, Consts.TURNOS_POR_DIA * 5 + 108)
    RunState.fenda_turno_abertura = RunState.fenda_turno_agendado

    cave_view.construir(mapa, nev)
    player_actor.configurar(mapa, mapa.spawn)
    inimigos.construir(mapa, RunState.combate)
    itens.configurar(mapa, RunState)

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
    if _shake > 0.0:
        _shake = maxf(0.0, _shake - delta * 22.0)
        camera.offset = Vector2(_rng.randf_range(-_shake, _shake), _rng.randf_range(-_shake, _shake))
    elif camera.offset != Vector2.ZERO:
        camera.offset = Vector2.ZERO
    _buffer_tempo = maxf(0.0, _buffer_tempo - delta)


func _unhandled_input(evento: InputEvent) -> void:
    if _fim:
        return
    # Tecla segurada não repete a ação: cada quadrado exige um toque novo.
    if evento is InputEventKey and evento.echo:
        return
    if essencia_painel.visible or inventario_tela.visible:
        return
    if dialogo.visible:
        if evento.is_action_pressed("ui_cancel"):
            _dialogo_cancelado()
            get_viewport().set_input_as_handled()
        return
    if transicao.visible:
        return
    if batalha.visible:
        return
    if evento.is_action_pressed("inventario"):
        if ficha.visible:
            ficha.fechar()
        inventario_tela.abrir(RunState)
        _atualizar_prompt()
        get_viewport().set_input_as_handled()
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
    elif evento.is_action_pressed("pocao"):
        _beber_pocao()
        get_viewport().set_input_as_handled()
    elif evento.is_action_pressed("sacerdote"):
        _usar_apoio_sacerdote()
        get_viewport().set_input_as_handled()
    elif evento.is_action_pressed("largar_mochila"):
        _largar_mochila()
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
    return (_fim or _ocupado or ficha.visible or dialogo.visible or transicao.visible
        or batalha.visible or inventario_tela.visible or essencia_painel.visible)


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
    var inimigo := RunState.combate.inimigo_em(destino)
    if inimigo != null:
        _iniciar_batalha(inimigo, RunState.nevoa.visivel_em(destino))
        return

    RunState.posicao = destino
    RunState.metros_restantes -= 1
    RunState.passos_totais += 1
    RunState.player.estamina_atual = maxf(0.0, RunState.player.estamina_atual - Consts.ESTAMINA_POR_METRO)
    RunState.combate.emitir_ruido(destino, CombatState.RUIDO_PASSO)
    var encontro_armadilha := _verificar_armadilha(destino)
    if _verificar_fim():
        return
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
    if encontro_armadilha != null and not _fim:
        _iniciar_batalha(encontro_armadilha, false)
        return
    if _buffer_tempo > 0.0 and not _bloqueado() and RunState.metros_restantes > 0:
        var proxima := _buffer_direcao
        _buffer_direcao = Vector2i.ZERO
        _buffer_tempo = 0.0
        _passo(proxima)
        return
    if RunState.metros_restantes <= 0 and not _fim and not batalha.visible:
        _encerrar_turno(false)


func _encerrar_turno(manual: bool) -> void:
    if _fim or _ocupado or ficha.visible or dialogo.visible or transicao.visible or batalha.visible:
        return
    _ocupado = true
    var andou_todos := RunState.metros_restantes <= 0
    if manual and RunState.metros_restantes > 0:
        RunState.survival.recuperar_estamina_fim_turno(RunState.player)
    var cansaco_extra := RunState.player.cansaco_extra_sobrecarga(RunState.survival.multiplicador)
    var eventos := RunState.survival.processar_turno(RunState.player, andou_todos, cansaco_extra)
    RunState.clock.avancar(1)
    _avancar_tempo_orbes(1)
    RunState.metros_restantes = RunState.player.movimento_maximo_turno()
    var avisos := Combate.tick_ferimentos(RunState)
    for aviso in avisos:
        hud.registrar_evento(aviso)
    var combate_iniciado: bool = await _turno_dos_inimigos()
    _atualizar_tudo()
    _reagir_eventos(eventos)
    if _verificar_fim():
        return
    _verificar_cerbero()
    await get_tree().create_timer(0.05).timeout
    _ocupado = false
    if combate_iniciado:
        return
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
    _avancar_tempo_orbes(turnos)
    RunState.metros_restantes = RunState.player.movimento_maximo_turno()
    _atualizar_tudo()
    _reagir_eventos(resultado.get("eventos", {}))

    await get_tree().create_timer(0.9).timeout
    var saida := create_tween()
    saida.tween_property(overlay_descanso, "modulate:a", 0.0, 0.35)
    await saida.finished
    overlay_descanso.visible = false
    _ocupado = false
    if not _verificar_fim():
        _verificar_cerbero()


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
        _avancar_tempo_orbes(1)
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
    tela_fim.mostrar_morte(RunState)


func _atualizar_tudo() -> void:
    _verificar_fenda()
    _atualizar_visao()
    _atualizar_combate()
    if cave_view != null:
        cave_view.mostrar_fenda(RunState.fenda_ativa)
    if inimigos != null:
        inimigos.sincronizar(RunState)
    if itens != null:
        itens.sincronizar(RunState)
    hud.atualizar(RunState)
    if ficha.visible:
        ficha.atualizar(RunState)
    if inventario_tela.visible:
        inventario_tela.atualizar()
    _atualizar_prompt()


func _atualizar_visao() -> void:
    if mapa == null or RunState.nevoa == null or RunState.survival == null:
        return
    var raio := RunState.raio_visao()
    RunState.nevoa.atualizar(RunState.posicao, mapa, raio)
    cave_view.atualizar_nevoa(RunState.nevoa)
    player_actor.aplicar_tocha(RunState.survival.tocha_ratio(), raio)


func _atualizar_combate() -> void:
    if RunState.combate == null or RunState.player == null:
        return
    RunState.combate.atualizar_cerco(RunState.posicao)
    RunState.player.em_combate = RunState.combate.em_combate(RunState.nevoa)
    _revelar_armadilhas()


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
        if RunState.player.avisa_fenda() and not RunState.fenda_aviso_dado:
            RunState.fenda_aviso_dado = true
            hud.registrar_evento("O Cajado Totêmico pulsa: a Fenda Oculta respira ao %s." % _direcao_para(mapa.celula_fenda))
    elif estava and not RunState.fenda_ativa:
        hud.registrar_evento("A Fenda Oculta se fechou.")


func _direcao_para(celula: Vector2i) -> String:
    var d := celula - RunState.posicao
    var horizontal := "Leste" if d.x > 0 else ("Oeste" if d.x < 0 else "")
    var vertical := "Sul" if d.y > 0 else ("Norte" if d.y < 0 else "")
    if horizontal == "" and vertical == "":
        return "seus pés"
    if horizontal == "":
        return vertical
    if vertical == "":
        return horizontal
    return "%s%s" % [vertical, horizontal.to_lower()]


func _reagir_eventos(eventos: Dictionary) -> void:
    if eventos.get("tocha_apagada", false):
        _mostrar_banner("A TOCHA SE APAGOU", "A escuridão se fecha. Sua sanidade cai mais rápido.", 2.6)
        hud.registrar_evento("A tocha se apagou. O breu avança.")
    if eventos.get("fome_critica", false):
        _flutuar("-2 Vida (fome)", Color(0.88, 0.42, 0.36))


# ---------------------------------------------------------------- essências e itens

func _registrar_evento_ui(texto: String) -> void:
    if texto != "":
        hud.registrar_evento(texto)


func _roolar_drops(inimigo: Inimigo) -> void:
    if inimigo == null:
        return
    var p: PlayerCharacter = RunState.player
    var chance := EssenciaDB.drop_chance(inimigo.variante) * RunState.multiplicador_drop_essencia
    if chance > 0.0 and _rng.randf() < chance:
        var ess_id := EssenciaDB.do_variante(inimigo.variante)
        RunState.adicionar_orbe(ess_id, inimigo.celula)
        hud.registrar_evento("Uma orbe luminosa flutua sobre o cadáver: %s [%s]." % [EssenciaDB.nome(ess_id), EssenciaDB.rank(ess_id)])
        hud.registrar_evento("Ela permanecerá 20 minutos (2 turnos). Pressione E ao pisar ou ficar ao lado.")
    if _rng.randf() < 0.35:
        p.inventario.adicionar("pedra_magica", 1)
        hud.registrar_evento("Você recolhe uma Pedra Mágica do corpo.")
    if _rng.randf() < 0.14:
        var amaldicoado := _rng.randf() < 0.28
        var indice := _rng.randi_range(0, ItemDB.EQUIPAVEIS_ALEATORIOS.size() - 1)
        var resultado := String(ItemDB.EQUIPAVEIS_ALEATORIOS[indice])
        p.inventario.adicionar("item_desconhecido", 1, false, amaldicoado, {"resultado": resultado})
        hud.registrar_evento("Um Item Não-Identificado cai nas suas mãos. Abra a mochila (I) para identificá-lo.")
    if inimigo.variante == "cacador" and _rng.randf() < 0.05:
        p.inventario.adicionar("adaga_dentada", 1)
        hud.registrar_evento("O Caçador deixa a Adaga Dentada de Snik. Um item nomeado!")
        _mostrar_banner("ITEM NOMEADO", "Adaga Dentada de Snik caiu do corpo do Caçador.", 2.6)
    if inimigo.variante == "xama" and _rng.randf() < 0.06:
        p.inventario.adicionar("cajado_totemico", 1)
        hud.registrar_evento("O Xamã deixa o Cajado Totêmico de Grak. Um item nomeado!")
        _mostrar_banner("ITEM NOMEADO", "Cajado Totêmico de Grak caiu do Xamã.", 2.6)
    p.atualizar_peso()


func _avancar_tempo_orbes(turnos: int) -> void:
    if turnos <= 0 or RunState.orbes.is_empty():
        return
    for _i in turnos:
        for aviso in RunState.avancar_orbes():
            hud.registrar_evento(aviso)
    if itens != null:
        itens.sincronizar(RunState)


func _abrir_essencia() -> void:
    if _bloqueado():
        return
    var orbe := RunState.orbe_adjacente(RunState.posicao)
    if orbe.is_empty():
        return
    _ocupado = true
    essencia_painel.abrir(RunState, orbe)
    _atualizar_prompt()


func _absorver_essencia(orbe: Dictionary) -> void:
    var p: PlayerCharacter = RunState.player
    var id := String(orbe.get("id", ""))
    var resultado: Dictionary = p.absorver_essencia(id)
    _ocupado = false
    if not bool(resultado.get("ok", false)):
        hud.registrar_evento(String(resultado.get("texto", "A Essência se recusa a entrar.")))
        _atualizar_tudo()
        return
    RunState.remover_orbe(orbe)
    if itens != null:
        itens.sincronizar(RunState)
    hud.registrar_evento("%s Slots: %d/%d." % [String(resultado.get("texto", "")), p.essencias_preenchidas(), p.essencias_slots_max])
    _flutuar("[%s] absorvida" % EssenciaDB.rank(id), EssenciaDB.cor_rank(id))
    if int(resultado.get("alcance", 0)) > 0:
        hud.registrar_evento("O teto de movimento se rompe: +1 m de alcance permanente.")
    if bool(resultado.get("quimera", false)):
        hud.registrar_evento("CLASSE SECRETA DESBLOQUEADA: Quimera! Seus slots passam de 5 para 9.")
        _mostrar_banner("QUIMERA DESPERTA", "Quatro lendas idênticas e o sangue de um chefe. Nove slots se abrem em você.", 5.0)
        _tremer(7.0)
    _atualizar_tudo()


func _guardar_essencia(orbe: Dictionary) -> void:
    var p: PlayerCharacter = RunState.player
    var id := String(orbe.get("id", ""))
    _ocupado = false
    if not RunState.eh_mago() or p.inventario.contar("frasco_essencia") <= 0:
        hud.registrar_evento("Só um Mago com um Frasco de Essência pode guardar uma Essência.")
        _atualizar_tudo()
        return
    p.inventario.remover("frasco_essencia", 1)
    p.inventario.adicionar("essencia_guardada", 1, true, false, {
        "essencia_id": id,
        "nome": EssenciaDB.nome(id),
        "rank": EssenciaDB.rank(id),
    })
    RunState.remover_orbe(orbe)
    p.atualizar_peso()
    hud.registrar_evento("Você guarda a %s no frasco. Ela pesa pouco e vale muito." % EssenciaDB.nome(id))
    if itens != null:
        itens.sincronizar(RunState)
    _atualizar_tudo()


func _essencia_fechada() -> void:
    _ocupado = false
    _atualizar_prompt()


func _largar_mochila() -> void:
    if _bloqueado():
        return
    var p: PlayerCharacter = RunState.player
    if p.em_combate:
        hud.registrar_evento("Não dá para largar a mochila com inimigos por perto.")
        return
    if not RunState.mochila_largada.is_empty():
        hud.registrar_evento("Sua mochila já está largada no chão.")
        return
    if p.inventario.mochila.is_empty():
        hud.registrar_evento("A mochila já está vazia.")
        return
    RunState.largar_mochila(p.inventario.esvaziar_mochila(), RunState.posicao)
    p.atualizar_peso()
    hud.registrar_evento("Você larga a mochila no chão. Peso da mochila: 0 kg.")
    _flutuar("Mochila largada", Color(0.82, 0.72, 0.50))
    _atualizar_tudo()


func _recolher_mochila() -> void:
    if RunState.mochila_largada.is_empty():
        return
    var p: PlayerCharacter = RunState.player
    p.inventario.restaurar_mochila(RunState.recolher_mochila())
    p.atualizar_peso()
    hud.registrar_evento("Você recolhe a mochila. Peso: %.1f/%d kg." % [p.peso_mochila(), roundi(p.capacidade_peso())])
    _atualizar_tudo()


# ---------------------------------------------------------------- Cérberus

func _verificar_cerbero() -> void:
    if _fim or RunState.cerbero_invocado or RunState.cerbero_morto:
        return
    if batalha.visible or RunState.combate == null or mapa == null:
        return
    if RunState.clock.dia() < 7:
        return
    if RunState.variantes_abatidas() < 5:
        return
    _invocar_cerbero()


func _invocar_cerbero() -> void:
    RunState.cerbero_invocado = true
    RunState.aviso_cerbero = "Um uivo triplo rasga a escuridão... Os goblins fugiram. Algo colossal acordou nas cavernas."
    hud.registrar_evento(RunState.aviso_cerbero)
    _mostrar_banner("UM UIVO TRIPLO RASGA A ESCURIDÃO", "Os goblins fugiram. Algo colossal acordou nas cavernas.", 4.4)
    for inimigo in RunState.combate.inimigos:
        if inimigo.vivo and inimigo.variante != "cerbero":
            inimigo.vivo = false
            inimigo.alertado = false
            inimigo.telegrafo.clear()
    inimigos.sincronizar(RunState)
    var celula := _celula_cerbero(12)
    var cerbero := CerberoDB.criar(RunState.escala_inimigos())
    cerbero.celula = celula
    cerbero.alertado = true
    cerbero.alerta_turnos = 9999
    cerbero.alvo_som = RunState.posicao
    cerbero.tem_alvo_som = true
    RunState.combate.inimigos.append(cerbero)
    inimigos.adicionar_inimigo(cerbero)
    _tremer(9.0)
    _oscilar_luz()
    _atualizar_tudo()


func _celula_cerbero(distancia: int) -> Vector2i:
    var campo := Combate.campo_distancias(mapa, RunState.posicao)
    var ocupadas := {}
    for e in RunState.combate.vivos():
        ocupadas[e.celula] = true
    for orbe in RunState.orbes:
        ocupadas[Vector2i(orbe.get("celula", Vector2i(-1, -1)))] = true
    var candidatos: Array[Vector2i] = []
    for y in mapa.altura:
        for x in mapa.largura:
            var d := int(campo[y * mapa.largura + x])
            if d < 9 or d > 16:
                continue
            var c := Vector2i(x, y)
            if ocupadas.has(c):
                continue
            candidatos.append(c)
    if candidatos.is_empty():
        for y in mapa.altura:
            for x in mapa.largura:
                var d := int(campo[y * mapa.largura + x])
                if d < 5 or d > 24:
                    continue
                var c := Vector2i(x, y)
                if not ocupadas.has(c):
                    candidatos.append(c)
    if candidatos.is_empty():
        return mapa.spawn
    candidatos.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
        var da := absi(int(campo[a.y * mapa.largura + a.x]) - distancia)
        var db := absi(int(campo[b.y * mapa.largura + b.x]) - distancia)
        return da < db
    )
    return candidatos[_rng.randi_range(0, mini(5, candidatos.size() - 1))]


func _oscilar_luz() -> void:
    var mod: CanvasModulate = $CanvasModulate
    if mod == null:
        return
    var tw := create_tween()
    for _i in 3:
        tw.tween_property(mod, "color", Color(0.050, 0.052, 0.070, 1.0), 0.09)
        tw.tween_property(mod, "color", Color(0.185, 0.190, 0.225, 1.0), 0.16)


# ---------------------------------------------------------------- combate

func _turno_dos_inimigos() -> bool:
    if RunState.combate == null or _fim:
        return false
    var acoes := Combate.turno_inimigos(RunState, _rng)
    if acoes.is_empty():
        return false
    var encontro: Inimigo = null
    for acao in acoes:
        var tipo := String(acao.get("tipo", ""))
        var inimigo: Inimigo = acao.get("inimigo")
        if inimigo == null:
            continue
        match tipo:
            "mover":
                inimigos.mover(inimigo, acao["para"])
            "buff":
                inimigos.flutuar(inimigo, "+FOR", Color(0.74, 0.56, 1.0))
                hud.registrar_evento("%s fortalece um aliado." % inimigo.nome)
            "armadilha":
                var armadilha := RunState.combate.armadilha_em(acao["celula"])
                if armadilha != null:
                    inimigos.adicionar_armadilha(armadilha)
                hud.registrar_evento("Você ouve uma armadilha sendo armada na escuridão.")
            "atordoado":
                inimigos.flutuar(inimigo, "Atordoado", Color(0.70, 0.74, 0.86))
            "imovel":
                inimigos.flutuar(inimigo, "Imóvel", Color(0.62, 0.64, 0.72))
            "encontro":
                encontro = inimigo
                break
    if encontro != null:
        _iniciar_batalha(encontro, false)
        return true
    await get_tree().create_timer(0.26).timeout
    return false


func _iniciar_batalha(inimigo: Inimigo, iniciativa_jogador: bool) -> void:
    if _fim or batalha.visible or inimigo == null or not inimigo.vivo:
        return
    _movendo = false
    if ficha.visible:
        ficha.fechar()
    var lista: Array[Inimigo] = RunState.combate.inimigos_proximos(RunState.posicao, 3.0, 3)
    if not lista.has(inimigo):
        lista.push_front(inimigo)
        while lista.size() > 3:
            lista.pop_back()
    for e in lista:
        e.alertado = true
        e.alerta_turnos = maxi(e.alerta_turnos, 8)
        e.alvo_som = RunState.posicao
        e.tem_alvo_som = true
    RunState.combate.emitir_ruido(RunState.posicao, 8.0)
    _batalha_estado = BattleState.new()
    _batalha_estado.iniciar(RunState, lista, iniciativa_jogador, _rng)
    RunState.player.em_combate = true
    _prompt.visible = false
    hud.visible = false
    batalha.abrir(_batalha_estado)
    hud.registrar_evento(_batalha_estado.iniciativa_texto)
    hud.atualizar(RunState)


func _registrar_morte_batalha(inimigo: Inimigo) -> void:
    if inimigo == null or inimigo.contabilizado:
        return
    inimigo.contabilizado = true
    RunState.combate.mortes += 1
    inimigos.derrubar(inimigo)
    var resultado: Dictionary = RunState.player.ganhar_xp(inimigo.variante, inimigo.xp)
    if bool(resultado.get("novo", false)):
        hud.registrar_evento("Novo abate registrado! (+%d XP)" % int(resultado.get("ganho", 0)))
        _mostrar_banner("NOVO ABATE", "%s no bestiário (+%d XP)." % [inimigo.nome, int(resultado.get("ganho", 0))], 2.2)
    else:
        hud.registrar_evento("+1 XP — criatura já conhecida.")
    if int(resultado.get("niveis", 0)) > 0:
        hud.registrar_evento("Você subiu para o nível %d! +2 pontos de atributo." % RunState.player.nivel)
    if inimigo.variante == "hobgoblin":
        RunState.player.possui_chave_fenda = true
        hud.registrar_evento("O Hobgoblin cai e deixa o Catalisador de Fenda. Você o guarda.")
        _mostrar_banner("CATALISADOR DE FENDA", "A lasca dourada pulsou em suas mãos. A fenda agora pode se abrir.", 2.8)
    if inimigo.variante == "cerbero":
        RunState.cerbero_morto = true
        RunState.player.possui_chave_fenda = true
        var nomeado := CerberoDB.nomeado_aleatorio(_rng)
        RunState.player.inventario.adicionar(nomeado, 1, true, false)
        RunState.player.atualizar_peso()
        hud.registrar_evento("O Cérberus tomba. Você recolhe %s e um Catalisador de Fenda." % ItemDB.nome(nomeado))
        _mostrar_banner("O CÉRBERUS TOMBA", "O uivo triplo morre. A caverna inteira parece respirar de novo.", 3.2)
    _roolar_drops(inimigo)
    hud.atualizar(RunState)


func _batalha_encerrada(resultado: String) -> void:
    if _batalha_estado == null:
        return
    var estado := _batalha_estado
    _batalha_estado = null
    hud.visible = true
    var eventos: Dictionary = {}
    if resultado != "morte":
        var rondas := maxi(1, estado.turno)
        for _i in rondas:
            if RunState.player.hp_atual <= 0.0:
                break
            var ev := RunState.survival.processar_turno(
                RunState.player, false, RunState.player.cansaco_extra_sobrecarga(RunState.survival.multiplicador)
            )
            for chave in ev:
                eventos[chave] = ev[chave]
            RunState.clock.avancar(1)
            _avancar_tempo_orbes(1)
    RunState.metros_restantes = RunState.player.movimento_maximo_turno()
    if resultado == "fuga":
        _mover_fuga(estado)
        hud.registrar_evento("Você rompe o cerco e recua dois metros na escuridão.")
    elif resultado == "vitoria":
        hud.registrar_evento("O combate terminou. A caverna volta a respirar.")
    if estado.mortos.size() > 0:
        hud.registrar_evento("%d goblin(s) tombaram neste combate." % estado.mortos.size())
    _atualizar_tudo()
    _reagir_eventos(eventos)
    if resultado == "morte" or RunState.player.hp_atual <= 0.0:
        _fim = true
        _derrota()
        return
    if _verificar_fim():
        return
    _verificar_cerbero()
    hud.atualizar(RunState)


func _mover_fuga(estado: BattleState) -> void:
    var destino := _celula_fuga(2, estado)
    if destino == RunState.posicao:
        destino = _celula_fuga(1, estado)
    RunState.posicao = destino
    player_actor.configurar(mapa, destino)
    camera.global_position = player_actor.global_position
    camera.reset_smoothing()
    for e in estado.inimigos:
        if e.vivo:
            e.imovel_turnos = maxi(e.imovel_turnos, 1)
            e.alertado = true
            e.alerta_turnos = maxi(e.alerta_turnos, 2)


func _celula_fuga(distancia: int, estado: BattleState) -> Vector2i:
    var perseguidores := estado.vivos()
    if perseguidores.is_empty():
        return RunState.posicao
    var ocupadas := {}
    for e in RunState.combate.vivos():
        ocupadas[e.celula] = true
    var fila: Array[Vector2i] = [RunState.posicao]
    var vistos := {RunState.posicao: 0}
    var melhor := RunState.posicao
    var melhor_nota := -INF
    var cabeca := 0
    while cabeca < fila.size():
        var c: Vector2i = fila[cabeca]
        cabeca += 1
        var d: int = int(vistos[c])
        if d > 0:
            var perto := INF
            for e in perseguidores:
                perto = minf(perto, float(maxi(absi(e.celula.x - c.x), absi(e.celula.y - c.y))))
            var nota := perto * 10.0 - float(d)
            if nota > melhor_nota:
                melhor_nota = nota
                melhor = c
        if d >= distancia:
            continue
        for dir in Caverna.DIRS:
            var n := c + dir
            if vistos.has(n) or not mapa.eh_andavel(n) or ocupadas.has(n):
                continue
            vistos[n] = d + 1
            fila.append(n)
    return melhor


func _texto_ferimento(id: String) -> String:
    match id:
        "sangramento":
            return "Ferimento: Sangramento. Você perde vida a cada turno."
        "fratura":
            return "Ferimento: Fratura. Seu alcance de movimento cai 1 metro."
        "infeccao":
            return "Ferimento: Infecção. Sua fome cai o dobro."
    return ""


func _verificar_armadilha(celula: Vector2i) -> Inimigo:
    var armadilha := RunState.combate.armadilha_em(celula)
    if armadilha == null:
        return null
    armadilha.ativa = false
    armadilha.revelada = true
    RunState.combate.armadilhas_disparadas += 1
    var dano := float(_rng.randi_range(4, 8)) * RunState.escala_inimigos()
    RunState.player.hp_atual = maxf(0.0, RunState.player.hp_atual - roundf(dano))
    RunState.player.aplicar_ferimento(armadilha.tipo, 4)
    _flutuar("-%d  %s" % [roundi(dano), "Sangramento" if armadilha.tipo == "sangramento" else "Fratura"], Color(0.88, 0.36, 0.30))
    _tremer(5.0)
    hud.registrar_evento("%s dispara sob seus pés (-%d)." % [armadilha.descricao(), roundi(dano)])
    hud.registrar_evento(_texto_ferimento(armadilha.tipo))
    inimigos.esconder_armadilha(armadilha)
    var proximo := RunState.combate.inimigo_mais_proximo(celula, 3.0)
    if proximo != null:
        hud.registrar_evento("%s fareja o seu sangue." % proximo.nome)
    return proximo


func _revelar_armadilhas() -> void:
    var percebe := RunState.player.percepcao >= 6 or RunState.eh_ladino() or RunState.eh_rastreador()
    var raio_item := RunState.player.revela_armadilhas()
    if not percebe and raio_item <= 0.0:
        return
    for armadilha in RunState.combate.armadilhas:
        if not armadilha.ativa or armadilha.revelada:
            continue
        var d := maxi(absi(armadilha.celula.x - RunState.posicao.x), absi(armadilha.celula.y - RunState.posicao.y))
        if d > 2:
            continue
        var por_item := raio_item > 0.0 and float(d) <= raio_item
        if not por_item and not percebe:
            continue
        if not por_item and not RunState.nevoa.visivel_em(armadilha.celula):
            continue
        inimigos.revelar_armadilha(armadilha)
        hud.registrar_evento("Você nota uma armadilha escondida no chão." if d > 1 else "Uma armadilha range ao seu lado.")


func _beber_pocao_pela_mochila() -> void:
    _beber_pocao(true)


func _beber_pocao(ignorar_bloqueio := false) -> void:
    if not ignorar_bloqueio and _bloqueado():
        return
    var p: PlayerCharacter = RunState.player
    if p.em_combate:
        hud.registrar_evento("Você só pode consumir poções após o combate.")
        _flutuar("Sem combate para beber", Color(0.90, 0.62, 0.48))
        return
    if p.pocoes <= 0:
        hud.registrar_evento("Você não tem mais poções de cura.")
        return
    p.pocoes -= 1
    var antes := p.hp_atual
    p.hp_atual = minf(p.hp_maximo(), p.hp_atual + CombatRules.dano_cura_pocao(p))
    var ganho := p.hp_atual - antes
    var estancou := p.curar_ferimento("sangramento")
    p.estabilizar_trauma()
    var sanidade := CombatRules.sanidade_pocao(RunState)
    RunState.survival.sanidade = maxf(0.0, RunState.survival.sanidade - sanidade)
    _flutuar("+%d Vida" % roundi(ganho), Color(0.55, 0.86, 0.56))
    hud.registrar_evento("Poção consumida: +%d Vida, -%d Sanidade.%s" % [roundi(ganho), roundi(sanidade), " Sangramento estancado." if estancou else ""])
    _atualizar_tudo()


func _usar_apoio_sacerdote() -> void:
    if _bloqueado():
        return
    if RunState.classe_id != "sacerdote":
        hud.registrar_evento("Só um Sacerdote sabe erguer essa prece.")
        return
    if RunState.player.em_combate:
        hud.registrar_evento("Você não consegue rezar em combate.")
        return
    if RunState.clock.turno < _recarga_sacerdote:
        hud.registrar_evento("A prece ainda não responde (%d turnos)." % (_recarga_sacerdote - RunState.clock.turno))
        return
    _recarga_sacerdote = RunState.clock.turno + 15
    var curado := RunState.player.curar_ferimento_leve()
    if curado != "":
        hud.registrar_evento("A prece fecha seus ferimentos: %s curado." % curado)
        _flutuar("Ferimento curado", Color(0.62, 0.88, 0.66))
    else:
        RunState.survival.sanidade = minf(100.0, RunState.survival.sanidade + 18.0)
        hud.registrar_evento("A prece acalma sua mente (+18 Sanidade).")
        _flutuar("+18 Sanidade", Color(0.55, 0.80, 0.82))
    _atualizar_tudo()


func _tremer(intensidade: float) -> void:
    _shake = maxf(_shake, intensidade)


func _traco_projetil(inimigo: Inimigo, cor: Color) -> void:
    var ator := inimigos.ator(inimigo)
    if ator == null:
        return
    var linha := Line2D.new()
    linha.width = 2.0
    linha.default_color = cor
    linha.z_index = 2
    linha.points = PackedVector2Array([ator.global_position, player_actor.global_position])
    $World.add_child(linha)
    var tw := create_tween()
    tw.tween_property(linha, "modulate:a", 0.0, 0.24)
    tw.tween_callback(linha.queue_free)


# ---------------------------------------------------------------- interação

func _interagir() -> void:
    if _movendo:
        return
    match _alvo_interacao():
        "essencia":
            _abrir_essencia()
        "mochila":
            _recolher_mochila()
        "azul":
            _abrir_dialogo_portal("azul")
        "vermelho":
            _abrir_dialogo_portal("vermelho")
        "fenda":
            _tocar_fenda()
        "desarmar":
            _desarmar_armadilha()
        _:
            hud.registrar_evento("Não há nada ao seu alcance.")


func _alvo_interacao() -> String:
    if mapa == null:
        return ""
    var c := RunState.posicao
    if not RunState.orbe_adjacente(c).is_empty():
        return "essencia"
    if RunState.mochila_em(c):
        return "mochila"
    if _perto(c, mapa.portal_azul):
        return "azul"
    if _perto(c, mapa.portal_vermelho):
        return "vermelho"
    if RunState.fenda_ativa and mapa.sala_fenda >= 0 and _perto(c, mapa.celula_fenda):
        return "fenda"
    if _armadilha_adjacente() != null:
        return "desarmar"
    return ""


func _perto(a: Vector2i, b: Vector2i) -> bool:
    return absi(a.x - b.x) + absi(a.y - b.y) <= 1


func _armadilha_adjacente() -> Armadilha:
    if RunState.combate == null:
        return null
    if not RunState.eh_ladino() and not RunState.eh_rastreador():
        return null
    for armadilha in RunState.combate.armadilhas:
        if not armadilha.ativa or not armadilha.revelada:
            continue
        var d := absi(armadilha.celula.x - RunState.posicao.x) + absi(armadilha.celula.y - RunState.posicao.y)
        if d == 1:
            return armadilha
    return null


func _desarmar_armadilha() -> void:
    var armadilha := _armadilha_adjacente()
    if armadilha == null:
        return
    armadilha.ativa = false
    inimigos.esconder_armadilha(armadilha)
    hud.registrar_evento("Você desarma %s com mãos firmes." % armadilha.descricao())
    _flutuar("Armadilha desarmada", Color(0.70, 0.84, 0.66))
    _atualizar_tudo()


func _atualizar_prompt() -> void:
    if _prompt == null:
        return
    match _alvo_interacao():
        "essencia":
            _prompt.text = "E  ·  examinar a Essência flutuante"
        "mochila":
            _prompt.text = "E  ·  recolher a mochila largada"
        "azul":
            _prompt.text = "E  ·  entrar no Portal Azul"
        "vermelho":
            _prompt.text = "E  ·  arriscar o Portal de Anomalia"
        "fenda":
            _prompt.text = "E  ·  tocar a Fenda Oculta"
        "desarmar":
            _prompt.text = "E  ·  desarmar armadilha"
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


func debug_batalha(variantes := "comum,arqueiro,cacador") -> void:
    ## Ferramenta temporaria de teste: monta uma batalha com as variantes pedidas.
    if RunState.player == null or batalha.visible or _fim:
        return
    if ficha.visible:
        ficha.fechar()
    inventario_tela.visible = false
    essencia_painel.visible = false
    var escala := GoblinDB.escala_de(RunState.dificuldade_id)
    var deslocamentos := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(1, -1), Vector2i(-1, -1)]
    var lista: Array[Inimigo] = []
    var i := 0
    for bruto in String(variantes).split(","):
        var id := bruto.strip_edges()
        if id == "":
            continue
        var e: Inimigo
        if id == "cerbero":
            e = CerberoDB.criar(escala)
        else:
            e = GoblinDB.criar(id, escala)
        e.celula = RunState.posicao + Vector2i(deslocamentos[i % deslocamentos.size()])
        RunState.combate.inimigos.append(e)
        inimigos.adicionar_inimigo(e)
        lista.append(e)
        i += 1
    if lista.is_empty():
        return
    _iniciar_batalha(lista[0], true)


func debug_essencia(id := "hobgoblin", qtd := "1") -> void:
    ## Ferramenta temporaria de teste: absorve essencias direto nos slots.
    if RunState.player == null:
        return
    for _i in int(qtd):
        var r: Dictionary = RunState.player.absorver_essencia(id)
        hud.registrar_evento(String(r.get("texto", "")))
        if not bool(r.get("ok", false)):
            break
        if bool(r.get("quimera", false)):
            _mostrar_banner("QUIMERA", "Quatro lendas e um boss: sua carne se reescreve.", 3.0)
    RunState.player.atualizar_peso()
    _atualizar_tudo()


func debug_orbe(id := "cacador") -> void:
    ## Ferramenta temporaria de teste: deixa uma essencia flutuando no chao do jogador.
    if RunState.player == null:
        return
    var orbe := RunState.adicionar_orbe(id, RunState.posicao)
    if itens != null:
        itens.sincronizar(RunState)
    _atualizar_tudo()
    hud.registrar_evento("Uma essencia flutua aqui (%s)." % String(orbe.get("nome", id)))


func debug_morte_cerbero() -> void:
    ## Ferramenta temporaria de teste: exercita a recompensa real do Cerbero.
    if RunState.player == null:
        return
    var e := CerberoDB.criar(GoblinDB.escala_de(RunState.dificuldade_id))
    e.celula = RunState.posicao + Vector2i(2, 0)
    RunState.combate.inimigos.append(e)
    inimigos.adicionar_inimigo(e)
    e.vivo = false
    _registrar_morte_batalha(e)
    _atualizar_tudo()


func debug_dia7() -> void:
    ## Ferramenta temporaria de teste: marca as 5 mutacoes e pula para o Dia 7.
    if RunState.player == null:
        return
    for v in ["comum", "arqueiro", "cacador", "xama", "hobgoblin"]:
        RunState.player.bestiario_abatidos[v] = maxi(1, int(RunState.player.bestiario_abatidos.get(v, 0)))
    RunState.clock.turno = 6 * 144 + 20
    _verificar_cerbero()
    _atualizar_tudo()


func debug_estado() -> Dictionary:
    ## Ferramenta temporaria de teste: devolve o estado chave para inspecao.
    var p: PlayerCharacter = RunState.player
    if p == null:
        return {}
    return {
        "classe": p.classe_base,
        "secreta": p.classe_secreta,
        "slots": p.essencias_slots_max,
        "essencias": p.essencias.duplicate(),
        "nivel": p.nivel,
        "xp": p.xp,
        "dia": RunState.clock.dia(),
        "relogio": RunState.clock.texto_relogio(),
        "mochila": p.inventario.mochila.duplicate(true),
        "peso": p.peso_atual,
        "chave_fenda": p.possui_chave_fenda,
        "cerbero": RunState.cerbero_invocado,
        "cerbero_morto": RunState.cerbero_morto,
        "bestiario": p.bestiario_abatidos.duplicate(),
    }

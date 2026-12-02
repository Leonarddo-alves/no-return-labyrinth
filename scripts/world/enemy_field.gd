class_name EnemyField
extends Node2D
## Camada dos inimigos e armadilhas do Andar 1.

var _mapa: Caverna
var _combate: CombatState
var _atores := {}
var _armadilhas := {}
var _celulas_visuais := {}


func construir(mapa: Caverna, combate: CombatState) -> void:
    _mapa = mapa
    _combate = combate
    for filho in get_children():
        filho.queue_free()
    _atores.clear()
    _armadilhas.clear()
    _celulas_visuais.clear()
    if mapa == null or combate == null:
        return
    for inimigo in combate.inimigos:
        adicionar_inimigo(inimigo)
    for armadilha in combate.armadilhas:
        _criar_sprite_armadilha(armadilha)


func adicionar_inimigo(inimigo: Inimigo) -> void:
    if inimigo == null or _mapa == null or _atores.has(inimigo):
        return
    var novo_ator := EnemyActor.new()
    novo_ator.inimigo = inimigo
    novo_ator.position = _mapa.celula_para_mundo(inimigo.celula)
    add_child(novo_ator)
    _atores[inimigo] = novo_ator
    _celulas_visuais[inimigo] = inimigo.celula


func _criar_sprite_armadilha(armadilha: Armadilha) -> void:
    var sprite := Sprite2D.new()
    sprite.texture = FlorestaArt.textura_poi_floresta("armadilha_urso") if armadilha.tipo == "urso" else GoblinArt.gerar_armadilha()
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var tex_h := maxf(1.0, float(sprite.texture.get_height()) if sprite.texture != null else float(Consts.ART_TILE))
    var s := float(Consts.TILE) * 1.12 / tex_h
    sprite.scale = Vector2(s, s)
    sprite.position = _mapa.celula_para_mundo(armadilha.celula)
    sprite.visible = armadilha.revelada and armadilha.ativa
    sprite.z_index = 0
    add_child(sprite)
    _armadilhas[armadilha] = sprite


func adicionar_armadilha(armadilha: Armadilha) -> void:
    if armadilha == null or _mapa == null or _armadilhas.has(armadilha):
        return
    _criar_sprite_armadilha(armadilha)


func esconder_armadilha(armadilha: Armadilha) -> void:
    var sprite: Sprite2D = _armadilhas.get(armadilha)
    if sprite != null:
        sprite.visible = false


func ator(inimigo: Inimigo) -> EnemyActor:
    return _atores.get(inimigo)


func ator_em(celula: Vector2i) -> EnemyActor:
    if _combate == null:
        return null
    var inimigo := _combate.inimigo_em(celula)
    if inimigo == null:
        return null
    return _atores.get(inimigo)


func mover(inimigo: Inimigo, destino: Vector2i) -> void:
    var no_ator: EnemyActor = _atores.get(inimigo)
    if no_ator == null or _mapa == null:
        return
    var anterior: Vector2i = _celulas_visuais.get(inimigo, destino)
    var dir_grid := destino - anterior
    _celulas_visuais[inimigo] = destino
    no_ator.mover_para(_mapa.celula_para_mundo(destino), dir_grid)


func flutuar(inimigo: Inimigo, texto: String, cor: Color) -> void:
    var no_ator: EnemyActor = _atores.get(inimigo)
    if no_ator == null:
        return
    no_ator.flutuar(texto, cor)


func atacar(inimigo: Inimigo, alvo_mundo: Vector2) -> void:
    var no_ator: EnemyActor = _atores.get(inimigo)
    if no_ator != null:
        no_ator.animar_ataque(alvo_mundo)


func impactar(inimigo: Inimigo, critico: bool = false, mutilacao: bool = false, rotulo_parte: String = "") -> void:
    var no_ator: EnemyActor = _atores.get(inimigo)
    if no_ator != null:
        no_ator.animar_impacto(critico, mutilacao, rotulo_parte)


func derrubar(inimigo: Inimigo) -> void:
    var no_ator: EnemyActor = _atores.get(inimigo)
    if no_ator == null:
        return
    no_ator.morrer()


func sincronizar(run) -> void:
    if _combate == null or _mapa == null or run == null or run.nevoa == null:
        return
    var nevoa: FogOfWar = run.nevoa
    for inimigo in _combate.inimigos:
        var no_ator: EnemyActor = _atores.get(inimigo)
        if no_ator == null:
            continue
        no_ator.visible = inimigo.vivo and nevoa.visivel_em(inimigo.celula)
        if no_ator.visible and inimigo.alertado and not no_ator._movendo:
            no_ator.atualizar_direcao(run.posicao - inimigo.celula)
        no_ator.atualizar()
    for armadilha in _combate.armadilhas:
        var sprite: Sprite2D = _armadilhas.get(armadilha)
        if sprite == null:
            continue
        sprite.visible = armadilha.ativa and armadilha.revelada and nevoa.visivel_em(armadilha.celula)


func revelar_armadilha(armadilha: Armadilha) -> void:
    var sprite: Sprite2D = _armadilhas.get(armadilha)
    if sprite == null:
        return
    armadilha.revelada = true
    sprite.visible = true

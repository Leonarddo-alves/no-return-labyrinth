class_name PlayerActor
extends Node2D
## Corpo visual do jogador: animação curta entre células, direção e tocha.

signal movimento_concluido

@onready var corpo: AnimatedSprite2D = $Corpo
@onready var sombra: Sprite2D = $Sombra
@onready var tocha: PointLight2D = $Tocha

var _mapa: Caverna
var _direcao := Vector2i.DOWN
var _movendo := false
var _energia_base := 1.2
var _tempo := 0.0


func _ready() -> void:
    corpo.sprite_frames = PixelArt.gerar_frames_jogador()
    corpo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    corpo.scale = Vector2(Consts.TILE, Consts.TILE) / float(Consts.ART_TILE)
    corpo.position = Vector2(0, -2)
    sombra.texture = PixelArt.gerar_sombra()
    sombra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    sombra.scale = Vector2(Consts.TILE, Consts.TILE) / float(Consts.ART_TILE) * 0.9
    sombra.modulate = Color(1, 1, 1, 0.75)
    sombra.position = Vector2(0, 11)
    tocha.texture = PixelArt.gerar_textura_luz()
    tocha.shadow_enabled = true
    tocha.shadow_color = Color(0.0, 0.0, 0.0, 0.82)
    tocha.shadow_filter = Light2D.SHADOW_FILTER_PCF5
    tocha.shadow_filter_smooth = 3.0
    _tocar("parado_baixo")
    aplicar_tocha(1.0, 6.0)


func _process(delta: float) -> void:
    _tempo += delta
    var cintilar := 0.94 + 0.05 * sin(_tempo * 7.3) + 0.02 * sin(_tempo * 13.7)
    tocha.energy = _energia_base * cintilar


func configurar(mapa_ref: Caverna, celula: Vector2i) -> void:
    _mapa = mapa_ref
    position = _mapa.celula_para_mundo(celula)


func mover_para(celula: Vector2i, direcao: Vector2i) -> void:
    if _movendo:
        return
    _movendo = true
    _direcao = direcao
    _tocar("andar_" + _nome_direcao(direcao))
    var alvo := _mapa.celula_para_mundo(celula)
    var tw := create_tween()
    tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    tw.tween_property(self, "position", alvo, 0.13)
    var passo := create_tween()
    passo.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    passo.tween_property(corpo, "position:y", -4.0, 0.06)
    passo.tween_property(corpo, "position:y", -2.0, 0.07)
    await tw.finished
    _movendo = false
    _tocar("parado_" + _nome_direcao(direcao))
    movimento_concluido.emit()


func bater(direcao: Vector2i) -> void:
    if _movendo:
        return
    _movendo = true
    _direcao = direcao
    _tocar("parado_" + _nome_direcao(direcao))
    var inicio := position
    var tw := create_tween()
    tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
    tw.tween_property(self, "position", inicio + Vector2(direcao) * 3.0, 0.06)
    tw.tween_property(self, "position", inicio, 0.08)
    await tw.finished
    _movendo = false


func aplicar_tocha(ratio: float, raio_visao: float) -> void:
    var r := clampf(ratio, 0.0, 1.0)
    # A luz acompanha o raio de visão (tocha + PER) para que a névoa e o brilho concordem.
    tocha.texture_scale = maxf(0.34, raio_visao * 1.12 * 0.5)
    _energia_base = lerpf(0.30, 1.75, pow(r, 0.45))
    tocha.color = Color(1.0, lerpf(0.55, 0.72, r), lerpf(0.32, 0.46, r), 1.0)


func direcao() -> Vector2i:
    return _direcao


func _tocar(nome: String) -> void:
    if corpo.sprite_frames == null:
        return
    if corpo.sprite_frames.has_animation(nome):
        corpo.animation = nome
        corpo.play()


func _nome_direcao(direcao: Vector2i) -> String:
    if direcao == Vector2i.UP:
        return "cima"
    if direcao == Vector2i.DOWN:
        return "baixo"
    if direcao == Vector2i.LEFT:
        return "esquerda"
    return "direita"

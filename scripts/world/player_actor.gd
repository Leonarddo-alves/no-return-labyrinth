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
var _mov_label: Label
var _mov_restantes := 0
var _mov_maximo := 0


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
	_criar_indicador_movimento()
	_tocar("parado_baixo")
	aplicar_tocha(1.0, 6.0)


func _criar_indicador_movimento() -> void:
	_mov_label = Label.new()
	_mov_label.name = "IndicadorMovimento"
	_mov_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mov_label.custom_minimum_size = Vector2(128, 0)
	_mov_label.position = Vector2(-64, -32)
	_mov_label.z_index = 12
	_mov_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mov_label.add_theme_font_size_override("font_size", 9)
	_mov_label.add_theme_color_override("font_color", Color(0.860, 0.800, 0.640))
	_mov_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	_mov_label.add_theme_constant_override("outline_size", 4)
	add_child(_mov_label)


func atualizar_movimento(restantes: int, maximo: int) -> void:
	_mov_restantes = maxi(0, restantes)
	_mov_maximo = maxi(1, maximo)
	if _mov_label == null:
		return
	var pontos := ""
	for i in _mov_maximo:
		pontos += "●" if i < _mov_restantes else "○"
		if i < _mov_maximo - 1:
			pontos += " "
	_mov_label.text = "%s  %d/%dm" % [pontos, _mov_restantes, _mov_maximo]
	if _mov_restantes == 1:
		_mov_label.add_theme_color_override("font_color", Color(0.960, 0.620, 0.340))
	elif _mov_restantes <= 0:
		_mov_label.add_theme_color_override("font_color", Color(0.540, 0.500, 0.460))
	else:
		_mov_label.add_theme_color_override("font_color", Color(0.860, 0.800, 0.640))
		_mov_label.modulate.a = 0.92


func _process(delta: float) -> void:
	_tempo += delta
	var cintilar := 0.94 + 0.05 * sin(_tempo * 7.3) + 0.02 * sin(_tempo * 13.7)
	tocha.energy = _energia_base * cintilar
	if _mov_label != null and _mov_restantes == 1:
		_mov_label.modulate.a = 0.72 + 0.28 * (0.5 + 0.5 * sin(_tempo * 6.0))


func configurar(mapa_ref: Caverna, celula: Vector2i) -> void:
	_mapa = mapa_ref
	position = _mapa.celula_para_mundo(celula)


func mover_para(celula: Vector2i, dir: Vector2i) -> void:
	if _movendo:
		return
	_movendo = true
	_direcao = dir
	_tocar("andar_" + _nome_direcao(dir))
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
	_tocar("parado_" + _nome_direcao(dir))
	movimento_concluido.emit()


func bater(dir: Vector2i) -> void:
	if _movendo:
		return
	_movendo = true
	_direcao = dir
	_tocar("parado_" + _nome_direcao(dir))
	var inicio := position
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position", inicio + Vector2(dir) * 3.0, 0.06)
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


func _nome_direcao(dir: Vector2i) -> String:
	if dir == Vector2i.UP:
		return "cima"
	if dir == Vector2i.DOWN:
		return "baixo"
	if dir == Vector2i.LEFT:
		return "esquerda"
	return "direita"

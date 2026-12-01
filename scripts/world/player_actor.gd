class_name PlayerActor
extends Node2D
## Corpo visual do jogador: animação curta entre células, direção e tocha.

signal movimento_concluido

@onready var corpo: AnimatedSprite2D = $Corpo
@onready var sombra: Sprite2D = $Sombra
@onready var tocha: PointLight2D = $Tocha

const CORPO_Y_CIDADE := -16.0
const CORPO_Y_LABIRINTO := -11.0
const ALTURA_SPRITE_CIDADE := 54.0
const ALTURA_SPRITE_LABIRINTO := 44.0
const CORPO_Y_BASE := -11.0
const ESCALA_SPRITE_CLASSE := 0.72

@export var is_in_city := false
@export var velocidade_cidade := 160.0

var _mapa: Caverna
var _classe_id := "guerreiro"
var _direcao := Vector2i.DOWN
var _olhando_x := 0
var _movendo := false
var _energia_base := 1.2
var _tempo := 0.0
var _mov_label: Label
var _mov_restantes := 0
var _mov_maximo := 0
var _tween_mov: Tween
var _tween_passo: Tween
var limites_cidade := Rect2(80.0, 80.0, 1120.0, 640.0)
var bloqueio_movimento_cidade := false
var obstaculos_cidade: Array[Rect2] = []
var _shape_pe_cidade: CircleShape2D = null
var _indicador_turno: Node2D
var _cadaver_spr: Sprite2D
var _turno_ativo := false
var _morto := false
var animador: SpriteAnimator2D = null
var _andando_cidade := false
var _passo_som_cd := 0.0


func _ready() -> void:
	var cid_ini := _classe_id
	var rs := get_node_or_null("/root/RunState")
	if rs != null:
		if rs.player != null:
			cid_ini = rs.player.classe_id
		elif rs.classe_id != "":
			cid_ini = rs.classe_id
	definir_classe(cid_ini)
	sombra.texture = PixelArt.gerar_sombra()
	sombra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sombra.scale = Vector2(Consts.TILE, Consts.TILE) / float(Consts.ART_TILE) * 0.95
	sombra.modulate = Color(1, 1, 1, 0.75)
	sombra.position = Vector2(0, 11)
	tocha.texture = PixelArt.gerar_textura_luz()
	tocha.shadow_enabled = true
	tocha.shadow_color = Color(0.0, 0.0, 0.0, 0.82)
	tocha.shadow_filter = Light2D.SHADOW_FILTER_PCF5
	tocha.shadow_filter_smooth = 3.0
	_criar_indicador_movimento()
	_criar_indicador_turno()
	animador = SpriteAnimator2D.new()
	animador.name = "SpriteAnimator2D"
	add_child(animador)
	animador.configurar(corpo, self, 0.0)
	_aplicar_escala_corpo()
	_tocar("parado_baixo")
	if is_in_city:
		definir_modo_cidade(true, limites_cidade)
	else:
		aplicar_tocha(1.0, 6.0)


func _criar_indicador_turno() -> void:
	_indicador_turno = Node2D.new()
	_indicador_turno.name = "IndicadorTurno"
	_indicador_turno.z_index = -1
	_indicador_turno.visible = false
	var anel := Sprite2D.new()
	anel.texture = CharacterArt.textura_anel_turno()
	anel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anel.scale = Vector2(1.4, 1.4)
	anel.position = Vector2(0, 10)
	anel.light_mask = 0
	_indicador_turno.add_child(anel)
	var seta := Label.new()
	seta.text = "▼"
	seta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seta.custom_minimum_size = Vector2(24, 0)
	seta.position = Vector2(-12, -46)
	seta.z_index = 14
	seta.light_mask = 0
	seta.add_theme_font_size_override("font_size", 11)
	seta.add_theme_color_override("font_color", Color(1.0, 0.85, 0.32))
	seta.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	seta.add_theme_constant_override("outline_size", 3)
	_indicador_turno.add_child(seta)
	add_child(_indicador_turno)


func definir_turno_ativo(ativo: bool) -> void:
	_turno_ativo = ativo and not _morto
	if _indicador_turno != null:
		_indicador_turno.visible = _turno_ativo


func definir_morto(morto: bool) -> void:
	_morto = morto
	if morto:
		definir_turno_ativo(false)
		if corpo != null:
			corpo.visible = false
		if _cadaver_spr == null:
			_cadaver_spr = Sprite2D.new()
			_cadaver_spr.name = "MarcadorCadaver"
			_cadaver_spr.texture = CharacterArt.textura_cadaver()
			_cadaver_spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_cadaver_spr.scale = Vector2(1.15, 1.15)
			_cadaver_spr.position = Vector2(0, 2)
			add_child(_cadaver_spr)
		_cadaver_spr.visible = true
	else:
		if corpo != null:
			corpo.visible = true
		if _cadaver_spr != null:
			_cadaver_spr.visible = false


func definir_obstaculos_cidade(lista: Array[Rect2]) -> void:
	obstaculos_cidade = lista.duplicate()


func _colide_cidade(p: Vector2) -> bool:
	var caixa := Rect2(p - Vector2(9.0, 6.0), Vector2(18.0, 12.0))
	for obs in obstaculos_cidade:
		if obs.intersects(caixa):
			return true
	var mundo := get_world_2d()
	if mundo != null and mundo.direct_space_state != null:
		if _shape_pe_cidade == null:
			_shape_pe_cidade = CircleShape2D.new()
			_shape_pe_cidade.radius = 9.0
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = _shape_pe_cidade
		var pai_2d := get_parent() as Node2D
		var pos_global: Vector2 = pai_2d.to_global(p) if pai_2d != null else p
		query.transform = Transform2D(0.0, pos_global)
		query.collide_with_bodies = true
		query.collide_with_areas = false
		var hits := mundo.direct_space_state.intersect_shape(query, 1)
		if not hits.is_empty():
			return true
	return false


func _escala_corpo_atual() -> float:
	var alvo_h := ALTURA_SPRITE_CIDADE if is_in_city else ALTURA_SPRITE_LABIRINTO
	return CharacterArt.escala_para_altura(_classe_id, alvo_h)


func _y_corpo_atual() -> float:
	return CORPO_Y_CIDADE if is_in_city else CORPO_Y_LABIRINTO


func _aplicar_escala_corpo() -> void:
	if corpo == null:
		return
	var esc := _escala_corpo_atual()
	var y_base := _y_corpo_atual()
	corpo.scale = Vector2(esc, esc)
	corpo.position = Vector2(0, y_base)
	if animador != null:
		animador.atualizar_base(Vector2(esc, esc), Vector2(0, y_base))


func definir_classe(classe_id: String) -> void:
	_classe_id = CharacterArt.normalizar_classe(classe_id)
	if corpo == null:
		return
	corpo.sprite_frames = CharacterArt.frames_classe(_classe_id)
	corpo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_aplicar_escala_corpo()
	_aplicar_orientacao_horizontal(_olhando_x)
	_tocar("parado_" + _nome_direcao(_direcao))


func definir_spritesheet(textura: Texture2D, hframes: int, vframes: int = 1, linhas_anim: Dictionary = {}, fps: float = 7.0) -> void:
	## Permite aplicar um spritesheet com múltiplos quadros (idle, ataque, dano) sem perder alinhamento na grade.
	if corpo == null or textura == null:
		return
	corpo.sprite_frames = SpriteAnimator2D.criar_frames_de_spritesheet(textura, hframes, vframes, linhas_anim, fps)
	corpo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_aplicar_escala_corpo()
	if corpo.sprite_frames.has_animation("idle"):
		corpo.play("idle")


func _aplicar_orientacao_horizontal(dir_x: int) -> void:
	if dir_x != 0:
		_olhando_x = -1 if dir_x < 0 else 1
	if corpo != null:
		corpo.flip_h = CharacterArt.flip_h_para_direcao(_classe_id, _olhando_x)


func definir_modo_cidade(ativo: bool, limites := Rect2(80.0, 80.0, 1120.0, 640.0)) -> void:
	is_in_city = ativo
	limites_cidade = limites
	_aplicar_escala_corpo()
	if _mov_label != null:
		_mov_label.visible = not ativo
	if tocha != null:
		if ativo:
			tocha.shadow_enabled = false
			tocha.texture_scale = 2.2
			_energia_base = 0.45
			tocha.color = Color(1.0, 0.84, 0.62, 1.0)
		else:
			tocha.shadow_enabled = true


func teletransportar_cidade(destino: Vector2) -> void:
	if _tween_mov != null and _tween_mov.is_valid():
		_tween_mov.kill()
	if _tween_passo != null and _tween_passo.is_valid():
		_tween_passo.kill()
	_movendo = false
	corpo.position = Vector2(0, _y_corpo_atual())
	position = Vector2(
		clampf(destino.x, limites_cidade.position.x, limites_cidade.position.x + limites_cidade.size.x),
		clampf(destino.y, limites_cidade.position.y, limites_cidade.position.y + limites_cidade.size.y)
	)
	_tocar("parado_" + _nome_direcao(_direcao))


func _criar_indicador_movimento() -> void:
	_mov_label = Label.new()
	_mov_label.name = "IndicadorMovimento"
	_mov_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mov_label.custom_minimum_size = Vector2(128, 0)
	_mov_label.position = Vector2(-64, -40)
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
	if _indicador_turno != null and _indicador_turno.visible:
		_indicador_turno.modulate.a = 0.72 + 0.28 * sin(_tempo * 6.5)
	if is_in_city:
		_processar_movimento_livre_cidade(delta)
		if animador != null:
			animador.idle_ativo = (not _andando_cidade) and (not _morto)
		return
	if animador != null:
		animador.idle_ativo = (not _movendo) and (not _morto)
	if _mov_label != null and _mov_restantes == 1:
		_mov_label.modulate.a = 0.72 + 0.28 * (0.5 + 0.5 * sin(_tempo * 6.0))


func _processar_movimento_livre_cidade(delta: float) -> void:
	if bloqueio_movimento_cidade:
		_andando_cidade = false
		_tocar("parado_" + _nome_direcao(_direcao))
		return
	var eixo := Vector2.ZERO
	if Input.is_action_pressed("mover_esquerda"):
		eixo.x -= 1.0
	if Input.is_action_pressed("mover_direita"):
		eixo.x += 1.0
	if Input.is_action_pressed("mover_cima"):
		eixo.y -= 1.0
	if Input.is_action_pressed("mover_baixo"):
		eixo.y += 1.0
	if eixo.length_squared() > 0.001:
		_andando_cidade = true
		var vel := eixo.normalized() * velocidade_cidade * delta
		var nx := clampf(position.x + vel.x, limites_cidade.position.x, limites_cidade.position.x + limites_cidade.size.x)
		var ny := clampf(position.y + vel.y, limites_cidade.position.y, limites_cidade.position.y + limites_cidade.size.y)
		var pos_final := position
		var cand_x := Vector2(nx, pos_final.y)
		if not _colide_cidade(cand_x):
			pos_final.x = nx
		var cand_y := Vector2(pos_final.x, ny)
		if not _colide_cidade(cand_y):
			pos_final.y = ny
		position = pos_final
		if absf(eixo.x) > absf(eixo.y):
			_direcao = Vector2i.RIGHT if eixo.x > 0.0 else Vector2i.LEFT
			_aplicar_orientacao_horizontal(1 if eixo.x > 0.0 else -1)
		else:
			_direcao = Vector2i.DOWN if eixo.y > 0.0 else Vector2i.UP
			if _direcao == Vector2i.UP and corpo != null:
				corpo.flip_h = false
			elif _direcao == Vector2i.DOWN:
				_aplicar_orientacao_horizontal(_olhando_x)
		if corpo != null:
			var esc_c := _escala_corpo_atual()
			corpo.position.y = _y_corpo_atual() - absf(sin(_tempo * 11.0)) * 2.4
			corpo.scale = Vector2(esc_c, esc_c)
		_passo_som_cd -= delta
		if _passo_som_cd <= 0.0:
			_passo_som_cd = 0.30
			var am := get_node_or_null("/root/AudioManager")
			if am != null:
				am.tocar_passo()
		_tocar("andar_" + _nome_direcao(_direcao))
	else:
		_andando_cidade = false
		_tocar("parado_" + _nome_direcao(_direcao))


func configurar(mapa_ref: Caverna, celula: Vector2i) -> void:
	_mapa = mapa_ref
	position = _mapa.celula_para_mundo(celula)


func mover_para(celula: Vector2i, dir: Vector2i) -> void:
	if _tween_mov != null and _tween_mov.is_valid():
		_tween_mov.kill()
	if _tween_passo != null and _tween_passo.is_valid():
		_tween_passo.kill()
	var y_b := _y_corpo_atual()
	var esc_b := _escala_corpo_atual()
	corpo.position = Vector2(0, y_b)
	_movendo = true
	_direcao = dir
	if dir == Vector2i.UP and corpo != null:
		corpo.flip_h = false
	elif dir.x != 0:
		_aplicar_orientacao_horizontal(dir.x)
	elif dir == Vector2i.DOWN:
		_aplicar_orientacao_horizontal(_olhando_x)
	_tocar("andar_" + _nome_direcao(dir))
	var am_p := get_node_or_null("/root/AudioManager")
	if am_p != null:
		am_p.tocar_passo_bioma(_mapa.bioma if _mapa != null else "pedra")
	var alvo := _mapa.celula_para_mundo(celula)
	var tw := create_tween()
	_tween_mov = tw
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position", alvo, 0.13)
	var passo := create_tween()
	_tween_passo = passo
	passo.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	passo.tween_property(corpo, "position:y", y_b - 3.4, 0.06)
	passo.parallel().tween_property(corpo, "scale", Vector2(esc_b * 0.95, esc_b * 1.06), 0.06)
	passo.tween_property(corpo, "position:y", y_b, 0.07)
	passo.parallel().tween_property(corpo, "scale", Vector2(esc_b, esc_b), 0.07)
	await tw.finished
	if _tween_mov == tw:
		_movendo = false
		_tocar("parado_" + _nome_direcao(dir))
		movimento_concluido.emit()


func atacar_em(alvo_mundo_ou_dir: Vector2, usar_direcao_direta: bool = false) -> void:
	if animador != null:
		animador.animar_ataque(alvo_mundo_ou_dir, 11.0, usar_direcao_direta)


func sofrer_impacto(critico: bool = false, mutilacao: bool = false) -> void:
	if animador != null:
		animador.animar_impacto(critico, mutilacao)


func bater(dir: Vector2i) -> void:
	if _movendo:
		return
	_movendo = true
	_direcao = dir
	if dir == Vector2i.UP and corpo != null:
		corpo.flip_h = false
	elif dir.x != 0:
		_aplicar_orientacao_horizontal(dir.x)
	elif dir == Vector2i.DOWN:
		_aplicar_orientacao_horizontal(_olhando_x)
	_tocar("parado_" + _nome_direcao(dir))
	var inicio := position
	var tw := create_tween()
	_tween_mov = tw
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position", inicio + Vector2(dir) * 3.0, 0.06)
	tw.tween_property(self, "position", inicio, 0.08)
	await tw.finished
	if _tween_mov == tw:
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
		if corpo.animation != nome or not corpo.is_playing():
			corpo.play(nome)


func _nome_direcao(dir: Vector2i) -> String:
	if dir == Vector2i.UP:
		return "cima"
	if dir == Vector2i.DOWN:
		return "baixo"
	if dir == Vector2i.LEFT:
		return "esquerda"
	return "direita"

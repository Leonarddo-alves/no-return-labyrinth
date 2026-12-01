class_name EnemyActor
extends Node2D
## Corpo visual de um inimigo no labirinto: sprites frente/costas em pixel art Nearest,
## orientação direcional (cima=_back, baixo=frente, esquerda/direita=flip_h), barra de vida e alerta.

const ESCALA_GOBLIN := 0.72
const ESCALA_HOBGOBLIN := 0.84
const ESCALA_CERBERO := 0.76
const ESCALA_WYVERN := 0.82

var inimigo: Inimigo

var _sprite: Sprite2D
var _sombra: Sprite2D
var _variante := "comum"
var _tex_frente: Texture2D
var _tex_costas: Texture2D
var _y_base := -6.0
var _escala_base := Vector2(ESCALA_GOBLIN, ESCALA_GOBLIN)
var _olhando_x := 0
var _movendo := false
var animador: SpriteAnimator2D = null


func _ready() -> void:
	z_index = 1
	_variante = inimigo.variante if inimigo != null else "comum"

	_sombra = Sprite2D.new()
	_sombra.texture = PixelArt.gerar_sombra()
	_sombra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var eh_chefe_grande := _variante == "cerbero" or _variante == "wyvern_noturno"
	var eh_medio_grande := _variante == "hobgoblin" or _variante == "cacador_sem_rosto" or _variante == "predador_lunar"
	var mult_sombra := 1.65 if eh_chefe_grande else (1.15 if eh_medio_grande else 0.88)
	var esc_sombra := Vector2(Consts.TILE, Consts.TILE) / float(Consts.ART_TILE) * mult_sombra
	_sombra.scale = esc_sombra
	_sombra.modulate = Color(1, 1, 1, 0.58)
	_sombra.position = Vector2(0, 11)
	add_child(_sombra)

	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _variante == "cerbero":
		_tex_frente = CerberoArt.gerar_sheet()
		_tex_costas = CerberoArt.gerar_sheet_costas()
		_sprite.texture = _tex_frente
		_sprite.scale = Vector2(ESCALA_CERBERO, ESCALA_CERBERO)
		_y_base = -16.0
	elif FlorestaDB.eh_variante_floresta(_variante):
		_tex_frente = FlorestaArt.gerar_sheet(_variante)
		_tex_costas = FlorestaArt.gerar_sheet_costas(_variante)
		_sprite.texture = _tex_frente
		if _variante == "wyvern_noturno":
			_sprite.scale = Vector2(ESCALA_WYVERN, ESCALA_WYVERN)
			_y_base = -22.0
		elif _variante == "cacador_sem_rosto" or _variante == "predador_lunar":
			_sprite.scale = Vector2(0.82, 0.82)
			_y_base = -12.0
		else:
			_sprite.scale = Vector2(0.74, 0.74)
			_y_base = -10.0
	else:
		_tex_frente = GoblinArt.gerar_sheet(_variante)
		_tex_costas = GoblinArt.gerar_sheet_costas(_variante)
		_sprite.texture = _tex_frente
		if _variante == "hobgoblin":
			_sprite.scale = Vector2(ESCALA_HOBGOBLIN, ESCALA_HOBGOBLIN)
			_y_base = -10.0
		else:
			_sprite.scale = Vector2(ESCALA_GOBLIN, ESCALA_GOBLIN)
			_y_base = -8.0
	_sprite.position = Vector2(0, _y_base)
	_escala_base = _sprite.scale
	add_child(_sprite)

	animador = SpriteAnimator2D.new()
	animador.name = "SpriteAnimator2D"
	add_child(animador)
	animador.configurar(_sprite, self)
	if _tex_frente != null:
		var tw := _tex_frente.get_width()
		var th := _tex_frente.get_height()
		if th > 0 and tw >= th * 2 and (tw % th == 0):
			var cols := tw / th
			var fps_anim := 5.5 if eh_chefe_grande else 6.0
			var anims_sheet := {
				"idle": [0, 1, 2, 3] if cols >= 4 else [0],
				"ataque": [1, 2, 3, 0] if cols >= 4 else [0],
				"dano": [3, 0] if cols >= 4 else [0],
			}
			animador.configurar_spritesheet(_sprite, _tex_frente, cols, 1, anims_sheet, fps_anim)
	animador.atualizar_base(_escala_base, Vector2(0, _y_base))
	animador.idle_velocidade = 2.0 if eh_chefe_grande else (2.4 if eh_medio_grande else 2.8)
	animador.idle_amp_y = 1.2 if eh_chefe_grande else 0.75
	animador.idle_amp_escala = 0.030 if eh_chefe_grande else 0.024
	queue_redraw()


func configurar_spritesheet(textura: Texture2D, hframes: int, vframes: int = 1, animacoes: Dictionary = {}, fps: float = 7.0) -> void:
	## Permite substituir o sprite único por um spritesheet com hframes/vframes (Idle, Ataque, Dano)
	## mantendo o alinhamento na grade, escala base e filtro Nearest.
	if animador != null and _sprite != null:
		animador.configurar_spritesheet(_sprite, textura, hframes, vframes, animacoes, fps)
		_sprite.scale = _escala_base
		_sprite.position = Vector2(0, _y_base)
		animador.atualizar_base(_escala_base, Vector2(0, _y_base))


func animar_ataque(alvo_mundo: Vector2) -> void:
	if animador != null:
		animador.animar_ataque(alvo_mundo, 12.0 if _variante == "cerbero" else 10.0)


func animar_impacto(critico: bool = false, mutilacao: bool = false, rotulo_parte: String = "") -> void:
	if animador != null:
		animador.animar_impacto(critico, mutilacao)
	if mutilacao:
		var txt := "MUTILADO! %s" % rotulo_parte if rotulo_parte != "" else "MUTILADO!"
		flutuar(txt, Color(1.0, 0.28, 0.24))
	elif critico:
		var txt_c := "CRÍTICO! %s" % rotulo_parte if rotulo_parte != "" else "CRÍTICO!"
		flutuar(txt_c, Color(1.0, 0.84, 0.26))


func _draw() -> void:
	if inimigo == null:
		return
	var y_barra := -44.0 if _variante == "cerbero" else (-38.0 if _variante == "hobgoblin" else -29.0)
	if inimigo.barra_visivel() and _variante != "cerbero":
		var largura := 28.0 if _variante == "hobgoblin" else 24.0
		draw_rect(Rect2(-largura * 0.5 - 1.0, y_barra, largura + 2.0, 5.0), Color(0, 0, 0, 0.78), true)
		draw_rect(Rect2(-largura * 0.5, y_barra + 1.0, largura * inimigo.hp_ratio(), 3.0), Color(0.720, 0.230, 0.200), true)
	if inimigo.alertado:
		var y_tri := y_barra - 6.0
		var cor := Color(0.900, 0.320, 0.240, 0.92)
		draw_colored_polygon(PackedVector2Array([Vector2(0, y_tri), Vector2(-4, y_tri - 6.0), Vector2(4, y_tri - 6.0)]), cor)


func atualizar_direcao(dir: Vector2i) -> void:
	if _sprite == null or dir == Vector2i.ZERO:
		return
	if absf(float(dir.y)) > absf(float(dir.x)):
		if dir.y < 0:
			if animador != null:
				animador.trocar_textura_spritesheet(_tex_costas)
			else:
				_sprite.texture = _tex_costas
			_sprite.flip_h = false
		else:
			if animador != null:
				animador.trocar_textura_spritesheet(_tex_frente)
			else:
				_sprite.texture = _tex_frente
			if _variante == "cerbero":
				_sprite.flip_h = CerberoArt.flip_h_para_direcao(_olhando_x)
			elif FlorestaDB.eh_variante_floresta(_variante):
				_sprite.flip_h = FlorestaArt.flip_h_para_direcao(_variante, _olhando_x)
			else:
				_sprite.flip_h = GoblinArt.flip_h_para_direcao(_variante, _olhando_x)
	else:
		_olhando_x = -1 if dir.x < 0 else 1
		if animador != null:
			animador.trocar_textura_spritesheet(_tex_frente)
		else:
			_sprite.texture = _tex_frente
		if _variante == "cerbero":
			_sprite.flip_h = CerberoArt.flip_h_para_direcao(_olhando_x)
		elif FlorestaDB.eh_variante_floresta(_variante):
			_sprite.flip_h = FlorestaArt.flip_h_para_direcao(_variante, _olhando_x)
		else:
			_sprite.flip_h = GoblinArt.flip_h_para_direcao(_variante, _olhando_x)


func mover_para(destino: Vector2, dir_grid := Vector2i.ZERO) -> void:
	var dir_efetiva := dir_grid
	if dir_efetiva == Vector2i.ZERO:
		var delta := destino - position
		if delta.length_squared() > 1.0:
			if absf(delta.x) >= absf(delta.y):
				dir_efetiva = Vector2i.RIGHT if delta.x > 0.0 else Vector2i.LEFT
			else:
				dir_efetiva = Vector2i.DOWN if delta.y > 0.0 else Vector2i.UP
	atualizar_direcao(dir_efetiva)
	_movendo = true
	if animador != null:
		var tw := animador.animar_passo(destino, 0.13, 3.6 if _variante == "cerbero" else 2.8)
		if tw != null:
			tw.tween_callback(func() -> void: _movendo = false)
			return
	var tw2 := create_tween()
	tw2.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw2.tween_property(self, "position", destino, 0.12)
	tw2.tween_callback(func() -> void: _movendo = false)


func atualizar() -> void:
	queue_redraw()


func flutuar(texto: String, cor: Color) -> void:
	var rotulo := Label.new()
	rotulo.text = texto
	rotulo.add_theme_font_size_override("font_size", 12)
	rotulo.add_theme_color_override("font_color", cor)
	rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.92))
	rotulo.add_theme_constant_override("outline_size", 4)
	rotulo.position = Vector2(-40, -32 if _variante == "hobgoblin" else -26)
	rotulo.custom_minimum_size = Vector2(80, 0)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.z_index = 40
	add_child(rotulo)
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(rotulo, "position:y", -58.0, 1.1).set_ease(Tween.EASE_OUT)
	tw.tween_property(rotulo, "modulate:a", 0.0, 0.9).set_delay(0.35)
	tw.set_parallel(false)
	tw.tween_interval(1.2)
	tw.tween_callback(rotulo.queue_free)


func morrer() -> void:
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(self, "modulate:a", 0.0, 0.45)
	tw.tween_property(self, "scale", Vector2(0.7, 0.7), 0.45)
	tw.set_parallel(false)
	tw.tween_interval(0.5)
	tw.tween_callback(func(): visible = false)

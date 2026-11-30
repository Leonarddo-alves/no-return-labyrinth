class_name EnemyActor
extends Node2D
## Corpo visual de um inimigo no labirinto: sprites frente/costas em pixel art Nearest,
## orientação direcional (cima=_back, baixo=frente, esquerda/direita=flip_h), barra de vida e alerta.

const ESCALA_GOBLIN := 0.56
const ESCALA_HOBGOBLIN := 0.60
const ESCALA_CERBERO := 0.62

var inimigo: Inimigo

var _sprite: Sprite2D
var _sombra: Sprite2D
var _variante := "comum"
var _tex_frente: Texture2D
var _tex_costas: Texture2D
var _y_base := -6.0
var _olhando_x := 0
var _movendo := false
var _tempo := 0.0


func _ready() -> void:
	z_index = 1
	_variante = inimigo.variante if inimigo != null else "comum"

	_sombra = Sprite2D.new()
	_sombra.texture = PixelArt.gerar_sombra()
	_sombra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var mult_sombra := 1.55 if _variante == "cerbero" else (1.10 if _variante == "hobgoblin" else 0.85)
	var esc_sombra := Vector2(Consts.TILE, Consts.TILE) / float(Consts.ART_TILE) * mult_sombra
	_sombra.scale = esc_sombra
	_sombra.modulate = Color(1, 1, 1, 0.58)
	_sombra.position = Vector2(0, 11)
	add_child(_sombra)

	_sprite = Sprite2D.new()
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _variante == "cerbero":
		_tex_frente = CerberoArt.gerar()
		_tex_costas = CerberoArt.gerar_costas()
		_sprite.texture = _tex_frente
		_sprite.scale = Vector2(ESCALA_CERBERO, ESCALA_CERBERO)
		_y_base = -14.0
	else:
		_tex_frente = GoblinArt.gerar(_variante)
		_tex_costas = GoblinArt.gerar_costas(_variante)
		_sprite.texture = _tex_frente
		if _variante == "hobgoblin":
			_sprite.scale = Vector2(ESCALA_HOBGOBLIN, ESCALA_HOBGOBLIN)
			_y_base = -10.0
		else:
			_sprite.scale = Vector2(ESCALA_GOBLIN, ESCALA_GOBLIN)
			_y_base = -6.0
	_sprite.position = Vector2(0, _y_base)
	add_child(_sprite)
	queue_redraw()


func _process(delta: float) -> void:
	_tempo += delta
	if _sprite != null and not _movendo:
		_sprite.position.y = _y_base + sin(_tempo * 2.6) * 0.6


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
			_sprite.texture = _tex_costas
			_sprite.flip_h = false
		else:
			_sprite.texture = _tex_frente
			_sprite.flip_h = CerberoArt.flip_h_para_direcao(_olhando_x) if _variante == "cerbero" else GoblinArt.flip_h_para_direcao(_variante, _olhando_x)
	else:
		_olhando_x = -1 if dir.x < 0 else 1
		_sprite.texture = _tex_frente
		_sprite.flip_h = CerberoArt.flip_h_para_direcao(_olhando_x) if _variante == "cerbero" else GoblinArt.flip_h_para_direcao(_variante, _olhando_x)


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
	var tw := create_tween()
	tw.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position", destino, 0.12)
	tw.tween_callback(func(): _movendo = false)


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

class_name EnemyActor
extends Node2D
## Corpo visual de um goblin: sprite em pixel art, barra de vida e alerta.

var inimigo: Inimigo

var _sprite: Sprite2D
var _sombra: Sprite2D
var _movendo := false
var _tempo := 0.0


func _ready() -> void:
    z_index = 1
    _sombra = Sprite2D.new()
    _sombra.texture = PixelArt.gerar_sombra()
    _sombra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _sombra.scale = Vector2(Consts.TILE, Consts.TILE) / float(Consts.ART_TILE) * 0.85
    _sombra.modulate = Color(1, 1, 1, 0.55)
    _sombra.position = Vector2(0, 11)
    add_child(_sombra)

    _sprite = Sprite2D.new()
    var variante := inimigo.variante if inimigo != null else "comum"
    _sprite.texture = CerberoArt.gerar() if variante == "cerbero" else GoblinArt.gerar(variante)
    _sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    var escala := Vector2(Consts.TILE, Consts.TILE) / float(Consts.ART_TILE)
    if inimigo != null and inimigo.variante == "hobgoblin":
        escala *= 1.22
    elif inimigo != null and inimigo.variante == "cerbero":
        escala *= 1.9
    _sprite.scale = escala
    _sprite.position = Vector2(0, -3)
    add_child(_sprite)
    queue_redraw()


func _process(delta: float) -> void:
    _tempo += delta
    if _sprite != null and not _movendo:
        _sprite.position.y = -3.0 + sin(_tempo * 2.6) * 0.6


func _draw() -> void:
    if inimigo == null:
        return
    if inimigo.barra_visivel() and inimigo.variante != "cerbero":
        var largura := 24.0
        draw_rect(Rect2(-largura * 0.5 - 1.0, -27.0, largura + 2.0, 5.0), Color(0, 0, 0, 0.78), true)
        draw_rect(Rect2(-largura * 0.5, -26.0, largura * inimigo.hp_ratio(), 3.0), Color(0.720, 0.230, 0.200), true)
    if inimigo.alertado:
        var cor := Color(0.900, 0.320, 0.240, 0.92)
        draw_colored_polygon(PackedVector2Array([Vector2(0, -33), Vector2(-4, -39), Vector2(4, -39)]), cor)


func mover_para(destino: Vector2) -> void:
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
    rotulo.position = Vector2(-40, -26)
    rotulo.custom_minimum_size = Vector2(80, 0)
    rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
    rotulo.z_index = 40
    add_child(rotulo)
    var tw := create_tween()
    tw.set_parallel(true)
    tw.tween_property(rotulo, "position:y", -54.0, 1.1).set_ease(Tween.EASE_OUT)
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

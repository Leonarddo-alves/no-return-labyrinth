class_name ItensField
extends Node2D
## Orbes de Essencia flutuantes e mochila largada, desenhados sobre a caverna.

var _mapa: Caverna
var _run
var _tempo := 0.0
var _orbes := {}
var _mochila: Node2D
var _tex_orbe: ImageTexture
var _tex_mochila: ImageTexture


func configurar(mapa: Caverna, run) -> void:
    _mapa = mapa
    _run = run
    for filho in get_children():
        filho.queue_free()
    _orbes.clear()
    _mochila = null
    _tex_orbe = null
    _tex_mochila = null
    sincronizar(run)


func _process(delta: float) -> void:
    _tempo += delta
    var pulso := 1.0 + 0.10 * sin(_tempo * 4.4)
    for no in _orbes.values():
        if no == null or not is_instance_valid(no):
            continue
        var nucleo: Node2D = no.get_node_or_null("Nucleo")
        if nucleo != null:
            nucleo.scale = Vector2(pulso, pulso)
            nucleo.position.y = -4.0 + sin(_tempo * 2.6) * 1.6


func sincronizar(run) -> void:
    if _mapa == null or run == null:
        return
    _run = run
    if _tex_orbe == null:
        _tex_orbe = _gerar_orbe()
    if _tex_mochila == null:
        _tex_mochila = _gerar_mochila()
    var vistos := {}
    for orbe in run.orbes:
        var c: Vector2i = orbe.get("celula", Vector2i.ZERO)
        var chave := "%d:%d" % [c.x, c.y]
        vistos[chave] = true
        var no: Node2D = _orbes.get(chave)
        if no == null:
            no = _criar_orbe(orbe)
            _orbes[chave] = no
        no.position = _mapa.celula_para_mundo(c)
        no.visible = run.nevoa == null or run.nevoa.explorado_em(c)
        var contador: Label = no.get_node_or_null("Contador")
        if contador != null:
            contador.text = "%dm" % maxi(0, int(run.minutos_orbe(orbe)))
    for chave in _orbes.keys():
        if not vistos.has(chave):
            var velho: Node2D = _orbes[chave]
            if velho != null and is_instance_valid(velho):
                velho.queue_free()
            _orbes.erase(chave)
    _sincronizar_mochila(run)


func _criar_orbe(orbe: Dictionary) -> Node2D:
    var no := Node2D.new()
    no.name = "Orbe"
    no.z_index = 2
    var nucleo := Node2D.new()
    nucleo.name = "Nucleo"
    no.add_child(nucleo)

    var brilho := Sprite2D.new()
    brilho.name = "Brilho"
    brilho.texture = _tex_orbe
    brilho.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    brilho.scale = Vector2(2.4, 2.4)
    brilho.modulate = EssenciaDB.cor_rank(String(orbe.get("id", "")))
    brilho.modulate.a = 0.72
    nucleo.add_child(brilho)

    var centro := Sprite2D.new()
    centro.name = "Centro"
    centro.texture = _tex_orbe
    centro.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    centro.scale = Vector2(0.85, 0.85)
    centro.modulate = Color(1.0, 0.97, 0.88, 1.0)
    nucleo.add_child(centro)

    var contador := Label.new()
    contador.name = "Contador"
    contador.text = "20m"
    contador.add_theme_font_size_override("font_size", 9)
    contador.add_theme_color_override("font_color", Color(0.93, 0.90, 0.78))
    contador.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
    contador.add_theme_constant_override("outline_size", 4)
    contador.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    contador.custom_minimum_size = Vector2(64, 0)
    contador.position = Vector2(-32, -30)
    contador.mouse_filter = Control.MOUSE_FILTER_IGNORE
    no.add_child(contador)

    add_child(no)
    return no


func _sincronizar_mochila(run) -> void:
    var tem: bool = not run.mochila_largada.is_empty()
    if not tem:
        if _mochila != null and is_instance_valid(_mochila):
            _mochila.queue_free()
        _mochila = null
        return
    if _mochila == null or not is_instance_valid(_mochila):
        _mochila = Node2D.new()
        _mochila.name = "MochilaLargada"
        _mochila.z_index = 2
        var sprite := Sprite2D.new()
        sprite.texture = _tex_mochila
        sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
        sprite.scale = Vector2(1.7, 1.7)
        sprite.position = Vector2(0, 4)
        _mochila.add_child(sprite)
        var rotulo := Label.new()
        rotulo.text = "Mochila (E)"
        rotulo.add_theme_font_size_override("font_size", 9)
        rotulo.add_theme_color_override("font_color", Color(0.86, 0.76, 0.56))
        rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
        rotulo.add_theme_constant_override("outline_size", 4)
        rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        rotulo.custom_minimum_size = Vector2(90, 0)
        rotulo.position = Vector2(-45, -24)
        rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
        _mochila.add_child(rotulo)
        add_child(_mochila)
    var c: Vector2i = run.mochila_largada.get("celula", Vector2i.ZERO)
    _mochila.position = _mapa.celula_para_mundo(c)
    _mochila.visible = true


func _gerar_orbe() -> ImageTexture:
    var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    for y in 16:
        for x in 16:
            var d := Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(Vector2(8.0, 8.0)) / 8.0
            var a := clampf(1.0 - d, 0.0, 1.0)
            img.set_pixel(x, y, Color(1, 1, 1, pow(a, 1.6) * 0.9))
    for y in range(6, 10):
        for x in range(6, 10):
            img.set_pixel(x, y, Color(1, 1, 1, 1))
    return ImageTexture.create_from_image(img)


func _gerar_mochila() -> ImageTexture:
    var img := Image.create_empty(12, 12, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    var couro := Color(0.300, 0.220, 0.140)
    var couro_claro := Color(0.440, 0.330, 0.190)
    var metal := Color(0.560, 0.520, 0.430)
    for y in range(4, 11):
        for x in range(2, 10):
            img.set_pixel(x, y, couro)
    for x in range(4, 8):
        img.set_pixel(x, 3, couro_claro)
        img.set_pixel(x, 2, couro_claro)
    for y in range(4, 11, 3):
        img.set_pixel(5, y, couro_claro)
        img.set_pixel(6, y, couro_claro)
    img.set_pixel(5, 6, metal)
    img.set_pixel(6, 6, metal)
    return ImageTexture.create_from_image(img)
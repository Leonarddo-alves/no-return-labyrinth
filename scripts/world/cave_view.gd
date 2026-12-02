class_name CaveView
extends Node2D
## Renderiza a caverna grande: chão em pixel art, paredes, portais, giz e a
## camada de névoa de guerra (fora do CanvasModulate, para manter a memória legível).

const COR_NEVOA_CHAO := Color(0.100, 0.112, 0.136, 0.88)
const COR_NEVOA_ROCHA := Color(0.020, 0.021, 0.027, 0.94)
const COR_NEVOA_ESTALAGMITE := Color(0.042, 0.044, 0.054, 0.92)
const COR_NEVOA_FLORESTA_CHAO := Color(0.068, 0.105, 0.078, 0.72)
const COR_NEVOA_FLORESTA_ARVORE := Color(0.020, 0.042, 0.026, 0.88)

var mapa: Caverna
var nevoa: FogOfWar

var _camada_nevoa: CanvasLayer
var _sprite_nevoa: Sprite2D
var _imagem_nevoa: Image
var _textura_nevoa: ImageTexture
var _estado_nevoa_cache := PackedByteArray()
var _marcas: Node2D
var _runas_pedestal: Node2D
var _fenda: Node2D
var _portal_azul: Node2D
var _portal_vermelho: Node2D
var _pulso: Array = []
var _tempo := 0.0


func construir(mapa_ref: Caverna, nevoa_ref: FogOfWar) -> void:
    mapa = mapa_ref
    nevoa = nevoa_ref
    _pulso.clear()
    _runas_pedestal = null
    for filho in get_children():
        filho.queue_free()

    var t := Consts.ART_TILE
    var escala := Vector2(Consts.TILE, Consts.TILE) / float(t)
    var centro := Vector2(float(mapa.largura), float(mapa.altura)) * Consts.TILE * 0.5
    var eh_floresta := mapa.bioma == "floresta"

    var chao := Sprite2D.new()
    chao.name = "Chao"
    chao.texture = FlorestaArt.gerar_chao_floresta(mapa) if eh_floresta else CaveArt.gerar_chao(mapa)
    chao.centered = true
    var tam_mundo := Vector2(float(mapa.largura * Consts.TILE), float(mapa.altura * Consts.TILE))
    var tam_chao := chao.texture.get_size() if chao.texture != null else Vector2.ONE
    chao.scale = Vector2(tam_mundo.x / maxf(1.0, tam_chao.x), tam_mundo.y / maxf(1.0, tam_chao.y))
    chao.position = centro
    chao.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    chao.z_index = 0
    add_child(chao)

    var portal_spawn := Sprite2D.new()
    portal_spawn.name = "PortalApagado"
    portal_spawn.texture = PixelArt.gerar_portal()
    portal_spawn.centered = true
    portal_spawn.scale = escala * 1.15
    portal_spawn.position = mapa.celula_para_mundo(mapa.spawn)
    portal_spawn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    portal_spawn.z_index = 1
    add_child(portal_spawn)

    _portal_azul = _criar_portal(mapa.celula_para_mundo(mapa.portal_azul), CaveArt.gerar_portal_azul(), Color(0.32, 0.62, 1.0), 0.0)
    _portal_azul.name = "PortalAzul"
    add_child(_portal_azul)

    _portal_vermelho = _criar_portal(mapa.celula_para_mundo(mapa.portal_vermelho), CaveArt.gerar_portal_vermelho(), Color(0.95, 0.24, 0.20), 1.7)
    _portal_vermelho.name = "PortalVermelho"
    _portal_vermelho.visible = mapa.portal_vermelho.x >= 0 and mapa.portal_vermelho.y >= 0
    add_child(_portal_vermelho)

    _fenda = _criar_fenda(mapa.celula_para_mundo(mapa.celula_fenda))
    _fenda.name = "FendaOculta"
    _fenda.visible = false
    add_child(_fenda)

    var paredes := Sprite2D.new()
    paredes.name = "Paredes"
    paredes.texture = FlorestaArt.gerar_arvores_floresta(mapa) if eh_floresta else CaveArt.gerar_paredes(mapa)
    paredes.centered = true
    var tam_par := paredes.texture.get_size() if paredes.texture != null else Vector2.ONE
    paredes.scale = Vector2(tam_mundo.x / maxf(1.0, tam_par.x), tam_mundo.y / maxf(1.0, tam_par.y))
    paredes.position = centro
    paredes.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    paredes.z_index = 2
    add_child(paredes)

    if eh_floresta and mapa.pedestal.x >= 0:
        _runas_pedestal = Node2D.new()
        _runas_pedestal.name = "RunasPedestal"
        _runas_pedestal.z_index = 1
        add_child(_runas_pedestal)
        atualizar_runas_pedestal([])

    if not eh_floresta:
        _construir_luzes_naturais()
    _criar_camada_nevoa(centro)


func atualizar_runas_pedestal(ordem_giz: Array) -> void:
    if _runas_pedestal == null or mapa == null or mapa.pedestal.x < 0:
        return
    for filho in _runas_pedestal.get_children():
        filho.queue_free()
    for dir_id in ["N", "S", "L", "O"]:
        if not mapa.pedestal_cardeais.has(dir_id):
            continue
        var cel: Vector2i = Vector2i(mapa.pedestal_cardeais[dir_id])
        var pos := mapa.celula_para_mundo(cel)
        var idx_ord := ordem_giz.find(dir_id)
        var marcado := idx_ord >= 0
        var lbl := Label.new()
        lbl.text = "%s (%d)" % [dir_id, idx_ord + 1] if marcado else "[ %s ]" % dir_id
        lbl.add_theme_font_size_override("font_size", 9)
        lbl.add_theme_color_override("font_color", Color(0.86, 0.56, 1.0) if marcado else Color(0.68, 0.74, 0.72, 0.72))
        lbl.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
        lbl.add_theme_constant_override("outline_size", 3)
        lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
        lbl.custom_minimum_size = Vector2(36, 14)
        lbl.position = pos + Vector2(-18, -7)
        _runas_pedestal.add_child(lbl)


func _criar_camada_nevoa(centro: Vector2) -> void:
    _camada_nevoa = CanvasLayer.new()
    _camada_nevoa.name = "NevoaLayer"
    _camada_nevoa.layer = 1
    _camada_nevoa.follow_viewport_enabled = true
    add_child(_camada_nevoa)

    _imagem_nevoa = Image.create_empty(mapa.largura, mapa.altura, false, Image.FORMAT_RGBA8)
    _imagem_nevoa.fill(Color(0, 0, 0, 1))
    _textura_nevoa = ImageTexture.create_from_image(_imagem_nevoa)
    _estado_nevoa_cache.resize(mapa.largura * mapa.altura)
    _estado_nevoa_cache.fill(0)

    _sprite_nevoa = Sprite2D.new()
    _sprite_nevoa.name = "Nevoa"
    _sprite_nevoa.texture = _textura_nevoa
    _sprite_nevoa.centered = true
    _sprite_nevoa.position = centro
    _sprite_nevoa.scale = Vector2.ONE * float(Consts.TILE)
    _sprite_nevoa.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _sprite_nevoa.light_mask = 0
    _sprite_nevoa.z_index = 0
    _camada_nevoa.add_child(_sprite_nevoa)

    _marcas = Node2D.new()
    _marcas.name = "Marcas"
    _marcas.z_index = 1
    _camada_nevoa.add_child(_marcas)


func atualizar_nevoa(nevoa_ref: FogOfWar) -> void:
    if _imagem_nevoa == null:
        return
    nevoa = nevoa_ref
    var alterou := false
    var w := mapa.largura
    var h := mapa.altura
    for y in h:
        var row := y * w
        for x in w:
            var idx := row + x
            var codigo := 0
            if nevoa.visivel[idx] == 1:
                codigo = 2
            elif nevoa.explorado[idx] == 1:
                codigo = 1
            if _estado_nevoa_cache[idx] == codigo:
                continue
            _estado_nevoa_cache[idx] = codigo
            alterou = true
            var cor: Color
            if codigo == 2:
                cor = Color(0, 0, 0, 0)
            elif codigo == 1:
                var tipo := mapa.celulas[idx]
                if mapa.bioma == "floresta":
                    if tipo == Caverna.Celula.ROCHA:
                        cor = COR_NEVOA_FLORESTA_ARVORE
                    else:
                        cor = COR_NEVOA_FLORESTA_CHAO
                elif tipo == Caverna.Celula.ROCHA:
                    cor = COR_NEVOA_ROCHA
                elif tipo == Caverna.Celula.ESTALAGMITE:
                    cor = COR_NEVOA_ESTALAGMITE
                else:
                    cor = COR_NEVOA_CHAO
            else:
                cor = Color(0, 0, 0, 1)
            _imagem_nevoa.set_pixel(x, y, cor)
    if alterou:
        _textura_nevoa.update(_imagem_nevoa)


func adicionar_marca(celula: Vector2i, tipo: int) -> void:
    if _marcas == null:
        return
    var sprite := Sprite2D.new()
    sprite.texture = CaveArt.gerar_giz(tipo)
    sprite.centered = true
    sprite.scale = Vector2(Consts.TILE, Consts.TILE) / float(Consts.ART_TILE)
    sprite.position = mapa.celula_para_mundo(celula)
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _marcas.add_child(sprite)


func reconstruir_marcas(marcas: Dictionary) -> void:
    if _marcas == null:
        return
    for filho in _marcas.get_children():
        filho.queue_free()
    for c in marcas:
        adicionar_marca(c, int(marcas[c]))


func mostrar_fenda(ativa: bool) -> void:
    if _fenda == null:
        return
    _fenda.visible = ativa
    for filho in _fenda.get_children():
        if filho is CPUParticles2D:
            filho.emitting = ativa


func _process(delta: float) -> void:
    _tempo += delta
    for item in _pulso:
        var sprite: Sprite2D = item["sprite"]
        var base: float = item["base"]
        var fase: float = item["fase"]
        var onda := 0.5 + 0.5 * sin(_tempo * 2.1 + fase)
        sprite.modulate.a = lerpf(0.68, 1.0, onda)
        sprite.scale = Vector2.ONE * base * lerpf(0.97, 1.04, onda)
    if _fenda != null and _fenda.visible:
        _fenda.modulate.a = 0.72 + 0.28 * (0.5 + 0.5 * sin(_tempo * 3.4))


func _criar_portal(posicao: Vector2, textura: Texture2D, cor: Color, fase: float) -> Node2D:
    var no := Node2D.new()
    no.position = posicao

    var brilho := Sprite2D.new()
    brilho.texture = PixelArt.gerar_textura_luz(64)
    brilho.scale = Vector2.ONE * 0.9
    brilho.modulate = Color(cor.r, cor.g, cor.b, 0.30)
    brilho.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    brilho.z_index = 0
    no.add_child(brilho)

    var sprite := Sprite2D.new()
    sprite.texture = textura
    sprite.scale = Vector2(Consts.TILE, Consts.TILE) / float(Consts.ART_TILE) * 1.15
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    sprite.z_index = 1
    no.add_child(sprite)

    var luz := PointLight2D.new()
    luz.texture = PixelArt.gerar_textura_luz(64)
    luz.color = cor
    luz.energy = 0.85
    luz.texture_scale = 1.7
    luz.shadow_enabled = false
    no.add_child(luz)

    var particulas := CPUParticles2D.new()
    particulas.texture = CaveArt.gerar_particula(cor)
    particulas.amount = 16
    particulas.lifetime = 1.9
    particulas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
    particulas.emission_rect_extents = Vector2(8, 4)
    particulas.direction = Vector2(0, -1)
    particulas.spread = 30.0
    particulas.gravity = Vector2(0, -14)
    particulas.initial_velocity_min = 4.0
    particulas.initial_velocity_max = 15.0
    particulas.scale_amount_min = 0.45
    particulas.scale_amount_max = 1.25
    particulas.z_index = 2
    no.add_child(particulas)

    _pulso.append({"sprite": sprite, "base": sprite.scale.x, "fase": fase})
    return no


func _criar_fenda(posicao: Vector2) -> Node2D:
    var no := Node2D.new()
    no.position = posicao

    var brilho := Sprite2D.new()
    brilho.texture = PixelArt.gerar_textura_luz(64)
    brilho.scale = Vector2.ONE * 0.8
    brilho.modulate = Color(0.72, 0.45, 1.0, 0.30)
    brilho.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    no.add_child(brilho)

    var sprite := Sprite2D.new()
    sprite.texture = CaveArt.gerar_fenda()
    sprite.scale = Vector2(Consts.TILE, Consts.TILE) / float(Consts.ART_TILE) * 1.2
    sprite.position = Vector2(0, -4)
    sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    sprite.z_index = 1
    no.add_child(sprite)

    var luz := PointLight2D.new()
    luz.texture = PixelArt.gerar_textura_luz(64)
    luz.color = Color(0.95, 0.72, 0.35)
    luz.energy = 0.75
    luz.texture_scale = 1.5
    luz.shadow_enabled = false
    no.add_child(luz)

    var particulas := CPUParticles2D.new()
    particulas.texture = CaveArt.gerar_particula(Color(0.98, 0.80, 0.42))
    particulas.amount = 12
    particulas.lifetime = 1.4
    particulas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
    particulas.emission_rect_extents = Vector2(3, 9)
    particulas.direction = Vector2(0, -1)
    particulas.spread = 20.0
    particulas.gravity = Vector2(0, -20)
    particulas.initial_velocity_min = 5.0
    particulas.initial_velocity_max = 14.0
    particulas.z_index = 2
    no.add_child(particulas)
    return no


func _construir_luzes_naturais() -> void:
    if mapa == null or mapa.claraboias.is_empty():
        return
    # Pré-renderiza toda a iluminação natural (clarabóias e musgo luminescente) em 1 única
    # textura aditiva sem PointLight2D extra — evita sobrecarga de luzes na GPU D3D12
    # e respeita perfeitamente as sombras das paredes calculadas em mapa.luz_natural.
    var img := Image.create_empty(mapa.largura, mapa.altura, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    for cl in mapa.claraboias:
        var origem: Vector2i = cl.get("celula", Vector2i.ZERO)
        var raio := float(cl.get("raio", 4.5))
        var eh_claraboia := String(cl.get("tipo", "claraboia")) == "claraboia"
        var cor_base := Color(0.72, 0.78, 0.68, 1.0) if eh_claraboia else Color(0.28, 0.64, 0.54, 1.0)
        var ri := int(ceilf(raio))
        for dy in range(-ri, ri + 1):
            for dx in range(-ri, ri + 1):
                var cx := origem.x + dx
                var cy := origem.y + dy
                if cx < 0 or cy < 0 or cx >= mapa.largura or cy >= mapa.altura:
                    continue
                var c := Vector2i(cx, cy)
                var dist := Vector2(dx, dy).length()
                if dist > raio:
                    continue
                var intens := mapa.luz_natural_em(c)
                if intens <= 0.01:
                    continue
                var fator := clampf(1.0 - (dist / raio), 0.0, 1.0)
                var alpha := clampf(fator * intens * (0.42 if eh_claraboia else 0.34), 0.0, 0.55)
                var atual := img.get_pixel(cx, cy)
                if alpha > atual.a:
                    img.set_pixel(cx, cy, Color(cor_base.r, cor_base.g, cor_base.b, alpha))
    var tex := ImageTexture.create_from_image(img)
    var mat := CanvasItemMaterial.new()
    mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
    mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
    var overlay := Sprite2D.new()
    overlay.name = "LuzNaturalOverlay"
    overlay.texture = tex
    overlay.centered = true
    overlay.position = Vector2(float(mapa.largura), float(mapa.altura)) * Consts.TILE * 0.5
    overlay.scale = Vector2.ONE * float(Consts.TILE)
    overlay.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
    overlay.material = mat
    overlay.light_mask = 0
    overlay.z_index = 1
    add_child(overlay)

class_name CaveView
extends Node2D
## Renderiza a caverna em pixel art e gera os oclusores de luz das paredes.

var mapa: CaveMap


func construir(mapa_ref: CaveMap) -> void:
    mapa = mapa_ref
    for filho in get_children():
        filho.queue_free()

    var chao := Sprite2D.new()
    chao.name = "Chao"
    chao.texture = PixelArt.gerar_chao(mapa)
    chao.centered = true
    chao.scale = Vector2(Consts.TILE, Consts.TILE) / float(Consts.ART_TILE)
    chao.position = Vector2(float(mapa.largura), float(mapa.altura)) * Consts.TILE * 0.5
    chao.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    chao.z_index = 0
    add_child(chao)

    var paredes := Sprite2D.new()
    paredes.name = "Paredes"
    paredes.texture = PixelArt.gerar_paredes(mapa)
    paredes.centered = true
    paredes.scale = Vector2(Consts.TILE, Consts.TILE) / float(Consts.ART_TILE)
    paredes.position = chao.position
    paredes.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    paredes.z_index = 2
    add_child(paredes)

    var portal := Sprite2D.new()
    portal.name = "Portal"
    portal.texture = PixelArt.gerar_portal()
    portal.centered = true
    portal.scale = Vector2(Consts.TILE, Consts.TILE) / float(Consts.ART_TILE)
    portal.position = mapa.celula_para_mundo(mapa.portal)
    portal.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    portal.z_index = 1
    add_child(portal)

    _criar_oclusores()


func _criar_oclusores() -> void:
    var raio_celula := float(Consts.TILE) * 0.5
    for y in mapa.altura:
        for x in mapa.largura:
            var c := Vector2i(x, y)
            var tipo := mapa.get_celula(c)
            if tipo == CaveMap.Celula.CHAO:
                continue
            var occ := LightOccluder2D.new()
            var poly := OccluderPolygon2D.new()
            var centro := mapa.celula_para_mundo(c)
            if tipo == CaveMap.Celula.ESTALAGMITE:
                poly.polygon = _poligono_octogono(centro, raio_celula * 0.62)
            else:
                var m := 1.0
                poly.polygon = PackedVector2Array([
                    centro + Vector2(-raio_celula + m, -raio_celula + m),
                    centro + Vector2(raio_celula - m, -raio_celula + m),
                    centro + Vector2(raio_celula - m, raio_celula - m),
                    centro + Vector2(-raio_celula + m, raio_celula - m),
                ])
            occ.occluder = poly
            add_child(occ)


func _poligono_octogono(centro: Vector2, raio: float) -> PackedVector2Array:
    var pontos := PackedVector2Array()
    for i in 8:
        var ang := float(i) * TAU / 8.0
        pontos.append(centro + Vector2(cos(ang), sin(ang)) * raio)
    return pontos

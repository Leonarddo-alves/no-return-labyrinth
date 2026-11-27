class_name PixelArt
extends RefCounted
## Arte procedural em pixel art: texturas da caverna, personagem, portal, luz.
## Tudo é desenhado em blocos de 16x16 e exibido com escala 2x (nearest).

const C_ROCHA_FUNDO := Color(0.070, 0.068, 0.076)
const C_ROCHA := Color(0.130, 0.126, 0.136)
const C_ROCHA_CLARA := Color(0.235, 0.230, 0.240)
const C_ROCHA_ESCURA := Color(0.040, 0.039, 0.046)

const C_CLOAK_D := Color(0.105, 0.120, 0.145)
const C_CLOAK := Color(0.215, 0.240, 0.290)
const C_CLOAK_L := Color(0.350, 0.385, 0.445)
const C_HOOD_IN := Color(0.030, 0.032, 0.040)
const C_SKIN := Color(0.630, 0.480, 0.355)
const C_EYE := Color(0.900, 0.840, 0.620)
const C_LEATHER := Color(0.395, 0.275, 0.160)
const C_BOOT := Color(0.055, 0.055, 0.065)
const C_FLAME := Color(0.950, 0.520, 0.150)
const C_FLAME_C := Color(1.000, 0.860, 0.470)


static func gerar_chao(mapa: CaveMap) -> ImageTexture:
    var t := Consts.ART_TILE
    var w := mapa.largura * t
    var h := mapa.altura * t
    var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
    for y in mapa.altura:
        for x in mapa.largura:
            _pintar_celula_chao(img, x, y)
    return ImageTexture.create_from_image(img)


static func _pintar_celula_chao(img: Image, cx: int, cy: int) -> void:
    var t := Consts.ART_TILE
    var x0 := cx * t
    var y0 := cy * t
    var n := NoiseUtil.fbm(float(cx) * 0.33, float(cy) * 0.33, 5)
    var r := NoiseUtil.hash01(cx, cy, 11)
    var base := Color(0.124, 0.116, 0.105)
    base = base.lerp(Color(0.094, 0.112, 0.106), clampf((n - 0.45) * 1.8, 0.0, 1.0))
    base = base.lerp(Color(0.146, 0.120, 0.088), clampf((r - 0.74) * 2.4, 0.0, 1.0))
    img.fill_rect(Rect2i(x0, y0, t, t), base)

    # grade tática sutil (1 metro)
    var linha := base.darkened(0.26)
    for i in t:
        img.set_pixel(x0 + i, y0, linha)
        img.set_pixel(x0, y0 + i, linha)

    # umidade: mancha fria em parte das células
    if r < 0.34:
        var ux := x0 + 3 + int(NoiseUtil.hash01(cx, cy, 23) * 9.0)
        var uy := y0 + 3 + int(NoiseUtil.hash01(cx, cy, 29) * 9.0)
        _elipse(img, ux, uy, 2.4, 1.8, Color(0.055, 0.078, 0.080, 1.0))
        _pintar(img, ux - 1, uy - 1, Color(0.145, 0.175, 0.170, 1.0))

    # rachadura
    if r > 0.42 and r < 0.78:
        var px := x0 + 2 + int(NoiseUtil.hash01(cx, cy, 31) * 11.0)
        var py := y0 + 2 + int(NoiseUtil.hash01(cx, cy, 37) * 11.0)
        var passos := 4 + int(NoiseUtil.hash01(cx, cy, 41) * 4.0)
        for i in passos:
            _pintar(img, px, py, Color(0.050, 0.047, 0.050, 1.0))
            var d := NoiseUtil.hash01(cx * 31 + i, cy * 17 + i, 43)
            if d < 0.4:
                px += 1
            elif d < 0.7:
                py += 1
            else:
                px += 1
                py += 1

    # cascalho e brilho úmido
    for i in 6:
        var sx := x0 + 1 + int(NoiseUtil.hash01(cx, cy * 7 + i, 51) * 14.0)
        var sy := y0 + 1 + int(NoiseUtil.hash01(cx * 3 + i, cy, 53) * 14.0)
        var tom := NoiseUtil.hash01(cx + i, cy * 5, 57)
        var cor := Color(0.170, 0.165, 0.155, 1.0)
        if tom > 0.72:
            cor = Color(0.230, 0.222, 0.205, 1.0)
        elif tom < 0.30:
            cor = Color(0.055, 0.052, 0.052, 1.0)
        _pintar(img, sx, sy, cor)


static func gerar_paredes(mapa: CaveMap) -> ImageTexture:
    var t := Consts.ART_TILE
    var w := mapa.largura * t
    var h := mapa.altura * t
    var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    for y in mapa.altura:
        for x in mapa.largura:
            var c := Vector2i(x, y)
            if mapa.get_celula(c) != CaveMap.Celula.ROCHA:
                continue
            if _tem_vizinho_chao(mapa, c):
                _pintar_borda_rocha(img, mapa, x * t, y * t)
            else:
                var tom := C_ROCHA.lerp(C_ROCHA_FUNDO, NoiseUtil.hash01(x, y, 3) * 0.7)
                img.fill_rect(Rect2i(x * t, y * t, t, t), tom)
                for i in 4:
                    var sx := x * t + int(NoiseUtil.hash01(x, y * 9 + i, 61) * 15.0)
                    var sy := y * t + int(NoiseUtil.hash01(x * 5 + i, y, 67) * 15.0)
                    _pintar(img, sx, sy, tom.lightened(0.10))

    for e in mapa.estalagmites:
        _desenhar_estalagmite(img, e)
    return ImageTexture.create_from_image(img)


static func _pintar_borda_rocha(img: Image, mapa: CaveMap, x0: int, y0: int) -> void:
    var t := Consts.ART_TILE
    for py in t:
        for px in t:
            var p := Vector2(float(x0 + px) + 0.5, float(y0 + py) + 0.5) / float(t)
            var r := mapa.valor_rocha_com_ruido(p, mapa.ruido_borda(p))
            if r > 0.0:
                var ruido := NoiseUtil.hash01(x0 + px, y0 + py, 71)
                var cor := C_ROCHA
                if r < 0.10:
                    cor = C_ROCHA_CLARA.lerp(C_ROCHA, ruido * 0.55)
                elif r > 0.45:
                    cor = C_ROCHA_FUNDO.lerp(C_ROCHA_ESCURA, 0.4)
                else:
                    cor = C_ROCHA.lerp(C_ROCHA_FUNDO, clampf((r - 0.10) * 2.2, 0.0, 0.8))
                if ruido > 0.93:
                    cor = cor.lightened(0.12)
                elif ruido < 0.07:
                    cor = cor.darkened(0.30)
                img.set_pixel(x0 + px, y0 + py, Color(cor.r, cor.g, cor.b, 1.0))
            elif r > -0.055:
                # sombra de contato da pedra sobre o chão
                var alfa := clampf((r + 0.055) / 0.055, 0.0, 1.0) * 0.55
                img.set_pixel(x0 + px, y0 + py, Color(0.0, 0.0, 0.0, alfa))


static func _desenhar_estalagmite(img: Image, c: Vector2i) -> void:
    var t := Consts.ART_TILE
    var ox := c.x * t
    var oy := c.y * t
    _elipse(img, ox + 8, oy + 13, 6.4, 2.6, Color(0.035, 0.033, 0.040, 1.0))
    _elipse(img, ox + 8, oy + 12, 5.6, 1.6, Color(0.120, 0.115, 0.125, 1.0))
    _triangulo(img, ox + 3, oy + 8, ox, oy + 14, ox + 6, oy + 14, Color(0.075, 0.072, 0.082, 1.0))
    _triangulo(img, ox + 13, oy + 8, ox + 10, oy + 14, ox + 16, oy + 14, Color(0.065, 0.062, 0.072, 1.0))
    _triangulo(img, ox + 8, oy + 1, ox + 4, oy + 14, ox + 12, oy + 14, Color(0.175, 0.170, 0.185, 1.0))
    _triangulo(img, ox + 8, oy + 2, ox + 5, oy + 14, ox + 10, oy + 14, Color(0.225, 0.220, 0.235, 1.0))
    var brilho := Color(0.320, 0.315, 0.330, 1.0)
    for i in 7:
        _pintar(img, ox + 7, oy + 4 + i, brilho)
    _pintar(img, ox + 6, oy + 6, brilho)
    _pintar(img, ox + 6, oy + 8, brilho)
    for i in 4:
        var sx := ox + 3 + int(NoiseUtil.hash01(c.x, c.y * 3 + i, 83) * 10.0)
        _pintar(img, sx, oy + 14, Color(0.190, 0.185, 0.195, 1.0))


static func gerar_portal() -> ImageTexture:
    var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    _elipse(img, 8, 8, 7.4, 7.0, Color(0.055, 0.075, 0.085, 0.95))
    _elipse(img, 8, 8, 6.2, 5.8, Color(0.020, 0.026, 0.030, 0.95))
    _anel(img, 8, 8, 6.0, Color(0.180, 0.300, 0.330, 0.90))
    _anel(img, 8, 8, 4.6, Color(0.105, 0.180, 0.200, 0.85))
    for i in 8:
        var ang := float(i) * TAU / 8.0 + 0.2
        var rx := 8.0 + cos(ang) * 5.3
        var ry := 8.0 + sin(ang) * 5.0
        _pintar(img, int(rx), int(ry), Color(0.320, 0.470, 0.500, 0.95))
    for i in 4:
        var ang := float(i) * TAU / 4.0 + 0.6
        _pintar(img, int(8.0 + cos(ang) * 2.6), int(8.0 + sin(ang) * 2.6), Color(0.150, 0.240, 0.260, 0.8))
    return ImageTexture.create_from_image(img)


static func gerar_sombra() -> ImageTexture:
    var img := Image.create_empty(16, 8, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    _elipse(img, 8, 4, 6.0, 2.6, Color(0, 0, 0, 0.45))
    return ImageTexture.create_from_image(img)


static func gerar_textura_luz(tamanho := 128) -> ImageTexture:
    var img := Image.create_empty(tamanho, tamanho, false, Image.FORMAT_RGBA8)
    var centro := float(tamanho) * 0.5
    for y in tamanho:
        for x in tamanho:
            var d := Vector2(float(x) + 0.5 - centro, float(y) + 0.5 - centro).length() / centro
            var a := clampf(1.0 - d, 0.0, 1.0)
            a = pow(a, 1.8)
            img.set_pixel(x, y, Color(1, 1, 1, a))
    return ImageTexture.create_from_image(img)


static func gerar_vinheta() -> ImageTexture:
    var w := 320
    var h := 180
    var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
    for y in h:
        for x in w:
            var p := Vector2((float(x) + 0.5) / float(w), (float(y) + 0.5) / float(h))
            var d := Vector2((p.x - 0.5) * 1.15, (p.y - 0.5) * 1.45).length()
            var a := clampf((d - 0.28) / 0.55, 0.0, 1.0)
            a = pow(a, 1.7) * 0.92
            img.set_pixel(x, y, Color(0.0, 0.0, 0.0, a))
    return ImageTexture.create_from_image(img)


static func gerar_fundo_menu(mapa: CaveMap) -> ImageTexture:
    var chao := gerar_chao(mapa).get_image()
    var paredes := gerar_paredes(mapa).get_image()
    chao.blend_rect(paredes, Rect2i(0, 0, paredes.get_width(), paredes.get_height()), Vector2i.ZERO)
    return ImageTexture.create_from_image(chao)


static func gerar_emblema(id: String) -> ImageTexture:
    var img := Image.create_empty(24, 24, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    var metal := Color(0.560, 0.540, 0.490, 1.0)
    var claro := Color(0.780, 0.755, 0.690, 1.0)
    var madeira := Color(0.360, 0.255, 0.150, 1.0)
    var ouro := Color(0.700, 0.560, 0.300, 1.0)
    match id:
        "barbaro":
            _linha(img, 7, 21, 18, 5, madeira)
            _linha(img, 8, 21, 19, 5, madeira.darkened(0.25))
            _triangulo(img, 10, 6, 21, 2, 16, 12, metal)
            _triangulo(img, 11, 5, 20, 2, 16, 10, claro)
            _pintar(img, 15, 4, ouro)
        "guerreiro":
            # broquel atras da guarda
            _elipse(img, 6, 13, 4.2, 4.2, Color(0.360, 0.365, 0.400, 1.0))
            _elipse(img, 6, 13, 2.6, 2.6, Color(0.120, 0.125, 0.155, 1.0))
            _pintar(img, 6, 13, ouro)
            # lamina longa e larga
            _fill(img, 11, 0, 4, 14, metal)
            _fill(img, 12, 0, 1, 13, claro)
            _triangulo(img, 11, 1, 15, 1, 13, 0, claro)
            # guarda fina, cabo e pomo
            _fill(img, 9, 14, 8, 1, ouro)
            _fill(img, 9, 15, 8, 1, ouro.darkened(0.4))
            _fill(img, 12, 15, 2, 5, madeira)
            _fill(img, 11, 20, 4, 2, ouro)
        "ladino":
            # adagas cruzadas
            _linha(img, 8, 18, 17, 5, metal)
            _linha(img, 9, 18, 18, 5, claro)
            _linha(img, 6, 19, 9, 16, ouro)
            _linha(img, 5, 21, 7, 19, madeira)
            _pintar(img, 4, 22, ouro)
            _linha(img, 16, 18, 7, 5, metal)
            _linha(img, 15, 18, 6, 5, claro)
            _linha(img, 18, 19, 15, 16, ouro)
            _linha(img, 19, 21, 17, 19, madeira)
            _pintar(img, 20, 22, ouro)
        "patrulheiro":
            for i in 13:
                var ang := -1.15 + float(i) * 0.19
                _pintar(img, int(10.0 + cos(ang) * 6.0), int(12.0 + sin(ang) * 9.5), madeira)
            _linha(img, 13, 3, 13, 21, Color(0.520, 0.480, 0.390, 0.9))
            _linha(img, 7, 12, 20, 12, metal)
            _triangulo(img, 20, 12, 16, 10, 16, 14, claro)
        "mago":
            _linha(img, 9, 23, 15, 3, madeira)
            _elipse(img, 16, 5, 3.2, 3.2, ouro)
            _elipse(img, 16, 5, 1.7, 1.7, Color(0.900, 0.820, 0.560, 1.0))
            _pintar(img, 14, 3, Color(0.950, 0.900, 0.700, 1.0))
            _pintar(img, 21, 9, ouro)
            _pintar(img, 20, 11, Color(0.560, 0.460, 0.260, 1.0))
        "sacerdote":
            _anel(img, 12, 8, 5.2, ouro)
            _fill(img, 11, 2, 2, 19, ouro)
            _fill(img, 6, 8, 13, 2, ouro)
            _fill(img, 11, 2, 1, 18, Color(0.860, 0.740, 0.450, 1.0))
            _elipse(img, 12, 8, 2.2, 2.2, Color(0.940, 0.880, 0.640, 1.0))
        _:
            _fill(img, 11, 3, 2, 18, metal)
    return ImageTexture.create_from_image(img)


static func gerar_frames_jogador() -> SpriteFrames:
    var frames := SpriteFrames.new()
    frames.remove_animation("default")
    var direcoes := {
        "baixo": Vector2i.DOWN,
        "cima": Vector2i.UP,
        "esquerda": Vector2i.LEFT,
        "direita": Vector2i.RIGHT,
    }
    for nome in direcoes:
        var dir: Vector2i = direcoes[nome]
        var parado := _imagem_jogador(dir, 0)
        var passo_a := _imagem_jogador(dir, 1)
        var passo_b := _imagem_jogador(dir, 2)
        frames.add_animation("parado_" + nome)
        frames.add_frame("parado_" + nome, ImageTexture.create_from_image(parado))
        frames.set_animation_speed("parado_" + nome, 1.0)
        frames.add_animation("andar_" + nome)
        frames.add_frame("andar_" + nome, ImageTexture.create_from_image(passo_a))
        frames.add_frame("andar_" + nome, ImageTexture.create_from_image(passo_b))
        frames.set_animation_speed("andar_" + nome, 8.0)
        frames.set_animation_loop("andar_" + nome, true)
    return frames


static func _imagem_jogador(dir: Vector2i, quadro: int) -> Image:
    var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    if dir == Vector2i.DOWN:
        _jogador_frente(img, quadro)
    elif dir == Vector2i.UP:
        _jogador_costas(img, quadro)
    else:
        _jogador_lado(img, quadro)
        if dir == Vector2i.LEFT:
            img.flip_x()
    return img


static func _jogador_frente(img: Image, quadro: int) -> void:
    _fill(img, 6, 2, 4, 1, C_CLOAK_L)
    _fill(img, 5, 3, 6, 2, C_CLOAK)
    _fill(img, 5, 5, 6, 3, C_HOOD_IN)
    _fill(img, 6, 6, 4, 1, C_SKIN)
    _pintar(img, 6, 6, C_EYE)
    _pintar(img, 9, 6, C_EYE)
    _fill(img, 4, 7, 8, 1, C_CLOAK_L)
    _fill(img, 4, 8, 8, 5, C_CLOAK)
    _fill(img, 4, 8, 1, 4, C_CLOAK_D)
    _fill(img, 11, 8, 1, 4, C_CLOAK_D)
    _fill(img, 5, 12, 6, 1, C_LEATHER)
    _pintar(img, 8, 12, C_CLOAK_L)
    if quadro == 0:
        _fill(img, 5, 13, 2, 2, C_CLOAK_D)
        _fill(img, 9, 13, 2, 2, C_CLOAK_D)
        _fill(img, 4, 15, 3, 1, C_BOOT)
        _fill(img, 9, 15, 3, 1, C_BOOT)
    elif quadro == 1:
        _fill(img, 4, 13, 2, 2, C_CLOAK_D)
        _fill(img, 10, 13, 2, 2, C_CLOAK_D)
        _fill(img, 3, 15, 3, 1, C_BOOT)
        _fill(img, 10, 15, 3, 1, C_BOOT)
    else:
        _fill(img, 6, 13, 2, 2, C_CLOAK_D)
        _fill(img, 8, 13, 2, 2, C_CLOAK_D)
        _fill(img, 6, 15, 3, 1, C_BOOT)
        _fill(img, 8, 15, 3, 1, C_BOOT)
    _tocha(img, 0, 7, quadro)


static func _jogador_costas(img: Image, quadro: int) -> void:
    _fill(img, 6, 2, 4, 1, C_CLOAK_L)
    _fill(img, 5, 3, 6, 3, C_CLOAK)
    _fill(img, 5, 6, 6, 2, C_CLOAK_D)
    _fill(img, 4, 7, 8, 1, C_CLOAK_L)
    _fill(img, 4, 8, 8, 5, C_CLOAK)
    _fill(img, 7, 8, 2, 4, C_CLOAK_L)
    _fill(img, 4, 8, 1, 4, C_CLOAK_D)
    _fill(img, 11, 8, 1, 4, C_CLOAK_D)
    _fill(img, 5, 12, 6, 1, C_LEATHER)
    if quadro == 0:
        _fill(img, 5, 13, 2, 2, C_CLOAK_D)
        _fill(img, 9, 13, 2, 2, C_CLOAK_D)
        _fill(img, 4, 15, 3, 1, C_BOOT)
        _fill(img, 9, 15, 3, 1, C_BOOT)
    elif quadro == 1:
        _fill(img, 4, 13, 2, 2, C_CLOAK_D)
        _fill(img, 10, 13, 2, 2, C_CLOAK_D)
        _fill(img, 3, 15, 3, 1, C_BOOT)
        _fill(img, 10, 15, 3, 1, C_BOOT)
    else:
        _fill(img, 6, 13, 2, 2, C_CLOAK_D)
        _fill(img, 8, 13, 2, 2, C_CLOAK_D)
        _fill(img, 6, 15, 3, 1, C_BOOT)
        _fill(img, 8, 15, 3, 1, C_BOOT)
    _tocha(img, 0, 7, quadro)


static func _jogador_lado(img: Image, quadro: int) -> void:
    _fill(img, 5, 2, 5, 1, C_CLOAK_L)
    _fill(img, 4, 3, 6, 2, C_CLOAK)
    _fill(img, 4, 5, 5, 3, C_CLOAK)
    _fill(img, 8, 5, 3, 2, C_HOOD_IN)
    _fill(img, 9, 6, 2, 1, C_SKIN)
    _pintar(img, 10, 6, C_EYE)
    _fill(img, 4, 7, 8, 1, C_CLOAK_L)
    _fill(img, 4, 8, 7, 5, C_CLOAK)
    _fill(img, 6, 8, 2, 4, C_CLOAK_L)
    _fill(img, 4, 8, 1, 4, C_CLOAK_D)
    _fill(img, 5, 12, 5, 1, C_LEATHER)
    if quadro == 0:
        _fill(img, 5, 13, 2, 2, C_CLOAK_D)
        _fill(img, 8, 13, 2, 2, C_CLOAK_D)
        _fill(img, 4, 15, 3, 1, C_BOOT)
        _fill(img, 8, 15, 3, 1, C_BOOT)
    elif quadro == 1:
        _fill(img, 4, 13, 2, 2, C_CLOAK_D)
        _fill(img, 9, 13, 2, 2, C_CLOAK_D)
        _fill(img, 3, 15, 3, 1, C_BOOT)
        _fill(img, 9, 15, 3, 1, C_BOOT)
    else:
        _fill(img, 6, 13, 2, 2, C_CLOAK_D)
        _fill(img, 8, 13, 2, 1, C_CLOAK_D)
        _fill(img, 6, 15, 3, 1, C_BOOT)
        _fill(img, 9, 15, 3, 1, C_BOOT)
    _tocha(img, 11, 8, quadro)


static func _tocha(img: Image, x: int, y: int, quadro: int) -> void:
    var tremor := 1 if quadro == 1 else 0
    _fill(img, x + 1, y + 2, 1, 5, C_LEATHER)
    _pintar(img, x + 1, y + 2, Color(0.240, 0.155, 0.080, 1.0))
    _elipse(img, x + 1, y, 1.6, 2.0 + float(tremor) * 0.3, C_FLAME)
    _pintar(img, x + 1, y - 1, C_FLAME_C)
    _pintar(img, x + 1, y, C_FLAME_C)
    _pintar(img, x + 2, y + 1, Color(0.850, 0.330, 0.090, 1.0))


static func _tem_vizinho_chao(mapa: CaveMap, c: Vector2i) -> bool:
    for dy in range(-1, 2):
        for dx in range(-1, 2):
            if dx == 0 and dy == 0:
                continue
            if mapa.get_celula(c + Vector2i(dx, dy)) == CaveMap.Celula.CHAO:
                return true
    return false


static func _fill(img: Image, x: int, y: int, w: int, h: int, cor: Color) -> void:
    for py in range(y, y + h):
        for px in range(x, x + w):
            _pintar(img, px, py, cor)


static func _linha(img: Image, x0: int, y0: int, x1: int, y1: int, cor: Color) -> void:
    var dx := absi(x1 - x0)
    var dy := absi(y1 - y0)
    var passos := maxi(dx, dy)
    if passos == 0:
        _pintar(img, x0, y0, cor)
        return
    for i in passos + 1:
        var t := float(i) / float(passos)
        _pintar(img, int(round(lerpf(float(x0), float(x1), t))), int(round(lerpf(float(y0), float(y1), t))), cor)


static func _pintar(img: Image, x: int, y: int, cor: Color) -> void:
    if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
        return
    img.set_pixel(x, y, cor)


static func _elipse(img: Image, cx: int, cy: int, rx: float, ry: float, cor: Color) -> void:
    var x0 := int(floor(float(cx) - rx))
    var x1 := int(ceil(float(cx) + rx))
    var y0 := int(floor(float(cy) - ry))
    var y1 := int(ceil(float(cy) + ry))
    for py in range(y0, y1 + 1):
        for px in range(x0, x1 + 1):
            var dx := (float(px) - float(cx)) / rx
            var dy := (float(py) - float(cy)) / ry
            if dx * dx + dy * dy <= 1.0:
                _pintar(img, px, py, cor)


static func _anel(img: Image, cx: int, cy: int, raio: float, cor: Color) -> void:
    var passos := 64
    for i in passos:
        var ang := float(i) * TAU / float(passos)
        _pintar(img, int(round(float(cx) + cos(ang) * raio)), int(round(float(cy) + sin(ang) * raio)), cor)


static func _triangulo(img: Image, ax: int, ay: int, bx: int, by: int, cx: int, cy: int, cor: Color) -> void:
    var minx := mini(ax, mini(bx, cx))
    var maxx := maxi(ax, maxi(bx, cx))
    var miny := mini(ay, mini(by, cy))
    var maxy := maxi(ay, maxi(by, cy))
    var area := float((bx - ax) * (cy - ay) - (cx - ax) * (by - ay))
    if absf(area) < 0.0001:
        return
    for py in range(miny, maxy + 1):
        for px in range(minx, maxx + 1):
            var d1 := float((px - bx) * (ay - by) - (ax - bx) * (py - by))
            var d2 := float((px - cx) * (by - cy) - (bx - cx) * (py - cy))
            var d3 := float((px - ax) * (cy - ay) - (cx - ax) * (py - ay))
            var tem_neg := d1 < 0.0 or d2 < 0.0 or d3 < 0.0
            var tem_pos := d1 > 0.0 or d2 > 0.0 or d3 > 0.0
            if not (tem_neg and tem_pos):
                _pintar(img, px, py, cor)

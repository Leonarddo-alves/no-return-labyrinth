class_name CaveArt
extends RefCounted
## Arte procedural da caverna grande (90x90): chão em tiles variados, paredes com
## bordas orgânicas, portais, fenda oculta, giz e partículas.

const C_ROCHA_FUNDO := Color(0.070, 0.068, 0.076)
const C_ROCHA := Color(0.130, 0.126, 0.136)
const C_ROCHA_CLARA := Color(0.235, 0.230, 0.240)
const C_ROCHA_ESCURA := Color(0.040, 0.039, 0.046)

static var _variantes_chao: Array = []
static var _variantes_rocha: Array = []


static func gerar_chao(mapa: Caverna) -> ImageTexture:
    var t := Consts.ART_TILE
    var img := Image.create_empty(mapa.largura * t, mapa.altura * t, false, Image.FORMAT_RGBA8)
    img.fill(Color(0.020, 0.019, 0.022, 1.0))
    var variantes := _obter_variantes_chao()
    for y in mapa.altura:
        for x in mapa.largura:
            var tipo := mapa.get_celula(Vector2i(x, y))
            if tipo == Caverna.Celula.ROCHA:
                continue
            var v := int(NoiseUtil.hash01(x, y, 211) * float(variantes.size())) % variantes.size()
            img.blit_rect(variantes[v], Rect2i(0, 0, t, t), Vector2i(x * t, y * t))
    return ImageTexture.create_from_image(img)


static func _obter_variantes_chao() -> Array:
    if not _variantes_chao.is_empty():
        return _variantes_chao
    for i in 28:
        _variantes_chao.append(_criar_variante_chao(i))
    return _variantes_chao


static func _criar_variante_chao(variante: int) -> Image:
    var t := Consts.ART_TILE
    var img := Image.create_empty(t, t, false, Image.FORMAT_RGBA8)
    var n := NoiseUtil.fbm(float(variante) * 1.37, float(variante) * 0.71, 5)
    var r := NoiseUtil.hash01(variante * 7 + 3, variante * 13 + 5, 11)
    var base := Color(0.124, 0.116, 0.105)
    base = base.lerp(Color(0.094, 0.112, 0.106), clampf((n - 0.45) * 1.8, 0.0, 1.0))
    base = base.lerp(Color(0.146, 0.120, 0.088), clampf((r - 0.74) * 2.4, 0.0, 1.0))
    img.fill_rect(Rect2i(0, 0, t, t), base)

    var linha := base.darkened(0.26)
    for i in t:
        img.set_pixel(i, 0, linha)
        img.set_pixel(0, i, linha)

    if r < 0.34:
        var ux := 3 + int(NoiseUtil.hash01(variante, 23, 23) * 9.0)
        var uy := 3 + int(NoiseUtil.hash01(variante, 29, 29) * 9.0)
        PixelArt._elipse(img, ux, uy, 2.4, 1.8, Color(0.055, 0.078, 0.080, 1.0))
        PixelArt._pintar(img, ux - 1, uy - 1, Color(0.145, 0.175, 0.170, 1.0))

    if r > 0.42 and r < 0.78:
        var px := 2 + int(NoiseUtil.hash01(variante, 31, 31) * 11.0)
        var py := 2 + int(NoiseUtil.hash01(variante, 37, 37) * 11.0)
        for i in 6:
            PixelArt._pintar(img, px, py, Color(0.050, 0.047, 0.050, 1.0))
            var d := NoiseUtil.hash01(variante * 31 + i, i, 43)
            if d < 0.4:
                px += 1
            elif d < 0.7:
                py += 1
            else:
                px += 1
                py += 1

    for i in 6:
        var sx := 1 + int(NoiseUtil.hash01(variante, i, 51) * 14.0)
        var sy := 1 + int(NoiseUtil.hash01(i, variante, 53) * 14.0)
        var tom := NoiseUtil.hash01(variante + i, i * 5, 57)
        var cor := Color(0.170, 0.165, 0.155, 1.0)
        if tom > 0.72:
            cor = Color(0.230, 0.222, 0.205, 1.0)
        elif tom < 0.30:
            cor = Color(0.055, 0.052, 0.052, 1.0)
        PixelArt._pintar(img, sx, sy, cor)
    return img


static func gerar_paredes(mapa: Caverna) -> ImageTexture:
    var t := Consts.ART_TILE
    var img := Image.create_empty(mapa.largura * t, mapa.altura * t, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    var interior := _obter_variantes_rocha()
    for y in mapa.altura:
        for x in mapa.largura:
            var c := Vector2i(x, y)
            if mapa.get_celula(c) != Caverna.Celula.ROCHA:
                continue
            if _tem_vizinho_aberto(mapa, c):
                _pintar_borda(img, mapa, x * t, y * t)
            else:
                var v := int(NoiseUtil.hash01(x, y, 223) * float(interior.size())) % interior.size()
                img.blit_rect(interior[v], Rect2i(0, 0, t, t), Vector2i(x * t, y * t))
                for i in 4:
                    var sx := x * t + int(NoiseUtil.hash01(x, y * 9 + i, 61) * 15.0)
                    var sy := y * t + int(NoiseUtil.hash01(x * 5 + i, y, 67) * 15.0)
                    PixelArt._pintar(img, sx, sy, C_ROCHA.lightened(0.10))
    for e in mapa.estalagmites:
        PixelArt._desenhar_estalagmite(img, e)
    return ImageTexture.create_from_image(img)


static func _obter_variantes_rocha() -> Array:
    if not _variantes_rocha.is_empty():
        return _variantes_rocha
    for i in 10:
        var t := Consts.ART_TILE
        var img := Image.create_empty(t, t, false, Image.FORMAT_RGBA8)
        var tom := C_ROCHA.lerp(C_ROCHA_FUNDO, NoiseUtil.hash01(i, i * 3, 3) * 0.7)
        img.fill_rect(Rect2i(0, 0, t, t), tom)
        for k in 6:
            var sx := int(NoiseUtil.hash01(i, k * 9 + 2, 61) * 15.0)
            var sy := int(NoiseUtil.hash01(i * 5 + k, i, 67) * 15.0)
            PixelArt._pintar(img, sx, sy, tom.lightened(0.10))
        _variantes_rocha.append(img)
    return _variantes_rocha


static func _tem_vizinho_aberto(mapa: Caverna, c: Vector2i) -> bool:
    for dy in range(-1, 2):
        for dx in range(-1, 2):
            if dx == 0 and dy == 0:
                continue
            if mapa.get_celula(c + Vector2i(dx, dy)) != Caverna.Celula.ROCHA:
                return true
    return false


static func _pintar_borda(img: Image, mapa: Caverna, x0: int, y0: int) -> void:
    var t := Consts.ART_TILE
    var passo := 4
    var grade: Array[float] = []
    grade.resize(25)
    for gy in 5:
        for gx in 5:
            var p := Vector2(float(x0 + gx * passo) + 0.5, float(y0 + gy * passo) + 0.5) / float(t)
            grade[gy * 5 + gx] = mapa.valor_rocha(p) + mapa.ruido_borda(p)
    for py in t:
        var fy := float(py) / float(passo)
        var iy := mini(int(fy), 3)
        var ty := fy - float(iy)
        for px in t:
            var fx := float(px) / float(passo)
            var ix := mini(int(fx), 3)
            var tx := fx - float(ix)
            var r00: float = grade[iy * 5 + ix]
            var r10: float = grade[iy * 5 + ix + 1]
            var r01: float = grade[(iy + 1) * 5 + ix]
            var r11: float = grade[(iy + 1) * 5 + ix + 1]
            var r := lerpf(lerpf(r00, r10, tx), lerpf(r01, r11, tx), ty)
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
                var alfa := clampf((r + 0.055) / 0.055, 0.0, 1.0) * 0.55
                img.set_pixel(x0 + px, y0 + py, Color(0.0, 0.0, 0.0, alfa))


# ---------------------------------------------------------------- portais

static func gerar_portal_azul() -> ImageTexture:
    return _gerar_portal(Color(0.300, 0.620, 1.000), Color(0.060, 0.150, 0.320), Color(0.640, 0.850, 1.000))


static func gerar_portal_vermelho() -> ImageTexture:
    return _gerar_portal(Color(0.920, 0.250, 0.220), Color(0.280, 0.040, 0.050), Color(1.000, 0.560, 0.460))


static func _gerar_portal(cor_anel: Color, cor_nucleo: Color, cor_brilho: Color) -> ImageTexture:
    var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    PixelArt._elipse(img, 8, 8, 7.4, 7.0, Color(cor_anel.r, cor_anel.g, cor_anel.b, 0.16))
    PixelArt._elipse(img, 8, 8, 6.6, 6.2, Color(cor_anel.r, cor_anel.g, cor_anel.b, 0.24))
    PixelArt._elipse(img, 8, 8, 5.6, 5.3, cor_nucleo)
    PixelArt._anel(img, 8, 8, 6.0, Color(cor_anel.r, cor_anel.g, cor_anel.b, 0.95))
    PixelArt._anel(img, 8, 8, 4.4, Color(cor_anel.r, cor_anel.g, cor_anel.b, 0.55))
    for i in 8:
        var ang := float(i) * TAU / 8.0 + 0.2
        var rx := 8.0 + cos(ang) * 5.3
        var ry := 8.0 + sin(ang) * 5.0
        PixelArt._pintar(img, int(rx), int(ry), _cor_alpha(cor_brilho, 0.95))
    for i in 5:
        var ang := float(i) * TAU / 5.0 + 0.9
        PixelArt._pintar(img, int(8.0 + cos(ang) * 2.7), int(8.0 + sin(ang) * 2.7), cor_brilho)
    return ImageTexture.create_from_image(img)


static func _cor_alpha(cor: Color, alfa: float) -> Color:
    return Color(cor.r, cor.g, cor.b, alfa)


static func gerar_fenda() -> ImageTexture:
    var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    var ouro := Color(0.960, 0.790, 0.360, 1.0)
    var roxo := Color(0.560, 0.300, 0.900, 1.0)
    PixelArt._elipse(img, 8, 8, 5.4, 6.6, Color(0.260, 0.080, 0.320, 0.35))
    PixelArt._elipse(img, 8, 8, 3.4, 5.6, Color(0.110, 0.030, 0.160, 0.86))
    var xs := [8, 7, 9, 8, 7, 9, 8, 7, 8, 9, 8]
    var ys := [1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 12]
    for i in xs.size():
        PixelArt._pintar(img, int(xs[i]), int(ys[i]), ouro)
        PixelArt._pintar(img, int(xs[i]) - 1, int(ys[i]), roxo)
    for i in 4:
        PixelArt._pintar(img, 5 + i, 4 + i * 2, Color(ouro.r, ouro.g, ouro.b, 0.35))
        PixelArt._pintar(img, 11 - i, 5 + i * 2, Color(roxo.r, roxo.g, roxo.b, 0.35))
    return ImageTexture.create_from_image(img)


static func gerar_particula(cor: Color) -> ImageTexture:
    var img := Image.create_empty(4, 4, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    PixelArt._pintar(img, 1, 1, cor)
    PixelArt._pintar(img, 2, 1, Color(cor.r, cor.g, cor.b, 0.65))
    PixelArt._pintar(img, 1, 2, Color(cor.r, cor.g, cor.b, 0.65))
    PixelArt._pintar(img, 2, 2, Color(cor.r, cor.g, cor.b, 0.35))
    return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------- giz

static func gerar_giz(tipo: int) -> ImageTexture:
    var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    var branco := Color(0.930, 0.925, 0.900, 0.92)
    match tipo:
        0:
            _traco_giz(img, 4, 4, 11, 11, branco)
            _traco_giz(img, 11, 4, 4, 11, branco)
        1:
            PixelArt._elipse(img, 8, 8, 2.6, 2.6, branco)
            PixelArt._pintar(img, 8, 4, Color(branco.r, branco.g, branco.b, 0.55))
            PixelArt._pintar(img, 8, 12, Color(branco.r, branco.g, branco.b, 0.55))
        _:
            PixelArt._anel(img, 8, 8, 4.6, branco)
            PixelArt._anel(img, 8, 8, 4.0, Color(branco.r, branco.g, branco.b, 0.45))
    for i in 5:
        var sx := 3 + int(NoiseUtil.hash01(tipo, i, 91) * 10.0)
        var sy := 3 + int(NoiseUtil.hash01(i, tipo, 93) * 10.0)
        if NoiseUtil.hash01(sx, sy, 95) > 0.7:
            PixelArt._pintar(img, sx, sy, Color(branco.r, branco.g, branco.b, 0.35))
    return ImageTexture.create_from_image(img)


static func _traco_giz(img: Image, x0: int, y0: int, x1: int, y1: int, cor: Color) -> void:
    PixelArt._linha(img, x0, y0, x1, y1, cor)
    PixelArt._linha(img, x0, y0 + 1, x1, y1 + 1, Color(cor.r, cor.g, cor.b, 0.45))

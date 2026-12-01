class_name CerberoArt
extends RefCounted
## Pixel art do Cérberus da Caverna (Chefe do Andar 1): sprites 112x112 frente e costas
## em Nearest, com fallback procedural preservado.

const CAMINHO_FRENTE := "res://sprites/enemies/map_1/cerberus_boss.png"
const CAMINHO_COSTAS := "res://sprites/enemies/map_1/cerberus_boss_back.png"

const C_PELO := Color(0.170, 0.140, 0.150)
const C_PELO_CLARO := Color(0.270, 0.215, 0.205)
const C_PATA := Color(0.110, 0.095, 0.100)
const C_RUBRA := Color(0.620, 0.220, 0.190)
const C_PUTRIDA := Color(0.380, 0.520, 0.280)
const C_SOMBRIA := Color(0.320, 0.260, 0.480)
const C_OLHO := Color(1.000, 0.760, 0.240)
const C_DENTE := Color(0.900, 0.880, 0.790)
const C_OSSO := Color(0.620, 0.580, 0.500)

static var _cache_frente: Texture2D = null
static var _cache_costas: Texture2D = null
static var _cache_sheet_frente: Texture2D = null
static var _cache_sheet_costas: Texture2D = null


static func _carregar_imagem(caminho: String) -> Image:
    var img: Image = null
    if ResourceLoader.exists(caminho):
        var res := ResourceLoader.load(caminho)
        if res is Texture2D:
            img = (res as Texture2D).get_image()
    if img == null or img.is_empty():
        var abs_p := ProjectSettings.globalize_path(caminho)
        if FileAccess.file_exists(abs_p):
            img = Image.load_from_file(abs_p)
    if img == null or img.is_empty():
        return null
    if img.is_compressed():
        img.decompress()
    if img.get_format() != Image.FORMAT_RGBA8:
        img.convert(Image.FORMAT_RGBA8)
    return img


static func _primeiro_quadro(img: Image) -> ImageTexture:
    var w := img.get_width()
    var h := img.get_height()
    if h > 0 and w >= h * 2 and (w % h == 0):
        var sub := Image.create_empty(h, h, false, Image.FORMAT_RGBA8)
        sub.blit_rect(img, Rect2i(0, 0, h, h), Vector2i.ZERO)
        return ImageTexture.create_from_image(sub)
    return ImageTexture.create_from_image(img)


static func flip_h_para_direcao(dir_x: int) -> bool:
    return dir_x < 0


static func gerar_sheet() -> Texture2D:
    if _cache_sheet_frente != null:
        return _cache_sheet_frente
    var img := _carregar_imagem(CAMINHO_FRENTE)
    if img != null:
        _cache_sheet_frente = ImageTexture.create_from_image(img)
        return _cache_sheet_frente
    _cache_sheet_frente = _gerar_procedural()
    return _cache_sheet_frente


static func gerar_sheet_costas() -> Texture2D:
    if _cache_sheet_costas != null:
        return _cache_sheet_costas
    var img := _carregar_imagem(CAMINHO_COSTAS)
    if img != null:
        _cache_sheet_costas = ImageTexture.create_from_image(img)
        return _cache_sheet_costas
    return gerar_sheet()


static func gerar() -> Texture2D:
    if _cache_frente != null:
        return _cache_frente
    var img := _carregar_imagem(CAMINHO_FRENTE)
    if img != null:
        _cache_frente = _primeiro_quadro(img)
        return _cache_frente
    _cache_frente = _gerar_procedural()
    return _cache_frente


static func gerar_costas() -> Texture2D:
    if _cache_costas != null:
        return _cache_costas
    var img := _carregar_imagem(CAMINHO_COSTAS)
    if img != null:
        _cache_costas = _primeiro_quadro(img)
        return _cache_costas
    return gerar()


static func _gerar_procedural() -> ImageTexture:
    var img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    _rect(img, 7, 16, 18, 9, C_PELO)
    _rect(img, 8, 18, 16, 3, C_PELO_CLARO)
    _rect(img, 6, 14, 5, 6, C_PELO)
    _rect(img, 21, 14, 5, 6, C_PELO)
    for x in [8, 12, 18, 22]:
        _rect(img, x, 24, 2, 4, C_PATA)
        _p(img, x - 1, 27, C_PATA)
        _p(img, x + 2, 27, C_PATA)
    _linha(img, 24, 17, 29, 13, C_PELO)
    _p(img, 29, 12, C_PELO_CLARO)
    _cabeca(img, 5, 6, C_RUBRA)
    _cabeca(img, 14, 3, C_PUTRIDA)
    _cabeca(img, 23, 6, C_SOMBRIA)
    _rect(img, 6, 13, 3, 2, C_RUBRA.darkened(0.2))
    _rect(img, 15, 10, 3, 2, C_PUTRIDA.darkened(0.2))
    _rect(img, 24, 13, 3, 2, C_SOMBRIA.darkened(0.2))
    return ImageTexture.create_from_image(img)


static func _cabeca(img: Image, x: int, y: int, cor: Color) -> void:
    _rect(img, x, y + 2, 2, 2, C_PELO)
    _rect(img, x + 1, y, 7, 6, cor)
    _rect(img, x + 1, y + 5, 7, 2, cor.darkened(0.25))
    _p(img, x + 2, y + 2, C_OLHO)
    _p(img, x + 6, y + 2, C_OLHO)
    _p(img, x + 3, y + 4, C_OSSO)
    _p(img, x + 6, y + 4, C_OSSO)
    _p(img, x + 4, y + 6, C_DENTE)
    _p(img, x + 5, y + 6, C_DENTE)
    _p(img, x, y - 1, cor.darkened(0.3))
    _p(img, x + 8, y - 1, cor.darkened(0.3))


static func _p(img: Image, x: int, y: int, cor: Color) -> void:
    if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
        return
    img.set_pixel(x, y, cor)


static func _rect(img: Image, x: int, y: int, w: int, h: int, cor: Color) -> void:
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            _p(img, xx, yy, cor)


static func _linha(img: Image, x0: int, y0: int, x1: int, y1: int, cor: Color) -> void:
    var dx := absi(x1 - x0)
    var dy := absi(y1 - y0)
    var sx := 1 if x0 < x1 else -1
    var sy := 1 if y0 < y1 else -1
    var erro := dx - dy
    var x := x0
    var y := y0
    while true:
        _p(img, x, y, cor)
        if x == x1 and y == y1:
            break
        var e2 := 2 * erro
        if e2 > -dy:
            erro -= dy
            x += sx
        if e2 < dx:
            erro += dx
            y += sy
class_name GoblinArt
extends RefCounted
## Pixel art da Familia Goblin: sprites PNG transparentes (frente e costas) com filtro Nearest
## e fallback procedural + armadilha.

const CAMINHOS_FRENTE := {
    "comum": "res://sprites/enemies/map_1/goblin_common.png",
    "arqueiro": "res://sprites/enemies/map_1/goblin_archer.png",
    "cacador": "res://sprites/enemies/map_1/goblin_hunter.png",
    "xama": "res://sprites/enemies/map_1/goblin_shaman.png",
    "hobgoblin": "res://sprites/enemies/map_1/hobgoblin_legendary.png",
}

const CAMINHOS_COSTAS := {
    "comum": "res://sprites/enemies/map_1/goblin_common_back.png",
    "arqueiro": "res://sprites/enemies/map_1/goblin_archer_back.png",
    "cacador": "res://sprites/enemies/map_1/goblin_hunter_back.png",
    "xama": "res://sprites/enemies/map_1/goblin_shaman_back.png",
    "hobgoblin": "res://sprites/enemies/map_1/hobgoblin_legendary_back.png",
}

## true = arte frontal original olha/aponta para a esquerda; false = para a direita.
const OLHA_ESQUERDA_PADRAO := {
    "comum": false,
    "arqueiro": false,
    "cacador": false,
    "xama": false,
    "hobgoblin": false,
}

static var _cache_frente: Dictionary = {}
static var _cache_costas: Dictionary = {}
static var _cache_sheet_frente: Dictionary = {}
static var _cache_sheet_costas: Dictionary = {}

const C_PELE := Color(0.380, 0.520, 0.300)
const C_PELE_ESCURA := Color(0.235, 0.335, 0.190)
const C_OLHO := Color(0.960, 0.820, 0.330)
const C_DENTE := Color(0.900, 0.880, 0.800)
const C_BOTA := Color(0.090, 0.085, 0.080)
const C_COURO := Color(0.330, 0.240, 0.150)
const C_COURO_CLARO := Color(0.470, 0.350, 0.210)
const C_ACO := Color(0.660, 0.660, 0.690)
const C_ACO_ESCURO := Color(0.350, 0.350, 0.390)
const C_ROXO := Color(0.330, 0.230, 0.430)
const C_ROXO_CLARO := Color(0.560, 0.400, 0.700)
const C_FERRO := Color(0.420, 0.240, 0.200)
const C_SANGUE := Color(0.420, 0.120, 0.110)


static func normalizar_variante(variante: String) -> String:
    var v := variante.to_lower()
    if CAMINHOS_FRENTE.has(v):
        return v
    return "comum"


static func flip_h_para_direcao(variante: String, dir_x: int) -> bool:
    var v := normalizar_variante(variante)
    var olha_esq := bool(OLHA_ESQUERDA_PADRAO.get(v, true))
    if dir_x < 0:
        return not olha_esq
    if dir_x > 0:
        return olha_esq
    return false


static func _carregar_imagem(caminho: String) -> Image:
    var img: Image = null
    if ResourceLoader.exists(caminho):
        var res := ResourceLoader.load(caminho)
        if res is Texture2D:
            var t_img := (res as Texture2D).get_image()
            if t_img != null and not t_img.is_empty():
                img = t_img
    if img == null:
        var abs_path := ProjectSettings.globalize_path(caminho)
        if FileAccess.file_exists(abs_path):
            var loaded := Image.load_from_file(abs_path)
            if loaded != null and not loaded.is_empty():
                img = loaded
    if img == null:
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


static func gerar_sheet(variante: String) -> ImageTexture:
    var v := normalizar_variante(variante)
    if _cache_sheet_frente.has(v):
        return _cache_sheet_frente[v] as ImageTexture
    var img := _carregar_imagem(String(CAMINHOS_FRENTE[v]))
    if img != null:
        var tex := ImageTexture.create_from_image(img)
        _cache_sheet_frente[v] = tex
        return tex
    return _gerar_procedural(v)


static func gerar_sheet_costas(variante: String) -> ImageTexture:
    var v := normalizar_variante(variante)
    if _cache_sheet_costas.has(v):
        return _cache_sheet_costas[v] as ImageTexture
    var img := _carregar_imagem(String(CAMINHOS_COSTAS[v]))
    if img != null:
        var tex := ImageTexture.create_from_image(img)
        _cache_sheet_costas[v] = tex
        return tex
    return gerar_sheet(v)


static func gerar(variante: String) -> ImageTexture:
    var v := normalizar_variante(variante)
    if _cache_frente.has(v):
        return _cache_frente[v] as ImageTexture
    var img := _carregar_imagem(String(CAMINHOS_FRENTE[v]))
    if img != null:
        var tex := _primeiro_quadro(img)
        _cache_frente[v] = tex
        return tex
    return _gerar_procedural(v)


static func gerar_costas(variante: String) -> ImageTexture:
    var v := normalizar_variante(variante)
    if _cache_costas.has(v):
        return _cache_costas[v] as ImageTexture
    var img := _carregar_imagem(String(CAMINHOS_COSTAS[v]))
    if img != null:
        var tex := _primeiro_quadro(img)
        _cache_costas[v] = tex
        return tex
    return gerar(v)


static func _gerar_procedural(variante: String) -> ImageTexture:
    var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    match variante:
        "arqueiro":
            _corpo_base(img, C_COURO_CLARO)
            _arqueiro(img)
        "cacador":
            _corpo_base(img, C_COURO)
            _cacador(img)
        "xama":
            _corpo_base(img, C_ROXO)
            _xama(img)
        "hobgoblin":
            _corpo_base(img, C_FERRO)
            _hobgoblin(img)
        _:
            _corpo_base(img, C_COURO)
            _comum(img)
    return ImageTexture.create_from_image(img)


static var _cache_armadilha: Texture2D = null

static func gerar_armadilha() -> Texture2D:
    if _cache_armadilha != null:
        return _cache_armadilha
    const CAMINHO_ARM := "res://sprites/environment/pois/pox i_armadilha_urso.png"
    if ResourceLoader.exists(CAMINHO_ARM):
        var loaded := ResourceLoader.load(CAMINHO_ARM)
        if loaded is Texture2D:
            _cache_armadilha = loaded as Texture2D
            return _cache_armadilha
    var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
    img.fill(Color(0, 0, 0, 0))
    _rect(img, 2, 10, 12, 2, Color(0.130, 0.120, 0.130))
    _rect(img, 3, 9, 10, 1, C_ACO_ESCURO)
    _elipse(img, 8, 9, 4.4, 2.4, Color(0, 0, 0, 0))
    _anel(img, 8, 9, 4.5, C_ACO_ESCURO)
    for i in 5:
        var x := 4 + i * 2
        _p(img, x, 5, C_ACO)
        _p(img, x, 6, C_ACO_ESCURO)
    _p(img, 5, 12, C_SANGUE)
    _p(img, 6, 12, C_SANGUE)
    _cache_armadilha = ImageTexture.create_from_image(img)
    return _cache_armadilha


static func _corpo_base(img: Image, tunica: Color) -> void:
    _rect(img, 5, 12, 2, 2, C_BOTA)
    _rect(img, 9, 12, 2, 2, C_BOTA)
    _rect(img, 5, 8, 6, 4, tunica)
    _rect(img, 5, 10, 6, 1, tunica.darkened(0.35))
    _rect(img, 4, 9, 1, 3, C_PELE)
    _rect(img, 11, 9, 1, 3, C_PELE)
    _rect(img, 4, 4, 8, 4, C_PELE)
    _rect(img, 4, 7, 8, 1, C_PELE_ESCURA)
    _p(img, 2, 6, C_PELE)
    _p(img, 3, 7, C_PELE)
    _p(img, 13, 6, C_PELE)
    _p(img, 12, 7, C_PELE)
    _p(img, 6, 6, C_OLHO)
    _p(img, 9, 6, C_OLHO)
    _p(img, 7, 7, C_DENTE)
    _p(img, 8, 7, C_DENTE)


static func _comum(img: Image) -> void:
    _linha(img, 12, 11, 13, 8, C_ACO)
    _p(img, 12, 12, C_COURO)
    _p(img, 13, 9, C_ACO_ESCURO)


static func _arqueiro(img: Image) -> void:
    _linha(img, 13, 4, 13, 11, C_COURO_CLARO)
    _linha(img, 12, 5, 12, 10, C_COURO)
    _p(img, 13, 5, C_ACO_ESCURO)
    _p(img, 13, 10, C_ACO_ESCURO)
    _rect(img, 3, 8, 2, 3, C_COURO_CLARO)
    _p(img, 3, 7, C_COURO)
    _p(img, 3, 6, C_DENTE)


static func _cacador(img: Image) -> void:
    _rect(img, 4, 3, 8, 2, C_COURO)
    _p(img, 3, 4, C_COURO)
    _p(img, 12, 4, C_COURO)
    _rect(img, 4, 5, 8, 1, C_COURO.darkened(0.25))
    _rect(img, 5, 9, 2, 2, C_ACO_ESCURO)
    _p(img, 9, 9, C_ACO)
    _linha(img, 12, 11, 13, 9, C_ACO)


static func _xama(img: Image) -> void:
    _rect(img, 5, 8, 6, 5, C_ROXO)
    _rect(img, 5, 8, 6, 1, C_ROXO_CLARO)
    _p(img, 4, 3, C_ROXO_CLARO)
    _p(img, 5, 3, C_ROXO_CLARO)
    _linha(img, 13, 12, 13, 5, Color(0.760, 0.720, 0.640))
    _elipse(img, 13, 3, 1.6, 1.6, C_ROXO_CLARO)
    _p(img, 13, 2, Color(0.980, 0.900, 0.680))
    _p(img, 6, 10, C_DENTE)
    _p(img, 9, 10, C_DENTE)


static func _hobgoblin(img: Image) -> void:
    _rect(img, 4, 10, 8, 2, C_FERRO.darkened(0.25))
    _rect(img, 4, 7, 8, 3, C_FERRO)
    _rect(img, 3, 4, 10, 4, C_PELE_ESCURA)
    _rect(img, 1, 5, 2, 2, C_PELE_ESCURA)
    _rect(img, 13, 5, 2, 2, C_PELE_ESCURA)
    _p(img, 5, 6, C_OLHO)
    _p(img, 10, 6, C_OLHO)
    _rect(img, 6, 8, 1, 1, C_DENTE)
    _rect(img, 9, 8, 1, 1, C_DENTE)
    _rect(img, 11, 11, 2, 3, C_COURO)
    _linha(img, 11, 4, 14, 1, Color(0.300, 0.260, 0.230))
    _rect(img, 14, 1, 2, 2, C_ACO_ESCURO)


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


static func _elipse(img: Image, cx: float, cy: float, rx: float, ry: float, cor: Color) -> void:
    for y in range(int(floor(cy - ry)), int(ceil(cy + ry)) + 1):
        for x in range(int(floor(cx - rx)), int(ceil(cx + rx)) + 1):
            var dx := (float(x) - cx) / maxf(rx, 0.01)
            var dy := (float(y) - cy) / maxf(ry, 0.01)
            if dx * dx + dy * dy <= 1.0:
                _p(img, x, y, cor)


static func _anel(img: Image, cx: float, cy: float, raio: float, cor: Color) -> void:
    var passos := 32
    for i in passos:
        var ang := TAU * float(i) / float(passos)
        _p(img, int(round(cx + cos(ang) * raio)), int(round(cy + sin(ang) * raio * 0.55)), cor)

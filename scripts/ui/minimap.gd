class_name Minimap
extends PanelContainer
## Minimapa exclusivo do Rastreador: só o que já foi explorado, o jogador e o giz.

const TAMANHO_PEQUENO := 148
const TAMANHO_GRANDE := 216

const COR_CHAO := Color(0.330, 0.360, 0.410, 1.0)
const COR_ROCHA := Color(0.075, 0.078, 0.092, 1.0)
const COR_ESTALAGMITE := Color(0.200, 0.210, 0.240, 1.0)
const COR_JOGADOR := Color(1.000, 0.800, 0.380, 1.0)
const COR_GIZ := Color(0.950, 0.945, 0.910, 1.0)

var estado := 0

var _mapa: Caverna
var _imagem: Image
var _textura: ImageTexture
var _visor: TextureRect
var _titulo: Label
var _explorados_pintados := -1
var _marcas_pintadas := -1
var _ultima_pose := Vector2i(-1, -1)


func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.90))
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 4)
    add_child(col)
    _titulo = ThemeFactory.rotulo("MAPA DE GIZ", 9, ThemeFactory.COR_TEXTO_FRACO)
    _titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(_titulo)
    _visor = TextureRect.new()
    _visor.stretch_mode = TextureRect.STRETCH_SCALE
    _visor.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
    _visor.mouse_filter = Control.MOUSE_FILTER_IGNORE
    col.add_child(_visor)
    _aplicar_estado()


func configurar(mapa: Caverna) -> void:
    _mapa = mapa
    _imagem = Image.create_empty(mapa.largura, mapa.altura, false, Image.FORMAT_RGBA8)
    _imagem.fill(Color(0, 0, 0, 0))
    _textura = ImageTexture.create_from_image(_imagem)
    _visor.texture = _textura
    _explorados_pintados = -1
    _marcas_pintadas = -1
    _ultima_pose = Vector2i(-1, -1)


func atualizar(run) -> void:
    if _mapa == null or _imagem == null or run == null or run.nevoa == null:
        return
    var nevoa: FogOfWar = run.nevoa
    if nevoa.explorados_total != _explorados_pintados or run.marcas.size() != _marcas_pintadas:
        _repintar(nevoa, run)
        _explorados_pintados = nevoa.explorados_total
        _marcas_pintadas = run.marcas.size()
        _ultima_pose = Vector2i(-1, -1)
    if _ultima_pose.x >= 0 and nevoa.explorado_em(_ultima_pose):
        if run.marcas.has(_ultima_pose):
            _imagem.set_pixel(_ultima_pose.x, _ultima_pose.y, COR_GIZ)
        else:
            _pintar_celula(_ultima_pose)
    if nevoa.explorado_em(run.posicao):
        _imagem.set_pixel(run.posicao.x, run.posicao.y, COR_JOGADOR)
    _ultima_pose = run.posicao
    _textura.update(_imagem)


func _repintar(nevoa: FogOfWar, run) -> void:
    for y in _mapa.altura:
        for x in _mapa.largura:
            var idx := y * _mapa.largura + x
            if nevoa.explorado[idx] == 0:
                _imagem.set_pixel(x, y, Color(0, 0, 0, 0))
            else:
                _pintar_celula(Vector2i(x, y))
    for c in run.marcas:
        if nevoa.explorado_em(c):
            _imagem.set_pixel(c.x, c.y, COR_GIZ)


func _pintar_celula(c: Vector2i) -> void:
    if c.x < 0 or c.y < 0 or c.x >= _mapa.largura or c.y >= _mapa.altura:
        return
    match _mapa.celulas[c.y * _mapa.largura + c.x]:
        Caverna.Celula.ROCHA:
            _imagem.set_pixel(c.x, c.y, COR_ROCHA)
        Caverna.Celula.ESTALAGMITE:
            _imagem.set_pixel(c.x, c.y, COR_ESTALAGMITE)
        _:
            _imagem.set_pixel(c.x, c.y, COR_CHAO)


func alternar() -> int:
    estado = (estado + 1) % 3
    _aplicar_estado()
    return estado


func visivel_agora() -> bool:
    return estado != 2


func _aplicar_estado() -> void:
    visible = estado != 2
    var lado := TAMANHO_PEQUENO if estado == 0 else TAMANHO_GRANDE
    _visor.custom_minimum_size = Vector2(lado, lado)
    _titulo.text = "MAPA DE GIZ" if estado == 0 else "CARTA DE CAVERNA"
    custom_minimum_size = Vector2(lado + 20, lado + 34)
    anchor_left = 1.0
    anchor_right = 1.0
    anchor_top = 1.0
    anchor_bottom = 1.0
    grow_horizontal = Control.GROW_DIRECTION_BEGIN
    grow_vertical = Control.GROW_DIRECTION_BEGIN
    offset_right = -16
    offset_bottom = -58
    offset_left = -16.0 - float(lado + 20)
    offset_top = -58.0 - float(lado + 34)

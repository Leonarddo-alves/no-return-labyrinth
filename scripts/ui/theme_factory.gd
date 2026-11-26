class_name ThemeFactory
extends RefCounted
## Tema visual: fantasia sombria minimalista (painéis escuros, borda osso, ouro velho).

const COR_FUNDO := Color(0.035, 0.037, 0.047)
const COR_PAINEL := Color(0.048, 0.051, 0.062, 0.93)
const COR_PAINEL_CLARO := Color(0.075, 0.078, 0.092, 0.96)
const COR_BORDA := Color(0.190, 0.180, 0.165)
const COR_BORDA_CLARA := Color(0.330, 0.310, 0.275)
const COR_SELECAO := Color(0.720, 0.580, 0.320)
const COR_TEXTO := Color(0.815, 0.785, 0.715)
const COR_TEXTO_FRACO := Color(0.500, 0.480, 0.450)
const COR_DESTAQUE := Color(0.780, 0.630, 0.340)
const COR_ALERTA := Color(0.810, 0.430, 0.300)
const COR_VERDE := Color(0.470, 0.600, 0.430)


static func criar_tema() -> Theme:
    var tema := Theme.new()
    tema.default_font_size = 14
    tema.set_color("font_color", "Label", COR_TEXTO)
    tema.set_color("font_color", "Button", COR_TEXTO)
    tema.set_color("font_hover_color", "Button", Color(0.940, 0.900, 0.800))
    tema.set_color("font_pressed_color", "Button", COR_DESTAQUE)
    tema.set_color("font_focus_color", "Button", Color(0.940, 0.900, 0.800))
    tema.set_stylebox("panel", "PanelContainer", estilo_painel())
    tema.set_stylebox("normal", "Button", estilo_botao(COR_PAINEL, COR_BORDA))
    tema.set_stylebox("hover", "Button", estilo_botao(COR_PAINEL_CLARO, COR_BORDA_CLARA))
    tema.set_stylebox("pressed", "Button", estilo_botao(COR_PAINEL_CLARO, COR_SELECAO))
    tema.set_stylebox("hover_pressed", "Button", estilo_botao(Color(0.105, 0.100, 0.095, 0.97), COR_DESTAQUE))
    tema.set_stylebox("focus", "Button", StyleBoxEmpty.new())
    tema.set_stylebox("disabled", "Button", estilo_botao(COR_PAINEL, COR_BORDA.darkened(0.4)))
    tema.set_stylebox("background", "ProgressBar", estilo_barra(COR_FUNDO))
    tema.set_stylebox("fill", "ProgressBar", estilo_barra(COR_DESTAQUE))
    tema.set_stylebox("separator", "HSeparator", _estilo_linha())
    return tema


static func estilo_painel(alpha := 0.93) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = Color(COR_PAINEL.r, COR_PAINEL.g, COR_PAINEL.b, alpha)
    s.border_color = COR_BORDA
    s.set_border_width_all(1)
    s.set_corner_radius_all(3)
    s.content_margin_left = 12
    s.content_margin_right = 12
    s.content_margin_top = 10
    s.content_margin_bottom = 10
    return s


static func estilo_botao(fundo: Color, borda: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = fundo
    s.border_color = borda
    s.set_border_width_all(1)
    s.set_corner_radius_all(2)
    s.content_margin_left = 10
    s.content_margin_right = 10
    s.content_margin_top = 6
    s.content_margin_bottom = 6
    return s


static func estilo_barra(cor: Color) -> StyleBoxFlat:
    var s := StyleBoxFlat.new()
    s.bg_color = cor
    s.set_corner_radius_all(1)
    return s


static func _estilo_linha() -> StyleBoxLine:
    var s := StyleBoxLine.new()
    s.color = COR_BORDA
    s.thickness = 1
    return s


static func fonte_espacada(espaco: int) -> FontVariation:
    var f := FontVariation.new()
    f.base_font = ThemeDB.fallback_font
    f.spacing_glyph = espaco
    return f


static func rotulo(texto: String, tamanho: int, cor := COR_TEXTO) -> Label:
    var l := Label.new()
    l.text = texto
    l.add_theme_font_size_override("font_size", tamanho)
    l.add_theme_color_override("font_color", cor)
    return l


static func titulo(texto: String, tamanho: int, cor: Color, espaco := 4) -> Label:
    var l := rotulo(texto, tamanho, cor)
    l.add_theme_font_override("font", fonte_espacada(espaco))
    l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
    l.add_theme_constant_override("shadow_offset_x", 2)
    l.add_theme_constant_override("shadow_offset_y", 2)
    return l

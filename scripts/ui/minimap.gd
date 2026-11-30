class_name Minimap
extends PanelContainer
## Slot inferior do minimapa:
## - Patrulheiro: mapa real ao vivo (MAPA DE GIZ), com opção de alternar (M) para pergaminhos de cadáver sem corromper o real.
## - Outras classes: oculto até equipar um Mapa de Cadáver (estética de pergaminho envelhecido + tinta vermelha em contradições).

const TAMANHO_PEQUENO := 148
const TAMANHO_GRANDE := 216

const COR_CHAO := Color(0.330, 0.360, 0.410, 1.0)
const COR_ROCHA := Color(0.075, 0.078, 0.092, 1.0)
const COR_ESTALAGMITE := Color(0.200, 0.210, 0.240, 1.0)
const COR_JOGADOR := Color(1.000, 0.800, 0.380, 1.0)
const COR_GIZ := Color(0.950, 0.945, 0.910, 1.0)

const COR_PERG_VAZIO := Color(0.675, 0.590, 0.435, 0.88)
const COR_PERG_CHAO := Color(0.845, 0.770, 0.615, 1.0)
const COR_PERG_PAREDE := Color(0.265, 0.200, 0.135, 1.0)
const COR_PERG_X := Color(0.420, 0.150, 0.080, 1.0)
const COR_PERG_JOGADOR := Color(0.140, 0.320, 0.680, 1.0)
const COR_TINTA_VERMELHA := Color(0.860, 0.130, 0.110, 1.0)

var estado := 0

var _mapa: Caverna
var _imagem: Image
var _textura: ImageTexture
var _visor: TextureRect
var _titulo: Label
var _explorados_pintados := -1
var _marcas_pintadas := -1
var _ultima_pose := Vector2i(-1, -1)
var _ultimo_modo_pergaminho := false
var _ultimo_mapa_id := ""
var _ultima_qtd_disc := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.90))
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 4)
	add_child(col)
	_titulo = ThemeFactory.rotulo("MAPA DE GIZ", 9, ThemeFactory.COR_TEXTO_FRACO)
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo.clip_text = true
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
	_invalidar_cache()


func _invalidar_cache() -> void:
	_explorados_pintados = -1
	_marcas_pintadas = -1
	_ultima_pose = Vector2i(-1, -1)
	_ultima_qtd_disc = -1


func _deve_mostrar_pergaminho(run) -> bool:
	if run == null:
		return false
	var tem_pergaminho: bool = not Dictionary(run.mapa_ativo).is_empty()
	if not tem_pergaminho:
		return false
	if run.eh_patrulheiro():
		return bool(run.usar_pergaminho_patrulheiro)
	return true


func atualizar(run) -> void:
	if _mapa == null or _imagem == null or run == null or run.nevoa == null:
		return
	var mostrar_pergaminho := _deve_mostrar_pergaminho(run)
	var tem_algo: bool = run.eh_patrulheiro() or mostrar_pergaminho
	if not tem_algo:
		visible = false
		return
	visible = estado != 2
	if not visible:
		return

	if mostrar_pergaminho != _ultimo_modo_pergaminho:
		_ultimo_modo_pergaminho = mostrar_pergaminho
		_invalidar_cache()
		_aplicar_estilo(mostrar_pergaminho, run)

	if mostrar_pergaminho:
		_atualizar_pergaminho(run)
	else:
		_atualizar_real(run)


func _aplicar_estilo(pergaminho: bool, run) -> void:
	if pergaminho:
		add_theme_stylebox_override("panel", ThemeFactory.estilo_botao(Color(0.215, 0.175, 0.122, 0.95), Color(0.580, 0.455, 0.285)))
		_titulo.add_theme_color_override("font_color", Color(0.935, 0.855, 0.675))
		var mapa_item: Dictionary = run.mapa_ativo
		_titulo.text = String(mapa_item.get("nome_exibicao", "PERGAMINHO")).to_upper()
	else:
		add_theme_stylebox_override("panel", ThemeFactory.estilo_painel(0.90))
		_titulo.add_theme_color_override("font_color", ThemeFactory.COR_TEXTO_FRACO)
		_titulo.text = "MAPA DE GIZ" if estado == 0 else "CARTA DE CAVERNA"


func _atualizar_real(run) -> void:
	_titulo.text = "MAPA DE GIZ" if estado == 0 else "CARTA DE CAVERNA"
	var nevoa: FogOfWar = run.nevoa
	if nevoa.explorados_total != _explorados_pintados or run.marcas.size() != _marcas_pintadas:
		_repintar_real(nevoa, run)
		_explorados_pintados = nevoa.explorados_total
		_marcas_pintadas = run.marcas.size()
		_ultima_pose = Vector2i(-1, -1)
	if _ultima_pose.x >= 0 and nevoa.explorado_em(_ultima_pose):
		if run.marcas.has(_ultima_pose):
			_imagem.set_pixel(_ultima_pose.x, _ultima_pose.y, COR_GIZ)
		else:
			_pintar_celula_real(_ultima_pose)
	if nevoa.explorado_em(run.posicao):
		_imagem.set_pixel(run.posicao.x, run.posicao.y, COR_JOGADOR)
	_ultima_pose = run.posicao
	_textura.update(_imagem)


func _repintar_real(nevoa: FogOfWar, run) -> void:
	for y in _mapa.altura:
		for x in _mapa.largura:
			var idx := y * _mapa.largura + x
			if nevoa.explorado[idx] == 0:
				_imagem.set_pixel(x, y, Color(0, 0, 0, 0))
			else:
				_pintar_celula_real(Vector2i(x, y))
	for c in run.marcas:
		if nevoa.explorado_em(c):
			_imagem.set_pixel(c.x, c.y, COR_GIZ)
	for mb in run.marcadores_boatos:
		var cb := Vector2i(mb.get("celula", Vector2i(-1, -1)))
		var cor_mb: Color = mb.get("cor", Color(0.42, 0.94, 0.52, 1.0))
		for off: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var pb: Vector2i = cb + off
			if pb.x >= 0 and pb.y >= 0 and pb.x < _mapa.largura and pb.y < _mapa.altura:
				_imagem.set_pixel(pb.x, pb.y, cor_mb)


func _pintar_celula_real(c: Vector2i) -> void:
	if c.x < 0 or c.y < 0 or c.x >= _mapa.largura or c.y >= _mapa.altura:
		return
	match _mapa.celulas[c.y * _mapa.largura + c.x]:
		Caverna.Celula.ROCHA:
			_imagem.set_pixel(c.x, c.y, COR_ROCHA)
		Caverna.Celula.ESTALAGMITE:
			_imagem.set_pixel(c.x, c.y, COR_ESTALAGMITE)
		_:
			_imagem.set_pixel(c.x, c.y, COR_CHAO)


func _atualizar_pergaminho(run) -> void:
	var mapa_item: Dictionary = run.mapa_ativo
	if mapa_item.is_empty():
		return
	var chave_mapa := "%s_%d" % [String(mapa_item.get("nome_exibicao", "")), mapa_item.hash()]
	var disc: Dictionary = mapa_item.get("discrepancias", {})
	var qtd_disc := disc.size()
	var pos: Vector2i = run.posicao
	if chave_mapa == _ultimo_mapa_id and qtd_disc == _ultima_qtd_disc and pos == _ultima_pose:
		return
	_ultimo_mapa_id = chave_mapa
	_ultima_qtd_disc = qtd_disc
	_ultima_pose = pos
	_titulo.text = String(mapa_item.get("nome_exibicao", "PERGAMINHO")).to_upper()

	var grade: PackedByteArray = mapa_item.get("celulas_mapa", PackedByteArray())
	if grade.size() != _mapa.largura * _mapa.altura:
		return

	for y in _mapa.altura:
		for x in _mapa.largura:
			var v := int(grade[y * _mapa.largura + x])
			match v:
				MapDB.MAPA_CHAO:
					_imagem.set_pixel(x, y, COR_PERG_CHAO)
				MapDB.MAPA_PAREDE:
					_imagem.set_pixel(x, y, COR_PERG_PAREDE)
				_:
					_imagem.set_pixel(x, y, COR_PERG_VAZIO)

	# Marcadores "X" desenhados no pergaminho (3x3 em cruz diagonal)
	var marcadores: Array = mapa_item.get("marcadores", [])
	for m_raw in marcadores:
		var m := Vector2i(m_raw)
		var cor_m := COR_TINTA_VERMELHA if disc.has(m) else COR_PERG_X
		_desenhar_x(m, cor_m)

	# Discrepâncias descobertas organicamente — riscadas em tinta vermelha!
	for c_raw in disc.keys():
		var c := Vector2i(c_raw)
		if c.x >= 0 and c.y >= 0 and c.x < _mapa.largura and c.y < _mapa.altura:
			_imagem.set_pixel(c.x, c.y, COR_TINTA_VERMELHA)

	# Posição estimada do jogador sobre o pergaminho
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if absi(dx) + absi(dy) <= 1:
				var p := pos + Vector2i(dx, dy)
				if p.x >= 0 and p.y >= 0 and p.x < _mapa.largura and p.y < _mapa.altura:
					_imagem.set_pixel(p.x, p.y, COR_PERG_JOGADOR if (dx == 0 and dy == 0) else Color(0.98, 0.94, 0.78, 1.0))

	_textura.update(_imagem)


func _desenhar_x(centro: Vector2i, cor: Color) -> void:
	for d in [-1, 0, 1]:
		var p1 := centro + Vector2i(d, d)
		var p2 := centro + Vector2i(d, -d)
		if p1.x >= 0 and p1.y >= 0 and p1.x < _mapa.largura and p1.y < _mapa.altura:
			_imagem.set_pixel(p1.x, p1.y, cor)
		if p2.x >= 0 and p2.y >= 0 and p2.x < _mapa.largura and p2.y < _mapa.altura:
			_imagem.set_pixel(p2.x, p2.y, cor)


func alternar() -> int:
	estado = (estado + 1) % 3
	_aplicar_estado()
	return estado


func definir_estado(novo: int) -> void:
	estado = clampi(novo, 0, 2)
	_aplicar_estado()


func visivel_agora() -> bool:
	return estado != 2


func _aplicar_estado() -> void:
	visible = estado != 2
	var lado := TAMANHO_PEQUENO if estado == 0 else TAMANHO_GRANDE
	_visor.custom_minimum_size = Vector2(lado, lado)
	if not _ultimo_modo_pergaminho:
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

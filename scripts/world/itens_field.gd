class_name ItensField
extends Node2D
## Orbes de Essência, saques, mochila largada, Pontos de Interesse (POIs) e vultos alucinatórios.

var _mapa: Caverna
var _run
var _tempo := 0.0
var _orbes := {}
var _saques := {}
var _pois_nos := {}
var _vultos_nos: Array[Node2D] = []
var _mochila: Node2D
var _tex_orbe: ImageTexture
var _tex_mochila: ImageTexture
var _tex_saque: ImageTexture
var _tex_pois := {}
var _tex_vulto: ImageTexture


func configurar(mapa: Caverna, run) -> void:
	_mapa = mapa
	_run = run
	for filho in get_children():
		filho.queue_free()
	_orbes.clear()
	_saques.clear()
	_pois_nos.clear()
	_vultos_nos.clear()
	_mochila = null
	_tex_orbe = null
	_tex_mochila = null
	_tex_saque = null
	_tex_pois.clear()
	_tex_vulto = null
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
	for idx in _vultos_nos.size():
		var v := _vultos_nos[idx]
		if v == null or not is_instance_valid(v):
			continue
		v.modulate.a = 0.42 + 0.24 * sin(_tempo * 5.2 + float(idx) * 1.9)


func sincronizar(run) -> void:
	if _mapa == null or run == null:
		return
	_run = run
	if _tex_orbe == null:
		_tex_orbe = _gerar_orbe()
	if _tex_mochila == null:
		_tex_mochila = _gerar_mochila()
	if _tex_saque == null:
		_tex_saque = _gerar_saque()
	if _tex_pois.is_empty():
		_tex_pois["cadaver"] = _gerar_cadaver()
		_tex_pois["altar"] = _gerar_altar()
		_tex_pois["cogumelo"] = _gerar_cogumelo()
		_tex_pois["acampamento"] = _gerar_acampamento()
	if _tex_vulto == null:
		_tex_vulto = GoblinArt.gerar("comum")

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
	_sincronizar_saques(run)
	_sincronizar_pois(run)
	_sincronizar_vultos(run)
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


func _sincronizar_saques(run) -> void:
	var vistos := {}
	for saque in run.saques:
		if Array(saque.get("itens", [])).is_empty():
			continue
		var c: Vector2i = saque.get("celula", Vector2i.ZERO)
		var chave := "%d:%d" % [c.x, c.y]
		vistos[chave] = true
		var no: Node2D = _saques.get(chave)
		if no == null:
			no = _criar_saque()
			_saques[chave] = no
		no.position = _mapa.celula_para_mundo(c)
		no.visible = run.nevoa == null or run.nevoa.explorado_em(c)
	for chave in _saques.keys():
		if not vistos.has(chave):
			var velho: Node2D = _saques[chave]
			if velho != null and is_instance_valid(velho):
				velho.queue_free()
			_saques.erase(chave)


func _sincronizar_pois(run) -> void:
	var vistos := {}
	for poi in run.pois:
		var c: Vector2i = poi.get("celula", Vector2i.ZERO)
		var tipo := String(poi.get("tipo", ""))
		var chave := "%s_%d:%d" % [tipo, c.x, c.y]
		vistos[chave] = true
		var no: Node2D = _pois_nos.get(chave)
		if no == null:
			no = _criar_poi(poi)
			_pois_nos[chave] = no
		no.position = _mapa.celula_para_mundo(c)
		no.visible = run.nevoa == null or run.nevoa.explorado_em(c)
		var usado := bool(poi.get("usado", false))
		var rot: Label = no.get_node_or_null("Rotulo")
		if tipo == "acampamento":
			no.modulate = Color(0.86, 0.84, 0.78, 0.92) if usado else Color(1, 1, 1, 1)
			if rot != null:
				rot.text = "Acampamento (R seguro)" if usado else "Acampamento (E)"
		else:
			no.modulate = Color(0.55, 0.53, 0.50, 0.55) if usado else Color(1, 1, 1, 1)
			if rot != null:
				rot.visible = not usado
	for chave in _pois_nos.keys():
		if not vistos.has(chave):
			var velho: Node2D = _pois_nos[chave]
			if velho != null and is_instance_valid(velho):
				velho.queue_free()
			_pois_nos.erase(chave)


func _criar_poi(poi: Dictionary) -> Node2D:
	var tipo := String(poi.get("tipo", ""))
	var no := Node2D.new()
	no.name = "POI_" + tipo
	no.z_index = 1
	var sprite := Sprite2D.new()
	sprite.texture = _tex_pois.get(tipo, _tex_saque)
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(1.75, 1.75)
	sprite.position = Vector2(0, 2)
	no.add_child(sprite)

	var texto := "Ponto (E)"
	var cor := Color(0.86, 0.78, 0.56)
	match tipo:
		"cadaver":
			texto = "Cadáver (E)"
			cor = Color(0.86, 0.74, 0.62)
		"altar":
			texto = "Altar (E)"
			cor = Color(0.76, 0.62, 0.92)
		"cogumelo":
			texto = "Cogumelos (E)"
			cor = Color(0.58, 0.86, 0.66)
		"acampamento":
			texto = "Acampamento (E)"
			cor = Color(0.92, 0.74, 0.44)

	var rot := Label.new()
	rot.name = "Rotulo"
	rot.text = texto
	rot.add_theme_font_size_override("font_size", 8)
	rot.add_theme_color_override("font_color", cor)
	rot.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	rot.add_theme_constant_override("outline_size", 4)
	rot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot.custom_minimum_size = Vector2(116, 0)
	rot.position = Vector2(-58, -22)
	rot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	no.add_child(rot)

	add_child(no)
	return no


func _sincronizar_vultos(run) -> void:
	for v in _vultos_nos:
		if v != null and is_instance_valid(v):
			v.queue_free()
	_vultos_nos.clear()
	for c_raw in run.vultos_falsos:
		var c := Vector2i(c_raw)
		var no := Node2D.new()
		no.name = "VultoFalso"
		no.z_index = 3
		no.position = _mapa.celula_para_mundo(c)
		no.visible = run.nevoa != null and run.nevoa.visivel_em(c)
		var sprite := Sprite2D.new()
		sprite.texture = _tex_vulto
		sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		sprite.scale = Vector2(1.0, 1.0)
		sprite.modulate = Color(0.28, 0.16, 0.38, 0.85)
		no.add_child(sprite)
		add_child(no)
		_vultos_nos.append(no)


func _criar_saque() -> Node2D:
	var no := Node2D.new()
	no.name = "Saque"
	no.z_index = 2
	var sprite := Sprite2D.new()
	sprite.texture = _tex_saque
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.scale = Vector2(1.5, 1.5)
	sprite.position = Vector2(0, 5)
	no.add_child(sprite)
	var rot := Label.new()
	rot.text = "Saque (E)"
	rot.add_theme_font_size_override("font_size", 8)
	rot.add_theme_color_override("font_color", Color(0.88, 0.78, 0.48))
	rot.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	rot.add_theme_constant_override("outline_size", 4)
	rot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot.custom_minimum_size = Vector2(80, 0)
	rot.position = Vector2(-40, -18)
	rot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	no.add_child(rot)
	add_child(no)
	return no


func _gerar_saque() -> ImageTexture:
	var img := Image.create_empty(10, 10, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var saco := Color(0.420, 0.320, 0.180)
	var ouro := Color(0.860, 0.720, 0.300)
	for y in range(4, 9):
		for x in range(2, 8):
			img.set_pixel(x, y, saco)
	for x in range(3, 7):
		img.set_pixel(x, 3, ouro)
	img.set_pixel(4, 2, saco)
	img.set_pixel(5, 2, saco)
	img.set_pixel(4, 6, ouro)
	return ImageTexture.create_from_image(img)


func _gerar_cadaver() -> ImageTexture:
	var img := Image.create_empty(14, 14, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var capa := Color(0.28, 0.25, 0.22)
	var osso := Color(0.82, 0.78, 0.68)
	var sangue := Color(0.52, 0.12, 0.12)
	for y in range(6, 11):
		for x in range(2, 12):
			img.set_pixel(x, y, capa)
	for y in range(4, 7):
		for x in range(3, 6):
			img.set_pixel(x, y, osso)
	img.set_pixel(9, 8, osso)
	img.set_pixel(10, 9, osso)
	img.set_pixel(6, 10, sangue)
	img.set_pixel(7, 11, sangue)
	img.set_pixel(8, 10, sangue)
	return ImageTexture.create_from_image(img)


func _gerar_altar() -> ImageTexture:
	var img := Image.create_empty(14, 14, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var pedra := Color(0.38, 0.37, 0.42)
	var sombra := Color(0.22, 0.20, 0.26)
	var runa := Color(0.68, 0.34, 0.84)
	for y in range(9, 13):
		for x in range(2, 12):
			img.set_pixel(x, y, sombra)
	for y in range(4, 10):
		for x in range(4, 10):
			img.set_pixel(x, y, pedra)
	for x in range(3, 11):
		img.set_pixel(x, 4, Color(0.52, 0.50, 0.56))
	img.set_pixel(6, 6, runa)
	img.set_pixel(7, 6, runa)
	img.set_pixel(6, 7, runa)
	img.set_pixel(7, 7, runa)
	return ImageTexture.create_from_image(img)


func _gerar_cogumelo() -> ImageTexture:
	var img := Image.create_empty(12, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var caule := Color(0.76, 0.72, 0.62)
	var chapeu := Color(0.32, 0.64, 0.52)
	var brilho := Color(0.66, 0.92, 0.78)
	# Cogumelo maior
	for y in range(6, 10):
		img.set_pixel(4, y, caule)
		img.set_pixel(5, y, caule)
	for x in range(2, 8):
		img.set_pixel(x, 5, chapeu)
	for x in range(3, 7):
		img.set_pixel(x, 4, chapeu)
	img.set_pixel(4, 4, brilho)
	# Cogumelo menor ao lado
	for y in range(8, 11):
		img.set_pixel(8, y, caule)
	for x in range(7, 10):
		img.set_pixel(x, 7, chapeu)
	img.set_pixel(8, 7, brilho)
	return ImageTexture.create_from_image(img)


func _gerar_acampamento() -> ImageTexture:
	var img := Image.create_empty(14, 14, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var giz := Color(0.82, 0.80, 0.74, 0.75)
	var cinza := Color(0.28, 0.27, 0.29)
	var lenha := Color(0.42, 0.28, 0.16)
	var brasa := Color(0.78, 0.36, 0.16)
	# Círculo de giz antigo ao redor
	for x in range(3, 11):
		img.set_pixel(x, 2, giz)
		img.set_pixel(x, 11, giz)
	for y in range(3, 11):
		img.set_pixel(2, y, giz)
		img.set_pixel(11, y, giz)
	# Fogueira apagada no centro
	for y in range(5, 9):
		for x in range(5, 9):
			img.set_pixel(x, y, cinza)
	img.set_pixel(5, 6, lenha)
	img.set_pixel(8, 7, lenha)
	img.set_pixel(6, 7, brasa)
	img.set_pixel(7, 6, brasa)
	return ImageTexture.create_from_image(img)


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

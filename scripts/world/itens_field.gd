class_name ItensField
extends Node2D
## Orbes de Essência, saques, mochila largada, Pontos de Interesse (POIs) e vultos alucinatórios.

const CENA_ESSENCE_DROP := preload("res://scenes/world/essence_drop.tscn")

var _mapa: Caverna
var _run
var _tempo := 0.0
var _orbes := {}
var _saques := {}
var _pois_nos := {}
var _fogueiras_nos := {}
var _vultos_nos: Array[Node2D] = []
var _mochila: Node2D
var _tex_orbe: ImageTexture
var _tex_mochila: ImageTexture
var _tex_saque: ImageTexture
var _tex_pois := {}
var _tex_vulto: ImageTexture
var _tex_fogueira_acesa: ImageTexture
var _tex_brasas: ImageTexture


func configurar(mapa: Caverna, run) -> void:
	_mapa = mapa
	_run = run
	for filho in get_children():
		filho.queue_free()
	_orbes.clear()
	_saques.clear()
	_pois_nos.clear()
	_fogueiras_nos.clear()
	_vultos_nos.clear()
	_mochila = null
	_tex_orbe = null
	_tex_mochila = null
	_tex_saque = null
	_tex_pois.clear()
	_tex_vulto = null
	_tex_fogueira_acesa = null
	_tex_brasas = null
	sincronizar(run)


func _process(delta: float) -> void:
	_tempo += delta
	for idx in _vultos_nos.size():
		var v := _vultos_nos[idx]
		if v == null or not is_instance_valid(v):
			continue
		v.modulate.a = 0.42 + 0.24 * sin(_tempo * 5.2 + float(idx) * 1.9)
	for no_f in _fogueiras_nos.values():
		if no_f == null or not is_instance_valid(no_f):
			continue
		var luz: PointLight2D = no_f.get_node_or_null("LuzFogueira")
		var spr: Sprite2D = no_f.get_node_or_null("Chama")
		if luz != null and luz.enabled:
			var trem := sin(_tempo * 8.5) * 0.08 + sin(_tempo * 14.3) * 0.05
			luz.energy = 1.15 + trem
			if spr != null:
				var base_s := _escala_fogueira(spr.texture)
				spr.scale = Vector2(base_s * (1.0 + trem * 0.14), base_s * (1.0 - trem * 0.12))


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
		_tex_pois["pedestal"] = FlorestaArt.textura_poi_floresta("pedestal")
		_tex_pois["carcaca_wyvern"] = FlorestaArt.textura_poi_floresta("carcaca_wyvern")
		_tex_pois["fonte_descanso"] = FlorestaArt.textura_poi_floresta("fonte_descanso")
		_tex_pois["esqueleto_aventureiro"] = FlorestaArt.textura_poi_floresta("esqueleto_aventureiro")
		_tex_pois["fogueira_floresta"] = FlorestaArt.textura_poi_floresta("fogueira_floresta")
	if _tex_vulto == null:
		_tex_vulto = GoblinArt.gerar("comum")
	if _tex_fogueira_acesa == null:
		_tex_fogueira_acesa = _gerar_fogueira_acesa()
	if _tex_brasas == null:
		_tex_brasas = _gerar_brasas()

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
	_sincronizar_fogueiras(run)
	_sincronizar_vultos(run)
	_sincronizar_mochila(run)


func _criar_orbe(orbe: Dictionary) -> Node2D:
	var ess_id := String(orbe.get("id", ""))
	var rar := EssenceDrop.raridade_por_essencia(ess_id)
	var no := CENA_ESSENCE_DROP.instantiate() as EssenceDrop
	no.name = "Orbe"
	no.z_index = 2
	no.remover_fundo_preto = true
	no.definir_raridade(rar)
	no.definir_escala_sprite(Vector2(0.56, 0.56))

	var contador := Label.new()
	contador.name = "Contador"
	contador.text = "60m"
	contador.add_theme_font_size_override("font_size", 9)
	contador.add_theme_color_override("font_color", EssenciaDB.cor_rank(ess_id).lightened(0.25))
	contador.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	contador.add_theme_constant_override("outline_size", 4)
	contador.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	contador.custom_minimum_size = Vector2(64, 0)
	contador.position = Vector2(-32, -34)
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
		if tipo == "acampamento" or tipo == "fogueira_floresta":
			no.modulate = Color(0.86, 0.84, 0.78, 0.92) if usado else Color(1, 1, 1, 1)
			if rot != null:
				rot.text = "Fogueira Segura (F)" if tipo == "fogueira_floresta" else ("Acampamento (R seguro)" if usado else "Acampamento (E)")
		elif tipo == "pedestal":
			no.modulate = Color(1, 1, 1, 1)
			if rot != null:
				rot.visible = true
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
	var tex_poi: Texture2D = _tex_pois.get(tipo, _tex_saque)
	sprite.texture = tex_poi
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var target_h := 28.0
	var sprite_y := 2.0
	var label_y := -22.0
	match tipo:
		"pedestal":
			target_h = 50.0
			sprite_y = -6.0
			label_y = -35.0
		"altar":
			target_h = 54.0
			sprite_y = -6.0
			label_y = -36.0
		"carcaca_wyvern":
			target_h = 54.0
			sprite_y = 0.0
			label_y = -30.0
		"esqueleto_aventureiro", "cadaver":
			target_h = 52.0
			sprite_y = 0.0
			label_y = -30.0
		"fonte_descanso", "fogueira_floresta", "acampamento":
			target_h = 46.0
			sprite_y = -2.0
			label_y = -28.0
		"cogumelo":
			target_h = 36.0
			sprite_y = 2.0
			label_y = -22.0
	var tex_h := maxf(1.0, float(tex_poi.get_height()) if tex_poi != null else 16.0)
	var s := target_h / tex_h
	sprite.scale = Vector2(s, s)
	sprite.position = Vector2(0, sprite_y)
	no.add_child(sprite)

	if tipo == "fogueira_floresta":
		var luz_f := PointLight2D.new()
		luz_f.name = "LuzFogueiraPOI"
		luz_f.texture = PixelArt.gerar_textura_luz(64)
		luz_f.color = Color(1.00, 0.56, 0.22)
		luz_f.energy = 1.05
		luz_f.texture_scale = 3.0
		luz_f.shadow_enabled = false
		no.add_child(luz_f)
	elif tipo == "altar":
		var luz_a := PointLight2D.new()
		luz_a.name = "LuzAltarPOI"
		luz_a.texture = PixelArt.gerar_textura_luz(64)
		luz_a.color = Color(0.66, 0.38, 0.92)
		luz_a.energy = 0.65
		luz_a.texture_scale = 2.0
		luz_a.shadow_enabled = false
		no.add_child(luz_a)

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
		"pedestal":
			texto = "Pedestal Antigo (E)"
			cor = Color(0.84, 0.58, 1.0)
		"carcaca_wyvern":
			texto = "Carcaça do Wyvern (E)"
			cor = Color(0.94, 0.44, 0.36)
		"fonte_descanso":
			texto = "Fonte de Descanso (E)"
			cor = Color(0.42, 0.90, 0.96)
		"esqueleto_aventureiro":
			texto = "Esqueleto (E)"
			cor = Color(0.92, 0.84, 0.62)
		"fogueira_floresta":
			texto = "Fogueira Segura (F / E)"
			cor = Color(0.98, 0.72, 0.36)

	var rot := Label.new()
	rot.name = "Rotulo"
	rot.text = texto
	rot.add_theme_font_size_override("font_size", 8)
	rot.add_theme_color_override("font_color", cor)
	rot.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	rot.add_theme_constant_override("outline_size", 4)
	rot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot.custom_minimum_size = Vector2(116, 0)
	rot.position = Vector2(-58, label_y)
	rot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	no.add_child(rot)

	add_child(no)
	return no


func _sincronizar_fogueiras(run) -> void:
	var vistos := {}
	for fog in run.fogueiras:
		var c: Vector2i = fog.get("celula", Vector2i.ZERO)
		var chave := "%d:%d" % [c.x, c.y]
		vistos[chave] = true
		var no: Node2D = _fogueiras_nos.get(chave)
		if no == null:
			no = _criar_fogueira()
			_fogueiras_nos[chave] = no
		no.position = _mapa.celula_para_mundo(c)
		var acesa := bool(fog.get("acesa", false))
		no.visible = run.nevoa == null or run.nevoa.explorado_em(c) or acesa
		var spr: Sprite2D = no.get_node_or_null("Chama")
		var luz: PointLight2D = no.get_node_or_null("LuzFogueira")
		var part: CPUParticles2D = no.get_node_or_null("Faiscas")
		var rot: Label = no.get_node_or_null("Rotulo")
		if spr != null:
			spr.texture = _tex_fogueira_acesa if acesa else _tex_brasas
			var base_s := _escala_fogueira(spr.texture)
			if not acesa:
				spr.scale = Vector2(base_s, base_s)
		if luz != null:
			luz.enabled = acesa
		if part != null:
			part.emitting = acesa
		if rot != null:
			if acesa:
				var turnos_rest := int(fog.get("turnos_restantes", 0))
				rot.text = "Fogueira (E) · %dt" % turnos_rest
				rot.add_theme_color_override("font_color", Color(1.00, 0.72, 0.34))
			else:
				rot.text = "Brasas Apagadas"
				rot.add_theme_color_override("font_color", Color(0.54, 0.50, 0.46))
	for chave in _fogueiras_nos.keys():
		if not vistos.has(chave):
			var velho: Node2D = _fogueiras_nos[chave]
			if velho != null and is_instance_valid(velho):
				velho.queue_free()
			_fogueiras_nos.erase(chave)


func _criar_fogueira() -> Node2D:
	var no := Node2D.new()
	no.name = "Fogueira"
	no.z_index = 2

	var spr := Sprite2D.new()
	spr.name = "Chama"
	spr.texture = _tex_fogueira_acesa
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var s_fog := _escala_fogueira(_tex_fogueira_acesa)
	spr.scale = Vector2(s_fog, s_fog)
	spr.position = Vector2(0, -2)
	no.add_child(spr)

	var luz := PointLight2D.new()
	luz.name = "LuzFogueira"
	luz.texture = PixelArt.gerar_textura_luz(64)
	luz.color = Color(1.00, 0.56, 0.22)
	luz.energy = 1.15
	luz.texture_scale = 3.2
	luz.shadow_enabled = false
	no.add_child(luz)

	var part := CPUParticles2D.new()
	part.name = "Faiscas"
	part.texture = CaveArt.gerar_particula(Color(1.00, 0.68, 0.24))
	part.amount = 10
	part.lifetime = 1.2
	part.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	part.emission_rect_extents = Vector2(5, 2)
	part.direction = Vector2(0, -1)
	part.spread = 24.0
	part.gravity = Vector2(0, -16)
	part.initial_velocity_min = 4.0
	part.initial_velocity_max = 12.0
	part.scale_amount_min = 0.4
	part.scale_amount_max = 1.0
	part.z_index = 2
	no.add_child(part)

	var rot := Label.new()
	rot.name = "Rotulo"
	rot.text = "Fogueira (E)"
	rot.add_theme_font_size_override("font_size", 8)
	rot.add_theme_color_override("font_color", Color(1.00, 0.72, 0.34))
	rot.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	rot.add_theme_constant_override("outline_size", 4)
	rot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rot.custom_minimum_size = Vector2(124, 0)
	rot.position = Vector2(-62, -26)
	rot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	no.add_child(rot)

	add_child(no)
	return no


func _carregar_poi_hd(path: String) -> ImageTexture:
	var res: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	var img_hd: Image = res.get_image() if res != null else null
	if img_hd == null:
		var abs_p := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_p):
			img_hd = Image.load_from_file(abs_p)
	if img_hd != null and not img_hd.is_empty():
		return ImageTexture.create_from_image(img_hd)
	return null


func _escala_fogueira(tex: Texture2D) -> float:
	var tex_h := maxf(1.0, float(tex.get_height()) if tex != null else 14.0)
	return 46.0 / tex_h


func _gerar_fogueira_acesa() -> ImageTexture:
	var hd := _carregar_poi_hd("res://sprites/environment/pois/poi_fogueira_acesa.png")
	if hd != null:
		return hd
	var img := Image.create_empty(14, 14, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var pedra := Color(0.34, 0.32, 0.35)
	var lenha := Color(0.38, 0.22, 0.12)
	var fogo_ext := Color(0.92, 0.32, 0.10)
	var fogo_med := Color(0.99, 0.62, 0.16)
	var fogo_nuc := Color(1.00, 0.94, 0.56)
	# Pedras e lenha na base
	for x in range(3, 11):
		img.set_pixel(x, 11, pedra)
	img.set_pixel(2, 10, pedra)
	img.set_pixel(11, 10, pedra)
	for x in range(4, 10):
		img.set_pixel(x, 10, lenha)
		img.set_pixel(x, 9, lenha)
	# Chama externa
	for y in range(4, 10):
		for x in range(4, 10):
			img.set_pixel(x, y, fogo_ext)
	img.set_pixel(6, 2, fogo_ext)
	img.set_pixel(7, 3, fogo_ext)
	img.set_pixel(5, 3, fogo_ext)
	img.set_pixel(8, 3, fogo_ext)
	# Chama média
	for y in range(5, 9):
		for x in range(5, 9):
			img.set_pixel(x, y, fogo_med)
	img.set_pixel(6, 4, fogo_med)
	img.set_pixel(7, 4, fogo_med)
	# Núcleo brilhante
	img.set_pixel(6, 7, fogo_nuc)
	img.set_pixel(7, 7, fogo_nuc)
	img.set_pixel(6, 8, fogo_nuc)
	img.set_pixel(7, 8, fogo_nuc)
	return ImageTexture.create_from_image(img)


func _gerar_brasas() -> ImageTexture:
	var hd := _carregar_poi_hd("res://sprites/environment/pois/poi_brasas.png")
	if hd != null:
		return hd
	var img := Image.create_empty(14, 14, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var pedra := Color(0.28, 0.27, 0.30)
	var cinza := Color(0.20, 0.19, 0.21)
	var carvao := Color(0.12, 0.11, 0.12)
	var brasa := Color(0.56, 0.18, 0.08)
	for x in range(3, 11):
		img.set_pixel(x, 11, pedra)
	img.set_pixel(2, 10, pedra)
	img.set_pixel(11, 10, pedra)
	for y in range(8, 11):
		for x in range(4, 10):
			img.set_pixel(x, y, cinza)
	img.set_pixel(5, 9, carvao)
	img.set_pixel(8, 9, carvao)
	img.set_pixel(6, 9, brasa)
	img.set_pixel(7, 10, brasa)
	return ImageTexture.create_from_image(img)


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
	var sh := maxf(1.0, float(_tex_saque.get_height()) if _tex_saque != null else 10.0)
	var ss := 30.0 / sh
	sprite.scale = Vector2(ss, ss)
	sprite.position = Vector2(0, 4)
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
	var hd := _carregar_poi_hd("res://sprites/environment/pois/poi_saque.png")
	if hd != null:
		return hd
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
	var hd := _carregar_poi_hd("res://sprites/environment/pois/poi_cadaver.png")
	if hd != null:
		return hd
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
	var hd := _carregar_poi_hd("res://sprites/environment/pois/poi_altar.png")
	if hd != null:
		return hd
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
	var hd := _carregar_poi_hd("res://sprites/environment/pois/poi_cogumelo.png")
	if hd != null:
		return hd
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
	var hd := _carregar_poi_hd("res://sprites/environment/pois/poi_acampamento.png")
	if hd != null:
		return hd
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
		var mh := maxf(1.0, float(_tex_mochila.get_height()) if _tex_mochila != null else 12.0)
		var ms := 36.0 / mh
		sprite.scale = Vector2(ms, ms)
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
	var hd := _carregar_poi_hd("res://sprites/environment/pois/poi_mochila.png")
	if hd != null:
		return hd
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

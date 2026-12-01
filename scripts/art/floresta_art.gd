class_name FlorestaArt
extends RefCounted
## Pixel art do Andar 2 ("Floresta Sombria"):
## - Carrega os spritesheets PNG transparentes animados (4 frames) de res://sprites/enemies/map_2/
## - Texturas de chão da floresta, copa densa das árvores, POIs (Pedestal, Carcaça, Fonte, Esqueleto, Armadilha de Urso)
## - Ícones 16x16 de horário (Neblina, Dia, Crepúsculo, Noite) para o HUD.

const CAMINHOS_FRENTE := {
	"wyvern_noturno": "res://sprites/enemies/map_2/wyvern.png",
	"predador_lunar": "res://sprites/enemies/map_2/werewolf.png",
	"espectro_bosque": "res://sprites/enemies/map_2/Woodland_Specter.png",
	"cacador_sem_rosto": "res://sprites/enemies/map_2/Faceless_Hunter.png",
	"ente_jovem": "res://sprites/enemies/map_2/Young_Treant.png",
	"lobo_cinzento": "res://sprites/enemies/map_2/grey_wolf.png",
	"javali_espinhos": "res://sprites/enemies/map_2/thorn_boar.png",
}

const CAMINHOS_COSTAS := {
	"wyvern_noturno": "res://sprites/enemies/map_2/wyvern_back.png",
	"predador_lunar": "res://sprites/enemies/map_2/werewolf_back.png",
	"espectro_bosque": "res://sprites/enemies/map_2/Woodland_Specter_back.png",
	"cacador_sem_rosto": "res://sprites/enemies/map_2/Faceless_Hunter_back.png",
	"ente_jovem": "res://sprites/enemies/map_2/Young_Treant_back.png",
	"lobo_cinzento": "res://sprites/enemies/map_2/grey_wolf_back.png",
	"javali_espinhos": "res://sprites/enemies/map_2/thorn_boar_back.png",
}

static var _cache_frente: Dictionary = {}
static var _cache_costas: Dictionary = {}
static var _cache_sheet_frente: Dictionary = {}
static var _cache_sheet_costas: Dictionary = {}
static var _cache_pois: Dictionary = {}
static var _cache_clima: Dictionary = {}


static func flip_h_para_direcao(_variante: String, dir_x: int) -> bool:
	return dir_x < 0


static func _carregar_imagem_png(caminho: String) -> Image:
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


static func gerar_sheet(variante: String) -> Texture2D:
	if _cache_sheet_frente.has(variante):
		return _cache_sheet_frente[variante] as Texture2D
	if CAMINHOS_FRENTE.has(variante):
		var img := _carregar_imagem_png(String(CAMINHOS_FRENTE[variante]))
		if img != null:
			var tex := ImageTexture.create_from_image(img)
			_cache_sheet_frente[variante] = tex
			return tex
	var proc := _gerar_procedural(variante, false)
	_cache_sheet_frente[variante] = proc
	return proc


static func gerar_sheet_costas(variante: String) -> Texture2D:
	if _cache_sheet_costas.has(variante):
		return _cache_sheet_costas[variante] as Texture2D
	if CAMINHOS_COSTAS.has(variante):
		var img := _carregar_imagem_png(String(CAMINHOS_COSTAS[variante]))
		if img != null:
			var tex := ImageTexture.create_from_image(img)
			_cache_sheet_costas[variante] = tex
			return tex
	var proc := _gerar_procedural(variante, true)
	_cache_sheet_costas[variante] = proc
	return proc


static func gerar(variante: String) -> Texture2D:
	if _cache_frente.has(variante):
		return _cache_frente[variante] as Texture2D
	if CAMINHOS_FRENTE.has(variante):
		var img := _carregar_imagem_png(String(CAMINHOS_FRENTE[variante]))
		if img != null:
			var tex := _primeiro_quadro(img)
			_cache_frente[variante] = tex
			return tex
	var proc := _gerar_procedural(variante, false)
	_cache_frente[variante] = proc
	return proc


static func gerar_costas(variante: String) -> Texture2D:
	if _cache_costas.has(variante):
		return _cache_costas[variante] as Texture2D
	if CAMINHOS_COSTAS.has(variante):
		var img := _carregar_imagem_png(String(CAMINHOS_COSTAS[variante]))
		if img != null:
			var tex := _primeiro_quadro(img)
			_cache_costas[variante] = tex
			return tex
	var proc := _gerar_procedural(variante, true)
	_cache_costas[variante] = proc
	return proc


static func _gerar_procedural(variante: String, costas: bool) -> ImageTexture:
	var img := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	match variante:
		"lobo_cinzento":
			var p_esc := Color(0.24, 0.26, 0.30)
			var p_med := Color(0.46, 0.49, 0.54)
			var p_cla := Color(0.68, 0.70, 0.74)
			var olho := Color(0.96, 0.78, 0.24)
			var cont := Color(0.08, 0.09, 0.11)
			# Corpo e patas
			_rect(img, 7, 14, 16, 8, cont)
			_rect(img, 8, 15, 14, 6, p_med)
			_rect(img, 9, 15, 12, 2, p_esc)
			_rect(img, 10, 19, 10, 2, p_cla)
			# Cauda felpuda
			_rect(img, 3, 14, 5, 4, cont)
			_rect(img, 4, 15, 4, 2, p_esc)
			_rect(img, 3, 15, 2, 1, p_cla)
			# Patas
			for px: int in [9, 13, 18, 21]:
				_rect(img, px, 21, 3, 7, cont)
				_rect(img, px + 1, 21, 1, 6, p_esc)
			# Cabeça / Orelhas
			_rect(img, 20, 9, 8, 8, cont)
			_rect(img, 21, 10, 6, 6, p_med)
			_rect(img, 21, 7, 2, 3, cont)
			_rect(img, 25, 7, 2, 3, cont)
			_p(img, 22, 8, p_cla)
			_p(img, 25, 8, p_cla)
			if not costas:
				_rect(img, 26, 12, 4, 4, cont)
				_rect(img, 26, 13, 3, 2, p_cla)
				_p(img, 24, 12, olho)
				_p(img, 28, 15, Color(0.95, 0.94, 0.90))
		"javali_espinhos":
			var c_esc := Color(0.24, 0.17, 0.13)
			var c_med := Color(0.42, 0.30, 0.22)
			var c_esp := Color(0.68, 0.60, 0.42)
			var pres := Color(0.92, 0.88, 0.76)
			var cont := Color(0.08, 0.06, 0.05)
			# Corpo robusto
			_rect(img, 6, 12, 19, 12, cont)
			_rect(img, 7, 13, 17, 10, c_med)
			_rect(img, 8, 13, 15, 3, c_esc)
			# Espinhos dorsais
			for sx: int in [8, 11, 14, 17, 20]:
				_rect(img, sx, 9, 2, 4, cont)
				_p(img, sx, 10, c_esp)
				_p(img, sx + 1, 11, c_esp)
			# Patas curtas
			for px: int in [8, 12, 18, 21]:
				_rect(img, px, 23, 3, 5, cont)
				_rect(img, px + 1, 23, 1, 4, c_esc)
			if not costas:
				# Focinho e presas curvas
				_rect(img, 23, 15, 6, 6, cont)
				_rect(img, 24, 16, 4, 4, c_med.lightened(0.1))
				_p(img, 22, 15, Color(0.95, 0.36, 0.24))
				_rect(img, 26, 13, 2, 4, pres)
				_p(img, 27, 12, pres)
		_:
			# Fallback genérico
			_rect(img, 8, 8, 16, 18, Color(0.28, 0.42, 0.30))
			if not costas:
				_p(img, 12, 14, Color(0.95, 0.82, 0.30))
				_p(img, 19, 14, Color(0.95, 0.82, 0.30))
	img.resize(80, 80, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------- terreno e árvores da Floresta Sombria

const CAMINHO_TILESET_FLORESTA := "res://sprites/tilesets/forest_tileset.png"
const TILE_FLORESTA_PX := 32
const TILESET_FLORESTA_COLS := 8

static var _tileset_floresta_img: Image = null
static var _tileset_floresta_tentado: bool = false


static func _obter_tileset_floresta() -> Image:
	if _tileset_floresta_tentado:
		return _tileset_floresta_img
	_tileset_floresta_tentado = true
	var img := _carregar_imagem_png(CAMINHO_TILESET_FLORESTA)
	if img != null and not img.is_empty():
		_tileset_floresta_img = img
	return _tileset_floresta_img


static func _rect_tile_floresta(idx: int) -> Rect2i:
	var col := idx % TILESET_FLORESTA_COLS
	var row := idx / TILESET_FLORESTA_COLS
	return Rect2i(col * TILE_FLORESTA_PX, row * TILE_FLORESTA_PX, TILE_FLORESTA_PX, TILE_FLORESTA_PX)


static func gerar_chao_floresta(mapa: Caverna) -> ImageTexture:
	var ts := _obter_tileset_floresta()
	if ts != null:
		var t := TILE_FLORESTA_PX
		var img := Image.create_empty(mapa.largura * t, mapa.altura * t, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.059, 0.106, 0.075, 1.0))
		for cy in mapa.altura:
			for cx in mapa.largura:
				var tipo := mapa.get_celula(Vector2i(cx, cy))
				if tipo == Caverna.Celula.ROCHA:
					continue
				var dist_ped := Vector2(cx, cy).distance_to(Vector2(mapa.pedestal))
				var em_pedestal := dist_ped <= 3.6
				var eh_trilha := _eh_trilha_floresta(mapa, Vector2i(cx, cy))
				var hv := _hash(cx, cy, mapa.semente + 31)
				var tile_idx := 0
				if em_pedestal:
					if cx == mapa.pedestal.x and cy == mapa.pedestal.y:
						tile_idx = 14 # círculo rúnico sob o pedestal central
					elif dist_ped >= 2.8:
						tile_idx = 15 # borda do pedestal
					else:
						tile_idx = 12 if (hv % 3 != 0) else 13
				elif eh_trilha:
					tile_idx = 8 + (hv % 4) # 8..11 trilhas de terra
				else:
					var r := hv % 100
					if r < 34:
						tile_idx = 0
					elif r < 56:
						tile_idx = 1
					elif r < 70:
						tile_idx = 2
					elif r < 80:
						tile_idx = 3
					elif r < 88:
						tile_idx = 6
					elif r < 94:
						tile_idx = 7
					elif r < 97:
						tile_idx = 5
					else:
						tile_idx = 4
				var dst := Vector2i(cx * t, cy * t)
				img.blit_rect(ts, _rect_tile_floresta(tile_idx), dst)
				# Suavização orgânica nas bordas trilha <-> grama + sombra das copas das árvores (AO)
				var tree_n := mapa.get_celula(Vector2i(cx, cy - 1)) == Caverna.Celula.ROCHA
				var tree_s := mapa.get_celula(Vector2i(cx, cy + 1)) == Caverna.Celula.ROCHA
				var tree_w := mapa.get_celula(Vector2i(cx - 1, cy)) == Caverna.Celula.ROCHA
				var tree_e := mapa.get_celula(Vector2i(cx + 1, cy)) == Caverna.Celula.ROCHA
				var macro_v := 0.88 + NoiseUtil.fbm(float(cx) * 0.22, float(cy) * 0.22, 3) * 0.22
				var border_grass_n := eh_trilha and (not tree_n) and (not _eh_trilha_floresta(mapa, Vector2i(cx, cy - 1)))
				var border_grass_s := eh_trilha and (not tree_s) and (not _eh_trilha_floresta(mapa, Vector2i(cx, cy + 1)))
				var border_grass_w := eh_trilha and (not tree_w) and (not _eh_trilha_floresta(mapa, Vector2i(cx - 1, cy)))
				var border_grass_e := eh_trilha and (not tree_e) and (not _eh_trilha_floresta(mapa, Vector2i(cx + 1, cy)))
				for py in t:
					var s_n := (1.0 - float(py) / 12.0) * 0.54 if (tree_n and py < 12) else 0.0
					var s_s := (1.0 - float(t - 1 - py) / 6.0) * 0.30 if (tree_s and py >= t - 6) else 0.0
					for px in t:
						var cur := img.get_pixel(dst.x + px, dst.y + py)
						# Feather suave de musgo invadindo as bordas da trilha de terra
						if border_grass_n and py < 6:
							var f_g := (1.0 - float(py) / 6.0) * 0.72
							if NoiseUtil.hash01(dst.x + px, dst.y + py, 711) < f_g:
								cur = cur.lerp(ts.get_pixel(px, py), 0.78)
						elif border_grass_s and py >= t - 6:
							var f_g2 := (1.0 - float(t - 1 - py) / 6.0) * 0.72
							if NoiseUtil.hash01(dst.x + px, dst.y + py, 713) < f_g2:
								cur = cur.lerp(ts.get_pixel(px, py), 0.78)
						if border_grass_w and px < 6:
							var f_g3 := (1.0 - float(px) / 6.0) * 0.72
							if NoiseUtil.hash01(dst.x + px, dst.y + py, 719) < f_g3:
								cur = cur.lerp(ts.get_pixel(px, py), 0.78)
						elif border_grass_e and px >= t - 6:
							var f_g4 := (1.0 - float(t - 1 - px) / 6.0) * 0.72
							if NoiseUtil.hash01(dst.x + px, dst.y + py, 727) < f_g4:
								cur = cur.lerp(ts.get_pixel(px, py), 0.78)
						var s_w := (1.0 - float(px) / 8.0) * 0.40 if (tree_w and px < 8) else 0.0
						var s_e := (1.0 - float(t - 1 - px) / 7.0) * 0.36 if (tree_e and px >= t - 7) else 0.0
						var ao := maxf(maxf(s_n, s_s), maxf(s_w, s_e))
						var mult := macro_v * (1.0 - ao)
						img.set_pixel(dst.x + px, dst.y + py, Color(
							clampf(cur.r * mult, 0.0, 1.0),
							clampf(cur.g * mult, 0.0, 1.0),
							clampf(cur.b * mult * (1.0 + ao * 0.14), 0.0, 1.0),
							1.0
						))
				if not em_pedestal and not eh_trilha and (hv % 47 == 0):
					var deco := 28 if (hv % 3 == 0) else (29 if (hv % 3 == 1) else 31)
					img.blend_rect(ts, _rect_tile_floresta(deco), dst)
		return ImageTexture.create_from_image(img)

	var t_fb := Consts.ART_TILE
	var w := mapa.largura * t_fb
	var h := mapa.altura * t_fb
	var img_fb := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img_fb.fill(Color(0.030, 0.048, 0.036, 1.0))

	var pal_grama := [
		Color(0.088, 0.145, 0.086),
		Color(0.104, 0.168, 0.098),
		Color(0.076, 0.128, 0.078),
		Color(0.118, 0.184, 0.106),
	]
	var pal_trilha := [
		Color(0.168, 0.142, 0.104),
		Color(0.192, 0.160, 0.116),
		Color(0.146, 0.124, 0.092),
	]
	var pal_pedra := [
		Color(0.220, 0.235, 0.240),
		Color(0.182, 0.196, 0.205),
		Color(0.258, 0.270, 0.268),
	]

	for cy in mapa.altura:
		for cx in mapa.largura:
			var tipo := mapa.get_celula(Vector2i(cx, cy))
			if tipo == Caverna.Celula.ROCHA:
				continue
			var dist_ped := Vector2(cx, cy).distance_to(Vector2(mapa.pedestal))
			var em_pedestal := dist_ped <= 3.6
			var eh_trilha := _eh_trilha_floresta(mapa, Vector2i(cx, cy))
			var ox := cx * t_fb
			var oy := cy * t_fb
			for py in t_fb:
				for px in t_fb:
					var hval := _hash(cx * 31 + px, cy * 47 + py, mapa.semente)
					var cor: Color
					if em_pedestal:
						cor = pal_pedra[hval % pal_pedra.size()]
						if (px == 0 or py == 0) and hval % 3 == 0:
							cor = cor.darkened(0.24)
					elif eh_trilha:
						cor = pal_trilha[hval % pal_trilha.size()]
						if hval % 19 == 0:
							cor = pal_grama[0]
					else:
						cor = pal_grama[hval % pal_grama.size()]
						if hval % 23 == 0:
							cor = Color(0.155, 0.225, 0.128) # tufo de musgo claro
						elif hval % 67 == 0:
							cor = Color(0.240, 0.200, 0.130) # folha seca
					img_fb.set_pixel(ox + px, oy + py, cor)
	return ImageTexture.create_from_image(img_fb)


static func gerar_arvores_floresta(mapa: Caverna) -> ImageTexture:
	var ts := _obter_tileset_floresta()
	if ts != null:
		var t := TILE_FLORESTA_PX
		var img := Image.create_empty(mapa.largura * t, mapa.altura * t, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for cy in mapa.altura:
			for cx in mapa.largura:
				var tipo := mapa.get_celula(Vector2i(cx, cy))
				var dst := Vector2i(cx * t, cy * t)
				var hv := _hash(cx, cy, mapa.semente + 73)
				if tipo == Caverna.Celula.ROCHA:
					var open_s := mapa.get_celula(Vector2i(cx, cy + 1)) != Caverna.Celula.ROCHA
					var open_n := mapa.get_celula(Vector2i(cx, cy - 1)) != Caverna.Celula.ROCHA
					var open_w := mapa.get_celula(Vector2i(cx - 1, cy)) != Caverna.Celula.ROCHA
					var open_e := mapa.get_celula(Vector2i(cx + 1, cy)) != Caverna.Celula.ROCHA
					var tile_idx := 16
					if open_s:
						tile_idx = 20 if (hv % 3 == 0) else 19
					elif open_n:
						tile_idx = 21
					elif open_w:
						tile_idx = 22
					elif open_e:
						tile_idx = 23
					else:
						tile_idx = 16 + (hv % 3)
					img.blit_rect(ts, _rect_tile_floresta(tile_idx), dst)
				elif tipo == Caverna.Celula.ESTALAGMITE:
					var obs_tiles := [24, 25, 26, 27, 30]
					var oidx: int = obs_tiles[hv % obs_tiles.size()]
					img.blend_rect(ts, _rect_tile_floresta(oidx), dst)
		return ImageTexture.create_from_image(img)

	var t_fb := Consts.ART_TILE
	var w := mapa.largura * t_fb
	var h := mapa.altura * t_fb
	var img_fb := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img_fb.fill(Color(0, 0, 0, 0))

	var copa_esc := Color(0.036, 0.068, 0.044, 1.0)
	var copa_med := Color(0.058, 0.106, 0.064, 1.0)
	var copa_cla := Color(0.088, 0.152, 0.086, 1.0)
	var tronco := Color(0.118, 0.082, 0.056, 1.0)
	var pedra_obs := Color(0.180, 0.200, 0.195, 1.0)

	for cy in mapa.altura:
		for cx in mapa.largura:
			var tipo := mapa.get_celula(Vector2i(cx, cy))
			var ox := cx * t_fb
			var oy := cy * t_fb
			if tipo == Caverna.Celula.ROCHA:
				for py in t_fb:
					for px in t_fb:
						var hv := _hash(cx * 17 + px, cy * 29 + py, mapa.semente + 11)
						var cor := copa_esc
						var dist_c := Vector2(px - 7.5, py - 6.5).length()
						if dist_c < 5.2:
							cor = copa_cla if (hv % 3 == 0 and py < 8) else copa_med
						elif dist_c < 7.2:
							cor = copa_med if hv % 2 == 0 else copa_esc
						if py >= 12 and px >= 6 and px <= 9 and mapa.get_celula(Vector2i(cx, cy + 1)) == Caverna.Celula.CHAO:
							cor = tronco
						img_fb.set_pixel(ox + px, oy + py, cor)
			elif tipo == Caverna.Celula.ESTALAGMITE:
				_rect(img_fb, ox + 3, oy + 5, 10, 8, pedra_obs.darkened(0.35))
				_rect(img_fb, ox + 4, oy + 6, 8, 6, pedra_obs)
				_rect(img_fb, ox + 4, oy + 5, 6, 2, copa_cla)
	return ImageTexture.create_from_image(img_fb)


static func _eh_trilha_floresta(mapa: Caverna, c: Vector2i) -> bool:
	# Células de corredores mais estreitos (com vizinho rocha a 1 ou 2 tiles) viram trilhas de terra
	var rochas := 0
	for dy in range(-1, 2):
		for dx in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			if mapa.get_celula(c + Vector2i(dx, dy)) == Caverna.Celula.ROCHA:
				rochas += 1
	return rochas >= 2 and rochas <= 5


# ---------------------------------------------------------------- sprites de POIs da Floresta

const POI_SPRITE_PATHS := {
	"pedestal": "res://sprites/environment/pois/poi_pedestal.png",
	"carcaca_wyvern": "res://sprites/environment/pois/poi_carcaca.png",
	"fonte_descanso": "res://sprites/environment/pois/poi_fonte.png",
	"esqueleto_aventureiro": "res://sprites/environment/pois/poi_esqueleto.png",
	"fogueira_floresta": "res://sprites/environment/pois/poi_fogueira.png",
	"armadilha_urso": "res://sprites/environment/pois/poi_armadilha_urso.png",
}


static func textura_poi_floresta(tipo: String) -> ImageTexture:
	if _cache_pois.has(tipo):
		return _cache_pois[tipo] as ImageTexture
	if POI_SPRITE_PATHS.has(tipo):
		var path: String = POI_SPRITE_PATHS[tipo]
		var res: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
		var img_hd: Image = res.get_image() if res != null else null
		if img_hd == null:
			var abs_p := ProjectSettings.globalize_path(path)
			if FileAccess.file_exists(abs_p):
				img_hd = Image.load_from_file(abs_p)
		if img_hd != null and not img_hd.is_empty():
			var tex_hd := ImageTexture.create_from_image(img_hd)
			_cache_pois[tipo] = tex_hd
			return tex_hd
	var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	match tipo:
		"pedestal":
			_rect(img, 3, 11, 10, 4, Color(0.24, 0.26, 0.28))
			_rect(img, 4, 5, 8, 7, Color(0.36, 0.39, 0.42))
			_rect(img, 5, 6, 6, 5, Color(0.26, 0.30, 0.34))
			_rect(img, 6, 7, 4, 2, Color(0.68, 0.38, 0.92)) # runa púrpura
			_rect(img, 3, 3, 10, 2, Color(0.46, 0.50, 0.54))
			_p(img, 7, 4, Color(0.86, 0.62, 1.0))
			_p(img, 8, 4, Color(0.86, 0.62, 1.0))
		"carcaca_wyvern":
			# Carcaça com ossos e carne fresca avermelhada
			_rect(img, 2, 8, 12, 6, Color(0.32, 0.10, 0.10))
			_rect(img, 3, 7, 10, 5, Color(0.62, 0.18, 0.16))
			_rect(img, 4, 8, 6, 3, Color(0.78, 0.28, 0.24))
			# Costelas / ossos
			_rect(img, 4, 6, 2, 5, Color(0.86, 0.82, 0.72))
			_rect(img, 8, 6, 2, 5, Color(0.86, 0.82, 0.72))
			_rect(img, 11, 8, 3, 2, Color(0.86, 0.82, 0.72))
		"fonte_descanso":
			# Fonte / Altar de água cristalina azul-turquesa
			_rect(img, 2, 9, 12, 5, Color(0.32, 0.36, 0.40))
			_rect(img, 3, 7, 10, 5, Color(0.46, 0.52, 0.56))
			_rect(img, 4, 8, 8, 3, Color(0.28, 0.74, 0.88))
			_rect(img, 6, 4, 4, 5, Color(0.50, 0.56, 0.60))
			_p(img, 7, 6, Color(0.68, 0.94, 1.0))
			_p(img, 8, 8, Color(0.76, 0.98, 1.0))
		"esqueleto_aventureiro":
			# Esqueleto com elmo/bolsa
			_rect(img, 3, 10, 10, 3, Color(0.78, 0.74, 0.64))
			_rect(img, 5, 6, 5, 4, Color(0.88, 0.84, 0.74))
			_p(img, 6, 8, Color(0.10, 0.10, 0.12))
			_p(img, 8, 8, Color(0.10, 0.10, 0.12))
			_rect(img, 10, 8, 4, 4, Color(0.44, 0.30, 0.18)) # bolsa de couro
			_p(img, 11, 9, Color(0.92, 0.76, 0.28)) # fivela dourada
		"fogueira_floresta":
			_rect(img, 3, 10, 10, 4, Color(0.28, 0.18, 0.10))
			_rect(img, 5, 6, 6, 5, Color(0.92, 0.44, 0.14))
			_rect(img, 6, 4, 4, 5, Color(0.98, 0.76, 0.24))
		"armadilha_urso":
			_rect(img, 2, 6, 12, 6, Color(0.18, 0.19, 0.22))
			_rect(img, 3, 7, 10, 4, Color(0.42, 0.44, 0.48))
			_rect(img, 5, 8, 6, 2, Color(0.24, 0.25, 0.28))
			for tx: int in [3, 6, 9, 12]:
				_p(img, tx, 6, Color(0.82, 0.84, 0.88))
				_p(img, tx, 11, Color(0.82, 0.84, 0.88))
		_:
			_rect(img, 4, 4, 8, 8, Color(0.55, 0.55, 0.55))
	var tex := ImageTexture.create_from_image(img)
	_cache_pois[tipo] = tex
	return tex


# ---------------------------------------------------------------- ícones 16x16 de ciclo dia/noite (HUD)

static func icone_horario(fase_id: String) -> ImageTexture:
	if _cache_clima.has(fase_id):
		return _cache_clima[fase_id] as ImageTexture
	var mapa_px: Array = []
	var cores: Dictionary = {}
	match fase_id:
		"neblina":
			cores = {"K": Color("#2a3b47"), "1": Color("#b8d4e3"), "2": Color("#e8f4fa"), "3": Color("#f5d76e")}
			mapa_px = [
				"................",
				"......333.......",
				".....33333......",
				".....33333......",
				"....KKKKKKK.....",
				"..KK1122211KK...",
				".K11222222211K..",
				".K11111111111K..",
				"..KKKKKKKKKKK...",
				"................",
				"..KKKKKKKKKKKK..",
				".K222222222222K.",
				"..KKKKKKKKKKKK..",
				"....KKKKKKKK....",
				"...K11111111K...",
				"....KKKKKKKK....",
			]
		"dia":
			cores = {"K": Color("#6b3f0c"), "1": Color("#f5b82e"), "2": Color("#fff08a")}
			mapa_px = [
				".......KK.......",
				".......11.......",
				"..K...KKKK...K..",
				"...1.K1221K.1...",
				"....K122221K....",
				"...K12222221K...",
				"K1.K12222221K.1K",
				"K1.K12222221K.1K",
				"...K12222221K...",
				"....K122221K....",
				"...1.K1221K.1...",
				"..K...KKKK...K..",
				".......11.......",
				".......KK.......",
				"................",
				"................",
			]
		"crepusculo":
			cores = {"K": Color("#381e36"), "1": Color("#e06b42"), "2": Color("#f6b25b"), "3": Color("#7c4d8a")}
			mapa_px = [
				"................",
				".......33.......",
				"....33....33....",
				".....KKKKKK.....",
				"...KK112211KK...",
				"..K1122222211K..",
				"..K1222222221K..",
				".K111111111111K.",
				"KKKKKKKKKKKKKKKK",
				"K33333333333333K",
				"K33311111111333K",
				"KKKKKKKKKKKKKKKK",
				"................",
				"................",
				"................",
				"................",
			]
		_:
			# noite (Lua)
			cores = {"K": Color("#1b2136"), "1": Color("#9db4e6"), "2": Color("#e4eeff")}
			mapa_px = [
				"................",
				".....KKKKKK.....",
				"...KK11221K.....",
				"..K112221K......",
				".K112211K....2..",
				".K12211K........",
				".K12211K........",
				".K11221K...2....",
				".K112211K.......",
				"..K112211KK.....",
				"...KK112211K....",
				".....KKKKKK.....",
				"................",
				"................",
				"................",
				"................",
			]
	var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in mini(16, mapa_px.size()):
		var linha: String = String(mapa_px[y])
		for x in mini(16, linha.length()):
			var ch := linha.substr(x, 1)
			if cores.has(ch):
				img.set_pixel(x, y, cores[ch])
	var tex := ImageTexture.create_from_image(img)
	_cache_clima[fase_id] = tex
	return tex


# ---------------------------------------------------------------- utilitários de desenho

static func _p(img: Image, x: int, y: int, cor: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	img.set_pixel(x, y, cor)


static func _rect(img: Image, x: int, y: int, w: int, h: int, cor: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			_p(img, xx, yy, cor)


static func _hash(x: int, y: int, s: int) -> int:
	var n := (x * 374761393 + y * 668265263 + s * 1442695041) & 0x7FFFFFFF
	n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
	return n ^ (n >> 16)

class_name FlorestaArt
extends RefCounted
## Pixel art do Andar 2 ("Floresta Sombria"):
## - Carrega os sprites de res://sprites/enemies/map_2/ com recorte de fundo branco por flood-fill
## - Sprites procedurais para Lobo Cinzento e Javali de Espinhos
## - Texturas de chão da floresta, copa densa das árvores, POIs (Pedestal, Carcaça, Fonte, Esqueleto, Armadilha de Urso)
## - Ícones 16x16 de horário (Neblina, Dia, Crepúsculo, Noite) para o HUD.

const CAMINHOS_FRENTE := {
	"wyvern_noturno": "res://sprites/enemies/map_2/wyvern.jpg",
	"predador_lunar": "res://sprites/enemies/map_2/werewolf.jpg",
	"espectro_bosque": "res://sprites/enemies/map_2/Woodland_Specter.jpg",
	"cacador_sem_rosto": "res://sprites/enemies/map_2/Faceless_Hunter.jpg",
	"ente_jovem": "res://sprites/enemies/map_2/Young_Treant.jpg",
}

const CAMINHOS_COSTAS := {
	"wyvern_noturno": "res://sprites/enemies/map_2/Wyvern_back.jpg",
	"predador_lunar": "res://sprites/enemies/map_2/werewolf_back.jpg",
	"espectro_bosque": "res://sprites/enemies/map_2/Woodland_Specter_back.jpg",
	"cacador_sem_rosto": "res://sprites/enemies/map_2/Faceless_Hunter_back.jpg",
	"ente_jovem": "res://sprites/enemies/map_2/Young_Treant_back.jpg",
}

static var _cache_frente: Dictionary = {}
static var _cache_costas: Dictionary = {}
static var _cache_pois: Dictionary = {}
static var _cache_clima: Dictionary = {}


static func flip_h_para_direcao(_variante: String, dir_x: int) -> bool:
	return dir_x < 0


static func gerar(variante: String) -> Texture2D:
	if _cache_frente.has(variante):
		return _cache_frente[variante] as Texture2D
	if CAMINHOS_FRENTE.has(variante):
		var tam := 112 if variante == "wyvern_noturno" else (96 if variante == "cacador_sem_rosto" or variante == "predador_lunar" else 88)
		var tex := _carregar_recortado(String(CAMINHOS_FRENTE[variante]), tam)
		if tex != null:
			_cache_frente[variante] = tex
			return tex
	var proc := _gerar_procedural(variante, false)
	_cache_frente[variante] = proc
	return proc


static func gerar_costas(variante: String) -> Texture2D:
	if _cache_costas.has(variante):
		return _cache_costas[variante] as Texture2D
	if CAMINHOS_COSTAS.has(variante):
		var tam := 112 if variante == "wyvern_noturno" else (96 if variante == "cacador_sem_rosto" or variante == "predador_lunar" else 88)
		var tex := _carregar_recortado(String(CAMINHOS_COSTAS[variante]), tam)
		if tex != null:
			_cache_costas[variante] = tex
			return tex
	var proc := _gerar_procedural(variante, true)
	_cache_costas[variante] = proc
	return proc


static func _carregar_recortado(caminho: String, tamanho_alvo: int) -> Texture2D:
	var img: Image = null
	var abs_p := ProjectSettings.globalize_path(caminho)
	if FileAccess.file_exists(abs_p):
		img = Image.load_from_file(abs_p)
	elif ResourceLoader.exists(caminho):
		var res := ResourceLoader.load(caminho)
		if res is Texture2D:
			img = (res as Texture2D).get_image()
	if img == null or img.is_empty():
		return null
	img.convert(Image.FORMAT_RGBA8)
	# Reduz primeiro com NEAREST para tamanho pixel-art gerenciável antes do flood-fill (rápido e nítido)
	var lado_proc := clampi(tamanho_alvo * 2, 128, 256)
	if img.get_width() > lado_proc or img.get_height() > lado_proc:
		img.resize(lado_proc, lado_proc, Image.INTERPOLATE_NEAREST)
	_remover_fundo_branco_bordas(img)
	# Recorta padding transparente mantendo aspecto quadrado centralizado
	var usado := img.get_used_rect()
	if usado.size.x > 0 and usado.size.y > 0:
		var lado := maxi(usado.size.x, usado.size.y)
		var pad := maxi(2, int(lado * 0.04))
		var quad := Image.create_empty(lado + pad * 2, lado + pad * 2, false, Image.FORMAT_RGBA8)
		quad.fill(Color(0, 0, 0, 0))
		var ox := pad + int((lado - usado.size.x) * 0.5)
		var oy := pad + int((lado - usado.size.y) * 0.5)
		quad.blit_rect(img, usado, Vector2i(ox, oy))
		img = quad
	if img.get_width() != tamanho_alvo or img.get_height() != tamanho_alvo:
		img.resize(tamanho_alvo, tamanho_alvo, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)


static func _remover_fundo_branco_bordas(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	if w <= 0 or h <= 0:
		return
	var visitado := PackedByteArray()
	visitado.resize(w * h)
	visitado.fill(0)
	var fila := PackedInt32Array()
	var sementes: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(w - 1, 0),
		Vector2i(0, h - 1), Vector2i(w - 1, h - 1),
		Vector2i(int(w * 0.5), 0), Vector2i(int(w * 0.5), h - 1),
		Vector2i(0, int(h * 0.5)), Vector2i(w - 1, int(h * 0.5)),
	]
	for s: Vector2i in sementes:
		var idx := s.y * w + s.x
		if visitado[idx] == 0 and _eh_pixel_fundo_claro(img.get_pixel(s.x, s.y)):
			visitado[idx] = 1
			fila.append(idx)
	var head := 0
	while head < fila.size():
		var cur := fila[head]
		head += 1
		var cx := cur % w
		var cy := int(cur / w)
		img.set_pixel(cx, cy, Color(0, 0, 0, 0))
		for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var nx := cx + d.x
			var ny := cy + d.y
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var nidx := ny * w + nx
			if visitado[nidx] != 0:
				continue
			if _eh_pixel_fundo_claro(img.get_pixel(nx, ny)):
				visitado[nidx] = 1
				fila.append(nidx)


static func _eh_pixel_fundo_claro(c: Color) -> bool:
	if c.a < 0.1:
		return true
	var min_rgb := minf(c.r, minf(c.g, c.b))
	var max_rgb := maxf(c.r, maxf(c.g, c.b))
	return min_rgb >= 0.80 and (max_rgb - min_rgb) <= 0.14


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

static func gerar_chao_floresta(mapa: Caverna) -> ImageTexture:
	var t := Consts.ART_TILE
	var w := mapa.largura * t
	var h := mapa.altura * t
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.030, 0.048, 0.036, 1.0))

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
			var ox := cx * t
			var oy := cy * t
			for py in t:
				for px in t:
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
					img.set_pixel(ox + px, oy + py, cor)
	return ImageTexture.create_from_image(img)


static func gerar_arvores_floresta(mapa: Caverna) -> ImageTexture:
	var t := Consts.ART_TILE
	var w := mapa.largura * t
	var h := mapa.altura * t
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	var copa_esc := Color(0.036, 0.068, 0.044, 1.0)
	var copa_med := Color(0.058, 0.106, 0.064, 1.0)
	var copa_cla := Color(0.088, 0.152, 0.086, 1.0)
	var tronco := Color(0.118, 0.082, 0.056, 1.0)
	var pedra_obs := Color(0.180, 0.200, 0.195, 1.0)

	for cy in mapa.altura:
		for cx in mapa.largura:
			var tipo := mapa.get_celula(Vector2i(cx, cy))
			var ox := cx * t
			var oy := cy * t
			if tipo == Caverna.Celula.ROCHA:
				# Árvores densas dark fantasy
				for py in t:
					for px in t:
						var hv := _hash(cx * 17 + px, cy * 29 + py, mapa.semente + 11)
						var cor := copa_esc
						var dist_c := Vector2(px - 7.5, py - 6.5).length()
						if dist_c < 5.2:
							cor = copa_cla if (hv % 3 == 0 and py < 8) else copa_med
						elif dist_c < 7.2:
							cor = copa_med if hv % 2 == 0 else copa_esc
						if py >= 12 and px >= 6 and px <= 9 and mapa.get_celula(Vector2i(cx, cy + 1)) == Caverna.Celula.CHAO:
							cor = tronco
						img.set_pixel(ox + px, oy + py, cor)
			elif tipo == Caverna.Celula.ESTALAGMITE:
				# Tronco caído / pedra com musgo bloqueando célula isolada
				_rect(img, ox + 3, oy + 5, 10, 8, pedra_obs.darkened(0.35))
				_rect(img, ox + 4, oy + 6, 8, 6, pedra_obs)
				_rect(img, ox + 4, oy + 5, 6, 2, copa_cla)
	return ImageTexture.create_from_image(img)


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

static func textura_poi_floresta(tipo: String) -> ImageTexture:
	if _cache_pois.has(tipo):
		return _cache_pois[tipo] as ImageTexture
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

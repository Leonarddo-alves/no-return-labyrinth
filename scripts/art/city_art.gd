class_name CityArt
extends RefCounted
## Arte procedural em pixel art Dark Fantasy para o Hub da Cidade (escala 2x):
## piso de terra/paralelepípedos, muralha, Taverna, Mercador & Baú, Cemitério,
## Portão do Labirinto, braseiros e névoa espectral.

static var _cache_piso: ImageTexture
static var _cache_taverna: ImageTexture
static var _cache_mercador: ImageTexture
static var _cache_cemiterio: ImageTexture
static var _cache_portao: ImageTexture
static var _cache_braseiro: ImageTexture
static var _cache_nevoa: ImageTexture


static func gerar_piso_cidade() -> ImageTexture:
	if _cache_piso != null:
		return _cache_piso
	var w := 640
	var h := 410
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)

	# 1. Fundo externo e muralha de pedra
	for y in h:
		for x in w:
			var n := NoiseUtil.fbm(float(x) * 0.06, float(y) * 0.06, 17)
			var h0 := NoiseUtil.hash01(x, y, 31)
			var dentro_patio := x >= 38 and x < w - 38 and y >= 44 and y < h - 44
			var na_muralha := (x >= 26 and x < w - 26 and y >= 32 and y < h - 32) and not dentro_patio

			if not dentro_patio and not na_muralha:
				# Terra escura / floresta fora das muralhas
				var cor_fora := Color(0.055, 0.064, 0.062).lerp(Color(0.085, 0.095, 0.080), n)
				if h0 > 0.86:
					cor_fora = cor_fora.lightened(0.08)
				img.set_pixel(x, y, cor_fora)
			elif na_muralha:
				# Blocos de pedra da muralha com argamassa
				var bx := floori(float(x) / 10.0)
				var by := floori(float(y) / 6.0)
				var offset := 5 if (by % 2 == 1) else 0
				var borda_bloco := ((x + offset) % 10 == 0) or (y % 6 == 0)
				var base_m := Color(0.185, 0.178, 0.172).lerp(Color(0.240, 0.232, 0.218), NoiseUtil.hash01(bx, by, 53))
				if borda_bloco:
					base_m = base_m.darkened(0.45)
				elif n > 0.68:
					base_m = base_m.lerp(Color(0.11, 0.17, 0.12), 0.45) # musgo
				img.set_pixel(x, y, base_m)
			else:
				# Pátio interno: terra batida + pedregulho + grama sombria nas bordas
				var cor_terra := Color(0.132, 0.120, 0.106).lerp(Color(0.168, 0.150, 0.128), n)
				if h0 > 0.90:
					cor_terra = Color(0.215, 0.200, 0.178)
				elif h0 < 0.08:
					cor_terra = cor_terra.darkened(0.22)
				# Manchas sutis de grama úmida longe dos caminhos
				if n > 0.64 and (x < 170 or x > 470 or y < 110 or y > 300):
					cor_terra = cor_terra.lerp(Color(0.105, 0.145, 0.102), 0.42)
				img.set_pixel(x, y, cor_terra)

	# 2. Caminhos de paralelepípedos ligando Praça Central (320, 205) às 4 áreas
	# Eixos principais e ramais até Taverna (130, 125), Mercador (510, 125), Cemitério (130, 285), Portão (510, 285)
	_pintar_caminho_pedra(img, Rect2i(110, 191, 420, 28)) # avenida horizontal central
	_pintar_caminho_pedra(img, Rect2i(306, 98, 28, 214))  # avenida vertical central
	_pintar_caminho_pedra(img, Rect2i(118, 114, 198, 22)) # ramal Taverna
	_pintar_caminho_pedra(img, Rect2i(324, 114, 198, 22)) # ramal Mercador
	_pintar_caminho_pedra(img, Rect2i(118, 274, 198, 22)) # ramal Cemitério
	_pintar_caminho_pedra(img, Rect2i(324, 274, 198, 22)) # ramal Portão
	_pintar_caminho_pedra(img, Rect2i(118, 124, 22, 162)) # ligação lateral oeste
	_pintar_caminho_pedra(img, Rect2i(500, 124, 22, 162)) # ligação lateral leste

	# 3. Praça Central octogonal em lajes de pedra
	var cx := 320
	var cy := 205
	for dy in range(-44, 45):
		for dx in range(-44, 45):
			var dist := Vector2(dx, dy).length()
			var manh := absi(dx) + absi(dy)
			if dist <= 43.0 and manh <= 58:
				var px := cx + dx
				var py := cy + dy
				var borda_ext := dist >= 39.5 or manh >= 55
				var junta := (px % 8 == 0) or (py % 8 == 0)
				var base_p := Color(0.245, 0.232, 0.208).lerp(Color(0.295, 0.278, 0.248), NoiseUtil.hash01(floori(float(px) / 8.0), floori(float(py) / 8.0), 71))
				if borda_ext:
					base_p = Color(0.320, 0.295, 0.245)
				elif junta:
					base_p = base_p.darkened(0.32)
				img.set_pixel(px, py, base_p)

	# Pedestal de pedra da fonte/braseiro central
	PixelArt._elipse(img, cx, cy, 13.0, 11.0, Color(0.15, 0.14, 0.13, 1.0))
	PixelArt._elipse(img, cx, cy, 10.5, 9.0, Color(0.30, 0.28, 0.25, 1.0))
	PixelArt._elipse(img, cx, cy, 7.2, 6.0, Color(0.14, 0.22, 0.26, 1.0))
	PixelArt._elipse(img, cx, cy - 1, 4.0, 3.0, Color(0.24, 0.36, 0.42, 1.0))

	# 4. Pátios específicos das 4 áreas (piso diferenciado sob cada estrutura)
	_pintar_patio_area(img, Vector2i(130, 125), 48, 34, Color(0.21, 0.16, 0.11), true)   # Taverna (madeira/pedra quente)
	_pintar_patio_area(img, Vector2i(510, 125), 48, 34, Color(0.22, 0.20, 0.15), true)   # Mercador (lajes claras)
	_pintar_patio_area(img, Vector2i(130, 285), 50, 36, Color(0.10, 0.12, 0.13), false)  # Cemitério (terra úmida escura)
	_pintar_patio_area(img, Vector2i(510, 285), 50, 36, Color(0.15, 0.15, 0.19), true)   # Portão (pedra rúnica)

	_cache_piso = ImageTexture.create_from_image(img)
	return _cache_piso


static func _pintar_caminho_pedra(img: Image, r: Rect2i) -> void:
	for y in range(r.position.y, r.position.y + r.size.y):
		for x in range(r.position.x, r.position.x + r.size.x):
			if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
				continue
			var eh_borda := (x == r.position.x or x == r.position.x + r.size.x - 1
				or y == r.position.y or y == r.position.y + r.size.y - 1)
			var by := floori(float(y) / 5.0)
			var bx := floori(float(x + (3 if (by % 2 == 1) else 0)) / 6.0)
			var junta := ((x + (3 if (by % 2 == 1) else 0)) % 6 == 0) or (y % 5 == 0)
			var cor := Color(0.225, 0.212, 0.192).lerp(Color(0.275, 0.258, 0.232), NoiseUtil.hash01(bx, by, 89))
			if eh_borda:
				cor = cor.darkened(0.36)
			elif junta:
				cor = cor.darkened(0.28)
			img.set_pixel(x, y, cor)


static func _pintar_patio_area(img: Image, centro: Vector2i, rx: int, ry: int, cor_base: Color, com_pedra: bool) -> void:
	for dy in range(-ry, ry + 1):
		for dx in range(-rx, rx + 1):
			var px := centro.x + dx
			var py := centro.y + dy
			if px < 0 or py < 0 or px >= img.get_width() or py >= img.get_height():
				continue
			var d := Vector2(float(dx) / float(rx), float(dy) / float(ry)).length()
			if d > 1.0:
				continue
			var cor := cor_base.lerp(cor_base.lightened(0.14), NoiseUtil.hash01(floori(float(px) / 5.0), floori(float(py) / 5.0), 101))
			if com_pedra and (px % 7 == 0 or py % 6 == 0):
				cor = cor.darkened(0.24)
			elif d > 0.90:
				cor = cor.darkened(0.28)
			img.set_pixel(px, py, cor)


# ---------------------------------------------------------------- estruturas dos 4 pontos

static func gerar_taverna() -> ImageTexture:
	if _cache_taverna != null:
		return _cache_taverna
	var w := 112
	var h := 78
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# Sombra no solo
	PixelArt._fill(img, 10, 56, 92, 14, Color(0.02, 0.02, 0.03, 0.55))

	# Fachada principal em madeira quente / reboco escuro
	PixelArt._fill(img, 16, 26, 72, 36, Color(0.34, 0.24, 0.16, 1.0))
	# Base de pedra
	PixelArt._fill(img, 16, 54, 72, 8, Color(0.24, 0.22, 0.21, 1.0))
	# Vigas de enxaimel (madeira escura)
	var viga := Color(0.18, 0.11, 0.07, 1.0)
	PixelArt._fill(img, 16, 26, 72, 3, viga)
	PixelArt._fill(img, 16, 40, 72, 3, viga)
	for vx in [16, 34, 52, 70, 85]:
		PixelArt._fill(img, vx, 26, 3, 36, viga)

	# Telhado inclinado escuro com telhas
	for ry in 24:
		var recuo := maxi(0, 12 - int(ry * 0.65))
		var cor_telha := Color(0.26, 0.14, 0.12, 1.0) if (ry % 3 != 0) else Color(0.18, 0.09, 0.08, 1.0)
		PixelArt._fill(img, 8 + recuo, 4 + ry, 88 - recuo * 2, 1, cor_telha)
	# Chaminé de pedra
	PixelArt._fill(img, 70, 2, 10, 16, Color(0.28, 0.26, 0.25, 1.0))
	PixelArt._fill(img, 69, 2, 12, 2, Color(0.38, 0.35, 0.33, 1.0))

	# Porta de carvalho com arco
	PixelArt._fill(img, 45, 42, 14, 20, Color(0.22, 0.13, 0.07, 1.0))
	PixelArt._fill(img, 47, 44, 10, 18, Color(0.29, 0.17, 0.09, 1.0))
	PixelArt._pintar(img, 55, 53, Color(0.86, 0.68, 0.28, 1.0)) # maçaneta dourada

	# Duas janelas iluminadas em âmbar acolhedor
	for jx in [22, 66]:
		PixelArt._fill(img, jx, 30, 14, 10, viga)
		PixelArt._fill(img, jx + 2, 32, 10, 6, Color(0.96, 0.72, 0.28, 1.0))
		PixelArt._fill(img, jx + 6, 32, 2, 6, viga)
		PixelArt._fill(img, jx + 2, 34, 10, 1, viga)

	# Placa pendurada da Taverna (à direita)
	PixelArt._fill(img, 88, 32, 14, 2, Color(0.20, 0.20, 0.22, 1.0))
	PixelArt._fill(img, 91, 35, 11, 10, Color(0.38, 0.25, 0.13, 1.0))
	PixelArt._fill(img, 93, 37, 7, 6, Color(0.92, 0.76, 0.38, 1.0)) # ícone caneca

	# Barris de carvalho na frente esquerda
	for bx in [20, 31]:
		PixelArt._fill(img, bx, 52, 9, 12, Color(0.38, 0.23, 0.12, 1.0))
		PixelArt._fill(img, bx, 54, 9, 1, Color(0.20, 0.20, 0.22, 1.0))
		PixelArt._fill(img, bx, 60, 9, 1, Color(0.20, 0.20, 0.22, 1.0))
		PixelArt._fill(img, bx + 2, 53, 2, 10, Color(0.48, 0.31, 0.17, 1.0))

	_cache_taverna = ImageTexture.create_from_image(img)
	return _cache_taverna


static func gerar_mercador() -> ImageTexture:
	if _cache_mercador != null:
		return _cache_mercador
	var w := 112
	var h := 78
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# Sombra
	PixelArt._fill(img, 10, 56, 92, 14, Color(0.02, 0.02, 0.03, 0.55))

	# Postes da tenda
	var madeira := Color(0.28, 0.18, 0.10, 1.0)
	PixelArt._fill(img, 14, 18, 4, 44, madeira)
	PixelArt._fill(img, 76, 18, 4, 44, madeira)

	# Fundo sombreado interno da tenda
	PixelArt._fill(img, 18, 28, 58, 30, Color(0.12, 0.10, 0.10, 0.92))

	# Toldo listrado vinho e ocre envelhecido
	for y in range(8, 30):
		for x in range(10, 84):
			var faixa := (floori(float(x - 10) / 8.0) % 2) == 0
			var cor := Color(0.52, 0.16, 0.15, 1.0) if faixa else Color(0.74, 0.58, 0.34, 1.0)
			if y > 26:
				cor = cor.darkened(0.28)
			elif y < 12:
				cor = cor.lightened(0.10)
			img.set_pixel(x, y, cor)

	# Balcão de madeira com itens/frascos
	PixelArt._fill(img, 16, 44, 62, 18, Color(0.36, 0.24, 0.13, 1.0))
	PixelArt._fill(img, 15, 42, 64, 4, Color(0.46, 0.32, 0.18, 1.0))
	# Frascos/poções/espada expostos no balcão
	PixelArt._fill(img, 24, 37, 4, 5, Color(0.84, 0.24, 0.24, 1.0))
	PixelArt._fill(img, 32, 37, 4, 5, Color(0.34, 0.74, 0.44, 1.0))
	PixelArt._fill(img, 42, 39, 14, 2, Color(0.72, 0.74, 0.78, 1.0))
	PixelArt._fill(img, 60, 36, 8, 6, Color(0.82, 0.70, 0.44, 1.0))

	# Caixotes empilhados à esquerda
	PixelArt._fill(img, 6, 48, 12, 12, Color(0.42, 0.29, 0.16, 1.0))
	PixelArt._fill(img, 7, 49, 10, 10, Color(0.32, 0.21, 0.11, 1.0))

	# Baú metálico persistente visível à direita (ferro escuro + ouro)
	PixelArt._fill(img, 82, 44, 22, 18, Color(0.24, 0.22, 0.25, 1.0))
	PixelArt._fill(img, 84, 46, 18, 14, Color(0.34, 0.24, 0.14, 1.0))
	PixelArt._fill(img, 82, 50, 22, 2, Color(0.82, 0.64, 0.26, 1.0)) # faixa dourada
	PixelArt._fill(img, 91, 49, 4, 6, Color(0.95, 0.78, 0.34, 1.0))  # fecho dourado

	_cache_mercador = ImageTexture.create_from_image(img)
	return _cache_mercador


static func gerar_cemiterio() -> ImageTexture:
	if _cache_cemiterio != null:
		return _cache_cemiterio
	var w := 112
	var h := 78
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# Cerca de ferro forjado ao fundo e laterais
	var ferro := Color(0.18, 0.20, 0.24, 1.0)
	var ferro_claro := Color(0.34, 0.38, 0.44, 1.0)
	PixelArt._fill(img, 8, 14, 96, 2, ferro)
	PixelArt._fill(img, 8, 24, 96, 2, ferro)
	for fx in range(10, 104, 6):
		PixelArt._fill(img, fx, 8, 2, 22, ferro)
		PixelArt._pintar(img, fx, 7, ferro_claro)
	# Pilares de pedra nos cantos
	for px in [6, 98]:
		PixelArt._fill(img, px, 10, 8, 22, Color(0.30, 0.31, 0.34, 1.0))
		PixelArt._fill(img, px - 1, 8, 10, 3, Color(0.40, 0.41, 0.44, 1.0))

	# 5 Lápides de pedra variadas + terra revolvida
	var lapides := [
		[22, 36, 12, 18, false],
		[44, 30, 14, 22, true],
		[68, 36, 12, 18, false],
		[32, 48, 10, 16, false],
		[78, 46, 11, 17, true],
	]
	for lap in lapides:
		var lx := int(lap[0])
		var ly := int(lap[1])
		var lw := int(lap[2])
		var lh := int(lap[3])
		var cruz := bool(lap[4])
		# Monte de terra escura
		var half_w := floori(float(lw) * 0.5)
		PixelArt._elipse(img, lx + half_w, ly + lh + 2, float(lw) * 0.65, 4.0, Color(0.10, 0.09, 0.09, 0.85))
		if cruz:
			PixelArt._fill(img, lx + half_w - 2, ly, 4, lh, Color(0.42, 0.44, 0.48, 1.0))
			PixelArt._fill(img, lx + 1, ly + 5, lw - 2, 4, Color(0.42, 0.44, 0.48, 1.0))
			PixelArt._fill(img, lx + half_w - 2, ly, 1, lh, Color(0.56, 0.58, 0.62, 1.0))
		else:
			PixelArt._fill(img, lx, ly + 3, lw, lh - 3, Color(0.38, 0.40, 0.44, 1.0))
			PixelArt._fill(img, lx + 2, ly + 1, lw - 4, 3, Color(0.44, 0.46, 0.50, 1.0))
			PixelArt._fill(img, lx + 2, ly + 7, lw - 4, 1, Color(0.22, 0.24, 0.27, 1.0))
			PixelArt._fill(img, lx + 3, ly + 10, lw - 6, 1, Color(0.22, 0.24, 0.27, 1.0))

	_cache_cemiterio = ImageTexture.create_from_image(img)
	return _cache_cemiterio


static func gerar_portao_labirinto() -> ImageTexture:
	if _cache_portao != null:
		return _cache_portao
	var w := 116
	var h := 84
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# Sombra
	PixelArt._fill(img, 12, 64, 92, 14, Color(0.01, 0.01, 0.02, 0.65))

	# Vão escuro do portal ao centro com brilho abissal azul-arcano
	PixelArt._fill(img, 34, 24, 48, 46, Color(0.03, 0.04, 0.08, 1.0))
	PixelArt._elipse(img, 58, 46, 20.0, 22.0, Color(0.08, 0.16, 0.30, 0.92))
	PixelArt._elipse(img, 58, 46, 12.0, 14.0, Color(0.16, 0.34, 0.56, 0.85))
	PixelArt._elipse(img, 58, 46, 5.0, 7.0, Color(0.42, 0.72, 0.96, 0.80))

	# Grade de ferro entreaberta no topo do arco
	var grade := Color(0.16, 0.17, 0.21, 1.0)
	for gx in range(38, 80, 7):
		PixelArt._fill(img, gx, 24, 2, 18, grade)
	PixelArt._fill(img, 34, 32, 48, 2, grade)
	PixelArt._fill(img, 34, 40, 48, 2, grade)

	# Pilares laterais de pedra talhada + arco superior
	var pedra := Color(0.28, 0.28, 0.32, 1.0)
	var pedra_clara := Color(0.40, 0.39, 0.43, 1.0)
	var pedra_esc := Color(0.16, 0.16, 0.20, 1.0)
	PixelArt._fill(img, 18, 16, 18, 54, pedra)
	PixelArt._fill(img, 80, 16, 18, 54, pedra)
	PixelArt._fill(img, 16, 8, 84, 18, pedra)
	PixelArt._fill(img, 14, 6, 88, 4, pedra_clara)
	# Linhas de alvenaria
	for ly in [16, 28, 40, 52, 62]:
		PixelArt._fill(img, 18, ly, 18, 1, pedra_esc)
		PixelArt._fill(img, 80, ly, 18, 1, pedra_esc)

	# Runas brilhantes gravadas nos pilares e na pedra-chave
	var runa := Color(0.45, 0.82, 1.0, 1.0)
	var runa_brilho := Color(0.82, 0.96, 1.0, 1.0)
	for ry in [24, 38, 52]:
		PixelArt._fill(img, 25, ry, 4, 6, runa)
		PixelArt._pintar(img, 26, ry + 2, runa_brilho)
		PixelArt._fill(img, 87, ry, 4, 6, runa)
		PixelArt._pintar(img, 88, ry + 2, runa_brilho)
	# Pedra-chave rúnica no topo
	PixelArt._fill(img, 54, 11, 8, 10, Color(0.36, 0.36, 0.42, 1.0))
	PixelArt._fill(img, 56, 13, 4, 6, Color(0.95, 0.76, 0.34, 1.0))

	_cache_portao = ImageTexture.create_from_image(img)
	return _cache_portao


static func gerar_braseiro() -> ImageTexture:
	if _cache_braseiro != null:
		return _cache_braseiro
	var img := Image.create_empty(18, 22, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	PixelArt._elipse(img, 9, 19, 6.0, 2.5, Color(0.02, 0.02, 0.03, 0.6))
	# Base de ferro forjado
	PixelArt._fill(img, 6, 14, 6, 5, Color(0.18, 0.18, 0.20, 1.0))
	PixelArt._fill(img, 4, 11, 10, 4, Color(0.24, 0.23, 0.26, 1.0))
	# Brasas e chama
	PixelArt._fill(img, 5, 9, 8, 3, Color(0.90, 0.34, 0.14, 1.0))
	PixelArt._fill(img, 6, 6, 6, 4, Color(0.98, 0.62, 0.20, 1.0))
	PixelArt._fill(img, 8, 4, 2, 4, Color(1.0, 0.90, 0.54, 1.0))
	_cache_braseiro = ImageTexture.create_from_image(img)
	return _cache_braseiro


static func gerar_nevoa_cemiterio() -> ImageTexture:
	if _cache_nevoa != null:
		return _cache_nevoa
	var w := 128
	var h := 96
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var dx := (float(x) - float(w) * 0.5) / (float(w) * 0.5)
			var dy := (float(y) - float(h) * 0.5) / (float(h) * 0.5)
			var radial := clampf(1.0 - Vector2(dx, dy).length(), 0.0, 1.0)
			var n := NoiseUtil.fbm(float(x) * 0.055, float(y) * 0.055, 131)
			var alpha := clampf(radial * radial * (n * 0.42), 0.0, 0.28)
			img.set_pixel(x, y, Color(0.62, 0.78, 0.84, alpha))
	_cache_nevoa = ImageTexture.create_from_image(img)
	return _cache_nevoa

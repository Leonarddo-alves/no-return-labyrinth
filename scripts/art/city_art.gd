class_name CityArt
extends RefCounted
## Arte procedural modular em pixel art Dark Fantasy 16-bit para o Hub da Cidade (escala 2x):
## piso de terra/pedra, praça circular concêntrica, caminhos radiais, fogo animado (6 frames)
## e props individuais com base no chão para profundidade com Y-Sort.

static var _cache: Dictionary = {}
static var _cache_frames_fogo: Dictionary = {}


static func _pegar_cache(chave: String) -> ImageTexture:
	if _cache.has(chave):
		return _cache[chave] as ImageTexture
	return null


static func _salvar_cache(chave: String, img: Image) -> ImageTexture:
	var tex := ImageTexture.create_from_image(img)
	_cache[chave] = tex
	return tex


# ---------------------------------------------------------------- piso e estradas

static func gerar_piso_cidade() -> ImageTexture:
	var cached := _pegar_cache("piso")
	if cached != null:
		return cached
	var w := 640
	var h := 410
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)

	var cx := 320.0
	var cy := 205.0

	# 1. Base de terra úmida, grama sombria nas bordas e pedregulhos
	for y in h:
		for x in w:
			var fx := float(x)
			var fy := float(y)
			var n := NoiseUtil.fbm(fx * 0.048, fy * 0.048, 17)
			var n2 := NoiseUtil.fbm(fx * 0.11, fy * 0.11, 41)
			var h0 := NoiseUtil.hash01(x, y, 31)
			var d_borda := minf(minf(fx, float(w) - fx), minf(fy, float(h) - fy))

			# Terra escura quente no miolo, floresta/musgo frio nas bordas
			var cor_terra := Color(0.165, 0.138, 0.114).lerp(Color(0.215, 0.178, 0.142), n)
			var cor_grama := Color(0.095, 0.132, 0.105).lerp(Color(0.138, 0.184, 0.135), n2)

			var peso_grama := clampf((n - 0.44) * 2.2, 0.0, 1.0)
			if d_borda < 46.0:
				peso_grama = clampf(peso_grama + (46.0 - d_borda) / 46.0 * 0.75, 0.0, 1.0)
			var cor := cor_terra.lerp(cor_grama, peso_grama * 0.85)

			if h0 > 0.92:
				cor = cor.lightened(0.14)
			elif h0 < 0.07:
				cor = cor.darkened(0.24)
			# Toque mais frio/úmido no quadrante do Cemitério (inferior esquerdo)
			if x < 245 and y > 225:
				cor = cor.lerp(Color(0.115, 0.140, 0.155), 0.38)
			# Toque pedregoso sombrio no quadrante do Portão (inferior direito)
			elif x > 410 and y > 235:
				cor = cor.lerp(Color(0.150, 0.150, 0.175), 0.34)
			img.set_pixel(x, y, cor)

	# 2. Caminhos orgânicos de paralelepípedos ligando o centro aos 4 lados e 4 cantos
	_pintar_trilha_pedra(img, Vector2(320, 0), Vector2(320, 410), 15.0)
	_pintar_trilha_pedra(img, Vector2(0, 205), Vector2(640, 205), 15.0)
	_pintar_trilha_pedra(img, Vector2(320, 205), Vector2(150, 134), 12.5) # Taverna
	_pintar_trilha_pedra(img, Vector2(320, 205), Vector2(490, 134), 12.5) # Mercador
	_pintar_trilha_pedra(img, Vector2(320, 205), Vector2(150, 294), 11.5) # Cemitério
	_pintar_trilha_pedra(img, Vector2(320, 205), Vector2(510, 295), 14.0) # Portão

	# Pátios suaves sob os 4 cantos
	_pintar_patio_area(img, Vector2i(145, 136), 60, 40, Color(0.215, 0.175, 0.132), false)
	_pintar_patio_area(img, Vector2i(492, 136), 66, 42, Color(0.210, 0.178, 0.138), false)
	_pintar_patio_area(img, Vector2i(146, 298), 76, 46, Color(0.130, 0.150, 0.165), false)
	_pintar_patio_area(img, Vector2i(518, 298), 64, 42, Color(0.220, 0.205, 0.190), true)

	# 3. Praça Central circular em anéis concêntricos de paralelepípedos
	var raio_praca := 66.0
	for dy in range(-68, 69):
		for dx in range(-68, 69):
			var dist := Vector2(float(dx), float(dy)).length()
			if dist > raio_praca:
				continue
			var px := int(cx) + dx
			var py := int(cy) + dy
			if px < 0 or py < 0 or px >= w or py >= h:
				continue
			var anel := floori(dist / 8.0)
			var ang := atan2(float(dy), float(dx)) + PI
			var setores := maxi(8, anel * 8)
			var ang_norm := ang / TAU * float(setores)
			var setor_idx := floori(ang_norm)
			var frac_r := fmod(dist, 8.0)
			var frac_a := ang_norm - float(setor_idx)
			var junta := frac_r < 1.1 or frac_a < 0.09
			var tom := NoiseUtil.hash01(anel * 19 + setor_idx, anel * 7, 93)
			var cor_p := Color(0.245, 0.235, 0.220).lerp(Color(0.325, 0.308, 0.282), tom)
			if dist < 24.0:
				# Miolo levemente aquecido pelas cinzas da fogueira
				cor_p = cor_p.lerp(Color(0.235, 0.195, 0.155), 0.38)
			if dist > raio_praca - 2.2:
				cor_p = cor_p.darkened(0.36)
			elif junta:
				cor_p = cor_p.darkened(0.42)
			img.set_pixel(px, py, cor_p)

	return _salvar_cache("piso", img)


static func _pintar_trilha_pedra(img: Image, a: Vector2, b: Vector2, meia_largura: float) -> void:
	var dir := b - a
	var comp := dir.length()
	if comp < 1.0:
		return
	var minx := clampi(floori(minf(a.x, b.x) - meia_largura - 6.0), 0, img.get_width() - 1)
	var maxx := clampi(ceili(maxf(a.x, b.x) + meia_largura + 6.0), 0, img.get_width() - 1)
	var miny := clampi(floori(minf(a.y, b.y) - meia_largura - 6.0), 0, img.get_height() - 1)
	var maxy := clampi(ceili(maxf(a.y, b.y) + meia_largura + 6.0), 0, img.get_height() - 1)
	var ab2 := dir.length_squared()
	for y in range(miny, maxy + 1):
		for x in range(minx, maxx + 1):
			var p := Vector2(float(x), float(y))
			var t := clampf((p - a).dot(dir) / ab2, 0.0, 1.0)
			var proj := a + dir * t
			var curva := (NoiseUtil.fbm(float(x) * 0.05, float(y) * 0.05, 61) - 0.5) * 7.0
			var dist := p.distance_to(proj) + curva * 0.35
			if dist > meia_largura:
				continue
			var by := floori(float(y) / 5.0)
			var bx := floori(float(x + (3 if (by % 2 == 1) else 0)) / 6.0)
			var junta := ((x + (3 if (by % 2 == 1) else 0)) % 6 == 0) or (y % 5 == 0)
			var h_pedra := NoiseUtil.hash01(bx, by, 89)
			# Bordas irregulares para parecer calçamento antigo
			if dist > meia_largura - 2.6 and h_pedra < 0.45:
				continue
			var cor := Color(0.235, 0.228, 0.218).lerp(Color(0.310, 0.296, 0.278), h_pedra)
			if junta:
				cor = cor.darkened(0.36)
			elif dist > meia_largura - 2.0:
				cor = cor.darkened(0.22)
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
			var n := NoiseUtil.hash01(floori(float(px) / 5.0), floori(float(py) / 5.0), 101)
			var cor := cor_base.lerp(cor_base.lightened(0.14), n)
			if com_pedra and (px % 7 == 0 or py % 6 == 0):
				cor = cor.darkened(0.30)
			var fator := clampf((1.0 - d) * 2.2, 0.0, 1.0)
			var atual := img.get_pixel(px, py)
			img.set_pixel(px, py, atual.lerp(cor, fator * 0.78))


# ---------------------------------------------------------------- fogo animado (6 frames 16-bit)

static func gerar_frames_fogo(estilo := "fogueira") -> SpriteFrames:
	var chave := "fogo_" + estilo
	if _cache_frames_fogo.has(chave):
		return _cache_frames_fogo[chave] as SpriteFrames
	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")
	frames.add_animation("queimar")
	frames.set_animation_speed("queimar", 9.0)
	frames.set_animation_loop("queimar", true)
	for i in 6:
		var img := _imagem_fogo_frame(estilo, i)
		frames.add_frame("queimar", ImageTexture.create_from_image(img))
	_cache_frames_fogo[chave] = frames
	return frames


static func _imagem_fogo_frame(estilo: String, quadro: int) -> Image:
	var eh_overlay := estilo.begins_with("chama_")
	var eh_fog := estilo == "fogueira" or estilo == "chama_fogueira"
	var w := 34 if eh_fog else 22
	var h := 32 if eh_fog else 28
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := floori(float(w) * 0.5)
	var base_y := h - 6

	if eh_overlay:
		# Modo sobreposto para usar sobre fogueira/braseiro já desenhados no mapa:
		# apenas núcleo de brasas + chamas animadas em 6 frames (sem pedras/tripé duplicados).
		PixelArt._elipse(img, cx, base_y, 7.0 if eh_fog else 4.5, 2.4 if eh_fog else 1.8, Color(0.92, 0.34, 0.08, 0.85))
	elif eh_fog:
		# Sombra suave
		PixelArt._elipse(img, cx, base_y + 2, 14.0, 5.2, Color(0.02, 0.02, 0.03, 0.55))
		# Anel de pedras da fogueira
		for ang_i in 10:
			var ang := float(ang_i) * TAU / 10.0
			var sx := cx + roundi(cos(ang) * 11.2)
			var sy := base_y + roundi(sin(ang) * 4.4)
			var cor_pedra := Color(0.28, 0.27, 0.26, 1.0) if (ang_i % 2 == 0) else Color(0.36, 0.34, 0.32, 1.0)
			PixelArt._elipse(img, sx, sy, 2.6, 2.0, cor_pedra)
			PixelArt._pintar(img, sx - 1, sy - 1, cor_pedra.lightened(0.22))
		# Toras cruzadas + brasas acesas no centro
		PixelArt._linha(img, cx - 7, base_y + 1, cx + 7, base_y - 2, Color(0.24, 0.14, 0.08, 1.0))
		PixelArt._linha(img, cx - 6, base_y - 2, cx + 7, base_y + 1, Color(0.29, 0.17, 0.09, 1.0))
		PixelArt._elipse(img, cx, base_y - 1, 6.2, 2.4, Color(0.76, 0.22, 0.07, 1.0))
	else:
		# Braseiro de ferro forjado com tripé
		PixelArt._elipse(img, cx, base_y + 3, 7.2, 2.6, Color(0.02, 0.02, 0.03, 0.55))
		var ferro := Color(0.18, 0.18, 0.21, 1.0)
		var ferro_claro := Color(0.30, 0.30, 0.35, 1.0)
		PixelArt._linha(img, cx - 5, base_y + 3, cx - 2, base_y - 3, ferro)
		PixelArt._linha(img, cx + 5, base_y + 3, cx + 2, base_y - 3, ferro)
		PixelArt._linha(img, cx, base_y + 3, cx, base_y - 3, ferro)
		PixelArt._fill(img, cx - 6, base_y - 6, 12, 4, ferro)
		PixelArt._fill(img, cx - 7, base_y - 7, 14, 2, ferro_claro)
		PixelArt._fill(img, cx - 5, base_y - 8, 10, 2, Color(0.84, 0.26, 0.08, 1.0))
		base_y -= 7

	# Línguas de chama animadas em 6 frames
	var lista_x: Array[int] = [0, 1, 1, 0, -1, -1]
	var lista_h: Array[int] = [0, 2, 1, -1, 1, 2]
	var oscil_x: int = lista_x[quadro]
	var oscil_h: int = lista_h[quadro]
	var r_base := 7.0 if eh_fog else 5.0
	var alt_chama := (14 if eh_fog else 10) + oscil_h

	# Camada externa vermelho-alaranjada
	for dy in range(alt_chama):
		var frac := float(dy) / float(maxi(1, alt_chama))
		var larg := r_base * (1.0 - pow(frac, 1.25))
		var desl := roundi(sin(frac * 4.2 + float(quadro) * 1.1) * (1.8 if eh_fog else 1.2)) + roundi(float(oscil_x) * frac)
		var y_px := base_y - 1 - dy
		var cor_ext := Color(0.92, 0.28, 0.08, 1.0).lerp(Color(0.98, 0.54, 0.12, 1.0), frac)
		for dx in range(-floori(larg), floori(larg) + 1):
			PixelArt._pintar(img, cx + dx + desl, y_px, cor_ext)

	# Camada média dourada
	var alt_med := floori(float(alt_chama) * 0.72)
	for dy in range(alt_med):
		var frac := float(dy) / float(maxi(1, alt_med))
		var larg := (r_base * 0.62) * (1.0 - frac * 0.92)
		var desl := roundi(sin(frac * 3.8 + float(quadro) * 1.3 + 0.7) * 1.1)
		var y_px := base_y - 1 - dy
		var cor_med := Color(0.99, 0.70, 0.18, 1.0).lerp(Color(1.0, 0.88, 0.36, 1.0), frac)
		for dx in range(-floori(larg), floori(larg) + 1):
			PixelArt._pintar(img, cx + dx + desl, y_px, cor_med)

	# Núcleo branco-amarelo vibrante
	var alt_nuc := floori(float(alt_chama) * 0.42)
	for dy in range(alt_nuc):
		var larg := (r_base * 0.32) * (1.0 - float(dy) / float(maxi(1, alt_nuc)))
		for dx in range(-floori(larg), floori(larg) + 1):
			PixelArt._pintar(img, cx + dx, base_y - 1 - dy, Color(1.0, 0.97, 0.76, 1.0))

	# 2 fagulhas soltas acima da ponta da chama
	var spark_y := base_y - alt_chama - 2 - (quadro % 3)
	PixelArt._pintar(img, cx + oscil_x * 2, spark_y, Color(1.0, 0.84, 0.34, 0.95))
	PixelArt._pintar(img, cx - oscil_x - 2, spark_y + 2, Color(0.98, 0.52, 0.16, 0.85))
	return img


static func gerar_braseiro() -> ImageTexture:
	var cached := _pegar_cache("braseiro")
	if cached != null:
		return cached
	return _salvar_cache("braseiro", _imagem_fogo_frame("braseiro", 0))


# ---------------------------------------------------------------- props da praça central

static func gerar_banco_tronco() -> ImageTexture:
	var cached := _pegar_cache("banco_tronco")
	if cached != null:
		return cached
	var img := Image.create_empty(34, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	PixelArt._fill(img, 3, 11, 28, 4, Color(0.02, 0.02, 0.03, 0.52))
	PixelArt._fill(img, 4, 6, 26, 6, Color(0.38, 0.24, 0.13, 1.0))
	PixelArt._fill(img, 4, 5, 26, 2, Color(0.50, 0.34, 0.19, 1.0))
	PixelArt._fill(img, 4, 10, 26, 2, Color(0.24, 0.14, 0.08, 1.0))
	# Extremidades cortadas do tronco
	PixelArt._fill(img, 2, 6, 3, 5, Color(0.56, 0.42, 0.25, 1.0))
	PixelArt._fill(img, 29, 6, 3, 5, Color(0.32, 0.20, 0.11, 1.0))
	return _salvar_cache("banco_tronco", img)


static func gerar_mesa_praca() -> ImageTexture:
	var cached := _pegar_cache("mesa_praca")
	if cached != null:
		return cached
	var img := Image.create_empty(42, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	PixelArt._fill(img, 3, 17, 36, 5, Color(0.02, 0.02, 0.03, 0.52))
	# Pernas
	var esc := Color(0.24, 0.15, 0.08, 1.0)
	PixelArt._fill(img, 6, 12, 3, 9, esc)
	PixelArt._fill(img, 33, 12, 3, 9, esc)
	# Tampo
	PixelArt._fill(img, 3, 7, 36, 6, Color(0.42, 0.27, 0.14, 1.0))
	PixelArt._fill(img, 3, 7, 36, 2, Color(0.54, 0.36, 0.20, 1.0))
	PixelArt._fill(img, 3, 12, 36, 2, esc)
	# Caneca, pergaminho e vela sobre a mesa
	PixelArt._fill(img, 9, 4, 4, 4, Color(0.68, 0.58, 0.40, 1.0))
	PixelArt._fill(img, 18, 5, 9, 3, Color(0.84, 0.76, 0.58, 1.0))
	PixelArt._fill(img, 31, 4, 2, 4, Color(0.92, 0.88, 0.74, 1.0))
	PixelArt._pintar(img, 31, 3, Color(1.0, 0.78, 0.26, 1.0))
	return _salvar_cache("mesa_praca", img)


static func gerar_pilha_lenha() -> ImageTexture:
	var cached := _pegar_cache("pilha_lenha")
	if cached != null:
		return cached
	var img := Image.create_empty(30, 18, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	PixelArt._elipse(img, 15, 14, 12.0, 3.5, Color(0.02, 0.02, 0.03, 0.52))
	var troncos := [[5, 10], [11, 10], [17, 10], [8, 6], [14, 6], [11, 3]]
	for t in troncos:
		var tx := int(t[0])
		var ty := int(t[1])
		PixelArt._fill(img, tx, ty, 9, 4, Color(0.36, 0.22, 0.12, 1.0))
		PixelArt._fill(img, tx, ty, 9, 1, Color(0.48, 0.32, 0.18, 1.0))
		PixelArt._fill(img, tx + 7, ty + 1, 2, 2, Color(0.64, 0.48, 0.30, 1.0))
	return _salvar_cache("pilha_lenha", img)


# ---------------------------------------------------------------- Taverna (Topo Esquerdo)

static func gerar_taverna() -> ImageTexture:
	var cached := _pegar_cache("taverna")
	if cached != null:
		return cached
	var w := 132
	var h := 96
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	PixelArt._fill(img, 12, 74, 108, 16, Color(0.02, 0.02, 0.03, 0.58))

	# Fachada principal reboco quente + base de pedra
	PixelArt._fill(img, 18, 36, 86, 46, Color(0.36, 0.27, 0.19, 1.0))
	PixelArt._fill(img, 18, 70, 86, 12, Color(0.24, 0.23, 0.22, 1.0))
	# Vigas de madeira escura (enxaimel)
	var viga := Color(0.17, 0.11, 0.07, 1.0)
	PixelArt._fill(img, 18, 36, 86, 3, viga)
	PixelArt._fill(img, 18, 54, 86, 3, viga)
	for vx in [18, 38, 58, 78, 101]:
		PixelArt._fill(img, vx, 36, 3, 46, viga)

	# Telhado inclinado escuro de ardósia/telha com empena
	for ry in 32:
		var recuo := maxi(0, 16 - floori(float(ry) * 0.55))
		var cor_t := Color(0.24, 0.20, 0.18, 1.0) if (ry % 3 != 0) else Color(0.16, 0.13, 0.12, 1.0)
		PixelArt._fill(img, 8 + recuo, 6 + ry, 106 - recuo * 2, 1, cor_t)
	# Empena triangular sobre a porta (direita)
	for gy in 18:
		var half := floori(float(gy) * 0.85) + 4
		PixelArt._fill(img, 84 - half, 22 + gy, half * 2, 1, Color(0.32, 0.23, 0.16, 1.0))
		PixelArt._fill(img, 84 - half - 2, 22 + gy, 2, 1, Color(0.15, 0.10, 0.07, 1.0))
		PixelArt._fill(img, 84 + half, 22 + gy, 2, 1, Color(0.15, 0.10, 0.07, 1.0))
	# Janelinha iluminada no sótão
	PixelArt._fill(img, 80, 29, 8, 7, viga)
	PixelArt._fill(img, 82, 31, 4, 3, Color(1.0, 0.78, 0.30, 1.0))
	# Chaminé de pedra à esquerda
	PixelArt._fill(img, 32, 4, 12, 20, Color(0.28, 0.27, 0.26, 1.0))
	PixelArt._fill(img, 30, 3, 16, 3, Color(0.38, 0.36, 0.34, 1.0))

	# Porta aberta iluminada em âmbar acolhedor
	PixelArt._fill(img, 76, 56, 16, 26, viga)
	PixelArt._fill(img, 78, 58, 12, 24, Color(0.95, 0.60, 0.22, 1.0))
	PixelArt._fill(img, 80, 60, 8, 22, Color(1.0, 0.78, 0.34, 1.0))
	PixelArt._fill(img, 78, 58, 4, 24, Color(0.30, 0.18, 0.09, 1.0))

	# Duas janelas iluminadas quentes na fachada
	for jx in [24, 44]:
		PixelArt._fill(img, jx, 42, 14, 12, viga)
		PixelArt._fill(img, jx + 2, 44, 10, 8, Color(1.0, 0.74, 0.26, 1.0))
		PixelArt._fill(img, jx + 6, 44, 2, 8, viga)
		PixelArt._fill(img, jx + 2, 47, 10, 2, viga)

	# Placa pendurada com caneca de cerveja
	PixelArt._fill(img, 104, 42, 18, 2, Color(0.20, 0.20, 0.22, 1.0))
	PixelArt._fill(img, 108, 45, 13, 13, Color(0.34, 0.22, 0.12, 1.0))
	PixelArt._fill(img, 110, 47, 9, 9, Color(0.18, 0.13, 0.09, 1.0))
	PixelArt._fill(img, 112, 49, 5, 6, Color(0.94, 0.72, 0.26, 1.0))
	PixelArt._fill(img, 112, 48, 5, 2, Color(0.96, 0.94, 0.86, 1.0))

	return _salvar_cache("taverna", img)


static func gerar_carroca() -> ImageTexture:
	var cached := _pegar_cache("carroca")
	if cached != null:
		return cached
	var img := Image.create_empty(48, 28, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	PixelArt._elipse(img, 24, 23, 20.0, 4.0, Color(0.02, 0.02, 0.03, 0.50))
	var mad := Color(0.36, 0.24, 0.13, 1.0)
	var mad_c := Color(0.48, 0.33, 0.18, 1.0)
	PixelArt._fill(img, 6, 8, 30, 11, mad)
	PixelArt._fill(img, 6, 8, 30, 2, mad_c)
	PixelArt._fill(img, 8, 10, 26, 7, Color(0.24, 0.16, 0.09, 1.0))
	# Carga (saco e barril)
	PixelArt._fill(img, 10, 5, 10, 7, Color(0.56, 0.46, 0.30, 1.0))
	PixelArt._fill(img, 22, 4, 9, 8, Color(0.42, 0.26, 0.14, 1.0))
	# Varais
	PixelArt._linha(img, 36, 14, 46, 17, mad)
	# Rodas
	for rx in [14, 30]:
		PixelArt._elipse(img, rx, 20, 5.5, 5.5, Color(0.18, 0.12, 0.08, 1.0))
		PixelArt._elipse(img, rx, 20, 3.5, 3.5, Color(0.38, 0.25, 0.14, 1.0))
		PixelArt._pintar(img, rx, 20, Color(0.22, 0.22, 0.25, 1.0))
	return _salvar_cache("carroca", img)


static func gerar_barris_caixotes() -> ImageTexture:
	var cached := _pegar_cache("barris_caixotes")
	if cached != null:
		return cached
	var img := Image.create_empty(36, 26, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	PixelArt._fill(img, 3, 19, 30, 5, Color(0.02, 0.02, 0.03, 0.50))
	# Caixote atrás
	PixelArt._fill(img, 4, 8, 14, 14, Color(0.42, 0.29, 0.16, 1.0))
	PixelArt._fill(img, 6, 10, 10, 10, Color(0.30, 0.20, 0.11, 1.0))
	PixelArt._linha(img, 6, 10, 15, 19, Color(0.44, 0.30, 0.16, 1.0))
	# 2 Barris de carvalho
	for bx in [16, 25]:
		PixelArt._fill(img, bx, 10, 9, 13, Color(0.40, 0.24, 0.13, 1.0))
		PixelArt._fill(img, bx, 13, 9, 1, Color(0.20, 0.20, 0.24, 1.0))
		PixelArt._fill(img, bx, 19, 9, 1, Color(0.20, 0.20, 0.24, 1.0))
		PixelArt._fill(img, bx + 2, 11, 2, 11, Color(0.50, 0.32, 0.18, 1.0))
	return _salvar_cache("barris_caixotes", img)


# ---------------------------------------------------------------- Mercador & Baú (Topo Direito)

static func gerar_tenda_mercador() -> ImageTexture:
	var cached := _pegar_cache("tenda_mercador")
	if cached != null:
		return cached
	var w := 104
	var h := 78
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	PixelArt._fill(img, 8, 58, 88, 14, Color(0.02, 0.02, 0.03, 0.55))
	# Fundo escuro interior da tenda com mercadorias
	PixelArt._fill(img, 18, 34, 68, 32, Color(0.11, 0.09, 0.09, 0.96))
	PixelArt._fill(img, 26, 44, 12, 18, Color(0.38, 0.24, 0.13, 1.0))
	PixelArt._fill(img, 44, 48, 14, 14, Color(0.42, 0.32, 0.20, 1.0))
	PixelArt._fill(img, 62, 42, 12, 20, Color(0.34, 0.22, 0.12, 1.0))

	# Tenda piramidal de lona clara envelhecida (como na referência)
	var lona := Color(0.68, 0.62, 0.48, 1.0)
	var lona_c := Color(0.80, 0.74, 0.58, 1.0)
	var lona_s := Color(0.46, 0.41, 0.32, 1.0)
	for ry in 34:
		var half := 4 + floori(float(ry) * 1.38)
		var x0 := clampi(52 - half, 6, 98)
		var x1 := clampi(52 + half, 6, 98)
		for x in range(x0, x1 + 1):
			var c := lona
			if x < 52 - floori(float(half) * 0.25):
				c = lona_c
			elif x > 52 + floori(float(half) * 0.35):
				c = lona_s
			if ry > 30:
				c = c.darkened(0.25)
			PixelArt._pintar(img, x, 6 + ry, c)
	# Abas laterais descendo
	PixelArt._fill(img, 12, 38, 12, 28, lona_s)
	PixelArt._fill(img, 80, 38, 12, 28, lona_s.darkened(0.15))
	# Postes de madeira
	PixelArt._fill(img, 18, 36, 4, 32, Color(0.26, 0.17, 0.10, 1.0))
	PixelArt._fill(img, 82, 36, 4, 32, Color(0.26, 0.17, 0.10, 1.0))
	# Lanterninha quente pendurada na entrada
	PixelArt._fill(img, 24, 39, 5, 7, Color(0.22, 0.18, 0.14, 1.0))
	PixelArt._fill(img, 25, 41, 3, 4, Color(1.0, 0.80, 0.30, 1.0))

	return _salvar_cache("tenda_mercador", img)


static func gerar_banca_mercador() -> ImageTexture:
	var cached := _pegar_cache("banca_mercador")
	if cached != null:
		return cached
	var img := Image.create_empty(56, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	PixelArt._fill(img, 4, 36, 48, 9, Color(0.02, 0.02, 0.03, 0.52))
	var mad := Color(0.32, 0.21, 0.12, 1.0)
	PixelArt._fill(img, 8, 14, 3, 28, mad)
	PixelArt._fill(img, 45, 14, 3, 28, mad)
	# Toldo de lona
	PixelArt._fill(img, 4, 6, 48, 12, Color(0.72, 0.64, 0.48, 1.0))
	PixelArt._fill(img, 4, 15, 48, 3, Color(0.50, 0.43, 0.32, 1.0))
	# Balcão com frascos e livros
	PixelArt._fill(img, 8, 28, 40, 14, Color(0.38, 0.25, 0.14, 1.0))
	PixelArt._fill(img, 7, 26, 42, 3, Color(0.52, 0.36, 0.20, 1.0))
	PixelArt._fill(img, 14, 21, 4, 5, Color(0.86, 0.24, 0.22, 1.0))
	PixelArt._fill(img, 21, 21, 4, 5, Color(0.32, 0.74, 0.44, 1.0))
	PixelArt._fill(img, 29, 22, 12, 4, Color(0.76, 0.64, 0.42, 1.0))
	# Lanterna acesa
	PixelArt._fill(img, 10, 18, 4, 6, Color(1.0, 0.78, 0.28, 1.0))
	return _salvar_cache("banca_mercador", img)


static func gerar_bau_dourado() -> ImageTexture:
	var cached := _pegar_cache("bau_dourado")
	if cached != null:
		return cached
	var img := Image.create_empty(28, 22, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	PixelArt._fill(img, 3, 16, 22, 5, Color(0.02, 0.02, 0.03, 0.55))
	PixelArt._fill(img, 3, 5, 22, 14, Color(0.36, 0.22, 0.12, 1.0))
	PixelArt._fill(img, 4, 4, 20, 4, Color(0.48, 0.30, 0.16, 1.0))
	# Ferragens douradas
	var ouro := Color(0.88, 0.68, 0.24, 1.0)
	PixelArt._fill(img, 3, 4, 22, 2, ouro)
	PixelArt._fill(img, 3, 10, 22, 2, ouro)
	PixelArt._fill(img, 3, 17, 22, 2, ouro.darkened(0.2))
	PixelArt._fill(img, 4, 5, 2, 13, ouro)
	PixelArt._fill(img, 22, 5, 2, 13, ouro)
	PixelArt._fill(img, 12, 9, 4, 5, Color(1.0, 0.86, 0.38, 1.0))
	return _salvar_cache("bau_dourado", img)


static func gerar_mercador() -> ImageTexture:
	return gerar_tenda_mercador()


# ---------------------------------------------------------------- Cemitério (Inferior Esquerdo)

static func gerar_cripta() -> ImageTexture:
	var cached := _pegar_cache("cripta")
	if cached != null:
		return cached
	var img := Image.create_empty(58, 52, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	PixelArt._fill(img, 6, 38, 46, 10, Color(0.02, 0.02, 0.03, 0.55))
	var pedra := Color(0.32, 0.34, 0.38, 1.0)
	var pedra_c := Color(0.44, 0.46, 0.50, 1.0)
	var musgo := Color(0.22, 0.34, 0.22, 1.0)
	# Corpo de pedra
	PixelArt._fill(img, 10, 20, 38, 26, pedra)
	# Telhado em duas águas
	for ry in 14:
		var recuo := 14 - ry
		PixelArt._fill(img, 8 + recuo, 6 + ry, 42 - recuo * 2, 1, pedra_c if ry % 3 != 0 else pedra)
	# Manchas de musgo
	PixelArt._fill(img, 20, 12, 8, 4, musgo)
	PixelArt._fill(img, 32, 16, 7, 4, musgo)
	# Porta com grade escura
	PixelArt._fill(img, 22, 28, 14, 18, Color(0.07, 0.08, 0.11, 1.0))
	for gx in [25, 29, 33]:
		PixelArt._fill(img, gx, 28, 1, 18, Color(0.24, 0.26, 0.30, 1.0))
	PixelArt._fill(img, 22, 34, 14, 1, Color(0.24, 0.26, 0.30, 1.0))
	return _salvar_cache("cripta", img)


static func gerar_lapide(variante := 0) -> ImageTexture:
	var chave := "lapide_%d" % variante
	var cached := _pegar_cache(chave)
	if cached != null:
		return cached
	var img := Image.create_empty(20, 26, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	PixelArt._elipse(img, 10, 22, 8.0, 2.8, Color(0.08, 0.09, 0.10, 0.72))
	var p := Color(0.40, 0.43, 0.47, 1.0)
	var pc := Color(0.54, 0.57, 0.62, 1.0)
	if variante % 2 == 1:
		# Cruz de pedra
		PixelArt._fill(img, 8, 4, 4, 18, p)
		PixelArt._fill(img, 4, 9, 12, 4, p)
		PixelArt._fill(img, 8, 4, 1, 18, pc)
	else:
		# Lápide arqueada com inscrições
		PixelArt._fill(img, 4, 8, 12, 14, p)
		PixelArt._fill(img, 6, 5, 8, 4, pc)
		PixelArt._fill(img, 6, 11, 8, 1, Color(0.20, 0.22, 0.26, 1.0))
		PixelArt._fill(img, 7, 14, 6, 1, Color(0.20, 0.22, 0.26, 1.0))
	return _salvar_cache(chave, img)


static func gerar_cerca_ferro() -> ImageTexture:
	var cached := _pegar_cache("cerca_ferro")
	if cached != null:
		return cached
	var img := Image.create_empty(64, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var ferro := Color(0.16, 0.18, 0.22, 1.0)
	var ponta := Color(0.36, 0.40, 0.46, 1.0)
	PixelArt._fill(img, 2, 10, 60, 2, ferro)
	PixelArt._fill(img, 2, 18, 60, 2, ferro)
	for x in range(4, 62, 6):
		PixelArt._fill(img, x, 4, 2, 18, ferro)
		PixelArt._pintar(img, x, 3, ponta)
	# Pilaretes nas pontas
	PixelArt._fill(img, 0, 6, 5, 16, Color(0.30, 0.32, 0.36, 1.0))
	PixelArt._fill(img, 59, 6, 5, 16, Color(0.30, 0.32, 0.36, 1.0))
	return _salvar_cache("cerca_ferro", img)


static func gerar_arvore_seca() -> ImageTexture:
	var cached := _pegar_cache("arvore_seca")
	if cached != null:
		return cached
	var img := Image.create_empty(44, 52, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	PixelArt._elipse(img, 22, 46, 12.0, 4.0, Color(0.02, 0.02, 0.03, 0.48))
	var casca := Color(0.18, 0.15, 0.14, 1.0)
	var casca_c := Color(0.28, 0.24, 0.22, 1.0)
	PixelArt._fill(img, 19, 24, 6, 22, casca)
	PixelArt._fill(img, 20, 24, 2, 20, casca_c)
	# Galhos retorcidos
	PixelArt._linha(img, 21, 26, 9, 14, casca)
	PixelArt._linha(img, 9, 14, 4, 8, casca)
	PixelArt._linha(img, 12, 17, 14, 9, casca)
	PixelArt._linha(img, 23, 25, 34, 13, casca)
	PixelArt._linha(img, 34, 13, 39, 7, casca)
	PixelArt._linha(img, 22, 24, 21, 8, casca)
	PixelArt._linha(img, 21, 14, 28, 6, casca)
	return _salvar_cache("arvore_seca", img)


static func gerar_cemiterio() -> ImageTexture:
	return gerar_cripta()


static func gerar_nevoa_cemiterio() -> ImageTexture:
	var cached := _pegar_cache("nevoa")
	if cached != null:
		return cached
	var w := 160
	var h := 110
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		for x in w:
			var dx := (float(x) - float(w) * 0.5) / (float(w) * 0.5)
			var dy := (float(y) - float(h) * 0.5) / (float(h) * 0.5)
			var radial := clampf(1.0 - Vector2(dx, dy).length(), 0.0, 1.0)
			var n := NoiseUtil.fbm(float(x) * 0.048, float(y) * 0.048, 131)
			var alpha := clampf(radial * radial * (n * 0.52), 0.0, 0.34)
			img.set_pixel(x, y, Color(0.68, 0.80, 0.86, alpha))
	return _salvar_cache("nevoa", img)


# ---------------------------------------------------------------- Portão do Labirinto (Inferior Direito)

static func gerar_portao_labirinto() -> ImageTexture:
	var cached := _pegar_cache("portao")
	if cached != null:
		return cached
	var w := 132
	var h := 96
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))

	# Sombra de contato
	PixelArt._fill(img, 10, 76, 112, 16, Color(0.01, 0.01, 0.02, 0.62))

	# Paredão rochoso encravado ao redor do arco
	var rocha := Color(0.20, 0.21, 0.25, 1.0)
	var rocha_e := Color(0.11, 0.12, 0.16, 1.0)
	var rocha_c := Color(0.32, 0.33, 0.37, 1.0)
	PixelArt._elipse(img, 66, 48, 60.0, 40.0, rocha_e)
	PixelArt._elipse(img, 66, 44, 55.0, 35.0, rocha)
	PixelArt._fill(img, 12, 42, 108, 42, rocha)
	PixelArt._fill(img, 20, 10, 92, 10, rocha_c)

	# Vão abissal escuro com grade pesada de ferro
	PixelArt._fill(img, 42, 34, 48, 50, Color(0.03, 0.03, 0.05, 1.0))
	var grade := Color(0.22, 0.21, 0.24, 1.0)
	for gx in range(46, 88, 6):
		PixelArt._fill(img, gx, 34, 2, 50, grade)
	for gy in [44, 56, 68, 78]:
		PixelArt._fill(img, 42, gy, 48, 2, grade)

	# Arco de pedra talhada e colunas laterais
	var pedra := Color(0.32, 0.32, 0.36, 1.0)
	var pedra_c := Color(0.45, 0.44, 0.48, 1.0)
	PixelArt._fill(img, 24, 26, 18, 58, pedra)
	PixelArt._fill(img, 90, 26, 18, 58, pedra)
	PixelArt._fill(img, 22, 18, 88, 18, pedra)
	PixelArt._fill(img, 20, 16, 92, 4, pedra_c)
	for ly in [30, 44, 58, 72]:
		PixelArt._fill(img, 24, ly, 18, 1, rocha_e)
		PixelArt._fill(img, 90, ly, 18, 1, rocha_e)

	return _salvar_cache("portao", img)


static func gerar_runas_portao() -> ImageTexture:
	var cached := _pegar_cache("runas_portao")
	if cached != null:
		return cached
	var img := Image.create_empty(132, 96, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var runa := Color(1.0, 0.66, 0.20, 1.0)
	var brilho := Color(1.0, 0.94, 0.62, 1.0)
	# Runas gravadas nos pilares e no arco superior (estilo referência)
	for ry in [36, 50, 64]:
		PixelArt._fill(img, 31, ry, 4, 7, runa)
		PixelArt._pintar(img, 32, ry + 2, brilho)
		PixelArt._fill(img, 97, ry, 4, 7, runa)
		PixelArt._pintar(img, 98, ry + 2, brilho)
	for rx in [46, 56, 65, 74, 82]:
		PixelArt._fill(img, rx, 22, 3, 6, runa)
		PixelArt._pintar(img, rx + 1, 24, brilho)
	return _salvar_cache("runas_portao", img)


static func gerar_pilar_pedra() -> ImageTexture:
	var cached := _pegar_cache("pilar_pedra")
	if cached != null:
		return cached
	var img := Image.create_empty(24, 44, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	PixelArt._elipse(img, 12, 39, 9.0, 3.2, Color(0.02, 0.02, 0.03, 0.55))
	PixelArt._fill(img, 6, 10, 12, 30, Color(0.32, 0.33, 0.37, 1.0))
	PixelArt._fill(img, 6, 10, 4, 30, Color(0.44, 0.45, 0.49, 1.0))
	PixelArt._fill(img, 4, 7, 16, 4, Color(0.46, 0.46, 0.50, 1.0))
	PixelArt._fill(img, 4, 36, 16, 5, Color(0.28, 0.29, 0.33, 1.0))
	return _salvar_cache("pilar_pedra", img)


# ---------------------------------------------------------------- vegetação e rochas de entorno

static func gerar_pinheiro_sombrio() -> ImageTexture:
	var cached := _pegar_cache("pinheiro")
	if cached != null:
		return cached
	var img := Image.create_empty(42, 60, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	PixelArt._elipse(img, 21, 54, 12.0, 4.0, Color(0.02, 0.02, 0.03, 0.52))
	PixelArt._fill(img, 18, 44, 6, 11, Color(0.22, 0.14, 0.09, 1.0))
	var folhas_e := Color(0.08, 0.16, 0.13, 1.0)
	var folhas_m := Color(0.13, 0.24, 0.18, 1.0)
	var folhas_c := Color(0.19, 0.32, 0.23, 1.0)
	for camada in [[4, 18, 12], [14, 32, 16], [26, 46, 19]]:
		var y0 := int(camada[0])
		var y1 := int(camada[1])
		var max_r := int(camada[2])
		for y in range(y0, y1):
			var frac := float(y - y0) / float(maxi(1, y1 - y0))
			var r := floori(frac * float(max_r)) + 1
			for dx in range(-r, r + 1):
				var c := folhas_m
				if dx < -floori(float(r) * 0.2):
					c = folhas_c
				elif dx > floori(float(r) * 0.3):
					c = folhas_e
				PixelArt._pintar(img, 21 + dx, y, c)
	return _salvar_cache("pinheiro", img)


static func gerar_rochedo() -> ImageTexture:
	var cached := _pegar_cache("rochedo")
	if cached != null:
		return cached
	var img := Image.create_empty(44, 32, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	PixelArt._elipse(img, 22, 26, 18.0, 5.0, Color(0.02, 0.02, 0.03, 0.50))
	PixelArt._elipse(img, 22, 18, 16.0, 11.0, Color(0.22, 0.24, 0.28, 1.0))
	PixelArt._elipse(img, 18, 15, 11.0, 7.0, Color(0.32, 0.34, 0.38, 1.0))
	PixelArt._elipse(img, 27, 21, 9.0, 6.0, Color(0.16, 0.18, 0.22, 1.0))
	PixelArt._fill(img, 14, 10, 7, 3, Color(0.18, 0.28, 0.20, 1.0))
	return _salvar_cache("rochedo", img)


# ---------------------------------------------------------------- NPC Xamã (Extração de Essências)

static func gerar_xama_npc() -> ImageTexture:
	var cached := _pegar_cache("xama_npc")
	if cached != null:
		return cached
	var img := Image.create_empty(40, 48, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Sombra no chão
	PixelArt._elipse(img, 20, 43, 12.0, 3.6, Color(0.02, 0.02, 0.04, 0.62))
	# Manto púrpura sombrio com borda rúnica dourada
	var manto_e := Color(0.16, 0.09, 0.24, 1.0)
	var manto_m := Color(0.28, 0.14, 0.42, 1.0)
	var manto_c := Color(0.44, 0.24, 0.62, 1.0)
	var ouro := Color(0.92, 0.76, 0.34, 1.0)
	var pele := Color(0.70, 0.62, 0.54, 1.0)
	var olho := Color(0.76, 0.48, 1.0, 1.0)
	var olho_br := Color(0.96, 0.88, 1.0, 1.0)
	# Corpo / túnica longa
	for y in range(18, 43):
		var frac := float(y - 18) / 25.0
		var r := 6 + floori(frac * 5.0)
		for dx in range(-r, r + 1):
			var c := manto_m
			if dx < -r + 3:
				c = manto_c
			elif dx > r - 3:
				c = manto_e
			PixelArt._pintar(img, 19 + dx, y, c)
	# Faixa e detalhes dourados no peito e barra
	PixelArt._fill(img, 13, 39, 13, 2, ouro)
	PixelArt._fill(img, 18, 22, 3, 14, ouro)
	PixelArt._fill(img, 14, 24, 11, 2, Color(0.22, 0.11, 0.32, 1.0))
	# Capuz pontudo místico
	PixelArt._elipse(img, 19, 14, 7.0, 6.5, manto_m)
	PixelArt._elipse(img, 17, 13, 4.5, 4.5, manto_c)
	PixelArt._fill(img, 16, 6, 6, 4, manto_m)
	PixelArt._fill(img, 18, 4, 3, 3, manto_c)
	# Rosto sombreado sob o capuz com olhos arcanos brilhantes
	PixelArt._elipse(img, 19, 15, 4.4, 3.8, Color(0.06, 0.04, 0.09, 1.0))
	PixelArt._fill(img, 16, 14, 2, 2, olho)
	PixelArt._fill(img, 21, 14, 2, 2, olho)
	PixelArt._pintar(img, 17, 14, olho_br)
	PixelArt._pintar(img, 21, 14, olho_br)
	# Mãos segurando o cajado ritualístico
	PixelArt._fill(img, 25, 26, 3, 3, pele)
	PixelArt._fill(img, 12, 27, 3, 3, pele)
	# Cajado de madeira escura + orbe de essência violeta flutuante no topo
	PixelArt._fill(img, 29, 11, 2, 32, Color(0.32, 0.22, 0.15, 1.0))
	PixelArt._fill(img, 30, 11, 1, 32, Color(0.46, 0.34, 0.22, 1.0))
	PixelArt._fill(img, 27, 11, 6, 2, ouro)
	PixelArt._elipse(img, 30, 8, 4.2, 4.2, Color(0.56, 0.22, 0.92, 0.65))
	PixelArt._elipse(img, 30, 8, 2.6, 2.6, olho)
	PixelArt._pintar(img, 29, 7, olho_br)
	PixelArt._pintar(img, 30, 7, olho_br)
	return _salvar_cache("xama_npc", img)


# ---------------------------------------------------------------- Interior da Taverna (640x380 -> 1280x760 em 2x)

static func gerar_mapa_taverna() -> ImageTexture:
	var cached := _pegar_cache("mapa_taverna")
	if cached != null:
		return cached
	var w := 640
	var h := 380
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)

	# 1. Fundo de pedra/madeira externa escura
	img.fill(Color(0.055, 0.044, 0.040, 1.0))

	# 2. Piso de tábuas de madeira quente (x: 32..608, y: 54..346)
	for y in range(54, 346):
		var tabua_y := (y - 54) % 10
		var linha_idx := floori(float(y - 54) / 10.0)
		var offset_x := (linha_idx % 3) * 19
		for x in range(32, 608):
			var seg_x := floori(float(x + offset_x) / 44.0)
			var junta_v := ((x + offset_x) % 44) == 0
			var tom := NoiseUtil.hash01(seg_x * 13 + linha_idx, linha_idx * 7, 19)
			var n := NoiseUtil.fbm(float(x) * 0.06, float(y) * 0.20, 73)
			var cor := Color(0.215, 0.145, 0.095).lerp(Color(0.285, 0.195, 0.125), tom * 0.65 + n * 0.35)
			if tabua_y == 0 or junta_v:
				cor = cor.darkened(0.45)
			elif tabua_y == 1:
				cor = cor.lightened(0.06)
			# Sombra suave perto das paredes
			var d_parede := mini(mini(x - 32, 607 - x), mini(y - 54, 345 - y))
			if d_parede < 16:
				cor = cor.darkened(0.32 * (1.0 - float(d_parede) / 16.0))
			img.set_pixel(x, y, cor)

	# 3. Paredes de pedra e vigas de madeira ao redor
	_pintar_parede_taverna(img, 18, 12, 604, 44)  # Norte (parede alta com prateleiras)
	_pintar_parede_taverna(img, 18, 54, 16, 294)  # Oeste
	_pintar_parede_taverna(img, 606, 54, 16, 294) # Leste
	_pintar_parede_taverna(img, 18, 344, 268, 22) # Sul-Oeste
	_pintar_parede_taverna(img, 354, 344, 268, 22)# Sul-Leste

	# 4. Tapetes bordô e dourado conectando Entrada -> Balcão, Recrutamento e Lareira
	_pintar_tapete(img, 296, 134, 48, 206, Color(0.38, 0.12, 0.11), Color(0.74, 0.56, 0.24))
	_pintar_tapete(img, 124, 196, 174, 44, Color(0.34, 0.13, 0.11), Color(0.68, 0.52, 0.22))
	_pintar_tapete(img, 344, 186, 196, 48, Color(0.36, 0.14, 0.11), Color(0.72, 0.54, 0.24))

	# 5. Estantes de garrafas e barris atrás do balcão (parede norte)
	PixelArt._fill(img, 180, 20, 280, 30, Color(0.16, 0.10, 0.06, 1.0))
	PixelArt._fill(img, 182, 22, 276, 26, Color(0.24, 0.15, 0.09, 1.0))
	for sy in [28, 38]:
		PixelArt._fill(img, 184, sy, 272, 3, Color(0.14, 0.09, 0.05, 1.0))
		for bx in range(190, 448, 12):
			var h_b := NoiseUtil.hash01(bx, sy, 55)
			var cor_g := Color(0.24, 0.58, 0.28) if h_b < 0.33 else (Color(0.78, 0.42, 0.14) if h_b < 0.66 else Color(0.56, 0.18, 0.22))
			PixelArt._fill(img, bx, sy - 6, 4, 6, cor_g)
			PixelArt._fill(img, bx + 1, sy - 8, 2, 2, cor_g.lightened(0.2))
	# Barris grandes nas pontas atrás do balcão
	for barril_x in [156, 468, 490]:
		PixelArt._elipse(img, barril_x, 66, 9.0, 10.0, Color(0.28, 0.17, 0.09, 1.0))
		PixelArt._elipse(img, barril_x, 64, 7.0, 7.0, Color(0.38, 0.24, 0.13, 1.0))
		PixelArt._fill(img, barril_x - 8, 63, 16, 2, Color(0.20, 0.20, 0.24, 1.0))
		PixelArt._fill(img, barril_x - 8, 69, 16, 2, Color(0.20, 0.20, 0.24, 1.0))

	# 6. Balcão do Taverneiro (x: 170..470, y: 86..112 -> mundo 340..940, 172..224)
	PixelArt._fill(img, 168, 84, 304, 32, Color(0.08, 0.05, 0.03, 0.65))
	PixelArt._fill(img, 170, 82, 300, 26, Color(0.36, 0.22, 0.12, 1.0))
	PixelArt._fill(img, 172, 84, 296, 12, Color(0.48, 0.31, 0.18, 1.0))
	PixelArt._fill(img, 170, 97, 300, 11, Color(0.26, 0.16, 0.09, 1.0))
	# Canecas e pergaminhos de boatos sobre o balcão
	for cx_m in [210, 256, 384, 426]:
		PixelArt._fill(img, cx_m, 88, 5, 5, Color(0.76, 0.60, 0.28, 1.0))
		PixelArt._fill(img, cx_m + 1, 87, 3, 2, Color(0.96, 0.92, 0.80, 1.0))
	# Pergaminho de boatos no centro do balcão
	PixelArt._fill(img, 308, 86, 24, 10, Color(0.86, 0.78, 0.58, 1.0))
	PixelArt._fill(img, 311, 88, 18, 2, Color(0.36, 0.24, 0.16, 1.0))
	PixelArt._fill(img, 311, 92, 14, 2, Color(0.56, 0.22, 0.16, 1.0))
	# Banquetas na frente do balcão
	for sx in [196, 244, 396, 444]:
		PixelArt._elipse(img, sx, 120, 7.0, 5.5, Color(0.10, 0.06, 0.04, 0.55))
		PixelArt._elipse(img, sx, 118, 6.0, 4.5, Color(0.42, 0.27, 0.15, 1.0))
		PixelArt._elipse(img, sx, 117, 4.0, 3.0, Color(0.52, 0.35, 0.20, 1.0))

	# 7. Área de Recrutamento (Oeste): 2 mesas grandes de carvalho + bancos + canecas
	_pintar_mesa_taverna(img, 102, 162, 86, 36)
	_pintar_mesa_taverna(img, 102, 248, 86, 36)

	# 8. Lareira de pedra na parede Leste (x: 564..606, y: 126..204 -> mundo 1128..1212, 252..408)
	PixelArt._fill(img, 558, 124, 48, 82, Color(0.18, 0.17, 0.19, 1.0))
	PixelArt._fill(img, 562, 128, 42, 74, Color(0.28, 0.27, 0.30, 1.0))
	PixelArt._fill(img, 568, 140, 32, 50, Color(0.08, 0.05, 0.04, 1.0))
	# Pedras de piso refratário na frente da lareira
	PixelArt._fill(img, 536, 132, 24, 66, Color(0.24, 0.22, 0.24, 1.0))
	PixelArt._fill(img, 538, 134, 20, 62, Color(0.32, 0.28, 0.26, 1.0))
	# Lenha na lareira
	PixelArt._fill(img, 574, 166, 18, 5, Color(0.34, 0.20, 0.10, 1.0))
	PixelArt._fill(img, 576, 172, 16, 5, Color(0.28, 0.16, 0.08, 1.0))

	# 9. Quartos / Camas de descanso coletivo (Sudeste: x: 470..594, y: 224..332)
	# Divisória parcial de madeira
	PixelArt._fill(img, 456, 224, 6, 118, Color(0.16, 0.10, 0.06, 1.0))
	PixelArt._fill(img, 457, 224, 4, 118, Color(0.30, 0.19, 0.11, 1.0))
	# 2 camas quentes com lençóis bordô/âmbar
	_pintar_cama_taverna(img, 486, 238, 36, 54, Color(0.56, 0.18, 0.16))
	_pintar_cama_taverna(img, 544, 238, 36, 54, Color(0.52, 0.34, 0.14))

	# 10. Porta de saída ao Sul (x: 286..354, y: 342..368 -> mundo 572..708, 684..736)
	PixelArt._fill(img, 286, 338, 68, 30, Color(0.18, 0.12, 0.07, 1.0))
	PixelArt._fill(img, 290, 342, 60, 22, Color(0.42, 0.28, 0.15, 1.0))
	PixelArt._fill(img, 319, 342, 2, 22, Color(0.14, 0.09, 0.05, 1.0))
	PixelArt._fill(img, 296, 330, 48, 10, Color(0.54, 0.38, 0.18, 0.90)) # Capacho iluminado

	return _salvar_cache("mapa_taverna", img)


static func _pintar_parede_taverna(img: Image, x0: int, y0: int, lw: int, lh: int) -> void:
	for y in range(y0, mini(img.get_height(), y0 + lh)):
		for x in range(x0, mini(img.get_width(), x0 + lw)):
			var bloco_y := floori(float(y - y0) / 8.0)
			var bloco_x := floori(float(x - x0 + (bloco_y % 2) * 8) / 16.0)
			var junta := ((y - y0) % 8) == 0 or ((x - x0 + (bloco_y % 2) * 8) % 16) == 0
			var h0 := NoiseUtil.hash01(bloco_x * 11, bloco_y * 17, 61)
			var c := Color(0.155, 0.140, 0.145).lerp(Color(0.235, 0.215, 0.210), h0)
			if junta:
				c = c.darkened(0.48)
			if y == y0 or y == y0 + lh - 1 or x == x0 or x == x0 + lw - 1:
				c = Color(0.09, 0.06, 0.04, 1.0)
			img.set_pixel(x, y, c)


static func _pintar_tapete(img: Image, x0: int, y0: int, lw: int, lh: int, cor_base: Color, cor_borda: Color) -> void:
	for y in range(y0, mini(img.get_height(), y0 + lh)):
		for x in range(x0, mini(img.get_width(), x0 + lw)):
			var bx := mini(x - x0, x0 + lw - 1 - x)
			var by := mini(y - y0, y0 + lh - 1 - y)
			var d := mini(bx, by)
			var c := cor_base
			if d <= 1:
				c = cor_base.darkened(0.35)
			elif d == 3:
				c = cor_borda
			elif ((x + y) % 6) == 0:
				c = cor_base.lightened(0.06)
			img.set_pixel(x, y, c)


static func _pintar_mesa_taverna(img: Image, x0: int, y0: int, lw: int, lh: int) -> void:
	# Bancos acima e abaixo
	PixelArt._fill(img, x0 + 8, y0 - 11, lw - 16, 7, Color(0.28, 0.18, 0.10, 1.0))
	PixelArt._fill(img, x0 + 9, y0 - 10, lw - 18, 4, Color(0.40, 0.26, 0.14, 1.0))
	PixelArt._fill(img, x0 + 8, y0 + lh + 4, lw - 16, 7, Color(0.28, 0.18, 0.10, 1.0))
	PixelArt._fill(img, x0 + 9, y0 + lh + 5, lw - 18, 4, Color(0.40, 0.26, 0.14, 1.0))
	# Sombra da mesa
	PixelArt._fill(img, x0 - 2, y0 + 2, lw + 4, lh + 4, Color(0.05, 0.03, 0.02, 0.55))
	# Tampo da mesa
	PixelArt._fill(img, x0, y0, lw, lh, Color(0.22, 0.13, 0.07, 1.0))
	PixelArt._fill(img, x0 + 2, y0 + 2, lw - 4, lh - 6, Color(0.42, 0.27, 0.15, 1.0))
	PixelArt._fill(img, x0 + 2, y0 + 2, lw - 4, 3, Color(0.52, 0.34, 0.19, 1.0))
	# Vela e canecas sobre a mesa
	PixelArt._fill(img, x0 + lw / 2 - 2, y0 + lh / 2 - 3, 4, 5, Color(0.92, 0.86, 0.72, 1.0))
	PixelArt._fill(img, x0 + lw / 2 - 1, y0 + lh / 2 - 5, 2, 2, Color(1.0, 0.80, 0.26, 1.0))
	PixelArt._fill(img, x0 + 12, y0 + 10, 5, 5, Color(0.74, 0.58, 0.26, 1.0))
	PixelArt._fill(img, x0 + lw - 18, y0 + lh - 15, 5, 5, Color(0.74, 0.58, 0.26, 1.0))


static func _pintar_cama_taverna(img: Image, x0: int, y0: int, lw: int, lh: int, cor_cobertor: Color) -> void:
	PixelArt._fill(img, x0 - 2, y0 + 2, lw + 4, lh + 3, Color(0.05, 0.03, 0.02, 0.55))
	# Armação de madeira
	PixelArt._fill(img, x0, y0, lw, lh, Color(0.24, 0.14, 0.08, 1.0))
	PixelArt._fill(img, x0 + 2, y0 + 2, lw - 4, 6, Color(0.38, 0.24, 0.13, 1.0))
	# Travesseiro claro
	PixelArt._fill(img, x0 + 5, y0 + 9, lw - 10, 10, Color(0.86, 0.82, 0.72, 1.0))
	PixelArt._fill(img, x0 + 7, y0 + 10, lw - 14, 6, Color(0.94, 0.91, 0.84, 1.0))
	# Cobertor quente
	PixelArt._fill(img, x0 + 3, y0 + 20, lw - 6, lh - 23, cor_cobertor)
	PixelArt._fill(img, x0 + 3, y0 + 20, lw - 6, 4, Color(0.88, 0.84, 0.76, 1.0))
	PixelArt._fill(img, x0 + 5, y0 + 28, lw - 10, lh - 35, cor_cobertor.lightened(0.12))


# ---------------------------------------------------------------- NPC Taverneiro (36x44)

static func gerar_taverneiro() -> ImageTexture:
	var cached := _pegar_cache("taverneiro_npc")
	if cached != null:
		return cached
	var img := Image.create_empty(36, 44, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var contorno := Color(0.051, 0.051, 0.051, 1.0)
	var pele := Color(0.84, 0.66, 0.52, 1.0)
	var barba := Color(0.44, 0.28, 0.16, 1.0)
	var camisa := Color(0.86, 0.80, 0.68, 1.0)
	var colete := Color(0.36, 0.18, 0.12, 1.0)
	var avental := Color(0.68, 0.56, 0.38, 1.0)
	var caneca := Color(0.82, 0.64, 0.24, 1.0)

	# Corpo robusto com colete + avental
	PixelArt._fill(img, 9, 17, 18, 22, contorno)
	PixelArt._fill(img, 10, 18, 16, 20, colete)
	PixelArt._fill(img, 12, 21, 12, 17, avental)
	PixelArt._fill(img, 13, 18, 10, 4, camisa)
	# Mangas da camisa
	PixelArt._fill(img, 6, 19, 5, 10, contorno)
	PixelArt._fill(img, 7, 20, 3, 8, camisa)
	PixelArt._fill(img, 25, 19, 5, 10, contorno)
	PixelArt._fill(img, 26, 20, 3, 8, camisa)
	# Mãos + caneca espumante na mão direita
	PixelArt._fill(img, 7, 27, 3, 3, pele)
	PixelArt._fill(img, 26, 26, 3, 3, pele)
	PixelArt._fill(img, 27, 21, 6, 7, contorno)
	PixelArt._fill(img, 28, 22, 4, 5, caneca)
	PixelArt._fill(img, 28, 20, 4, 2, Color(0.98, 0.96, 0.88, 1.0))
	# Cabeça + barba cheia + olhos
	PixelArt._elipse(img, 18, 11, 7.2, 7.2, contorno)
	PixelArt._elipse(img, 18, 11, 6.0, 6.0, pele)
	PixelArt._fill(img, 13, 5, 10, 3, barba.darkened(0.18))
	PixelArt._fill(img, 15, 10, 2, 2, contorno)
	PixelArt._fill(img, 20, 10, 2, 2, contorno)
	PixelArt._elipse(img, 18, 15, 5.8, 3.6, barba)
	PixelArt._fill(img, 15, 13, 6, 2, barba.lightened(0.12))
	# Botas
	PixelArt._fill(img, 11, 38, 5, 4, contorno)
	PixelArt._fill(img, 20, 38, 5, 4, contorno)
	return _salvar_cache("taverneiro_npc", img)

class_name CharacterArt
extends RefCounted
## Carregamento e cache dos sprites pixel art das 4 classes ativas
## (Guerreiro, Ladino, Patrulheiro e Sacerdote), com filtro Nearest e SpriteFrames.

const CAMINHOS_CLASSE := {
	"guerreiro": "res://sprites/characters/warrior.png",
	"ladino": "res://sprites/characters/rogue.png",
	"patrulheiro": "res://sprites/characters/ranger.png",
	"sacerdote": "res://sprites/characters/priest.png",
}

const CAMINHOS_CLASSE_COSTAS := {
	"guerreiro": "res://sprites/characters/warrior_back.png",
	"ladino": "res://sprites/characters/rogue_back.png",
	"patrulheiro": "res://sprites/characters/ranger_back.png",
	"sacerdote": "res://sprites/characters/priest_back.png",
}

## Orientação natural do PNG original de cada classe:
## true = sprite original já aponta/olha para a esquerda; false = aponta/olha para a direita.
const OLHA_ESQUERDA_PADRAO := {
	"guerreiro": false,
	"ladino": false,
	"patrulheiro": false,
	"sacerdote": false,
}

static var _cache_texturas: Dictionary = {}
static var _cache_texturas_costas: Dictionary = {}
static var _cache_imagens: Dictionary = {}
static var _cache_imagens_costas: Dictionary = {}
static var _cache_frames: Dictionary = {}
static var _cache_cadaver: ImageTexture
static var _cache_anel_turno: ImageTexture


static func normalizar_classe(classe_id: String) -> String:
	var cid := classe_id.to_lower()
	if CAMINHOS_CLASSE.has(cid):
		return cid
	return "guerreiro"


static func tamanho_quadro(classe_id: String) -> Vector2:
	var tex := textura_classe(classe_id)
	if tex != null:
		var s := tex.get_size()
		if s.x > 0.0 and s.y > 0.0:
			return s
	return Vector2(64.0, 64.0)


static func escala_para_altura(classe_id: String, altura_desejada: float) -> float:
	var h := tamanho_quadro(classe_id).y
	if h <= 0.0:
		return 1.0
	return altura_desejada / h


static func flip_h_para_direcao(classe_id: String, dir_x: int) -> bool:
	var cid := normalizar_classe(classe_id)
	var olha_esq := bool(OLHA_ESQUERDA_PADRAO.get(cid, false))
	if dir_x < 0:
		return not olha_esq
	if dir_x > 0:
		return olha_esq
	return false


static func _extrair_quadros(img: Image) -> Array[Texture2D]:
	var lista: Array[Texture2D] = []
	if img == null or img.is_empty():
		return lista
	var w := img.get_width()
	var h := img.get_height()
	var qtd := 1
	if h > 0 and w >= h * 2 and (w % h == 0):
		qtd = w / h
	var fw := w / qtd
	for i in qtd:
		var sub := Image.create_empty(fw, h, false, Image.FORMAT_RGBA8)
		sub.blit_rect(img, Rect2i(i * fw, 0, fw, h), Vector2i.ZERO)
		lista.append(ImageTexture.create_from_image(sub))
	return lista


static func textura_classe(classe_id: String) -> Texture2D:
	var cid := normalizar_classe(classe_id)
	if _cache_texturas.has(cid):
		return _cache_texturas[cid] as Texture2D
	var img := _imagem_classe(cid)
	if img != null:
		var quadros := _extrair_quadros(img)
		if not quadros.is_empty():
			_cache_texturas[cid] = quadros[0]
			return quadros[0]
	var caminho := String(CAMINHOS_CLASSE[cid])
	if ResourceLoader.exists(caminho):
		var res := ResourceLoader.load(caminho)
		if res is Texture2D:
			var t_res := res as Texture2D
			if t_res.get_width() >= t_res.get_height() * 2 and t_res.get_height() > 0:
				var atlas := AtlasTexture.new()
				atlas.atlas = t_res
				atlas.region = Rect2(0, 0, t_res.get_height(), t_res.get_height())
				_cache_texturas[cid] = atlas
				return atlas
			_cache_texturas[cid] = t_res
			return t_res
	return PixelArt.gerar_emblema(cid)


static func textura_classe_costas(classe_id: String) -> Texture2D:
	var cid := normalizar_classe(classe_id)
	if _cache_texturas_costas.has(cid):
		return _cache_texturas_costas[cid] as Texture2D
	var img := _imagem_classe_costas(cid)
	if img != null:
		var quadros := _extrair_quadros(img)
		if not quadros.is_empty():
			_cache_texturas_costas[cid] = quadros[0]
			return quadros[0]
	return textura_classe(cid)


static func _carregar_imagem_arquivo(caminho: String) -> Image:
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
	if img != null:
		if img.is_compressed():
			img.decompress()
		if img.get_format() != Image.FORMAT_RGBA8:
			img.convert(Image.FORMAT_RGBA8)
	return img


static func _imagem_classe(classe_id: String) -> Image:
	var cid := normalizar_classe(classe_id)
	if _cache_imagens.has(cid):
		return _cache_imagens[cid] as Image
	var img := _carregar_imagem_arquivo(String(CAMINHOS_CLASSE[cid]))
	if img != null:
		_cache_imagens[cid] = img
	return img


static func _imagem_classe_costas(classe_id: String) -> Image:
	var cid := normalizar_classe(classe_id)
	if _cache_imagens_costas.has(cid):
		return _cache_imagens_costas[cid] as Image
	var img := _carregar_imagem_arquivo(String(CAMINHOS_CLASSE_COSTAS[cid]))
	if img != null:
		_cache_imagens_costas[cid] = img
	return img


static func frames_classe(classe_id: String) -> SpriteFrames:
	var cid := normalizar_classe(classe_id)
	if _cache_frames.has(cid):
		return _cache_frames[cid] as SpriteFrames

	var base_img := _imagem_classe(cid)
	if base_img == null:
		return PixelArt.gerar_frames_jogador()

	var frames := SpriteFrames.new()
	if frames.has_animation("default"):
		frames.remove_animation("default")

	var quadros_frente := _extrair_quadros(base_img)
	if quadros_frente.is_empty():
		return PixelArt.gerar_frames_jogador()

	var costas_img := _imagem_classe_costas(cid)
	var quadros_costas := _extrair_quadros(costas_img) if costas_img != null else []
	if quadros_costas.is_empty():
		quadros_costas = quadros_frente

	# Cima usa o spritesheet _back.png (4 frames); baixo e laterais usam o spritesheet frontal (4 frames) com flip_h.
	var dirs := {
		"baixo": quadros_frente,
		"cima": quadros_costas,
		"direita": quadros_frente,
		"esquerda": quadros_frente,
	}
	for nome_dir in dirs:
		var lista: Array[Texture2D] = dirs[nome_dir]
		var anim_parado := "parado_" + String(nome_dir)
		frames.add_animation(anim_parado)
		if lista.size() >= 4:
			frames.add_frame(anim_parado, lista[0])
			frames.add_frame(anim_parado, lista[2])
			frames.set_animation_speed(anim_parado, 2.8)
			frames.set_animation_loop(anim_parado, true)
		else:
			frames.add_frame(anim_parado, lista[0])
			frames.set_animation_speed(anim_parado, 1.0)
			frames.set_animation_loop(anim_parado, false)

		var anim_andar := "andar_" + String(nome_dir)
		frames.add_animation(anim_andar)
		if lista.size() >= 4:
			for q in lista:
				frames.add_frame(anim_andar, q)
			frames.set_animation_speed(anim_andar, 7.5)
			frames.set_animation_loop(anim_andar, true)
		else:
			var passo_img := _deslocar_y(base_img, -2)
			frames.add_frame(anim_andar, ImageTexture.create_from_image(passo_img))
			frames.add_frame(anim_andar, lista[0])
			frames.set_animation_speed(anim_andar, 8.0)
			frames.set_animation_loop(anim_andar, true)

	_cache_frames[cid] = frames
	return frames


static func _deslocar_y(orig: Image, dy: int) -> Image:
	var w := orig.get_width()
	var h := orig.get_height()
	var nova := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	nova.fill(Color(0, 0, 0, 0))
	var dst := Vector2i(0, dy)
	nova.blit_rect(orig, Rect2i(0, 0, w, h), dst)
	return nova


static func textura_cadaver() -> ImageTexture:
	if _cache_cadaver != null:
		return _cache_cadaver
	var path := "res://sprites/environment/pois/poi_cadaver.png"
	var res: Texture2D = load(path) as Texture2D if ResourceLoader.exists(path) else null
	var img_hd: Image = res.get_image() if res != null else null
	if img_hd == null:
		var abs_p := ProjectSettings.globalize_path(path)
		if FileAccess.file_exists(abs_p):
			img_hd = Image.load_from_file(abs_p)
	if img_hd != null and not img_hd.is_empty():
		var resized: Image = img_hd.duplicate()
		resized.resize(64, 64, Image.INTERPOLATE_LANCZOS)
		_cache_cadaver = ImageTexture.create_from_image(resized)
		return _cache_cadaver
	var img := Image.create_empty(28, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# Poça escura de sangue sob o corpo caído
	PixelArt._elipse(img, 14, 17, 11.0, 4.5, Color(0.32, 0.05, 0.05, 0.85))
	PixelArt._elipse(img, 13, 16, 8.0, 3.0, Color(0.48, 0.08, 0.08, 0.90))
	# Capa caída + crânio / lápide improvisada de combate
	PixelArt._fill(img, 7, 12, 14, 6, Color(0.18, 0.17, 0.20, 1.0))
	PixelArt._fill(img, 9, 10, 10, 5, Color(0.28, 0.26, 0.30, 1.0))
	# Pequeno crânio pálido e cruz de espada fincada
	PixelArt._elipse(img, 14, 11, 3.6, 3.0, Color(0.76, 0.72, 0.65, 1.0))
	PixelArt._pintar(img, 13, 11, Color(0.08, 0.07, 0.09, 1.0))
	PixelArt._pintar(img, 15, 11, Color(0.08, 0.07, 0.09, 1.0))
	PixelArt._fill(img, 19, 3, 2, 13, Color(0.64, 0.64, 0.70, 1.0))
	PixelArt._fill(img, 16, 6, 8, 2, Color(0.78, 0.62, 0.28, 1.0))
	_cache_cadaver = ImageTexture.create_from_image(img)
	return _cache_cadaver


static func textura_anel_turno() -> ImageTexture:
	if _cache_anel_turno != null:
		return _cache_anel_turno
	var img := Image.create_empty(28, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in 16:
		for x in 28:
			var dx := (float(x) - 13.5) / 11.5
			var dy := (float(y) - 7.5) / 5.5
			var d := sqrt(dx * dx + dy * dy)
			if d >= 0.72 and d <= 1.0:
				var a := 0.92 if (d >= 0.80 and d <= 0.94) else 0.45
				img.set_pixel(x, y, Color(1.0, 0.82, 0.28, a))
	_cache_anel_turno = ImageTexture.create_from_image(img)
	return _cache_anel_turno


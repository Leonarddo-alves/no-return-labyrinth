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
	"guerreiro": true,
	"ladino": false,
	"patrulheiro": true,
	"sacerdote": true,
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


static func flip_h_para_direcao(classe_id: String, dir_x: int) -> bool:
	var cid := normalizar_classe(classe_id)
	var olha_esq := bool(OLHA_ESQUERDA_PADRAO.get(cid, false))
	if dir_x < 0:
		return not olha_esq
	if dir_x > 0:
		return olha_esq
	return false


static func textura_classe(classe_id: String) -> Texture2D:
	var cid := normalizar_classe(classe_id)
	if _cache_texturas.has(cid):
		return _cache_texturas[cid] as Texture2D
	var img := _imagem_classe(cid)
	if img != null:
		var tex := ImageTexture.create_from_image(img)
		_cache_texturas[cid] = tex
		return tex
	var caminho := String(CAMINHOS_CLASSE[cid])
	if ResourceLoader.exists(caminho):
		var res := ResourceLoader.load(caminho)
		if res is Texture2D:
			_cache_texturas[cid] = res
			return res as Texture2D
	return PixelArt.gerar_emblema(cid)


static func textura_classe_costas(classe_id: String) -> Texture2D:
	var cid := normalizar_classe(classe_id)
	if _cache_texturas_costas.has(cid):
		return _cache_texturas_costas[cid] as Texture2D
	var img := _imagem_classe_costas(cid)
	if img != null:
		var tex := ImageTexture.create_from_image(img)
		_cache_texturas_costas[cid] = tex
		return tex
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

	var img_base := base_img.duplicate() as Image
	var passo_base := _deslocar_y(img_base, -2)
	var tex_parado := ImageTexture.create_from_image(img_base)
	var tex_passo := ImageTexture.create_from_image(passo_base)

	var costas_img := _imagem_classe_costas(cid)
	var tex_costas_parado: Texture2D = tex_parado
	var tex_costas_passo: Texture2D = tex_passo
	if costas_img != null:
		var img_c := costas_img.duplicate() as Image
		var passo_c := _deslocar_y(img_c, -2)
		tex_costas_parado = ImageTexture.create_from_image(img_c)
		tex_costas_passo = ImageTexture.create_from_image(passo_c)

	# Cima usa o sprite _back.png; baixo e laterais usam o sprite frontal com flip_h no nó visual.
	var pares_dir := {
		"baixo": [tex_parado, tex_passo],
		"cima": [tex_costas_parado, tex_costas_passo],
		"direita": [tex_parado, tex_passo],
		"esquerda": [tex_parado, tex_passo],
	}
	for nome_dir in pares_dir:
		var par: Array = pares_dir[nome_dir]
		var t_parado: Texture2D = par[0]
		var t_passo: Texture2D = par[1]
		frames.add_animation("parado_" + String(nome_dir))
		frames.add_frame("parado_" + String(nome_dir), t_parado)
		frames.set_animation_speed("parado_" + String(nome_dir), 1.0)
		frames.set_animation_loop("parado_" + String(nome_dir), false)

		frames.add_animation("andar_" + String(nome_dir))
		frames.add_frame("andar_" + String(nome_dir), t_passo)
		frames.add_frame("andar_" + String(nome_dir), t_parado)
		frames.set_animation_speed("andar_" + String(nome_dir), 8.0)
		frames.set_animation_loop("andar_" + String(nome_dir), true)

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


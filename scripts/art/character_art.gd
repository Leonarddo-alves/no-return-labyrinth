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

static var _cache_texturas: Dictionary = {}
static var _cache_imagens: Dictionary = {}
static var _cache_frames: Dictionary = {}


static func normalizar_classe(classe_id: String) -> String:
	var cid := classe_id.to_lower()
	if CAMINHOS_CLASSE.has(cid):
		return cid
	return "guerreiro"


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


static func _imagem_classe(classe_id: String) -> Image:
	var cid := normalizar_classe(classe_id)
	if _cache_imagens.has(cid):
		return _cache_imagens[cid] as Image
	var caminho := String(CAMINHOS_CLASSE[cid])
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
		_cache_imagens[cid] = img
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

	var img_dir := base_img.duplicate() as Image
	var img_esq := base_img.duplicate() as Image
	img_esq.flip_x()

	var passo_dir := _deslocar_y(img_dir, -2)
	var passo_esq := _deslocar_y(img_esq, -2)

	var tex_dir := ImageTexture.create_from_image(img_dir)
	var tex_esq := ImageTexture.create_from_image(img_esq)
	var tex_passo_dir := ImageTexture.create_from_image(passo_dir)
	var tex_passo_esq := ImageTexture.create_from_image(passo_esq)

	var mapa_tex := {
		"baixo": [tex_dir, tex_passo_dir],
		"cima": [tex_dir, tex_passo_dir],
		"direita": [tex_dir, tex_passo_dir],
		"esquerda": [tex_esq, tex_passo_esq],
	}

	for nome_dir in mapa_tex:
		var par: Array = mapa_tex[nome_dir]
		var parado_tex: Texture2D = par[0]
		var passo_tex: Texture2D = par[1]
		frames.add_animation("parado_" + String(nome_dir))
		frames.add_frame("parado_" + String(nome_dir), parado_tex)
		frames.set_animation_speed("parado_" + String(nome_dir), 1.0)
		frames.set_animation_loop("parado_" + String(nome_dir), false)

		frames.add_animation("andar_" + String(nome_dir))
		frames.add_frame("andar_" + String(nome_dir), passo_tex)
		frames.add_frame("andar_" + String(nome_dir), parado_tex)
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

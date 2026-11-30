class_name ElderArt
extends RefCounted
## Configuração modular de Santuários e Anciões para as 4 classes ativas
## (Guerreiro, Ladino, Patrulheiro e Sacerdote), com fallback seguro para o Guerreiro.

const CONFIG_CLASSE := {
	"guerreiro": {
		"titulo": "SANTUÁRIO DO GUERREIRO",
		"anciao_nome": "Ancião Kaelen, Lâmina Quebrada",
		"fala": "Aço sem juramento se parte no primeiro golpe. Escolha a trilha que moldará sua carne e sua guarda — não há retorno após selá-la.",
		"mapa": "res://sprites/sanctuaries/sanctuary_warrior.jpg",
		"elder_sprite": "res://sprites/elders/elder_warrior.png",
		"cor_tema": Color(0.96, 0.74, 0.36, 1.0),
		"braseiros": [
			Vector2(589.0, 179.0),
			Vector2(850.0, 179.0),
			Vector2(280.0, 531.0),
			Vector2(1161.0, 528.0),
			Vector2(508.0, 648.0),
			Vector2(932.0, 647.0),
		],
	},
	"ladino": {
		"titulo": "SANTUÁRIO DO LADINO",
		"anciao_nome": "Anciã Nyra, Fio Silencioso",
		"fala": "Nas trevas, um corte certo vale por dez golpes cegos. Selar uma trilha exige sangue frio e precisão absoluta.",
		"mapa": "res://sprites/sanctuaries/sanctuary_rogue.png",
		"elder_sprite": "res://sprites/elders/elder_rogue.png",
		"cor_tema": Color(0.76, 0.64, 0.92, 1.0),
		"braseiros": [
			Vector2(589.0, 179.0),
			Vector2(850.0, 179.0),
			Vector2(280.0, 531.0),
			Vector2(1161.0, 528.0),
			Vector2(508.0, 648.0),
			Vector2(932.0, 647.0),
		],
	},
	"patrulheiro": {
		"titulo": "SANTUÁRIO DO PATRULHEIRO",
		"anciao_nome": "Ancião Fenris, Olho da Névoa",
		"fala": "Quem lê a pedra e o silêncio sobrevive à caverna. Escolha a trilha de caça que guiará seus passos no escuro.",
		"mapa": "res://sprites/sanctuaries/sanctuary_ranger.png",
		"elder_sprite": "res://sprites/elders/elder_ranger.png",
		"cor_tema": Color(0.56, 0.84, 0.52, 1.0),
		"braseiros": [
			Vector2(589.0, 179.0),
			Vector2(850.0, 179.0),
			Vector2(280.0, 531.0),
			Vector2(1161.0, 528.0),
			Vector2(508.0, 648.0),
			Vector2(932.0, 647.0),
		],
	},
	"sacerdote": {
		"titulo": "SANTUÁRIO DO SACERDOTE",
		"anciao_nome": "Ancião Aurelius, Portador da Chama",
		"fala": "A fé protege a mente quando a tocha falha — mas toda bênção cobra disciplina. Escolha seu voto diante do altar.",
		"mapa": "res://sprites/sanctuaries/sanctuary_priest.png",
		"elder_sprite": "res://sprites/elders/elder_priest.png",
		"cor_tema": Color(0.98, 0.86, 0.48, 1.0),
		"braseiros": [
			Vector2(589.0, 179.0),
			Vector2(850.0, 179.0),
			Vector2(280.0, 531.0),
			Vector2(1161.0, 528.0),
			Vector2(508.0, 648.0),
			Vector2(932.0, 647.0),
		],
	},
}

static var _cache_mapas: Dictionary = {}
static var _cache_elders: Dictionary = {}


static func dados(classe_id: String) -> Dictionary:
	var cid := CharacterArt.normalizar_classe(classe_id)
	return CONFIG_CLASSE.get(cid, CONFIG_CLASSE["guerreiro"])


static func _carregar_imagem(caminho: String) -> ImageTexture:
	if ResourceLoader.exists(caminho):
		var res := ResourceLoader.load(caminho)
		if res is Texture2D:
			var t_img := (res as Texture2D).get_image()
			if t_img != null and not t_img.is_empty():
				if t_img.is_compressed():
					t_img.decompress()
				return ImageTexture.create_from_image(t_img)
	var abs_p := ProjectSettings.globalize_path(caminho)
	if FileAccess.file_exists(abs_p):
		var img := Image.load_from_file(abs_p)
		if img != null and not img.is_empty():
			return ImageTexture.create_from_image(img)
	return null


static func textura_mapa(classe_id: String) -> Texture2D:
	var cid := CharacterArt.normalizar_classe(classe_id)
	if _cache_mapas.has(cid):
		return _cache_mapas[cid] as Texture2D
	var d := dados(cid)
	var caminho := String(d.get("mapa", ""))
	var tex := _carregar_imagem(caminho)
	if tex == null and cid != "guerreiro":
		tex = _carregar_imagem(String(CONFIG_CLASSE["guerreiro"]["mapa"]))
	if tex != null:
		_cache_mapas[cid] = tex
	return tex


static func textura_anciao(classe_id: String) -> Texture2D:
	var cid := CharacterArt.normalizar_classe(classe_id)
	if _cache_elders.has(cid):
		return _cache_elders[cid] as Texture2D
	var d := dados(cid)
	var caminho := String(d.get("elder_sprite", ""))
	var tex := _carregar_imagem(caminho)
	if tex == null and cid != "guerreiro":
		tex = _carregar_imagem(String(CONFIG_CLASSE["guerreiro"]["elder_sprite"]))
	if tex != null:
		_cache_elders[cid] = tex
	return tex

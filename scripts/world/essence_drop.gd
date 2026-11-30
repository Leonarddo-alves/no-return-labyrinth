class_name EssenceDrop
extends Area2D
## Drop visual de Essência no chão do labirinto (5 raridades na spritesheet horizontal).
## Frames: 0=Comum (Branca), 1=Incomum (Azul), 2=Rara (Roxa), 3=Lendária (Laranja/Dourada), 4=Chefe (Vermelha).

const CAMINHO_SHEET := "res://sprites/souls/essencia_drop.png"

enum Raridade {
	COMUM = 0,     # Branca / Prata
	INCOMUM = 1,   # Azul
	RARA = 2,      # Roxa
	LENDARIA = 3,  # Laranja / Dourada
	CHEFE = 4      # Vermelha (Boss)
}

## Escolha a raridade no Inspetor ou passe via código ao instanciar o drop
@export var raridade: Raridade = Raridade.COMUM

## Arraste o Sprite2D da essência para este campo no Inspetor
@export var sprite_essencia: Sprite2D

## Marque como true se estiver usando a imagem com fundo preto (remove o preto automaticamente)
@export var remover_fundo_preto: bool = true

static var _cache_sheet: Texture2D = null
static var _cache_atlas: Dictionary = {}

var _tempo: float = 0.0
var _y_inicial: float = 0.0
var _escala_base: Vector2 = Vector2.ONE


static func textura_sheet() -> Texture2D:
	if _cache_sheet != null:
		return _cache_sheet
	if ResourceLoader.exists(CAMINHO_SHEET):
		var res := ResourceLoader.load(CAMINHO_SHEET)
		if res is Texture2D:
			_cache_sheet = res as Texture2D
			return _cache_sheet
	var abs_p := ProjectSettings.globalize_path(CAMINHO_SHEET)
	if FileAccess.file_exists(abs_p):
		var img := Image.load_from_file(abs_p)
		if img != null and not img.is_empty():
			_cache_sheet = ImageTexture.create_from_image(img)
			return _cache_sheet
	return null


static func textura_raridade(rar: int) -> Texture2D:
	var idx := clampi(rar, 0, 4)
	if _cache_atlas.has(idx):
		return _cache_atlas[idx] as Texture2D
	var sheet := textura_sheet()
	if sheet == null:
		return null
	var fw := floori(sheet.get_width() / 5.0)
	var fh := int(sheet.get_height())
	var atlas := AtlasTexture.new()
	atlas.atlas = sheet
	atlas.region = Rect2(idx * fw, 0, fw, fh)
	_cache_atlas[idx] = atlas
	return atlas


static func raridade_por_essencia(essencia_id: String) -> int:
	var rk := EssenciaDB.rank(essencia_id)
	match rk:
		"Boss":
			return Raridade.CHEFE
		"Lendário":
			return Raridade.LENDARIA
		"Épico", "Raro":
			return Raridade.RARA
		"Incomum":
			return Raridade.INCOMUM
		_:
			return Raridade.COMUM


func _ready() -> void:
	if sprite_essencia == null:
		sprite_essencia = get_node_or_null("SpriteEssencia") as Sprite2D
	if sprite_essencia != null:
		_y_inicial = sprite_essencia.position.y
		_escala_base = sprite_essencia.scale
	configurar_visual()


func configurar_visual() -> void:
	if sprite_essencia == null:
		sprite_essencia = get_node_or_null("SpriteEssencia") as Sprite2D
	if sprite_essencia == null:
		return

	if sprite_essencia.texture == null:
		sprite_essencia.texture = textura_sheet()
	sprite_essencia.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	# Divide a spritesheet horizontal em 5 colunas (frames 0 a 4)
	sprite_essencia.hframes = 5
	sprite_essencia.vframes = 1
	sprite_essencia.frame = clampi(int(raridade), 0, 4)

	# Remove o fundo preto usando Blend Mode Add (opcional)
	if remover_fundo_preto:
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		sprite_essencia.material = mat
	else:
		sprite_essencia.material = null


func definir_escala_sprite(nova_escala: Vector2) -> void:
	_escala_base = nova_escala
	if sprite_essencia != null:
		sprite_essencia.scale = _escala_base


func _process(delta: float) -> void:
	# Animação sutil de flutuação no chão da grade
	if sprite_essencia != null:
		_tempo += delta * 3.0
		sprite_essencia.position.y = _y_inicial + sin(_tempo) * 3.0
		var pulso := 1.0 + 0.06 * sin(_tempo * 1.45)
		sprite_essencia.scale = _escala_base * pulso


## Chame esta função quando o monstro morrer e instanciar a essência
func definir_raridade(nova_raridade: int) -> void:
	raridade = clampi(nova_raridade, 0, 4) as Raridade
	configurar_visual()

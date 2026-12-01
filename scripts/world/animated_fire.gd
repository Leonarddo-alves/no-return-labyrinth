class_name AnimatedFire
extends Node2D
## Efeito orgânico de fogo para fogueira central e braseiros sem formas sólidas/triangulares:
## partículas aditivas suaves (CanvasItemMaterial Add) + faíscas/brasas + fumaça leve + PointLight2D com flicker.

@export_enum("fogueira", "braseiro", "chama_fogueira", "chama_braseiro") var estilo := "chama_fogueira"
@export var energia_base := 1.40
@export var escala_luz := 4.6
@export var cor_luz := Color(1.0, 0.64, 0.26, 1.0)
@export var fase_flicker := 0.0

@onready var chamas_aditivas: CPUParticles2D = $ChamasAditivas
@onready var faiscas: CPUParticles2D = $Faiscas
@onready var fumaca: CPUParticles2D = $Fumaca
@onready var luz: PointLight2D = $LuzFogo
@onready var som_fogo: AudioStreamPlayer2D = get_node_or_null("SomFogo") as AudioStreamPlayer2D

static var _mat_aditivo: CanvasItemMaterial
static var _tex_glow_suave: ImageTexture

var _tempo := 0.0


func _ready() -> void:
	_tempo = fase_flicker * 1.7
	_aplicar_visual()


func configurar(p_estilo: String, p_energia: float, p_escala_luz: float, p_fase: float = 0.0) -> void:
	estilo = p_estilo
	energia_base = p_energia
	escala_luz = p_escala_luz
	fase_flicker = p_fase
	if is_node_ready():
		_aplicar_visual()


static func _material_aditivo() -> CanvasItemMaterial:
	if _mat_aditivo == null:
		_mat_aditivo = CanvasItemMaterial.new()
		_mat_aditivo.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_mat_aditivo.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _mat_aditivo


static func _textura_glow() -> ImageTexture:
	if _tex_glow_suave == null:
		_tex_glow_suave = PixelArt.gerar_textura_luz(24)
	return _tex_glow_suave


func _aplicar_visual() -> void:
	var eh_fog := estilo == "fogueira" or estilo == "chama_fogueira"
	var mat_add := _material_aditivo()
	var tex_glow := _textura_glow()

	# 0. Áudio espacial de crepitar da chama (AudioStreamPlayer2D no barramento SFX)
	if som_fogo != null:
		som_fogo.bus = "SFX"
		som_fogo.volume_db = -13.0 if eh_fog else -19.0
		som_fogo.max_distance = 360.0 if eh_fog else 240.0
		if som_fogo.stream is AudioStreamWAV:
			(som_fogo.stream as AudioStreamWAV).loop_mode = AudioStreamWAV.LOOP_FORWARD
		if not som_fogo.playing:
			som_fogo.play()

	# 1. Luz dinâmica quente com flicker suave no chão ao redor
	if luz != null:
		luz.texture = PixelArt.gerar_textura_luz(96)
		luz.color = cor_luz
		luz.energy = energia_base
		luz.texture_scale = escala_luz
		luz.shadow_enabled = false
		luz.position = Vector2(0, -6)

	# 2. Camada sutil de partículas de chama com brilho aditivo (Add) dançando na base
	if chamas_aditivas != null:
		chamas_aditivas.material = mat_add
		chamas_aditivas.texture = tex_glow
		chamas_aditivas.position = Vector2(0, -4 if eh_fog else -3)
		chamas_aditivas.amount = 18 if eh_fog else 11
		chamas_aditivas.lifetime = 0.65 if eh_fog else 0.52
		chamas_aditivas.preprocess = 0.4
		chamas_aditivas.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
		chamas_aditivas.emission_sphere_radius = 10.0 if eh_fog else 5.5
		chamas_aditivas.direction = Vector2(0.0, -1.0)
		chamas_aditivas.spread = 22.0
		chamas_aditivas.gravity = Vector2(0.0, -26.0)
		chamas_aditivas.initial_velocity_min = 10.0 if eh_fog else 7.0
		chamas_aditivas.initial_velocity_max = 26.0 if eh_fog else 18.0
		chamas_aditivas.scale_amount_min = 0.75 if eh_fog else 0.45
		chamas_aditivas.scale_amount_max = 1.45 if eh_fog else 0.90
		var grad_chama := Gradient.new()
		grad_chama.offsets = PackedFloat32Array([0.0, 0.25, 0.65, 1.0])
		grad_chama.colors = PackedColorArray([
			Color(1.0, 0.90, 0.48, 0.0),
			Color(1.0, 0.72, 0.26, 0.36),
			Color(0.98, 0.38, 0.08, 0.22),
			Color(0.80, 0.16, 0.03, 0.0),
		])
		chamas_aditivas.color_ramp = grad_chama
		chamas_aditivas.emitting = true

	# 3. Brasas e faíscas pequenas subindo em amarelo-quente e laranja com fade suave
	if faiscas != null:
		faiscas.material = mat_add
		faiscas.position = Vector2(0, -8 if eh_fog else -6)
		faiscas.amount = 18 if eh_fog else 10
		faiscas.lifetime = 1.35 if eh_fog else 1.05
		faiscas.preprocess = 0.5
		faiscas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		faiscas.emission_rect_extents = Vector2(12.0 if eh_fog else 6.0, 4.0)
		faiscas.direction = Vector2(0.0, -1.0)
		faiscas.spread = 32.0
		faiscas.gravity = Vector2(0.0, -14.0)
		faiscas.initial_velocity_min = 12.0
		faiscas.initial_velocity_max = 32.0
		faiscas.damping_min = 4.0
		faiscas.damping_max = 10.0
		faiscas.scale_amount_min = 1.6
		faiscas.scale_amount_max = 2.8
		var grad_faisca := Gradient.new()
		grad_faisca.offsets = PackedFloat32Array([0.0, 0.35, 0.75, 1.0])
		grad_faisca.colors = PackedColorArray([
			Color(1.0, 0.95, 0.62, 1.0),
			Color(1.0, 0.72, 0.24, 0.92),
			Color(0.96, 0.38, 0.10, 0.55),
			Color(0.85, 0.18, 0.04, 0.0),
		])
		faiscas.color_ramp = grad_faisca
		faiscas.emitting = true

	# 4. Fumaça leve e suave subindo acima das chamas
	if fumaca != null:
		fumaca.texture = tex_glow
		fumaca.position = Vector2(0, -18 if eh_fog else -14)
		fumaca.amount = 7 if eh_fog else 4
		fumaca.lifetime = 2.1
		fumaca.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		fumaca.emission_rect_extents = Vector2(7.0 if eh_fog else 4.0, 2.0)
		fumaca.direction = Vector2(0.10, -1.0).normalized()
		fumaca.spread = 16.0
		fumaca.gravity = Vector2(1.5, -5.0)
		fumaca.initial_velocity_min = 6.0
		fumaca.initial_velocity_max = 13.0
		fumaca.scale_amount_min = 0.65 if eh_fog else 0.45
		fumaca.scale_amount_max = 1.25 if eh_fog else 0.85
		var grad_fum := Gradient.new()
		grad_fum.offsets = PackedFloat32Array([0.0, 0.3, 1.0])
		grad_fum.colors = PackedColorArray([
			Color(0.32, 0.30, 0.34, 0.0),
			Color(0.30, 0.28, 0.32, 0.15),
			Color(0.24, 0.23, 0.26, 0.0),
		])
		fumaca.color_ramp = grad_fum
		fumaca.emitting = true


func _process(delta: float) -> void:
	_tempo += delta
	if luz == null:
		return
	var onda_e := 0.91 + 0.055 * sin(_tempo * 6.4 + fase_flicker) + 0.028 * sin(_tempo * 13.7 + fase_flicker * 1.9) + 0.015 * sin(_tempo * 21.1 + fase_flicker * 0.6)
	var onda_s := 0.96 + 0.028 * sin(_tempo * 4.9 + fase_flicker * 1.3) + 0.014 * sin(_tempo * 11.2 + fase_flicker)
	luz.energy = energia_base * onda_e
	luz.texture_scale = escala_luz * onda_s

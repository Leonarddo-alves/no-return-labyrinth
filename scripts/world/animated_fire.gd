class_name AnimatedFire
extends Node2D
## Cena reutilizável de fogo animado em pixel art 16-bit:
## AnimatedSprite2D (6 frames) + CPUParticles2D (faíscas e fumaça) + PointLight2D com flicker orgânico.

@export_enum("fogueira", "braseiro") var estilo := "fogueira"
@export var energia_base := 1.45
@export var escala_luz := 4.8
@export var cor_luz := Color(1.0, 0.64, 0.26, 1.0)
@export var fase_flicker := 0.0

@onready var chama: AnimatedSprite2D = $Chama
@onready var faiscas: CPUParticles2D = $Faiscas
@onready var fumaca: CPUParticles2D = $Fumaca
@onready var luz: PointLight2D = $LuzFogo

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


func _aplicar_visual() -> void:
	var eh_fog := estilo == "fogueira"
	if chama != null:
		chama.sprite_frames = CityArt.gerar_frames_fogo(estilo)
		chama.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		chama.scale = Vector2(2.0, 2.0)
		chama.position = Vector2(0, -14 if eh_fog else -16)
		chama.play("queimar")
		chama.frame = int(absf(fase_flicker) * 2.0) % 6
	if luz != null:
		luz.texture = PixelArt.gerar_textura_luz(96)
		luz.color = cor_luz
		luz.energy = energia_base
		luz.texture_scale = escala_luz
		luz.shadow_enabled = false
		luz.position = Vector2(0, -10)
	if faiscas != null:
		faiscas.position = Vector2(0, -12 if eh_fog else -16)
		faiscas.amount = 14 if eh_fog else 8
		faiscas.lifetime = 1.15 if eh_fog else 0.9
		faiscas.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		faiscas.emission_rect_extents = Vector2(10.0 if eh_fog else 5.0, 3.0)
		faiscas.direction = Vector2(0.0, -1.0)
		faiscas.spread = 28.0
		faiscas.gravity = Vector2(0.0, -14.0)
		faiscas.initial_velocity_min = 12.0
		faiscas.initial_velocity_max = 30.0
		faiscas.scale_amount_min = 1.5
		faiscas.scale_amount_max = 2.6
		faiscas.color = Color(1.0, 0.76, 0.30, 0.95)
		faiscas.emitting = true
	if fumaca != null:
		fumaca.position = Vector2(0, -22 if eh_fog else -24)
		fumaca.amount = 8 if eh_fog else 5
		fumaca.lifetime = 1.9
		fumaca.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		fumaca.emission_rect_extents = Vector2(7.0 if eh_fog else 4.0, 2.0)
		fumaca.direction = Vector2(0.12, -1.0).normalized()
		fumaca.spread = 18.0
		fumaca.gravity = Vector2(2.0, -6.0)
		fumaca.initial_velocity_min = 7.0
		fumaca.initial_velocity_max = 15.0
		fumaca.scale_amount_min = 3.0
		fumaca.scale_amount_max = 5.5
		fumaca.color = Color(0.28, 0.27, 0.30, 0.24)
		fumaca.emitting = true


func _process(delta: float) -> void:
	_tempo += delta
	if luz == null:
		return
	var onda_e := 0.91 + 0.055 * sin(_tempo * 6.4 + fase_flicker) + 0.028 * sin(_tempo * 13.7 + fase_flicker * 1.9) + 0.015 * sin(_tempo * 21.1 + fase_flicker * 0.6)
	var onda_s := 0.96 + 0.028 * sin(_tempo * 4.9 + fase_flicker * 1.3) + 0.014 * sin(_tempo * 11.2 + fase_flicker)
	luz.energy = energia_base * onda_e
	luz.texture_scale = escala_luz * onda_s

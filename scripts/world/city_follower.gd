class_name CityFollower
extends Node2D
## Seguidor pacífico de um NPC contratado da party no Hub da Cidade.
## Reutiliza os frames pixel art do jogador com tonalidade da classe e mantém distância mínima.

const CORES_CLASSE := {
	"guerreiro": Color(0.92, 0.84, 0.76, 1.0),
	"ladino": Color(0.74, 0.88, 0.78, 1.0),
	"patrulheiro": Color(0.84, 0.90, 0.68, 1.0),
	"sacerdote": Color(0.98, 0.92, 0.72, 1.0),
}

var character_id := ""
var classe_id := "guerreiro"
var nome_exibicao := ""
var alvo: Node2D = null
var distancia_minima := 38.0
var velocidade := 152.0
var limites := Rect2(80.0, 80.0, 1120.0, 640.0)

var _corpo: AnimatedSprite2D
var _sombra: Sprite2D
var _rotulo: Label
var _dir := Vector2i.DOWN
var _animador: SpriteAnimator2D = null
var _tempo_passo := 0.0


func configurar(p_id: String, p_nome: String, p_classe_id: String, p_alvo: Node2D, p_limites: Rect2) -> void:
	character_id = p_id
	nome_exibicao = p_nome
	classe_id = p_classe_id
	alvo = p_alvo
	limites = p_limites
	_montar_visual()


var _escala_corpo: float = 0.78
const _Y_CORPO_BASE: float = -15.0


func _montar_visual() -> void:
	_escala_corpo = CharacterArt.escala_para_altura(classe_id, 50.0)
	if _sombra == null:
		_sombra = Sprite2D.new()
		_sombra.texture = PixelArt.gerar_sombra()
		_sombra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sombra.scale = Vector2(Consts.TILE, Consts.TILE) / float(Consts.ART_TILE) * 0.85
		_sombra.modulate = Color(1, 1, 1, 0.70)
		_sombra.position = Vector2(0, 11)
		add_child(_sombra)
	if _corpo == null:
		_corpo = AnimatedSprite2D.new()
		_corpo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_corpo.scale = Vector2(_escala_corpo, _escala_corpo)
		_corpo.position = Vector2(0, _Y_CORPO_BASE)
		add_child(_corpo)
	_corpo.sprite_frames = CharacterArt.frames_classe(classe_id)
	_corpo.scale = Vector2(_escala_corpo, _escala_corpo)
	_corpo.position = Vector2(0, _Y_CORPO_BASE)
	_corpo.modulate = Color.WHITE
	if _animador == null:
		_animador = SpriteAnimator2D.new()
		_animador.name = "SpriteAnimator2D"
		add_child(_animador)
		_animador.configurar(_corpo, self)
		_animador.atualizar_base(Vector2(_escala_corpo, _escala_corpo), Vector2(0, _Y_CORPO_BASE))
	else:
		_animador.atualizar_base(Vector2(_escala_corpo, _escala_corpo), Vector2(0, _Y_CORPO_BASE))
	if _rotulo == null:
		_rotulo = Label.new()
		_rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_rotulo.custom_minimum_size = Vector2(120, 0)
		_rotulo.position = Vector2(-60, -48)
		_rotulo.z_index = 10
		_rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_rotulo.add_theme_font_size_override("font_size", 9)
		_rotulo.add_theme_color_override("font_color", Color(0.88, 0.84, 0.72))
		_rotulo.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
		_rotulo.add_theme_constant_override("outline_size", 3)
		add_child(_rotulo)
	_rotulo.text = "%s" % nome_exibicao
	_tocar("parado_baixo")


func teletransportar_perto(pos_lider: Vector2, ordem: int) -> void:
	var ang := PI * 0.75 + float(ordem) * 0.65
	var desloc := Vector2(cos(ang), sin(ang)) * (distancia_minima * float(ordem + 1) * 0.78)
	var dest := pos_lider + desloc
	position = Vector2(
		clampf(dest.x, limites.position.x, limites.position.x + limites.size.x),
		clampf(dest.y, limites.position.y, limites.position.y + limites.size.y)
	)
	_tocar("parado_" + _nome_dir(_dir))


func _process(delta: float) -> void:
	_tempo_passo += delta
	if alvo == null or not is_instance_valid(alvo):
		return
	var diff := alvo.position - position
	var dist := diff.length()
	if dist > distancia_minima + 2.0:
		if _animador != null:
			_animador.idle_ativo = false
		var passo := minf(dist - distancia_minima, velocidade * delta)
		var dir_vec := diff / dist
		var nova := position + dir_vec * passo
		position = Vector2(
			clampf(nova.x, limites.position.x, limites.position.x + limites.size.x),
			clampf(nova.y, limites.position.y, limites.position.y + limites.size.y)
		)
		if dir_vec.x < -0.01:
			_corpo.flip_h = CharacterArt.flip_h_para_direcao(classe_id, -1)
		elif dir_vec.x > 0.01:
			_corpo.flip_h = CharacterArt.flip_h_para_direcao(classe_id, 1)
		if absf(dir_vec.x) >= absf(dir_vec.y):
			_dir = Vector2i.RIGHT if dir_vec.x > 0.0 else Vector2i.LEFT
		else:
			_dir = Vector2i.DOWN if dir_vec.y > 0.0 else Vector2i.UP
		_corpo.position.y = _Y_CORPO_BASE - absf(sin(_tempo_passo * 11.0)) * 2.2
		_corpo.scale = Vector2(_escala_corpo, _escala_corpo)
		_tocar("andar_" + _nome_dir(_dir))
	else:
		if _animador != null:
			_animador.idle_ativo = true
		_tocar("parado_" + _nome_dir(_dir))


func _tocar(anim: String) -> void:
	if _corpo == null or _corpo.sprite_frames == null:
		return
	if _corpo.sprite_frames.has_animation(anim) and _corpo.animation != anim:
		_corpo.animation = anim
		_corpo.play()


func _nome_dir(d: Vector2i) -> String:
	if d == Vector2i.UP:
		return "cima"
	if d == Vector2i.DOWN:
		return "baixo"
	if d == Vector2i.LEFT:
		return "esquerda"
	return "direita"

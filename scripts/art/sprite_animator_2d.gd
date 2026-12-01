class_name SpriteAnimator2D
extends Node
## Controlador modular de animações procedurais 2D + suporte a spritesheets (hframes/vframes e AnimatedSprite2D).
## Preserva filtro Nearest, alinhamento na grade e Y-Sort em personagens, NPCs, inimigos e chefes.

signal ataque_impacto
signal animacao_concluida(nome: String)

var alvo_visual: CanvasItem = null
var raiz_movimento: Node2D = null

var escala_base: Vector2 = Vector2.ONE
var pos_base: Vector2 = Vector2.ZERO
var cor_base: Color = Color.WHITE

# Configuração de respiração idle
var idle_ativo: bool = true
var idle_velocidade: float = 2.6
var idle_amp_y: float = 0.85
var idle_amp_escala: float = 0.024
var fase_idle: float = 0.0

# Suporte a spritesheet (Sprite2D com hframes/vframes) ou AnimatedSprite2D
var modo_spritesheet: bool = false
var _sheet_anims: Dictionary = {} # "idle" | "ataque" | "dano" -> Array[int] de quadros
var _sheet_fps: float = 7.0
var _sheet_anim_atual: String = "idle"
var _sheet_frame_idx: int = 0
var _sheet_timer: float = 0.0
var _sheet_loop: bool = true

var _tempo: float = 0.0
var _em_acao: bool = false
var _em_impacto: bool = false
var _tw_passo: Tween = null
var _tw_ataque: Tween = null
var _tw_impacto: Tween = null


func configurar(p_alvo: CanvasItem, p_raiz: Node2D = null, p_fase: float = -1.0) -> void:
	alvo_visual = p_alvo
	raiz_movimento = p_raiz
	if alvo_visual != null:
		alvo_visual.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		cor_base = alvo_visual.modulate
		if alvo_visual is Node2D:
			var n2 := alvo_visual as Node2D
			escala_base = n2.scale
			pos_base = n2.position
		elif alvo_visual is Control:
			var ctrl := alvo_visual as Control
			escala_base = ctrl.scale
			pos_base = ctrl.position
	if p_fase >= 0.0:
		fase_idle = p_fase
	else:
		fase_idle = fmod(float(absi(get_instance_id())) * 0.73, TAU)


func atualizar_base(p_escala: Vector2, p_pos: Vector2) -> void:
	escala_base = p_escala
	pos_base = p_pos


func configurar_spritesheet(sprite: Sprite2D, textura: Texture2D, hframes: int, vframes: int = 1, animacoes: Dictionary = {}, fps: float = 7.0) -> void:
	## Permite trocar um sprite único por um spritesheet com hframes/vframes (Idle, Ataque, Dano)
	## mantendo exatamente o alinhamento, escala base e filtro Nearest na grade.
	if sprite == null or textura == null:
		return
	sprite.texture = textura
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.centered = true
	sprite.hframes = maxi(1, hframes)
	sprite.vframes = maxi(1, vframes)
	sprite.frame = 0
	alvo_visual = sprite
	modo_spritesheet = (sprite.hframes * sprite.vframes) > 1
	_sheet_fps = maxf(1.0, fps)
	_sheet_anims = animacoes.duplicate(true)
	if _sheet_anims.is_empty() and modo_spritesheet:
		var total := sprite.hframes * sprite.vframes
		var quadros_idle: Array[int] = []
		for i in total:
			quadros_idle.append(i)
		_sheet_anims["idle"] = quadros_idle
	_tocar_sheet("idle", true)


func trocar_textura_spritesheet(textura: Texture2D) -> void:
	## Troca a textura ativa de um Sprite2D em modo spritesheet (ex.: frente <-> _back)
	## preservando hframes/vframes e o quadro de animação atual.
	if textura == null or not (alvo_visual is Sprite2D):
		return
	var spr := alvo_visual as Sprite2D
	if spr.texture == textura:
		return
	spr.texture = textura
	spr.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var total := maxi(1, spr.hframes * spr.vframes)
	spr.frame = clampi(spr.frame, 0, total - 1)


static func criar_frames_de_spritesheet(textura: Texture2D, hframes: int, vframes: int = 1, linhas_anim: Dictionary = {}, fps: float = 7.0) -> SpriteFrames:
	## Utilitário para construir SpriteFrames (AnimatedSprite2D) a partir de qualquer spritesheet
	## com animações nomeadas (ex.: {"idle": [0, 1], "ataque": [2, 3], "dano": [4]}).
	var sf := SpriteFrames.new()
	if sf.has_animation("default"):
		sf.remove_animation("default")
	if textura == null:
		return sf
	var cols := maxi(1, hframes)
	var rows := maxi(1, vframes)
	var fw := float(textura.get_width()) / float(cols)
	var fh := float(textura.get_height()) / float(rows)
	var mapa := linhas_anim
	if mapa.is_empty():
		var todos: Array[int] = []
		for i in (cols * rows):
			todos.append(i)
		mapa = {"idle": todos}
	for nome_anim in mapa.keys():
		var anim_str := String(nome_anim)
		sf.add_animation(anim_str)
		sf.set_animation_speed(anim_str, maxf(1.0, fps))
		sf.set_animation_loop(anim_str, anim_str == "idle" or anim_str.begins_with("parado") or anim_str.begins_with("andar"))
		var indices: Array = mapa[nome_anim]
		for idx_v in indices:
			var idx := clampi(int(idx_v), 0, cols * rows - 1)
			var cx := idx % cols
			var cy := idx / cols
			var atlas := AtlasTexture.new()
			atlas.atlas = textura
			atlas.region = Rect2(float(cx) * fw, float(cy) * fh, fw, fh)
			sf.add_frame(anim_str, atlas)
	return sf


func _tocar_sheet(nome: String, em_loop: bool = true) -> void:
	if alvo_visual is AnimatedSprite2D:
		var aspr := alvo_visual as AnimatedSprite2D
		if aspr.sprite_frames != null and aspr.sprite_frames.has_animation(nome):
			aspr.play(nome)
		return
	if not modo_spritesheet or not (alvo_visual is Sprite2D):
		return
	if not _sheet_anims.has(nome):
		return
	_sheet_anim_atual = nome
	_sheet_frame_idx = 0
	_sheet_timer = 0.0
	_sheet_loop = em_loop
	var quadros: Array = _sheet_anims[nome]
	if not quadros.is_empty():
		(alvo_visual as Sprite2D).frame = int(quadros[0])


func _process(delta: float) -> void:
	_tempo += delta
	if alvo_visual == null or not is_instance_valid(alvo_visual):
		return

	# Avanço de quadros de spritesheet (quando usando hframes/vframes)
	if modo_spritesheet and (alvo_visual is Sprite2D) and _sheet_anims.has(_sheet_anim_atual):
		var quadros: Array = _sheet_anims[_sheet_anim_atual]
		if quadros.size() > 1:
			_sheet_timer += delta
			var intervalo := 1.0 / _sheet_fps
			if _sheet_timer >= intervalo:
				_sheet_timer -= intervalo
				_sheet_frame_idx += 1
				if _sheet_frame_idx >= quadros.size():
					if _sheet_loop:
						_sheet_frame_idx = 0
					else:
						_tocar_sheet("idle", true)
						return
				(alvo_visual as Sprite2D).frame = int(quadros[_sheet_frame_idx])

	# Respiração idle procedural contínua (não conflita com passo, ataque ou impacto)
	if idle_ativo and not _em_acao and not _em_impacto:
		var onda := sin(_tempo * idle_velocidade + fase_idle)
		var sx := escala_base.x * (1.0 - onda * idle_amp_escala * 0.45)
		var sy := escala_base.y * (1.0 + onda * idle_amp_escala)
		var py := pos_base.y - onda * idle_amp_y
		if alvo_visual is Node2D:
			var n2 := alvo_visual as Node2D
			n2.scale = Vector2(sx, sy)
			n2.position = Vector2(pos_base.x, py)
		elif alvo_visual is Control:
			var ctrl := alvo_visual as Control
			ctrl.pivot_offset = ctrl.size * 0.5
			ctrl.scale = Vector2(sx, sy)


func animar_passo(destino: Vector2, duracao: float = 0.13, altura_quique: float = 3.2) -> Tween:
	## Deslocamento suave entre células da grade com leve quique de passo.
	if raiz_movimento == null or not is_instance_valid(raiz_movimento):
		return null
	if _tw_passo != null and _tw_passo.is_valid():
		_tw_passo.kill()
	_em_acao = true
	var tw := raiz_movimento.create_tween()
	_tw_passo = tw
	tw.set_parallel(true)
	tw.tween_property(raiz_movimento, "position", destino, duracao).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	if alvo_visual is Node2D:
		var n2 := alvo_visual as Node2D
		var metade := duracao * 0.48
		var seq := raiz_movimento.create_tween()
		seq.tween_property(n2, "position:y", pos_base.y - altura_quique, metade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
		seq.parallel().tween_property(n2, "scale", Vector2(escala_base.x * 0.96, escala_base.y * 1.05), metade)
		seq.tween_property(n2, "position:y", pos_base.y, duracao - metade).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		seq.parallel().tween_property(n2, "scale", escala_base, duracao - metade)
	tw.set_parallel(false)
	tw.tween_callback(func() -> void:
		_em_acao = false
		_restaurar_transform()
		animacao_concluida.emit("passo")
	)
	return tw


func animar_ataque(alvo_mundo_ou_dir: Vector2, distancia: float = 11.0, usar_direcao_direta: bool = false) -> Tween:
	## Avanço rápido em direção ao alvo na grade (ou na arena) com retorno à posição original.
	if alvo_visual == null or not is_instance_valid(alvo_visual):
		return null
	if _tw_ataque != null and _tw_ataque.is_valid():
		_tw_ataque.kill()
	_em_acao = true
	_tocar_sheet("ataque", false)

	var dir := alvo_mundo_ou_dir
	if not usar_direcao_direta and raiz_movimento != null:
		dir = alvo_mundo_ou_dir - raiz_movimento.position
	if dir.length_squared() < 0.001:
		dir = Vector2.RIGHT
	var desloc := dir.normalized() * distancia

	var no_tw: Node = raiz_movimento if raiz_movimento != null else alvo_visual
	var tw := no_tw.create_tween()
	_tw_ataque = tw

	if alvo_visual is Node2D:
		var n2 := alvo_visual as Node2D
		tw.tween_property(n2, "position", pos_base + desloc, 0.075).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.parallel().tween_property(n2, "scale", Vector2(escala_base.x * 1.08, escala_base.y * 0.94), 0.075)
		tw.tween_callback(func() -> void: ataque_impacto.emit())
		tw.tween_interval(0.03)
		tw.tween_property(n2, "position", pos_base, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
		tw.parallel().tween_property(n2, "scale", escala_base, 0.11)
	elif alvo_visual is Control:
		var ctrl := alvo_visual as Control
		var base_ctrl := ctrl.position
		tw.tween_property(ctrl, "position", base_ctrl + desloc, 0.075).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func() -> void: ataque_impacto.emit())
		tw.tween_interval(0.03)
		tw.tween_property(ctrl, "position", base_ctrl, 0.11).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	tw.tween_callback(func() -> void:
		_em_acao = false
		_restaurar_transform()
		_tocar_sheet("idle", true)
		animacao_concluida.emit("ataque")
	)
	return tw


func animar_impacto(critico: bool = false, mutilacao: bool = false) -> Tween:
	## Flash rápido de impacto, leve tremor no alvo e destaque extra em crítico ou mutilação anatômica.
	if alvo_visual == null or not is_instance_valid(alvo_visual):
		return null
	if _tw_impacto != null and _tw_impacto.is_valid():
		_tw_impacto.kill()
	_em_impacto = true
	_tocar_sheet("dano", false)

	var cor_flash := Color(2.3, 2.3, 2.3, 1.0)
	var amp_tremor := 3.2
	var escala_pop := 1.07
	var passos_tremor := 3
	if mutilacao:
		cor_flash = Color(3.0, 0.55, 0.45, 1.0)
		amp_tremor = 7.0
		escala_pop = 1.18
		passos_tremor = 5
	elif critico:
		cor_flash = Color(2.8, 2.15, 0.65, 1.0)
		amp_tremor = 5.2
		escala_pop = 1.13
		passos_tremor = 4

	var no_tw: Node = raiz_movimento if raiz_movimento != null else alvo_visual
	var tw := no_tw.create_tween()
	_tw_impacto = tw
	alvo_visual.modulate = cor_flash

	var pos_ref := pos_base
	if alvo_visual is Control:
		pos_ref = (alvo_visual as Control).position

	if alvo_visual is Node2D:
		(alvo_visual as Node2D).scale = escala_base * escala_pop
	elif alvo_visual is Control:
		var ctrl := alvo_visual as Control
		ctrl.pivot_offset = ctrl.size * 0.5
		ctrl.scale = escala_base * escala_pop

	for i in passos_tremor:
		var sinal := -1.0 if (i % 2 == 0) else 1.0
		var decai := 1.0 - float(i) / float(passos_tremor + 1)
		var off := Vector2(sinal * amp_tremor * decai, (-1.5 if mutilacao else 0.0) * decai)
		if alvo_visual is Node2D:
			tw.tween_property(alvo_visual, "position", pos_ref + off, 0.032)
		elif alvo_visual is Control:
			tw.tween_property(alvo_visual, "position", pos_ref + off, 0.032)

	tw.tween_property(alvo_visual, "modulate", cor_base, 0.10)
	if alvo_visual is Node2D:
		tw.parallel().tween_property(alvo_visual, "position", pos_base, 0.07)
		tw.parallel().tween_property(alvo_visual, "scale", escala_base, 0.09)
	elif alvo_visual is Control:
		tw.parallel().tween_property(alvo_visual, "position", pos_ref, 0.07)
		tw.parallel().tween_property(alvo_visual, "scale", escala_base, 0.09)

	tw.tween_callback(func() -> void:
		_em_impacto = false
		_restaurar_transform()
		_tocar_sheet("idle", true)
		animacao_concluida.emit("impacto")
	)
	return tw


func _restaurar_transform() -> void:
	if alvo_visual == null or not is_instance_valid(alvo_visual):
		return
	alvo_visual.modulate = cor_base
	if alvo_visual is Node2D:
		var n2 := alvo_visual as Node2D
		n2.scale = escala_base
		n2.position = pos_base
	elif alvo_visual is Control:
		var ctrl := alvo_visual as Control
		ctrl.scale = escala_base

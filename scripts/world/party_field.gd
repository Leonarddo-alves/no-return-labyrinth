class_name PartyField
extends Node2D
## Camada visual da party no grid do Labirinto (aliados 1..3 em fila tática / caterpillar):
## usa os sprites pixel art de cada classe, acompanha o histórico de tiles do líder sem bloquear
## colisão, exibe indicador pulsante de turno ativo e vira marcador de cadáver se o aliado morrer.

const ALTURA_ALIADO := 40.0
const CORPO_Y_BASE := -10.0

var _mapa: Caverna
var _unidades: Dictionary = {} # char_id -> Dictionary(no, corpo, sombra, cadaver, indicador, rotulo, celula, tween)
var _tempo := 0.0


func construir(mapa: Caverna, run) -> void:
	_mapa = mapa
	for filho in get_children():
		filho.queue_free()
	_unidades.clear()
	if mapa == null or run == null:
		return
	var grupo: Array[PlayerCharacter] = run.party()
	for i in range(1, grupo.size()):
		var aliado: PlayerCharacter = grupo[i]
		if aliado == null:
			continue
		_criar_unidade(aliado, run)
	sincronizar(run, false)


func _criar_unidade(m: PlayerCharacter, run) -> void:
	var cel: Vector2i = run.expedition.posicao_de(m) if run.expedition != null else run.posicao
	var raiz := Node2D.new()
	raiz.name = "Aliado_%s" % m.id
	raiz.position = _mapa.celula_para_mundo(cel)
	add_child(raiz)

	var sombra := Sprite2D.new()
	sombra.texture = PixelArt.gerar_sombra()
	sombra.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sombra.scale = Vector2(Consts.TILE, Consts.TILE) / float(Consts.ART_TILE) * 0.88
	sombra.modulate = Color(1, 1, 1, 0.70)
	sombra.position = Vector2(0, 11)
	raiz.add_child(sombra)

	var indicador := Node2D.new()
	indicador.name = "IndicadorTurno"
	indicador.visible = false
	var anel := Sprite2D.new()
	anel.texture = CharacterArt.textura_anel_turno()
	anel.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	anel.scale = Vector2(1.35, 1.35)
	anel.position = Vector2(0, 10)
	anel.light_mask = 0
	indicador.add_child(anel)
	var seta := Label.new()
	seta.text = "▼"
	seta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	seta.custom_minimum_size = Vector2(24, 0)
	seta.position = Vector2(-12, -44)
	seta.z_index = 14
	seta.light_mask = 0
	seta.add_theme_font_size_override("font_size", 11)
	seta.add_theme_color_override("font_color", Color(1.0, 0.85, 0.32))
	seta.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	seta.add_theme_constant_override("outline_size", 3)
	indicador.add_child(seta)
	raiz.add_child(indicador)

	var esc_al := CharacterArt.escala_para_altura(m.classe_id, ALTURA_ALIADO)
	var corpo := AnimatedSprite2D.new()
	corpo.sprite_frames = CharacterArt.frames_classe(m.classe_id)
	corpo.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	corpo.scale = Vector2(esc_al, esc_al)
	corpo.position = Vector2(0, CORPO_Y_BASE)
	corpo.play("parado_baixo")
	raiz.add_child(corpo)

	var anim := SpriteAnimator2D.new()
	anim.name = "SpriteAnimator2D"
	raiz.add_child(anim)
	anim.configurar(corpo, raiz, float(_unidades.size() + 1) * 1.35)
	anim.atualizar_base(Vector2(esc_al, esc_al), Vector2(0, CORPO_Y_BASE))

	var cadaver := Sprite2D.new()
	cadaver.name = "MarcadorCadaver"
	cadaver.texture = CharacterArt.textura_cadaver()
	cadaver.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cadaver.scale = Vector2(1.15, 1.15)
	cadaver.position = Vector2(0, 2)
	cadaver.visible = false
	raiz.add_child(cadaver)

	var rotulo := Label.new()
	rotulo.text = m.nome.left(10)
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rotulo.custom_minimum_size = Vector2(100, 0)
	rotulo.position = Vector2(-50, -34)
	rotulo.z_index = 10
	rotulo.light_mask = 0
	rotulo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rotulo.add_theme_font_size_override("font_size", 8)
	rotulo.add_theme_color_override("font_color", Color(0.86, 0.84, 0.76))
	rotulo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.95))
	rotulo.add_theme_constant_override("outline_size", 3)
	raiz.add_child(rotulo)

	_unidades[m.id] = {
		"no": raiz,
		"corpo": corpo,
		"anim": anim,
		"sombra": sombra,
		"cadaver": cadaver,
		"indicador": indicador,
		"rotulo": rotulo,
		"celula": cel,
		"tween": null,
	}


func sincronizar(run, animar := true) -> void:
	if _mapa == null or run == null or run.expedition == null:
		return
	var nevoa: FogOfWar = run.nevoa
	var grupo: Array[PlayerCharacter] = run.party()
	var ativo: PlayerCharacter = run.player

	for i in range(1, grupo.size()):
		var m: PlayerCharacter = grupo[i]
		if m == null:
			continue
		if not _unidades.has(m.id):
			_criar_unidade(m, run)
		var u: Dictionary = _unidades[m.id]
		var no: Node2D = u["no"]
		var corpo: AnimatedSprite2D = u["corpo"]
		var sombra: Sprite2D = u["sombra"]
		var cadaver: Sprite2D = u["cadaver"]
		var indicador: Node2D = u["indicador"]
		var rotulo: Label = u["rotulo"]
		var cel_nova: Vector2i = run.expedition.posicao_de(m)
		var cel_ant: Vector2i = u["celula"]
		var vivo := m.esta_vivo()

		# Visibilidade integrada ao Fog of War
		if nevoa != null:
			no.visible = nevoa.visivel_em(cel_nova) or (not vivo and nevoa.explorado_em(cel_nova))
		else:
			no.visible = true

		# Estado vivo vs marcador de cadáver
		corpo.visible = vivo
		sombra.visible = vivo
		cadaver.visible = not vivo
		indicador.visible = vivo and (m == ativo)
		if vivo:
			rotulo.text = m.nome.left(10)
			rotulo.add_theme_color_override("font_color", Color(1.0, 0.88, 0.42) if m == ativo else Color(0.86, 0.84, 0.76))
		else:
			rotulo.text = "† %s" % m.nome.left(8)
			rotulo.add_theme_color_override("font_color", Color(0.76, 0.34, 0.30))

		# Movimento suave no grid
		var alvo_mundo := _mapa.celula_para_mundo(cel_nova)
		if cel_nova != cel_ant:
			var delta_c := cel_nova - cel_ant
			u["celula"] = cel_nova
			var dir_nome := "baixo"
			if absf(float(delta_c.x)) > absf(float(delta_c.y)):
				dir_nome = "direita" if delta_c.x > 0 else "esquerda"
				corpo.flip_h = CharacterArt.flip_h_para_direcao(m.classe_id, delta_c.x)
			else:
				dir_nome = "baixo" if delta_c.y > 0 else "cima"
				if dir_nome == "cima":
					corpo.flip_h = false
			var tw_ant = u["tween"]
			if tw_ant != null and tw_ant is Tween and (tw_ant as Tween).is_valid():
				(tw_ant as Tween).kill()
			if animar and vivo:
				if corpo.sprite_frames != null and corpo.sprite_frames.has_animation("andar_" + dir_nome):
					corpo.play("andar_" + dir_nome)
				var anim_u: SpriteAnimator2D = u.get("anim", null) as SpriteAnimator2D
				var tw: Tween = anim_u.animar_passo(alvo_mundo, 0.13, 3.0) if anim_u != null else null
				if tw != null:
					u["tween"] = tw
					tw.tween_callback(func() -> void:
						if is_instance_valid(corpo) and corpo.sprite_frames != null and corpo.sprite_frames.has_animation("parado_" + dir_nome):
							corpo.play("parado_" + dir_nome)
					)
				else:
					no.position = alvo_mundo
			else:
				no.position = alvo_mundo
				if vivo and corpo.sprite_frames != null and corpo.sprite_frames.has_animation("parado_" + dir_nome):
					corpo.play("parado_" + dir_nome)
		elif not animar:
			no.position = alvo_mundo


func quantidade_unidades() -> int:
	return _unidades.size()


func unidade_de(char_id: String) -> Dictionary:
	return _unidades.get(char_id, {})


func animar_ataque(char_id: String, alvo_mundo: Vector2) -> void:
	var u: Dictionary = _unidades.get(char_id, {})
	var anim_u: SpriteAnimator2D = u.get("anim", null) as SpriteAnimator2D
	if anim_u != null:
		anim_u.animar_ataque(alvo_mundo, 10.0)


func animar_impacto(char_id: String, critico: bool = false, mutilacao: bool = false) -> void:
	var u: Dictionary = _unidades.get(char_id, {})
	var anim_u: SpriteAnimator2D = u.get("anim", null) as SpriteAnimator2D
	if anim_u != null:
		anim_u.animar_impacto(critico, mutilacao)


func _process(delta: float) -> void:
	_tempo += delta
	var pulso := 0.72 + 0.28 * sin(_tempo * 6.5)
	for cid in _unidades:
		var u: Dictionary = _unidades[cid]
		var ind: Node2D = u["indicador"]
		if ind != null and ind.visible:
			ind.modulate.a = pulso

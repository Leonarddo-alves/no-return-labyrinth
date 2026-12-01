extends Node
## Autoload AudioManager:
## - Barramentos reais AudioServer: Master, Music e SFX (sincronizados com os sliders de Configurações).
## - Pool polifônico de AudioStreamPlayer com play_sfx(nome_som, variar_pitch = true) (pitch 0.92..1.08).
## - Reprodutor de BGM/Ambiência em loop contínuo (assets/audio/bgm/) com crossfade suave.
## - Ignora silenciosamente arquivos ausentes para evitar travamentos.

const SFX_DIR := "res://assets/audio/sfx/"
const BGM_DIR := "res://assets/audio/bgm/"
const MUSIC_DIR := "res://assets/audio/music/"
const POOL_TAMANHO := 14

const BUS_MASTER := "Master"
const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"

const MAPA_EVENTOS := {
	# Combate (novos SFX dark fantasy medievais)
	"sword_slash": ["sword_slash.wav"],
	"dagger_hit": ["dagger_hit.wav"],
	"arrow_shoot": ["arrow_shoot.wav"],
	"magic_cast": ["magic_cast.wav"],
	"player_hurt": ["player_hurt.wav"],
	"enemy_death": ["enemy_death.wav"],
	"boss_roar": ["boss_roar.wav"],

	"ataque": ["sword_slash.wav", "dagger_hit.wav"],
	"ataque_acerto": ["sword_slash.wav", "dagger_hit.wav"],
	"ataque_critico": ["sword_slash.wav"],
	"ataque_mutilacao": ["sword_slash.wav", "dagger_hit.wav"],
	"ataque_erro": ["cloth_1.ogg", "cloth_2.ogg", "dagger_hit.wav"],
	"dano": ["player_hurt.wav"],
	"dano_jogador": ["player_hurt.wav"],
	"mutilacao": ["sword_slash.wav", "player_hurt.wav"],
	"inimigo_morte": ["enemy_death.wav"],
	"magia": ["magic_cast.wav"],

	# UI e Progressão
	"ui_click": ["ui_click.wav"],
	"ui_hover": ["ui_hover.wav"],
	"ui_confirm": ["ui_click.wav", "confirmation_001.wav"],
	"ui_back": ["ui_click.wav", "back_001.wav"],
	"ui_error": ["ui_error.wav"],
	"ui_open": ["chest_open.wav", "book_open.ogg"],
	"ui_close": ["ui_click.wav", "book_close.ogg"],
	"ui_tab": ["ui_hover.wav", "book_flip_1.ogg"],
	"tutorial_ok": ["level_up.wav", "essence_pickup.wav"],
	"equip_item": ["equip_item.wav"],
	"equipar": ["equip_item.wav"],
	"essence_pickup": ["essence_pickup.wav"],
	"essencia": ["essence_pickup.wav"],
	"level_up": ["level_up.wav"],

	# Mundo, Exploração e Ambiente
	"step_stone": ["step_stone.wav"],
	"step_grass": ["step_grass.wav"],
	"passo": ["step_stone.wav"],
	"passo_pedra": ["step_stone.wav"],
	"passo_grama": ["step_grass.wav"],
	"chest_open": ["chest_open.wav"],
	"bau": ["chest_open.wav"],
	"porta": ["chest_open.wav", "door_open_1.ogg"],
	"porta_fechar": ["ui_error.wav", "door_close_1.ogg"],
	"fire_loop": ["fire_loop.wav"],
	"fogueira": ["fire_loop.wav"],

	# Sobrevivência, Comércio & Ritual
	"moedas": ["handle_coins.ogg", "handle_coins_2.ogg", "equip_item.wav"],
	"pocao": ["magic_cast.wav", "glass_001.wav"],
	"giz": ["scratch_001.wav", "scratch_002.wav", "ui_hover.wav"],
	"descanso": ["magic_cast.wav", "cloth_3.ogg"],
	"xama": ["essence_pickup.wav", "magic_cast.wav"],
	"fim_turno": ["ui_click.wav", "bong_001.wav"],
}

var _pool: Array[AudioStreamPlayer] = []
var _cursor_pool: int = 0
var _music_player: AudioStreamPlayer = null
var _music_tween: Tween = null
var _faixa_atual: String = ""
var _faixa_area_anterior: String = ""
var _cache_streams: Dictionary = {}
var _rng := RandomNumberGenerator.new()
var ultimo_pitch_usado: float = 1.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rng.randomize()
	_garantir_barramentos()

	for i in POOL_TAMANHO:
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		p.bus = BUS_SFX
		add_child(p)
		_pool.append(p)

	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = BUS_MUSIC
	add_child(_music_player)

	aplicar_volumes()


func _exit_tree() -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	for p in _pool:
		if is_instance_valid(p):
			p.stop()
			p.stream = null
	if _music_player != null and is_instance_valid(_music_player):
		_music_player.stop()
		_music_player.stream = null
	_cache_streams.clear()


func _garantir_barramentos() -> void:
	if AudioServer.get_bus_index(BUS_MUSIC) == -1:
		var idx_m := AudioServer.bus_count
		AudioServer.add_bus(idx_m)
		AudioServer.set_bus_name(idx_m, BUS_MUSIC)
		AudioServer.set_bus_send(idx_m, BUS_MASTER)
	if AudioServer.get_bus_index(BUS_SFX) == -1:
		var idx_s := AudioServer.bus_count
		AudioServer.add_bus(idx_s)
		AudioServer.set_bus_name(idx_s, BUS_SFX)
		AudioServer.set_bus_send(idx_s, BUS_MASTER)


func definir_volume_bus(nome_bus: String, valor_linear: float) -> void:
	_garantir_barramentos()
	var idx := AudioServer.get_bus_index(nome_bus)
	if idx < 0:
		return
	var v := clampf(valor_linear, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, v <= 0.005)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(0.0001, v)))


func obter_volume_bus_db(nome_bus: String) -> float:
	var idx := AudioServer.get_bus_index(nome_bus)
	if idx < 0:
		return -80.0
	return AudioServer.get_bus_volume_db(idx)


func aplicar_volumes() -> void:
	var rs := get_node_or_null("/root/RunState")
	if rs != null:
		definir_volume_bus(BUS_MASTER, float(rs.vol_geral))
		definir_volume_bus(BUS_MUSIC, float(rs.vol_musica))
		definir_volume_bus(BUS_SFX, float(rs.vol_sfx))
	else:
		definir_volume_bus(BUS_MASTER, 1.0)
		definir_volume_bus(BUS_MUSIC, 0.72)
		definir_volume_bus(BUS_SFX, 0.90)


func _resolver_caminho_sfx(nome_som: String) -> String:
	if nome_som == "":
		return ""
	# 1. Se for chave mapeada em MAPA_EVENTOS, sorteia entre os arquivos existentes
	if MAPA_EVENTOS.has(nome_som):
		var lista: Array = MAPA_EVENTOS[nome_som]
		var disponiveis: Array[String] = []
		for item in lista:
			var full := SFX_DIR + String(item)
			if ResourceLoader.exists(full):
				disponiveis.append(full)
		if not disponiveis.is_empty():
			return disponiveis[_rng.randi_range(0, disponiveis.size() - 1)]
	# 2. Caminho direto ou nome de arquivo com/sem extensão em res://assets/audio/sfx/
	var candidatos: Array[String] = []
	if nome_som.begins_with("res://"):
		candidatos.append(nome_som)
	elif nome_som.contains("."):
		candidatos.append(SFX_DIR + nome_som)
	else:
		candidatos.append(SFX_DIR + nome_som + ".wav")
		candidatos.append(SFX_DIR + nome_som + ".ogg")
		candidatos.append(SFX_DIR + nome_som + ".mp3")
	for cand in candidatos:
		if ResourceLoader.exists(cand):
			return cand
	return ""


func _resolver_caminho_bgm(nome_faixa: String) -> String:
	if nome_faixa == "":
		return ""
	if nome_faixa.begins_with("res://") and ResourceLoader.exists(nome_faixa):
		return nome_faixa
	for pasta: String in [BGM_DIR, MUSIC_DIR]:
		for ext: String in ["", ".wav", ".ogg", ".mp3"]:
			var cand: String = pasta + nome_faixa + ext
			if ResourceLoader.exists(cand):
				return cand
	return ""


func carregar_stream(caminho: String, forcar_loop: bool = false) -> AudioStream:
	if caminho == "":
		return null
	var stream: AudioStream = null
	if _cache_streams.has(caminho):
		stream = _cache_streams[caminho] as AudioStream
	else:
		if not ResourceLoader.exists(caminho):
			return null
		stream = ResourceLoader.load(caminho) as AudioStream
		if stream != null:
			_cache_streams[caminho] = stream
	if stream != null and forcar_loop:
		_garantir_loop_stream(stream)
	return stream


func _garantir_loop_stream(stream: AudioStream) -> void:
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		if wav.loop_end <= 0:
			var bytes_per_sample := 2 if wav.format == AudioStreamWAV.FORMAT_16_BITS else 1
			var canais := 2 if wav.stereo else 1
			wav.loop_end = maxi(1, wav.data.size() / (bytes_per_sample * canais))
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	elif stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = true


func play_sfx(nome_som: String, variar_pitch: bool = true, ganho_db: float = 0.0) -> bool:
	## Reproduz um efeito sonoro de res://assets/audio/sfx/ usando o pool polifônico no barramento SFX.
	## Quando variar_pitch = true, varia pitch_scale entre 0.92 e 1.08.
	## Se o arquivo não existir, ignora silenciosamente sem erro ou travamento.
	var idx_sfx := AudioServer.get_bus_index(BUS_SFX)
	if idx_sfx >= 0 and AudioServer.is_bus_mute(idx_sfx):
		return false
	var caminho := _resolver_caminho_sfx(nome_som)
	if caminho == "":
		return false
	var stream := carregar_stream(caminho, false)
	if stream == null or _pool.is_empty():
		return false

	var player: AudioStreamPlayer = _pool[_cursor_pool]
	_cursor_pool = (_cursor_pool + 1) % _pool.size()
	player.bus = BUS_SFX
	player.stream = stream
	player.volume_db = ganho_db
	ultimo_pitch_usado = _rng.randf_range(0.92, 1.08) if variar_pitch else 1.0
	player.pitch_scale = ultimo_pitch_usado
	player.play()
	return true


func play_music(nome_faixa: String, ganho_db: float = -4.0, crossfade: float = 0.55) -> bool:
	## Reproduz trilha/ambiência contínua em loop (res://assets/audio/bgm/) no barramento Music.
	if _music_player == null:
		return false
	var caminho := _resolver_caminho_bgm(nome_faixa)
	if caminho == "":
		return false
	if _faixa_atual == caminho and _music_player.playing:
		return true
	var stream := carregar_stream(caminho, true)
	if stream == null:
		return false

	# Guarda a trilha de área (não-batalha) para retomar automaticamente após combates
	if not nome_faixa.contains("battle"):
		_faixa_area_anterior = nome_faixa
	_faixa_atual = caminho

	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()

	_music_player.bus = BUS_MUSIC
	if _music_player.playing and crossfade > 0.05:
		var tw := create_tween()
		_music_tween = tw
		tw.tween_property(_music_player, "volume_db", -34.0, crossfade * 0.45)
		tw.tween_callback(func() -> void:
			if is_instance_valid(_music_player):
				_music_player.stream = stream
				_music_player.volume_db = -28.0
				_music_player.play()
		)
		tw.tween_property(_music_player, "volume_db", ganho_db, crossfade * 0.55)
	else:
		_music_player.stream = stream
		_music_player.volume_db = ganho_db
		_music_player.play()
	return true


func play_bgm(nome_faixa: String, ganho_db: float = -4.0, crossfade: float = 0.55) -> bool:
	return play_music(nome_faixa, ganho_db, crossfade)


func retomar_bgm_area(ganho_db: float = -4.0) -> bool:
	if _faixa_area_anterior == "":
		return false
	return play_music(_faixa_area_anterior, ganho_db, 0.7)


func parar_musica(fade: float = 0.4) -> void:
	if _music_player == null or not _music_player.playing:
		return
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_faixa_atual = ""
	if fade > 0.05:
		var tw := create_tween()
		_music_tween = tw
		tw.tween_property(_music_player, "volume_db", -40.0, fade)
		tw.tween_callback(func() -> void:
			if is_instance_valid(_music_player):
				_music_player.stop()
		)
	else:
		_music_player.stop()


# Aliases compatíveis com chamadas existentes
func tocar(evento: String, ganho_db: float = 0.0, pitch_var: float = 0.06) -> bool:
	return play_sfx(evento, pitch_var > 0.0, ganho_db)


func tocar_ui(subtipo: String = "ui_click") -> bool:
	return play_sfx(subtipo, false, -5.0)


func tocar_passo() -> bool:
	return play_sfx("step_stone", true, -8.5)


func tocar_passo_bioma(bioma: String) -> bool:
	if bioma == "floresta":
		return play_sfx("step_grass", true, -8.5)
	return play_sfx("step_stone", true, -8.5)


func tocar_moedas() -> bool:
	return play_sfx("moedas", true, -3.5)


func tocar_ataque(acertou: bool = true, critico: bool = false, mutilacao: bool = false) -> bool:
	if not acertou:
		return play_sfx("ataque_erro", true, -4.5)
	if mutilacao:
		return play_sfx("ataque_mutilacao", true, -1.0)
	if critico:
		return play_sfx("ataque_critico", true, -2.0)
	return play_sfx("ataque_acerto", true, -3.0)


func tocar_ataque_classe(classe_id: String, acertou: bool = true, critico: bool = false, mutilacao: bool = false, eh_habilidade: bool = false) -> bool:
	if not acertou:
		return play_sfx("ataque_erro", true, -5.0)
	var ganho := -1.0 if mutilacao else (-2.0 if critico else -3.0)
	var cid := classe_id.to_lower()
	if eh_habilidade and cid == "sacerdote":
		return play_sfx("magic_cast", true, ganho)
	match cid:
		"ladino":
			return play_sfx("dagger_hit", true, ganho)
		"patrulheiro":
			return play_sfx("arrow_shoot", true, ganho)
		"sacerdote":
			return play_sfx("magic_cast", true, ganho)
		_:
			return play_sfx("sword_slash", true, ganho)


func tocar_pocao() -> bool:
	return play_sfx("pocao", true, -3.5)


func tocar_fim_turno() -> bool:
	return play_sfx("fim_turno", false, -4.5)


func verificar_mapeamento() -> Dictionary:
	var total := 0
	var faltando: Array[String] = []
	for ev in MAPA_EVENTOS.keys():
		var lista: Array = MAPA_EVENTOS[ev]
		for arq in lista:
			total += 1
			if carregar_stream(SFX_DIR + String(arq)) == null:
				faltando.append("%s:%s" % [String(ev), String(arq)])
	return {"total": total, "faltando": faltando}

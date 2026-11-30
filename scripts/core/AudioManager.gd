extends Node
## Autoload AudioManager:
## - Barramentos reais AudioServer: Master, Music e SFX (sincronizados com os sliders de Configurações).
## - Pool polifônico de AudioStreamPlayer com play_sfx(nome_som, variar_pitch = true) (pitch 0.92..1.08).
## - Ignora silenciosamente arquivos ausentes para permitir adicionar .ogg/.wav gradualmente.

const SFX_DIR := "res://assets/audio/sfx/"
const MUSIC_DIR := "res://assets/audio/music/"
const POOL_TAMANHO := 12

const BUS_MASTER := "Master"
const BUS_MUSIC := "Music"
const BUS_SFX := "SFX"

const MAPA_EVENTOS := {
	# UI & Navegação (Interface Sounds + RPG Audio)
	"ui_click": ["click_001.wav", "click_002.wav", "click_003.wav"],
	"ui_hover": ["tick_001.wav", "tick_002.wav"],
	"ui_confirm": ["confirmation_001.wav", "confirmation_002.wav"],
	"ui_back": ["back_001.wav", "back_002.wav"],
	"ui_error": ["error_001.wav", "error_002.wav"],
	"ui_open": ["book_open.ogg", "open_001.wav"],
	"ui_close": ["book_close.ogg", "close_001.wav"],
	"ui_tab": ["book_flip_1.ogg", "book_flip_2.ogg", "book_flip_3.ogg"],
	"tutorial_ok": ["confirmation_003.wav", "maximize_006.wav"],

	# Passos (RPG Audio — 10 variações orgânicas)
	"passo": [
		"footstep_0.ogg", "footstep_1.ogg", "footstep_2.ogg", "footstep_3.ogg", "footstep_4.ogg",
		"footstep_5.ogg", "footstep_6.ogg", "footstep_7.ogg", "footstep_8.ogg", "footstep_9.ogg",
	],

	# Moedas, Mercado, Boatos & Juramento
	"moedas": ["handle_coins.ogg", "handle_coins_2.ogg"],

	# Combate: Ataques, Impactos, Crítico e Mutilação Anatômica
	"ataque": ["draw_knife_1.ogg", "draw_knife_2.ogg", "draw_knife_3.ogg"],
	"ataque_acerto": ["knife_slice.ogg", "knife_slice_2.ogg", "chop.ogg"],
	"ataque_critico": ["chop.ogg", "metal_pot_1.ogg", "metal_pot_2.ogg"],
	"ataque_mutilacao": ["chop.ogg", "metal_pot_3.ogg"],
	"ataque_erro": ["cloth_1.ogg", "cloth_2.ogg"],
	"dano_jogador": ["drop_leather.ogg", "metal_pot_2.ogg"],

	# Poção [Q], Equipamento, Giz [X], Fogueira [F], Descanso, Portas, Essência & Ritual do Xamã
	"pocao": ["glass_001.wav", "glass_002.wav", "glass_003.wav"],
	"equipar": ["cloth_belt.ogg", "cloth_belt_2.ogg", "belt_handle_1.ogg", "metal_click.ogg"],
	"giz": ["scratch_001.wav", "scratch_002.wav", "scratch_003.wav"],
	"fogueira": ["creak_1.ogg", "creak_2.ogg", "book_place_2.ogg"],
	"descanso": ["cloth_3.ogg", "cloth_4.ogg", "book_place_1.ogg"],
	"porta": ["door_open_1.ogg", "door_open_2.ogg"],
	"porta_fechar": ["door_close_1.ogg", "door_close_2.ogg"],
	"essencia": ["maximize_006.wav", "maximize_008.wav", "pluck_002.wav"],
	"xama": ["glitch_002.wav", "drop_003.wav", "metal_latch.ogg"],

	# Fim de Turno [Espaço] & Progressão
	"fim_turno": ["bong_001.wav", "switch_006.wav"],
	"level_up": ["confirmation_003.wav", "confirmation_004.wav"],
}

var _pool: Array[AudioStreamPlayer] = []
var _cursor_pool: int = 0
var _music_player: AudioStreamPlayer = null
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
		definir_volume_bus(BUS_MUSIC, 0.8)
		definir_volume_bus(BUS_SFX, 0.9)


func _resolver_caminho_sfx(nome_som: String) -> String:
	if nome_som == "":
		return ""
	# 1. Se for chave mapeada em MAPA_EVENTOS, sorteia uma variação disponível
	if MAPA_EVENTOS.has(nome_som):
		var lista: Array = MAPA_EVENTOS[nome_som]
		if not lista.is_empty():
			var escolhido := String(lista[_rng.randi_range(0, lista.size() - 1)])
			var full := SFX_DIR + escolhido
			if ResourceLoader.exists(full):
				return full
			return ""
	# 2. Se for caminho direto ou nome de arquivo com/sem extensão em res://assets/audio/sfx/
	var candidatos: Array[String] = []
	if nome_som.begins_with("res://"):
		candidatos.append(nome_som)
	elif nome_som.contains("."):
		candidatos.append(SFX_DIR + nome_som)
	else:
		candidatos.append(SFX_DIR + nome_som + ".ogg")
		candidatos.append(SFX_DIR + nome_som + ".wav")
		candidatos.append(SFX_DIR + nome_som + ".mp3")
	for cand in candidatos:
		if ResourceLoader.exists(cand):
			return cand
	return ""


func carregar_stream(caminho: String) -> AudioStream:
	if caminho == "":
		return null
	if _cache_streams.has(caminho):
		return _cache_streams[caminho] as AudioStream
	if not ResourceLoader.exists(caminho):
		return null
	var stream := ResourceLoader.load(caminho) as AudioStream
	if stream != null:
		_cache_streams[caminho] = stream
	return stream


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
	var stream := carregar_stream(caminho)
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


func play_music(nome_faixa: String, ganho_db: float = 0.0) -> bool:
	## Reproduz trilha de fundo no barramento Music (ignora silenciosamente se o arquivo não existir).
	if _music_player == null:
		return false
	var caminho := ""
	if nome_faixa.begins_with("res://") and ResourceLoader.exists(nome_faixa):
		caminho = nome_faixa
	else:
		for ext: String in ["", ".ogg", ".wav", ".mp3"]:
			var cand: String = MUSIC_DIR + nome_faixa + ext
			if ResourceLoader.exists(cand):
				caminho = cand
				break
	if caminho == "":
		return false
	var stream := carregar_stream(caminho)
	if stream == null:
		return false
	_music_player.bus = BUS_MUSIC
	_music_player.stream = stream
	_music_player.volume_db = ganho_db
	_music_player.play()
	return true


# Aliases compatíveis com chamadas existentes
func tocar(evento: String, ganho_db: float = 0.0, pitch_var: float = 0.06) -> bool:
	return play_sfx(evento, pitch_var > 0.0, ganho_db)


func tocar_ui(subtipo: String = "ui_click") -> bool:
	return play_sfx(subtipo, false, -5.0)


func tocar_passo() -> bool:
	return play_sfx("passo", true, -7.0)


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

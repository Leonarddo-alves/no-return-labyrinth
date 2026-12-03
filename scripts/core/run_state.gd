extends Node
## Estado da run atual (autoload único — sem gerenciadores duplicados).
## Coordena party de até 4 integrantes (CharacterRecord + ExpeditionState) e fachadas compatíveis.

var dificuldade_id := "facil"
var classe_id := "guerreiro"
var raca_id := "humano"
var aliados_classes: Array[String] = []

var party_manager: PartyManager = PartyManager.new()
var party_records: Array[CharacterRecord] = []
var expedition: ExpeditionState = null

var player: PlayerCharacter
var survival: SurvivalState
var clock: TurnClock
var caverna: Caverna
var nevoa: FogOfWar
var combate: CombatState

var andar := 1
var local_nome := "Cavernas dos Goblins"
var posicao := Vector2i.ZERO
var metros_restantes := 0

var passos_totais := 0
var desmaios := 0
var descansos := 0
var motivo_fim := ""

const GIZ_INICIAL := 30
const FENDA_DURACAO := 12
const NOMES_GIZ := ["X", "Ponto", "Círculo"]

## 2 turnos de exploração (60 minutos na escala de 30 min/turno).
const ORBE_TURNOS := 2
const ORBE_MINUTOS_POR_TURNO := Consts.MINUTOS_POR_TURNO

const CONFIG_CAMINHO := "user://config.cfg"
const SAVE_RUN_CAMINHO := "user://save_run.json"

var ataque_automatico := false
var comida_automatica := false
var limiar_fome_auto: int = 35
var comida_auto_arriscada := false
var aviso_sem_comida_auto_dado := false

# Configurações de Áudio e Vídeo
var vol_geral: float = 1.0
var vol_musica: float = 0.8
var vol_sfx: float = 0.9
var tela_cheia: bool = false
var vsync_ativo: bool = true
var brilho: float = 1.0

var semente_caverna := 0
var giz_usos := GIZ_INICIAL
var giz_estilo := 0
var marcas: Dictionary = {}

var fenda_ativa := false
var fenda_turno_agendado := -1
var fenda_turno_abertura := -1
var fenda_aviso_dado := false

var multiplicador_drop_essencia := 1.0

var orbes: Array[Dictionary] = []
var saques: Array[Dictionary] = []
var pois: Array[Dictionary] = []
var fogueiras: Array[Dictionary] = []
var cheiros: Array[Dictionary] = []
var vultos_falsos: Array[Vector2i] = []
var mapa_ativo: Dictionary = {}
var usar_pergaminho_patrulheiro := false
var mochila_largada := {}

var cerbero_invocado := false
var cerbero_morto := false
var aviso_cerbero := ""

# Estado do Andar 2 ("Floresta Sombria") e Encerramento da Demo
var andar_destino := 1
var wyvern_invocado := false
var wyvern_morto := false
var demo_concluida_exibida := false
var pedestal_ordem_giz: Array[String] = []
var fase_dia_atual := ""
var aviso_crepusculo_dia := -1

# Estado persistente do Hub da Cidade (sem duplicar gerenciadores)
var em_cidade := false
var party_pronta_da_cidade := false
var carregando_save := false
var ouro: int = 120
var bau_cidade: Array[Dictionary] = []
var estoque_mercador: Array[Dictionary] = []
var numero_renovacao_mercado: int = 0
var santuario_classe_id := "guerreiro"
var retornando_do_santuario := false
var retornando_da_taverna := false
var boatos_taverna: Array[Dictionary] = []
var boatos_comprados: Array[Dictionary] = []
var marcadores_boatos: Array[Dictionary] = []

# Estado persistente do Tutorial obrigatório (caverna fixa) e tutorial contextual
var tutorial_completed: bool = false
var tutorial_ativo := true
var tutorial_etapas_vistas: Dictionary = {}
var tutorial_concluido := false
var tutorial_superficie_realizado: bool = false
var tutorial_caverna_etapas_vistas: Dictionary = {}
var tutorial_fase_kaelen := 0
var tutorial_treino_vencido := false
var tutorial_essencia_coletada := false
var tutorial_xama_concluido := false
var tutorial_boato_comprado := false
var tutorial_mercado_concluido := false
var tutorial_levelup_dado := false

const POOL_MERCADOR_BASE := [
	{"id": "pocao", "nome": "Poção de Cura", "preco": 35, "dica": "Recupera 40% Vida e +12 Sanidade fora de combate."},
	{"id": "bandagem", "nome": "Bandagem Limpa", "preco": 18, "dica": "Estanca sangramento e trata ferimentos direto no membro clicado."},
	{"id": "racao_militar", "nome": "Ração Militar", "preco": 22, "dica": "Comida média de alta validade (+38% Fome)."},
	{"id": "oleo_tocha", "nome": "Óleo de Tocha", "preco": 14, "dica": "Recarrega tocha ou acende fogueira (F)."},
]

const POOL_MERCADOR_ROTATIVO := [
	{"id": "pao_queijo_frutas", "nome": "Pão com Queijo e Frutas Secas", "preco": 16, "dica": "Comida leve favorita de Ladinos (+18% Fome)."},
	{"id": "tiras_caca", "nome": "Tiras de Caça e Castanhas", "preco": 20, "dica": "Comida média favorita de Patrulheiros (+38% Fome)."},
	{"id": "pao_consagrado", "nome": "Pão Consagrado e Frutas", "preco": 24, "dica": "Abençoado na Catedral (+38% Fome e +3 Sanidade fresco)."},
	{"id": "pao_mel_ervas", "nome": "Pão de Mel e Ervas", "preco": 21, "dica": "Aromático e doce (+38% Fome)."},
	{"id": "carne_seca", "nome": "Carne Seca Defumada", "preco": 19, "dica": "Tiras defumadas duráveis (+38% Fome)."},
	{"id": "tempero_caro", "nome": "Tempero Caro", "preco": 95, "dica": "Ao assar carne na fogueira, reduz perda de Sanidade e evita nojo."},
	{"id": "armadura_couro", "nome": "Armadura de Couro", "preco": 65, "dica": "+1 VIT · 12% redução de dano."},
	{"id": "manto_simples", "nome": "Manto Simples", "preco": 36, "dica": "+1 INT · 6% redução de dano."},
	{"id": "capuz_couro", "nome": "Capuz de Couro", "preco": 38, "dica": "Elmo · +1 PER · 5% redução de dano."},
	{"id": "elmo_ferro", "nome": "Elmo de Ferro Batido", "preco": 68, "dica": "Elmo · +1 VIT · 9% redução de dano."},
	{"id": "escudo", "nome": "Escudo de Madeira", "preco": 42, "dica": "14% redução de dano na mão secundária."},
	{"id": "espada_longa", "nome": "Espada Longa", "preco": 60, "dica": "Arma equilibrada de 1 mão (FOR)."},
	{"id": "machado", "nome": "Machado de Batalha", "preco": 55, "dica": "Arma pesada de 1 mão (FOR)."},
	{"id": "adaga", "nome": "Adaga Curta", "preco": 40, "dica": "Arma leve de 1 mão (AGI)."},
	{"id": "arco_curto", "nome": "Arco Curto", "preco": 50, "dica": "Arma à distância de 2 mãos (Patrulheiro)."},
	{"id": "maca", "nome": "Maça Sagrada", "preco": 52, "dica": "Arma consagrada de 1 mão (Sacerdote/Guerreiro)."},
	{"id": "cajado_curto", "nome": "Cajado Curto", "preco": 45, "dica": "Arma leve arcana de 1 mão (INT)."},
]


func _ready() -> void:
	carregar_configuracoes()


func carregar_configuracoes() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(CONFIG_CAMINHO) != OK:
		return
	ataque_automatico = bool(cfg.get_value("gameplay", "ataque_automatico", false))
	comida_automatica = bool(cfg.get_value("gameplay", "comida_automatica", false))
	limiar_fome_auto = clampi(int(cfg.get_value("gameplay", "limiar_fome_auto", 35)), 10, 80)
	comida_auto_arriscada = bool(cfg.get_value("gameplay", "comida_auto_arriscada", false))
	tutorial_ativo = bool(cfg.get_value("gameplay", "tutorial_ativo", true))
	tutorial_completed = bool(cfg.get_value("tutorial", "tutorial_completed", false))
	tutorial_superficie_realizado = bool(cfg.get_value("gameplay", "tutorial_superficie_realizado", false))
	vol_geral = clampf(float(cfg.get_value("audio", "vol_geral", 1.0)), 0.0, 1.0)
	vol_musica = clampf(float(cfg.get_value("audio", "vol_musica", 0.8)), 0.0, 1.0)
	vol_sfx = clampf(float(cfg.get_value("audio", "vol_sfx", 0.9)), 0.0, 1.0)
	tela_cheia = bool(cfg.get_value("video", "tela_cheia", false))
	vsync_ativo = bool(cfg.get_value("video", "vsync_ativo", true))
	brilho = clampf(float(cfg.get_value("video", "brilho", 1.0)), 0.6, 1.4)
	aplicar_configuracoes_sistema()


func salvar_configuracoes() -> void:
	var cfg := ConfigFile.new()
	cfg.load(CONFIG_CAMINHO)
	cfg.set_value("gameplay", "ataque_automatico", ataque_automatico)
	cfg.set_value("gameplay", "comida_automatica", comida_automatica)
	cfg.set_value("gameplay", "limiar_fome_auto", clampi(limiar_fome_auto, 10, 80))
	cfg.set_value("gameplay", "comida_auto_arriscada", comida_auto_arriscada)
	cfg.set_value("gameplay", "tutorial_ativo", tutorial_ativo)
	cfg.set_value("tutorial", "tutorial_completed", tutorial_completed)
	cfg.set_value("gameplay", "tutorial_superficie_realizado", tutorial_superficie_realizado)
	cfg.set_value("audio", "vol_geral", vol_geral)
	cfg.set_value("audio", "vol_musica", vol_musica)
	cfg.set_value("audio", "vol_sfx", vol_sfx)
	cfg.set_value("video", "tela_cheia", tela_cheia)
	cfg.set_value("video", "vsync_ativo", vsync_ativo)
	cfg.set_value("video", "brilho", brilho)
	cfg.save(CONFIG_CAMINHO)
	aplicar_configuracoes_sistema()


func aplicar_configuracoes_sistema() -> void:
	var master_idx := AudioServer.get_bus_index("Master")
	if master_idx >= 0:
		AudioServer.set_bus_mute(master_idx, vol_geral <= 0.01)
		AudioServer.set_bus_volume_db(master_idx, linear_to_db(maxf(0.001, vol_geral)))
	if DisplayServer.get_name() != "headless":
		var modo_alvo := DisplayServer.WINDOW_MODE_FULLSCREEN if tela_cheia else DisplayServer.WINDOW_MODE_WINDOWED
		if DisplayServer.window_get_mode() != modo_alvo:
			DisplayServer.window_set_mode(modo_alvo)
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if vsync_ativo else DisplayServer.VSYNC_DISABLED)
	var am := get_node_or_null("/root/AudioManager")
	if am != null:
		am.aplicar_volumes()


func salvar_run() -> bool:
	if party_manager == null or party_records.is_empty():
		return false
	if expedition != null:
		expedition.sincronizar_para_records(clock.dia() if clock != null else 1, local_nome)
	var nivel_max := 1
	for rec in party_manager.records:
		if rec != null and rec.vivo:
			nivel_max = maxi(nivel_max, rec.nivel)
	var dados := {
		"versao": 1,
		"dificuldade_id": dificuldade_id,
		"dificuldade_nome": nome_dificuldade(),
		"classe_id": classe_id,
		"raca_id": raca_id,
		"em_cidade": em_cidade,
		"andar": andar,
		"dia": clock.dia() if clock != null else 1,
		"turno": clock.turno if clock != null else 0,
		"local_nome": local_nome,
		"nivel_grupo": nivel_max,
		"ouro": ouro,
		"bau_cidade": bau_cidade.duplicate(true),
		"party": party_manager.to_dict(),
		"tutorial_completed": tutorial_completed,
		"tutorial_concluido": tutorial_concluido,
		"tutorial_superficie_realizado": tutorial_superficie_realizado,
		"tutorial_caverna_etapas_vistas": tutorial_caverna_etapas_vistas.duplicate(true),
		"tutorial_boato_comprado": tutorial_boato_comprado,
		"tutorial_mercado_concluido": tutorial_mercado_concluido,
		"boatos_comprados": _serializar_boatos(boatos_comprados),
		"numero_renovacao_mercado": numero_renovacao_mercado,
		"wyvern_morto": wyvern_morto,
		"demo_concluida_exibida": demo_concluida_exibida,
	}
	var f := FileAccess.open(SAVE_RUN_CAMINHO, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(dados, "\t"))
	f.close()
	return true


func existe_save_ativo() -> bool:
	return not resumo_save_ativo().is_empty()


func resumo_save_ativo() -> Dictionary:
	if not FileAccess.file_exists(SAVE_RUN_CAMINHO):
		return {}
	var f := FileAccess.open(SAVE_RUN_CAMINHO, FileAccess.READ)
	if f == null:
		return {}
	var bruto := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(bruto)
	if not (parsed is Dictionary):
		return {}
	var d: Dictionary = parsed
	var party_d: Dictionary = d.get("party", {})
	var recs: Array = party_d.get("records", [])
	if recs.is_empty():
		return {}
	return {
		"dia": int(d.get("dia", 1)),
		"andar": int(d.get("andar", 1)),
		"nivel_grupo": int(d.get("nivel_grupo", 1)),
		"dificuldade_nome": String(d.get("dificuldade_nome", GameDB.dificuldade(String(d.get("dificuldade_id", "facil"))).get("nome", "Peregrino"))),
		"local_nome": String(d.get("local_nome", "Cidade — Refúgio")),
		"em_cidade": bool(d.get("em_cidade", true)),
	}


func carregar_run_salva() -> bool:
	if not FileAccess.file_exists(SAVE_RUN_CAMINHO):
		return false
	var f := FileAccess.open(SAVE_RUN_CAMINHO, FileAccess.READ)
	if f == null:
		return false
	var bruto := f.get_as_text()
	f.close()
	var parsed = JSON.parse_string(bruto)
	if not (parsed is Dictionary):
		return false
	var d: Dictionary = parsed
	dificuldade_id = String(d.get("dificuldade_id", "facil"))
	classe_id = String(d.get("classe_id", "guerreiro"))
	raca_id = String(d.get("raca_id", "humano"))
	ouro = int(d.get("ouro", 120))
	bau_cidade = []
	for item_b in d.get("bau_cidade", []):
		if item_b is Dictionary:
			bau_cidade.append((item_b as Dictionary).duplicate(true))
	if party_manager == null:
		party_manager = PartyManager.new()
	party_manager.from_dict(Dictionary(d.get("party", {})))
	party_records = party_manager.records
	if party_records.is_empty():
		return false
	if d.has("tutorial_completed"):
		tutorial_completed = bool(d.get("tutorial_completed", false)) or tutorial_completed
	tutorial_concluido = bool(d.get("tutorial_concluido", false))
	tutorial_superficie_realizado = bool(d.get("tutorial_superficie_realizado", false))
	tutorial_caverna_etapas_vistas = Dictionary(d.get("tutorial_caverna_etapas_vistas", {})).duplicate(true)
	tutorial_boato_comprado = bool(d.get("tutorial_boato_comprado", false))
	tutorial_mercado_concluido = bool(d.get("tutorial_mercado_concluido", false))
	boatos_comprados = _desserializar_boatos(d.get("boatos_comprados", []))
	numero_renovacao_mercado = int(d.get("numero_renovacao_mercado", 0))
	wyvern_morto = bool(d.get("wyvern_morto", false))
	demo_concluida_exibida = bool(d.get("demo_concluida_exibida", false))
	em_cidade = bool(d.get("em_cidade", true))
	andar = int(d.get("andar", 1))
	local_nome = String(d.get("local_nome", "Cidade — Refúgio"))
	var dificuldade := GameDB.dificuldade(dificuldade_id)
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	expedition = party_manager.iniciar_expedicao(dificuldade, rng, 0 if em_cidade else andar, local_nome)
	_sincronizar_fachada_ativo()
	clock = TurnClock.new()
	clock.turno = int(d.get("turno", 0))
	party_pronta_da_cidade = true
	carregando_save = true
	if estoque_mercador.is_empty():
		renovar_mercado_cidade(rng)
	return true


func apagar_save_run() -> void:
	if FileAccess.file_exists(SAVE_RUN_CAMINHO):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_RUN_CAMINHO))


func tutorial_etapa_pendente(indice: int) -> bool:
	return tutorial_ativo and not bool(tutorial_etapas_vistas.get(indice, false))


func marcar_tutorial_etapa(indice: int) -> void:
	tutorial_etapas_vistas[indice] = true


func tutorial_caverna_pendente(chave: String) -> bool:
	return tutorial_superficie_realizado and not bool(tutorial_caverna_etapas_vistas.get(chave, false))


func marcar_tutorial_caverna(chave: String) -> void:
	tutorial_caverna_etapas_vistas[chave] = true


func desativar_tutorial() -> void:
	tutorial_ativo = false
	pular_tutorial_kaelen()


func pular_tutorial_kaelen() -> void:
	tutorial_concluido = true
	tutorial_superficie_realizado = false
	tutorial_fase_kaelen = 7
	tutorial_treino_vencido = true
	tutorial_essencia_coletada = true
	tutorial_xama_concluido = true
	tutorial_boato_comprado = true
	tutorial_mercado_concluido = true
	tutorial_levelup_dado = true
	salvar_configuracoes()


func concluir_tutorial_kaelen(realizou_superficie: bool = true) -> void:
	tutorial_concluido = true
	tutorial_superficie_realizado = realizou_superficie
	tutorial_fase_kaelen = 7
	tutorial_treino_vencido = true
	tutorial_essencia_coletada = true
	tutorial_xama_concluido = true
	tutorial_boato_comprado = true
	tutorial_mercado_concluido = true
	tutorial_levelup_dado = true
	salvar_configuracoes()


func garantir_sucata_tutorial() -> void:
	if player == null or player.inventario == null:
		return
	var res := resumo_sucata_vendavel()
	if int(res.get("qtd", 0)) <= 0:
		player.inventario.adicionar("carne_podre", 1)
		player.atualizar_peso()


func _serializar_boatos(lista: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for b in lista:
		var c := Dictionary(b).duplicate(true)
		var cor_v: Variant = c.get("cor_marcador", Color.WHITE)
		if cor_v is Color:
			c["cor_marcador"] = (cor_v as Color).to_html(true)
		out.append(c)
	return out


func _desserializar_boatos(bruto: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not (bruto is Array):
		return out
	for item in bruto:
		if item is Dictionary:
			var c := (item as Dictionary).duplicate(true)
			var cor_v: Variant = c.get("cor_marcador", null)
			if cor_v is String:
				c["cor_marcador"] = Color.html(String(cor_v))
			elif not (cor_v is Color):
				c["cor_marcador"] = RumorDB.COR_TIER.get(String(c.get("tier", "simples")), Color(0.5, 0.9, 0.5))
			out.append(c)
	return out


func garantir_boatos_taverna(rng_ref: RandomNumberGenerator = null, forcar_novo: bool = false) -> Array[Dictionary]:
	var em_tut := (not tutorial_concluido) and (not tutorial_boato_comprado)
	if forcar_novo or boatos_taverna.is_empty():
		boatos_taverna = RumorDB.sortear_boatos_run(rng_ref, em_tut)
		# Sincroniza estado comprado com boatos_comprados existentes
		for b in boatos_taverna:
			b["comprado"] = possui_boato(String(b.get("id", "")))
	elif em_tut:
		# Garante que exista ao menos um boato acessível (5-8 Gold) durante a etapa do tutorial
		var tem_acessivel := false
		for b in boatos_taverna:
			if String(b.get("tier", "")) == "simples" and int(b.get("preco", 99)) <= 8 and not bool(b.get("comprado", false)):
				tem_acessivel = true
				break
		if not tem_acessivel and not boatos_taverna.is_empty():
			boatos_taverna[0]["preco"] = mini(int(boatos_taverna[0].get("preco", 8)), 8)
			boatos_taverna[0]["eh_tutorial"] = true
	return boatos_taverna


func possui_boato(boato_id: String) -> bool:
	for b in boatos_comprados:
		if String(b.get("id", "")) == boato_id:
			return true
	return false


func comprar_boato_taverna(boato_id: String) -> Dictionary:
	garantir_boatos_taverna()
	for b in boatos_taverna:
		if String(b.get("id", "")) != boato_id:
			continue
		if bool(b.get("comprado", false)) or possui_boato(boato_id):
			return {"ok": false, "texto": "Você já comprou este boato nesta expedição."}
		var preco := int(b.get("preco", 10))
		if ouro < preco:
			return {"ok": false, "texto": "Ouro insuficiente (%d Gold necessários; você tem %d)." % [preco, ouro]}
		ouro -= preco
		b["comprado"] = true
		var am_b := get_node_or_null("/root/AudioManager")
		if am_b != null:
			am_b.tocar_moedas()
		var copia := Dictionary(b).duplicate(true)
		boatos_comprados.append(copia)
		var era_tut := (not tutorial_concluido) and (not tutorial_boato_comprado)
		if era_tut:
			tutorial_boato_comprado = true
			tutorial_fase_kaelen = maxi(tutorial_fase_kaelen, 4)
		salvar_run()
		return {
			"ok": true,
			"boato": copia,
			"preco": preco,
			"completou_tutorial_boato": era_tut,
			"texto": "Boato adquirido (-%d Gold): \"%s\"! Registrado em Mapa & Guia [I]." % [preco, String(copia.get("titulo", ""))],
		}
	return {"ok": false, "texto": "Boato indisponível na Taverna."}


func membros_cansados(limiar: float = 45.0) -> Array[PlayerCharacter]:
	var lista: Array[PlayerCharacter] = []
	for m in party_vivos():
		if m == null or not m.eh_protagonista:
			continue
		var sm := survival_de(m)
		if sm != null and sm.cansaco >= limiar:
			lista.append(m)
	return lista


func descansar_grupo_cidade() -> String:
	var vivos := party_vivos()
	for m in vivos:
		m.hp_atual = m.hp_maximo()
		m.estamina_atual = m.estamina_maxima()
		m.ferimentos.clear()
		m.estabilizar_trauma()
		var sm := survival_de(m)
		if sm != null:
			sm.cansaco = 0.0
			sm.fome = 100.0
			sm.sanidade = 100.0
			sm.tocha = 100.0
	return "Todo o grupo (%d integrantes) descansou na fogueira da cidade — Cansaço zerado!" % vivos.size()


func renovar_mercado_cidade(rng_ref: RandomNumberGenerator = null) -> void:
	var rng := rng_ref
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	estoque_mercador.clear()
	for base_item in POOL_MERCADOR_BASE:
		estoque_mercador.append(Dictionary(base_item).duplicate(true))
	var pool_indices: Array[int] = []
	for i in POOL_MERCADOR_ROTATIVO.size():
		pool_indices.append(i)
	# Embaralha deterministicamente usando rng
	for i in range(pool_indices.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		var tmp := pool_indices[i]
		pool_indices[i] = pool_indices[j]
		pool_indices[j] = tmp
	var qtd_rot := mini(8, pool_indices.size())
	for k in qtd_rot:
		estoque_mercador.append(Dictionary(POOL_MERCADOR_ROTATIVO[pool_indices[k]]).duplicate(true))
	numero_renovacao_mercado += 1


func iniciar_run() -> void:
	if not GameDB.classe_ativa(classe_id):
		classe_id = GameDB.classe_padrao()
	var dificuldade := GameDB.dificuldade(dificuldade_id)
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	if party_manager == null:
		party_manager = PartyManager.new()
	party_records = party_manager.configurar_grupo(classe_id, aliados_classes, rng, "", raca_id)
	expedition = party_manager.iniciar_expedicao(dificuldade, rng, 1, "Cavernas dos Goblins")
	_sincronizar_fachada_ativo()

	clock = TurnClock.new()
	andar = 1
	local_nome = "Cavernas dos Goblins"
	posicao = Vector2i.ZERO
	metros_restantes = player.movimento_maximo_turno()
	passos_totais = 0
	desmaios = 0
	descansos = 0
	motivo_fim = ""
	caverna = null
	nevoa = null
	combate = null
	semente_caverna = 0
	giz_usos = GIZ_INICIAL
	giz_estilo = 0
	marcas = {}
	fenda_ativa = false
	fenda_turno_agendado = -1
	fenda_turno_abertura = -1
	fenda_aviso_dado = false
	multiplicador_drop_essencia = 1.0
	orbes = []
	saques = []
	pois = []
	fogueiras = []
	cheiros = []
	vultos_falsos = []
	mapa_ativo = {}
	usar_pergaminho_patrulheiro = false
	mochila_largada = {}
	cerbero_invocado = false
	cerbero_morto = false
	aviso_cerbero = ""
	aviso_sem_comida_auto_dado = false
	em_cidade = false
	party_pronta_da_cidade = false
	carregando_save = false
	salvar_run()


func preparar_cidade() -> void:
	var retornando_de_run := (not em_cidade) and party_pronta_da_cidade
	em_cidade = true
	if not GameDB.classe_ativa(classe_id):
		classe_id = GameDB.classe_padrao()
	var dificuldade := GameDB.dificuldade(dificuldade_id)
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	if party_manager == null:
		party_manager = PartyManager.new()

	var precisa_criar := (not party_pronta_da_cidade) or party_records.is_empty() or expedition == null or protagonista() == null or not protagonista().esta_vivo()
	if precisa_criar:
		party_records = party_manager.configurar_grupo(classe_id, aliados_classes, rng, "", raca_id)
		expedition = party_manager.iniciar_expedicao(dificuldade, rng, 0, "Cidade — Refúgio")
		ouro = maxi(ouro, 120)
		renovar_mercado_cidade(rng)
		boatos_comprados.clear()
		marcadores_boatos.clear()
		garantir_boatos_taverna(rng, true)
	else:
		# Retorno à cidade: preserva inventários, essências, ouro e baú; recupera sinais vitais pacíficos.
		for m in party_vivos():
			m.em_combate = false
			m.hp_atual = m.hp_maximo()
			m.estamina_atual = m.estamina_maxima()
			m.ferimentos.clear()
			m.estabilizar_trauma()
			var sm := survival_de(m)
			if sm != null:
				sm.fome = 100.0
				if retornando_de_run:
					sm.cansaco = 0.0
				sm.sanidade = 100.0
				sm.tocha = 100.0
		if retornando_de_run or estoque_mercador.is_empty():
			renovar_mercado_cidade(rng)
		if retornando_de_run:
			boatos_comprados.clear()
			marcadores_boatos.clear()
			garantir_boatos_taverna(rng, true)
		else:
			garantir_boatos_taverna(rng, false)
	_sincronizar_fachada_ativo()
	local_nome = "Cidade — Refúgio"
	party_pronta_da_cidade = true
	salvar_run()


func iniciar_expedicao_da_cidade(alvo_andar: int = 0) -> void:
	em_cidade = false
	if alvo_andar > 0:
		andar_destino = alvo_andar
	if not party_pronta_da_cidade or expedition == null or party().is_empty() or protagonista() == null or not protagonista().esta_vivo():
		iniciar_run()
		if andar_destino == 2:
			andar = 2
			local_nome = "Floresta Sombria"
			if clock != null:
				clock.turno = 12 # 06:00 (Neblina Matinal)
		return
	var dificuldade := GameDB.dificuldade(dificuldade_id)
	for m in party_vivos():
		m.em_combate = false
		m.hp_atual = m.hp_maximo()
		m.estamina_atual = m.estamina_maxima()
		var sm := survival_de(m)
		if sm != null:
			var cansaco_atual := sm.cansaco
			sm.configurar(dificuldade)
			sm.fome = 100.0
			sm.cansaco = clampf(cansaco_atual, 0.0, 100.0)
			sm.sanidade = 100.0
			sm.tocha = 100.0
	var manter_progresso := carregando_save
	carregando_save = false
	var andar_alvo := andar if manter_progresso else maxi(1, andar_destino)
	var local_padrao := "Floresta Sombria" if andar_alvo == 2 else "Cavernas dos Goblins"
	var local_alvo := local_nome if (manter_progresso and local_nome != "" and local_nome != "Cidade — Refúgio") else local_padrao
	expedition.andar = andar_alvo
	expedition.local_nome = local_alvo
	expedition.passos_totais = 0
	expedition.desmaios = 0
	expedition.descansos = 0
	expedition.selecionar(0)
	_sincronizar_fachada_ativo()

	if not manter_progresso or clock == null:
		clock = TurnClock.new()
		if andar_alvo == 2:
			clock.turno = 12 # 06:00 — Neblina Matinal na Floresta Sombria
	andar = andar_alvo
	local_nome = local_alvo
	posicao = Vector2i.ZERO
	metros_restantes = player.movimento_maximo_turno()
	passos_totais = 0
	desmaios = 0
	descansos = 0
	motivo_fim = ""
	caverna = null
	nevoa = null
	combate = null
	semente_caverna = 0
	giz_usos = GIZ_INICIAL
	giz_estilo = 0
	marcas = {}
	fenda_ativa = false
	fenda_turno_agendado = -1
	fenda_turno_abertura = -1
	fenda_aviso_dado = false
	multiplicador_drop_essencia = 1.0
	orbes = []
	saques = []
	pois = []
	fogueiras = []
	cheiros = []
	vultos_falsos = []
	mapa_ativo = {}
	usar_pergaminho_patrulheiro = false
	mochila_largada = {}
	cerbero_invocado = false
	cerbero_morto = false
	aviso_cerbero = ""
	wyvern_invocado = false
	pedestal_ordem_giz = []
	fase_dia_atual = ""
	aviso_crepusculo_dia = -1
	aviso_sem_comida_auto_dado = false
	salvar_run()


func preparar_transicao_andar(novo_andar: int) -> void:
	em_cidade = false
	andar_destino = novo_andar
	andar = novo_andar
	local_nome = "Floresta Sombria" if novo_andar == 2 else "Cavernas dos Goblins"
	if expedition != null:
		expedition.andar = novo_andar
		expedition.local_nome = local_nome
	if clock == null:
		clock = TurnClock.new()
	if novo_andar == 2 and clock.turno == 0:
		clock.turno = 12 # 06:00 se ainda estava em 00:00
	marcas = {}
	orbes = []
	saques = []
	pois = []
	fogueiras = []
	cheiros = []
	vultos_falsos = []
	wyvern_invocado = false
	pedestal_ordem_giz = []
	fase_dia_atual = ""
	aviso_crepusculo_dia = -1
	carregando_save = true # preserva HP/mochila/relógio atual ao abrir a nova cena
	salvar_run()


# ---------------------------------------------------------------- Andar 2: Ciclo Dia/Noite & Ritual do Pedestal

func minutos_do_dia() -> int:
	if clock == null:
		return 360
	return clock.hora() * 60 + clock.minuto()


func eh_noite_floresta() -> bool:
	var m := minutos_do_dia()
	return m >= 1110 or m < 330 # 18:30 até 05:30


func fase_dia_floresta() -> Dictionary:
	var m := minutos_do_dia()
	# 06:00–09:00 (360..539) — Neblina Matinal (também 05:30–06:00 aurora com neblina)
	if m >= 330 and m < 540:
		return {
			"id": "neblina",
			"nome": "Neblina Matinal",
			"cor_modulate": Color(0.86, 0.92, 0.96, 1.0),
			"cor_hud": Color(0.76, 0.90, 0.98),
			"alfa_neblina": 0.34,
			"mult_visao": 0.62,
			"mult_tocha": 0.50,
			"mult_sanidade": 0.85,
		}
	# 09:00–17:30 (540..1049) — Dia Limpo
	if m >= 540 and m < 1050:
		return {
			"id": "dia",
			"nome": "Dia Limpo",
			"cor_modulate": Color(1.0, 0.99, 0.94, 1.0),
			"cor_hud": Color(1.0, 0.88, 0.44),
			"alfa_neblina": 0.0,
			"mult_visao": 1.55,
			"mult_tocha": 0.0,
			"mult_sanidade": 0.35,
		}
	# 17:30–18:30 (1050..1109) — Crepúsculo
	if m >= 1050 and m < 1110:
		return {
			"id": "crepusculo",
			"nome": "Crepúsculo",
			"cor_modulate": Color(0.74, 0.54, 0.66, 1.0),
			"cor_hud": Color(0.96, 0.64, 0.48),
			"alfa_neblina": 0.10,
			"mult_visao": 1.05,
			"mult_tocha": 0.60,
			"mult_sanidade": 0.95,
		}
	# 18:30–05:30 — Noite
	return {
		"id": "noite",
		"nome": "Noite",
		"cor_modulate": Color(0.24, 0.27, 0.42, 1.0),
		"cor_hud": Color(0.68, 0.78, 1.0),
		"alfa_neblina": 0.06,
		"mult_visao": 0.85,
		"mult_tocha": 1.15,
		"mult_sanidade": 1.45,
	}


func custo_ritual_pedestal() -> Dictionary:
	var m := minutos_do_dia()
	# Noite (18:30–05:30): 1 Carne Fresca
	if m >= 1110 or m < 330:
		return {
			"carnes": 1,
			"pct_hp": 0.0,
			"pct_san": 0.0,
			"faixa": "Noite (18:30–05:30) · Custo Ideal",
		}
	# Amanhecer / Crepúsculo (05:30–08:00 ou 16:00–18:30): 2 Carnes Frescas + -10% Sanidade
	if (m >= 330 and m < 480) or (m >= 960 and m < 1110):
		return {
			"carnes": 2,
			"pct_hp": 0.0,
			"pct_san": 0.10,
			"faixa": "Amanhecer / Crepúsculo · -10% Sanidade",
		}
	# Sol a Pino (11:00–14:00): 4 Carnes Frescas + -25% HP e -25% Sanidade
	if m >= 660 and m < 840:
		return {
			"carnes": 4,
			"pct_hp": 0.25,
			"pct_san": 0.25,
			"faixa": "Sol a Pino (11:00–14:00) · -25% HP e -25% Sanidade",
		}
	# Manhã / Tarde (08:00–11:00 ou 14:00–16:00): 3 Carnes Frescas + -15% HP e -15% Sanidade
	return {
		"carnes": 3,
		"pct_hp": 0.15,
		"pct_san": 0.15,
		"faixa": "Manhã / Tarde · -15% HP e -15% Sanidade",
	}


static func _eh_entrada_carne_fresca(entrada: Dictionary) -> bool:
	var iid := String(entrada.get("id", ""))
	if iid == "carne_fresca":
		return String(entrada.get("estado", "Fresca")) != "Estragada"
	if not FoodDB.eh_comida(iid):
		return false
	if String(entrada.get("estado", "Fresca")) != "Fresca":
		return false
	var tags: Array = FoodDB.dados(iid).get("tags", [])
	return tags.has("carne") and tags.has("crua")


func contar_carne_fresca_grupo() -> int:
	var total := 0
	for m in party_vivos():
		if m == null or m.inventario == null:
			continue
		for ent in m.inventario.mochila:
			if _eh_entrada_carne_fresca(ent):
				total += int(ent.get("qtd", 1))
	return total


func consumir_carne_fresca_grupo(qtd: int) -> bool:
	if contar_carne_fresca_grupo() < qtd:
		return false
	var falta := qtd
	for m in party_vivos():
		if falta <= 0:
			break
		if m == null or m.inventario == null:
			continue
		var i := m.inventario.mochila.size() - 1
		while i >= 0 and falta > 0:
			var ent: Dictionary = m.inventario.mochila[i]
			if _eh_entrada_carne_fresca(ent):
				var disp := int(ent.get("qtd", 1))
				var tirar := mini(disp, falta)
				m.inventario.remover_entrada(ent, tirar)
				falta -= tirar
			i -= 1
		m.atualizar_peso()
	return falta <= 0


func total_monstros_abatidos() -> int:
	var total := 0
	var p := protagonista()
	if p != null:
		for k in p.bestiario_abatidos:
			total += int(p.bestiario_abatidos[k])
	return total


func comprar_item_cidade(item_id: String, preco: int) -> Dictionary:
	if player == null or player.inventario == null:
		return {"ok": false, "texto": "Personagem indisponível."}
	if ouro < preco:
		return {"ok": false, "texto": "Ouro insuficiente (%d necessários)." % preco}
	ouro -= preco
	var am_c := get_node_or_null("/root/AudioManager")
	if am_c != null:
		am_c.play_sfx("moedas", true, -3.5)
	if item_id == "pocao":
		player.pocoes += 1
		return {"ok": true, "texto": "Comprou Poção de Cura (-%d ouro)." % preco}
	player.inventario.adicionar(item_id, 1)
	player.atualizar_peso()
	var nome_i: String = String(FoodDB.dados(item_id).get("nome", ItemDB.nome(item_id)))
	return {"ok": true, "texto": "Comprou %s (-%d ouro)." % [nome_i, preco]}


func valor_venda_item(entrada: Dictionary) -> int:
	if entrada.is_empty():
		return 0
	var id := String(entrada.get("id", ""))
	if FoodDB.eh_comida(id) and String(entrada.get("estado", "")) == "Estragada":
		return 1
	var base_val := ItemDB.valor_ouro(id)
	if base_val <= 0 and FoodDB.eh_comida(id):
		base_val = 16
	return maxi(3, roundi(float(base_val) * 0.55))


func vender_item_cidade(entrada: Dictionary) -> Dictionary:
	if player == null or player.inventario == null or entrada.is_empty():
		return {"ok": false, "texto": "Item inválido."}
	var id := String(entrada.get("id", ""))
	var ganho := valor_venda_item(entrada)
	if not player.inventario.remover_entrada(entrada, 1):
		return {"ok": false, "texto": "Não foi possível vender o item."}
	ouro += ganho
	player.atualizar_peso()
	var nome_i := FoodDB.rotulo_comida(entrada) if FoodDB.eh_comida(id) else ItemDB.nome(id)
	return {"ok": true, "ganho": ganho, "texto": "Vendeu %s (+%d ouro)." % [nome_i, ganho]}


func resumo_sucata_vendavel() -> Dictionary:
	var itens_elegiveis: Array[Dictionary] = []
	var qtd_total := 0
	var ouro_total := 0
	if player == null or player.inventario == null:
		return {"itens": itens_elegiveis, "qtd": 0, "ouro": 0}
	for ent in player.inventario.mochila:
		if not ItemDB.eh_sucata_vendavel(ent):
			continue
		var qtd := maxi(1, int(ent.get("qtd", 1)))
		var val_unit := valor_venda_item(ent)
		itens_elegiveis.append(ent)
		qtd_total += qtd
		ouro_total += val_unit * qtd
	return {"itens": itens_elegiveis, "qtd": qtd_total, "ouro": ouro_total}


func vender_sucata_cidade() -> Dictionary:
	if player == null or player.inventario == null:
		return {"ok": false, "qtd": 0, "ganho": 0, "texto": "Personagem indisponível."}
	var resumo := resumo_sucata_vendavel()
	var elegiveis: Array[Dictionary] = resumo["itens"]
	if elegiveis.is_empty():
		return {"ok": false, "qtd": 0, "ganho": 0, "texto": "Nenhuma sucata vendável encontrada na mochila."}
	var vendidos := 0
	var ganho_total := 0
	# Copia referências antes de remover para não mutar durante a iteração
	for ent in elegiveis:
		var qtd := maxi(1, int(ent.get("qtd", 1)))
		var val_unit := valor_venda_item(ent)
		if player.inventario.remover_entrada(ent, qtd):
			vendidos += qtd
			ganho_total += val_unit * qtd
	ouro += ganho_total
	player.atualizar_peso()
	if vendidos > 0:
		var am_s := get_node_or_null("/root/AudioManager")
		if am_s != null:
			am_s.play_sfx("moedas", true, -3.5)
	return {
		"ok": vendidos > 0,
		"qtd": vendidos,
		"ganho": ganho_total,
		"texto": "Vender Sucata: %d item(ns) vendido(s) por +%d Gold!" % [vendidos, ganho_total],
	}


func descartar_item(entrada: Dictionary) -> Dictionary:
	if player == null or player.inventario == null or entrada.is_empty():
		return {"ok": false, "ganho": 0, "texto": "Item inválido."}
	var id := String(entrada.get("id", ""))
	var eh_podre := FoodDB.eh_comida(id) and String(entrada.get("estado", "")) == "Estragada"
	var ganho := 1 if eh_podre else 0
	if not player.inventario.remover_entrada(entrada, 1):
		return {"ok": false, "ganho": 0, "texto": "Não foi possível descartar o item."}
	if ganho > 0:
		ouro += ganho
	player.atualizar_peso()
	var nome_i := FoodDB.rotulo_comida(entrada) if FoodDB.eh_comida(id) else ItemDB.nome(id)
	if ganho > 0:
		return {"ok": true, "ganho": ganho, "texto": "Descartou %s podre (+1 ouro)." % nome_i}
	return {"ok": true, "ganho": 0, "texto": "Descartou %s da mochila." % nome_i}


func vender_item_para_aliado(entrada: Dictionary, aliado: PlayerCharacter) -> Dictionary:
	if player == null or player.inventario == null or entrada.is_empty():
		return {"ok": false, "texto": "Item inválido."}
	if aliado == null or aliado.eh_protagonista or not aliado.esta_vivo() or aliado.inventario == null:
		return {"ok": false, "texto": "Aliado indisponível para negociação."}
	var eval: Dictionary = aliado.aceita_comprar_item(entrada)
	if not bool(eval.get("aceita", false)):
		return {"ok": false, "texto": String(eval.get("motivo", "%s recusou a oferta." % aliado.nome))}
	var preco := int(eval.get("preco", 0))
	var id := String(entrada.get("id", ""))
	var copia := entrada.duplicate(true)
	copia["qtd"] = 1
	if not player.inventario.remover_entrada(entrada, 1):
		return {"ok": false, "texto": "Item não encontrado na mochila."}
	aliado.ouro_pessoal = maxi(0, aliado.ouro_pessoal - preco)
	ouro += preco
	var am_va := get_node_or_null("/root/AudioManager")
	if am_va != null:
		am_va.play_sfx("moedas", true, -3.5)
	var msg_auto := ""
	if id == "pocao":
		aliado.pocoes += 1
	else:
		Inventory.definir_quantidade(copia, 1)
		var res_eq := aliado.tentar_auto_equipar_ia(copia)
		if bool(res_eq.get("equipou", false)):
			msg_auto = " " + String(res_eq.get("texto", ""))
		else:
			aliado.adicionar_saque_npc(copia)
	player.atualizar_peso()
	aliado.atualizar_peso()
	aliado.sincronizar_para_record()
	var nome_i := FoodDB.rotulo_comida(copia) if FoodDB.eh_comida(id) else ItemDB.nome(id)
	return {"ok": true, "preco": preco, "auto_equipou": msg_auto != "", "texto": "Vendeu %s para %s por %d ouro!%s" % [nome_i, aliado.nome, preco, msg_auto]}


func remover_essencia_no_xama(p: PlayerCharacter, slot_idx: int, eh_tutorial := false) -> Dictionary:
	if p == null:
		return {"ok": false, "texto": "Personagem indisponível."}
	var custo_ov := 20 if eh_tutorial else -1
	var res := p.remover_essencia_slot(slot_idx, ouro, custo_ov)
	if not bool(res.get("ok", false)):
		return res
	var custo := int(res.get("custo_ouro", 0))
	ouro = maxi(0, ouro - custo)
	var am_x := get_node_or_null("/root/AudioManager")
	if am_x != null:
		am_x.play_sfx("xama", true, -2.5)
	if not eh_tutorial and p.eh_protagonista:
		var sm := survival_de(p)
		if sm != null:
			sm.sanidade = maxf(0.0, sm.sanidade - 10.0)
	if eh_tutorial:
		tutorial_xama_concluido = true
		tutorial_fase_kaelen = maxi(tutorial_fase_kaelen, 3)
	return res


func reparar_item_cidade(entrada: Dictionary) -> Dictionary:
	if entrada.is_empty():
		return {"ok": false, "texto": "Equipamento inválido."}
	var custo := Inventory.calcular_custo_reparo(entrada)
	if custo <= 0:
		return {"ok": false, "texto": "Equipamento já está em 100%."}
	if ouro < custo:
		return {"ok": false, "texto": "Ouro insuficiente para reparo (%d ouro)." % custo}
	ouro -= custo
	if player != null and player.inventario != null and player.inventario.mochila.has(entrada) and Inventory.quantidade(entrada) > 1:
		var unidade := player.inventario.extrair_unidade(entrada, 1)
		Inventory.reparar_completo(unidade)
		player.inventario.adicionar_entrada(unidade)
	else:
		Inventory.reparar_completo(entrada)
		if player != null and player.inventario != null and player.inventario.mochila.has(entrada):
			var idx_m := player.inventario.mochila.find(entrada)
			if idx_m >= 0:
				player.inventario.mochila.remove_at(idx_m)
				player.inventario.adicionar_entrada(entrada)
	return {"ok": true, "texto": "Reparou %s (-%d ouro)." % [ItemDB.nome(String(entrada.get("id", ""))), custo]}


func guardar_no_bau(entrada: Dictionary) -> Dictionary:
	if player == null or player.inventario == null or entrada.is_empty():
		return {"ok": false, "texto": "Item inválido."}
	var id := String(entrada.get("id", ""))
	var copia := entrada.duplicate(true)
	Inventory.definir_quantidade(copia, 1)
	if not player.inventario.remover_entrada(entrada, 1):
		return {"ok": false, "texto": "Item não encontrado na mochila."}
	player.atualizar_peso()
	for b in bau_cidade:
		if Inventory.podem_empilhar(b, copia):
			Inventory.definir_quantidade(b, Inventory.quantidade(b) + 1)
			var nome_emp := FoodDB.rotulo_comida(copia) if FoodDB.eh_comida(id) else ItemDB.nome(id)
			return {"ok": true, "texto": "Guardou %s no Baú." % nome_emp}
	bau_cidade.append(copia)
	var nome_i := FoodDB.rotulo_comida(copia) if FoodDB.eh_comida(id) else ItemDB.nome(id)
	return {"ok": true, "texto": "Guardou %s no Baú." % nome_i}


func retirar_do_bau(idx: int) -> Dictionary:
	if player == null or player.inventario == null:
		return {"ok": false, "texto": "Personagem indisponível."}
	if idx < 0 or idx >= bau_cidade.size():
		return {"ok": false, "texto": "Slot do Baú vazio."}
	var entrada: Dictionary = bau_cidade[idx]
	var id := String(entrada.get("id", ""))
	var copia := entrada.duplicate(true)
	Inventory.definir_quantidade(copia, 1)
	var atual := Inventory.quantidade(entrada)
	if atual <= 1:
		bau_cidade.remove_at(idx)
	else:
		Inventory.definir_quantidade(entrada, atual - 1)
	player.inventario.adicionar_entrada(copia)
	player.atualizar_peso()
	var nome_i := FoodDB.rotulo_comida(copia) if FoodDB.eh_comida(id) else ItemDB.nome(id)
	return {"ok": true, "texto": "Retirou %s do Baú." % nome_i}


func _sincronizar_fachada_ativo() -> void:
	if expedition == null:
		return
	player = expedition.ativo()
	survival = expedition.survival_ativo()
	if player != null:
		classe_id = player.classe_id


func selecionar_integrante(idx: int) -> PlayerCharacter:
	if party_manager == null or expedition == null:
		return player
	party_manager.selecionar(idx)
	_sincronizar_fachada_ativo()
	return player


func contratar_aliado(cid: String, nome := "", rng_ref: RandomNumberGenerator = null) -> CharacterRecord:
	if party_manager == null:
		party_manager = PartyManager.new()
	var rec := party_manager.contratar_aliado(cid, nome, rng_ref)
	party_records = party_manager.records
	return rec


func dispensar_aliado(char_id: String) -> bool:
	if party_manager == null:
		return false
	var ok := party_manager.dispensar_aliado(char_id)
	party_records = party_manager.records
	_sincronizar_fachada_ativo()
	return ok


func renovar_contrato_aliado(char_id: String) -> Dictionary:
	if party_manager == null:
		return {"ok": false, "custo_cancelamento": 0, "texto": "Grupo indisponível."}
	return party_manager.renovar_contrato_aliado(char_id)


func calcular_partilha_saque(ouro_total: int) -> Dictionary:
	if party_manager == null:
		return {"ouro_total": maxi(0, ouro_total), "poder_total_grupo": 0, "partes": [], "ouro_protagonista": maxi(0, ouro_total), "ouro_aliados": 0}
	return party_manager.calcular_partilha_saque(ouro_total)


func distribuir_saque_ouro(ouro_total: int) -> Dictionary:
	if party_manager == null:
		var g := maxi(0, ouro_total)
		ouro += g
		return {"ouro_total": g, "poder_total_grupo": 0, "partes": [], "ouro_protagonista": g, "ouro_aliados": 0}
	var res := party_manager.distribuir_saque_ouro(ouro_total)
	ouro += int(res.get("ouro_protagonista", 0))
	return res


func distribuir_saque_itens(itens_lista: Array, rng_ref: RandomNumberGenerator = null) -> Dictionary:
	if party_manager == null:
		return {"itens_jogador": itens_lista.duplicate(true), "itens_por_npc": {}, "auto_equipados": []}
	return party_manager.distribuir_saque_itens(itens_lista, rng_ref)


func executar_negociacao_npc(npc: PlayerCharacter, item_npc: Dictionary, itens_jogador: Array, ouro_jogador: int) -> Dictionary:
	var prot := protagonista()
	if prot == null or prot.inventario == null:
		return {"ok": false, "auto_equipou": false, "delta_power_npc": 0, "texto": "Protagonista indisponível."}
	if npc == null or npc.eh_protagonista or not npc.esta_vivo():
		return {"ok": false, "auto_equipou": false, "delta_power_npc": 0, "texto": "Aliado indisponível para negociação."}
	var ouro_of := maxi(0, ouro_jogador)
	if ouro < ouro_of:
		return {"ok": false, "auto_equipou": false, "delta_power_npc": 0, "texto": "Ouro insuficiente (você tem %d Gold, ofereceu %d)." % [ouro, ouro_of]}
	if not item_npc.is_empty() and not npc.saque_obtido.has(item_npc):
		return {"ok": false, "auto_equipou": false, "delta_power_npc": 0, "texto": "Este item não está mais disponível com %s." % npc.nome}

	# Se não selecionou item do NPC e ofereceu 1 item do jogador -> venda direta para o NPC
	if item_npc.is_empty() and itens_jogador.size() == 1:
		return vender_item_para_aliado(itens_jogador[0], npc)

	var eval := npc.avaliar_proposta_negociacao(item_npc, itens_jogador, ouro_of)
	if not bool(eval.get("aceita", false)):
		return {
			"ok": false,
			"auto_equipou": false,
			"delta_power_npc": 0,
			"valor_pedido": int(eval.get("valor_pedido", 0)),
			"valor_oferecido": int(eval.get("valor_oferecido", 0)),
			"texto": String(eval.get("motivo", "%s recusou a proposta." % npc.nome)),
		}

	# Verifica se todos os itens ofertados ainda existem na mochila do jogador
	for raw_it in itens_jogador:
		var ent_j: Dictionary = raw_it
		if not prot.inventario.mochila.has(ent_j):
			return {"ok": false, "auto_equipou": false, "delta_power_npc": 0, "texto": "Um dos itens ofertados não está mais na sua mochila."}

	# Executa transferência atômica: 1 unidade do item do NPC -> jogador
	var copia_npc := item_npc.duplicate(true)
	Inventory.definir_quantidade(copia_npc, 1)
	if not npc.remover_saque_npc(item_npc, 1):
		return {"ok": false, "auto_equipou": false, "delta_power_npc": 0, "texto": "Falha ao retirar item do espólio de %s." % npc.nome}
	prot.inventario.adicionar_entrada(copia_npc)

	# Transfere 1 unidade de cada item ofertado pelo jogador -> NPC (com auto-equip IA!)
	var auto_equipou := false
	var delta_total := 0
	var msgs_eq: Array[String] = []
	for raw_it2 in itens_jogador:
		var ent_j2: Dictionary = raw_it2
		var unid := prot.inventario.extrair_unidade(ent_j2, 1)
		if unid.is_empty():
			continue
		var iid_u := String(unid.get("id", ""))
		if iid_u == "pocao":
			npc.pocoes += 1
		else:
			var res_eq := npc.tentar_auto_equipar_ia(unid)
			if bool(res_eq.get("equipou", false)):
				auto_equipou = true
				delta_total += int(res_eq.get("delta_power", 0))
				msgs_eq.append(String(res_eq.get("texto", "")))
			else:
				npc.adicionar_saque_npc(unid)

	if ouro_of > 0:
		ouro = maxi(0, ouro - ouro_of)
		npc.ouro_pessoal += ouro_of

	prot.atualizar_peso()
	npc.atualizar_peso()
	npc.sincronizar_para_record()
	var am_neg := get_node_or_null("/root/AudioManager")
	if am_neg != null:
		am_neg.play_sfx("moedas", true, -3.5)

	var id_adq := String(copia_npc.get("id", ""))
	var nome_adq := FoodDB.rotulo_comida(copia_npc) if FoodDB.eh_comida(id_adq) else ItemDB.nome(id_adq)
	var resumo_eq := (" " + " ".join(msgs_eq)) if not msgs_eq.is_empty() else ""
	return {
		"ok": true,
		"auto_equipou": auto_equipou,
		"delta_power_npc": delta_total,
		"texto": "Negociação concluída com %s! Você recebeu %s.%s" % [npc.nome, nome_adq, resumo_eq],
	}


func registrar_morte_integrante(p: PlayerCharacter, causa: String, local := "", dia := -1) -> void:
	if party_manager == null or p == null:
		return
	var local_real: String = local if local != "" else local_nome
	var dia_real: int = dia if dia > 0 else (clock.dia() if clock != null else 1)
	party_manager.registrar_morte(p, causa, local_real, dia_real)
	_sincronizar_fachada_ativo()


func sincronizar_fim_expedicao(dia := -1, local := "") -> void:
	if party_manager == null:
		return
	var local_real: String = local if local != "" else local_nome
	var dia_real: int = dia if dia > 0 else (clock.dia() if clock != null else 1)
	party_manager.encerrar_expedicao(dia_real, local_real)


func party() -> Array[PlayerCharacter]:
	if party_manager == null:
		return []
	return party_manager.party()


func party_vivos() -> Array[PlayerCharacter]:
	if party_manager == null:
		return []
	return party_manager.party_vivos()


func protagonista() -> PlayerCharacter:
	if party_manager == null or expedition == null:
		return player
	return party_manager.protagonista()


func survival_de(p: PlayerCharacter) -> SurvivalState:
	if party_manager == null or expedition == null:
		return survival
	return party_manager.survival_de(p)


func sincronizar_tocha_grupo(valor: float) -> void:
	if expedition != null:
		expedition.sincronizar_tocha_grupo(valor)
	elif survival != null:
		survival.tocha = clampf(valor, 0.0, 100.0)


func tem_raca_na_party(rid: String) -> bool:
	for p in party_vivos():
		if p != null and p.raca_id == rid:
			return true
	return raca_id == rid


func raio_visao() -> float:
	if player == null or survival == null:
		return 6.0
	var melhor_per := float(player.atributo_efetivo("PER"))
	var bonus_visao := player.bonus_anciao("visao")
	for p in party_vivos():
		melhor_per = maxf(melhor_per, float(p.atributo_efetivo("PER")))
		bonus_visao = maxf(bonus_visao, p.bonus_anciao("visao"))
	var luz := survival.tocha_ratio() * (4.8 + melhor_per * 0.35) * player.multiplicador_luz_tocha()
	var bonus_nat := 1.8 if iluminado_naturalmente(posicao) else 0.0
	var base := 2.4 + melhor_per * 0.15 + luz + bonus_visao + bonus_nat
	# Passiva Elfo das Cinzas: mantém visão mínima útil mesmo com Tocha a 0%
	if tem_raca_na_party("elfo_cinzas"):
		base = maxf(base, 4.4)
	return base


func tem_classe_na_party(cid: String) -> bool:
	if expedition != null:
		return expedition.tem_classe_viva(cid)
	return classe_id == cid


func eh_patrulheiro() -> bool:
	return tem_classe_na_party("patrulheiro")


func eh_ladino() -> bool:
	return tem_classe_na_party("ladino")


func eh_sacerdote_na_party() -> bool:
	return tem_classe_na_party("sacerdote")


func escala_inimigos() -> float:
	return float(GoblinDB.ESCALA_POR_DIFICULDADE.get(dificuldade_id, 1.0))


func nome_dificuldade() -> String:
	return String(GameDB.dificuldade(dificuldade_id).get("nome", "Fácil"))


func nome_classe() -> String:
	if player != null:
		return player.classe_base
	return String(GameDB.classe(classe_id).get("nome", "Guerreiro"))


func variantes_abatidas() -> int:
	var vistos := {}
	for p in party():
		for variante in GoblinDB.ORDEM_VARIANTES:
			if int(p.bestiario_abatidos.get(variante, 0)) > 0:
				vistos[variante] = true
	return vistos.size()


# ---------------------------------------------------------------- essências no chão

func adicionar_orbe(essencia_id: String, celula: Vector2i, protegido_combate := false) -> Dictionary:
	var orbe := {
		"id": essencia_id,
		"celula": celula,
		"turnos": ORBE_TURNOS,
		"nome": EssenciaDB.nome(essencia_id),
		"rank": EssenciaDB.rank(essencia_id),
		"protegido_combate": protegido_combate,
	}
	orbes.append(orbe)
	return orbe


func liberar_orbes_combate() -> void:
	for orbe in orbes:
		orbe["protegido_combate"] = false


func orbe_em(celula: Vector2i) -> Dictionary:
	for orbe in orbes:
		if Vector2i(orbe.get("celula", Vector2i.ZERO)) == celula:
			return orbe
	return {}


func orbe_adjacente(origem: Vector2i) -> Dictionary:
	var aqui := orbe_em(origem)
	if not aqui.is_empty():
		return aqui
	for orbe in orbes:
		var c: Vector2i = orbe.get("celula", Vector2i.ZERO)
		if absi(c.x - origem.x) + absi(c.y - origem.y) == 1:
			return orbe
	return {}


func remover_orbe(orbe: Dictionary) -> void:
	orbes.erase(orbe)


func minutos_orbe(orbe: Dictionary) -> int:
	return int(orbe.get("turnos", 0)) * ORBE_MINUTOS_POR_TURNO


func tentar_coleta_essencia_aliado(ess_id: String) -> Dictionary:
	for aliado in party_vivos():
		if aliado == null or aliado.eh_protagonista:
			continue
		if aliado.slots_livres() <= 0:
			continue
		if not aliado.essencia_combina_build(ess_id):
			continue
		var res := aliado.absorver_essencia(ess_id)
		if bool(res.get("ok", false)):
			return {
				"ok": true,
				"aliado": aliado,
				"texto": "%s recolheu automaticamente %s [%s] (combina com sua build de %s)!" % [
					aliado.nome, EssenciaDB.nome(ess_id), EssenciaDB.rank(ess_id), aliado.classe_base
				],
			}
	return {"ok": false, "aliado": null, "texto": ""}


func avancar_orbes() -> Array[String]:
	var avisos: Array[String] = []
	var restantes: Array[Dictionary] = []
	for orbe in orbes:
		if bool(orbe.get("protegido_combate", false)):
			restantes.append(orbe)
			continue
		orbe["turnos"] = int(orbe.get("turnos", 0)) - 1
		if int(orbe["turnos"]) <= 0:
			var ess_id := String(orbe.get("id", ""))
			var coleta := tentar_coleta_essencia_aliado(ess_id)
			if bool(coleta.get("ok", false)):
				avisos.append(String(coleta.get("texto", "")))
			else:
				avisos.append("A %s se dissipa no ar." % String(orbe.get("nome", "essência")))
		else:
			restantes.append(orbe)
	orbes = restantes
	return avisos


# ---------------------------------------------------------------- mochila no chão

func largar_mochila(itens: Array, celula: Vector2i) -> void:
	mochila_largada = {"celula": celula, "itens": itens}


func mochila_em(celula: Vector2i) -> bool:
	return not mochila_largada.is_empty() and Vector2i(mochila_largada.get("celula", Vector2i(-1, -1))) == celula


func recolher_mochila() -> Array:
	var itens: Array = mochila_largada.get("itens", [])
	mochila_largada = {}
	return itens


# ---------------------------------------------------------------- saque no chão

func adicionar_saque(origem: String, celula: Vector2i, itens_lista: Array) -> Dictionary:
	if itens_lista.is_empty():
		return {}
	for s in saques:
		if Vector2i(s.get("celula", Vector2i(-1, -1))) == celula:
			var existentes: Array = s.get("itens", [])
			for item in itens_lista:
				existentes.append(item)
			s["itens"] = existentes
			return s
	var pilha := {"celula": celula, "origem": origem, "itens": itens_lista}
	saques.append(pilha)
	return pilha


func saque_adjacente(origem: Vector2i) -> Dictionary:
	for s in saques:
		if Vector2i(s.get("celula", Vector2i(-1, -1))) == origem and not Array(s.get("itens", [])).is_empty():
			return s
	for s in saques:
		var c: Vector2i = s.get("celula", Vector2i(-1, -1))
		if absi(c.x - origem.x) + absi(c.y - origem.y) == 1 and not Array(s.get("itens", [])).is_empty():
			return s
	return {}


func limpar_saques_vazios() -> void:
	var restantes: Array[Dictionary] = []
	for s in saques:
		if not Array(s.get("itens", [])).is_empty():
			restantes.append(s)
	saques = restantes


# ---------------------------------------------------------------- fogueiras e cheiro

func fogueira_em(celula: Vector2i) -> Dictionary:
	for f in fogueiras:
		if Vector2i(f.get("celula", Vector2i(-1, -1))) == celula:
			return f
	return {}


func fogueira_acesa_adjacente(origem: Vector2i) -> Dictionary:
	for f in fogueiras:
		if not bool(f.get("acesa", false)):
			continue
		var c := Vector2i(f.get("celula", Vector2i(-1, -1)))
		if absi(c.x - origem.x) + absi(c.y - origem.y) <= 1:
			return f
	return {}


func fogueira_acesa_perto(origem: Vector2i, raio: int) -> Dictionary:
	for f in fogueiras:
		if not bool(f.get("acesa", false)):
			continue
		var c := Vector2i(f.get("celula", Vector2i(-1, -1)))
		if maxi(absi(c.x - origem.x), absi(c.y - origem.y)) <= raio:
			return f
	return {}


func iluminado_por_fogueira(origem: Vector2i) -> bool:
	if caverna == null:
		return false
	for f in fogueiras:
		if not bool(f.get("acesa", false)):
			continue
		var c := Vector2i(f.get("celula", Vector2i(-1, -1)))
		if Vector2(c).distance_to(Vector2(origem)) <= 8.0 and caverna.tem_linha_visao(c, origem):
			return true
	return false


func iluminado_naturalmente(origem: Vector2i) -> bool:
	if caverna == null:
		return false
	return caverna.iluminado_naturalmente(origem)


func tem_cheiro_ativo(origem: Vector2i, raio := 20) -> bool:
	for ch in cheiros:
		if int(ch.get("turnos_restantes", 0)) <= 0:
			continue
		var c := Vector2i(ch.get("celula", Vector2i(-1, -1)))
		if Vector2(c).distance_to(Vector2(origem)) <= float(raio):
			return true
	return false


func adicionar_cheiro(celula: Vector2i, turnos := 4) -> void:
	for ch in cheiros:
		if Vector2i(ch.get("celula", Vector2i(-1, -1))) == celula:
			ch["turnos_restantes"] = maxi(int(ch.get("turnos_restantes", 0)), turnos)
			return
	cheiros.append({"celula": celula, "turnos_restantes": turnos})

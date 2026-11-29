extends Node
## Estado da run atual (autoload único — sem gerenciadores duplicados).
## Coordena party de até 4 integrantes (CharacterRecord + ExpeditionState) e fachadas compatíveis.

var dificuldade_id := "facil"
var classe_id := "guerreiro"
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

var ataque_automatico := false
var comida_automatica := false
var limiar_fome_auto: int = 35
var comida_auto_arriscada := false
var aviso_sem_comida_auto_dado := false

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


func salvar_configuracoes() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("gameplay", "ataque_automatico", ataque_automatico)
	cfg.set_value("gameplay", "comida_automatica", comida_automatica)
	cfg.set_value("gameplay", "limiar_fome_auto", clampi(limiar_fome_auto, 10, 80))
	cfg.set_value("gameplay", "comida_auto_arriscada", comida_auto_arriscada)
	cfg.save(CONFIG_CAMINHO)


func iniciar_run() -> void:
	if not GameDB.classe_ativa(classe_id):
		classe_id = GameDB.classe_padrao()
	var dificuldade := GameDB.dificuldade(dificuldade_id)
	var rng := RandomNumberGenerator.new()
	rng.randomize()

	if party_manager == null:
		party_manager = PartyManager.new()
	party_records = party_manager.configurar_grupo(classe_id, aliados_classes, rng)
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


func raio_visao() -> float:
	if player == null or survival == null:
		return 6.0
	var melhor_per := float(player.atributo_efetivo("PER"))
	var bonus_visao := player.bonus_anciao("visao")
	for p in party_vivos():
		melhor_per = maxf(melhor_per, float(p.atributo_efetivo("PER")))
		bonus_visao = maxf(bonus_visao, p.bonus_anciao("visao"))
	var luz := survival.tocha_ratio() * (4.8 + melhor_per * 0.35) * player.multiplicador_luz_tocha()
	return 2.4 + melhor_per * 0.15 + luz + bonus_visao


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


func avancar_orbes() -> Array[String]:
	var avisos: Array[String] = []
	var restantes: Array[Dictionary] = []
	for orbe in orbes:
		if bool(orbe.get("protegido_combate", false)):
			restantes.append(orbe)
			continue
		orbe["turnos"] = int(orbe.get("turnos", 0)) - 1
		if int(orbe["turnos"]) <= 0:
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

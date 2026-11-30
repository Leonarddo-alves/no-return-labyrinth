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

# Estado persistente do Hub da Cidade (sem duplicar gerenciadores)
var em_cidade := false
var party_pronta_da_cidade := false
var ouro: int = 120
var bau_cidade: Array[Dictionary] = []
var estoque_mercador: Array[Dictionary] = []
var numero_renovacao_mercado: int = 0
var santuario_classe_id := "guerreiro"
var retornando_do_santuario := false

# Estado persistente do Tutorial contextual e Tutorial guiado do Ancião Kaelen
var tutorial_ativo := true
var tutorial_etapas_vistas: Dictionary = {}
var tutorial_concluido := false
var tutorial_superficie_realizado: bool = false
var tutorial_caverna_etapas_vistas: Dictionary = {}
var tutorial_fase_kaelen := 0
var tutorial_treino_vencido := false
var tutorial_essencia_coletada := false
var tutorial_xama_concluido := false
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
	tutorial_superficie_realizado = bool(cfg.get_value("gameplay", "tutorial_superficie_realizado", false))


func salvar_configuracoes() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("gameplay", "ataque_automatico", ataque_automatico)
	cfg.set_value("gameplay", "comida_automatica", comida_automatica)
	cfg.set_value("gameplay", "limiar_fome_auto", clampi(limiar_fome_auto, 10, 80))
	cfg.set_value("gameplay", "comida_auto_arriscada", comida_auto_arriscada)
	cfg.set_value("gameplay", "tutorial_ativo", tutorial_ativo)
	cfg.set_value("gameplay", "tutorial_superficie_realizado", tutorial_superficie_realizado)
	cfg.save(CONFIG_CAMINHO)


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
	tutorial_fase_kaelen = 5
	tutorial_treino_vencido = true
	tutorial_essencia_coletada = true
	tutorial_xama_concluido = true
	tutorial_levelup_dado = true
	salvar_configuracoes()


func concluir_tutorial_kaelen(realizou_superficie: bool = true) -> void:
	tutorial_concluido = true
	tutorial_superficie_realizado = realizou_superficie
	tutorial_fase_kaelen = 5
	tutorial_treino_vencido = true
	tutorial_essencia_coletada = true
	tutorial_xama_concluido = true
	tutorial_levelup_dado = true
	salvar_configuracoes()


func membros_cansados(limiar: float = 45.0) -> Array[PlayerCharacter]:
	var lista: Array[PlayerCharacter] = []
	for m in party_vivos():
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
	em_cidade = false
	party_pronta_da_cidade = false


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
		party_records = party_manager.configurar_grupo(classe_id, aliados_classes, rng)
		expedition = party_manager.iniciar_expedicao(dificuldade, rng, 0, "Cidade — Refúgio")
		ouro = maxi(ouro, 120)
		renovar_mercado_cidade(rng)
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
				sm.cansaco = 0.0
				sm.sanidade = 100.0
				sm.tocha = 100.0
		if retornando_de_run or estoque_mercador.is_empty():
			renovar_mercado_cidade(rng)
	_sincronizar_fachada_ativo()
	local_nome = "Cidade — Refúgio"
	party_pronta_da_cidade = true


func iniciar_expedicao_da_cidade() -> void:
	em_cidade = false
	if not party_pronta_da_cidade or expedition == null or party().is_empty() or protagonista() == null or not protagonista().esta_vivo():
		iniciar_run()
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
	expedition.andar = 1
	expedition.local_nome = "Cavernas dos Goblins"
	expedition.passos_totais = 0
	expedition.desmaios = 0
	expedition.descansos = 0
	expedition.selecionar(0)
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


func comprar_item_cidade(item_id: String, preco: int) -> Dictionary:
	if player == null or player.inventario == null:
		return {"ok": false, "texto": "Personagem indisponível."}
	if ouro < preco:
		return {"ok": false, "texto": "Ouro insuficiente (%d necessários)." % preco}
	ouro -= preco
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
	if id == "pocao":
		aliado.pocoes += 1
	else:
		aliado.inventario.adicionar_entrada(copia)
		var slot_i := String(ItemDB.dados(id).get("slot", ""))
		if slot_i != "" and aliado.inventario.entrada_equipada(slot_i).is_empty():
			aliado.inventario.equipar(copia, aliado.membros_intactos)
	player.atualizar_peso()
	aliado.atualizar_peso()
	aliado.sincronizar_para_record()
	var nome_i := FoodDB.rotulo_comida(copia) if FoodDB.eh_comida(id) else ItemDB.nome(id)
	return {"ok": true, "preco": preco, "texto": "Vendeu %s para %s por %d ouro!" % [nome_i, aliado.nome, preco]}


func remover_essencia_no_xama(p: PlayerCharacter, slot_idx: int, eh_tutorial := false) -> Dictionary:
	if p == null:
		return {"ok": false, "texto": "Personagem indisponível."}
	var custo_ov := 20 if eh_tutorial else -1
	var res := p.remover_essencia_slot(slot_idx, ouro, custo_ov)
	if not bool(res.get("ok", false)):
		return res
	var custo := int(res.get("custo_ouro", 0))
	ouro = maxi(0, ouro - custo)
	if not eh_tutorial:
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
	Inventory.reparar_completo(entrada)
	return {"ok": true, "texto": "Reparou %s (-%d ouro)." % [ItemDB.nome(String(entrada.get("id", ""))), custo]}


func guardar_no_bau(entrada: Dictionary) -> Dictionary:
	if player == null or player.inventario == null or entrada.is_empty():
		return {"ok": false, "texto": "Item inválido."}
	var id := String(entrada.get("id", ""))
	var copia := entrada.duplicate(true)
	copia["qtd"] = 1
	if not player.inventario.remover_entrada(entrada, 1):
		return {"ok": false, "texto": "Item não encontrado na mochila."}
	player.atualizar_peso()
	if ItemDB.empilhavel(id) and bool(copia.get("identificado", true)) and not bool(copia.get("amaldicoado", false)):
		for b in bau_cidade:
			if String(b.get("id", "")) == id and bool(b.get("identificado", true)) and not bool(b.get("amaldicoado", false)):
				b["qtd"] = int(b.get("qtd", 1)) + 1
				return {"ok": true, "texto": "Guardou %s no Baú." % ItemDB.nome(id)}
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
	copia["qtd"] = 1
	var atual := int(entrada.get("qtd", 1))
	if atual <= 1:
		bau_cidade.remove_at(idx)
	else:
		entrada["qtd"] = atual - 1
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
	var bonus_nat := 1.8 if iluminado_naturalmente(posicao) else 0.0
	return 2.4 + melhor_per * 0.15 + luz + bonus_visao + bonus_nat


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

extends Node
## Estado da run atual (autoload). Guarda a seleção do menu e os modelos de jogo.

var dificuldade_id := "facil"
var classe_id := "barbaro"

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
const FENDA_DURACAO := 36
const NOMES_GIZ := ["X", "Ponto", "Círculo"]

## 20 minutos no relógio da dungeon = 2 turnos de exploração.
const ORBE_TURNOS := 2
const ORBE_MINUTOS_POR_TURNO := 10

var semente_caverna := 0
var giz_usos := GIZ_INICIAL
var giz_estilo := 0
var marcas: Dictionary = {}

var fenda_ativa := false
var fenda_turno_agendado := -1
var fenda_turno_abertura := -1
var fenda_aviso_dado := false

## Chance extra de drop para Andares Vermelhos/Dourados no futuro.
var multiplicador_drop_essencia := 1.0

## Essências flutuando sobre cadáveres: {"id", "celula", "turnos"}.
var orbes: Array[Dictionary] = []

## Mochila largada no chão: {"celula", "itens"} — vazio quando não há.
var mochila_largada := {}

var cerbero_invocado := false
var cerbero_morto := false
var aviso_cerbero := ""


func iniciar_run() -> void:
    var dificuldade := GameDB.dificuldade(dificuldade_id)
    player = PlayerCharacter.criar(classe_id)
    survival = SurvivalState.new()
    survival.configurar(dificuldade)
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
    mochila_largada = {}
    cerbero_invocado = false
    cerbero_morto = false
    aviso_cerbero = ""


func raio_visao() -> float:
    if player == null or survival == null:
        return 6.0
    var per := float(player.atributo_efetivo("PER"))
    var luz := survival.tocha_ratio() * (4.5 + per * 0.35) * player.multiplicador_luz_tocha()
    return 2.0 + per * 0.15 + luz


func eh_rastreador() -> bool:
    return classe_id == "rastreador"


func eh_ladino() -> bool:
    return classe_id == "ladino"


func eh_mago() -> bool:
    return classe_id == "mago"


func escala_inimigos() -> float:
    return float(GoblinDB.ESCALA_POR_DIFICULDADE.get(dificuldade_id, 1.0))


func nome_dificuldade() -> String:
    return String(GameDB.dificuldade(dificuldade_id).get("nome", "Fácil"))


func nome_classe() -> String:
    return String(GameDB.classe(classe_id).get("nome", "—"))


func variantes_abatidas() -> int:
    var total := 0
    for variante in GoblinDB.ORDEM_VARIANTES:
        if int(player.bestiario_abatidos.get(variante, 0)) > 0:
            total += 1
    return total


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


## Avança um turno de dungeon: devolve os avisos de essências que se dissiparam.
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
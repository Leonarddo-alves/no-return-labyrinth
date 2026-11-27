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

var semente_caverna := 0
var giz_usos := GIZ_INICIAL
var giz_estilo := 0
var marcas: Dictionary = {}

var fenda_ativa := false
var fenda_turno_agendado := -1
var fenda_turno_abertura := -1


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


func raio_visao() -> float:
    if player == null or survival == null:
        return 6.0
    var per := float(player.percepcao)
    var luz := survival.tocha_ratio() * (4.5 + per * 0.35) * player.multiplicador_luz_tocha()
    return 2.0 + per * 0.15 + luz


func eh_rastreador() -> bool:
    return classe_id == "rastreador"


func eh_ladino() -> bool:
    return classe_id == "ladino"


func escala_inimigos() -> float:
    return float(GoblinDB.ESCALA_POR_DIFICULDADE.get(dificuldade_id, 1.0))


func nome_dificuldade() -> String:
    return String(GameDB.dificuldade(dificuldade_id).get("nome", "Fácil"))


func nome_classe() -> String:
    return String(GameDB.classe(classe_id).get("nome", "—"))

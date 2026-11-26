extends Node
## Estado da run atual (autoload). Guarda a seleção do menu e os modelos de jogo.

var dificuldade_id := "facil"
var classe_id := "barbaro"

var player: PlayerCharacter
var survival: SurvivalState
var clock: TurnClock

var andar := 1
var local_nome := "Cavernas dos Goblins"
var posicao := Vector2i.ZERO
var metros_restantes := 0

var passos_totais := 0
var desmaios := 0
var descansos := 0
var motivo_fim := ""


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


func nome_dificuldade() -> String:
    return String(GameDB.dificuldade(dificuldade_id).get("nome", "Fácil"))


func nome_classe() -> String:
    return String(GameDB.classe(classe_id).get("nome", "—"))

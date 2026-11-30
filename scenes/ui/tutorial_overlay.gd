class_name TutorialOverlay
extends CanvasLayer
## Overlay contextual de Tutorial em 4 etapas (Santuário, Contratos/Poder Total, Dano Anatômico e Essências).
## Mantém process_mode ALWAYS para responder ao botão "Entendi" mesmo com o jogo pausado.

signal etapa_concluida(indice: int)

@onready var fundo_pausa: ColorRect = $FundoPausa
@onready var painel_dica: PanelContainer = $PainelDica
@onready var label_titulo: Label = $PainelDica/VBox/Cabecalho/Titulo
@onready var botao_pular: Button = $PainelDica/VBox/Cabecalho/BtnPular
@onready var label_texto: Label = $PainelDica/VBox/Texto
@onready var botao_entendi: Button = $PainelDica/VBox/BtnEntendi

@export var iniciar_automaticamente: bool = false

var tutorial_ativo: bool = true
var etapa_atual: int = -1
var _caverna_chave_atual: String = ""
var _pausou_jogo: bool = false

const BALOES_CAVERNA := {
	"a": {
		"titulo": "Caverna (1/4) · Exploração, Tocha & 7 Dias",
		"texto": "Mova-se pela grade com WASD. Cada turno avança 30 min (ciclo de 7 dias) e consome Tocha e Fome. Use Giz [X] para marcar túneis — com um Patrulheiro no grupo, o mapa registra suas marcas.",
	},
	"b": {
		"titulo": "Caverna (2/4) · 2 Ações & Dano Anatômico",
		"texto": "Em combate, cada membro realiza até 2 ações ofensivas por turno. Mire Braços (cortam dano inimigo), Pernas (reduzem esquiva/movimento) e Tronco (abate o alvo).",
	},
	"c": {
		"titulo": "Caverna (3/4) · Loot, Essências & Peso",
		"texto": "Recolha saques e Essências [E] antes que se dissipem — aliados recolhem automaticamente Essências que combinem com sua build! Vigie o peso da mochila (ou largue-a com [B]).",
	},
	"d": {
		"titulo": "Caverna (4/4) · Fogueira, Descanso & Comida",
		"texto": "Use Acampar [F] para acender fogueira (assar carne de monstro sem perder Sanidade) ou descansar em grupo: toda a party recupera cansaço e vigor junta!",
	},
}

var etapas := [
	{
		"titulo": "1. O Santuário",
		"texto": "Mova-se até o Ancião Kaelen e pressione [E] para iniciar sua preparação.",
		"pausar_jogo": false
	},
	{
		"titulo": "2. Contratos e Poder Total",
		"texto": "Contrate aliados na cidade. A divisão do saque ao fim da expedição é proporcional ao Poder Total de cada membro.",
		"pausar_jogo": true
	},
	{
		"titulo": "3. Dano Anatômico",
		"texto": "Fique atento ao HUD anatômico: ferimentos nos braços reduzem seu dano e nas pernas diminuem seu alcance na grade.",
		"pausar_jogo": true
	},
	{
		"titulo": "4. Essências de Monstros",
		"texto": "Colete a Essência deixada pelo inimigo e equipe-a para absorver seus atributos.",
		"pausar_jogo": false
	}
]


func _run_state() -> Node:
	return get_node_or_null("/root/RunState")


func _ready() -> void:
	layer = 12
	process_mode = Node.PROCESS_MODE_ALWAYS
	_aplicar_estilo_dark_fantasy()
	botao_entendi.pressed.connect(_ao_clicar_entendi)
	botao_pular.pressed.connect(_ao_clicar_pular)
	painel_dica.visible = false
	fundo_pausa.visible = false
	var rs := _run_state()
	if rs != null:
		tutorial_ativo = bool(rs.tutorial_ativo)
	if iniciar_automaticamente and tutorial_ativo:
		mostrar_etapa(0)


func _exit_tree() -> void:
	if _pausou_jogo:
		_pausou_jogo = false
		var arvore := get_tree()
		if arvore != null:
			arvore.paused = false


func _aplicar_estilo_dark_fantasy() -> void:
	var tema := ThemeFactory.criar_tema()
	painel_dica.theme = tema
	painel_dica.add_theme_stylebox_override("panel", ThemeFactory.estilo_painel_metalico(0.96))
	label_titulo.add_theme_font_size_override("font_size", 14)
	label_titulo.add_theme_color_override("font_color", ThemeFactory.COR_DESTAQUE)
	label_texto.add_theme_font_size_override("font_size", 12)
	label_texto.add_theme_color_override("font_color", ThemeFactory.COR_TEXTO)
	botao_entendi.add_theme_font_size_override("font_size", 11)
	botao_entendi.add_theme_stylebox_override("normal", ThemeFactory.estilo_botao(Color(0.16, 0.12, 0.06, 0.96), ThemeFactory.COR_DESTAQUE))
	botao_entendi.add_theme_stylebox_override("hover", ThemeFactory.estilo_botao(Color(0.24, 0.18, 0.08, 0.98), Color(1.0, 0.90, 0.56)))
	botao_pular.add_theme_font_size_override("font_size", 9)
	botao_pular.add_theme_color_override("font_color", ThemeFactory.COR_TEXTO_FRACO)


func mostrar_etapa(indice: int) -> void:
	var rs := _run_state()
	if rs != null:
		tutorial_ativo = bool(rs.tutorial_ativo)
	if not tutorial_ativo or indice < 0 or indice >= etapas.size():
		_ocultar_painel()
		return

	etapa_atual = indice
	var dados: Dictionary = etapas[indice]
	label_titulo.text = String(dados.get("titulo", ""))
	label_texto.text = String(dados.get("texto", ""))
	painel_dica.visible = true

	var deve_pausar := bool(dados.get("pausar_jogo", false))
	# Mostra o botão "Entendi" apenas nas etapas que pausam a tela para leitura
	botao_entendi.visible = deve_pausar
	fundo_pausa.visible = deve_pausar
	if deve_pausar:
		_pausou_jogo = true
		get_tree().paused = true
	elif _pausou_jogo:
		_pausou_jogo = false
		get_tree().paused = false


func mostrar_balao_caverna(chave: String) -> bool:
	var rs := _run_state()
	if rs == null or not rs.tutorial_caverna_pendente(chave):
		return false
	if not BALOES_CAVERNA.has(chave):
		return false
	var dados: Dictionary = BALOES_CAVERNA[chave]
	_caverna_chave_atual = chave
	etapa_atual = -1
	rs.marcar_tutorial_caverna(chave)
	label_titulo.text = String(dados.get("titulo", ""))
	label_texto.text = String(dados.get("texto", ""))
	# Balão curto e não intrusivo: nunca pausa o jogo nem escurece a tela
	if _pausou_jogo:
		_pausou_jogo = false
		var arvore := get_tree()
		if arvore != null:
			arvore.paused = false
	fundo_pausa.visible = false
	botao_entendi.visible = true
	botao_entendi.text = "Entendi"
	painel_dica.visible = true
	return true


func mostrar_etapa_se_pendente(indice: int) -> bool:
	var rs := _run_state()
	if rs == null:
		mostrar_etapa(indice)
		return true
	if not rs.tutorial_etapa_pendente(indice):
		return false
	mostrar_etapa(indice)
	return true


func concluir_etapa(indice: int) -> void:
	var rs := _run_state()
	if rs != null:
		rs.marcar_tutorial_etapa(indice)
	if etapa_atual == indice:
		_ocultar_painel()
	etapa_concluida.emit(indice)


func avancar_etapa() -> void:
	if tutorial_ativo:
		var rs := _run_state()
		if rs != null and etapa_atual >= 0:
			rs.marcar_tutorial_etapa(etapa_atual)
		mostrar_etapa(etapa_atual + 1)


func _ocultar_painel() -> void:
	if _pausou_jogo:
		_pausou_jogo = false
		var arvore := get_tree()
		if arvore != null:
			arvore.paused = false
	painel_dica.visible = false
	fundo_pausa.visible = false


func _ao_clicar_entendi() -> void:
	var idx := etapa_atual
	var rs := _run_state()
	if _caverna_chave_atual != "":
		if rs != null:
			rs.marcar_tutorial_caverna(_caverna_chave_atual)
		_caverna_chave_atual = ""
		_ocultar_painel()
		return
	if rs != null and idx >= 0:
		rs.marcar_tutorial_etapa(idx)
	_ocultar_painel()
	if idx >= 0:
		etapa_concluida.emit(idx)


func _ao_clicar_pular() -> void:
	tutorial_ativo = false
	var rs := _run_state()
	if rs != null:
		rs.desativar_tutorial()
	_ocultar_painel()


func _unhandled_input(evento: InputEvent) -> void:
	if not painel_dica.visible or not _pausou_jogo:
		return
	if evento.is_action_pressed("ui_accept") or evento.is_action_pressed("ui_cancel"):
		_ao_clicar_entendi()
		get_viewport().set_input_as_handled()

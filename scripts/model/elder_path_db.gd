class_name ElderPathDB
extends RefCounted
## Caminhos do Ancião: 5 trilhas exclusivas por classe base (4 classes ativas),
## escolha irreversível de 1 trilha por personagem, níveis 1 a 5 (2-5 ocultos até evoluir).

const MAX_NIVEL := 5
const CUSTO_SELAR_NV1 := 80

## Custo obrigatório para evoluir do nível anterior ao próximo (Nv 1 exige Ouro inicial; Nv 2..5 exigem Ouro + Essências absorvidas).
const CUSTOS_EVOLUCAO := {
	1: {"ouro": CUSTO_SELAR_NV1, "essencias": 0},
	2: {"ouro": 150, "essencias": 1},
	3: {"ouro": 320, "essencias": 2},
	4: {"ouro": 580, "essencias": 3},
	5: {"ouro": 950, "essencias": 4},
}

const TRILHAS := {
	"guerreiro": [
		{
			"id": "muralha_ferro",
			"nome": "Muralha de Ferro",
			"resumo": "Aumenta a mitigação física e a eficiência do escudo.",
			"bonus_tipo": "defesa",
			"valores": [0.06, 0.10, 0.14, 0.18, 0.24],
			"niveis": [
				"+6% redução de dano físico.",
				"+10% redução de dano e +1 VIT.",
				"+14% redução de dano e -15% desgaste no escudo.",
				"+18% redução de dano e +2 VIT.",
				"+24% redução de dano; Defesa reduz 75% do dano.",
			],
		},
		{
			"id": "guardiao_juramento",
			"nome": "Guardião de Juramento",
			"resumo": "Protege aliados feridos absorvendo golpes e mutilações.",
			"bonus_tipo": "protecao",
			"valores": [0.15, 0.22, 0.30, 0.38, 0.50],
			"niveis": [
				"Proteger Aliado reduz 15% extra do dano interceptado.",
				"Proteger Aliado custa -2 Estamina e reduz 22% extra.",
				"Proteger Aliado reduz 30% extra e concede +2 Sanidade ao protegido.",
				"Proteger Aliado reduz 38% extra e protege contra sangramento.",
				"Proteger Aliado reduz 50% extra e contra-ataca o agressor.",
			],
		},
		{
			"id": "quebra_escudos",
			"nome": "Quebra-Escudos",
			"resumo": "Golpes pesados que rompem braços e armas inimigas.",
			"bonus_tipo": "dano_membros",
			"valores": [0.10, 0.16, 0.22, 0.30, 0.40],
			"niveis": [
				"+10% dano contra braços e escudos inimigos.",
				"+16% dano contra membros e +1 FOR.",
				"+22% dano contra membros e +5% precisão em Estocada.",
				"+30% dano contra membros e +2 FOR.",
				"+40% dano contra membros; quebrar braço atordoa 1 turno.",
			],
		},
		{
			"id": "bastiao_imovel",
			"nome": "Bastião Imóvel",
			"resumo": "Aumenta resistência corporal, fôlego e carga suportada.",
			"bonus_tipo": "estamina_regen",
			"valores": [3.0, 5.0, 7.0, 10.0, 14.0],
			"niveis": [
				"+3 Estamina recuperada por turno em combate.",
				"+5 Estamina/turno e +10 kg de capacidade.",
				"+7 Estamina/turno e -20% ganho de Cansaço.",
				"+10 Estamina/turno e +2 VIT.",
				"+14 Estamina/turno e resistência a fratura.",
			],
		},
		{
			"id": "vanguarda_sangrenta",
			"nome": "Vanguarda Sangrenta",
			"resumo": "Intimida a linha de frente e converte vigor em dano.",
			"bonus_tipo": "dano_base",
			"valores": [0.08, 0.14, 0.20, 0.26, 0.35],
			"niveis": [
				"+8% dano físico geral.",
				"+14% dano físico e +10% chance de Intimidar.",
				"+20% dano físico quando acima de 60% HP.",
				"+26% dano físico e +2 FOR.",
				"+35% dano físico e intimidação abala grupos inteiros.",
			],
		},
	],
	"ladino": [
		{
			"id": "cirurgiao_sombras",
			"nome": "Cirurgião das Sombras",
			"resumo": "Especialista em precisão cirúrgica contra partes pequenas.",
			"bonus_tipo": "precisao_partes",
			"valores": [8, 12, 16, 20, 25],
			"niveis": [
				"+8% precisão contra Cabeça, Braços e Mãos.",
				"+12% precisão em partes pequenas e +1 AGI.",
				"+16% precisão em partes pequenas.",
				"+20% precisão em partes pequenas e +2 PER.",
				"+25% precisão em partes pequenas; erros não consomem durabilidade.",
			],
		},
		{
			"id": "fio_mortal",
			"nome": "Fio Mortal",
			"resumo": "Eleva a chance e o multiplicador de golpes críticos.",
			"bonus_tipo": "critico",
			"valores": [0.10, 0.15, 0.20, 0.26, 0.35],
			"niveis": [
				"+10% chance de acerto crítico (+35% dano).",
				"+15% chance de crítico e +1 AGI.",
				"+20% chance de crítico; críticos aplicam Sangramento.",
				"+26% chance de crítico e dano crítico +50%.",
				"+35% chance de crítico letal contra partes feridas.",
			],
		},
		{
			"id": "passo_silencioso",
			"nome": "Passo Silencioso",
			"resumo": "Reduz ruído, facilita fugas e evita emboscadas.",
			"bonus_tipo": "fuga",
			"valores": [0.10, 0.16, 0.22, 0.28, 0.35],
			"niveis": [
				"+10% chance de fuga e passos mais silenciosos.",
				"+16% chance de fuga e -2 Estamina ao fugir.",
				"+22% chance de fuga e +1 AGI.",
				"+28% chance de fuga; evita 1º golpe de emboscada.",
				"+35% chance de fuga para todo o grupo.",
			],
		},
		{
			"id": "cortador_tendoes",
			"nome": "Cortador de Tendões",
			"resumo": "Derruba inimigos mais rápido e aprofunda sangramentos.",
			"bonus_tipo": "dano_pernas",
			"valores": [0.15, 0.22, 0.30, 0.40, 0.55],
			"niveis": [
				"+15% dano contra Pernas e Patas.",
				"+22% dano em Pernas e +1 turno de Sangramento.",
				"+30% dano em Pernas; Corte de Tendão custa -3 Estamina.",
				"+40% dano em Pernas e +2 AGI.",
				"+55% dano em Pernas; derrubar inimigo abre crítico garantido na Cabeça.",
			],
		},
		{
			"id": "olho_executor",
			"nome": "Olho de Executor",
			"resumo": "Executa alvos enfraquecidos ou distraídos por aliados.",
			"bonus_tipo": "dano_ferido",
			"valores": [0.12, 0.18, 0.25, 0.34, 0.45],
			"niveis": [
				"+12% dano contra inimigos abaixo de 60% integridade.",
				"+18% dano contra alvos feridos ou sangrando.",
				"+25% dano contra alvos feridos/imobilizados.",
				"+34% dano e +1 ataque bônus ao abater (futuro).",
				"+45% dano contra alvos feridos ou atordoados.",
			],
		},
	],
	"patrulheiro": [
		{
			"id": "batedor_profundezas",
			"nome": "Batedor das Profundezas",
			"resumo": "Amplia percepção de POIs, estruturas e visão na penumbra.",
			"bonus_tipo": "visao",
			"valores": [0.6, 1.0, 1.4, 1.8, 2.5],
			"niveis": [
				"+0.6m raio de visão e detecção ampliada de POIs.",
				"+1.0m visão e +1 PER.",
				"+1.4m visão; identifica armadilhas a 3m.",
				"+1.8m visão e +2 PER.",
				"+2.5m visão; enxerga silhuetas mesmo com tocha fraca.",
			],
		},
		{
			"id": "atirador_fresta",
			"nome": "Atirador de Fresta",
			"resumo": "Disparos de alta precisão e dano à distância.",
			"bonus_tipo": "dano_base",
			"valores": [0.08, 0.14, 0.20, 0.28, 0.38],
			"niveis": [
				"+8% dano em disparos e +5% precisão geral.",
				"+14% dano e +1 PER.",
				"+20% dano; Tiro Certeiro custa -4 Estamina.",
				"+28% dano e +2 AGI.",
				"+38% dano e perfuração em partes protegidas.",
			],
		},
		{
			"id": "armadilheiro",
			"nome": "Armadilheiro",
			"resumo": "Desarma armadilhas com segurança e aproveita sucata.",
			"bonus_tipo": "armadilhas",
			"valores": [1, 2, 3, 4, 5],
			"niveis": [
				"Detecta armadilhas a +1m de distância.",
				"Desarmar armadilhas recupera +2 Giz ou peças.",
				"Detecta armadilhas mesmo no escuro.",
				"Imune a disparar armadilhas já reveladas.",
				"Mestre de armadilhas: protege toda a party contra disparos acidentais.",
			],
		},
		{
			"id": "sobrevivente_fera",
			"nome": "Sobrevivente da Fera",
			"resumo": "Domínio de caça, fogueira e resistência à fome.",
			"bonus_tipo": "sobrevivencia",
			"valores": [0.10, 0.16, 0.22, 0.28, 0.35],
			"niveis": [
				"-10% dreno de Fome em exploração.",
				"-16% dreno de Fome e +15% duração da fogueira.",
				"-22% dreno de Fome e +1 VIT.",
				"-28% dreno de Fome e +50% resistência a Infecção.",
				"-35% dreno de Fome para toda a expedição.",
			],
		},
		{
			"id": "guia_tuneis",
			"nome": "Guia de Túneis",
			"resumo": "Navegação segura e identificação rápida de mapas falsos.",
			"bonus_tipo": "cartografia",
			"valores": [1, 2, 3, 4, 5],
			"niveis": [
				"Aumenta alcance de detecção de contradições em Mapas de Cadáver.",
				"+5 Giz inicial por expedição.",
				"Reduz risco de emboscada no sono em 10%.",
				"Identifica mapas de Tipo C antes de drenar Sanidade.",
				"Reduz custo de Cansaço de marcha da party em 20%.",
			],
		},
	],
	"sacerdote": [
		{
			"id": "chama_purificadora",
			"nome": "Chama Purificadora",
			"resumo": "Fortalece a fé contra a corrupção e restaura mais Sanidade.",
			"bonus_tipo": "cura_sanidade",
			"valores": [4.0, 8.0, 12.0, 16.0, 22.0],
			"niveis": [
				"+4 Sanidade extra em Preces de grupo.",
				"+8 Sanidade extra e -15% ganho de Corrupção Oculta.",
				"+12 Sanidade extra e +1 INT.",
				"+16 Sanidade extra e -25% ganho de Corrupção Oculta.",
				"+22 Sanidade extra; purifica o medo da party inteira.",
			],
		},
		{
			"id": "mao_estancadora",
			"nome": "Mão Estancadora",
			"resumo": "Especialista em estancar sangramentos e curar ferimentos do grupo.",
			"bonus_tipo": "cura_hp",
			"valores": [6.0, 10.0, 15.0, 22.0, 30.0],
			"niveis": [
				"Prece de Clareza também cura +6 HP ao grupo.",
				"Prece cura +10 HP e estanca Sangramento de todos os aliados.",
				"Prece cura +15 HP e custa -4 Estamina.",
				"Prece cura +22 HP e estabiliza trauma de mutilação.",
				"Prece cura +30 HP e remove Sangramento + Infecção do grupo.",
			],
		},
		{
			"id": "bastiao_fe",
			"nome": "Bastião da Fé",
			"resumo": "Escudo espiritual que desacelera a perda de Sanidade da equipe.",
			"bonus_tipo": "protecao_sanidade",
			"valores": [0.12, 0.18, 0.25, 0.32, 0.40],
			"niveis": [
				"-12% perda de Sanidade no escuro para a party.",
				"-18% perda de Sanidade no escuro e +1 VIT.",
				"-25% perda de Sanidade em combate.",
				"-32% perda de Sanidade e reduz efeitos de Abalado/Delírio.",
				"-40% perda de Sanidade; aura constante de serenidade.",
			],
		},
		{
			"id": "confessor_abismo",
			"nome": "Confessor do Abismo",
			"resumo": "Amplia o poder ofensivo sagrado ou profano das preces.",
			"bonus_tipo": "dano_base",
			"valores": [0.08, 0.14, 0.22, 0.30, 0.40],
			"niveis": [
				"+8% dano com armas abençoadas e preces ofensivas.",
				"+14% dano e +1 INT.",
				"+22% dano contra inimigos amaldiçoados ou chefes.",
				"+30% dano e +2 INT.",
				"+40% dano e drena vigor inimigo ao atacar.",
			],
		},
		{
			"id": "luz_compartilhada",
			"nome": "Luz Compartilhada",
			"resumo": "Prolonga a chama da tocha e fortalece o descanso em grupo.",
			"bonus_tipo": "tocha_descanso",
			"valores": [0.10, 0.18, 0.25, 0.32, 0.40],
			"niveis": [
				"-10% consumo da Tocha durante exploração.",
				"-18% consumo da Tocha e +4 Sanidade no descanso.",
				"-25% consumo da Tocha e +1m de luz em fogueiras.",
				"-32% consumo da Tocha e +8 Sanidade no descanso.",
				"-40% consumo da Tocha e proteção espiritual no sono.",
			],
		},
	],
}


static func trilhas_da_classe(classe_id: String) -> Array:
	return TRILHAS.get(classe_id, [])


static func dados_trilha(classe_id: String, trilha_id: String) -> Dictionary:
	for t in trilhas_da_classe(classe_id):
		if String(t.get("id", "")) == trilha_id:
			return t
	return {}


static func nome_trilha(classe_id: String, trilha_id: String) -> String:
	var d := dados_trilha(classe_id, trilha_id)
	return String(d.get("nome", "Nenhum"))


static func valor_bonus(classe_id: String, trilha_id: String, nivel: int, tipo_esperado: String) -> float:
	if trilha_id == "" or nivel <= 0:
		return 0.0
	var d := dados_trilha(classe_id, trilha_id)
	if d.is_empty() or String(d.get("bonus_tipo", "")) != tipo_esperado:
		return 0.0
	var vals: Array = d.get("valores", [])
	if vals.is_empty():
		return 0.0
	var idx := clampi(nivel - 1, 0, vals.size() - 1)
	return float(vals[idx])


static func custo_selar_nivel_1() -> int:
	return CUSTO_SELAR_NV1


static func custo_evolucao(proximo_nivel: int) -> Dictionary:
	return CUSTOS_EVOLUCAO.get(proximo_nivel, {"ouro": 9999, "essencias": 5})


static func texto_nivel(classe_id: String, trilha_id: String, nivel_slot: int, nivel_atual: int) -> String:
	var d := dados_trilha(classe_id, trilha_id)
	if d.is_empty():
		return "???"
	var lista: Array = d.get("niveis", [])
	var idx := nivel_slot - 1
	if idx < 0 or idx >= lista.size():
		return "???"
	# Nível 1 é sempre visível; Níveis 2-5 ficam ocultos (???) até alcançados.
	if nivel_slot == 1 or nivel_slot <= nivel_atual:
		return String(lista[idx])
	var custo := custo_evolucao(nivel_slot)
	return "??? (Requer %d Ouro e %d Essência(s) no Santuário)" % [int(custo["ouro"]), int(custo["essencias"])]

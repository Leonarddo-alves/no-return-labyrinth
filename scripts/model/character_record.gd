class_name CharacterRecord
extends RefCounted
## Dados PERMANENTES de um personagem (protagonista ou NPC contratado).
## Sobrevive entre expedições e alimenta o Cemitério/SaveManager.

var id: String = ""
var nome: String = ""
var eh_protagonista: bool = false
var classe_id: String = "guerreiro"
var classe_base: String = "Guerreiro"
var raca_id: String = "humano"
var raca_nome: String = "Humano"

# Atributos base permanentes
var forca: int = 6
var vitalidade: int = 7
var agilidade: int = 5
var inteligencia: int = 3
var percepcao: int = 4

# Progressão permanente: Nível/XP + Caminho do Ancião + Essências (5 slots fixos)
var nivel: int = 1
var xp: int = 0
var pontos_atributo: int = 0
var bestiario_abatidos: Dictionary = {}

var elder_path_id: String = ""
var elder_path_nivel: int = 0

var essencias: Array = [null, null, null, null, null]
var essencias_conhecidas: Dictionary = {}
var bonus_alcance_essencia: int = 0
var bonus_alcance_bosses: Dictionary = {}

# Consequências permanentes: amputações, corrupção oculta, cicatrizes, paladar e histórico
var membros_intactos: Dictionary = {
	"braco_esq": true,
	"braco_dir": true,
	"perna_esq": true,
	"perna_dir": true,
}

var corrupcao_fe: int = 0
var estagio_corrupcao: int = 0
var cargo_igreja: String = "Clérigo Reconhecido"
var prestigio_igreja: int = 100

var cicatrizes: Array[String] = []
var cicatrizes_membros: Dictionary = {}
var historico: Array[String] = []
var reputacao: int = 0
var dias_sobrevividos: int = 0

var paladar_gostos: Array[String] = []
var paladar_nojos: Array[String] = []
var paladar_gosto_pessoal: String = ""
var paladar_nojo_pessoal: String = ""
var tolerancia_carne_monstro: float = 1.0

var equipamentos_persistentes: Dictionary = {}
var mochila_persistente: Array = []
var saque_obtido: Array = []
var ouro_pessoal: int = 80

# Estado vital permanente (Permadeath)
var vivo: bool = true
var causa_morte: String = ""
var local_morte: String = ""
var dia_morte: int = 0

const NOMES_NPC := {
	"guerreiro": ["Aldric", "Bram", "Garrick", "Rowan", "Torin"],
	"ladino": ["Vex", "Sera", "Kael", "Nyx", "Corvo"],
	"patrulheiro": ["Lyra", "Fenn", "Orin", "Sable", "Ronan"],
	"sacerdote": ["Irmão Davin", "Irmã Maelis", "Cedric", "Frei Lucan", "Talia"],
}


static func criar(p_classe_id: String, p_nome := "", p_protagonista := false, rng_ref: RandomNumberGenerator = null, p_raca_id := "humano") -> CharacterRecord:
	var rec := CharacterRecord.new()
	var rng := rng_ref
	if rng == null:
		rng = RandomNumberGenerator.new()
		rng.randomize()
	var dados := GameDB.classe(p_classe_id)
	var dados_raca := GameDB.raca(p_raca_id if GameDB.raca_ativa(p_raca_id) else GameDB.raca_padrao())
	rec.classe_id = String(dados.get("id", "guerreiro"))
	rec.classe_base = String(dados.get("nome", "Guerreiro"))
	rec.raca_id = String(dados_raca.get("id", "humano"))
	rec.raca_nome = String(dados_raca.get("nome", "Humano"))
	rec.eh_protagonista = p_protagonista
	if p_nome != "":
		rec.nome = p_nome
	elif p_protagonista:
		rec.nome = rec.classe_base
	else:
		var pool: Array = NOMES_NPC.get(rec.classe_id, ["Aventureiro"])
		rec.nome = String(pool[rng.randi_range(0, pool.size() - 1)])
	rec.id = "%s_%d" % [rec.classe_id, rng.randi_range(10000, 99999)]
	var br: Dictionary = dados_raca.get("bonus", {})
	rec.forca = maxi(1, int(dados.get("for", 5)) + int(br.get("FOR", 0)))
	rec.vitalidade = maxi(1, int(dados.get("vit", 5)) + int(br.get("VIT", 0)))
	rec.agilidade = maxi(1, int(dados.get("agi", 5)) + int(br.get("AGI", 0)))
	rec.inteligencia = maxi(1, int(dados.get("int", 5)) + int(br.get("INT", 0)))
	rec.percepcao = maxi(1, int(dados.get("per", 5)) + int(br.get("PER", 0)))
	rec.essencias = []
	for _i in Consts.ESSENCIAS_SLOTS:
		rec.essencias.append(null)
	var pal := FoodDB.sortear_paladar(rec.classe_id, rng)
	rec.paladar_gostos = pal.get("gostos", [])
	rec.paladar_nojos = pal.get("nojos", [])
	rec.paladar_gosto_pessoal = String(pal.get("gosto_pessoal", ""))
	rec.paladar_nojo_pessoal = String(pal.get("nojo_pessoal", ""))
	rec.tolerancia_carne_monstro = float(pal.get("tolerancia_monstro", 1.0))
	if rec.raca_id == "barbaro":
		rec.tolerancia_carne_monstro *= 0.65
		rec.paladar_nojos.erase("crua")
	rec.ouro_pessoal = 0 if p_protagonista else rng.randi_range(75, 130)
	return rec


func to_dict() -> Dictionary:
	return {
		"id": id,
		"nome": nome,
		"eh_protagonista": eh_protagonista,
		"classe_id": classe_id,
		"classe_base": classe_base,
		"raca_id": raca_id,
		"raca_nome": raca_nome,
		"forca": forca,
		"vitalidade": vitalidade,
		"agilidade": agilidade,
		"inteligencia": inteligencia,
		"percepcao": percepcao,
		"nivel": nivel,
		"xp": xp,
		"pontos_atributo": pontos_atributo,
		"bestiario_abatidos": bestiario_abatidos.duplicate(true),
		"elder_path_id": elder_path_id,
		"elder_path_nivel": elder_path_nivel,
		"essencias": essencias.duplicate(true),
		"essencias_conhecidas": essencias_conhecidas.duplicate(true),
		"bonus_alcance_essencia": bonus_alcance_essencia,
		"bonus_alcance_bosses": bonus_alcance_bosses.duplicate(true),
		"membros_intactos": membros_intactos.duplicate(true),
		"corrupcao_fe": corrupcao_fe,
		"estagio_corrupcao": estagio_corrupcao,
		"cargo_igreja": cargo_igreja,
		"prestigio_igreja": prestigio_igreja,
		"cicatrizes": cicatrizes.duplicate(),
		"cicatrizes_membros": cicatrizes_membros.duplicate(true),
		"historico": historico.duplicate(),
		"reputacao": reputacao,
		"dias_sobrevividos": dias_sobrevividos,
		"paladar_gostos": paladar_gostos.duplicate(),
		"paladar_nojos": paladar_nojos.duplicate(),
		"paladar_gosto_pessoal": paladar_gosto_pessoal,
		"paladar_nojo_pessoal": paladar_nojo_pessoal,
		"tolerancia_carne_monstro": tolerancia_carne_monstro,
		"equipamentos_persistentes": equipamentos_persistentes.duplicate(true),
		"mochila_persistente": mochila_persistente.duplicate(true),
		"saque_obtido": saque_obtido.duplicate(true),
		"ouro_pessoal": ouro_pessoal,
		"vivo": vivo,
		"causa_morte": causa_morte,
		"local_morte": local_morte,
		"dia_morte": dia_morte,
	}


static func from_dict(d: Dictionary) -> CharacterRecord:
	var rec := CharacterRecord.new()
	rec.id = String(d.get("id", ""))
	rec.nome = String(d.get("nome", "Aventureiro"))
	rec.eh_protagonista = bool(d.get("eh_protagonista", false))
	rec.classe_id = String(d.get("classe_id", "guerreiro"))
	rec.classe_base = String(d.get("classe_base", GameDB.classe(rec.classe_id).get("nome", "Guerreiro")))
	rec.raca_id = String(d.get("raca_id", "humano"))
	rec.raca_nome = String(d.get("raca_nome", GameDB.raca(rec.raca_id).get("nome", "Humano")))
	rec.forca = int(d.get("forca", 5))
	rec.vitalidade = int(d.get("vitalidade", 5))
	rec.agilidade = int(d.get("agilidade", 5))
	rec.inteligencia = int(d.get("inteligencia", 5))
	rec.percepcao = int(d.get("percepcao", 5))
	rec.nivel = int(d.get("nivel", 1))
	rec.xp = int(d.get("xp", 0))
	rec.pontos_atributo = int(d.get("pontos_atributo", 0))
	rec.bestiario_abatidos = Dictionary(d.get("bestiario_abatidos", {})).duplicate(true)
	rec.elder_path_id = String(d.get("elder_path_id", ""))
	rec.elder_path_nivel = clampi(int(d.get("elder_path_nivel", 0)), 0, ElderPathDB.MAX_NIVEL)
	rec.essencias = Array(d.get("essencias", [])).duplicate(true)
	while rec.essencias.size() < Consts.ESSENCIAS_SLOTS:
		rec.essencias.append(null)
	rec.essencias_conhecidas = Dictionary(d.get("essencias_conhecidas", {})).duplicate(true)
	rec.bonus_alcance_essencia = int(d.get("bonus_alcance_essencia", 0))
	rec.bonus_alcance_bosses = Dictionary(d.get("bonus_alcance_bosses", {})).duplicate(true)
	var mem: Dictionary = d.get("membros_intactos", {})
	for k in ["braco_esq", "braco_dir", "perna_esq", "perna_dir"]:
		rec.membros_intactos[k] = bool(mem.get(k, true))
	rec.corrupcao_fe = int(d.get("corrupcao_fe", 0))
	rec.estagio_corrupcao = int(d.get("estagio_corrupcao", 0))
	rec.cargo_igreja = String(d.get("cargo_igreja", "Clérigo Reconhecido"))
	rec.prestigio_igreja = int(d.get("prestigio_igreja", 100))
	rec.cicatrizes = []
	for c in d.get("cicatrizes", []):
		rec.cicatrizes.append(String(c))
	rec.cicatrizes_membros = Dictionary(d.get("cicatrizes_membros", {})).duplicate(true)
	rec.historico = []
	for h in d.get("historico", []):
		rec.historico.append(String(h))
	rec.reputacao = int(d.get("reputacao", 0))
	rec.dias_sobrevividos = int(d.get("dias_sobrevividos", 0))
	rec.paladar_gostos = []
	for g in d.get("paladar_gostos", []):
		rec.paladar_gostos.append(String(g))
	rec.paladar_nojos = []
	for n in d.get("paladar_nojos", []):
		rec.paladar_nojos.append(String(n))
	rec.paladar_gosto_pessoal = String(d.get("paladar_gosto_pessoal", ""))
	rec.paladar_nojo_pessoal = String(d.get("paladar_nojo_pessoal", ""))
	rec.tolerancia_carne_monstro = float(d.get("tolerancia_carne_monstro", 1.0))
	rec.equipamentos_persistentes = Dictionary(d.get("equipamentos_persistentes", {})).duplicate(true)
	rec.mochila_persistente = Array(d.get("mochila_persistente", [])).duplicate(true)
	rec.saque_obtido = Array(d.get("saque_obtido", [])).duplicate(true)
	rec.ouro_pessoal = int(d.get("ouro_pessoal", 0 if rec.eh_protagonista else 85))
	rec.vivo = bool(d.get("vivo", true))
	rec.causa_morte = String(d.get("causa_morte", ""))
	rec.local_morte = String(d.get("local_morte", ""))
	rec.dia_morte = int(d.get("dia_morte", 0))
	return rec

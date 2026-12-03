class_name I18nData
extends RefCounted
## Dicionário de entidades do mundo: Dificuldades, Raças, Classes, Itens, Comidas, Essências, Inimigos e Partes.
## Formato: "Chave PT-BR": [en, es, fr, de, ja, zh_CN, ru]

const ENTRIES := {
	# --- Dificuldades ---
	"Chama Eterna": [
		"Eternal Flame", "Llama Eterna", "Flamme Éternelle", "Ewige Flamme", "永遠の炎", "永恒之焰", "Вечное пламя",
	],
	"Peregrino": [
		"Pilgrim", "Peregrino", "Pèlerin", "Pilger", "巡礼者", "朝圣者", "Пилигрим",
	],
	"Sem Retorno": [
		"No Return", "Sin Retorno", "Sans Retour", "Kein Zurück", "帰還不能", "无归之途", "Без возврата",
	],
	"Abismo Faminto": [
		"Hungry Abyss", "Abismo Hambriento", "Abîme Affamé", "Hungriger Abgrund", "飢えた深淵", "饥饿深渊", "Голодная бездна",
	],
	"Morte Negra": [
		"Black Death", "Muerte Negra", "Mort Noire", "Schwarzer Tod", "黒き死", "黑死之劫", "Чёрная смерть",
	],
	"Dreno de sobrevivência 0.7x": [
		"Survival drain 0.7x", "Drenaje de supervivencia 0.7x", "Drain de survie 0.7x", "Überlebensverbrauch 0.7x", "サバイバル消費 0.7x", "生存消耗 0.7x", "Расход выживания 0.7x",
	],
	"Dreno de sobrevivência 1.0x": [
		"Survival drain 1.0x", "Drenaje de supervivencia 1.0x", "Drain de survie 1.0x", "Überlebensverbrauch 1.0x", "サバイバル消費 1.0x", "生存消耗 1.0x", "Расход выживания 1.0x",
	],
	"Dreno de sobrevivência 1.2x": [
		"Survival drain 1.2x", "Drenaje de supervivencia 1.2x", "Drain de survie 1.2x", "Überlebensverbrauch 1.2x", "サバイバル消費 1.2x", "生存消耗 1.2x", "Расход выживания 1.2x",
	],
	"Dreno de sobrevivência 1.35x": [
		"Survival drain 1.35x", "Drenaje de supervivencia 1.35x", "Drain de survie 1.35x", "Überlebensverbrauch 1.35x", "サバイバル消費 1.35x", "生存消耗 1.35x", "Расход выживания 1.35x",
	],
	"Dreno 1.5x · desmaio a partir de 90% de cansaço": [
		"1.5x drain · collapse at 90% fatigue", "Drenaje 1.5x · desmayo al 90% de cansancio", "Drain 1.5x · évanouissement à 90% de fatigue",
		"1.5x Verbrauch · Ohnmacht ab 90% Erschöpfung", "消費1.5倍 · 疲労90%で気絶", "1.5倍消耗 · 疲劳90%即昏厥", "Расход 1.5x · обморок при 90% усталости",
	],

	# --- Raças ---
	"Humano": [
		"Human", "Humano", "Humain", "Mensch", "人間", "人类", "Человек",
	],
	"Bárbaro": [
		"Barbarian", "Bárbaro", "Barbare", "Barbar", "バーバリアン", "野蛮人", "Варвар",
	],
	"Elfo das Cinzas": [
		"Ash Elf", "Elfo de las Cenizas", "Elfe des Cendres", "Asche-Elf", "灰エルフ", "灰烬精灵", "Пепельный эльф",
	],
	"Anão": [
		"Dwarf", "Enano", "Nain", "Zwerg", "ドワーフ", "矮人", "Дворф",
	],
	"+15% XP e -15% perda de Sanidade.": [
		"+15% XP and -15% Sanity loss.", "+15% EXP y -15% pérdida de Cordura.", "+15% XP et -15% perte de Santé mentale.",
		"+15% EP und -15% Verstandsverlust.", "経験値+15%、正気度減少-15%。", "经验+15%，理智损失-15%。", "+15% опыта и -15% потери рассудка.",
	],
	"+25 kg na mochila e menor penalidade por ferimento nas pernas e carne crua.": [
		"+25 kg carry weight and reduced penalties from leg injuries and raw meat.",
		"+25 kg de mochila y menor penalización por heridas en piernas y carne cruda.",
		"+25 kg de sac et pénalités réduites pour blessures aux jambes et viande crue.",
		"+25 kg Tragkraft und geringere Strafen bei Beinverletzungen und rohem Fleisch.",
		"所持重量+25kg、脚部負傷・生肉のペナルティ軽減。",
		"背包负重+25kg，减轻腿伤与生肉惩罚。",
		"+25 кг к грузу и меньший штраф от травм ног и сырого мяса.",
	],
	"Mantém visão mínima mesmo com Tocha a 0% e +10% crítico/esquiva.": [
		"Keeps minimal vision even at 0% Torch and +10% crit/dodge.",
		"Mantiene visión mínima incluso con Antorcha al 0% y +10% crítico/esquiva.",
		"Conserve une vision minimale même à 0% Torche et +10% crit/esquive.",
		"Behält Mindestsicht selbst bei 0% Fackel und +10% Krit/Ausweichen.",
		"松明0%でも最低視界を維持、会心・回避+10%。",
		"火把为0%时仍保留基础视野，暴击与闪避+10%。",
		"Сохраняет минимальный обзор при 0% факела и +10% крит/уклонение.",
	],
	"+20% resistência a mutilação/sangramento, bônus em armadilhas e fogueira.": [
		"+20% maim/bleed resistance, plus trap and campfire bonuses.",
		"+20% resistencia a mutilación/sangrado, bonos en trampas y hoguera.",
		"+20% résistance mutilation/saignement, bonus pièges et feu de camp.",
		"+20% Resistenz gegen Verstümmelung/Blutung, Fallen- & Feuerboni.",
		"部位欠損・出血耐性+20%、罠と焚き火ボーナス。",
		"断肢/流血抗性+20%，陷阱与篝火加成。",
		"+20% к стойкости от увечий/кровотечения, бонус к ловушкам и костру.",
	],

	# --- Classes & Papéis ---
	"Guerreiro": [
		"Warrior", "Guerrero", "Guerrier", "Krieger", "戦士", "战士", "Воин",
	],
	"Ladino": [
		"Rogue", "Pícaro", "Voleur", "Schurke", "盗賊", "盗贼", "Разбойник",
	],
	"Patrulheiro": [
		"Ranger", "Explorador", "Rôdeur", "Waldläufer", "レンジャー", "游侠", "Следопыт",
	],
	"Sacerdote": [
		"Priest", "Sacerdote", "Prêtre", "Priester", "司祭", "牧师", "Жрец",
	],
	"Tanque": [
		"Tank", "Tanque", "Tank", "Tank", "タンク", "坦克", "Танк",
	],
	"Utilidade": [
		"Utility", "Utilidad", "Utilitaire", "Support/Späher", "ユーティリティ", "辅助/侦察", "Поддержка/Разведка",
	],
	"Suporte": [
		"Support", "Soporte", "Soutien", "Unterstützung", "サポート", "治疗辅助", "Поддержка",
	],
	"Defesa alta, escudo e proteção de aliados na linha de frente.": [
		"High defense, shield mastery, and frontline ally protection.",
		"Alta defensa, escudo y protección de aliados en primera línea.",
		"Haute défense, bouclier et protection des alliés en première ligne.",
		"Hohe Verteidigung, Schild und Schutz für Verbündete an der Front.",
		"高防御と盾で味方を守る前衛。",
		"高防御、持盾并在前线保护同伴。",
		"Высокая защита, щит и прикрытие союзников на передовой.",
	],
	"Alto dano físico, críticos letais e precisão na mira por membros.": [
		"High physical damage, lethal crits, and precise limb targeting.",
		"Alto daño físico, críticos letales y precisión al apuntar miembros.",
		"Dégâts physiques élevés, critiques mortels et visée précise des membres.",
		"Hoher physischer Schaden, tödliche Krits und präzises Zielen auf Gliedmaßen.",
		"高い物理火力・致死クリティカル・精密な部位狙い。",
		"高物理伤害、致命暴击与精准部位瞄准。",
		"Высокий физ. урон, смертельные криты и точное прицеливание по конечностям.",
	],
	"Combate à distância, detecção de armadilhas e cartografia de POIs.": [
		"Ranged combat, trap detection, and POI cartography.",
		"Combate a distancia, detección de trampas y cartografía.",
		"Combat à distance, détection de pièges et cartographie.",
		"Fernkampf, Fallenerkennung und Kartografie.",
		"遠距離戦・罠探知・重要地点の地図記録。",
		"远程作战、陷阱侦测与兴趣点测绘。",
		"Дальний бой, обнаружение ловушек и картография.",
	],
	"Estabilização de sangramentos e recuperação de sanidade do grupo.": [
		"Bleeding stabilization and party sanity restoration.",
		"Estabilización de sangrados y recuperación de cordura grupal.",
		"Stabilisation des saignements et soin de la santé mentale du groupe.",
		"Blutungsstabilisierung und Verstandesheilung für die Gruppe.",
		"出血の止血とパーティ正気度の回復。",
		"稳定流血伤势并恢复小队理智。",
		"Остановка кровотечений и восстановление рассудка отряда.",
	],

	# --- Slots & Raridades ---
	"Elmo": [
		"Helm", "Yelmo", "Heaume", "Helm", "兜", "头盔", "Шлем",
	],
	"Colar": [
		"Amulet", "Collar", "Collier", "Amulett", "首飾り", "项链", "Амулет",
	],
	"Armadura": [
		"Armor", "Armadura", "Armure", "Rüstung", "鎧", "护甲", "Броня",
	],
	"Mão Principal": [
		"Main Hand", "Mano principal", "Main principale", "Haupthand", "メインハンド", "主手", "Правая рука",
	],
	"Mão Secundária": [
		"Off Hand", "Mano secundaria", "Main secondaire", "Nebenhand", "オフハンド", "副手", "Левая рука",
	],
	"Anel": [
		"Ring", "Anillo", "Anneau", "Ring", "指輪", "戒指", "Кольцо",
	],
	"Comum": [
		"Common", "Común", "Commun", "Gewöhnlich", "コモン", "普通", "Обычный",
	],
	"Incomum": [
		"Uncommon", "Poco común", "Peu commun", "Ungewöhnlich", "アンコモン", "优秀", "Необычный",
	],
	"Raro": [
		"Rare", "Raro", "Rare", "Selten", "レア", "稀有", "Редкий",
	],
	"Nomeado": [
		"Named", "Único", "Nommé", "Benannt", "ネームド", "传世", "Именной",
	],

	# --- Equipamentos & Itens ---
	"Tocha": [
		"Torch", "Antorcha", "Torche", "Fackel", "松明", "火把", "Факел",
	],
	"Machado de Batalha": [
		"Battle Axe", "Hacha de batalla", "Hache de guerre", "Streitaxt", "バトルアックス", "战斧", "Боевой топор",
	],
	"Espada Longa": [
		"Longsword", "Espada larga", "Épée longue", "Langschwert", "ロングソード", "长剑", "Длинный меч",
	],
	"Adaga Curta": [
		"Short Dagger", "Daga corta", "Dague courte", "Kurzdolch", "ショートダガー", "短匕首", "Короткий кинжал",
	],
	"Faca de Caça": [
		"Hunting Knife", "Cuchillo de caza", "Couteau de chasse", "Jagdmesser", "狩猟ナイフ", "猎刀", "Охотничий нож",
	],
	"Maça Sagrada": [
		"Sacred Mace", "Maza sagrada", "Masse sacrée", "Heiliger Streitkolben", "聖なるメイス", "圣锤", "Священная булава",
	],
	"Cajado Curto": [
		"Short Staff", "Bastón corto", "Bâton court", "Kurzstab", "ショートスタッフ", "短法杖", "Короткий посох",
	],
	"Arco Curto": [
		"Shortbow", "Arco corto", "Arc court", "Kurzbogen", "ショートボウ", "短弓", "Короткий лук",
	],
	"Escudo de Madeira": [
		"Wooden Shield", "Escudo de madera", "Bouclier en bois", "Holzschild", "木の盾", "木盾", "Деревянный щит",
	],
	"Armadura de Couro": [
		"Leather Armor", "Armadura de cuero", "Armure de cuir", "Lederrüstung", "革の鎧", "皮甲", "Кожаная броня",
	],
	"Manto Simples": [
		"Simple Cloak", "Manto simple", "Manteau simple", "Einfacher Umhang", "質素なマント", "朴素斗篷", "Простой плащ",
	],
	"Capuz de Couro": [
		"Leather Hood", "Capucha de cuero", "Capuche en cuir", "Lederkapuze", "革のフード", "皮兜帽", "Кожаный капюшон",
	],
	"Elmo de Ferro Batido": [
		"Wrought Iron Helm", "Yelmo de hierro forjado", "Heaume en fer forgé", "Schmiedeeiserner Helm", "鍛鉄の兜", "锻铁头盔", "Кованый железный шлем",
	],
	"Adaga Enferrujada": [
		"Rusted Dagger", "Daga oxidada", "Dague rouillée", "Rostiger Dolch", "錆びた短剣", "生锈匕首", "Ржавый кинжал",
	],
	"Espada Curta Lascada": [
		"Chipped Shortsword", "Espada corta mellada", "Épée courte ébréchée", "Schartiges Kurzschwert", "欠けた短剣", "缺口短剑", "Щербатый короткий меч",
	],
	"Arco Curto Gasto": [
		"Worn Shortbow", "Arco corto gastado", "Arc court usé", "Abgenutzter Kurzbogen", "古びた短弓", "破旧短弓", "Изношенный короткий лук",
	],
	"Adaga Leve": [
		"Light Dagger", "Daga ligera", "Dague légère", "Leichter Dolch", "軽量ダガー", "轻型匕首", "Лёгкий кинжал",
	],
	"Armadura de Couro Remendado": [
		"Patched Leather Armor", "Armadura de cuero remendada", "Armure de cuir rapiécée", "Geflickte Lederrüstung", "継ぎ接ぎの革鎧", "补丁皮甲", "Латаная кожаная броня",
	],
	"Cajado de Osso": [
		"Bone Staff", "Bastón de hueso", "Bâton d'os", "Knochenstab", "骨の杖", "骨杖", "Костяной посох",
	],
	"Amuleto Tosco": [
		"Crude Amulet", "Amuleto tosco", "Amulette grossière", "Grobes Amulett", "粗雑な護符", "粗糙护符", "Грубый амулет",
	],
	"Clava Pesada": [
		"Heavy Club", "Garrote pesado", "Massue lourde", "Schwere Keule", "重い棍棒", "重木棒", "Тяжёлая дубина",
	],
	"Escudo de Ferro Amassado": [
		"Dented Iron Shield", "Escudo de hierro abollado", "Bouclier en fer cabossé", "Verbeulter Eisenschild", "凹んだ鉄盾", "凹陷铁盾", "Мятый железный щит",
	],
	"Armadura Pesada Gasta": [
		"Worn Heavy Armor", "Armadura pesada gastada", "Armure lourde usée", "Abgenutzte Plattenrüstung", "傷んだ重鎧", "磨损重甲", "Изношенная тяжёлая броня",
	],
	"Presas do Cérbero": [
		"Cerberus Fangs", "Colmillos de Cerbero", "Crocs de Cerbère", "Zerberus-Reißzähne", "ケルベロスの牙", "地狱犬獠牙", "Клыки Цербера",
	],
	"Bandagem Limpa": [
		"Clean Bandage", "Venda limpia", "Bandage propre", "Sauberer Verband", "清潔な包帯", "洁净绷带", "Чистый бинт",
	],
	"Óleo de Tocha": [
		"Torch Oil", "Aceite de antorcha", "Huile de torche", "Fackelöl", "松明の油", "火把油", "Масло для факела",
	],
	"Tempero Caro": [
		"Fine Spices", "Especias finas", "Épices rares", "Edle Gewürze", "高級香辛料", "珍贵香料", "Дорогие специи",
	],
	"Pedra Mágica Pequena": [
		"Small Magic Stone", "Piedra mágica pequeña", "Petite pierre magique", "Kleiner Magiestein", "小さな魔石", "小型魔石", "Малый магический камень",
	],
	"Pedra Mágica": [
		"Magic Stone", "Piedra mágica", "Pierre magique", "Magiestein", "魔石", "魔石", "Магический камень",
	],
	"Pedra Mágica Média": [
		"Medium Magic Stone", "Piedra mágica mediana", "Pierre magique moyenne", "Mittlerer Magiestein", "中魔石", "中型魔石", "Средний магический камень",
	],
	"Pedra Mágica Grande": [
		"Large Magic Stone", "Piedra mágica grande", "Grande pierre magique", "Großer Magiestein", "大魔石", "大型魔石", "Большой магический камень",
	],
	"Frasco de Essência": [
		"Essence Vial", "Frasco de esencia", "Fiole d'essence", "Essenzphiole", "エッセンス瓶", "精粹瓶", "Сосуд для эссенции",
	],
	"Essência Engarrafada": [
		"Bottled Essence", "Esencia embotellada", "Essence en fiole", "Abgefüllte Essenz", "瓶詰めエッセンス", "瓶装精粹", "Эссенция в сосуде",
	],
	"Item Não-Identificado": [
		"Unidentified Item", "Objeto sin identificar", "Objet non identifié", "Unidentifizierter Gegenstand", "未鑑定アイテム", "未鉴定物品", "Неопознанный предмет",
	],
	"Mapa Rabiscado de Explorador": [
		"Explorer's Sketched Map", "Mapa garabateado de explorador", "Carte griffonnée d'explorateur", "Gekritzelte Entdeckerkarte", "探検家の落書き地図", "探险家草图", "Потрёпанная карта исследователя",
	],
	"Coleira de Ferro do Cérbero": [
		"Cerberus Iron Collar", "Collar de hierro de Cerbero", "Collier de fer de Cerbère", "Eisenhalsband des Zerberus", "ケルベロスの鉄首輪", "地狱犬铁项圈", "Железный ошейник Цербера",
	],
	"Presa Tríplice de Kael": [
		"Kael's Triple Fang", "Colmillo triple de Kael", "Triple Croc de Kael", "Kaels Dreifachzahn", "カエルの三連牙", "凯尔的三重獠牙", "Тройной клык Каэля",
	],
	"Adaga Dentada de Snik": [
		"Snik's Jagged Dagger", "Daga dentada de Snik", "Dague dentelée de Snik", "Sniks gezackter Dolch", "スニックの鋸短剣", "斯尼克的锯齿匕首", "Зазубренный кинжал Сника",
	],
	"Cajado Totêmico de Grak": [
		"Grak's Totem Staff", "Bastón totémico de Grak", "Bâton totémique de Grak", "Graks Totemstab", "グラクのトーテム杖", "格拉克的图腾法杖", "Тотемный посох Грака",
	],

	# --- Comidas ---
	"Carne Seca Defumada": [
		"Smoked Jerky", "Carne seca ahumada", "Viande séchée fumée", "Geräuchertes Trockenfleisch", "燻製干し肉", "熏肉干", "Копчёная вяленина",
	],
	"Carne Fresca de Caça": [
		"Fresh Game Meat", "Carne fresca de caza", "Viande de gibier fraîche", "Frisches Wildfleisch", "新鮮な獣肉", "新鲜野味肉", "Свежая дичь",
	],
	"Ração Militar": [
		"Military Ration", "Ración militar", "Ration militaire", "Militärration", "携帯軍用食", "军用口粮", "Армейский паёк",
	],
	"Pão com Queijo e Frutas Secas": [
		"Bread, Cheese & Dried Fruit", "Pan con queso y frutos secos", "Pain, fromage et fruits secs", "Brot, Käse & Trockenobst", "パンとチーズと干し果物", "奶酪干果面包", "Хлеб с сыром и сухофруктами",
	],
	"Tiras de Caça e Castanhas": [
		"Game Strips & Chestnuts", "Tiras de caza y castañas", "Lanières de gibier et châtaignes", "Wildstreifen & Kastanien", "干し獣肉と栗", "野味肉干配栗子", "Вяленая дичь и каштаны",
	],
	"Pão de Mel e Ervas": [
		"Honey & Herb Bread", "Pan de miel y hierbas", "Pain au miel et aux herbes", "Honig-Kräuterbrot", "蜂蜜と薬草のパン", "蜂蜜草药面包", "Медовый хлеб с травами",
	],
	"Pão Consagrado e Frutas": [
		"Consecrated Bread & Fruit", "Pan consagrado y frutas", "Pain consacré et fruits", "Geweihtes Brot & Obst", "聖別パンと果実", "圣化面包配水果", "Освящённый хлеб с фруктами",
	],
	"Ração de Comida": [
		"Travel Ration", "Ración de viaje", "Ration de voyage", "Reiseration", "携行食料", "旅行口粮", "Дорожный паёк",
	],
	"Carne de Goblin": [
		"Goblin Meat", "Carne de goblin", "Viande de gobelin", "Goblinfleisch", "ゴブリン肉", "哥布林肉", "Мясо гоблина",
	],
	"Carne de Goblin Caçador": [
		"Goblin Hunter Meat", "Carne de goblin cazador", "Viande de gobelin chasseur", "Goblinjäger-Fleisch", "ゴブリン猟師の肉", "哥布林猎手肉", "Мясо гоблина-охотника",
	],
	"Carne de Hobgoblin": [
		"Hobgoblin Meat", "Carne de hobgoblin", "Viande de hobgobelin", "Hobgoblinfleisch", "ホブゴブリン肉", "大地精肉", "Мясо хобгоблина",
	],
	"Carne de Cérbero": [
		"Cerberus Meat", "Carne de Cerbero", "Viande de Cerbère", "Zerberusfleisch", "ケルベロス肉", "地狱犬肉", "Мясо Цербера",
	],
	"Cogumelo de Caverna": [
		"Cave Mushroom", "Hongo de cueva", "Champignon des cavernes", "Höhlenpilz", "洞窟キノコ", "洞窟蘑菇", "Пещерный гриб",
	],

	# --- Inimigos & Chefes ---
	"Goblin Comum": [
		"Common Goblin", "Goblin común", "Gobelin commun", "Gewöhnlicher Goblin", "コモンゴブリン", "普通哥布林", "Обычный гоблин",
	],
	"Goblin Batedor": [
		"Goblin Scout", "Goblin explorador", "Gobelin éclaireur", "Goblin-Späher", "ゴブリン斥候", "哥布林斥候", "Гоблин-разведчик",
	],
	"Goblin Arqueiro": [
		"Goblin Archer", "Goblin arquero", "Gobelin archer", "Goblin-Bogenschütze", "ゴブリン弓兵", "哥布林弓箭手", "Гоблин-лучник",
	],
	"Goblin Caçador": [
		"Goblin Hunter", "Goblin cazador", "Gobelin chasseur", "Goblin-Jäger", "ゴブリン猟師", "哥布林猎手", "Гоблин-охотник",
	],
	"Goblin Xamã": [
		"Goblin Shaman", "Goblin chamán", "Gobelin chaman", "Goblin-Schamane", "ゴブリン呪術師", "哥布林萨满", "Гоблин-шаман",
	],
	"Hobgoblin": [
		"Hobgoblin", "Hobgoblin", "Hobgobelin", "Hobgoblin", "ホブゴブリン", "大地精", "Хобгоблин",
	],
	"Cérbero": [
		"Cerberus", "Cerbero", "Cerbère", "Zerberus", "ケルベロス", "地狱犬", "Цербер",
	],
	"Lobo Cinzento": [
		"Gray Wolf", "Lobo gris", "Loup gris", "Grauwolf", "灰色オオカミ", "灰狼", "Серый волк",
	],
	"Javali de Espinhos": [
		"Thorn Boar", "Jabalí de espinas", "Sanglier épineux", "Dorneneber", "茨イノシシ", "棘刺野猪", "Шипастый вепрь",
	],
	"Ente Jovem": [
		"Young Ent", "Ent joven", "Jeune Ent", "Junger Ent", "若きトレント", "幼年树人", "Молодой энт",
	],
	"Predador Lunar": [
		"Lunar Predator", "Depredador lunar", "Prédateur lunaire", "Mondräuber", "月の捕食者", "月影掠食者", "Лунный хищник",
	],
	"Espectro do Bosque": [
		"Grove Wraith", "Espectro del bosque", "Spectre du bois", "Hain-Gespenst", "森の亡霊", "林间幽灵", "Лесной призрак",
	],
	"Caçador Sem Rosto": [
		"Faceless Hunter", "Cazador sin rostro", "Chasseur sans visage", "Gesichtsloser Jäger", "顔なき狩人", "无面猎手", "Безликий охотник",
	],
	"Wyvern Noturno": [
		"Night Wyvern", "Wyvern nocturno", "Wyverne nocturne", "Nacht-Wyvern", "ナイトワイバーン", "夜翼飞龙", "Ночной виверн",
	],

	# --- Partes Anatômicas ---
	"Cabeça": [
		"Head", "Cabeza", "Tête", "Kopf", "頭部", "头部", "Голова",
	],
	"Tronco": [
		"Torso", "Torso", "Torse", "Rumpf", "胴体", "躯干", "Торс",
	],
	"Pernas": [
		"Legs", "Piernas", "Jambes", "Beine", "脚部", "双腿", "Ноги",
	],
	"Braço Direito": [
		"Right Arm", "Brazo derecho", "Bras droit", "Rechter Arm", "右腕", "右臂", "Правая рука",
	],
	"Braço Esquerdo": [
		"Left Arm", "Brazo izquierdo", "Bras gauche", "Linker Arm", "左腕", "左臂", "Левая рука",
	],
	"Braço da Adaga": [
		"Dagger Arm", "Brazo de la daga", "Bras de la dague", "Dolcharm", "短剣の腕", "持匕手臂", "Рука с кинжалом",
	],
	"Braço do Arco": [
		"Bow Arm", "Brazo del arco", "Bras de l'arc", "Bogenarm", "弓の腕", "持弓手臂", "Рука с луком",
	],
	"Braço da Faca": [
		"Knife Arm", "Brazo del cuchillo", "Bras du couteau", "Messerarm", "ナイフの腕", "持刀手臂", "Рука с ножом",
	],
	"Mão das Armadilhas": [
		"Trap Hand", "Mano de trampas", "Main des pièges", "Fallenhand", "罠の手", "布陷之手", "Рука с ловушками",
	],
	"Braço do Cajado": [
		"Staff Arm", "Brazo del bastón", "Bras du bâton", "Stabarm", "杖の腕", "持杖手臂", "Рука с посохом",
	],
	"Braço da Clava": [
		"Club Arm", "Brazo del garrote", "Bras de la massue", "Keulenarm", "棍棒の腕", "持棒手臂", "Рука с дубиной",
	],
	"Braço do Escudo": [
		"Shield Arm", "Brazo del escudo", "Bras du bouclier", "Schildarm", "盾の腕", "持盾手臂", "Рука со щитом",
	],
	"Mandíbula": [
		"Jaws", "Mandíbula", "Mâchoire", "Kiefer", "顎", "下颌", "Челюсти",
	],
	"Patas": [
		"Paws", "Patas", "Pattes", "Pfoten", "足", "爪足", "Лапы",
	],
	"Presas": [
		"Tusks", "Colmillos", "Défenses", "Hauer", "牙", "獠牙", "Клыки",
	],
	"Couraça": [
		"Hide", "Coraza", "Carapace", "Panzer", "外皮", "硬甲", "Панцирь",
	],
	"Copa": [
		"Canopy", "Copa", "Cime", "Krone", "樹冠", "树冠", "Крона",
	],
	"Galhos": [
		"Branches", "Ramas", "Branches", "Äste", "枝", "树枝", "Ветви",
	],
	"Raízes": [
		"Roots", "Raíces", "Racines", "Wurzeln", "根", "树根", "Корни",
	],
	"Garras": [
		"Claws", "Garras", "Griffes", "Klauen", "爪", "利爪", "Когти",
	],
	"Máscara": [
		"Mask", "Máscara", "Masque", "Maske", "仮面", "面具", "Маска",
	],
	"Mãos Espectrais": [
		"Spectral Hands", "Manos espectrales", "Mains spectrales", "Geisterhände", "霊の手", "幽灵之手", "Призрачные руки",
	],
	"Vulto": [
		"Shadow Form", "Figura", "Silhouette", "Schattenleib", "影体", "暗影躯体", "Силуэт",
	],
	"Rastro": [
		"Trail", "Rastro", "Traînée", "Spur", "残像", "影迹", "Шлейф",
	],
	"Capuz": [
		"Hood", "Capucha", "Capuche", "Kapuze", "頭巾", "兜帽", "Капюшон",
	],
	"Asa Esquerda": [
		"Left Wing", "Ala izquierda", "Aile gauche", "Linker Flügel", "左翼", "左翼", "Левое крыло",
	],
	"Asa Direita": [
		"Right Wing", "Ala derecha", "Aile droite", "Rechter Flügel", "右翼", "右翼", "Правое крыло",
	],
	"Cauda Venenosa": [
		"Venomous Tail", "Cola venenosa", "Queue venimeuse", "Giftschwanz", "毒尾", "毒尾", "Ядовитый хвост",
	],
}

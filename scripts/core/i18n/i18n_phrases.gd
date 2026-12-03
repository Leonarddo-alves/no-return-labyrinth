class_name I18nPhrases
extends RefCounted
## Substituições ordenadas de frases e rótulos compostos dinâmicos (do mais longo ao mais curto).
## Formato: [pt_BR, [en, es, fr, de, ja, zh_CN, ru]]

const PHRASES := [
	# --- Frases dinâmicas de Fim de Demo / Menu / Resumo ---
	["Obrigado por jogar a Demo de No Return: Labyrinth!", [
		"Thank you for playing the No Return: Labyrinth Demo!",
		"¡Gracias por jugar la Demo de No Return: Labyrinth!",
		"Merci d'avoir joué à la Démo de No Return: Labyrinth !",
		"Danke fürs Spielen der Demo von No Return: Labyrinth!",
		"No Return: Labyrinth 体験版をプレイしていただきありがとうございます！",
		"感谢游玩《No Return: Labyrinth》试玩版！",
		"Спасибо за игру в демо No Return: Labyrinth!",
	]],
	["Você concluiu o objetivo principal da demonstração ao abater o Wyvern Noturno no Andar 2.", [
		"You completed the main demo objective by slaying the Night Wyvern on Floor 2.",
		"Completaste el objetivo principal de la demo al derrotar al Wyvern Nocturno en el Piso 2.",
		"Vous avez accompli l'objectif principal de la démo en terrassant la Wyverne Nocturne à l'Étage 2.",
		"Du hast das Hauptziel der Demo erreicht und den Nacht-Wyvern auf Ebene 2 besiegt.",
		"第2層でナイトワイバーンを討伐し、体験版の主目標を達成しました。",
		"你在第2层击败了夜翼飞龙，完成了试玩版的主要目标。",
		"Вы выполнили главную цель демо, одолев Ночного Виверна на 2-м этаже.",
	]],
	["Criado por Leonardo Borges Alves", [
		"Created by Leonardo Borges Alves",
		"Creado por Leonardo Borges Alves",
		"Créé par Leonardo Borges Alves",
		"Erstellt von Leonardo Borges Alves",
		"制作: Leonardo Borges Alves",
		"作者：Leonardo Borges Alves",
		"Создано Leonardo Borges Alves",
	]],
	["Sangue do Wyvern absorvida!", [
		"Wyvern Blood absorbed!", "¡Sangre de Wyvern absorbida!", "Sang de Wyverne absorbé !",
		"Wyvernblut absorbiert!", "ワイバーンの血を吸収！", "已吸收飞龙之血！", "Кровь виверна поглощена!",
	]],
	["slots preenchidos", [
		"slots filled", "espacios ocupados", "emplacements remplis", "Plätze belegt", "スロット使用中", "个槽位已填满", "слотов занято",
	]],
	["Mutações de Goblin registradas:", [
		"Goblin Mutations recorded:", "Mutaciones de Goblin registradas:", "Mutations Gobelines enregistrées :",
		"Goblin-Mutationen erfasst:", "記録されたゴブリン変異:", "已记录哥布林变异：", "Записано мутаций гоблинов:",
	]],
	["Dia alcançado:", [
		"Day reached:", "Día alcanzado:", "Jour atteint :", "Erreichter Tag:", "到達日数:", "到达天数：", "Достигнут день:",
	]],
	["Turnos vividos:", [
		"Turns survived:", "Turnos vividos:", "Tours survécus :", "Überlebte Züge:", "生存ターン:", "存活回合：", "Прожито ходов:",
	]],
	["Desmaios:", [
		"Collapses:", "Desmayos:", "Évanouissements :", "Ohnmachten:", "気絶:", "昏厥：", "Обмороков:",
	]],
	["Descansos:", [
		"Rests:", "Descansos:", "Repos :", "Rasten:", "休息:", "休息：", "Отдыхов:",
	]],
	["Passos:", [
		"Steps:", "Pasos:", "Pas :", "Schritte:", "歩数:", "步数：", "Шагов:",
	]],

	# --- Tutoriais & Prompts de Interação ---
	["TUTORIAL DA CAVERNA", [
		"CAVE TUTORIAL", "TUTORIAL DE CUEVA", "TUTORIEL CAVERNE", "HÖHLEN-TUTORIAL", "洞窟チュートリアル", "洞窟教程", "ОБУЧЕНИЕ: ПЕЩЕРА",
	]],
	["TUTORIAL DA SUPERFÍCIE", [
		"SURFACE TUTORIAL", "TUTORIAL DE SUPERFICIE", "TUTORIEL SURFACE", "OBERFLÄCHEN-TUTORIAL", "地上チュートリアル", "地表教程", "ОБУЧЕНИЕ: ПОВЕРХНОСТЬ",
	]],
	["[E] Interagir", [
		"[E] Interact", "[E] Interactuar", "[E] Interagir", "[E] Interagieren", "[E] 調べる", "[E] 交互", "[E] Взаимод.",
	]],
	["Pressione [E]", [
		"Press [E]", "Pulsa [E]", "Appuyez sur [E]", "Drücke [E]", "[E]を押す", "按 [E]", "Нажмите [E]",
	]],
	["Pressione [Esc]", [
		"Press [Esc]", "Pulsa [Esc]", "Appuyez sur [Esc]", "Drücke [Esc]", "[Esc]を押す", "按 [Esc]", "Нажмите [Esc]",
	]],

	# --- Criação / Ficha / Inventário / Trade / Cidade ---
	["Espólio do Aliado", [
		"Ally Loot", "Botín del aliado", "Butin de l'allié", "Beute des Verbündeten", "仲間の戦利品", "同伴战利品", "Добыча союзника",
	]],
	["Sua Mochila", [
		"Your Backpack", "Tu mochila", "Votre sac", "Dein Rucksack", "あなたのバッグ", "你的背包", "Ваш рюкзак",
	]],
	["Sua Oferta", [
		"Your Offer", "Tu oferta", "Votre offre", "Dein Angebot", "あなたの提示", "你的出价", "Ваше предложение",
	]],
	["Ouro Acumulado:", [
		"Gold Earned:", "Oro acumulado:", "Or accumulé :", "Gesammeltes Gold:", "獲得ゴールド:", "累计金币：", "Накоплено золота:",
	]],
	["Monstros Abatidos:", [
		"Monsters Slain:", "Monstruos abatidos:", "Monstres vaincus :", "Besiegte Monster:", "討伐した魔物:", "击杀怪物：", "Убито монстров:",
	]],
	["Sobreviventes na Party:", [
		"Party Survivors:", "Supervivientes en el grupo:", "Survivants du groupe :", "Überlebende der Gruppe:", "生存パーティメンバー:", "小队幸存者：", "Выжившие в отряде:",
	]],
	["Protagonista Nv.", [
		"Protagonist Lv.", "Protagonista Nv.", "Protagoniste Niv.", "Protagonist St.", "主人公 Lv.", "主角 Lv.", "Герой Ур.",
	]],
	["pts de atributo — abra a Ficha [I / TAB]", [
		"stat pts — open Sheet [I / TAB]", "pts de atributo — abre Ficha [I / TAB]", "pts d'attribut — ouvrez Fiche [I / TAB]",
		"Attributpkt. — öffne Bogen [I / TAB]", "ステータスPt — ステータス画面[I / TAB]", "属性点 — 打开角色面板 [I / TAB]", "очк. статов — откройте Лист [I / TAB]",
	]],
	["Peso ", [
		"Wt ", "Peso ", "Poids ", "Gew. ", "重量 ", "负重 ", "Вес ",
	]],
	["Est. ", [
		"Stam. ", "Res. ", "End. ", "Ausd. ", "スタ ", "体力 ", "Вын. ",
	]],
	["FOR ", [
		"STR ", "FUE ", "FOR ", "STÄ ", "筋力 ", "力量 ", "СИЛ ",
	]],
	["Ouro na Cidade", [
		"City Gold", "Oro en la Ciudad", "Or en Cité", "Stadtgold", "都市のゴールド", "城市金币", "Золото в городе",
	]],
	["Baú Persistente", [
		"Persistent Stash", "Baúl persistente", "Coffre persistant", "Dauerhafte Truhe", "永続倉庫", "永久仓库", "Постоянный сундук",
	]],
	["Caminho do Ancião", [
		"Elder's Path", "Camino del Anciano", "Voie de l'Ancien", "Pfad des Ältesten", "長老の道", "长老之路", "Путь Старейшины",
	]],
	["Dificuldade:", [
		"Difficulty:", "Dificultad:", "Difficulté :", "Schwierigkeit:", "難易度:", "难度：", "Сложность:",
	]],
	["Classe:", [
		"Class:", "Clase:", "Classe :", "Klasse:", "クラス:", "职业：", "Класс:",
	]],
	["Raça:", [
		"Race:", "Raza:", "Race :", "Volk:", "種族:", "种族：", "Раса:",
	]],
	["Papel:", [
		"Role:", "Rol:", "Rôle :", "Rolle:", "役割:", "定位：", "Роль:",
	]],
	["Passiva:", [
		"Passive:", "Pasiva:", "Passif :", "Passiv:", "パッシブ:", "被动：", "Пассив:",
	]],
	["Atributos:", [
		"Attributes:", "Atributos:", "Attributs :", "Attribute:", "ステータス:", "属性：", "Атрибуты:",
	]],
	["Bônus:", [
		"Bonus:", "Bono:", "Bonus :", "Bonus:", "ボーナス:", "加成：", "Бонус:",
	]],
	["Durabilidade:", [
		"Durability:", "Durabilidad:", "Durabilité :", "Haltbarkeit:", "耐久度:", "耐久度：", "Прочность:",
	]],
	["Raridade:", [
		"Rarity:", "Rareza:", "Rareté :", "Seltenheit:", "レア度:", "稀有度：", "Редкость:",
	]],
	["Membros:", [
		"Limbs:", "Miembros:", "Membres :", "Gliedmaßen:", "部位:", "肢体：", "Конечности:",
	]],
	["Grupo Nv.", [
		"Party Lv.", "Grupo Nv.", "Groupe Niv.", "Gruppe St.", "パーティLv.", "小队 Lv.", "Отряд Ур.",
	]],
	["Grupo:", [
		"Party:", "Grupo:", "Groupe :", "Gruppe:", "パーティ:", "小队：", "Отряд:",
	]],
	["Mochila:", [
		"Bag:", "Mochila:", "Sac :", "Rucksack:", "バッグ:", "背包：", "Рюкзак:",
	]],
	["Ouro:", [
		"Gold:", "Oro:", "Or :", "Gold:", "ゴールド:", "金币：", "Золото:",
	]],
	["Baú:", [
		"Stash:", "Baúl:", "Coffre :", "Truhe:", "倉庫:", "仓库：", "Сундук:",
	]],
	["Vida:", [
		"HP:", "Vida:", "PV :", "LP:", "HP:", "生命：", "ОЗ:",
	]],
	["Estamina:", [
		"Stamina:", "Resistencia:", "Endurance :", "Ausdauer:", "スタミナ:", "体力：", "Выносл.:",
	]],
	["Fome:", [
		"Hunger:", "Hambre:", "Faim :", "Hunger:", "空腹:", "饥饿：", "Голод:",
	]],
	["Cansaço:", [
		"Fatigue:", "Cansancio:", "Fatigue :", "Müdigkeit:", "疲労:", "疲劳：", "Усталость:",
	]],
	["Sanidade:", [
		"Sanity:", "Cordura:", "Santé m. :", "Verstand:", "正気度:", "理智：", "Рассудок:",
	]],
	["Tocha:", [
		"Torch:", "Antorcha:", "Torche :", "Fackel:", "松明:", "火把：", "Факел:",
	]],
	["Peso:", [
		"Weight:", "Peso:", "Poids :", "Gewicht:", "重量:", "重量：", "Вес:",
	]],
	["Valor:", [
		"Value:", "Valor:", "Valeur :", "Wert:", "価値:", "价值：", "Цена:",
	]],
	["Dano:", [
		"Damage:", "Daño:", "Dégâts :", "Schaden:", "ダメージ:", "伤害：", "Урон:",
	]],
	["Defesa:", [
		"Defense:", "Defensa:", "Défense :", "Verteidigung:", "防御:", "防御：", "Защита:",
	]],
	["Acerto:", [
		"Hit:", "Acierto:", "Précision :", "Treffer:", "命中:", "命中：", "Точность:",
	]],
	["Crítico:", [
		"Crit:", "Crítico:", "Critique :", "Krit:", "会心:", "暴击：", "Крит:",
	]],
	["Esquiva:", [
		"Dodge:", "Esquiva:", "Esquive :", "Ausweichen:", "回避:", "闪避：", "Уклон.:",
	]],
	["Iniciativa:", [
		"Initiative:", "Iniciativa:", "Initiative :", "Initiative:", "先制:", "先攻：", "Инициатива:",
	]],
	["Nível ", [
		"Level ", "Nivel ", "Niveau ", "Stufe ", "レベル ", "等级 ", "Уровень ",
	]],
	["Andar ", [
		"Floor ", "Piso ", "Étage ", "Ebene ", "第", "第", "Этаж ",
	]],
	["Turno ", [
		"Turn ", "Turno ", "Tour ", "Zug ", "ターン ", "回合 ", "Ход ",
	]],
	["Passo ", [
		"Step ", "Paso ", "Étape ", "Schritt ", "ステップ ", "步骤 ", "Шаг ",
	]],
	["Dia ", [
		"Day ", "Día ", "Jour ", "Tag ", "日 ", "第", "День ",
	]],
	["Dias:", [
		"Days:", "Días:", "Jours :", "Tage:", "日数:", "天数：", "Дней:",
	]],
	["Nv.", [
		"Lv.", "Nv.", "Niv.", "St.", "Lv.", "Lv.", "Ур.",
	]],
	[" ouro", [
		" gold", " oro", " or", " Gold", " G", " 金币", " золота",
	]],

	# --- Estados de Comida & Saúde ---
	["Estragada", [
		"Spoiled", "Podrida", "Avariée", "Verdorben", "腐敗", "腐坏", "Испорчена",
	]],
	["Passada", [
		"Stale", "Pasada", "Rassie", "Alt", "古い", "变质", "Несвежая",
	]],
	["Fresca", [
		"Fresh", "Fresca", "Fraîche", "Frisch", "新鮮", "新鲜", "Свежая",
	]],
	["Sangrando", [
		"Bleeding", "Sangrando", "Saignement", "Blutend", "出血", "流血", "Кровотечение",
	]],
	["Amputado", [
		"Amputated", "Amputado", "Amputé", "Amputiert", "欠損", "断肢", "Ампутирована",
	]],
	["Ferido", [
		"Wounded", "Herido", "Blessé", "Verletzt", "負傷", "受伤", "Ранен",
	]],
	["Intacto", [
		"Intact", "Intacto", "Intact", "Intakt", "無事", "完好", "Цел",
	]],
	["Morto", [
		"Dead", "Muerto", "Mort", "Tot", "死亡", "阵亡", "Мёртв",
	]],
	["Vivo", [
		"Alive", "Vivo", "Vivant", "Lebendig", "生存", "存活", "Жив",
	]],
	["Estamina", [
		"Stamina", "Resistencia", "Endurance", "Ausdauer", "スタミナ", "体力", "Выносливость",
	]],
	["Sanidade", [
		"Sanity", "Cordura", "Santé mentale", "Verstand", "正気度", "理智", "Рассудок",
	]],
	["Cansaço", [
		"Fatigue", "Cansancio", "Fatigue", "Müdigkeit", "疲労", "疲劳", "Усталость",
	]],
	["Fome", [
		"Hunger", "Hambre", "Faim", "Hunger", "空腹", "饥饿", "Голод",
	]],
	["Vida", [
		"Health", "Vida", "Santé", "Leben", "体力", "生命", "Здоровье",
	]],
]

class_name I18nTutorial
extends RefCounted
## Dicionário completo do Tutorial da Caverna (11 passos), Tutorial da Superfície (21 passos) e TutorialOverlay.
## Formato: "Chave PT-BR": [en, es, fr, de, ja, zh_CN, ru]

const ENTRIES := {
	# --- Overlay & Botões ---
	"Pular": [
		"Skip", "Saltar", "Passer", "Überspringen", "スキップ", "跳过", "Пропустить",
	],
	"Entendi": [
		"Got it", "Entendido", "Compris", "Verstanden", "了解", "知道了", "Понятно",
	],
	"Sair do Replay": [
		"Exit Replay", "Salir del tutorial", "Quitter le tutoriel", "Tutorial verlassen", "チュートリアル終了", "退出重玩", "Выйти из повтора",
	],
	"Pular Passo (Segurança)": [
		"Skip Step (Safety)", "Saltar paso (Seguridad)", "Passer l'étape (Sécurité)", "Schritt überspringen", "ステップをスキップ", "跳过此步", "Пропустить шаг",
	],
	"TUTORIAL DA SUPERFÍCIE · TODAS AS MECÂNICAS": [
		"SURFACE TUTORIAL · ALL MECHANICS",
		"TUTORIAL DE SUPERFICIE · TODAS LAS MECÁNICAS",
		"TUTORIEL DE SURFACE · TOUTES LES MÉCANIQUES",
		"OBERFLÄCHEN-TUTORIAL · ALLE MECHANIKEN",
		"地上チュートリアル · 全メカニクス",
		"地表教程 · 全部机制",
		"ОБУЧЕНИЕ НА ПОВЕРХНОСТИ · ВСЕ МЕХАНИКИ",
	],
	"Extrair (-20 g)": [
		"Extract (-20 g)", "Extraer (-20 g)", "Extraire (-20 g)", "Extrahieren (-20 g)", "抽出 (-20 g)", "提取 (-20 g)", "Извлечь (-20 g)",
	],
	"Contratar Vex (Grátis)": [
		"Hire Vex (Free)", "Contratar a Vex (Gratis)", "Recruter Vex (Gratuit)", "Vex anheuern (Gratis)", "ヴェックスを雇う (無料)", "雇佣维克斯 (免费)", "Нанять Векса (Бесплатно)",
	],
	"Comprar Boato (-15 g)": [
		"Buy Rumor (-15 g)", "Comprar rumor (-15 g)", "Acheter rumeur (-15 g)", "Gerücht kaufen (-15 g)", "噂を買う (-15 g)", "购买传闻 (-15 g)", "Купить слух (-15 g)",
	],
	"Reparar Escudo": [
		"Repair Shield", "Reparar escudo", "Réparer le bouclier", "Schild reparieren", "盾を修理", "修理盾牌", "Починить щит",
	],
	"Selar Nível 1 (80 g)": [
		"Seal Level 1 (80 g)", "Sellar Nivel 1 (80 g)", "Sceller Niveau 1 (80 g)", "Stufe 1 versiegeln (80 g)", "レベル1を封印 (80 g)", "封印1级 (80 g)", "Запечатать Ур. 1 (80 g)",
	],

	# --- Tutorial da Caverna (11 passos) ---
	"Movimentação na Grade": [
		"Grid Movement", "Movimiento en cuadrícula", "Déplacement sur grille", "Rasterbewegung", "グリッド移動", "网格移动", "Передвижение по сетке",
	],
	"Use WASD ou as Setas para atravessar o túnel até a Fogueira Acesa na próxima câmara.": [
		"Use WASD or Arrow keys to walk through the tunnel to the Lit Campfire in the next chamber.",
		"Usa WASD o las flechas para cruzar el túnel hasta la Hoguera encendida en la siguiente cámara.",
		"Utilisez WASD ou les flèches pour traverser le tunnel jusqu'au Feu de camp allumé.",
		"Nutze WASD oder Pfeiltasten, um durch den Tunnel zum brennenden Lagerfeuer zu gehen.",
		"WASDまたは矢印キーでトンネルを進み、次の部屋の焚き火まで移動しましょう。",
		"使用 WASD 或方向键穿过隧道，前往下一个房间的点燃篝火。",
		"Используйте WASD или стрелки, чтобы пройти по туннелю к горящему костру.",
	],
	"Controles ativos: [W][A][S][D] ou Setas": [
		"Active controls: [W][A][S][D] or Arrows", "Controles activos: [W][A][S][D] o Flechas", "Contrôles actifs : [W][A][S][D] ou Flèches",
		"Aktive Steuerung: [W][A][S][D] oder Pfeile", "操作: [W][A][S][D] または矢印キー", "可用按键：[W][A][S][D] 或方向键", "Управление: [W][A][S][D] или стрелки",
	],
	"Sobrevivência & Fogueira": [
		"Survival & Campfire", "Supervivencia y hoguera", "Survie & Feu de camp", "Überleben & Lagerfeuer", "生存と焚き火", "生存与篝火", "Выживание и костёр",
	],
	"Pressione [E] ao lado da Fogueira Acesa para preparar alimentos e proteger sua Sanidade.": [
		"Press [E] next to the Lit Campfire to cook food and protect your Sanity.",
		"Pulsa [E] junto a la Hoguera encendida para cocinar y proteger tu Cordura.",
		"Appuyez sur [E] près du Feu de camp pour cuisiner et préserver votre Santé mentale.",
		"Drücke [E] neben dem Lagerfeuer, um Essen zu braten und deinen Verstand zu schützen.",
		"焚き火のそばで[E]を押して食料を調理し、正気度を守りましょう。",
		"在点燃的篝火旁按 [E] 烹饪食物并保护理智。",
		"Нажмите [E] рядом с костром, чтобы приготовить еду и сберечь рассудок.",
	],
	"Pressione [E] para interagir com a Fogueira": [
		"Press [E] to interact with the Campfire", "Pulsa [E] para interactuar con la Hoguera", "Appuyez sur [E] pour interagir avec le Feu",
		"Drücke [E], um mit dem Feuer zu interagieren", "[E]で焚き火を調べる", "按 [E] 与篝火交互", "Нажмите [E] для взаимодействия с костром",
	],
	"Preparar Alimento": [
		"Cook Food", "Preparar alimento", "Cuisiner", "Nahrung zubereiten", "食料の調理", "烹饪食物", "Приготовить еду",
	],
	"Clique em 'Assar (1t)' para assar a Carne de Goblin crua. Carne cozida evita nojo e vômito.": [
		"Click 'Roast (1t)' to roast the raw Goblin Meat. Cooked meat prevents disgust and vomiting.",
		"Haz clic en 'Asar (1t)' para asar la Carne de Goblin cruda. Cocinada evita asco y vómitos.",
		"Cliquez sur 'Rôtir (1t)' pour cuire la Viande de Gobelin crue et éviter le dégoût.",
		"Klicke auf 'Braten (1Z)', um rohes Goblinfleisch zu braten. Gebratenes Fleisch verhindert Übelkeit.",
		"「焼く (1t)」をクリックして生のゴブリン肉を焼きましょう。調理すると嫌悪や嘔吐を防げます。",
		"点击“烤制 (1回合)”烤熟生哥布林肉。熟肉可避免厌恶与呕吐。",
		"Нажмите «Пожарить (1х)», чтобы приготовить сырое мясо гоблина и избежать тошноты.",
	],
	"Clique no botão destacado [Assar (1t)]": [
		"Click the highlighted [Roast (1t)] button", "Haz clic en el botón destacado [Asar (1t)]", "Cliquez sur [Rôtir (1t)]",
		"Klicke auf [Braten (1Z)]", "強調された[焼く (1t)]をクリック", "点击高亮的 [烤制 (1回合)] 按钮", "Нажмите выделенную кнопку [Пожарить (1х)]",
	],
	"Fechar Fogueira": [
		"Close Campfire", "Cerrar hoguera", "Fermer le feu de camp", "Lagerfeuer schließen", "焚き火を閉じる", "关闭篝火", "Закрыть костёр",
	],
	"Alimento pronto na mochila! Clique em 'Fechar' para continuar explorando a caverna.": [
		"Food is ready in your backpack! Click 'Close' to keep exploring the cave.",
		"¡Comida lista en tu mochila! Haz clic en 'Cerrar' para seguir explorando.",
		"Nourriture prête dans votre sac ! Cliquez sur 'Fermer' pour continuer.",
		"Essen bereit im Rucksack! Klicke auf 'Schließen', um weiterzuforschen.",
		"食料の準備完了！『閉じる』をクリックして洞窟探索を続けましょう。",
		"食物已烤好并放入背包！点击“关闭”继续探索洞窟。",
		"Еда готова и лежит в рюкзаке! Нажмите «Закрыть», чтобы продолжить путь.",
	],
	"Clique no botão destacado [Fechar]": [
		"Click the highlighted [Close] button", "Haz clic en el botón destacado [Cerrar]", "Cliquez sur [Fermer]",
		"Klicke auf [Schließen]", "強調された[閉じる]をクリック", "点击高亮的 [关闭] 按钮", "Нажмите [Закрыть]",
	],
	"Engajar Combate Tático": [
		"Engage Tactical Combat", "Iniciar combate táctico", "Engager le combat tactique", "Taktischen Kampf starten", "タクティカル戦闘開始", "进入战术战斗", "Начать тактический бой",
	],
	"Siga para a câmara à direita e aproxime-se do Goblin Batedor para iniciar o combate por turnos.": [
		"Head to the chamber on the right and approach the Goblin Scout to begin turn-based combat.",
		"Ve a la cámara de la derecha y acércate al Goblin Explorador para iniciar el combate.",
		"Allez dans la salle à droite et approchez le Gobelin Éclaireur pour lancer le combat.",
		"Geh in die rechte Kammer und nähere dich dem Goblin-Späher für den rundenbasierten Kampf.",
		"右の部屋へ進み、ゴブリン斥候に近づいてターン制戦闘を始めましょう。",
		"前往右侧房间并靠近哥布林斥候，开启回合制战斗。",
		"Пройдите в правую камеру и приблизьтесь к гоблину-разведчику, чтобы начать бой.",
	],
	"Aproxime-se do Goblin usando [W][A][S][D]": [
		"Approach the Goblin using [W][A][S][D]", "Acércate al Goblin con [W][A][S][D]", "Approchez le Gobelin avec [W][A][S][D]",
		"Nähere dich dem Goblin mit [W][A][S][D]", "[W][A][S][D]でゴブリンに近づく", "用 [W][A][S][D] 靠近哥布林", "Подойдите к гоблину с помощью [W][A][S][D]",
	],
	"Iniciativa & Ação de Ataque": [
		"Initiative & Attack Action", "Iniciativa y acción de ataque", "Initiative & Action d'attaque", "Initiative & Angriff", "先制と攻撃アクション", "先攻与攻击行动", "Инициатива и атака",
	],
	"Você tem a Iniciativa! Clique em '1 ATACAR' para preparar seu golpe e mirar no inimigo.": [
		"You have the Initiative! Click '1 ATTACK' to ready your strike and aim at the enemy.",
		"¡Tienes la iniciativa! Haz clic en '1 ATACAR' para preparar tu golpe y apuntar.",
		"Vous avez l'Initiative ! Cliquez sur '1 ATTAQUER' pour viser l'ennemi.",
		"Du hast die Initiative! Klicke auf '1 ANGRIFF', um deinen Schlag vorzubereiten.",
		"先制権を得ました！『1 攻撃』をクリックして敵の部位を狙いましょう。",
		"你获得了先攻！点击“1 攻击”准备出招并瞄准敌人。",
		"Инициатива за вами! Нажмите «1 АТАКА», чтобы выбрать цель удара.",
	],
	"Clique em [1 ATACAR] ou pressione [1]": [
		"Click [1 ATTACK] or press [1]", "Haz clic en [1 ATACAR] o pulsa [1]", "Cliquez sur [1 ATTAQUER] ou appuyez sur [1]",
		"Klicke [1 ANGRIFF] oder drücke [1]", "[1 攻撃]をクリックまたは[1]キー", "点击 [1 攻击] 或按 [1]", "Нажмите [1 АТАКА] или клавишу [1]",
	],
	"Mira Anatômica": [
		"Anatomical Aiming", "Apuntado anatómico", "Visée anatomique", "Anatomisches Zielen", "部位狙い", "部位瞄准", "Анатомическое прицеливание",
	],
	"Clique na parte destacada do Goblin para golpear! Cortar membros enfraquece e abre pontos vitais.": [
		"Click the highlighted body part of the Goblin to strike! Severing limbs weakens foes and exposes vitals.",
		"¡Haz clic en la parte destacada del Goblin para golpear! Cortar miembros debilita y expone puntos vitales.",
		"Cliquez sur la partie surlignée du Gobelin ! Trancher des membres affaiblit et ouvre les points vitaux.",
		"Klicke auf das markierte Körperteil des Goblins! Abtrennen schwächt Gegner und öffnet Schwachstellen.",
		"強調されたゴブリンの部位をクリックして攻撃！部位破壊で敵を弱体化し急所を突けます。",
		"点击高亮的哥布林部位发动攻击！斩断肢体可削弱敌人并暴露要害。",
		"Нажмите на выделенную часть тела гоблина! Отсечение конечностей ослабляет врага.",
	],
	"Clique na parte anatômica destacada": [
		"Click the highlighted body part", "Haz clic en la parte anatómica destacada", "Cliquez sur la partie anatomique surlignée",
		"Klicke auf das markierte Körperteil", "強調された部位をクリック", "点击高亮的身体部位", "Нажмите на выделенную часть тела",
	],
	"Finalizar o Inimigo": [
		"Finish the Enemy", "Rematar al enemigo", "Achever l'ennemi", "Gegner besiegen", "敵を倒す", "击败敌人", "Добейте врага",
	],
	"Continue atacando a parte destacada (ou encerre o turno se acabar os ataques) até derrotar o Goblin!": [
		"Keep attacking the highlighted part (or end your turn if out of attacks) until the Goblin falls!",
		"¡Sigue atacando la parte destacada (o termina el turno si te quedas sin ataques) hasta vencer al Goblin!",
		"Continuez d'attaquer la partie surlignée (ou terminez votre tour) jusqu'à vaincre le Gobelin !",
		"Greife weiter das markierte Teil an (oder beende den Zug), bis der Goblin fällt!",
		"ゴブリンを倒すまで強調部位を攻撃し続けましょう（攻撃回数切れ時はターン終了）！",
		"继续攻击高亮部位（若攻击次数用完则结束回合），直到击败哥布林！",
		"Продолжайте атаковать выделенную часть (или завершите ход), пока гоблин не падёт!",
	],
	"Clique no alvo destacado até vencer": [
		"Click the highlighted target until you win", "Haz clic en el objetivo destacado hasta vencer", "Cliquez sur la cible surlignée jusqu'à la victoire",
		"Klicke das markierte Ziel an, bis du siegst", "勝利するまで強調ターゲットをクリック", "持续点击高亮目标直到胜利", "Бейте по выделенной цели до победы",
	],
	"Coletar Primeira Essência": [
		"Collect First Essence", "Recoger primera Esencia", "Collecter la première Essence", "Erste Essenz einsammeln", "最初のエッセンス入手", "拾取第一枚精粹", "Соберите первую эссенцию",
	],
	"O Goblin soltou uma Essência luminosa! Aproxime-se e pressione [E] sobre o orbe para inspecioná-lo.": [
		"The Goblin dropped a glowing Essence! Approach the orb and press [E] to inspect it.",
		"¡El Goblin soltó una Esencia luminosa! Acércate y pulsa [E] sobre el orbe para inspeccionarlo.",
		"Le Gobelin a lâché une Essence lumineuse ! Approchez et appuyez sur [E] pour l'inspecter.",
		"Der Goblin hat eine leuchtende Essenz fallen lassen! Nähere dich und drücke [E].",
		"ゴブリンが輝くエッセンスを落としました！オーブに近づき[E]で調べましょう。",
		"哥布林掉落了一枚发光的精粹！走近光球按 [E] 查看。",
		"Из гоблина выпала сияющая эссенция! Подойдите к сфере и нажмите [E].",
	],
	"Pressione [E] ao lado do Orbe de Essência": [
		"Press [E] next to the Essence Orb", "Pulsa [E] junto al Orbe de Esencia", "Appuyez sur [E] près de l'Orbe d'Essence",
		"Drücke [E] neben der Essenzkugel", "エッセンスオーブの横で[E]を押す", "在精粹光球旁按 [E]", "Нажмите [E] рядом со сферой эссенции",
	],
	"Absorver Essência": [
		"Absorb Essence", "Absorber Esencia", "Absorber l'Essence", "Essenz absorbieren", "エッセンスを吸収", "吸收精粹", "Поглотить эссенцию",
	],
	"Clique em 'ABSORVER ESSÊNCIA' para selar permanentemente o poder do Goblin em um dos seus 5 slots.": [
		"Click 'ABSORB ESSENCE' to permanently seal the Goblin's power into one of your 5 slots.",
		"Haz clic en 'ABSORBER ESENCIA' para sellar permanentemente el poder del Goblin en uno de tus 5 espacios.",
		"Cliquez sur 'ABSORBER L'ESSENCE' pour sceller le pouvoir du Gobelin dans l'un de vos 5 emplacements.",
		"Klicke auf 'ESSENZ ABSORBIEREN', um die Macht dauerhaft in einem deiner 5 Plätze zu versiegeln.",
		"『エッセンスを吸収』をクリックし、5つのスロットの1つにゴブリンの力を刻みましょう。",
		"点击“吸收精粹”，将哥布林之力永久封印在你的5个槽位之一中。",
		"Нажмите «ПОГЛОТИТЬ ЭССЕНЦИЮ», чтобы запечатать силу гоблина в одном из 5 слотов.",
	],
	"Clique em [ABSORVER ESSÊNCIA]": [
		"Click [ABSORB ESSENCE]", "Haz clic en [ABSORBER ESENCIA]", "Cliquez sur [ABSORBER L'ESSENCE]",
		"Klicke [ESSENZ ABSORBIEREN]", "[エッセンスを吸収]をクリック", "点击 [吸收精粹]", "Нажмите [ПОГЛОТИТЬ ЭССЕНЦИЮ]",
	],
	"Portal Azul — Parte 2: Superfície": [
		"Blue Portal — Part 2: Surface", "Portal Azul — Parte 2: Superficie", "Portail Bleu — Partie 2 : Surface",
		"Blaues Portal — Teil 2: Oberfläche", "青いポータル — 第2部：地上", "蓝色传送门 — 第2部分：地表", "Синий портал — Часть 2: Поверхность",
	],
	"Excelente! Caminhe até o Portal Azul e pressione [E] para subir ao Tutorial da Superfície e dominar Inventário, Aliados IA, Negociação, Mercado e Caminho do Ancião.": [
		"Excellent! Walk to the Blue Portal and press [E] to ascend to the Surface Tutorial and master Inventory, AI Allies, Trading, Market & Elder's Path.",
		"¡Excelente! Camina al Portal Azul y pulsa [E] para subir al Tutorial de Superficie y dominar Inventario, Aliados IA, Comercio, Mercado y Camino del Anciano.",
		"Excellent ! Allez au Portail Bleu et appuyez sur [E] pour rejoindre le Tutoriel de Surface (Inventaire, Alliés IA, Échange, Marché et Voie de l'Ancien).",
		"Ausgezeichnet! Geh zum Blauen Portal und drücke [E] für das Oberflächen-Tutorial (Inventar, KI-Verbündete, Handel, Markt & Pfad des Ältesten).",
		"素晴らしい！青いポータルへ進み[E]を押して地上チュートリアルへ上がりましょう（所持品・AI仲間・取引・市場・長老の道）。",
		"太棒了！走向蓝色传送门并按 [E] 前往地表教程，掌握背包、AI同伴、交易、市场与长老之路。",
		"Отлично! Подойдите к Синему порталу и нажмите [E], чтобы перейти к обучению на Поверхности.",
	],
	"Vá até o Portal Azul e pressione [E]": [
		"Go to the Blue Portal and press [E]", "Ve al Portal Azul y pulsa [E]", "Allez au Portail Bleu et appuyez sur [E]",
		"Geh zum Blauen Portal und drücke [E]", "青いポータルへ行き[E]を押す", "前往蓝色传送门并按 [E]", "Подойдите к Синему порталу и нажмите [E]",
	],

	# --- Tutorial da Superfície (21 passos) ---
	"Inventário & Empilhamento": [
		"Inventory & Stacking", "Inventario y apilamiento", "Inventaire & Empilement", "Inventar & Stapeln", "所持品とスタック", "背包与堆叠", "Инвентарь и стопки",
	],
	"Abra seu Inventário [I] clicando no botão destacado. Itens e equipamentos idênticos empilham (x2, x3) e você pode largar a mochila [B] no Labirinto para ganhar velocidade.": [
		"Open your Inventory [I] via the highlighted button. Identical items and gear stack (x2, x3), and you can drop your backpack [B] in the Labyrinth to gain speed.",
		"Abre tu Inventario [I] con el botón destacado. Los objetos y equipos idénticos se apilan (x2, x3) y puedes soltar la mochila [B] para ganar velocidad.",
		"Ouvrez votre Inventaire [I]. Les objets et équipements identiques s'empilent (x2, x3) et vous pouvez poser le sac [B] pour gagner en vitesse.",
		"Öffne dein Inventar [I]. Identische Items & Ausrüstung stapeln sich (x2, x3) und du kannst den Rucksack [B] ablegen, um schneller zu sein.",
		"強調ボタンからインベントリ[I]を開きましょう。同一アイテムや装備はスタック(x2, x3)でき、迷宮ではバッグを置いて[B]移動速度を上げられます。",
		"点击高亮按钮打开背包 [I]。相同物品与装备会自动堆叠 (x2, x3)，在迷宫中按 [B] 放下背包可提升速度。",
		"Откройте Инвентарь [I]. Одинаковые предметы и снаряжение складываются в стопки (x2, x3), а рюкзак можно сбросить [B] для скорости.",
	],
	"Clique em [Inventário [I]] ou pressione [I]": [
		"Click [Inventory [I]] or press [I]", "Haz clic en [Inventario [I]] o pulsa [I]", "Cliquez sur [Inventaire [I]] ou appuyez sur [I]",
		"Klicke [Inventar [I]] oder drücke [I]", "[インベントリ [I]]をクリックまたは[I]", "点击 [背包 [I]] 或按 [I]", "Нажмите [Инвентарь [I]] или [I]",
	],
	"Aba Equipamentos & Total Power": [
		"Equipment Tab & Total Power", "Pestaña Equipo y Total Power", "Onglet Équipement & Total Power", "Ausrüstungstab & Total Power", "装備タブ＆Total Power", "装备标签与总战力", "Вкладка Снаряжение и Total Power",
	],
	"Na aba Equipamentos, clique na Espada Longa (x2) para equipar 1 unidade! Passar o mouse mostra a variação exata de Total Power; a aba Ficha Anatômica cura membros feridos.": [
		"In the Equipment tab, click the Longsword (x2) to equip 1 unit! Hovering previews exact Total Power delta; the Anatomy tab heals wounded limbs.",
		"En la pestaña Equipo, haz clic en la Espada Larga (x2) para equipar 1 unidad. Pasar el ratón muestra el cambio exacto de Total Power.",
		"Dans l'onglet Équipement, cliquez sur l'Épée Longue (x2) pour en équiper 1 ! Le survol affiche le changement exact de Total Power.",
		"Klicke im Tab Ausrüstung auf das Langschwert (x2), um 1 Stück auszurüsten! Mouseover zeigt die exakte Total Power-Änderung.",
		"装備タブでロングソード(x2)をクリックして1本装備しましょう！カーソルを合わせるとTotal Powerの変化が見えます。",
		"在装备标签中点击长剑 (x2) 装备1把！悬停可查看精确的总战力变化；解剖标签可治疗受伤部位。",
		"Во вкладке Снаряжение нажмите на Длинный меч (x2), чтобы надеть 1 шт.! Наведение показывает изменение Total Power.",
	],
	"Clique no primeiro slot de equipamento destacado": [
		"Click the first highlighted equipment slot", "Haz clic en el primer espacio de equipo destacado", "Cliquez sur le premier emplacement d'équipement surligné",
		"Klicke auf den ersten markierten Ausrüstungsplatz", "強調された最初の装備スロットをクリック", "点击第一个高亮的装备槽位", "Нажмите на первый выделенный слот снаряжения",
	],
	"Fechar Inventário": [
		"Close Inventory", "Cerrar inventario", "Fermer l'inventaire", "Inventar schließen", "インベントリを閉じる", "关闭背包", "Закрыть инвентарь",
	],
	"Ótimo! Apenas 1 unidade saiu da pilha e seu Total Power subiu. Pressione [Esc] ou feche o Inventário para explorar as estações da Superfície.": [
		"Great! Only 1 unit left the stack and your Total Power increased. Press [Esc] or close Inventory to explore Surface stations.",
		"¡Genial! Solo salió 1 unidad de la pila y subió tu Total Power. Pulsa [Esc] o cierra el Inventario.",
		"Parfait ! Une seule unité a quitté la pile et votre Total Power a augmenté. Appuyez sur [Esc] pour fermer.",
		"Super! Nur 1 Stück wurde entnommen und deine Total Power stieg. Drücke [Esc], um das Inventar zu schließen.",
		"完璧です！スタックから1つだけ装備されTotal Powerが上がりました。[Esc]で閉じて地上の施設を巡りましょう。",
		"太棒了！只从堆叠中取出了1件装备且总战力提升了。按 [Esc] 或关闭背包以继续探索地表设施。",
		"Отлично! Из стопки взята ровно 1 шт., а Total Power вырос. Нажмите [Esc], чтобы закрыть инвентарь.",
	],
	"Pressione [Esc] ou clique em [Esc fechar]": [
		"Press [Esc] or click [Esc close]", "Pulsa [Esc] o haz clic en [Esc cerrar]", "Appuyez sur [Esc] ou cliquez sur [Esc fermer]",
		"Drücke [Esc] oder klicke [Esc schließen]", "[Esc]を押すか[Esc 閉じる]をクリック", "按 [Esc] 或点击 [Esc 关闭]", "Нажмите [Esc] или [Esc закрыть]",
	],
	"Xamã das Essências (5 Slots)": [
		"Essence Shaman (5 Slots)", "Chamán de Esencias (5 Espacios)", "Chaman des Essences (5 Emplacements)",
		"Essenzschamane (5 Plätze)", "エッセンス呪術師（5スロット）", "精粹萨满（5槽位）", "Шаман эссенций (5 слотов)",
	],
	"Caminhe até o Xamã das Essências à direita da fogueira e pressione [E]. Cada personagem tem 5 slots fixos de Essência — só o Xamã pode extraí-las.": [
		"Walk to the Essence Shaman to the right of the campfire and press [E]. Every character has 5 fixed Essence slots — only the Shaman can extract them.",
		"Camina al Chamán de Esencias a la derecha de la hoguera y pulsa [E]. Cada personaje tiene 5 espacios fijos de Esencia.",
		"Allez voir le Chaman des Essences à droite du feu et appuyez sur [E]. Chaque personnage possède 5 emplacements d'Essence fixes.",
		"Geh zum Essenzschamanen rechts vom Feuer und drücke [E]. Jeder Charakter hat 5 feste Essenzplätze — nur der Schamane kann sie entfernen.",
		"焚き火の右にいるエッセンス呪術師へ行き[E]を押しましょう。各キャラの枠は5つ固定で、抽出できるのは呪術師だけです。",
		"走到篝火右侧的精粹萨满旁按 [E]。每位角色固定拥有5个精粹槽位——只有萨满能提取它们。",
		"Подойдите к Шаману эссенций справа от костра и нажмите [E]. У каждого героя 5 слотов — извлечь эссенцию может только Шаман.",
	],
	"Vá ao Xamã [WASD] e pressione [E]": [
		"Go to the Shaman [WASD] and press [E]", "Ve al Chamán [WASD] y pulsa [E]", "Allez au Chaman [WASD] et appuyez sur [E]",
		"Geh zum Schamanen [WASD] und drücke [E]", "呪術師へ移動[WASD]して[E]", "用 [WASD] 走向萨满并按 [E]", "Подойдите к Шаману [WASD] и нажмите [E]",
	],
	"Extrair Essência do Slot": [
		"Extract Slot Essence", "Extraer Esencia del espacio", "Extraire l'Essence", "Essenz extrahieren", "スロットからエッセンス抽出", "从槽位提取精粹", "Извлечь эссенцию",
	],
	"Clique em 'Extrair (-20 g)' para liberar o Slot 1. Na Cidade real, extrair custa Ouro e consome Sanidade — planeje suas 5 Essências com cuidado!": [
		"Click 'Extract (-20 g)' to free Slot 1. In the real City, extraction costs Gold and Sanity — plan your 5 Essences wisely!",
		"Haz clic en 'Extraer (-20 g)' para liberar el Espacio 1. En la Ciudad real cuesta Oro y Cordura — ¡planifica tus 5 Esencias!",
		"Cliquez sur 'Extraire (-20 g)' pour libérer l'emplacement 1. En ville, cela coûte Or et Santé mentale — planifiez bien !",
		"Klicke auf 'Extrahieren (-20 g)', um Platz 1 freizugeben. In der echten Stadt kostet es Gold und Verstand!",
		"『抽出 (-20 g)』でスロット1を解放しましょう。本番の都市ではゴールドと正気度を消費するため計画的に！",
		"点击“提取 (-20 g)”清空槽位1。在真实城市中，提取会消耗金币与理智——请谨慎规划5枚精粹！",
		"Нажмите «Извлечь (-20 g)», чтобы освободить Слот 1. В настоящем Городе это стоит золота и рассудка!",
	],
	"Clique em [Extrair (-20 g)]": [
		"Click [Extract (-20 g)]", "Haz clic en [Extraer (-20 g)]", "Cliquez sur [Extraire (-20 g)]", "Klicke [Extrahieren (-20 g)]",
		"[抽出 (-20 g)]をクリック", "点击 [提取 (-20 g)]", "Нажмите [Извлечь (-20 g)]",
	],
	"Sair do Xamã": [
		"Leave Shaman", "Salir del Chamán", "Quitter le Chaman", "Schamanen verlassen", "呪術師を閉じる", "离开萨满", "Выйти от Шамана",
	],
	"Slot liberado! Feche a janela do Xamã para seguir à Taverna.": [
		"Slot freed! Close the Shaman window to head to the Tavern.",
		"¡Espacio liberado! Cierra la ventana del Chamán para ir a la Taberna.",
		"Emplacement libéré ! Fermez le Chaman pour aller à la Taverne.",
		"Platz freigegeben! Schließe den Schamanen und geh zur Taverne.",
		"スロットが空きました！呪術師の画面を閉じて酒場へ向かいましょう。",
		"槽位已清空！关闭萨满窗口前往酒馆。",
		"Слот освобождён! Закройте окно Шамана и идите в Таверну.",
	],
	"Clique em [Fechar (Esc)]": [
		"Click [Close (Esc)]", "Haz clic en [Cerrar (Esc)]", "Cliquez sur [Fermer (Esc)]", "Klicke [Schließen (Esc)]",
		"[閉じる (Esc)]をクリック", "点击 [关闭 (Esc)]", "Нажмите [Закрыть (Esc)]",
	],
	"Taverna: Aliados IA & Boatos": [
		"Tavern: AI Allies & Rumors", "Taberna: Aliados IA y Rumores", "Taverne : Alliés IA & Rumeurs",
		"Taverne: KI-Verbündete & Gerüchte", "酒場：AI仲間と噂", "酒馆：AI同伴与传闻", "Таверна: ИИ-союзники и слухи",
	],
	"Vá até a Taverna (noroeste) e pressione [E]. Lá você contrata até 3 aliados NPCs (sem multa de cancelamento) e compra Boatos com pistas do Labirinto.": [
		"Go to the Tavern (northwest) and press [E]. Hire up to 3 NPC allies (0 dismissal fee) and buy Rumors with Labyrinth clues.",
		"Ve a la Taberna (noroeste) y pulsa [E]. Contrata hasta 3 aliados NPC (sin multa) y compra Rumores con pistas.",
		"Allez à la Taverne (nord-ouest) et appuyez sur [E]. Recrutez jusqu'à 3 alliés PNJ (sans frais d'annulation) et achetez des Rumeurs.",
		"Geh zur Taverne (Nordwesten) und drücke [E]. Heuere bis zu 3 KI-Verbündete an (0 Kündigungsgebühr) und kaufe Gerüchte.",
		"北西の酒場へ行き[E]を押しましょう。最大3人のAI仲間を解約料なしで雇え、迷宮の手がかり（噂）も買えます。",
		"前往西北方的酒馆并按 [E]。你可雇佣最多3名NPC同伴（解约零违约金）并购买迷宫传闻线索。",
		"Идите в Таверну (северо-запад) и нажмите [E]. Наймите до 3 ИИ-союзников (без штрафа за увольнение) и купите слухи.",
	],
	"Vá à Taverna [WASD] e pressione [E]": [
		"Go to the Tavern [WASD] and press [E]", "Ve a la Taberna [WASD] y pulsa [E]", "Allez à la Taverne [WASD] et appuyez sur [E]",
		"Geh zur Taverne [WASD] und drücke [E]", "酒場へ移動[WASD]して[E]", "用 [WASD] 去酒馆并按 [E]", "Идите в Таверну [WASD] и нажмите [E]",
	],
	"Regras dos Aliados NPCs": [
		"NPC Ally Rules", "Reglas de aliados NPC", "Règles des alliés PNJ", "Regeln für NSC-Verbündete", "NPC仲間のルール", "NPC同伴规则", "Правила ИИ-союзников",
	],
	"Clique em 'Contratar Vex (Ladino)'. Aliados são 100% IA no combate (iniciativa, máx. 2 ações ofensivas), têm inventário privado, são imunes a fome/sono/paranoia e dividem saque por Total Power!": [
		"Click 'Hire Vex (Free)'. Allies are 100% AI in combat (initiative, max 2 offensive actions), keep private inventories, are immune to hunger/fatigue/paranoia, and split loot by Total Power!",
		"Haz clic en 'Contratar a Vex'. Los aliados son 100% IA en combate (máx. 2 acciones ofensivas), tienen inventario privado, son inmunes a hambre/sueño/paranoia y reparten botín por Total Power.",
		"Cliquez sur 'Recruter Vex'. Les alliés sont 100% IA en combat (max 2 actions offensives), ont un inventaire privé, ignorent faim/fatigue/paranoïa et partagent le butin selon le Total Power !",
		"Klicke 'Vex anheuern'. Verbündete sind im Kampf 100% KI (max. 2 Angriffe), haben privates Inventar, sind immun gegen Hunger/Müdigkeit/Paranoia und teilen Beute nach Total Power!",
		"『ヴェックスを雇う』をクリック。仲間は戦闘100%AI（最大2回攻撃）・所持品非公開・空腹/疲労/発狂無効で、戦利品はTotal Power比で分配されます！",
		"点击“雇佣维克斯”。同伴战斗完全由AI控制（最多2次进攻）、背包私密、免疫饥饿/疲劳/疯狂，并按总战力比例分配战利品！",
		"Нажмите «Нанять Векса». Союзники полностью управляются ИИ (макс. 2 атаки), имеют личный инвентарь, невосприимчивы к голоду/усталости/паранойе и делят лут по Total Power!",
	],
	"Clique em [Contratar Vex (Grátis)]": [
		"Click [Hire Vex (Free)]", "Haz clic en [Contratar a Vex (Gratis)]", "Cliquez sur [Recruter Vex (Gratuit)]",
		"Klicke [Vex anheuern (Gratis)]", "[ヴェックスを雇う (無料)]をクリック", "点击 [雇佣维克斯 (免费)]", "Нажмите [Нанять Векса (Бесплатно)]",
	],
	"Boatos & Mapa da Expedição": [
		"Rumors & Expedition Map", "Rumores y mapa de expedición", "Rumeurs & Carte d'expédition",
		"Gerüchte & Expeditionskarte", "噂と遠征マップ", "传闻与远征地图", "Слухи и карта экспедиции",
	],
	"Agora clique em 'Comprar Boato (-15 g)'. Boatos revelam segredos, monstros e marcam Pontos de Interesse no seu mapa (aba Mapa & Guia [I]).": [
		"Now click 'Buy Rumor (-15 g)'. Rumors reveal secrets, monsters, and mark Points of Interest on your map (Map & Guide tab [I]).",
		"Ahora haz clic en 'Comprar rumor (-15 g)'. Los rumores revelan secretos y marcan puntos de interés en tu mapa.",
		"Cliquez sur 'Acheter rumeur (-15 g)'. Les rumeurs révèlent des secrets et marquent les points d'intérêt sur votre carte.",
		"Klicke nun auf 'Gerücht kaufen (-15 g)'. Gerüchte enthüllen Geheimnisse und markieren Orte auf deiner Karte.",
		"『噂を買う (-15 g)』をクリック。噂は秘密や魔物を暴き、地図タブ[I]に重要地点を記録します。",
		"现在点击“购买传闻 (-15 g)”。传闻会揭示秘密、怪物，并在地图（地图与指南 [I]）上标注兴趣点。",
		"Нажмите «Купить слух (-15 g)». Слухи раскрывают тайны и отмечают точки интереса на карте [I].",
	],
	"Clique em [Comprar Boato (-15 g)]": [
		"Click [Buy Rumor (-15 g)]", "Haz clic en [Comprar rumor (-15 g)]", "Cliquez sur [Acheter rumeur (-15 g)]",
		"Klicke [Gerücht kaufen (-15 g)]", "[噂を買う (-15 g)]をクリック", "点击 [购买传闻 (-15 g)]", "Нажмите [Купить слух (-15 g)]",
	],
	"Sair da Taverna": [
		"Leave Tavern", "Salir de la Taberna", "Quitter la Taverne", "Taverne verlassen", "酒場を出る", "离开酒馆", "Выйти из Таверны",
	],
	"Aliado contratado e Boato registrado! Feche a Taverna para negociar com Vex junto à fogueira.": [
		"Ally hired and Rumor recorded! Close the Tavern to trade with Vex beside the campfire.",
		"¡Aliado contratado y rumor registrado! Cierra la Taberna para negociar con Vex junto a la hoguera.",
		"Allié recruté et rumeur notée ! Fermez la Taverne pour échanger avec Vex près du feu.",
		"Verbündeter angeheuert & Gerücht notiert! Schließe die Taverne, um mit Vex zu handeln.",
		"仲間と噂の準備完了！酒場を閉じて焚き火のそばのヴェックスと取引しましょう。",
		"已雇佣同伴并记录传闻！关闭酒馆，在篝火旁与维克斯交易。",
		"Союзник нанят, слух записан! Закройте Таверну и поторгуйте с Вексом у костра.",
	],
	"Negociação com Aliado": [
		"Trading with an Ally", "Comercio con aliado", "Échanger avec un allié", "Handel mit Verbündetem", "仲間との取引", "与同伴交易", "Торговля с союзником",
	],
	"Aproxime-se de Vex ao lado da fogueira e pressione [E]. Você nunca abre o inventário dos NPCs — mas pode negociar o espólio da partilha de loot (na Cidade ou em fogueiras)!": [
		"Approach Vex by the campfire and press [E]. You never open NPC inventories — but you can trade for their loot share (in City or at campfires)!",
		"Acércate a Vex junto a la hoguera y pulsa [E]. Nunca abres el inventario de NPCs, pero puedes negociar su botín en la Ciudad o hogueras.",
		"Approchez Vex près du feu et appuyez sur [E]. Vous n'ouvrez jamais l'inventaire des PNJ, mais vous pouvez échanger leur butin !",
		"Nähere dich Vex am Feuer und drücke [E]. Du öffnest nie NSC-Inventare — aber du kannst um ihren Beuteanteil handeln!",
		"焚き火横のヴェックスに近づき[E]を押しましょう。NPCの所持品は直接開けませんが、都市や焚き火で戦利品を取引できます！",
		"靠近篝火旁的维克斯按 [E]。你无法直接打开NPC背包，但可以在城市或篝火处交易他们分得的战利品！",
		"Подойдите к Вексу у костра и нажмите [E]. Открывать инвентарь ИИ нельзя, но с ним можно обмениваться добычей!",
	],
	"Vá até Vex [WASD] e pressione [E]": [
		"Go to Vex [WASD] and press [E]", "Ve hacia Vex [WASD] y pulsa [E]", "Allez vers Vex [WASD] et appuyez sur [E]",
		"Geh zu Vex [WASD] und drücke [E]", "ヴェックスへ移動[WASD]して[E]", "用 [WASD] 走向维克斯并按 [E]", "Подойдите к Вексу [WASD] и нажмите [E]",
	],
	"Troca Justa & Auto-Equip IA": [
		"Fair Trade & AI Auto-Equip", "Trueque justo y auto-equipo IA", "Échange équitable & Auto-équipement IA",
		"Fairer Handel & KI-Auto-Ausrüstung", "公正取引＆AI自動装備", "公平交易与AI自动换装", "Честный обмен и автоэкипировка ИИ",
	],
	"Selecione o Elmo de Ferro de Vex à esquerda, marque um item da sua mochila (ou clique em 'Valor Justo' em Ouro) e clique em 'PROPOR COMPRA / TROCA'. Se der uma arma superior, Vex a equipa via IA!": [
		"Select Vex's Iron Helm on the left, pick an item from your bag (or click 'Fair Value' for Gold), and click 'PROPOSE BUY / TRADE'. Give Vex a better weapon and his AI auto-equips it!",
		"Selecciona el Yelmo de Hierro de Vex a la izquierda, elige un objeto (o 'Valor justo' en Oro) y pulsa 'PROPONER COMPRA / TRUEQUE'. ¡Si le das un arma mejor, la equipa solo!",
		"Sélectionnez le Heaume de Fer de Vex à gauche, choisissez un objet (ou 'Juste valeur' en Or) et cliquez sur 'PROPOSER ACHAT / ÉCHANGE'. Il équipe automatiquement une meilleure arme !",
		"Wähle Vex' Eisenhelm links, wähle ein Item (oder 'Fairer Wert' in Gold) und klicke 'KAUF / TAUSCH VORSCHLAGEN'. Bessere Waffen rüstet seine KI automatisch aus!",
		"左からヴェックスの鉄兜を選び、バッグの品（またはゴールドの『適正価格』）を指定して『購入／交換を提案』をクリック！強い武器を渡すとAIが自動装備します！",
		"在左侧选择维克斯的铁盔，勾选背包物品（或点击金币“公平估价”），再点“提议购买/交易”。若给他更强的武器，AI会自动装备！",
		"Выберите Железный шлем Векса слева, отметьте предмет (или нажмите «Честная цена») и нажмите «ПРЕДЛОЖИТЬ ПОКУПКУ / ОБМЕН». Лучшее оружие ИИ наденет сам!",
	],
	"Conclua uma compra ou troca justa com Vex": [
		"Complete a fair buy or trade with Vex", "Completa una compra o trueque justo con Vex", "Concluez un échange équitable avec Vex",
		"Schließe einen fairen Handel mit Vex ab", "ヴェックスとの公正取引を完了する", "与维克斯完成一次公平购买或交易", "Завершите честную сделку с Вексом",
	],
	"Fechar Negociação": [
		"Close Trade", "Cerrar comercio", "Fermer l'échange", "Handel schließen", "取引を閉じる", "关闭交易", "Закрыть торговлю",
	],
	"Negociação fechada! Pressione [Esc] ou clique em 'Fechar' para visitar o Mercador e o Ferreiro.": [
		"Deal done! Press [Esc] or click 'Close' to visit the Merchant & Blacksmith.",
		"¡Trato hecho! Pulsa [Esc] o 'Cerrar' para visitar al Mercader y al Herrero.",
		"Affaire conclue ! Appuyez sur [Esc] ou 'Fermer' pour voir le Marchand et le Forgeron.",
		"Handel abgeschlossen! Drücke [Esc] oder 'Schließen', um Händler & Schmied zu besuchen.",
		"取引成立！[Esc]または『閉じる』で商人と鍛冶屋へ向かいましょう。",
		"交易完成！按 [Esc] 或点击“关闭”，前去拜访商人与铁匠。",
		"Сделка закрыта! Нажмите [Esc] или «Закрыть», чтобы пойти к Торговцу и Кузнецу.",
	],
	"Clique em [Fechar] ou pressione [Esc]": [
		"Click [Close] or press [Esc]", "Haz clic en [Cerrar] o pulsa [Esc]", "Cliquez sur [Fermer] ou appuyez sur [Esc]",
		"Klicke [Schließen] oder drücke [Esc]", "[閉じる]をクリックまたは[Esc]", "点击 [关闭] 或按 [Esc]", "Нажмите [Закрыть] или [Esc]",
	],
	"Mercador, Ferreiro & Baú": [
		"Merchant, Blacksmith & Stash", "Mercader, Herrero y Baúl", "Marchand, Forgeron & Coffre",
		"Händler, Schmied & Truhe", "商人・鍛冶屋・倉庫", "商人、铁匠与仓库", "Торговец, Кузнец и Сундук",
	],
	"Vá até a tenda do Mercador & Ferreiro (nordeste) e pressione [E]. Lá você vende sucata com segurança, repara durabilidade de equipamentos e guarda itens no Baú da Cidade.": [
		"Head to the Merchant & Blacksmith tent (northeast) and press [E]. Safely sell junk, repair gear durability, and store items in the City Stash.",
		"Ve a la tienda del Mercader y Herrero (noreste) y pulsa [E]. Vende chatarra sin riesgo, repara equipo y guarda objetos en el Baúl.",
		"Allez à la tente du Marchand & Forgeron (nord-est) et appuyez sur [E]. Vendez la ferraille sans risque, réparez votre équipement et utilisez le Coffre.",
		"Geh zum Zelt von Händler & Schmied (Nordosten) und drücke [E]. Verkaufe sicher Schrott, repariere Ausrüstung und lagere Items in der Stadttruhe.",
		"北東の商人＆鍛冶屋のテントへ行き[E]を押しましょう。安全なガラクタ売却・装備修理・都市倉庫が利用できます。",
		"前往东北方的商人与铁匠帐篷按 [E]。可安全出售废品、修理装备耐久并将物品存入城市仓库。",
		"Идите к палатке Торговца и Кузнеца (северо-восток) и нажмите [E]. Продавайте хлам, чините броню и храните вещи в Сундуке.",
	],
	"Vá ao Mercador [WASD] e pressione [E]": [
		"Go to the Merchant [WASD] and press [E]", "Ve al Mercader [WASD] y pulsa [E]", "Allez au Marchand [WASD] et appuyez sur [E]",
		"Geh zum Händler [WASD] und drücke [E]", "商人へ移動[WASD]して[E]", "用 [WASD] 去商人处并按 [E]", "Подойдите к Торговцу [WASD] и нажмите [E]",
	],
	"Venda Segura de Sucata": [
		"Safe Junk Selling", "Venta segura de chatarra", "Vente sûre de ferraille", "Sicherer Schrottverkauf", "安全なガラクタ売却", "安全出售废品", "Безопасная продажа хлама",
	],
	"Clique em 'Vender Sucata'. O sistema vende só espólio comum e comida podre (1g), protegendo itens raros, úteis, favoritos, médicos e não-identificados!": [
		"Click 'Sell Junk'. It only sells common scrap and spoiled food (1g), keeping rare, useful, favorited, medical, and unidentified items safe!",
		"Haz clic en 'Vender chatarra'. Solo vende botín común y comida podrida (1g), protegiendo objetos raros, favoritos, médicos y sin identificar.",
		"Cliquez sur 'Vendre ferraille'. Cela ne vend que les rebuts communs et la nourriture avariée (1g), en protégeant tout objet rare ou favori !",
		"Klicke 'Schrott verkaufen'. Verkauft nur gewöhnlichen Schrott und verdorbenes Essen (1g) und schützt seltene, medizinische und Favoriten-Items!",
		"『ガラクタ売却』をクリック。一般的な戦利品と腐った食料(1g)だけを売り、レア・医療・お気に入り・未鑑定品は自動で保護します！",
		"点击“出售废品”。系统仅出售普通杂物和腐坏食物(1g)，自动保护稀有、实用、收藏、医疗及未鉴定物品！",
		"Нажмите «Продать хлам». Продаётся только обычный лом и испорченная еда (1g); редкие, любимые и лечебные вещи защищены!",
	],
	"Clique em [Vender Sucata]": [
		"Click [Sell Junk]", "Haz clic en [Vender chatarra]", "Cliquez sur [Vendre ferraille]", "Klicke [Schrott verkaufen]",
		"[ガラクタ売却]をクリック", "点击 [出售废品]", "Нажмите [Продать хлам]",
	],
	"Ferreiro: Durabilidade & Baú": [
		"Blacksmith: Durability & Stash", "Herrero: Durabilidad y Baúl", "Forgeron : Durabilité & Coffre",
		"Schmied: Haltbarkeit & Truhe", "鍛冶屋：耐久度と倉庫", "铁匠：耐久与仓库", "Кузнец: Прочность и Сундук",
	],
	"Equipamentos desgastam em combate e perdem eficácia abaixo de 50%/25%/5% (ou quebram!). Clique em 'Reparar Escudo' — e lembre-se de guardar reservas no Baú Persistente.": [
		"Gear wears down in combat, losing effectiveness below 50%/25%/5% (or breaking!). Click 'Repair Shield' — and store backups in the Persistent Stash.",
		"El equipo se desgasta en combate y pierde eficacia bajo 50%/25%/5% (¡o se rompe!). Haz clic en 'Reparar escudo' y guarda reservas en el Baúl.",
		"L'équipement s'use au combat sous 50%/25%/5% (ou se brise !). Cliquez sur 'Réparer le bouclier' et gardez des réserves au Coffre.",
		"Ausrüstung nutzt sich im Kampf unter 50%/25%/5% ab (oder bricht!). Klicke 'Schild reparieren' — und lagere Reserven in der Truhe.",
		"装備は戦闘で摩耗し50%/25%/5%未満で弱体化（または破損）します。『盾を修理』をクリック！予備は永続倉庫へ。",
		"装备在战斗中会磨损，低于50%/25%/5%效能下降甚至损坏！点击“修理盾牌”，并记得在永久仓库存放备用装备。",
		"Снаряжение изнашивается в бою ниже 50%/25%/5% (или ломается!). Нажмите «Починить щит» — а запасы храните в Сундуке.",
	],
	"Clique em [Reparar Escudo]": [
		"Click [Repair Shield]", "Haz clic en [Reparar escudo]", "Cliquez sur [Réparer le bouclier]", "Klicke [Schild reparieren]",
		"[盾を修理]をクリック", "点击 [修理盾牌]", "Нажмите [Починить щит]",
	],
	"Sair do Mercador": [
		"Leave Merchant", "Salir del Mercader", "Quitter le Marchand", "Händler verlassen", "商人を閉じる", "离开商人", "Выйти от Торговца",
	],
	"Equipamento reparado! Feche a janela e fale com o Ancião Kaelen (sudoeste).": [
		"Gear repaired! Close the window and speak with Elder Kaelen (southwest).",
		"¡Equipo reparado! Cierra la ventana y habla con el Anciano Kaelen (suroeste).",
		"Équipement réparé ! Fermez la fenêtre et parlez à l'Ancien Kaelen (sud-ouest).",
		"Ausrüstung repariert! Schließe das Fenster und sprich mit dem Ältesten Kaelen (Südwesten).",
		"修理完了！画面を閉じて南西の長老カエレンに話しかけましょう。",
		"装备已修理！关闭窗口，前往西南方与长老凯伦交谈。",
		"Снаряжение починено! Закройте окно и поговорите со Старейшиной Каэленом (юго-запад).",
	],
	"Ancião Kaelen & Santuário": [
		"Elder Kaelen & Sanctuary", "Anciano Kaelen y Santuario", "Ancien Kaelen & Sanctuaire",
		"Ältester Kaelen & Heiligtum", "長老カエレンと聖域", "长老凯伦与圣殿", "Старейшина Каэлен и Святилище",
	],
	"Vá até o Ancião Kaelen (sudoeste) e pressione [E] para aprender sobre os Caminhos do Ancião, o Ciclo de 7 Dias, Permadeath e a Catedral.": [
		"Walk to Elder Kaelen (southwest) and press [E] to learn about Elder's Paths, the 7-Day Cycle, Permadeath, and the Cathedral.",
		"Ve hacia el Anciano Kaelen (suroeste) y pulsa [E] para conocer los Caminos del Anciano, el Ciclo de 7 Días, Permadeath y la Catedral.",
		"Allez voir l'Ancien Kaelen (sud-ouest) et appuyez sur [E] pour découvrir les Voies de l'Ancien, le Cycle de 7 Jours, la Mort permanente et la Cathédrale.",
		"Geh zum Ältesten Kaelen (Südwesten) und drücke [E], um mehr über Pfade des Ältesten, 7-Tage-Zyklus, Permadeath und Kathedrale zu erfahren.",
		"南西の長老カエレンへ行き[E]を押し、長老の道・7日周期・パーマデス・大聖堂について学びましょう。",
		"前往西南方找长老凯伦按 [E]，了解长老之路、7日轮回、永久死亡与大教堂。",
		"Подойдите к Старейшине Каэлену (юго-запад) и нажмите [E], чтобы узнать о Путях, 7-дневном цикле, перманентной смерти и Соборе.",
	],
	"Vá até Kaelen [WASD] e pressione [E]": [
		"Go to Kaelen [WASD] and press [E]", "Ve hacia Kaelen [WASD] y pulsa [E]", "Allez voir Kaelen [WASD] et appuyez sur [E]",
		"Geh zu Kaelen [WASD] und drücke [E]", "カエレンへ移動[WASD]して[E]", "用 [WASD] 走向凯伦并按 [E]", "Подойдите к Каэлену [WASD] и нажмите [E]",
	],
	"Caminho do Ancião, 7 Dias & Permadeath": [
		"Elder's Path, 7 Days & Permadeath", "Camino del Anciano, 7 Días y Permadeath", "Voie de l'Ancien, 7 Jours & Mort permanente",
		"Pfad des Ältesten, 7 Tage & Permadeath", "長老の道・7日周期・パーマデス", "长老之路、7日与永久死亡", "Путь Старейшины, 7 дней и Перманентная смерть",
	],
	"Clique em 'Selar Nível 1 (80 g)'. A escolha é irreversível (Nv 1–5). No Labirinto você tem 7 dias (336 turnos) até o Portal puxá-lo de volta; mortes são permanentes (Cemitério) e amputações curam na Catedral!": [
		"Click 'Seal Level 1 (80 g)'. Your choice is irreversible (Lv 1–5). Inside the Labyrinth you have 7 days (336 turns) until the Portal pulls you back; deaths are permanent (Cemetery) and amputations heal at the Cathedral!",
		"Haz clic en 'Sellar Nivel 1 (80 g)'. La elección es irreversible (Nv 1–5). En el Laberinto tienes 7 días (336 turnos); las muertes son permanentes y las amputaciones se curan en la Catedral.",
		"Cliquez sur 'Sceller Niveau 1 (80 g)'. Ce choix est irréversible (Niv 1–5). Dans le Labyrinthe vous avez 7 jours (336 tours) ; la mort est permanente et les amputations se soignent à la Cathédrale !",
		"Klicke 'Stufe 1 versiegeln (80 g)'. Die Wahl ist unumkehrbar (St. 1–5). Im Labyrinth hast du 7 Tage (336 Züge); Tode sind dauerhaft (Friedhof) und Amputationen heilen in der Kathedrale!",
		"『レベル1を封印 (80 g)』をクリック。選択は不可逆(Lv1–5)です。迷宮は7日間(336ターン)で強制帰還、死は永久(墓地)、部位欠損は大聖堂で治療できます！",
		"点击“封印1级 (80 g)”。此选择不可逆（1–5级）。迷宫内限时7天（336回合），死亡永久生效（墓地），断肢需在大教堂治愈！",
		"Нажмите «Запечатать Ур. 1 (80 g)». Выбор необратим (Ур. 1–5). В Лабиринте у вас 7 дней (336 ходов); смерть навсегда (Кладбище), а ампутации лечат в Соборе!",
	],
	"Clique em [Selar Nível 1 (80 g)]": [
		"Click [Seal Level 1 (80 g)]", "Haz clic en [Sellar Nivel 1 (80 g)]", "Cliquez sur [Sceller Niveau 1 (80 g)]",
		"Klicke [Stufe 1 versiegeln (80 g)]", "[レベル1を封印 (80 g)]をクリック", "点击 [封印1级 (80 g)]", "Нажмите [Запечатать Ур. 1 (80 g)]",
	],
	"Juramento Selado": [
		"Oath Sealed", "Juramento sellado", "Serment scellé", "Eid besiegelt", "誓いを封印", "誓言已立", "Клятва запечатана",
	],
	"Você domina todas as mecânicas do jogo! Feche a janela e caminhe até o Portão da Cidade ao norte.": [
		"You've mastered every mechanic! Close the window and walk to the City Gate to the north.",
		"¡Ya dominas todas las mecánicas! Cierra la ventana y camina hasta la Puerta de la Ciudad al norte.",
		"Vous maîtrisez toutes les mécaniques ! Fermez la fenêtre et marchez vers la Porte de la Cité au nord.",
		"Du beherrschst alle Mechaniken! Schließe das Fenster und geh zum Stadttor im Norden.",
		"すべてのシステムを習得しました！画面を閉じて北の都市門へ向かいましょう。",
		"你已掌握游戏的全部机制！关闭窗口，向北走向城市大门。",
		"Вы освоили все механики игры! Закройте окно и идите к Городским вратам на севере.",
	],
	"Portão da Cidade — Pronto para Jogar!": [
		"City Gate — Ready to Play!", "Puerta de la Ciudad — ¡Listo para jugar!", "Porte de la Cité — Prêt à jouer !",
		"Stadttor — Bereit zum Spielen!", "都市の門 — 冒険の準備完了！", "城市大门 — 准备就绪！", "Городские врата — Готово к игре!",
	],
	"Aproxime-se do Portão ao norte e pressione [E] para concluir o tutorial completo e iniciar sua jornada livre na Cidade Refúgio!": [
		"Approach the northern Gate and press [E] to finish the full tutorial and begin your free journey in Refuge City!",
		"Acércate a la Puerta al norte y pulsa [E] para completar el tutorial y comenzar tu viaje libre en Ciudad Refugio.",
		"Approchez la Porte au nord et appuyez sur [E] pour terminer le tutoriel et débuter votre aventure dans la Cité Refuge !",
		"Nähere dich dem Nordtor und drücke [E], um das Tutorial abzuschließen und frei in der Zufluchtsstadt zu starten!",
		"北の門に近づき[E]を押してチュートリアルを完了し、避難都市での自由な冒険を始めましょう！",
		"走近北侧大门按 [E] 完成完整教程，在避难城开启你的自由冒险！",
		"Подойдите к северным Вратам и нажмите [E], чтобы завершить обучение и начать путь в Городе-Убежище!",
	],
	"Vá até o Portão [WASD] e pressione [E]": [
		"Go to the Gate [WASD] and press [E]", "Ve a la Puerta [WASD] y pulsa [E]", "Allez à la Porte [WASD] et appuyez sur [E]",
		"Geh zum Tor [WASD] und drücke [E]", "門へ移動[WASD]して[E]", "用 [WASD] 走向大门并按 [E]", "Подойдите к Вратам [WASD] и нажмите [E]",
	],
}

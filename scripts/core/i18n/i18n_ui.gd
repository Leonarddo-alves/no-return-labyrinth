class_name I18nUI
extends RefCounted
## Dicionário de interface, menus, HUD, Cidade, Combate, Inventário e Modais.
## Formato: "Chave PT-BR": [en, es, fr, de, ja, zh_CN, ru]

const ENTRIES := {
	# --- Tela de Título ---
	"RPG tático sombrio por turnos  ·  Ciclo de 7 dias  ·  Permadeath": [
		"Dark turn-based tactical RPG  ·  7-day cycle  ·  Permadeath",
		"RPG táctico oscuro por turnos  ·  Ciclo de 7 días  ·  Muerte permanente",
		"RPG tactique sombre au tour par tour  ·  Cycle de 7 jours  ·  Mort permanente",
		"Düsteres rundenbasiertes Taktik-RPG  ·  7-Tage-Zyklus  ·  Permadeath",
		"ダークファンタジー・ターン制タクティカルRPG  ·  7日周期  ·  パーマデス",
		"暗黑回合制战术RPG  ·  7日轮回  ·  永久死亡",
		"Тёмная пошаговая тактическая RPG  ·  7-дневный цикл  ·  Перманентная смерть",
	],
	"NOVO JOGO": [
		"NEW GAME", "NUEVA PARTIDA", "NOUVELLE PARTIE", "NEUES SPIEL", "ニューゲーム", "新游戏", "НОВАЯ ИГРА",
	],
	"CONTINUAR": [
		"CONTINUE", "CONTINUAR", "CONTINUER", "FORTSETZEN", "コンティニュー", "继续游戏", "ПРОДОЛЖИТЬ",
	],
	"Nenhuma expedição salva": [
		"No saved expedition", "Sin expedición guardada", "Aucune expédition sauvegardée",
		"Keine gespeicherte Expedition", "セーブデータなし", "无已保存的远征", "Нет сохранённой экспедиции",
	],
	"REJOGAR TUTORIAL": [
		"REPLAY TUTORIAL", "REPETIR TUTORIAL", "REJOUER LE TUTORIEL", "TUTORIAL WIEDERHOLEN",
		"チュートリアルを再プレイ", "重玩教程", "ПОВТОРИТЬ ОБУЧЕНИЕ",
	],
	"Rejoga o tutorial completo (Caverna + Superfície) sem alterar seu save principal.": [
		"Replays the full tutorial (Cave + Surface) without altering your main save.",
		"Repite el tutorial completo (Cueva + Superficie) sin alterar tu partida principal.",
		"Rejoue le tutoriel complet (Caverne + Surface) sans modifier votre sauvegarde principale.",
		"Spielt das komplette Tutorial (Höhle + Oberfläche) erneut, ohne deinen Hauptspielstand zu ändern.",
		"メインセーブを変更せずに完全チュートリアル（洞窟＋地上）を再プレイします。",
		"重玩完整教程（洞窟＋地表），不会覆盖你的主存档。",
		"Повторить полное обучение (Пещера + Поверхность), не затрагивая основное сохранение.",
	],
	"TUTORIAL DA SUPERFÍCIE": [
		"SURFACE TUTORIAL", "TUTORIAL DE SUPERFICIE", "TUTORIEL DE LA SURFACE", "OBERFLÄCHEN-TUTORIAL",
		"地上チュートリアル", "地表教程", "ОБУЧЕНИЕ НА ПОВЕРХНОСТИ",
	],
	"Abre diretamente o tutorial separado da Superfície (Inventário, Aliados IA, Negociação, Mercado e Santuário).": [
		"Opens the standalone Surface tutorial (Inventory, AI Allies, Trading, Market & Sanctuary).",
		"Abre directamente el tutorial de la Superficie (Inventario, Aliados IA, Comercio, Mercado y Santuario).",
		"Ouvre directement le tutoriel de la Surface (Inventaire, Alliés IA, Échange, Marché et Sanctuaire).",
		"Öffnet direkt das Oberflächen-Tutorial (Inventar, KI-Verbündete, Handel, Markt & Heiligtum).",
		"地上チュートリアル（インベントリ・AI仲間・取引・市場・聖域）を直接開きます。",
		"直接进入独立的地表教程（背包、AI同伴、交易、市场与圣殿）。",
		"Открыть отдельное обучение на Поверхности (Инвентарь, ИИ-союзники, Торговля, Рынок и Святилище).",
	],
	"CONFIGURAÇÕES": [
		"SETTINGS", "AJUSTES", "PARAMÈTRES", "EINSTELLUNGEN", "設定", "设置", "НАСТРОЙКИ",
	],
	"CRÉDITOS": [
		"CREDITS", "CRÉDITOS", "CRÉDITS", "CREDITS", "クレジット", "制作人员", "ТИТРЫ",
	],
	"SAIR": [
		"EXIT", "SALIR", "QUITTER", "BEENDEN", "終了", "退出", "ВЫХОД",
	],
	"Idioma": [
		"Language", "Idioma", "Langue", "Sprache", "言語", "语言", "Язык",
	],
	"IDIOMA": [
		"LANGUAGE", "IDIOMA", "LANGUE", "SPRACHE", "言語", "语言", "ЯЗЫК",
	],
	"DEMO v0.1  ·  Criado por Leonardo Borges Alves": [
		"DEMO v0.1  ·  Created by Leonardo Borges Alves",
		"DEMO v0.1  ·  Creado por Leonardo Borges Alves",
		"DÉMO v0.1  ·  Créé par Leonardo Borges Alves",
		"DEMO v0.1  ·  Erstellt von Leonardo Borges Alves",
		"DEMO v0.1  ·  制作: Leonardo Borges Alves",
		"DEMO v0.1  ·  作者：Leonardo Borges Alves",
		"DEMO v0.1  ·  Создано Leonardo Borges Alves",
	],
	"CRÉDITOS & CONTROLES": [
		"CREDITS & CONTROLS", "CRÉDITOS Y CONTROLES", "CRÉDITS & CONTRÔLES", "CREDITS & STEUERUNG",
		"クレジット＆操作方法", "制作人员与操作", "ТИТРЫ И УПРАВЛЕНИЕ",
	],
	"Fechar (Esc)": [
		"Close (Esc)", "Cerrar (Esc)", "Fermer (Esc)", "Schließen (Esc)", "閉じる (Esc)", "关闭 (Esc)", "Закрыть (Esc)",
	],
	"Fechar": [
		"Close", "Cerrar", "Fermer", "Schließen", "閉じる", "关闭", "Закрыть",
	],
	"Áudio": [
		"Audio", "Audio", "Audio", "Audio", "オーディオ", "音频", "Аудио",
	],
	"Vídeo": [
		"Video", "Vídeo", "Vidéo", "Video", "ビデオ", "视频", "Видео",
	],
	"Jogabilidade": [
		"Gameplay", "Jugabilidad", "Gameplay", "Gameplay", "ゲームプレイ", "游戏玩法", "Геймплей",
	],
	"Salvar e Fechar": [
		"Save & Close", "Guardar y cerrar", "Enregistrer et fermer", "Speichern & Schließen",
		"保存して閉じる", "保存并关闭", "Сохранить и закрыть",
	],
	"Volume Geral (Master)": [
		"Master Volume", "Volumen general (Master)", "Volume principal (Master)", "Gesamtlautstärke (Master)",
		"マスター音量", "主音量", "Общая громкость",
	],
	"Volume Música (Music)": [
		"Music Volume", "Volumen de música", "Volume de la musique", "Musiklautstärke",
		"BGM音量", "音乐音量", "Громкость музыки",
	],
	"Volume Efeitos (SFX)": [
		"SFX Volume", "Volumen de efectos (SFX)", "Volume des effets (SFX)", "Effektlautstärke (SFX)",
		"効果音音量", "音效音量", "Громкость эффектов",
	],
	"Modo Tela Cheia": [
		"Fullscreen Mode", "Modo pantalla completa", "Mode plein écran", "Vollbildmodus",
		"フルスクリーン", "全屏模式", "Полноэкранный режим",
	],
	"Alterna entre Tela Cheia e Janela (1280×720).": [
		"Switches between Fullscreen and Windowed (1280×720).",
		"Alterna entre pantalla completa y ventana (1280×720).",
		"Bascule entre plein écran et mode fenêtré (1280×720).",
		"Wechselt zwischen Vollbild und Fenstermodus (1280×720).",
		"フルスクリーンとウィンドウ表示（1280×720）を切り替えます。",
		"在全屏和窗口模式（1280×720）之间切换。",
		"Переключает полноэкранный и оконный режим (1280×720).",
	],
	"Sincronização Vertical (V-Sync)": [
		"Vertical Sync (V-Sync)", "Sincronización vertical (V-Sync)", "Synchronisation verticale (V-Sync)",
		"Vertikale Synchronisation (V-Sync)", "垂直同期 (V-Sync)", "垂直同步 (V-Sync)", "Вертикальная синхронизация (V-Sync)",
	],
	"Evita cortes na imagem sincronizando quadros com o monitor.": [
		"Prevents screen tearing by syncing frames with your monitor.",
		"Evita cortes de imagen sincronizando fotogramas con el monitor.",
		"Évite le déchirement d'image en synchronisant les images avec l'écran.",
		"Verhindert Tearing durch Synchronisation mit dem Monitor.",
		"画面のティアリングを防ぎ、モニターと同期します。",
		"将帧率与显示器同步以防止画面撕裂。",
		"Предотвращает разрывы изображения синхронизацией с монитором.",
	],
	"Brilho": [
		"Brightness", "Brillo", "Luminosité", "Helligkeit", "明るさ", "亮度", "Яркость",
	],
	"Ativar Tutorial da Superfície": [
		"Enable Surface Tutorial", "Activar tutorial de superficie", "Activer le tutoriel de surface",
		"Oberflächen-Tutorial aktivieren", "地上チュートリアルを有効化", "启用地表教程", "Включить обучение на поверхности",
	],
	"Mantém o tutorial guiado com o Ancião Kaelen e dicas na Caverna.": [
		"Keeps the guided tutorial with Elder Kaelen and Cave tips active.",
		"Mantiene activo el tutorial guiado con el Anciano Kaelen y consejos en la Cueva.",
		"Conserve le tutoriel guidé avec l'Ancien Kaelen et les conseils dans la Caverne.",
		"Hält das geführte Tutorial mit dem Ältesten Kaelen und Höhlentipps aktiv.",
		"長老カエレンのガイドと洞窟のヒントを有効にします。",
		"保持长老凯伦的引导教程及洞窟提示开启。",
		"Сохраняет обучение со Старейшиной Каэленом и подсказки в Пещере.",
	],
	"Auto-ataque em Combate": [
		"Auto-Attack in Combat", "Ataque automático en combate", "Attaque automatique en combat",
		"Auto-Angriff im Kampf", "戦闘オート攻撃", "战斗自动攻击", "Автоатака в бою",
	],
	"Ativa ataques básicos automáticos fora do combate de treino.": [
		"Enables automatic basic attacks outside training combat.",
		"Activa ataques básicos automáticos fuera del combate de entrenamiento.",
		"Active les attaques de base automatiques hors entraînement.",
		"Aktiviert automatische Basisangriffe außerhalb des Trainingskampfes.",
		"訓練戦以外で基本攻撃を自動で実行します。",
		"在非训练战斗中启用自动基础攻击。",
		"Включает автоматические базовые атаки вне учебного боя.",
	],
	"NO RETURN: LABYRINTH — DEMO v0.1\n\nCriação, Game Design, Direção de Arte e Programação:\nLeonardo Borges Alves\n\nMotor: Godot Engine 4.7\n\nCONTEÚDO DA DEMO:\n• Tutorial interativo completo (Caverna + Superfície)\n• Cidade Refúgio, Taverna, Santuário, Mercador, Ferreiro e Baú\n• Grupo de até 4 integrantes (3 NPCs controlados por IA + Negociação)\n• Andar 1: Cavernas dos Goblins + Chefe Cérbero\n• Andar 2: Floresta Sombria + Chefe Wyvern Noturno\n\nCONTROLES: WASD/Setas (Mover) · E (Interagir) · I/TAB (Inventário) · B (Mochila) · F (Fogueira) · R (Descansar) · Q (Poção) · M (Mapa) · Esc (Pausa)": [
		"NO RETURN: LABYRINTH — DEMO v0.1\n\nCreation, Game Design, Art Direction & Programming:\nLeonardo Borges Alves\n\nEngine: Godot Engine 4.7\n\nDEMO CONTENT:\n• Complete interactive tutorial (Cave + Surface)\n• Refuge City, Tavern, Sanctuary, Merchant, Blacksmith & Stash\n• Party of up to 4 (3 AI-controlled NPC allies + Fair Trading)\n• Floor 1: Goblin Caves + Boss Cerberus\n• Floor 2: Dark Forest + Boss Night Wyvern\n\nCONTROLS: WASD/Arrows (Move) · E (Interact) · I/TAB (Inventory) · B (Drop/Pick Bag) · F (Campfire) · R (Rest) · Q (Potion) · M (Map) · Esc (Pause)",
		"NO RETURN: LABYRINTH — DEMO v0.1\n\nCreación, Diseño, Dirección de Arte y Programación:\nLeonardo Borges Alves\n\nMotor: Godot Engine 4.7\n\nCONTENIDO DE LA DEMO:\n• Tutorial interactivo completo (Cueva + Superficie)\n• Ciudad Refugio, Taberna, Santuario, Mercader, Herrero y Baúl\n• Grupo de hasta 4 (3 aliados NPC por IA + Comercio justo)\n• Piso 1: Cuevas de los Goblins + Jefe Cerbero\n• Piso 2: Bosque Sombrío + Jefe Wyvern Nocturno\n\nCONTROLES: WASD/Flechas (Mover) · E (Interactuar) · I/TAB (Inventario) · B (Mochila) · F (Hoguera) · R (Descansar) · Q (Poción) · M (Mapa) · Esc (Pausa)",
		"NO RETURN: LABYRINTH — DÉMO v0.1\n\nCréation, Game Design, Direction Artistique & Programmation :\nLeonardo Borges Alves\n\nMoteur : Godot Engine 4.7\n\nCONTENU DE LA DÉMO :\n• Tutoriel interactif complet (Caverne + Surface)\n• Cité Refuge, Taverne, Sanctuaire, Marchand, Forgeron et Coffre\n• Groupe jusqu'à 4 (3 alliés PNJ par IA + Échange équitable)\n• Étage 1 : Cavernes des Gobelins + Boss Cerbère\n• Étage 2 : Forêt Sombre + Boss Wyverne Nocturne\n\nCONTRÔLES : WASD/Flèches (Bouger) · E (Interagir) · I/TAB (Inventaire) · B (Sac) · F (Feu de camp) · R (Repos) · Q (Potion) · M (Carte) · Esc (Pause)",
		"NO RETURN: LABYRINTH — DEMO v0.1\n\nKonzept, Game Design, Art Direction & Programmierung:\nLeonardo Borges Alves\n\nEngine: Godot Engine 4.7\n\nDEMO-INHALT:\n• Komplettes interaktives Tutorial (Höhle + Oberfläche)\n• Zufluchtsstadt, Taverne, Heiligtum, Händler, Schmied & Truhe\n• Gruppe bis 4 (3 KI-gesteuerte NSC-Verbündete + Fairer Handel)\n• Ebene 1: Goblinhöhlen + Boss Zerberus\n• Ebene 2: Dunkelwald + Boss Nacht-Wyvern\n\nSTEUERUNG: WASD/Pfeile (Bewegen) · E (Interagieren) · I/TAB (Inventar) · B (Rucksack) · F (Lagerfeuer) · R (Rast) · Q (Trank) · M (Karte) · Esc (Pause)",
		"NO RETURN: LABYRINTH — DEMO v0.1\n\n企画・ゲームデザイン・アートディレクション・プログラム:\nLeonardo Borges Alves\n\nエンジン: Godot Engine 4.7\n\n体験版の内容:\n• 完全インタラクティブ・チュートリアル（洞窟＋地上）\n• 避難都市、酒場、聖域、商人、鍛冶屋、倉庫\n• 最大4人パーティ（AI制御NPC仲間3人＋公正取引）\n• 第1層：ゴブリン洞窟＋ボス・ケルベロス\n• 第2層：暗黒の森＋ボス・ナイトワイバーン\n\n操作: WASD/矢印(移動) · E(調べる) · I/TAB(所持品) · B(バッグ) · F(焚き火) · R(休息) · Q(回復薬) · M(地図) · Esc(ポーズ)",
		"NO RETURN: LABYRINTH — 试玩版 v0.1\n\n创作、游戏设计、美术指导与程序：\nLeonardo Borges Alves\n\n引擎：Godot Engine 4.7\n\n试玩版内容：\n• 完整互动教程（洞窟＋地表）\n• 避难城、酒馆、圣殿、商人、铁匠与仓库\n• 最多4人小队（3名AI控制NPC同伴＋公平交易）\n• 第1层：哥布林洞窟＋Boss 地狱犬\n• 第2层：暗黑森林＋Boss 夜翼飞龙\n\n操作：WASD/方向键(移动) · E(交互) · I/TAB(背包) · B(放下/拾起背包) · F(篝火) · R(休息) · Q(药水) · M(地图) · Esc(暂停)",
		"NO RETURN: LABYRINTH — ДЕМО v0.1\n\nАвтор, геймдизайн, арт-дирекшен и программирование:\nLeonardo Borges Alves\n\nДвижок: Godot Engine 4.7\n\nСОДЕРЖАНИЕ ДЕМО:\n• Полное интерактивное обучение (Пещера + Поверхность)\n• Город-Убежище, Таверна, Святилище, Торговец, Кузнец и Сундук\n• Отряд до 4 героев (3 ИИ-союзника + Честный обмен)\n• Этаж 1: Пещеры гоблинов + Босс Цербер\n• Этаж 2: Тёмный лес + Босс Ночной Виверн\n\nУПРАВЛЕНИЕ: WASD/Стрелки (Движение) · E (Взаимод.) · I/TAB (Инвентарь) · B (Рюкзак) · F (Костёр) · R (Отдых) · Q (Зелье) · M (Карта) · Esc (Пауза)",
	],

	# --- Menu de Pausa ---
	"PAUSA": [
		"PAUSED", "PAUSA", "PAUSE", "PAUSE", "ポーズ", "暂停", "ПАУЗА",
	],
	"Ataque Automático (Combate)": [
		"Auto-Attack (Combat)", "Ataque automático (Combate)", "Attaque auto (Combat)", "Auto-Angriff (Kampf)",
		"オート攻撃（戦闘）", "自动攻击（战斗）", "Автоатака (Бой)",
	],
	"Comida Automática (Fora de Combate)": [
		"Auto-Eat (Out of Combat)", "Comida automática (Fuera de combate)", "Repas auto (Hors combat)",
		"Auto-Essen (Außerhalb des Kampfes)", "自動食事（非戦闘時）", "自动进食（非战斗）", "Автоеда (Вне боя)",
	],
	"Limiar de Fome": [
		"Hunger Threshold", "Umbral de hambre", "Seuil de faim", "Hungerschwelle", "空腹しきい値", "饥饿阈值", "Порог голода",
	],
	"Permitir comida arriscada (Nojo / Estragada / Monstro)": [
		"Allow risky food (Disgust / Spoiled / Monster)", "Permitir comida riesgosa (Asco / Podrida / Monstruo)",
		"Autoriser nourriture risquée (Dégoût / Avariée / Monstre)", "Riskantes Essen erlauben (Ekel / Verdorben / Monster)",
		"危険な食事を許可（嫌悪／腐敗／魔物肉）", "允许高风险食物（厌恶/腐坏/魔物肉）", "Разрешить рискованную еду (Отвращение / Испорчена / Монстр)",
	],
	"Auto-Ataque mira a maior % de acerto e pausa em telégrafos, HP < 35%, amputação ou arma < 5%. Auto-Comida prioriza Frescas próximas de vencer.": [
		"Auto-Attack targets highest hit % and pauses on telegraphs, HP < 35%, amputation, or weapon < 5%. Auto-Eat prioritizes Fresh food close to expiring.",
		"Auto-Ataque apunta al mayor % de acierto y pausa ante telegrafiados, HP < 35%, amputación o arma < 5%. Auto-Comida prioriza comida fresca por vencer.",
		"L'attaque auto vise le meilleur % et met en pause sur télégraphes, PV < 35%, amputation ou arme < 5%. Le repas auto privilégie le frais bientôt périmé.",
		"Auto-Angriff zielt auf höchste Trefferchance und pausiert bei Telegrafen, LP < 35%, Amputation oder Waffe < 5%. Auto-Essen bevorzugt frische Nahrung.",
		"オート攻撃は最高命中部位を狙い、予告技・HP35%未満・部位欠損・武器5%未満で停止します。自動食事は期限間近の新鮮な食料を優先します。",
		"自动攻击优先瞄准最高命中部位，遇蓄力预警、生命<35%、断肢或武器<5%时暂停。自动进食优先即将过期的新鲜食物。",
		"Автоатака бьёт по самой уязвимой части и ставит паузу при телеграфе, HP < 35%, ампутации или оружии < 5%. Автоеда выбирает свежую еду у срока.",
	],
	"CONTROLES RÁPIDOS": [
		"QUICK CONTROLS", "CONTROLES RÁPIDOS", "CONTRÔLES RAPIDES", "SCHNELLSTEUERUNG", "クイック操作", "快捷操作", "БЫСТРОЕ УПРАВЛЕНИЕ",
	],
	"WASD / Setas: Mover   ·   E: Interagir   ·   I / TAB: Inventário & Equipamentos\nB: Largar/Recolher Mochila   ·   F: Acender Fogueira   ·   R: Descansar\nQ: Poção   ·   G: Giz no chão   ·   M: Minimapa   ·   Espaço: Passar Turno": [
		"WASD / Arrows: Move   ·   E: Interact   ·   I / TAB: Inventory & Equipment\nB: Drop/Pick Up Bag   ·   F: Light Campfire   ·   R: Rest\nQ: Potion   ·   G: Chalk Mark   ·   M: Minimap   ·   Space: End Turn",
		"WASD / Flechas: Mover   ·   E: Interactuar   ·   I / TAB: Inventario y Equipo\nB: Soltar/Recoger Mochila   ·   F: Encender Hoguera   ·   R: Descansar\nQ: Poción   ·   G: Tiza   ·   M: Minimapa   ·   Espacio: Pasar Turno",
		"WASD / Flèches : Bouger   ·   E : Interagir   ·   I / TAB : Inventaire & Équipement\nB : Poser/Prendre Sac   ·   F : Feu de camp   ·   R : Repos\nQ : Potion   ·   G : Craie   ·   M : Minicarte   ·   Espace : Fin du tour",
		"WASD / Pfeile: Bewegen   ·   E: Interagieren   ·   I / TAB: Inventar & Ausrüstung\nB: Rucksack ablegen/nehmen   ·   F: Lagerfeuer   ·   R: Rasten\nQ: Trank   ·   G: Kreide   ·   M: Minikarte   ·   Leertaste: Zug beenden",
		"WASD / 矢印: 移動   ·   E: 調べる   ·   I / TAB: インベントリ＆装備\nB: バッグを置く/拾う   ·   F: 焚き火   ·   R: 休息\nQ: ポーション   ·   G: チョーク印   ·   M: ミニマップ   ·   Space: ターン終了",
		"WASD / 方向键：移动   ·   E：交互   ·   I / TAB：背包与装备\nB：放下/拾起背包   ·   F：点燃篝火   ·   R：休息\nQ：药水   ·   G：粉笔标记   ·   M：小地图   ·   空格：结束回合",
		"WASD / Стрелки: Движение   ·   E: Взаимод.   ·   I / TAB: Инвентарь и Снаряжение\nB: Сбросить/Взять рюкзак   ·   F: Костёр   ·   R: Отдых\nQ: Зелье   ·   G: Мел   ·   M: Миникарта   ·   Пробел: Конец хода",
	],
	"CONTINUAR  (Esc)": [
		"RESUME  (Esc)", "CONTINUAR  (Esc)", "REPRENDRE  (Esc)", "FORTSETZEN  (Esc)", "再開  (Esc)", "继续游戏  (Esc)", "ПРОДОЛЖИТЬ  (Esc)",
	],
	"REINICIAR RUN": [
		"RESTART RUN", "REINICIAR PARTIDA", "REDÉMARRER LA RUN", "RUN NEUSTARTEN", "ランをやり直す", "重新开始本局", "НАЧАТЬ ЗАНОВО",
	],
	"VOLTAR AO MENU INICIAL": [
		"BACK TO MAIN MENU", "VOLVER AL MENÚ PRINCIPAL", "RETOUR AU MENU PRINCIPAL", "ZURÜCK ZUM HAUPTMENÜ",
		"タイトルメニューへ戻る", "返回主菜单", "В ГЛАВНОЕ МЕНЮ",
	],
	"Ligado": [
		"On", "Activado", "Activé", "Ein", "オン", "开启", "Вкл",
	],
	"Desligado": [
		"Off", "Desactivado", "Désactivé", "Aus", "オフ", "关闭", "Выкл",
	],

	# --- Tela de Criação de Expedição ---
	"CRIAÇÃO DE EXPEDIÇÃO": [
		"EXPEDITION CREATION", "CREACIÓN DE EXPEDICIÓN", "CRÉATION D'EXPÉDITION", "EXPEDITIONSERSTELLUNG",
		"遠征メンバー作成", "创建远征", "СОЗДАНИЕ ЭКСПЕДИЦИИ",
	],
	"Escolha dificuldade, raça e classe base · Bônus raciais somados automaticamente à classe": [
		"Choose difficulty, race, and base class · Racial bonuses are automatically added to your class",
		"Elige dificultad, raza y clase base · Los bonos raciales se suman automáticamente",
		"Choisissez difficulté, race et classe de base · Bonus raciaux appliqués automatiquement",
		"Wähle Schwierigkeit, Volk und Basisklasse · Volksboni werden automatisch addiert",
		"難易度・種族・基本クラスを選択 · 種族ボーナスはクラスに自動加算されます",
		"选择难度、种族与基础职业 · 种族加成自动叠加至职业属性",
		"Выберите сложность, расу и класс · Расовые бонусы добавляются автоматически",
	],
	"DIFICULDADE": [
		"DIFFICULTY", "DIFICULTAD", "DIFFICULTÉ", "SCHWIERIGKEIT", "難易度", "难度", "СЛОЖНОСТЬ",
	],
	"RAÇA": [
		"RACE", "RAZA", "RACE", "VOLK", "種族", "种族", "РАСА",
	],
	"CLASSE BASE": [
		"BASE CLASS", "CLASE BASE", "CLASSE DE BASE", "BASISKLASSE", "基本クラス", "基础职业", "БАЗОВЫЙ КЛАСС",
	],
	"Voltar": [
		"Back", "Volver", "Retour", "Zurück", "戻る", "返回", "Назад",
	],
	"INICIAR EXPEDIÇÃO": [
		"START EXPEDITION", "INICIAR EXPEDICIÓN", "LANCER L'EXPÉDITION", "EXPEDITION STARTEN",
		"遠征を開始", "开始远征", "НАЧАТЬ ЭКСПЕДИЦИЮ",
	],
	"ENTRAR NA CIDADE": [
		"ENTER CITY", "ENTRAR EN LA CIUDAD", "ENTRER DANS LA CITÉ", "STADT BETRETEN",
		"都市へ入る", "进入城市", "ВОЙТИ В ГОРОД",
	],
	"Recomendada": [
		"Recommended", "Recomendada", "Recommandée", "Empfohlen", "おすすめ", "推荐", "Рекомендуется",
	],

	# --- Tela de Fim / Morte / Fim da Demo ---
	"FIM DO 7º DIA": [
		"END OF DAY 7", "FIN DEL DÍA 7", "FIN DU 7E JOUR", "ENDE VON TAG 7", "7日目の終わり", "第7日结束", "КОНЕЦ 7-ГО ДНЯ",
	],
	"Fim do 7º Dia — O Portal puxou você de volta à superfície.": [
		"End of Day 7 — The Portal pulled you back to the surface.",
		"Fin del Día 7 — El Portal te devolvió a la superficie.",
		"Fin du 7e jour — Le Portail vous a ramené à la surface.",
		"Ende von Tag 7 — Das Portal zog dich zurück an die Oberfläche.",
		"7日目の終わり — ポータルがあなたを地上へ引き戻した。",
		"第7日结束 — 传送门将你拉回了地表。",
		"Конец 7-го дня — Портал вытянул вас обратно на поверхность.",
	],
	"REINICIAR O TESTE": [
		"RESTART EXPEDITION", "REINICIAR EXPEDICIÓN", "RECOMMENCER", "NEUSTARTEN", "再挑戦", "重新开始", "НАЧАТЬ ЗАНОВО",
	],
	"A ESCURIDÃO VENCEU": [
		"DARKNESS PREVAILED", "LA OSCURIDAD VENCIÓ", "LES TÉNÈBRES ONT TRIOMPHÉ", "DIE DUNKELHEIT SIEGTE",
		"闇に呑まれた", "黑暗吞噬了你", "ТЬМА ПОБЕДИЛА",
	],
	"Sua vida se apagou antes de o portal se abrir.": [
		"Your life faded before the portal could open.",
		"Tu vida se apagó antes de que el portal se abriera.",
		"Votre vie s'est éteinte avant l'ouverture du portail.",
		"Dein Leben erlosch, bevor sich das Portal öffnete.",
		"ポータルが開く前に、あなたの命は尽きた。",
		"在传送门开启前，你的生命便已熄灭。",
		"Ваша жизнь угасла до открытия портала.",
	],
	"VOCÊ MORREU": [
		"YOU DIED", "HAS MUERTO", "VOUS ÊTES MORT", "DU BIST GESTORBEN", "死亡した", "你死了", "ВЫ ПОГИБЛИ",
	],
	"Sua vida se apagou nas Cavernas dos Goblins. O labirinto não devolve os seus.": [
		"Your life faded in the Goblin Caves. The labyrinth never returns its dead.",
		"Tu vida se apagó en las Cuevas de los Goblins. El laberinto no devuelve a los suyos.",
		"Votre vie s'est éteinte dans les Cavernes des Gobelins. Le labyrinthe ne rend jamais les siens.",
		"Dein Leben erlosch in den Goblinhöhlen. Das Labyrinth gibt seine Toten niemals zurück.",
		"ゴブリン洞窟で命が尽きた。迷宮は奪った魂を決して返さない。",
		"你的生命消逝在哥布林洞窟之中。迷宫从不归还它的亡者。",
		"Ваша жизнь оборвалась в Пещерах гоблинов. Лабиринт не возвращает своих.",
	],
	"NOVA TENTATIVA": [
		"TRY AGAIN", "NUEVO INTENTO", "NOUVEL ESSAI", "NEUER VERSUCH", "もう一度挑戦", "再次挑战", "НОВАЯ ПОПЫТКА",
	],
	"Voltar ao menu": [
		"Back to menu", "Volver al menú", "Retour au menu", "Zurück zum Menü", "メニューへ戻る", "返回菜单", "В меню",
	],
	"FIM DA DEMO — NO RETURN: LABYRINTH": [
		"END OF DEMO — NO RETURN: LABYRINTH",
		"FIN DE LA DEMO — NO RETURN: LABYRINTH",
		"FIN DE LA DÉMO — NO RETURN: LABYRINTH",
		"ENDE DER DEMO — NO RETURN: LABYRINTH",
		"体験版クリア — NO RETURN: LABYRINTH",
		"试玩版通关 — NO RETURN: LABYRINTH",
		"КОНЕЦ ДЕМО — NO RETURN: LABYRINTH",
	],
	"✦ WYVERN NOTURNO DERROTADO — A FLORESTA SOMBRIA FOI CONQUISTADA! ✦": [
		"✦ NIGHT WYVERN DEFEATED — THE DARK FOREST HAS BEEN CONQUERED! ✦",
		"✦ WYVERN NOCTURNO DERROTADO — ¡EL BOSQUE SOMBRÍO HA SIDO CONQUISTADO! ✦",
		"✦ WYVERNE NOCTURNE VAINCUE — LA FORÊT SOMBRE EST CONQUISE ! ✦",
		"✦ NACHT-WYVERN BESIEGT — DER DUNKELWALD WURDE EROBERT! ✦",
		"✦ ナイトワイバーン討伐 — 暗黒の森を制覇！ ✦",
		"✦ 夜翼飞龙已被击败 — 暗黑森林已被征服！ ✦",
		"✦ НОЧНОЙ ВИВЕРН ПОВЕРЖЕН — ТЁМНЫЙ ЛЕС ПОКОРЁН! ✦",
	],
	"Criado por Leonardo Borges Alves  ·  Demo v0.1": [
		"Created by Leonardo Borges Alves  ·  Demo v0.1",
		"Creado por Leonardo Borges Alves  ·  Demo v0.1",
		"Créé par Leonardo Borges Alves  ·  Démo v0.1",
		"Erstellt von Leonardo Borges Alves  ·  Demo v0.1",
		"制作: Leonardo Borges Alves  ·  Demo v0.1",
		"作者：Leonardo Borges Alves  ·  试玩版 v0.1",
		"Создано Leonardo Borges Alves  ·  Демо v0.1",
	],
	"★ Adicionar à Wishlist na Steam": [
		"★ Wishlist on Steam / Follow on itch.io",
		"★ Añadir a deseados en Steam / Seguir en itch.io",
		"★ Ajouter à la liste Steam / Suivre sur itch.io",
		"★ Auf Steam wünschen / Auf itch.io folgen",
		"★ Steamウィッシュリスト / itch.ioフォロー",
		"★ 加入 Steam 愿望单 / 关注 itch.io",
		"★ В желаемое Steam / Подписаться на itch.io",
	],
	"Continuar Explorando na Demo": [
		"Keep Exploring in Demo", "Seguir explorando la Demo", "Continuer à explorer la Démo",
		"Demo weiter erkunden", "体験版を引き続き探索する", "继续在试玩版中探索", "Продолжить исследовать демо",
	],
	"Continuar Jogando": [
		"Keep Playing", "Seguir jugando", "Continuer à jouer", "Weiter spielen", "プレイを続ける", "继续游玩", "Продолжить игру",
	],
	"♥ Seguir no itch.io": [
		"♥ Follow on itch.io", "♥ Seguir en itch.io", "♥ Suivre sur itch.io", "♥ Auf itch.io folgen",
		"♥ itch.ioでフォロー", "♥ 在 itch.io 关注", "♥ Подписаться на itch.io",
	],
	"♥ APOIE O DESENVOLVIMENTO": [
		"♥ SUPPORT DEVELOPMENT",
		"♥ APOYA EL DESARROLLO",
		"♥ SOUTENIR LE DÉVELOPPEMENT",
		"♥ ENTWICKLUNG UNTERSTÜTZEN",
		"♥ 開発を応援する",
		"♥ 支持游戏开发",
		"♥ ПОДДЕРЖАТЬ РАЗРАБОТКУ",
	],
	"Obrigado por jogar! Se você curtiu a demo e puder doar qualquer valor na página do itch.io, isso ajuda diretamente a desenvolver a versão final e lançar No Return: Labyrinth na Steam. Muito obrigado!": [
		"Thank you for playing! If you enjoyed the demo and can donate any amount on the itch.io page, it directly helps me develop the full version and bring No Return: Labyrinth to Steam. Thank you so much!",
		"¡Gracias por jugar! Si te gustó la demo y puedes donar cualquier monto en la página de itch.io, me ayudas directamente a desarrollar la versión final y lanzar No Return: Labyrinth en Steam. ¡Muchas gracias!",
		"Merci d'avoir joué ! Si vous avez aimé la démo et pouvez faire un don sur la page itch.io, cela m'aide directement à développer la version finale et sortir No Return: Labyrinth sur Steam. Merci beaucoup !",
		"Danke fürs Spielen! Wenn dir die Demo gefallen hat und du auf itch.io etwas spenden kannst, unterstützt du direkt die Entwicklung der Vollversion und den Steam-Release von No Return: Labyrinth. Vielen Dank!",
		"プレイしていただきありがとうございます！体験版を楽しんでいただけたなら、itch.ioページでのご支援（寄付）が完全版の開発とSteamリリースの大きな力になります。心より感謝します！",
		"感谢游玩！如果你喜欢这个试玩版，欢迎在 itch.io 页面随心捐赠支持——你的每一份支持都将直接助力完整版的开发，并将《No Return: Labyrinth》带上 Steam。非常感谢！",
		"Спасибо за игру! Если демо вам понравилось и вы можете поддержать проект любой суммой на странице itch.io, это напрямую поможет разработать полную версию и выпустить No Return: Labyrinth в Steam. Огромное спасибо!",
	],
	"RESUMO DA EXPEDIÇÃO": [
		"EXPEDITION SUMMARY", "RESUMEN DE EXPEDICIÓN", "RÉSUMÉ D'EXPÉDITION", "EXPEDITIONSÜBERSICHT",
		"遠征サマリー", "远征总结", "ИТОГИ ЭКСПЕДИЦИИ",
	],
	"Você concluiu o objetivo principal da demonstração, mas pode continuar jogando livremente: revisite o Andar 1 (Cavernas dos Goblins) e o Andar 2 (Floresta Sombria), teste novas essências, raças e builds sem limites.": [
		"You completed the demo's main goal, and can keep playing freely: revisit Floor 1 (Goblin Caves) and Floor 2 (Dark Forest), and test new essences, races, and builds with no limits.",
		"Completaste el objetivo principal de la demo y puedes seguir jugando libremente: revisita el Piso 1 y el Piso 2, y prueba nuevas esencias, razas y builds.",
		"Vous avez accompli l'objectif principal de la démo et pouvez continuer librement : revisitez les Étages 1 et 2 et testez de nouvelles essences, races et builds.",
		"Du hast das Hauptziel der Demo erreicht und kannst frei weiterspielen: erkunde Ebene 1 und 2 erneut und teste neue Essenzen, Völker und Builds.",
		"体験版の主目標を達成しました！第1層・第2層を再探索し、新しいエッセンス・種族・ビルドを自由に試せます。",
		"你已完成试玩版的主要目标，现在可以自由继续游玩：重返第1层（哥布林洞窟）与第2层（暗黑森林），自由测试新的精粹、种族与流派。",
		"Вы выполнили главную цель демо и можете свободно играть дальше: посещайте 1-й и 2-й этажи, пробуйте новые эссенции, расы и билды.",
	],

	# --- Criação de Expedição (extras) ---
	"Cada turno = 30 min · 7 dias · 336 turnos.": [
		"Each turn = 30 min · 7 days · 336 turns.", "Cada turno = 30 min · 7 días · 336 turnos.",
		"Chaque tour = 30 min · 7 jours · 336 tours.", "Jeder Zug = 30 Min · 7 Tage · 336 Züge.",
		"1ターン＝30分 · 7日間 · 計336ターン。", "每回合 = 30分钟 · 7天 · 共336回合。", "1 ход = 30 мин · 7 дней · 336 ходов.",
	],
	"O multiplicador escala fome, cansaço, tocha e sanidade.": [
		"Multiplier scales hunger, fatigue, torch, and sanity drain.",
		"El multiplicador escala hambre, cansancio, antorcha y cordura.",
		"Le multiplicateur affecte faim, fatigue, torche et santé mentale.",
		"Der Multiplikator skaliert Hunger, Müdigkeit, Fackel und Verstand.",
		"倍率は空腹・疲労・松明・正気度の消費に影響します。",
		"倍率影响饥饿、疲劳、火把与理智的消耗速度。",
		"Множитель влияет на голод, усталость, факел и рассудок.",
	],
	"Atributos + Passiva": [
		"Stats + Passive", "Atributos + Pasiva", "Attributs + Passif", "Attribute + Passiv", "能力値＋パッシブ", "属性＋被动", "Статы + Пассив",
	],
	"A raça modifica os atributos iniciais e ativa uma passiva permanente na expedição.": [
		"Race modifies starting stats and grants a permanent expedition passive.",
		"La raza modifica atributos iniciales y otorga una pasiva permanente.",
		"La race modifie les stats initiales et accorde un passif permanent.",
		"Das Volk ändert Startattribute und gewährt einen dauerhaften Passivbonus.",
		"種族は初期ステータスを変更し、遠征中ずっと有効なパッシブを付与します。",
		"种族会影响初始属性，并在整场远征中提供永久被动效果。",
		"Раса меняет начальные характеристики и даёт постоянный пассивный бонус.",
	],
	"PRÉ-VISUALIZAÇÃO": [
		"PREVIEW", "VISTA PREVIA", "APERÇU", "VORSCHAU", "プレビュー", "预览", "ПРЕДПРОСМОТР",
	],
	"← TÍTULO": [
		"← TITLE", "← TÍTULO", "← TITRE", "← TITEL", "← タイトル", "← 主菜单", "← МЕНЮ",
	],
	"GUERREIRO": [
		"WARRIOR", "GUERRERO", "GUERRIER", "KRIEGER", "戦士", "战士", "ВОИН",
	],
	"LADINO": [
		"ROGUE", "PÍCARO", "VOLEUR", "SCHURKE", "盗賊", "盗贼", "РАЗБОЙНИК",
	],
	"PATRULHEIRO": [
		"RANGER", "EXPLORADOR", "RÔDEUR", "WALDLÄUFER", "レンジャー", "游侠", "СЛЕДОПЫТ",
	],
	"SACERDOTE": [
		"PRIEST", "SACERDOTE", "PRÊTRE", "PRIESTER", "司祭", "牧师", "ЖРЕЦ",
	],
	"TANQUE": [
		"TANK", "TANQUE", "TANK", "TANK", "タンク", "坦克", "ТАНК",
	],
	"UTILIDADE": [
		"UTILITY", "UTILIDAD", "UTILITAIRE", "SPÄHER", "ユーティリティ", "辅助", "РАЗВЕДКА",
	],
	"SUPORTE": [
		"SUPPORT", "SOPORTE", "SOUTIEN", "UNTERSTÜTZUNG", "サポート", "治疗辅助", "ПОДДЕРЖКА",
	],
	"HUMANO": [
		"HUMAN", "HUMANO", "HUMAIN", "MENSCH", "人間", "人类", "ЧЕЛОВЕК",
	],
	"BÁRBARO": [
		"BARBARIAN", "BÁRBARO", "BARBARE", "BARBAR", "バーバリアン", "野蛮人", "ВАРВАР",
	],
	"ELFO DAS CINZAS": [
		"ASH ELF", "ELFO DE LAS CENIZAS", "ELFE DES CENDRES", "ASCHE-ELF", "灰エルフ", "灰烬精灵", "ПЕПЕЛЬНЫЙ ЭЛЬФ",
	],
	"ANÃO": [
		"DWARF", "ENANO", "NAIN", "ZWERG", "ドワーフ", "矮人", "ДВОРФ",
	],
	"FOR": [
		"STR", "FUE", "FOR", "STÄ", "筋力", "力量", "СИЛ",
	],

	# --- HUD alertas & estados ---
	"EXAUSTÃO SEVERA": [
		"SEVERE EXHAUSTION", "AGOTAMIENTO SEVERO", "ÉPUISEMENT SÉVÈRE", "SCHWERE ERSCHÖPFUNG", "深刻な疲労", "重度力竭", "СИЛЬНОЕ ИСТОЩЕНИЕ",
	],
	"EM COMBATE": [
		"IN COMBAT", "EN COMBATE", "EN COMBAT", "IM KAMPF", "戦闘中", "战斗中", "В БОЮ",
	],
	"FLANQUEADO!": [
		"FLANKED!", "¡FLANQUEADO!", "PRIS DE FLANC !", "FLANKIERT!", "包囲された！", "被侧翼包夹！", "ОКРУЖЁН!",
	],
	"TUTORIAL · Sem limite": [
		"TUTORIAL · No limit", "TUTORIAL · Sin límite", "TUTORIEL · Illimité", "TUTORIAL · Kein Limit", "チュートリアル · 制限なし", "教程 · 无时间限制", "ОБУЧЕНИЕ · Без лимита",
	],
	"Caverna de Treino": [
		"Training Cave", "Cueva de entrenamiento", "Caverne d'entraînement", "Trainingshöhle", "訓練の洞窟", "训练洞窟", "Учебная пещера",
	],
	"Mov: Livre": [
		"Move: Free", "Mov: Libre", "Dép.: Libre", "Bew.: Frei", "移動: 自由", "移动：自由", "Ход: Свободно",
	],
	"Treinamento": [
		"Training", "Entrenamiento", "Entraînement", "Training", "訓練", "训练", "Тренировка",
	],

	# --- HUD, Inventário, Equipamentos, Negociação & Combate ---
	"Inventário": [
		"Inventory", "Inventario", "Inventaire", "Inventar", "インベントリ", "背包", "Инвентарь",
	],
	"Inventário [I]": [
		"Inventory [I]", "Inventario [I]", "Inventaire [I]", "Inventar [I]", "インベントリ [I]", "背包 [I]", "Инвентарь [I]",
	],
	"Mochila": [
		"Backpack", "Mochila", "Sac à dos", "Rucksack", "バッグ", "背包", "Рюкзак",
	],
	"Equipamentos": [
		"Equipment", "Equipo", "Équipement", "Ausrüstung", "装備品", "装备", "Снаряжение",
	],
	"Itens & Consumíveis": [
		"Items & Consumables", "Objetos y consumibles", "Objets & Consommables", "Items & Verbrauch",
		"アイテム・消費品", "道具与消耗品", "Предметы и расходники",
	],
	"Todos": [
		"All", "Todos", "Tous", "Alle", "すべて", "全部", "Все",
	],
	"Essências": [
		"Essences", "Esencias", "Essences", "Essenzen", "エッセンス", "精粹", "Эссенции",
	],
	"Ficha Anatômica": [
		"Anatomy Sheet", "Ficha anatómica", "Fiche anatomique", "Anatomie", "身体・状態", "解剖状态", "Анатомия",
	],
	"Mapa & Guia": [
		"Map & Guide", "Mapa y guía", "Carte & Guide", "Karte & Leitfaden", "地図＆ガイド", "地图与指南", "Карта и гид",
	],
	"Mochila & Equip.": [
		"Bag & Gear", "Mochila y Equipo", "Sac & Équip.", "Rucksack & Ausr.", "バッグ＆装備", "背包与装备", "Рюкзак и снаряд.",
	],
	"Equipar": [
		"Equip", "Equipar", "Équiper", "Ausrüsten", "装備する", "装备", "Надеть",
	],
	"Desequipar": [
		"Unequip", "Desequipar", "Déséquiper", "Ablegen", "外す", "卸下", "Снять",
	],
	"Usar": [
		"Use", "Usar", "Utiliser", "Benutzen", "使う", "使用", "Использовать",
	],
	"Comer": [
		"Eat", "Comer", "Manger", "Essen", "食べる", "食用", "Съесть",
	],
	"Largar": [
		"Drop", "Soltar", "Jeter", "Ablegen", "捨てる", "丢弃", "Выбросить",
	],
	"Favorito": [
		"Favorite", "Favorito", "Favori", "Favorit", "お気に入り", "收藏", "Избранное",
	],
	"Esc fechar": [
		"Esc close", "Esc cerrar", "Esc fermer", "Esc schließen", "Esc 閉じる", "Esc 关闭", "Esc закрыть",
	],
	"PROPOR COMPRA / TROCA": [
		"PROPOSE BUY / TRADE", "PROPONER COMPRA / TRUEQUE", "PROPOSER ACHAT / ÉCHANGE", "KAUF / TAUSCH VORSCHLAGEN",
		"購入／交換を提案", "提议购买/交易", "ПРЕДЛОЖИТЬ ПОКУПКУ / ОБМЕН",
	],
	"Valor Justo": [
		"Fair Value", "Valor justo", "Juste valeur", "Fairer Wert", "適正価格", "公平估价", "Честная цена",
	],
	"Negociar": [
		"Trade", "Negociar", "Échanger", "Handeln", "取引", "交易", "Торговать",
	],
	"NEGOCIAÇÃO COM ALIADO": [
		"ALLY TRADE", "COMERCIO CON ALIADO", "ÉCHANGE AVEC ALLIÉ", "HANDEL MIT VERBÜNDETEM",
		"仲間との取引", "与同伴交易", "ОБМЕН С СОЮЗНИКОМ",
	],
	"Vender Sucata": [
		"Sell Junk", "Vender chatarra", "Vendre ferraille", "Schrott verkaufen", "ガラクタ売却", "出售废品", "Продать хлам",
	],
	"Comprar": [
		"Buy", "Comprar", "Acheter", "Kaufen", "購入", "购买", "Купить",
	],
	"Vender": [
		"Sell", "Vender", "Vendre", "Verkaufen", "売却", "出售", "Продать",
	],
	"Reparar": [
		"Repair", "Reparar", "Réparer", "Reparieren", "修理", "修理", "Починить",
	],
	"Reparar Tudo": [
		"Repair All", "Reparar todo", "Tout réparer", "Alles reparieren", "すべて修理", "全部修理", "Починить всё",
	],
	"Depositar": [
		"Deposit", "Depositar", "Déposer", "Einlagern", "預ける", "存入", "Положить",
	],
	"Retirar": [
		"Withdraw", "Retirar", "Retirer", "Entnehmen", "引き出す", "取出", "Забрать",
	],
	"Extrair": [
		"Extract", "Extraer", "Extraire", "Extrahieren", "抽出", "提取", "Извлечь",
	],
	"ABSORVER ESSÊNCIA": [
		"ABSORB ESSENCE", "ABSORBER ESENCIA", "ABSORBER L'ESSENCE", "ESSENZ ABSORBIEREN",
		"エッセンスを吸収", "吸收精粹", "ПОГЛОТИТЬ ЭССЕНЦИЮ",
	],
	"Guardar no Frasco": [
		"Store in Vial", "Guardar en frasco", "Mettre en fiole", "In Phiole füllen", "瓶に保管", "装入瓶中", "Убрать в сосуд",
	],
	"Deixar para trás": [
		"Leave behind", "Dejar atrás", "Laisser", "Zurücklassen", "置いていく", "放弃", "Оставить",
	],
	"1 ATACAR": [
		"1 ATTACK", "1 ATACAR", "1 ATTAQUER", "1 ANGRIFF", "1 攻撃", "1 攻击", "1 АТАКА",
	],
	"2 DEFENDER": [
		"2 DEFEND", "2 DEFENDER", "2 DÉFENDRE", "2 VERTEIDIGEN", "2 防御", "2 防御", "2 ЗАЩИТА",
	],
	"3 POÇÃO": [
		"3 POTION", "3 POCIÓN", "3 POTION", "3 TRANK", "3 回復薬", "3 药水", "3 ЗЕЛЬЕ",
	],
	"4 FUGIR": [
		"4 FLEE", "4 HUIR", "4 FUIR", "4 FLIEHEN", "4 逃走", "4 逃跑", "4 БЕЖАТЬ",
	],
	"ENCERRAR TURNO": [
		"END TURN", "FIN DE TURNO", "FIN DU TOUR", "ZUG BEENDEN", "ターン終了", "结束回合", "КОНЕЦ ХОДА",
	],
	"ENCERRAR": [
		"END TURN", "FIN TURNO", "FIN TOUR", "BEENDEN", "ターン終了", "结束回合", "КОНЕЦ",
	],
	"COMBATE": [
		"COMBAT", "COMBATE", "COMBAT", "KAMPF", "戦闘", "战斗", "БОЙ",
	],
	"VITÓRIA!": [
		"VICTORY!", "¡VICTORIA!", "VICTOIRE !", "SIEG!", "勝利！", "胜利！", "ПОБЕДА!",
	],
	"Recolher Saque": [
		"Collect Loot", "Recoger botín", "Prendre le butin", "Beute nehmen", "戦利品を取る", "拾取战利品", "Забрать добычу",
	],
	"Pegar Tudo": [
		"Take All", "Tomar todo", "Tout prendre", "Alles nehmen", "すべて取る", "全部拿取", "Взять всё",
	],
	"Assar (1t)": [
		"Roast (1t)", "Asar (1t)", "Rôtir (1t)", "Braten (1Z)", "焼く (1t)", "烤制 (1回合)", "Пожарить (1х)",
	],
	"Descansar": [
		"Rest", "Descansar", "Se reposer", "Rasten", "休息", "休息", "Отдых",
	],
	"Acender Fogueira": [
		"Light Campfire", "Encender hoguera", "Allumer feu de camp", "Lagerfeuer entzünden", "焚き火を起こす", "点燃篝火", "Разжечь костёр",
	],
	"Largar Mochila": [
		"Drop Backpack", "Soltar mochila", "Poser le sac", "Rucksack ablegen", "バッグを置く", "放下背包", "Сбросить рюкзак",
	],
	"Recolher Mochila": [
		"Pick Up Backpack", "Recoger mochila", "Prendre le sac", "Rucksack aufnehmen", "バッグを拾う", "拾起背包", "Подобрать рюкзак",
	],
	"Giz [G]": [
		"Chalk [G]", "Tiza [G]", "Craie [G]", "Kreide [G]", "チョーク [G]", "粉笔 [G]", "Мел [G]",
	],
	"Fogueira [F]": [
		"Campfire [F]", "Hoguera [F]", "Feu [F]", "Feuer [F]", "焚き火 [F]", "篝火 [F]", "Костёр [F]",
	],
	"Poção [Q]": [
		"Potion [Q]", "Poción [Q]", "Potion [Q]", "Trank [Q]", "薬 [Q]", "药水 [Q]", "Зелье [Q]",
	],
	"Mapa [M]": [
		"Map [M]", "Mapa [M]", "Carte [M]", "Karte [M]", "地図 [M]", "地图 [M]", "Карта [M]",
	],
	"Cidade": [
		"City", "Ciudad", "Cité", "Stadt", "都市", "城市", "Город",
	],
	"Cidade — Refúgio": [
		"Refuge City", "Ciudad Refugio", "Cité Refuge", "Zufluchtsstadt", "避難都市", "避难城", "Город-Убежище",
	],
	"Cavernas dos Goblins": [
		"Goblin Caves", "Cuevas de los Goblins", "Cavernes des Gobelins", "Goblinhöhlen", "ゴブリン洞窟", "哥布林洞窟", "Пещеры гоблинов",
	],
	"Floresta Sombria": [
		"Dark Forest", "Bosque Sombrío", "Forêt Sombre", "Dunkelwald", "暗黒の森", "暗黑森林", "Тёмный лес",
	],
	"Taverna": [
		"Tavern", "Taberna", "Taverne", "Taverne", "酒場", "酒馆", "Таверна",
	],
	"Santuário": [
		"Sanctuary", "Santuario", "Sanctuaire", "Heiligtum", "聖域", "圣殿", "Святилище",
	],
	"Mercador": [
		"Merchant", "Mercader", "Marchand", "Händler", "商人", "商人", "Торговец",
	],
	"Ferreiro": [
		"Blacksmith", "Herrero", "Forgeron", "Schmied", "鍛冶屋", "铁匠", "Кузнец",
	],
	"Baú da Cidade": [
		"City Stash", "Baúl de la Ciudad", "Coffre de la Cité", "Stadttruhe", "都市の倉庫", "城市仓库", "Городской сундук",
	],
	"Xamã das Essências": [
		"Essence Shaman", "Chamán de Esencias", "Chaman des Essences", "Essenzschamane", "エッセンス呪術師", "精粹萨满", "Шаман эссенций",
	],
	"Catedral": [
		"Cathedral", "Catedral", "Cathédrale", "Kathedrale", "大聖堂", "大教堂", "Собор",
	],
	"Cemitério": [
		"Cemetery", "Cementerio", "Cimetière", "Friedhof", "墓地", "墓地", "Кладбище",
	],
	"Portão do Labirinto": [
		"Labyrinth Gate", "Puerta del Laberinto", "Porte du Labyrinthe", "Tor zum Labyrinth", "迷宮の門", "迷宫之门", "Врата Лабиринта",
	],
	"Ancião Kaelen": [
		"Elder Kaelen", "Anciano Kaelen", "Ancien Kaelen", "Ältester Kaelen", "長老カエレン", "长老凯伦", "Старейшина Каэлен",
	],
	"Contratar": [
		"Hire", "Contratar", "Recruter", "Anheuern", "雇う", "雇佣", "Нанять",
	],
	"Dispensar": [
		"Dismiss", "Despedir", "Renvoyer", "Entlassen", "解雇", "遣散", "Уволить",
	],
	"Renovar Contrato": [
		"Renew Contract", "Renovar contrato", "Renouveler contrat", "Vertrag verlängern", "契約更新", "续签契约", "Продлить контракт",
	],
	"Boatos": [
		"Rumors", "Rumores", "Rumeurs", "Gerüchte", "噂", "传闻", "Слухи",
	],
	"Comprar Boato": [
		"Buy Rumor", "Comprar rumor", "Acheter rumeur", "Gerücht kaufen", "噂を買う", "购买传闻", "Купить слух",
	],
	"DIR": [
		"R", "DER", "DR", "R", "右", "右", "ПР",
	],
	"ESQ": [
		"L", "IZQ", "GA", "L", "左", "左", "ЛВ",
	],
	"Todos intactos": [
		"All intact", "Todos intactos", "Tous intacts", "Alle unversehrt", "すべて無事", "全部完好", "Все целы",
	],
	"ELMO": [
		"HELM", "YELMO", "HEAUME", "HELM", "兜", "头盔", "ШЛЕМ",
	],
	"ARMADURA": [
		"ARMOR", "ARMADURA", "ARMURE", "RÜSTUNG", "鎧", "护甲", "БРОНЯ",
	],
	"MÃO PRIN.": [
		"MAIN HAND", "MANO PRIN.", "MAIN PRIN.", "HAUPTHAND", "右手", "主手", "ОСН. РУКА",
	],
	"MÃO SEC.": [
		"OFF HAND", "MANO SEC.", "MAIN SEC.", "NEBENHAND", "左手", "副手", "ВТОР. РУКА",
	],
	"COLAR": [
		"AMULET", "COLLAR", "COLLIER", "AMULETT", "首飾り", "项链", "АМУЛЕТ",
	],
	"ANEL": [
		"RING", "ANILLO", "ANNEAU", "RING", "指輪", "戒指", "КОЛЬЦО",
	],
	"vazio": [
		"empty", "vacío", "vide", "leer", "空き", "空", "пусто",
	],
	"Pequena": [
		"Small", "Pequeña", "Petite", "Klein", "小", "小份", "Малая",
	],
	"Média": [
		"Medium", "Mediana", "Moyenne", "Mittel", "中", "中份", "Средняя",
	],
	"Media": [
		"Medium", "Mediana", "Moyenne", "Mittel", "中", "中份", "Средняя",
	],
	"Grande": [
		"Large", "Grande", "Grande", "Groß", "大", "大份", "Большая",
	],
	"Fresca": [
		"Fresh", "Fresca", "Fraîche", "Frisch", "新鮮", "新鲜", "Свежая",
	],
	"Passada": [
		"Stale", "Pasada", "Rassie", "Alt", "古い", "变质", "Несвежая",
	],
	"Estragada": [
		"Spoiled", "Podrida", "Avariée", "Verdorben", "腐敗", "腐坏", "Испорчена",
	],
	"Crua": [
		"Raw", "Cruda", "Crue", "Roh", "生", "生肉", "Сырая",
	],
	"Assada": [
		"Roasted", "Asada", "Rôtie", "Gebraten", "焼き", "烤熟", "Жареная",
	],
	# --- Tooltips de Atributos & Siglas ---
	"Gastar 1 ponto em %s": [
		"Spend 1 point in %s", "Gastar 1 punto en %s", "Dépenser 1 point en %s", "1 Punkt in %s investieren",
		"%sに1ポイント振る", "在 %s 投入 1 点", "Вложить 1 очко в %s",
	],
	"Dia %d/%d - %s": [
		"Day %d/%d - %s", "Día %d/%d - %s", "Jour %d/%d - %s", "Tag %d/%d - %s",
		"%d/%d日目 - %s", "第 %d/%d 天 - %s", "День %d/%d - %s",
	],
	"Dia %d/%d · %s": [
		"Day %d/%d · %s", "Día %d/%d · %s", "Jour %d/%d · %s", "Tag %d/%d · %s",
		"%d/%d日目 · %s", "第 %d/%d 天 · %s", "День %d/%d · %s",
	],
	"GUE": [
		"WAR", "GUE", "GUE", "KRI", "戦", "战", "ВОИ",
	],
	"LAD": [
		"ROG", "PÍC", "VOL", "SCH", "盗", "盗", "РАЗ",
	],
	"PAT": [
		"RNG", "EXP", "RÔD", "WAL", "猟", "游", "СЛЕ",
	],
	"SAC": [
		"PRI", "SAC", "PRÊ", "PRI", "司", "牧", "ЖРЕ",
	],
	# --- Santuários e Anciões (elder_art.gd) ---
	"SANTUÁRIO DO GUERREIRO": [
		"WARRIOR'S SANCTUARY", "SANTUARIO DEL GUERRERO", "SANCTUAIRE DU GUERRIER", "HEILIGTUM DES KRIEGERS",
		"戦士の聖域", "战士圣殿", "СВЯТИЛИЩЕ ВОИНА",
	],
	"SANTUÁRIO DO LADINO": [
		"ROGUE'S SANCTUARY", "SANTUARIO DEL PÍCARO", "SANCTUAIRE DU VOLEUR", "HEILIGTUM DES SCHURKEN",
		"盗賊の聖域", "盗贼圣殿", "СВЯТИЛИЩЕ РАЗБОЙНИКА",
	],
	"SANTUÁRIO DO PATRULHEIRO": [
		"RANGER'S SANCTUARY", "SANTUARIO DEL EXPLORADOR", "SANCTUAIRE DU RÔDEUR", "HEILIGTUM DES WALDLÄUFERS",
		"レンジャーの聖域", "游侠圣殿", "СВЯТИЛИЩЕ СЛЕДОПЫТА",
	],
	"SANTUÁRIO DO SACERDOTE": [
		"PRIEST'S SANCTUARY", "SANTUARIO DEL SACERDOTE", "SANCTUAIRE DU PRÊTRE", "HEILIGTUM DES PRIESTERS",
		"司祭の聖域", "牧师圣殿", "СВЯТИЛИЩЕ ЖРЕЦА",
	],
	"Ancião Kaelen, Lâmina Quebrada": [
		"Elder Kaelen, Broken Blade", "Anciano Kaelen, Hoja Rota", "Ancien Kaelen, Lame Brisée", "Ältester Kaelen, Gebrochene Klinge",
		"長老カエレン・折れた刃", "长老凯伦·断刃", "Старейшина Каэлен, Сломанный Клинок",
	],
	"Anciã Nyra, Fio Silencioso": [
		"Elder Nyra, Silent Edge", "Anciana Nyra, Filo Silencioso", "Ancienne Nyra, Lame Silencieuse", "Älteste Nyra, Stille Klinge",
		"長老ナイラ・静寂の刃", "长老妮拉·无声之刃", "Старейшина Нира, Тихое Лезвие",
	],
	"Ancião Fenris, Olho da Névoa": [
		"Elder Fenris, Eye of the Mist", "Anciano Fenris, Ojo de la Niebla", "Ancien Fenris, Œil de la Brume", "Ältester Fenris, Auge des Nebels",
		"長老フェンリス・霧の眼", "长老芬里斯·迷雾之眼", "Старейшина Фенрис, Око Тумана",
	],
	"Ancião Aurelius, Portador da Chama": [
		"Elder Aurelius, Flamebearer", "Anciano Aurelius, Portador de la Llama", "Ancien Aurelius, Porteur de Flamme", "Ältester Aurelius, Flammenträger",
		"長老アウレリウス・炎の担い手", "长老奥瑞利乌斯·持焰者", "Старейшина Аврелий, Несущий Пламя",
	],
	"Aço sem juramento se parte no primeiro golpe. Escolha a trilha que moldará sua carne e sua guarda — não há retorno após selá-la.": [
		"Steel without an oath shatters on the first blow. Choose the path that will shape your flesh and your guard — there is no turning back once sealed.",
		"El acero sin juramento se quiebra al primer golpe. Elige la senda que moldeará tu carne y tu guardia; no hay retorno tras sellarla.",
		"L'acier sans serment se brise au premier coup. Choisissez la voie qui façonnera votre chair et votre garde — nul retour une fois scellée.",
		"Stahl ohne Eid zerbricht beim ersten Schlag. Wähle den Pfad, der dein Fleisch und deine Deckung formt — einmal versiegelt, gibt es kein Zurück.",
		"誓いなき鋼は最初の一撃で折れる。己の肉体と守りを形作る道を選べ——一度封じれば後戻りはできない。",
		"无誓之钢一击即碎。选择将重塑你血肉与守护的道路吧——一旦封印便无法回头。",
		"Сталь без клятвы ломается от первого удара. Выбери путь, что закалит твою плоть и щит — обратной дороги нет.",
	],
	"Nas trevas, um corte certo vale por dez golpes cegos. Selar uma trilha exige sangue frio e precisão absoluta.": [
		"In the dark, one true cut is worth ten blind strikes. Sealing a path demands cold blood and absolute precision.",
		"En la oscuridad, un corte certero vale por diez golpes ciegos. Sellar una senda exige sangre fría y precisión absoluta.",
		"Dans les ténèbres, une coupe juste vaut dix coups aveugles. Sceller une voie exige sang-froid et précision absolue.",
		"In der Dunkelheit zählt ein gezielter Schnitt mehr als zehn blinde Hiebe. Einen Pfad zu versiegeln verlangt kaltes Blut und Präzision.",
		"闇の中では、的確な一閃が十の盲目な一撃に勝る。道を封じるには冷徹さと絶対の精度が要る。",
		"在黑暗中，精准一刀胜过十次盲斩。封印道路需要冷酷与极致的精准。",
		"Во тьме один точный разрез стоит десяти слепых ударов. Запечатать путь — значит проявить хладнокровие и точность.",
	],
	"Quem lê a pedra e o silêncio sobrevive à caverna. Escolha a trilha de caça que guiará seus passos no escuro.": [
		"Those who read stone and silence survive the cavern. Choose the hunting path that will guide your steps in the dark.",
		"Quien lee la piedra y el silencio sobrevive a la cueva. Elige la senda de caza que guiará tus pasos en la oscuridad.",
		"Celui qui lit la pierre et le silence survit à la caverne. Choisissez la voie de chasse qui guidera vos pas dans le noir.",
		"Wer Stein und Stille liest, überlebt die Höhle. Wähle den Jagdpfad, der deine Schritte in der Dunkelheit lenkt.",
		"岩と静寂を読む者だけが洞窟を生き延びる。暗闇で歩みを導く狩りの道を選べ。",
		"读懂岩石与寂静者方能在洞窟中存活。选择在黑暗中指引你脚步的狩猎之路吧。",
		"Лишь тот, кто читает камень и тишину, выживет в пещере. Выбери охотничий путь, что проведёт тебя во тьме.",
	],
	"A fé protege a mente quando a tocha falha — mas toda bênção cobra disciplina. Escolha seu voto diante do altar.": [
		"Faith shields the mind when the torch fails — yet every blessing demands discipline. Choose your vow before the altar.",
		"La fe protege la mente cuando la antorcha falla, pero toda bendición exige disciplina. Elige tu voto ante el altar.",
		"La foi protège l'esprit quand la torche faillit — mais toute bénédiction exige discipline. Choisissez votre vœu devant l'autel.",
		"Der Glaube schützt den Geist, wenn die Fackel erlischt — doch jeder Segen fordert Disziplin. Wähle dein Gelübde vor dem Altar.",
		"松明が尽きたとき信仰は心を守る——だが祝福には規律が伴う。祭壇の前で誓いを選べ。",
		"火把熄灭时，信仰守护心智——但每份祝福都需戒律。在祭坛前立下你的誓言吧。",
		"Вера хранит разум, когда гаснет факел — но всякое благословение требует дисциплины. Принеси обет у алтаря.",
	],
}

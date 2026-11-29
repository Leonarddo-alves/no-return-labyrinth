# Arquitetura — No Return: Labyrinth

> Documentação fiel do estado **atual** do projeto (Godot 4.7.2 / GDScript) e do plano de **reestruturação** para os Milestones 1 a 4.  
> Princípio central: dados e regras puras vivem em `RefCounted` (`scripts/model/`, `scripts/core/`) sem depender de nós de cena; cenas (`scripts/game/`, `scripts/world/`, `scripts/ui/`) apenas orquestram e renderizam.

---

## 1. Estrutura Atual de Scripts (49 arquivos em `scripts/`)

### `scripts/core/` — Configuração e Estado Global
- `consts.gd`: constantes de escala (`TILE = 32`, `ART_TILE = 16`), tempo (`MINUTOS_POR_TURNO = 30`, `TURNOS_POR_DIA = 48`, `TURNOS_SEMANA = 336`), limites (`MOVIMENTO_TETO = 5`, `ESSENCIAS_SLOTS = 5`).
- `game_db.gd`: catálogo das 5 dificuldades e 6 classes base (`barbaro`, `guerreiro`, `ladino`, `patrulheiro`, `mago`, `sacerdote`).
- `run_state.gd` *(Autoload `RunState`)*: estado da expedição atual (jogador, sobrevivência, relógio, caverna, névoa, combate, giz, fenda, orbes de essência, saques, 12 POIs, fogueiras, nuvens de cheiro, vultos alucinatórios, mapa de cadáver ativo, mochila largada, estado do Cérbero e persistência de preferências em `user://config.cfg`).

### `scripts/model/` — Modelos e Regras Puras (`RefCounted`)
- `player_character.gd`: ficha completa (atributos base/efetivos, HP/Estamina/Peso/Movimento, `get_max_ataques_turno()` dinâmico 2–5, `membros_intactos` e amputações, `classes_secretas` com limite oculto de 3, Corrupção Oculta do Sacerdote, paladar híbrido, Essências + desbloqueio da Quimera, XP único/bestiário e ferimentos).
- `survival_state.gd`: Fome baseada em atividade, Cansaço, Tocha, Sanidade em 3 faixas (`Abalado`/`Delírio`/`Colapso`), conforto térmico da fogueira e sono de 12h (24 turnos).
- `turn_clock.gd`: relógio da expedição (30 min/turno, 48 turnos/dia, 336 turnos em 7 dias).
- `battle_state.gd`: combate frontal tático estilo Fear & Hunger (até 3 inimigos simultâneos, mira anatômica, telegrafias de mutilação/ritual, defesa, intimidação, fuga, habilidades de classe e essências, `escolher_melhor_parte_auto()`, penalidades de Sanidade e mecânicas do Cérbero).
- `combat_state.gd`: estado tático no mapa (inimigos vivos, armadilhas, cerco, ruído, atração por luz da fogueira 14m e por cheiro persistente 20m pelos corredores).
- `combat_rules.gd`: fórmulas auxiliares de poções e escalas.
- `inimigo.gd`, `armadilha.gd`, `goblin_db.gd`, `cerbero_db.gd`: dados de inimigos, 5 mutações de Goblins, povoamento respeitando zona segura de 10m e ficha anatômica do Cérbero.
- `essencia_db.gd`: catálogo de Essências do Andar 1, ranks, drops, extração por build e habilidades ativas/passivas.
- `item_db.gd` e `inventory.gd`: equipamentos sem trava de classe (aptidão, durabilidade com alertas `<50%`/`<25%`/`<5%`/`0%`, custo de reparo, não-identificados/amaldiçoados, 4 Itens Nomeados, saque garantido, Tempero Caro e Mapas de Cadáver).
- `food_db.gd`: comidas por tamanho/estado, envelhecimento pelo relógio, paladar híbrido, vômito por nojo com ruído, `escolher_comida_automatica()`, cogumelos secretos e preparo na fogueira (`assar_entrada()`).
- `poi_db.gd`: geração dos 12 POIs (5 Cadáveres, 2 Altares, 3 Colônias de Cogumelos, 2 Acampamentos).
- `map_db.gd`: geração de Mapas de Cadáver (Tipos A/B/C com nomes neutros) e detecção orgânica de contradições em tinta vermelha.

### `scripts/world/` — Geração Procedural e Representação 2D
- `caverna.gd`: gerador procedural `90×90` por semente, validado por flood-fill, com LOS por Bresenham (`tem_linha_visao`).
- `fog_of_war.gd`: shadowcasting de 8 octantes em 3 estados + `adicionar_luz_extra()` para luz própria das fogueiras (8m).
- `cave_view.gd`: renderização de chão, paredes, portais, fenda, marcas de giz e camada `NevoaLayer` fora do `CanvasModulate`.
- `player_actor.gd`: sprite animado, luz da tocha e indicador visual flutuante de passos (`● ● ○ ○`).
- `enemy_actor.gd` e `enemy_field.gd`: sprites de inimigos, alertas e armadilhas no mapa.
- `itens_field.gd`: renderização de orbes de essência, pilhas de saque, mochila largada, 12 POIs, fogueiras animadas (`PointLight2D` + partículas + brasas apagadas) e vultos alucinatórios.
- `cave_map.gd`: cenário de fundo do menu inicial.

### `scripts/game/` — Orquestração da Expedição e IA
- `game.gd`: controlador do Andar 1 (entrada, movimentação contínua com freios, turnos, visão, giz, portais, interações `E`, fogueira `F`, sono `R`, auto-comida, alucinações, mapas de cadáver, invocação do Cérbero e transição de telas).
- `combate.gd`: IA dos inimigos no mapa (BFS por campo de distâncias, visão, perseguição de som/luz/cheiro, armadilhas, buffs e encontro).

### `scripts/ui/` — Interface (`1280×720`, PT-BR)
- `main_menu.gd`: seleção de 5 dificuldades e 6 classes base (`main.tscn`).
- `hud.gd`: barras de sobrevivência (com estado de Sanidade), relógio, giz, poções, ferimentos, membros, essências/peso, alertas e log de 3 linhas.
- `minimap.gd`: slot inferior direito (hoje exibe Mapa de Giz do Patrulheiro + modo pergaminho de Mapas de Cadáver com tinta vermelha; será ajustado no M1 conforme reformulação do Patrulheiro).
- `battle_overlay.gd`: tela de combate em 3 zonas fixas (`30%` Jogador/Aliados, `70%` Cards de inimigos, base fixa com log + ações `1–6` + `[Auto: OFF/ON]`).
- `inventory_screen.gd`, `loot_panel.gd`, `character_sheet.gd`, `essence_panel.gd`, `poi_modal.gd`, `campfire_modal.gd`, `dialog_modal.gd`, `pause_menu.gd`, `transition_screen.gd`, `end_screen.gd`, `theme_factory.gd`.

### `scripts/art/` — Placeholders Procedurais
- `pixel_art.gd`, `cave_art.gd`, `goblin_art.gd`, `cerbero_art.gd`, `noise_util.gd`. *(Serão substituídos gradualmente por pixel art final no Milestone 4.)*

---

## 2. Fluxo Atual de Um Turno de Exploração

1. `game.gd` valida entrada (toque ou movimentação contínua com freios) → `player_actor` anima 1 célula → gasta `1m`, `2 Estamina`, fome de passo e emite ruído (`3m`).
2. `_atualizar_visao()`: recalcula `FogOfWar` (tocha + luz extra 8m de fogueiras) → verifica inimigos entrando na luz da fogueira, dissipação de vultos falsos e contradições do Mapa de Cadáver.
3. Ao zerar metros (ou `Espaço`, `F`, `Assar`): `SurvivalState.processar_turno()` → `TurnClock.avancar(1)` → envelhece comidas/orbes → ticks de Sanidade/alucinações → pulsos de fogueiras (luz 14m) e cheiros (20m) → `Combate.turno_inimigos()` → verifica morte/Puxão/Cérbero/auto-comida/desmaio.

---

## 3. Plano de Reestruturação Arquitetural (Milestone 1)

Para suportar **Persistência Ironman**, **Party de 4 Integrantes**, **Hub da Cidade**, **Cemitério/Legado** e **Gerador Procedural Controlado** **sem criar sistemas duplicados**, a arquitetura atual evoluirá da seguinte forma:

### 3.1. Separação de Dados Permanentes vs. Temporários
- **`CharacterRecord` (`scripts/model/character_record.gd`):** extrai/envolve os dados **permanentes** de qualquer personagem (protagonista ou NPC contratado): `id`, `nome`, `eh_protagonista`, `classe_id`, `classe_base`, `classes_secretas`, atributos permanentes, nível/XP/bestiário, Essências seladas, `membros_intactos` (amputações), `corrupcao_fe`/`estagio_corrupcao`/`cargo_igreja`/`prestigio_igreja`, `cicatrizes`, `traumas`, `reputacao`, `historico`, `paladar`, equipamentos persistentes e `vivo`/`causa_morte`/`local_morte`.
- **`PlayerCharacter`:** passa a operar como instância ativa ligada a um `CharacterRecord` (usada tanto pelo protagonista quanto pelos até 3 NPCs da party — eliminando código paralelo entre jogador e aliados).
- **`ExpeditionState` (`scripts/model/expedition_state.gd`):** agrupa exclusivamente os dados **temporários** da expedição ativa (`seed`, `generator_version`, `andar`, `clock`, `party: Array[PlayerCharacter]`, `lider_index`, sobrevivência por integrante, `caverna`, `nevoa`, `combate`, `pois`, `fogueiras`, `cheiros`, `orbes`, `saques`, `mochilas_largadas`, `mapa_ativo`).
- **`ExpeditionRecord` (`scripts/model/expedition_record.gd`):** registro histórico imutável de cada expedição encerrada (seed, dias sobrevividos, integrantes, mortos, saque recuperado, desfecho).

### 3.2. Coordenação Global e Ironman (`GameManager` + `SaveManager`)
- **`RunState` → evoluído para `GameManager` (ou fachada compatível):** mantém compatibilidade com scripts atuais enquanto coordena o estado persistente da campanha (`campanha_id`, `ouro`, `semana_atual`, `bau`, `cemiterio`, `roster_taverna`, `protagonista_ativo`, `expedicao_ativa: ExpeditionState`, `historico_expedicoes`).
- **`SaveManager` (`scripts/core/save_manager.gd`):** gravação atômica em `JSON` versionado (`user://saves/campaign_<id>.json`, `save_version = 1`), com auto-save Ironman obrigatório em eventos críticos (morte de integrante, fim de combate, entrada/saída da cidade e encerramento de expedição) e gravação segura (escrever `.tmp` → renomear) para evitar corrupção.

### 3.3. Party de 4 Integrantes (`BattleState` / `BattleOverlay` / Exploração)
- **Exploração:** o protagonista lidera o movimento no grid; os 3 NPCs acompanham logicamente a party (renderizados como seguidores ou marcador de formação), com Fome, Cansaço, Sanidade, ferimentos e equipamentos controlados por integrante.
- **Combate:** `BattleState` gerencia `aliados: Array[PlayerCharacter]` (até 4) contra `inimigos: Array[Inimigo]` (até 3), com ações individuais ou automação configurável por integrante e contador de ataques por integrante. A Zona Esquerda (`30%`) do `BattleOverlay` exibirá os 4 cards compactos da equipe com seleção de ativo.

### 3.4. Gerador Procedural Controlado (Reformulação do Andar 1)
- `Caverna` ganha suporte a `generator_version`, sub-RNGs separados (layout / inimigos / POIs / loot) e **carimbo de salas manuais** (`SalaManual` / matrizes de tiles) antes da conexão de corredores + flood-fill.
- **Arena Fixa do Cérbero:** sala manual dedicada garantida no Andar 1, preservada intacta pelo gerador.
- **Cartografia do Patrulheiro:** `minimap.gd` passa a exibir apenas Mapas de Cadáver / anotações; o Patrulheiro ganha detecção/marcação ativa de estruturas, armadilhas e POIs no mundo/HUD.

### 3.5. Fluxo de Cenas no Milestone 1
`main.tscn` (Menu / Seleção de Campanha) → `city_hub.tscn` (Hub Mínimo: Taverna, Mercador, Reparo, Baú, Cemitério, Portal) → `game.tscn` (Expedição no Labirinto) → `EndScreen` / Resumo (Puxão do Dia 7 ou Morte/Sucessão) → `city_hub.tscn`.

# Arquitetura — No Return: Labyrinth

Base modular: dados e regras puras não conhecem a cena; a cena apenas orquestra.

## Camadas
- `scripts/core/`: `consts.gd` (escala, tempo, tetos), `game_db.gd` (dificuldades e classes), `run_state.gd` (autoload da run: mapa, névoa, combate, giz, fenda, semente).
- `scripts/model/`: `player_character.gd` (ficha, fórmulas, ferimentos, XP e bestiário), `survival_state.gd` (fome/cansaço/tocha/sanidade/desmaio/descanso), `turn_clock.gd` (1008 turnos), `inimigo.gd` (dados do goblin), `armadilha.gd`, `combat_state.gd` (inimigos, armadilhas, cerco e ruído), `combat_rules.gd` (dano, esquiva, cerco, custos) e `goblin_db.gd` (variantes, escala e povoamento).
- `scripts/world/`: `caverna.gd` (gerador procedural 90x90 fixo por run + LOS por Bresenham), `fog_of_war.gd` (shadowcasting e memória), `cave_view.gd` (chão, paredes, portais, giz, névoa), `player_actor.gd` (animação, tocha), `enemy_actor.gd` (sprite, barra de HP, alerta) e `enemy_field.gd` (camada de inimigos/armadilhas). `cave_map.gd` é só o fundo do menu.
- `scripts/game/`: `game.gd` (turnos, entrada, combate do jogador, sobrevivência, visão, portais, morte) e `combate.gd` (IA dos goblins: campo de distâncias, visão, perseguição por som, cerco, buffs, maldições e armadilhas).
- `scripts/ui/`: `main_menu.gd`, `hud.gd`, `minimap.gd` (só Patrulheiro), `character_sheet.gd` (com distribuição de pontos e paladar), `dialog_modal.gd`, `transition_screen.gd`, `end_screen.gd` (Puxão, Derrota e morte com resumo), `theme_factory.gd`, `pause_menu.gd`, `loot_panel.gd`.
- `scripts/art/`: `pixel_art.gd`, `cave_art.gd`, `goblin_art.gd`, `noise_util.gd`. Tudo desenhado por código.

## Fluxo de um turno
`game.gd` valida a entrada -> `player_actor` anima 1 célula -> `RunState` gasta metro e estamina
(2/m) -> a névoa e a luz são recalculadas. Ao chegar a 0 metros (ou Espaço) ->
`SurvivalState.processar_turno` -> `TurnClock.avancar(1)` -> metros repostos ->
`Combate.tick_ferimentos` -> `Combate.turno_inimigos` (mover, atacar, maldição, buff, armadilha) ->
névoa/HUD -> `_verificar_desmaio` -> `_verificar_fim`.

## Visão e névoa
`FogOfWar.atualizar(pos, mapa, raio)` roda 8 octantes de shadowcasting; rocha e estalagmite bloqueiam.
O raio vem de `RunState.raio_visao()` = 2 + PER*0.15 + fração da tocha * (4.5 + PER*0.35).
`CaveView.atualizar_nevoa` grava 3 estados: preto opaco (não explorado), cinza escuro (memória) e
transparente (visão atual). A névoa vive em `CanvasLayer` próprio para não receber o `CanvasModulate`.
`Caverna.tem_linha_visao` (Bresenham) é usado pela IA e pelas armadilhas.

## Combate
- Corpo a corpo por bump: 4 de estamina e 1 passo; dano por classe (FOR, ou AGI no Ladino).
- À distância por clique: Patrulheiro e Mago, alcance 4 m, alvo visível, 6 de estamina e 2 passos.
- Sacerdote: prece com H, fora de combate, recarga de 5 turnos (cura ferimento leve ou +18 sanidade).
- `em_combate` fica ativo com goblin alertado ou dentro da névoa atual; desliga descanso e poções.
- Cerco: 2 adjacentes = Flanqueado (esquiva pela metade, +25% dano); 3+ = Cercado (esquiva zero, +50% dano, Fratura com chance dobrada).
- Ruído: passo 3 m, golpe 8 m. A IA persegue o ponto do som com um campo de distâncias próprio mesmo sem visão.
- Armadilhas: invisíveis até reveladas (PER >= 6 iluminado a 1–2 m, ou passivo de Ladino/Patrulheiro); E adjacente desarma de graça.
- Ferimentos: Sangramento (3 HP/turno por alguns turnos), Fratura (-1 m até tratar ou dormir) e Infecção (fome 2x).
- Poções: 3 iniciais, Q só fora de combate (40% do HP máximo, -12 sanidade vezes a dificuldade).
- XP único por variante em `PlayerCharacter.bestiario_abatidos`: cheio na 1ª morte, 1 XP depois. Nível a cada 100*nível, +2 pontos livres na Ficha (C).
- Morte em HP 0 é permanente: `EndScreen.mostrar_morte` com dificuldade, classe, dia e mutações X/5.

## Inimigos
`GoblinDB.povoar` espalha Comum (bandos de 2–3), Arqueiro, Caçador (com armadilhas), Xamã e 1–2 Hobgoblins,
respeitando 10 m de zona segura e os portais. HP e dano escalam por 0.75/1.0/1.2/1.4/1.6.
`Combate._agir` decide por variante: arqueiro mantém 3–5 m e recua; comum foge abaixo de 30% de HP;
xamã buffa aliado próximo e depois amaldiçoa; caçador arma o chão; hobgoblin alerta os próximos e causa fratura.

## Portais
- Azul: `Caverna.portal_azul`, a pelo menos 45 m do spawn; diálogo + tela de transição.
- Vermelho: exatamente um; sorteia Andar 2 ou 3 no placeholder.
- Fenda Oculta: agendada entre o Dia 2 e o Dia 6, aberta por 36 turnos; exige `possui_chave_fenda` (drop do Hobgoblin).

## Pontos de expansão
- Inventário completo e os 5 slots de Essências: `PlayerCharacter.essencias[5]` e `bonus_alcance_essencia` já quebram o teto de 5 m.
- Boss Cérbero: nova variante em `GoblinDB` + sala própria; `Caverna.acampamentos` e `RunState.marcas` já existem.
- Andares 2+: nova semente/tema reusando `Caverna`; `RunState.andar/local_nome` e `GameDB` centralizam.
- Projéteis visuais dedicados: hoje o arqueiro/xamã usa um traço rápido em `game._traco_projetil`.

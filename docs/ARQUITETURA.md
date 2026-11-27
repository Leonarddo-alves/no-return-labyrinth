# Arquitetura — No Return: Labyrinth

Base modular: dados e regras puras não conhecem a cena; a cena apenas orquestra.

## Camadas
- `scripts/core/`: `consts.gd` (escala, tempo, tetos), `game_db.gd` (dificuldades e classes), `run_state.gd` (autoload da run: mapa, névoa, giz, fenda, semente).
- `scripts/model/`: `player_character.gd` (ficha e fórmulas), `survival_state.gd` (fome/cansaço/tocha/sanidade/desmaio/descanso), `turn_clock.gd` (1008 turnos).
- `scripts/world/`: `caverna.gd` (gerador procedural 90x90, fixo por run), `fog_of_war.gd` (shadowcasting e memória do terreno), `cave_view.gd` (chão, paredes, portais, giz, camada de névoa), `player_actor.gd` (animação, tocha), `cave_map.gd` (mapa 35x35 só para o fundo do menu).
- `scripts/ui/`: `main_menu.gd`, `hud.gd`, `minimap.gd` (só Rastreador), `character_sheet.gd`, `dialog_modal.gd`, `transition_screen.gd`, `end_screen.gd`, `theme_factory.gd`.
- `scripts/game/game.gd`: turnos, entrada, descanso, desmaio, visão, giz, portais e puxão do portal.
- `scripts/art/`: `pixel_art.gd` (menu e personagem), `cave_art.gd` (caverna grande, portais, fenda, giz), `noise_util.gd`.

## Fluxo de um turno
`game.gd` valida a entrada -> `player_actor` anima 1 célula -> `RunState` gasta metro e estamina ->
`_atualizar_tudo` recalcula a névoa e a luz. Ao chegar a 0 metros (ou Espaço) ->
`SurvivalState.processar_turno` -> `TurnClock.avancar(1)` -> metros repostos -> HUD ->
`_verificar_fenda` -> `_verificar_desmaio` -> `_verificar_fim`.

## Visão e névoa
`FogOfWar.atualizar(pos, mapa, raio)` roda 8 octantes de shadowcasting; rocha e estalagmite bloqueiam.
O raio vem de `RunState.raio_visao()` = 2 + PER*0.15 + fração da tocha * (4.5 + PER*0.35).
`CaveView.atualizar_nevoa` grava 3 estados: preto opaco (não explorado), cinza escuro (memória) e
transparente (visão atual). A névoa vive em `CanvasLayer` próprio para não receber o `CanvasModulate`.

## Portais
- Azul: `Caverna.portal_azul`, a pelo menos 45 m do spawn; diálogo + tela de transição.
- Vermelho: exatamente um, `Caverna.portal_vermelho`; sorteia Andar 2 ou 3 no placeholder.
- Fenda Oculta: `RunState.fenda_turno_agendado` (turno 144 a 828), aberta por 36 turnos; exige `possui_chave_fenda`.

## Pontos de expansão
- Combate: `em_combate` desliga descanso; criar `TurnActor` e ligar em `game.gd` sem tocar no HUD.
- Essências: `PlayerCharacter.bonus_alcance_essencia` e `essencias[5]` já quebram o teto de movimento.
- XP único: `bestiario_abatidos` reservado para mortes registradas.
- Salas e andares: `Caverna` recebe uma semente; `RunState.andar/local_nome` e `GameDB` centralizam o andar.
- Inimigos e itens: consumir `RunState.marcas` (giz), `acampamentos` (bolsões) e `estalagmites`.

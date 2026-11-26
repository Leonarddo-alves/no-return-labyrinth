# Arquitetura — No Return: Labyrinth

Base modular: dados e regras puras não conhecem a cena; a cena apenas orquestra.

## Camadas
- `scripts/core/`: `consts.gd` (escala, tempo, tetos), `game_db.gd` (dificuldades e classes), `run_state.gd` (autoload da run).
- `scripts/model/`: `player_character.gd` (ficha e fórmulas), `survival_state.gd` (fome/cansaço/tocha/sanidade/desmaio/descanso), `turn_clock.gd` (1008 turnos).
- `scripts/world/`: `cave_map.gd` (mapa fixo 35x35), `cave_view.gd` (chão, paredes, portal, oclusores de luz), `player_actor.gd` (animação, tocha).
- `scripts/ui/`: `main_menu.gd`, `hud.gd`, `character_sheet.gd`, `end_screen.gd`, `theme_factory.gd`.
- `scripts/game/game.gd`: turnos, entrada, descanso, desmaio, puxão do portal.
- `scripts/art/`: `pixel_art.gd` (tudo desenhado por código), `noise_util.gd`.

## Fluxo de um turno
`game.gd` valida a entrada -> `player_actor` anima 1 célula -> `RunState` gasta metro e estamina.
Ao chegar a 0 metros (ou Espaço) -> `SurvivalState.processar_turno` -> `TurnClock.avancar(1)` ->
metros repostos -> HUD -> `_verificar_desmaio` -> `_verificar_fim`.

## Pontos de expansão
- Combate: `em_combate` desliga descanso; criar `TurnActor` e ligar em `game.gd` sem tocar no HUD.
- Essências: `PlayerCharacter.bonus_alcance_essencia` e `essencias[5]` já quebram o teto de movimento.
- XP único: `bestiario_abatidos` reservado para mortes registradas.
- Salas: `CaveMap` recebe um layout pronto; trocar o construtor não afeta o resto.
- Andares: `RunState.andar/local_nome` e `GameDB` já centralizam a identificação do andar.

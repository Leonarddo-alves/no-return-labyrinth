# Projeto

No Return: Labyrinth (Octa Interactive). RPG roguelike tático 2D top-down, fantasia sombria, pixel art.
Godot 4.7.2 / GDScript. Base 1280x720 (16:9), nearest, snap de pixel. UI em português (PT-BR).

Fonte oficial de regras: `docs/GDD.md` (ver também `docs/AGENTS.md`, `docs/ARQUITETURA.md`, `docs/roadmap.md`, `docs/tasks.md`).

Escala: 1 célula = 1 metro (32 px). Andar 1: caverna procedural 90x90 por semente (evoluindo no M1 para geração procedural controlada com salas/arenas manuais + Arena do Cérbero).
Tempo: 30 min por turno, 48 turnos por dia, 336 turnos totais em 7 dias (Puxão Automático no fim do Dia 7).
Movimento: min(5, 2 + floor(AGI/2)) + `bonus_alcance_essencia` (teto +3m); 2 de estamina por metro.
HP 60+VIT*10 · Estamina 40+AGI*6 · Peso 50+FOR*10.
Classes base (6): Bárbaro, Guerreiro, Ladino, Patrulheiro, Mago e Sacerdote (com Corrupção Oculta).
Combate: frontal tático estilo Fear & Hunger (`BattleState`/`BattleOverlay`) com mira anatômica, telegrafias, amputações permanentes, limite dinâmico de ataques (2 base, teto 5), Auto-Ataque inteligente e poções (`Q`) bloqueadas em combate.
Sobrevivência: Fome (baseada em atividade), Cansaço (sono de 12h / 24 turnos), Tocha (Mão Secundária), Sanidade em 3 faixas (`Abalado`/`Delírio`/`Colapso`), Comida/Paladar híbrido, Auto-Comida, 12 POIs, Mapas de Cadáver (Tipos A/B/C com tinta vermelha) e Fogueira/Assar/Cheiro persistente.
XP único: 30/50/80/120/220 (Goblins) e 500 (Cérbero) na 1ª morte da variante; depois 1 XP.
Próximo marco: Milestone 1 em `docs/tasks.md` (Persistência Ironman, Hub Mínimo da Cidade, Party de 4 integrantes, Arena do Cérbero, reformulação do Patrulheiro e Sucessão/Cemitério).

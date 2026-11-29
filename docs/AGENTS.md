# No Return: Labyrinth — Regras do Projeto para Agentes

## Hierarquia Oficial de Documentação (`docs/`)

Antes de planejar, implementar ou alterar qualquer mecânica, consulte os documentos nesta ordem de autoridade:

1. **[docs/GDD.md](GDD.md) — Fonte Oficial de Verdade (Regras de Jogo):** fórmulas, atributos, classes, sobrevivência, combate, portais, essências, economia, andares e finais. Nenhuma implementação pode contradizer o GDD.
2. **[docs/diretrizes.md](diretrizes.md) — Pilares de Design:** filosofia central e prioridades macro do projeto.
3. **[docs/morte_sistema.md](morte_sistema.md) — Especificação de Morte, Sucessão, Cicatrizes, Traumas e Legado:** regras detalhadas de permadeath, Cemitério, continuidade/sobreviventes e consequências persistentes.
4. **[docs/ARQUITETURA.md](ARQUITETURA.md) — Arquitetura Técnica Atual e Evolução:** mapa fiel das camadas, scripts existentes em `scripts/` e plano de reestruturação (`CharacterRecord`, `ExpeditionState`, `SaveManager`, `GameManager`).
5. **[docs/roadmap.md](roadmap.md) — Roadmap por Milestones (M1 a M4):** escopo fechado de cada marco e critérios de validação.
6. **[docs/tasks.md](tasks.md) — Fila Executável de Tarefas:** sequência atômica de execução com dependências respeitadas.

Consulte também `.summer/memory/` (`progresso.md`, `erros.md`) para histórico técnico e armadilhas já resolvidas.

## Cânone Técnico

- **Engine e Linguagem:** Godot 4.7.2, GDScript tipado (evitar `:=` com expressões `Variant`), **0 erros e 0 warnings** de script.
- **Resolução e Renderização:** base `1280×720` (16:9), stretch `canvas_items`, filtro `nearest`, pixel snap ativado, UI 100% em Português (PT-BR).
- **Separação de Camadas:** dados e regras puras em `RefCounted` (`scripts/model/`, `scripts/core/`); cenas (`scripts/game/`, `scripts/world/`, `scripts/ui/`) apenas orquestram e renderizam.
- **Arte:** placeholders atuais são 100% procedurais por código em `scripts/art/`; no Milestone 4 os sprites placeholders serão substituídos por pixel art final (incluindo variantes de desmembramento).
- **Vocabulário Padronizado:** usar sempre **`Cansaço`** (não *Fadiga*), **`Sanidade`** (com *Moral* derivada dela no M1), **`Patrulheiro`** (não *Rastreador*) e **`Ocultista`** (não *Avaliador*).

## Regras Obrigatórias de Trabalho

1. **Inspecione antes de criar:** nunca presuma que um sistema não existe; reutilize e evolua `scripts/model/player_character.gd`, `scripts/core/run_state.gd` e módulos existentes sem duplicar gerenciadores.
2. **Integração real:** cada tarefa só é concluída quando integrada ao fluxo jogável e validada no Godot 4.7.2 (0 erros e 0 warnings).
3. **Proibição de conclusão fictícia:** nunca marcar tarefa concluída com UI sem lógica, dados sem persistência necessária, mocks desconectados ou testes pendentes.
4. **Sincronização documental:** sempre que uma mecânica mudar ou uma tarefa terminar, atualizar `docs/GDD.md`, `docs/ARQUITETURA.md`, `docs/roadmap.md` e `docs/tasks.md`.

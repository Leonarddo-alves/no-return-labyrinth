# No Return: Labyrinth — Regras do Projeto para Agentes

- **Fonte Oficial de Verdade:** Sempre consulte `GDD.md` na raiz do repositório antes de implementar, alterar ou balancear qualquer mecânica.
- **Arquitetura e Memória:** Consulte também `docs/ARQUITETURA.md` e `.summer/memory/` (`decisoes.md`, `erros.md`, `progresso.md`) para manter consistência arquitetural (dados puros em `RefCounted`, arte procedural em `scripts/art/`, UI em PT-BR).
- **Cânone Técnico:** Godot 4.7, GDScript, base 1280×720 (16:9), filtro nearest, snap de pixel, 0 erros e 0 warnings de script.
- **Estado do Personagem:** `scripts/model/player_character.gd` centraliza ficha, atributos efetivos, membros intactos, essências e inventário.

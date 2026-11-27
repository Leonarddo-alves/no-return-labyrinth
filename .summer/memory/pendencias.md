# Pendências

Fora desta etapa (não fazer sem pedido): inimigos, combate, inventário completo, essências reais,
XP, bestiário, temperatura, sprint (4 de estamina) e tecla I.

Já preparado e à espera de conteúdo:
- Andar 2, Andar 3 e Sala Secreta da Fenda são telas de placeholder (`transition_screen.gd`).
- `PlayerCharacter.possui_chave_fenda` é a chave da fenda; deve vir de Hobgoblin/Cérbero.
- `RunState.fenda_ativa/turno_agendado` e `Caverna.acampamentos` servem de gancho para eventos.

Próximos candidatos:
- Inimigos por turno e IA sobre a mesma grade, com `em_combate = true` desligando o descanso.
- Andares 2+ com nova semente/tema reusando `Caverna` e `GameDB`.
- Servidor MCP `labyrinth_save` (save/load/list/validate/trim de eventos) com schema v1.1.
- Suavizar a borda da névoa (hoje 1 amostra por célula) e revisar o balanceamento dos drenos.

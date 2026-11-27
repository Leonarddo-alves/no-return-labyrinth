# Pendências

Fora desta etapa (não fazer sem pedido): inventário completo, os 5 slots de Essências ativos,
Boss Cérbero, temperatura, sprint (4 de estamina) e tecla I.

Já preparado e à espera de conteúdo:
- Andar 2, Andar 3 e Sala Secreta da Fenda são telas de placeholder (`transition_screen.gd`).
- `PlayerCharacter.possui_chave_fenda` já é setado pelo Hobgoblin; o Cérbero deve ser a outra fonte.
- `RunState.fenda_ativa/turno_agendado` e `Caverna.acampamentos` servem de gancho para eventos.

Próximos candidatos:
- Inventário completo e essências reais (slots e bônus de alcance já existem como dados).
- Boss Cérbero do Andar 1, com sala própria e barra de chefe.
- Mini-chefe e mutações exclusivas dos Andares 2 e 3.
- Andares 2+ com nova semente/tema reusando `Caverna` e `GameDB`.
- Servidor MCP `labyrinth_save` (save/load/list/validate/trim de eventos) com schema v1.1.
- Suavizar a borda da névoa (hoje 1 amostra por célula) e revisar o balanceamento dos drenos.
- Prompt 5: inventário completo, 5 slots de Essências preenchíveis e Boss Cérbero do Andar 1.
- Interface de batalha ainda pode ganhar retrato maior dos goblins e animação de pulso no alerta vermelho.
- Regenerar Membro permanece bloqueado (gancho de Mana/Catedral).
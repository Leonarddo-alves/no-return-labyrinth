# Progresso

Etapa 1 (base jogável) — concluída e verificada por sonda automática, 12/12.
Etapa 2 (caverna grande, névoa, giz e portais) — concluída e verificada por sonda, 26/26 + 2/2 frames.
Etapa 3 (combate tático e Família Goblin) — concluída e verificada por sonda: 20/20 asserções,
0 erros de script, mais o smoke de inicialização sem erros.

Funciona: menu com 5 dificuldades e 6 classes (intacto); Andar 1 procedural 90x90 fixo por run,
com salas, túneis, becos, estalagmites e bolsões; nascimento aleatório sobre portal apagado;
conectividade total validada por flood-fill; névoa de 3 estados com LOS por shadowcasting;
tocha encolhendo o raio até quase breu; giz (30 usos, X/Ponto/Círculo, Shift troca, sem custo de turno);
portal azul a 45+ m, portal vermelho único e fenda dourada/roxa entre o Dia 2 e o Dia 6 (36 turnos);
log de 3 linhas; minimapa só para Rastreador com M; câmera 1,4x com limites.
Turnos, sobrevivência, desmaio, descanso e Puxão do Portal no turno 1008 seguem iguais.

Combate: bump-to-attack (FOR/AGI), ataque à distância por clique (Rastreador/Mago, 4 m),
prece do Sacerdote com H (15 turnos), `em_combate` por alerta ou visão, números flutuantes,
tremor, barra de HP acima de goblins feridos e log. Flanqueado/Cercado no HUD.
Ruído de passo (3 m) e de golpe (8 m) alerta e faz a IA perseguir o som fora da visão.
Armadilhas invisíveis no escuro, reveladas com PER >= 6 iluminado ou passivo de Ladino/Rastreador,
desarmadas com E adjacente. Ferimentos persistentes (Sangramento, Fratura, Infecção) e poções Q.
XP único por variante com bestiário; level-up e +2 pontos na Ficha (C). Game Over com resumo e
Nova Tentativa. População observada: 15 Comuns, 5 Arqueiros, 3 Caçadores, 2 Xamãs e 1 Hobgoblin,
com 6 armadilhas e 10 m de zona segura.

Testes: sondas em `.godot/summer_verify/` (20 asserções da etapa 3 + 52 da etapa 2). Geração até a caverna pronta: ~1,1 s.
Capturas: `inicio.jpg`, `cerco_final.jpg`, `cerco.jpg`. As capturas antigas de ferimentos/game over
saíram pretas por atraso de câmera do probe ao teletransportar (não é bug do jogo).

Etapa 4 (combate frontal Fear & Hunger) — concluída e verificada por sonda: 17/17 asserções,
0 erros de script, capturas combate_emboscada.jpg e combate_cinco_partes.jpg.

Funciona: combate em overlay escuro com até 3 goblins, iniciativa do jogador (bump em inimigo
visível) ou emboscada inimiga (perseguição, escuridão ou armadilha); cerco de 3 m no mapa.
Mira anatômica clicável por partes (Tronco/Cabeça matam; Cabeça 25% -> 85% com pernas cortadas;
braço armado destruído desativa a arma/golpe). Estamina permite várias ações: Atacar 12,
Habilidade 18-24 (uma por classe), Defender 8 (-60%, bloqueia amputação e encerra o turno),
Intimidar 10, Fugir 15; recuperação 18 + VIT*2 (metade com Fome < 20%).
Telegrafias de mutilação (Hobgoblin, Caçador) e cântico do Xamã (-18 Sanidade) anunciadas 1 turno
antes, com alerta vermelho na parte; cortar o membro ou Defender cancela. Amputação do jogador:
-25 Sanidade, Sangramento Grave, trauma/panic aura, sanidade 2.5x, braço -35% dano/luz,
pernas -2 m e fuga reduzida. Ficha C lista membros em vermelho; Game Over mostra membros perdidos.
Poções Q só fora de combate (40% HP, estanca Sangramento, -12 Sanidade). XP único e level-up
com +2 pontos continuam. HUD e log com margem fixa de 16 px; HUD oculto durante a batalha.

Etapa 5 (Layout de combate em 3 zonas, Essências, Mochila/Nomeados e Boss Cérbero) — implementada e auditada 100%:
- Layout de combate em 3 zonas fixas (30% Jogador/Aliados, 70% Cards compactos de até 3 inimigos sem sobrepor sprite, rodapé fixo com log e ações 1-6 + menu Habilidade com Essências ativas).
- Essências flutuantes (2%/3%/5%/7%/12% nos Goblins, 75% no Cérbero, multiplicador_drop_essencia), orbe de 20 min (2 turnos protegidos contra avanço do combate), névoa de informação (???), Frasco do Mago, extração por build (incluindo PER/AGI no Caçador), slots selados e desbloqueio automático de Quimera (4 Lendárias idênticas + 1 Boss -> 9 slots).
- Inventário (I), Equipado vs Mochila, Tocha na Mão Secundária, sem trava de classe com penalidade de aptidão, sobrecarga (-2m e +50% cansaço), Largar/Recolher Mochila (B/E), Itens Não-Identificados/Amaldiçoados com trava real em equipar/desequipar, e os 4 Itens Nomeados do Andar 1 com efeitos ativos em combate/exploração.
- Boss opcional Cérbero (gatilho oculto no Dia 7 com 5 variantes abatidas, fuga dos Goblins, perseguição ativa no mapa, Aura de Pavor -6 Sanidade, 5 partes, Patas reduzem esquiva e abrem vulnerabilidade do Corpo, regeneração das 3 cabeças em 2t, 500 XP, 75% Essência, Catalisador de Fenda e Item Nomeado).
- GDD oficial salvo em `GDD.md` na raiz e referenciado em `AGENTS.md`.
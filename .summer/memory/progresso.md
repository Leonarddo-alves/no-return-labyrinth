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

Ajustes pós-Etapa 5 (Balanceamento e QoL):
- Limite dinâmico de ataques por turno em `PlayerCharacter` (base 2 + itens + essências, teto 5), contador `"Ataques: X/Y"` na tela de combate, custos/recuperação de Estamina recalibrados (`22 / 28-35 / 12 / 12 / 18`, regen `16 + VIT`).
- Escala do dia atualizada para 30 min/turno (48 turnos/dia, 336 turnos em 7 dias), dormir no chão (R) de 12h (24 turnos, -25 Fome, -30 Tocha, -75 Cansaço), e fome baseada em atividade (-1.5/turno, -0.4/m ou -0.8/m sobrecarregado, -2.0/rodada de combate e -1.5/ação).
- Indicador visual flutuante de passos (`● ● ○ ○  2/4m`) no `PlayerActor` com destaque em 1 passo restante.
- Movimentação contínua ao segurar WASD/Setas (0.18s inicial / 0.11s repetição) com freios de segurança obrigatórios.
- Menu de pausa (`Esc`) em `PauseMenu` com Configurações (`Ataque Automático`) + botão `[Auto: OFF/ON]` na barra de combate com interrupções de segurança (telégrafo, parte/alvo destruído, HP < 35%, amputação).

Sistemas de Profundidade (Patrulheiro, Classes Secretas, Corrupção do Sacerdote, Saque, Durabilidade e Comida/Paladar):
- Renomeação completa de `Rastreador` para `Patrulheiro` em todos os scripts, UI e docs.
- `classes_secretas: Array[String]` com limite oculto de 3 (`MAX_CLASSES_SECRETAS_OCULTO`) e verificação de conflito sagrado/profano + mensagem diegética no log.
- Corrupção Oculta do Sacerdote (`corrupcao_fe`, estágios 0–4, `cargo_igreja`, `prestigio_igreja`), gatilhos silenciosos (carne de monstro, item amaldiçoado, Essência Xamã/Cérbero, combate com Sanidade < 15%), mensagens diegéticas e conversão no Estágio 4 para `Sacerdote Corrompido` + `Prece Profana`.
- Loot garantido de todos os inimigos (`ItemDB.gerar_saque_inimigo` com durabilidade 30%–75%) + `LootPanel` automático pós-combate e reabrível por `E` no marcador do chão (`ItensField`).
- Durabilidade em armas/escudos/armaduras com alertas progressivos `<50%`/`<25%`/`<5%`/`0%` (pausando Auto-Ataque em `<5%` e `0%`), alerta no HUD e ganchos `calcular_custo_reparo()`/`reparar_completo()`.
- `FoodDB`: comida por tamanho/estado com envelhecimento pelo relógio (inclusive 12h de sono), comidas iniciais por classe, paladar híbrido (classe + sorteio individual sem conflito com comida inicial), carne de monstro por tolerância e sistema de vômito por nojo com 4m de ruído.

Melhorias de Automação (Combate Inteligente + Auto-Comida):
- `BattleState.escolher_melhor_parte_auto()` seleciona automaticamente a parte intacta com maior % de acerto (desempate: letais Cabeça/Tronco -> menor HP da parte -> menor HP do inimigo) sem precisar de clique manual, recalculando no meio do turno se a parte/inimigo cair; mantém todas as interrupções de segurança (telégrafo, HP < 35%, amputação, arma < 5% ou quebrada).
- Comida Automática persistida em `user://config.cfg` (`PauseMenu` + indicador rápido em `InventoryScreen`): toggle, limiar regulável 10%–80% (passos de 5%, padrão 35%) e sub-toggle `Permitir comida arriscada`. Prioridade em `FoodDB.escolher_comida_automatica()` (Frescas com menor validade restante -> Passadas seguras -> arriscadas se permitido), disparando apenas fora de combate com aviso anti-spam.

Aprofundamento das Cavernas (Sanidade em 3 Faixas, POIs e Mapas de Cadáver):
- Sanidade em 3 faixas (`SurvivalState.faixa_sanidade()`, HUD + Combate): Abalado (21-40%: -10% precisão em partes pequenas + sussurros paranoicos), Delírio (1-20%: Vultos Falsos na borda da visão que dissipam a <=2m com -3 Sanidade sem combate, -20% precisão, 15% hesitação/pânico -1 ataque pausando Auto-Ataque), Colapso (0%: Vultos frequentes, -30% precisão, Fugir 2x Estamina=36, 20% passo em pânico aleatório, corrupção oculta acelerada no Sacerdote).
- 12 Pontos de Interesse (`PoiDB`, `PoiModal`, `ItensField`) fora da zona segura de 10m: 5 Cadáveres de Exploradores (equipamento 20-60%, suprimentos, bilhete de lore, 65% Mapa de Cadáver), 2 Altares Profanados (Rezar/Purificar vs Profanar/Vasculhar), 3 Colônias de Cogumelos (Comestível/Alucinógeno/Venenoso revelados por Patrulheiro ou PER>=7) e 2 Acampamentos Abandonados (suprimento + redução drástica de emboscada ao dormir com R a <=2m).
- Mapas de Cadáver (`MapDB`, `Minimap` modo pergaminho): slot inferior oculto para não-Patrulheiros até coletar pergaminho (auto-equipado se vazio, `I` abrir/descartar, `M` alternar/ocultar); Patrulheiro preserva 100% seu mapa real vivo podendo alternar `M` para pergaminhos. 3 tipos secretos com nomes neutros (Tipo A Incompleto 45%, Tipo B Errado 35%, Tipo C Louco 20% com -5 Sanidade na 1ª visualização) e detecção orgânica de contradições riscadas em tinta vermelha.

Sistema de Fogueira e Preparo de Carne:
- Tecla `F` (input `fogueira`) e interação `E` em Acampamento Abandonado montam/acendem fogueira (1 Óleo de Tocha ou 40% Tocha + 1 turno; metade do recurso / 20% Tocha e dobro da duração 12t vs 6t em Acampamento), bloqueado em combate ou com inimigos visíveis <4m.
- `FogOfWar.adicionar_luz_extra()` ilumina 8m reais ao redor da fogueira (anulando penalidade de escuro); conforto térmico a <=2m recupera +3 Sanidade até 60% e reduz ganho de Cansaço; `ItensField` renderiza chama animada + `PointLight2D` + partículas (e "Brasas Apagadas" ao terminar/apagar).
- `CampfireModal` (`E` na fogueira): assa Carne de Monstro (bloqueia Estragada, recupera Passada, renomeia, troca tag crua->assada, renova validade 24h Fresca + 12h Passada, corta Sanidade pela metade; Patrulheiro 0 Sanidade e 0% vômito; `tempero_caro` corta mais 50% e bloqueia vômito; Sacerdote mantém 75% da corrupção oculta) e Cogumelos (neutraliza Venenoso, reduz Alucinógeno pela metade).
- Atração real de IA: luz da fogueira atrai monstros em 14m (`CombatState.atrair_por_luz_fogueira`); `[Assar]` cria nuvem de cheiro persistente de 4 turnos (2h, raio 20m pelos corredores via `atrair_por_cheiro`, mesmo apagando a fogueira), com alerta e freio de movimento ao entrar no círculo iluminado de 8m.
- Sono de 12h (`R`) a <=2m de fogueira acesa consome a fogueira, concede +15 Sanidade extra e melhor recuperação de Cansaço/HP sem penalidade de escuro, elevando risco de emboscada em chão comum (45%/65% com cheiro) mas mantido em 5% em Acampamento Abandonado.
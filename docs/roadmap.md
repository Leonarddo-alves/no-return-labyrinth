# NO RETURN: LABYRINTH
## ROADMAP DE DESENVOLVIMENTO — V3.0 (4 Milestones)

**Estúdio:** Octa Interactive  
**Engine:** Godot 4.7.2 (GDScript)  
**Plataforma:** PC / Steam  
**Formato:** 2D, base `1280×720` (16:9)  
**Gênero:** Roguelike Tático Dark Fantasy  
**Abordagem:** Desenvolvimento integrado (alinhado a [GDD.md](GDD.md), [ARQUITETURA.md](ARQUITETURA.md) e [morte_sistema.md](morte_sistema.md))

> **Legenda de Status:** `[x]` Implementado e validado na base atual · `[~]` Existe na base solo, precisa adaptar/reformular · `[ ]` Novo a implementar

---

## 1. Filosofia e Regras Obrigatórias

1. Cada funcionalidade deve ser integrada ao fluxo jogável real.
2. Reutilizar e evoluir `PlayerCharacter`, `RunState`, `BattleState`, `Caverna` e demais módulos existentes antes de criar novos.
3. Não criar versões duplicadas de gerenciadores, dados ou sistemas.
4. Validar no Godot 4.7.2 (**0 erros e 0 warnings**) antes de avançar de tarefa.
5. **Proibição de conclusão fictícia:** não marcar concluído com UI sem lógica, dados sem persistência necessária, mocks desconectados ou testes pendentes.
6. Manter `docs/GDD.md`, `docs/ARQUITETURA.md`, `docs/roadmap.md` e `docs/tasks.md` sincronizados a cada entrega.

---

## 2. MILESTONE 1 — LOOP COMPLETO DA EXPEDIÇÃO & REESTRUTURAÇÃO BASE

**Prioridade máxima.**  
**Objetivo:** Conectar Cidade mínima → Contratação de Party (4 integrantes) → Labirinto procedural controlado (com Arena do Cérbero e Patrulheiro reformulado) → Combate tático em grupo → Sobrevivência → Permadeath/Sucessão (*Sem Retorno*) → Puxão do Dia 7 → Persistência Ironman.

### 2.1 Arquitetura Base, Persistência Ironman e Saneamento de Balanceamento
- [x] Inspecionar arquitetura atual (49 scripts em `scripts/`) e documentar em `docs/ARQUITETURA.md`.
- [ ] Corrigir balanceamento pendente da base: restringir amputação instantânea da *Mordida Dilacerante* apenas a membros (sem insta-kill em tronco/boss), aplicar teto em `bonus_alcance_essencia` (`+1m`/Boss único, máx. `+3m`), deduplicar habilidades repetidas no menu de essências e remover o atalho temporário `F9`.
- [ ] Implementar `CharacterRecord` para **dados permanentes** (identidade, nome, classe base, classes secretas, atributos permanentes, nível/XP/bestiário, Essências seladas, **amputações/membros intactos**, **corrupção oculta/cargo/prestígio na Igreja**, cicatrizes, traumas, reputação, histórico, paladar, equipamentos persistentes, estado vivo/morto).
- [ ] Adaptar `PlayerCharacter` para operar vinculado a `CharacterRecord` (reutilizado por protagonista e NPCs).
- [ ] Implementar `ExpeditionState` para **dados temporários** (HP/Estamina atuais, posição, Fome, Cansaço, Sanidade atual, Tocha, ferimentos temporários, mochila da expedição, `seed`, `generator_version`, progresso do mapa, inimigos, armadilhas, POIs, fogueiras e cheiros).
- [ ] Implementar `ExpeditionRecord` para histórico imutável de expedições concluídas ou fracassadas.
- [ ] Evoluir `RunState` para `GameManager` (mantendo fachada compatível) coordenando campanha, ouro, semana, Baú, Cemitério, roster da Taverna e expedição ativa.
- [ ] Implementar `SaveManager` (JSON versionado em `user://saves/`, gravação atômica `.tmp` → rename) com auto-save Ironman obrigatório.

### 2.2 Hub Mínimo da Cidade (`city_hub.tscn`)
- [ ] Criar cena compacta do Hub da Cidade e fluxo `Menu → Cidade → Labirinto → Resumo → Cidade`.
- [ ] Implementar **Taverna** com geração/listagem e contratação básica de até 3 NPCs.
- [ ] Implementar **Mercador** com compra/venda de itens (incluindo Tempero Caro, Óleo, Comida) e reparo básico usando `Inventory.calcular_custo_reparo()`.
- [ ] Implementar **Baú** persistente de armazenamento de itens na cidade (isento da expedição).
- [ ] Implementar **Cemitério** exibindo o histórico completo dos personagens mortos.
- [ ] Integrar retorno de expedição (Puxão do Dia 7 ou Morte/Sucessão) com tela de resultados e regra anti-softlock (criação de novo protagonista preservando legado da cidade).

### 2.3 Party de Quatro Integrantes e Combate Tático
- [x] Combate frontal tático estilo Fear & Hunger (`BattleState` / `BattleOverlay`), mira por membros, dano localizado, sangramento, amputações, telegrafias, durabilidade e Ataque Automático inteligente.
- [x] Limite dinâmico de ações ofensivas por turno (`2` base + itens + essências, teto `5`).
- [~] Expandir `ExpeditionState` e exploração para **party de até 4 integrantes** (protagonista + até 3 NPCs contratados) com sobrevivência e inventário individuais.
- [~] Expandir `BattleState` e `BattleOverlay` (Zona Esquerda 30%) para suportar até **4 aliados simultâneos** com seleção, comandos individuais, limite de ataques **por integrante** e comportamento automático configurável por NPC (sem impedir controle manual).
- [ ] Implementar sinergias cooperativas iniciais entre as 6 classes base (sem tornar nenhuma classe obrigatória).

### 2.4 Gerador Procedural Controlado e Reformulação do Andar 1
- [x] Gerador procedural `90×90` por `seed` (`Caverna`), flood-fill, inimigos (5 mutações de Goblins), armadilhas, 3 portais e 12 POIs.
- [ ] Registrar `generator_version` e separar sub-RNGs (layout / inimigos / POIs / loot) para reprodutibilidade determinística.
- [ ] Implementar suporte a **salas especiais e arenas de chefes desenhadas à mão** carimbadas e conectadas no gerador procedural.
- [ ] Criar a **Arena Fixa do Cérbero** desenhada à mão no Andar 1 e conectar o evento do Dia 7 a ela.
- [~] **Reformular cartografia do Patrulheiro:** remover o minimapa automático completo da classe e implementar detecção/identificação ativa de estruturas, armadilhas e POIs próximos (sem revelar o mapa gratuitamente).
- [x] Manter Fog of War em 3 estados, Tocha, Giz, Mochila largável, Fome, Cansaço, Sanidade em 3 faixas, Corrupção Oculta, Comida/Paladar/Auto-Comida, Mapas de Cadáver (Tipos A/B/C com tinta vermelha), Fogueira/Assar/Cheiro e ciclo de 7 dias (`336 turnos`).
- [~] Integrar sobrevivência (Fome, Cansaço, Sanidade, Fogueira, Sono 12h) para todos os integrantes da party.

### 2.5 Permadeath Ironman, Cemitério, Cadáveres Persistentes e Sucessão
- [ ] Garantir gravação Ironman imediata na morte (impedindo ressurreição ou reload para desfazer mortes).
- [ ] Registrar mortes completas no Cemitério (`CharacterRecord` + `ExpeditionRecord`).
- [ ] Substituir até **2 dos 5 Cadáveres de Exploradores** do andar por cadáveres reais de personagens mortos ali em expedições anteriores (preservando equipamentos até serem recolhidos).
- [ ] Implementar avaliação de **Desfecho de Sobreviventes** (respeitando *Sem Retorno*): **Continuidade** (jogador assume NPC elegível até o Puxão do Dia 7), **Recuo/Fuga simulados até o Puxão do Dia 7** ou **Colapso**.

**Critérios de Validação do Milestone 1:**
- Campanha persiste entre sessões em modo Ironman sem corrupção.
- Mesmo `seed` + `generator_version` reproduzem o layout e preservam a Arena do Cérbero.
- Party de 4 integrantes funciona do Hub da Cidade até o fim do Dia 7 ou Morte/Sucessão, retornando ao Hub com Cemitério, Baú e legado intactos.

---

## 3. MILESTONE 2 — UX/UI, CONSEQUÊNCIAS E SERVIÇOS CENTRAIS DA CIDADE

**Objetivo:** Elevar clareza visual e tática da interface, ativar consequências psicológicas/físicas persistentes e entregar os serviços econômicos e religiosos centrais da cidade definidos no GDD.

### 3.1 Menu Integrado e Inventário Estilo Diablo
- [ ] Criar menu integrado por abas (Equipamentos, Mochila, Essências/Ancião, Títulos, Guia) conectado aos 4 integrantes da party.
- [ ] Implementar silhueta de personagem com drag-and-drop, tooltips comparativos (ganhos/perdas) e cálculo de **`Total Power`** (indicador de referência, nunca valor absoluto).

### 3.2 HUD Anatômica de Membros (Party)
- [ ] Desenvolver silhuetas anatômicas visuais para os 4 integrantes (dano por região, sangramentos, ferimentos e amputações).
- [ ] Bloquear automaticamente slots de equipamentos incompatíveis com membros amputados.

### 3.3 Identificação Seletiva e Ocultista
- [~] Ajustar drops e `ItemDB`: **itens comuns sempre vêm identificados**; **apenas Itens Nomeados e Únicos** caem não-identificados (com chance de maldição ao equipar às cegas).
- [ ] Implementar NPC **Ocultista** na cidade para serviço pago de identificação.

### 3.4 Serviços Centrais da Cidade (GDD)
- [ ] Implementar **Praça da Alfândega** (`25%` de imposto sobre itens na mochila; equipamentos no corpo isentos) + janela semanal de 1 hora do Grande Portal.
- [ ] Implementar **Taxa Semanal do Reino** e sistema básico de **Agiotas/Dívidas**.
- [ ] Implementar **Catedral** (penitência para reduzir Corrupção do Sacerdote, reação a cargos/excomunhão, regeneração cara de membros amputados e tratamento de traumas).
- [ ] Implementar **Xamã** (remoção exponencial de todas as cópias iguais de uma Essência + perda severa de Sanidade).

### 3.5 Cicatrizes, Traumas, Recuperação e Reputação dos NPCs
- [ ] Implementar cicatrizes e sequelas físicas permanentes em `CharacterRecord`.
- [ ] Implementar sistema de traumas psicológicos (limite máximo de 2 ativos por personagem) e recuperação gradual na cidade (Estalagem, Taverna, Catedral, eventos).
- [ ] Implementar reputação dinâmica, histórico real, títulos emergentes e conhecimento regional moderado de NPCs veteranos.

### 3.6 Tutorial Contextual e Guia
- [ ] Implementar gatilhos contextuais não-intrusivos nas primeiras ações (combate/mira, Fog of War/cartografia, sobrevivência, mochila largável, permadeath) + aba permanente de Guia.

**Critérios de Validação do Milestone 2:**
- Inventário Diablo, HUD anatômica e bloqueio de slots refletem fielmente os 4 integrantes.
- Identificação Seletiva no Ocultista, Alfândega 25%, Catedral e Xamã integrados à economia.
- Cicatrizes, traumas e reputação persistem entre expedições sem penalidades infinitas.

---

## 4. MILESTONE 3 — ANDARES 2 A 9, ANOMALIAS, ANCIÕES E CLASSES SECRETAS

**Objetivo:** Entregar a profundidade vertical completa do labirinto e o sistema de builds avançadas do GDD.

### 4.1 Andares 2 a 9 e Chefes de Andar
- [ ] Criar temas, biomas, famílias de monstros, mini-chefes (a partir do Andar 2), Essências, Itens Nomeados e **arenas fixas manuais de Chefes** para os Andares 2 a 9.
- [ ] Conectar os Portais Azuis sequenciais (`1 → 9`) e escalonamento de recompensas/ameaças.

### 4.2 Andar Vermelho (Anomalias) e Andar Dourado (Fenda Oculta)
- [ ] Implementar saltos do **Portal Vermelho** (`1→3`, `3→5`, `5→7`, `7→9`) com alta taxa de Essências e Nomeados.
- [ ] Implementar o **Andar Dourado** (15 salas lineares em 5 ciclos de 3 salas: `Aleatórios → N Mini-chefes → N Chefes`, `N = 1..5`) acessível via Fenda Oculta + Catalisador de Fenda.

### 4.3 Os 6 Anciões e as 38 Classes Secretas
- [ ] Implementar os **6 Anciões** (5 trilhas de 5 níveis por classe base; escolha permanente de 1 trilha por run; níveis 2–5 ocultos `???` até comprar informação) integrados à aba do inventário.
- [ ] Implementar o catálogo completo das **38 Classes Secretas** (8 universais + 5 exclusivas por classe base), respeitando o limite oculto de 3 e conflitos de alinhamento.

### 4.4 Mundo Vivo, Testemunhas e Rivais
- [ ] Implementar equipes rivais/aliadas no labirinto com Sanidade e paladar próprios (`FoodDB`).
- [ ] Implementar sistema de **Testemunhas** (crimes só mancham reputação se houver sobrevivente), placas da Guilda e **Organização Caçadora de Aventureiros**.

**Critérios de Validação do Milestone 3:**
- Progressão completa do Andar 1 ao Andar 9, Anomalias e Andar Dourado jogável sem placeholders.
- Anciões e Classes Secretas funcionam sem conflitos de balanceamento ou regressões no Milestone 1/2.

---

## 5. MILESTONE 4 — CIDADE COMPLETA, ECONOMIA FLUIDA, NOBREZA, FINAIS E STEAM

**Objetivo:** Expandir a cidade para área caminhável completa, fechar economia avançada, progressão social, os 4 finais, arte definitiva e build pronta para Steam.

### 5.1 Cidade Completa Caminhável e Fast Travel
- [ ] Expandir o Hub da Cidade para área caminhável compacta (estilo Ato 1 de Diablo 3) com Guilda, Ocultista, Catedral, Xamã, Alfândega, Taverna, Ferreiro, Mercador, Cemitério e Mural de Mercado.
- [ ] Implementar seguidores visuais da party na cidade e **mapa clicável com Fast Travel (`M` via `Marker2D`)**.

### 5.2 Contratos Avançados e Modificadores de Classe
- [ ] Implementar contratos renováveis/canceláveis pré-expedição com divisão de espólios baseada em `Total Power`, utilidade de classe e contribuição real.
- [ ] Implementar exigências especiais para contratação de Mago e remuneração cartográfica específica para Patrulheiro.

### 5.3 Economia Fluida e Moradia
- [ ] Implementar preços dinâmicos (raridade, demandas diárias, saturação de oferta e bônus de colecionador para Nomeados identificados).
- [ ] Implementar **Estalagem (aluguel em 3 tiers)** e **Compra de Casas (3 tiers)** eliminando aluguel e expandindo capacidade do Baú.

### 5.4 Títulos Competitivos, Patrocínio e Nobreza Real
- [ ] Implementar 2 slots de títulos (**Nobreza** e **Popularidade**), registro de golpe final/participação em chefes e integração com contratos/diálogos.
- [ ] Implementar patrocínio de Casas Nobres (ouro, equipamentos, essências) e **Reconhecimento Real** concedido pelo Rei por feitos extraordinários.

### 5.5 Os 4 Finais, Arte Final e Polimento Steam
- [ ] Implementar os 4 finais conectados às decisões da campanha:
  1. *Conquistador do Labirinto*
  2. *Senhor da Cidade*
  3. *Novo Monarca do Abismo*
  4. *Desertor / Além dos Muros*
- [ ] Consolidar modo Ironman definitivo, Cemitério completo e telas de legado.
- [ ] Substituir sprites placeholders por **pixel art final** (protagonistas, variantes de desmembramento, NPCs e monstros) + customização visual básica.
- [ ] Expandir/finalizar **Menu Principal** (`main.tscn`) com gerenciamento de campanhas/saves, revisão geral de UX/animações/áudio, balanceamento, estabilidade e integração Steam.

**Critérios de Validação do Milestone 4:**
- Cidade completa, economia dinâmica, moradia, títulos e os 4 finais alcançáveis e testados.
- Build Steam estável, 0 erros/0 warnings, arte e interface consistentes em 16:9.

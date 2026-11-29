# No Return: Labyrinth — Game Design Document (GDD)

> **Instrução para Agentes de Código (Antigravity / Godot):** Este documento é a **Fonte Oficial de Verdade** de regras de *No Return: Labyrinth*. Antes de implementar ou alterar mecânicas, consulte este arquivo (e [AGENTS.md](AGENTS.md), [ARQUITETURA.md](ARQUITETURA.md), [morte_sistema.md](morte_sistema.md)) e preserve estritamente as fórmulas, limites e decisões definidas abaixo.

---

## 1. Visão Geral do Projeto
* **Título:** No Return: Labyrinth
* **Estúdio:** Octa Interactive
* **Gênero:** RPG Roguelike Tático 2D Top-Down de Fantasia Sombria e Sobrevivência
* **Plataforma / Formato:** PC (Steam), resolução base `1280×720` (16:9), Pixel Art sombria
* **Engine:** Godot 4.7.2 (GDScript)
* **Modo:** Single-player com gerenciamento de **Party de até 4 integrantes** (protagonista + até 3 NPCs contratáveis); exploração solo é permitida, porém extremamente punitiva.
* **Pilares Inegociáveis:** **Sem Retorno** (sem fuga antecipada até o Puxão do Dia 7), **Permadeath / Ironman** (com Cemitério, Sucessão e Legado), **Party de 4 Integrantes** e **Labirinto Procedural Controlado** (`seed` versionada + salas/arenas manuais).
* **Arquitetura Base:** Dados puros em `RefCounted` (`scripts/model/player_character.gd`, evoluindo para `CharacterRecord` + `ExpeditionState` + `SaveManager` no Milestone 1).

---

## 2. Dificuldades, Classes Base e Party

### 2.1. Dificuldades (5 Níveis)
Escalam o dreno de sobrevivência e o HP/dano dos inimigos:
1. **Muito Fácil:** Dreno `0.7x` | Inimigos `0.75x`
2. **Fácil *(Recomendada)*:** Dreno `1.0x` | Inimigos `1.0x`
3. **Normal:** Dreno `1.2x` | Inimigos `1.2x`
4. **Difícil:** Dreno `1.35x` | Inimigos `1.4x`
5. **Muito Difícil:** Dreno `1.5x` | Inimigos `1.6x` *(risco de desmaio começa em 90% de Cansaço)*

### 2.2. Classes Iniciais (6 Classes Base)
Cada classe mantém sua identidade base mesmo após desbloquear Classes Secretas (com **limite oculto de até 3 Classes Secretas** em `classes_secretas`, nunca exibido como `X/3` na UI, e bloqueio por conflito de alinhamento sagrado/profano). Nenhuma classe é obrigatória para concluir uma expedição:
* **Bárbaro:** FOR 8, VIT 8, AGI 4, INT 2, PER 3
* **Guerreiro:** FOR 6, VIT 7, AGI 5, INT 3, PER 4 *(sinergia em grupo: proteção de aliados vulneráveis)*
* **Ladino:** FOR 3, VIT 4, AGI 8, INT 4, PER 6 *(sinergia em grupo: bônus contra inimigos distraídos/flanqueados; revela/desarma armadilhas)*
* **Patrulheiro:** FOR 4, VIT 5, AGI 6, INT 4, PER 8 *(cartografia especializada: detecta/identifica estruturas, armadilhas e Pontos de Interesse sem revelar todo o mapa gratuitamente; alta tolerância a Carne de Monstro e 0 perda de Sanidade em Carne de Monstro Assada)*
* **Mago:** FOR 2, VIT 3, AGI 4, INT 9, PER 6 *(única classe capaz de usar Frascos de Essência; dano e controle mágico)*
* **Sacerdote:** FOR 4, VIT 6, AGI 4, INT 7, PER 5 *(cura Sanidade/ferimentos e estabiliza sangramentos; magia tardia de regeneração de membros bloqueada por alto custo de Mana; sujeito à **Corrupção Oculta da Fé**)*

### 2.2.1. Corrupção Oculta do Sacerdote (Sem Barra ou Número na UI — Permanente em `CharacterRecord`)
* Variáveis ocultas no backend (`corrupcao_fe` 0–100, `estagio_corrupcao` 0–4, `cargo_igreja`, `prestigio_igreja`):
  * **Gatilhos no Andar 1:** Comer Carne de Monstro (`+12` Pequena, `+18` Média, `+25` Grande — ou `75%` desses valores se **Assada**: `+9`/`+14`/`+19`), equipar Item Amaldiçoado (`+15`), absorver Essência sombria/abissal (`Goblin Xamã +15`, `Cérbero +25`), profanar Altar (`+22`), passar turnos em combate com Sanidade `< 15%` (`+2/turno`, ou `+5/turno` em Colapso `0%`) e permanecer em Colapso `0%` na exploração (`+3/turno`). **Purificar Altar** reduz `-10` de Corrupção (se ainda não excomungado).
  * **Estágio 0 (0–19):** Íntegro (`Clérigo Reconhecido`, prestígio `100`).
  * **Estágio 1 (20–44):** Sinais Sutis (`Clérigo Sob Suspeita`, prestígio `75`) — aviso diegético no log (reflexo na água).
  * **Estágio 2 (45–69):** Rebaixado (`Clérigo Rebaixado`, prestígio `40`) — preces ecoam frias; a Ordem notará a mancha.
  * **Estágio 3 (70–99):** Alerta Crítico (`Clérigo Em Penitência`, prestígio `15`) — à beira da expulsão da Catedral.
  * **Estágio 4 (100):** **Excomungado** (`prestigio_igreja = 0`) — `classe_base` converte para **`Sacerdote Corrompido`**, inverte o paladar (Carne de Monstro drena muito menos Sanidade; `Pão Consagrado` causa Nojo) e converte `"Prece de Clareza"` em **`"Prece Profana"`** (custa Vida + Estamina com pulso sombrio).

### 2.3. Sistema de Party (Até 4 Integrantes) *(Alvo do Milestone 1)*
* **Composição:** 1 Protagonista + até **3 NPCs contratados** na Taverna da cidade.
* **Individualidade:** Cada integrante possui ficha completa própria (`CharacterRecord` permanente + estado temporário na expedição): atributos, equipamentos, membros intactos, ferimentos, cicatrizes, traumas, paladar, Fome, Cansaço e Sanidade.
* **Exploração:** O grupo navega sob liderança do protagonista (seguidores acompanham o líder no grid); o peso/mochila e os consumos de sobrevivência são rastreados por integrante.
* **Combate:** Comandos individuais para cada integrante da party, com opção de **comportamento automático configurável** por NPC ou grupo (sempre permitindo assumir o controle manual). O limite dinâmico de ataques por turno (`2` base, até `5`) aplica-se **por integrante**.
* **Morte Permanente e Sucessão:** Cada integrante pode morrer permanentemente (ver Seção 8 e [morte_sistema.md](morte_sistema.md)).

### 2.4. Fórmulas de Atributos e Escala
* **Escala do Grid:** 1 quadrado = 1 metro (`32 px` em tela).
* **HP Máximo:** `60 + (VIT * 10)`
* **Estamina Máxima:** `40 + (AGI * 6)`
* **Capacidade de Peso:** `50 + (FOR * 10)` kg
* **Movimento por Turno:** `min(5, 2 + floor(AGI / 2)) + bonus_alcance_essencia`
  * *Regra rígida:* O teto natural de movimento é **5 metros**. Apenas Essências de Boss podem somar em `bonus_alcance_essencia` — limitado a `+1m` por tipo único de Boss (teto de bônus de essência: `+3m`, evitando empilhamento infinito na Quimera).

---

## 3. Exploração, Cartografia, Sobrevivência e Tempo

### 3.1. Relógio da Distorção Espaço-Tempo
* **1 turno na dungeon = 30 minutos.**
* **Duração da expedição:** 7 dias completos — do **Dia 1 (00:00)** até o **Dia 7 (23:59)** (`168 horas / 48 turnos por dia / 336 turnos totais`).
* **Dia 7 (Escalada e Puxão Automático):** O Dia 7 não é derrota automática — representa escalada máxima de ameaça (como o evento do Cérbero no Andar 1). Ao encerrar 23:59 do Dia 7, todos os sobreviventes são puxados instantaneamente de volta à superfície (praça da cidade vigiada pela guarda real).

### 3.2. Geração Procedural Controlada, Visão e Cartografia
* **Geração Procedural Controlada (`seed` + `generator_version`):** Layout procedural grande (`90×90` no Andar 1) gerado uma única vez por expedição e reproduzível pela mesma `seed` e versão do gerador. Combina salas/corredores/inimigos/armadilhas/recursos/portais procedurais com **estruturas desenhadas manualmente preservadas** (arenas de chefes — incluindo a **Arena Fixa do Cérbero** no Andar 1 —, salas especiais e encontros narrativos), garantindo conectividade total.
* **Fog of War (3 Estados):** Não explorado (preto), Explorado fora de visão (acinzentado/estático), Em visão atual (iluminado por Tocha + PER e por Fogueiras acesas em raio de 8m, bloqueado por rochas/estalagmites).
* **Cartografia do Patrulheiro *(Reformulação no Milestone 1)*:**
  * O Patrulheiro **não revela gratuitamente todo o mapa** em minimapa automático completo; sua vantagem cartográfica passa a ser **detectar e identificar estruturas próximas, armadilhas e Pontos de Interesse (POIs)** (além de identificar cogumelos e pistas no ambiente).
  * O conhecimento de expedições anteriores **não revela automaticamente** o layout de uma nova `seed`.
  * **NPCs veteranos** podem oferecer conhecimento regional moderado (alertas sobre perigos/tipos de estrutura já enfrentados naquele andar).
* **Mapas de Cadáver no Slot Inferior (tecla `M`):**
  * O slot inferior direito permanece oculto até o grupo encontrar um **Mapa de Cadáver** (`mapa_cadaver`) em um cadáver de explorador (auto-equipado se vazio; gerenciável em `I` para abrir/descartar e alternável/ocultável com `M`).
  * **3 Tipos Secretos (nomes neutros — nunca revelados no título):**
    1. **Tipo A — Incompleto (45%):** Recorte real (~30–40% da caverna) com 1 Portal ou POI real marcado com `"X"`; estático.
    2. **Tipo B — Errado / Falso (35%):** Estética legítima com posição estimada, mas deliberadamente distorcido (corredores falsos em rocha sólida, paredes falsas e `"X"` vazios).
    3. **Tipo C — Rabisco de Louco (20%):** Rabiscos caóticos desconexos; drena `-5` de Sanidade na primeira visualização.
  * **Descoberta Orgânica de Erros:** Contradições descobertas ao explorar são riscadas em **tinta vermelha** no pergaminho, disparando aviso no log na primeira contradição.
* **Marcação com Giz:** Todas as classes marcam chão/paredes com giz (`G`, sem custo de turno; `Shift+G` troca símbolo).
* **Movimentação Contínua e Indicador de Passos:** Segurar WASD/Setas move continuamente (`~0.18s` inicial / `~0.11s` repetição) com **freios de segurança obrigatórios** (inimigo avistado/combate, parede, armadilha revelada, portal, POI, fogueira, orbe de Essência, vulto dissipado, inimigo entrando na luz da fogueira ou alertas críticos de Cansaço/Fome/Tocha). Indicador flutuante acima do sprite (`● ● ○ ○  2/4m`).

### 3.3. Barras de Sobrevivência (Padronizadas: Fome, Cansaço, Tocha e Sanidade)
* **Fome (`100% → 0%`) — Baseada em Atividade:**
  * `-1.5` por turno de exploração; `-0.4/m` ao andar (`-0.8/m` Sobrecarregado); `-2.0` por rodada de combate + `-1.5` por ação de `[Atacar]`, `[Habilidade]` ou `[Fugir]`.
  * **Infecção** dobra toda perda (`2x`). Abaixo de `20%` (Fome crítica): reduz recuperação de Estamina pela metade, drena HP e alerta.
* **Cansaço (`0% → 100%`):** *(termo oficial único — não usar "Fadiga")*
  * `+2.8/turno` base, `+1.4` ao gastar todos os passos, `1.5x` se Sobrecarregado (`-20%` perto de fogueira acesa). Alerta em `85%`; atingir o limite causa desmaio involuntário (3 turnos).
  * **Dormir no chão (`R`):** Avança **12 horas (24 turnos)**, recuperando `-75` Cansaço (`-90` perto de fogueira) e Estamina cheia, consumindo `-25` Fome e `-30` Tocha.
* **Tocha (`100% → 0%`):** Encolhe o raio de luz até o breu (`-2.2/turno`). **Ocupa a Mão Secundária** (equipar escudo ou arma de 2 mãos guarda a tocha e reduz visão, salvo dentro dos 8m de uma Fogueira acesa).
* **Sanidade (`100% → 0%`) e Consequências em 3 Faixas:** Cai `3x` mais rápido no escuro (`-0.30/turno` base). A **Moral** dos NPCs deriva da Sanidade + personalidade + traumas. Estado exibido discretamente abaixo de `41%`:
  * **Abalado (`21%–40%`):** `-10%` precisão em partes pequenas (`Cabeça`, `Braços`, `Mão`) + sussurros paranoicos no log.
  * **Delírio (`1%–20%`):** Alucinações de **"Vulto Falso"** na borda da visão (nunca entra em combate; dissipa a `≤ 2m` com `-3` Sanidade); `-20%` precisão em combate; `15%` de chance por turno de hesitar em pânico (`-1` ataque no turno e pausa Auto-Ataque).
  * **Colapso (`0%`):** Vultos frequentes; `-30%` precisão; custo de `[Fugir]` dobrado (`36` Est); `20%` de passo em pânico aleatório ao andar; corrupção oculta acelerada no Sacerdote (`+3/t` exploração, `+5/t` combate).

---

## 4. Sistema de Portais (Regra Sem Retorno)

### 4.1. Entrada Semanal
* O Grande Portal na superfície abre em local fixo, 1 vez por semana, por **apenas 1 hora**. Perder a janela deixa o grupo na superfície pagando a taxa semanal *(Milestone 2)*.
* Toda expedição começa no **Andar 1**. Descer de andar é **Sem Retorno** até o Puxão do Dia 7.

### 4.2. Tipos de Portais
1. **Portal Azul (Avanço Padrão):** Leva ao próximo andar sequencial (`1 → 2`, etc.).
2. **Portal Vermelho (Anomalia / Atalho):** 1 por mapa. Pula para andares mais fundos (`1→até 3`, `3→até 5`, `5→até 7`, `7→até 9`) com chance alta de Essências e Itens Nomeados.
3. **Portal Dourado / Roxo (Fenda Oculta):** Temporário (`12 turnos / 6 horas`, agendado entre Dia 2 e Dia 6). Exige encontrar a fenda **E** gastar um **Catalisador de Fenda** (drop de Lendários ou Bosses).
   * **Andar Dourado *(Milestone 3)* — 15 Salas em 5 Ciclos de 3 Salas:** `Aleatórios → N Mini-chefes → N Chefes` (`N = 1..5`), com drop altíssimo escalável sala a sala.

---

## 5. Sistema de Combate (Frontal Tático com Desmembramento)

### 5.1. Iniciativa, Cerco e Economia de Ações
* **Iniciativa:** Quem inicia o encontro age primeiro (avanço visível = turno do grupo; emboscada/armadilha/perseguição = turno inimigo).
* **Cerco no Mapa:** Inimigos a até 3m entram juntos na batalha (máximo 3 inimigos simultâneos).
* **Limite Dinâmico de Ataques por Turno (por integrante):**
  * `get_max_ataques_turno() = min(5, ataques_turno_base [2] + bonus_ataques_item + bonus_ataques_essencia)`.
  * Exibido como `"Ataques: X/Y"`. Apenas ações ofensivas consomem o contador (`[Defender]`, `[Intimidar]`, `[Fugir]` e `[Encerrar Turno]` seguem livres).
  * **Custos de Estamina:** Atacar `22`, Habilidade `28–35` (Guerreiro/Sacerdote `28`, Ladino/Patrulheiro `30`, Bárbaro `34`, Mago `35`), Defender `12`, Intimidar `12`, Fugir `18` (`36` em Colapso).
  * **Recuperação no início do turno em combate:** `16 + VIT` (metade se Fome `< 20%`).
* **Ataque Automático Inteligente (`Esc` + `[Auto: OFF/ON]`):** Escolhe automaticamente a parte intacta com maior % de acerto (desempate: letais → menor HP da parte → menor HP do inimigo), recalculando no meio do turno se a parte cair. **Freios obrigatórios:** telégrafo pesado/mutilador, HP `< 35%`, amputação sofrida, hesitação por pânico ou arma `< 5%` / quebrada (`0%`).
* **Telegrafias (Sem Cara ou Coroa):** Golpes pesados/mutiladores são anunciados 1 turno antes; cortar o membro atacante ou usar **Defender** (`-60%` dano e bloqueia amputação) neutraliza a mutilação.

### 5.2. Mira Anatômica e Amputações Permanentes (`CharacterRecord`)
* **Inimigos:** Destruir **Tronco** ou **Cabeça** mata (salvo Cérbero, cujas cabeças regeneram em 2t). Cabeça começa em `25%`, sobe para `85%` com **Pernas** destruídas. Destruir o **Braço Armado** neutraliza a arma/telegrafia.
* **Amputação no Jogador/NPCs (`membros_intactos` — permanente entre expedições):**
  * `-1 Braço`: `-35%` dano/luz; `-2 Braços`: impede armas e bloqueia slots incompatíveis.
  * `-1 Perna`: `-2m` movimento (mín 1m) e metade da fuga; `-2 Pernas`: `1m` movimento e sem fuga.
  * **Choque:** `-25 Sanidade`, Sangramento Grave, `trauma_mutilacao` e `panico_party_aura` (`2.5x` dreno de Sanidade).
  * **Regeneração:** Apenas pagando caro na **Catedral** *(Milestone 2)* ou magia avançada de **Sacerdote**.

### 5.3. Poções e Regra de XP Único
* **Poções (`Q`):** **BLOQUEADAS em combate** (única exceção: classe secreta *Profeta do Vazio*). Fora de combate restauram `40%` HP, estancam sangramento e drenam Sanidade.
* **XP Único:** 1º abate de cada variante concede XP cheio; a partir do 2º abate da mesma variante concede **exatamente 1 XP**.

---

## 6. Sistema de Essências
* **Raridade de Drop:** `2%–7%` (Base/Comum/Raro/Épico), `12%` (Lendário), **`75%` no Boss**. Escalado por `multiplicador_drop_essencia` em Andares Vermelho/Dourado.
* **Orbe Flutuante:** Permanece **2 turnos (60 min)** sobre o cadáver antes de dissipar.
* **Armazenamento:** Apenas **Mago** com **Frasco de Essência** pode engarrafar na mochila.
* **Informação Oculta:** Essências inéditas exibem `Nome [Rank] — Efeitos: ???` até absorvidas ou compradas.
* **Absorção e Slots:** Sem rejeição nem nível mínimo; eficiência escala com atributos compatíveis; **5 slots fixos** (permite repetidas; deduplicar habilidades ativas repetidas no menu de combate). Remoção no **Xamã da cidade** arranca todas as cópias iguais com custo exponencial e perda severa de Sanidade.
* **Regra de Balanceamento (`Mordida Dilacerante`):** Amputação instantânea aplica-se **somente a membros** (`braco`, `pernas`, `mao`), nunca dando insta-kill em `tronco`/`corpo` ou cabeças de Boss.
* **Classe Secreta Quimera *(Universal)*:** **4 Essências Lendárias idênticas + 1 Essência de Boss** → expande os slots de **5 para 9**.

---

## 7. Equipamentos, Identificação Seletiva, Durabilidade, Saque e Comida

### 7.1. Equipamentos, Mochila e Identificação Seletiva *(Alinhado ao Milestone 2)*
* **Sem trava de classe:** Qualquer integrante equipa qualquer item (sofrendo penalidade de aptidão se não cumprir o atributo recomendado e bloqueando slots incompatíveis com membros amputados).
* **Equipado vs. Mochila:** Equipado no corpo é isento do imposto de `25%` na Alfândega *(Milestone 2)*; itens na mochila sofrem o imposto.
* **Largar Mochila (`B`):** Solta a mochila no tile atual para zerar peso; recuperável com `E`.
* **Identificação Seletiva (Ocultista):**
  * **Itens comuns sempre vêm identificados.**
  * **Apenas Itens Nomeados e Únicos** caem sem identificação e exigem o serviço do **Ocultista** na cidade *(Milestone 2)* — podem ser equipados às cegas (arriscando maldição e `+15` de Corrupção no Sacerdote) para tentar burlar o imposto.
* **Itens Nomeados:** Relíquias únicas douradas (*Senso Mágico, Detecção Mágica, Olho de Avaliador, Intimidação, Passo Fantasma*).

### 7.2. Saque Garantido e Durabilidade
* Todo inimigo abatido gera saque garantido (equipamentos com `30%–75%` durabilidade) acessível via `LootPanel` pós-combate ou `E` no chão.
* **Desgaste:** Armas `-1 a -2`/golpe; Armaduras/Escudos `-1 a -3` ao apanhar ou `[Defender]`.
  * `< 50%` `[Desgastado]` (`-20%`), `< 25%` `[Danificado]` (`-35%`), `< 5%` `[Crítico]` (`-50%` + pausa Auto-Ataque), `0%` `[QUEBRADO]` (inutilizável + pausa Auto-Ataque + reparo mais caro na cidade).

### 7.3. Comida, Paladar Híbrido e Comida Automática
* **Tamanhos:** Pequena (`+18` Fome / `0.3kg`), Média (`+38` / `0.7kg`), Grande (`+68` / `1.4kg`).
* **Estados (envelhecem inclusive nas 12h de sono):** Fresca (`100%`), Passada (`75%`, `-4` San), Estragada (`40%`, `-12` San, `50%` Infecção).
* **Carne de Monstro (base crua):** Pequena `-12`, Média `-18`, Grande `-26` Sanidade × tolerância da classe (Patrulheiro `25%`, Bárbaro `60%`, Guerreiro/Ladino `100%`, Mago `150%`, Sacerdote `175%` / `35%` Corrompido).
* **Paladar Híbrido:** Gostos/nojos da classe + `1` gosto e `1` nojo pessoal sorteados por personagem. Favorita Fresca: `+8` Sanidade e `+15%` Fome. Nojo: risco de vômito (`25%` Fresca / `45%` Passada-Estragada → `-14` Fome, `-12` Sanidade e **4m de ruído**).
* **Comida Automática (`Esc` / `I`, `user://config.cfg`):** Toggle, limiar `10%–80%` (passos de `5%`, padrão `35%`) e sub-toggle `Permitir comida arriscada` (padrão OFF). Dispara apenas fora de combate.

---

## 8. Permadeath, Sucessão, Cemitério e Legado *(Especificação completa em [morte_sistema.md](morte_sistema.md))*
* **Ironman:** 0 HP = morte permanente imediata, gravada no disco pelo `SaveManager` sem reload.
* **Sucessão compatível com *Sem Retorno*:** Se o protagonista morre com NPCs vivos, o sistema avalia Moral/ferimentos/suprimentos/liderança entre **Continuidade** (jogador assume NPC elegível até o Puxão do Dia 7), **Recuo/Fuga simulados até o Puxão do Dia 7** ou **Colapso**.
* **Cemitério e Cadáveres Persistentes:** Toda morte entra no Cemitério; até **2 dos 5 Cadáveres de Exploradores** de um andar podem ser substituídos por cadáveres reais de personagens mortos ali em expedições anteriores (preservando itens até serem recolhidos).
* **Cicatrizes, Traumas (máx. 2 ativos) e Reputação:** Persistidos em `CharacterRecord` *(Milestone 2)*.

---

## 9. Andar 1: Cavernas dos Goblins (Estado Atual + Reformulação M1)
* **Família Goblin (5 Mutações):**
  1. `[Base]` **Goblin Comum** (`30 XP` | `+1 AGI`, *Instinto de Fuga*)
  2. `[Comum]` **Goblin Arqueiro** (`50 XP` | `+1 PER`, *Mira de Fresta*)
  3. `[Raro]` **Goblin Caçador** (`80 XP` | armadilhas invisíveis | `+2 PER`, *Lançar Rede*)
  4. `[Épico]` **Goblin Xamã** (`120 XP` | dreno de Sanidade | `+2 INT`, *Sussurro Sombrio*)
  5. `[Lendário]` **Hobgoblin** (`220 XP` | 1–2/caverna, Catalisador de Fenda | `+2 FOR/+2 VIT`, *Impacto Pesado*)
* **Boss Opcional — Cérbero da Caverna:**
  * **Arena Fixa Manual *(Reformulação M1)*:** O gerador procedural controlado preserva uma **Arena do Cérbero desenhada à mão** no Andar 1, onde o Boss desperta no **Dia 7** após abater as 5 mutações de Goblin (todos os Goblins fogem da caverna).
  * **Combate:** Aura de Pavor (`-6` San/t), 5 partes (**Cabeça Rubra**, **Cabeça Pútrida**, **Cabeça Sombria**, **Patas**, **Corpo**); cada cabeça regenera em 2t.
  * **Recompensas:** `500 XP` único, `75%` Essência do Cérbero (`+4 FOR, +4 VIT, +1m`, *Mordida Dilacerante*, imunidade a pânico, regen fora de combate), Catalisador de Fenda e 1 Item Nomeado.
* **Itens Nomeados do Andar 1:** *Coleira de Ferro do Cérbero*, *Presa Tríplice de Kael*, *Adaga Dentada de Snik*, *Cajado Totêmico de Grak*.
* **12 Pontos de Interesse (POIs fora da zona segura de 10m, `E`):**
  1. **5 Cadáveres de Exploradores** *(até 2 podendo ser mortos reais do Cemitério no M1)*: equipamento desgastado (`20%–60%`), suprimentos, bilhete de lore, `65%` Mapa de Cadáver e `25%` **Tempero Caro** (`95` ouro).
  2. **2 Altares Profanados:** `[Rezar/Purificar (1t)]` (`+10` San; Sacerdote `+18` e `-10` Corrupção), `[Profanar]` (relíquia, `-12` San; Sacerdote `+22` Corrupção).
  3. **3 Colônias de Cogumelos:** *Comestível*, *Alucinógeno* (`-15` San) ou *Venenoso* (`Infecção`) — revelados antes da coleta por Patrulheiro ou `PER >= 7`.
  4. **2 Acampamentos Abandonados:** suprimento (`Óleo` ou `+6 Giz`), bônus de fogueira (metade do recurso / `20%` Tocha e dobro de duração `12t / 6h`) e risco reduzido de emboscada no sono (`5%`).
* **Fogueira e Preparo de Carne (`F` / `E`):**
  * **Acender:** `1 Óleo` (ou `40%` Tocha) + `1 turno` (`6t / 3h` em chão comum; `12t / 6h` em Acampamento). Bloqueado em combate ou com inimigos visíveis `< 4m`. `[Apagar]` custa `0t`.
  * **Luz e Conforto:** Ilumina **8m** reais no Fog of War (anula escuro); a `≤ 2m` recupera `+3 San` (até `60%`) e reduz Cansaço (`-20%`).
  * **Assar (`1t`/item):** Bloqueia `Estragada`; recupera `Passada`; troca tag `crua→assada`; renova validade (`24h` Fresca + `12h` Passada); corta perda base de Sanidade pela metade (`-6`/`-9`/`-13`); **Patrulheiro** = `0` Sanidade e `0%` vômito; **Tempero Caro** = `-50%` Sanidade restante e `0%` vômito; **Sacerdote** mantém `75%` da corrupção. Cogumelo assado remove *Venenoso* e corta *Alucinógeno* pela metade (`-7.5`).
  * **Atração:** Luz atrai inimigos em **14m**; `[Assar]` gera **nuvem de cheiro por 4 turnos (2h, raio 20m pelos corredores)** que persiste mesmo apagando a fogueira.
  * **Dormir 12h (`R` a `≤ 2m`):** Consome a fogueira, concede `+15 San`, `-90 Cansaço`, `+15% HP` (mín 10) e anula escuro. Emboscada: `45%` (`65%` com cheiro) em chão comum; **`5%` em Acampamento Abandonado**.

---

## 10. Metajogo, Progressão e Finais (Milestones 1 a 4 — Alinhado a [roadmap.md](roadmap.md))

* **Hub Mínimo da Cidade *(Milestone 1)*:** Cena compacta com **Taverna** (contratação de até 3 NPCs), **Mercador** (compra/venda e reparo básico), **Baú** de armazenamento persistente, **Cemitério** e tela de resultados da expedição.
* **UX/UI Avançada & Serviços Centrais *(Milestone 2)*:**
  * Menu integrado estilo Diablo com silhueta, drag-and-drop, tooltips comparativos, abas (Equipamentos, Mochila, Essências/Ancião, Títulos, Guia) e indicador de **`Total Power`**.
  * HUD Anatômica de membros para os 4 integrantes + bloqueio de slots por amputação.
  * **Ocultista** (Identificação Seletiva de Nomeados/Únicos), **Praça da Alfândega** (`25%` imposto na mochila), **Taxa Semanal do Reino** + **Agiotas**, **Catedral** (penitência de Corrupção, tratamento de traumas, regeneração cara de membros), **Xamã** (remoção exponencial de Essências) e Tutorial Contextual.
* **Progressão de Andares e Builds *(Milestone 3)*:**
  * **Andares 2 a 9** com biomas, mini-chefes, chefes e arenas fixas desenhadas à mão.
  * **Andar Vermelho (Anomalia)** e **Andar Dourado (15 salas em 5 ciclos)**.
  * **6 Anciões** (5 trilhas × 5 níveis ocultos `???`, escolha permanente de 1 trilha por run).
  * **38 Classes Secretas** (8 universais + 5 exclusivas por classe base, limite oculto de 3).
  * **Mundo Vivo:** Equipes rivais, Reputação + sistema de **Testemunhas** e **Organização Caçadora de Aventureiros**.
* **Cidade Completa, Economia Fluida, Nobreza e Finais *(Milestone 4)*:**
  * Cidade caminhável compacta (estilo Ato 1 de Diablo 3) com **Fast Travel (`M`, `Marker2D`)**, Guilda, Ocultista e Mural de Mercado.
  * Contratos avançados (divisão de loot por `Total Power` + utilidade/contribuição, exigências do Mago, bônus cartográfico do Patrulheiro).
  * Economia fluida (preços variáveis, demandas diárias, saturação de oferta, bônus de colecionador) e **Moradia** (aluguel na Estalagem em 3 tiers + compra de casas em 3 tiers eliminando aluguel e expandindo o Baú).
  * **Títulos Competitivos** (2 slots: Nobreza e Popularidade; registro de golpe final/participação em chefes), **Patrocínio de Casas Nobres** e **Reconhecimento do Rei**.
  * **4 Finais Oficiais:** *Conquistador do Labirinto*, *Senhor da Cidade*, *Novo Monarca do Abismo* e *Desertor / Além dos Muros*.
  * Arte final substituindo placeholders (incluindo sprites de desmembramento), Menu Principal definitivo com saves/campanha e polimento Steam.

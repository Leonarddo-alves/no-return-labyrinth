# No Return: Labyrinth — Game Design Document (GDD)

> **Instrução para Agentes de Código (Antigravity / Godot):** Este documento é a fonte oficial de regras de *No Return: Labyrinth*. Antes de implementar ou alterar mecânicas, consulte este arquivo e preserve estritamente as fórmulas, limites e regras de design definidas abaixo.

---

## 1. Visão Geral do Projeto
* **Título:** No Return: Labyrinth
* **Gênero:** RPG Roguelike Tático 2D Top-Down de Fantasia Sombria e Sobrevivência
* **Plataforma / Formato:** PC (Steam), resolução 16:9, Pixel Art sombria
* **Engine:** Godot 4 (desenvolvido inicialmente via Summer Engine)
* **Modo:** Single-player (projetado para tornar o jogo em equipe quase obrigatório e a exploração solo extremamente punitiva)
* **Arquitetura Base:** Estado central do personagem modularizado em `scripts/model/player_character.gd` *(referenciado originalmente como `scripts/player/player_character.gd`)*.

---

## 2. Dificuldades e Classes Base

### 2.1. Dificuldades (5 Níveis)
Escalam o dreno de sobrevivência e o HP/dano dos inimigos:
1. **Muito Fácil:** Dreno `0.7x` | Inimigos `0.75x`
2. **Fácil *(Recomendada)*:** Dreno `1.0x` | Inimigos `1.0x`
3. **Normal:** Dreno `1.2x` | Inimigos `1.2x`
4. **Difícil:** Dreno `1.35x` | Inimigos `1.4x`
5. **Muito Difícil:** Dreno `1.5x` | Inimigos `1.6x` *(risco de desmaio começa em 90% de cansaço)*

### 2.2. Classes Iniciais (6 Classes Base)
Cada classe mantém sua identidade base mesmo após desbloquear uma Classe Secreta:
* **Bárbaro:** FOR 8, VIT 8, AGI 4, INT 2, PER 3
* **Guerreiro:** FOR 6, VIT 7, AGI 5, INT 3, PER 4
* **Ladino:** FOR 3, VIT 4, AGI 8, INT 4, PER 6
* **Rastreador:** FOR 4, VIT 5, AGI 6, INT 4, PER 8 *(única classe base que desbloqueia o Minimapa)*
* **Mago:** FOR 2, VIT 3, AGI 4, INT 9, PER 6 *(única classe capaz de usar Frascos de Essência)*
* **Sacerdote:** FOR 4, VIT 6, AGI 4, INT 7, PER 5 *(cura Sanidade/ferimentos; possui magia tardia de regeneração de membros bloqueada por alto custo de Mana)*

### 2.3. Fórmulas de Atributos e Escala
* **Escala do Grid:** 1 quadrado = 1 metro.
* **HP Máximo:** `60 + (VIT * 10)`
* **Estamina Máxima:** `40 + (AGI * 6)`
* **Capacidade de Peso:** `50 + (FOR * 10)` kg
* **Movimento por Turno:** `min(5, 2 + floor(AGI / 2)) + bonus_alcance_essencia`
  * *Regra rígida:* O teto natural de movimento é **5 metros**. Apenas Essências poderosas (ex: Boss) podem somar em `bonus_alcance_essencia` e quebrar esse limite.

---

## 3. Exploração, Sobrevivência e Tempo

### 3.1. Relógio da Distorção Espaço-Tempo
* **1 turno na dungeon = 10 minutos.**
* **Duração da expedição:** 7 dias completos — do **Dia 1 (00:00)** até o **Dia 7 (23:59)** (`168 horas / 1008 turnos`).
* **Puxão Automático:** Ao encerrar o Dia 7, todos os sobreviventes são puxados instantaneamente de volta à superfície (mesmo em combate ou morrendo), caindo diretamente em uma **praça vigiada pela guarda real**.

### 3.2. Mapa, Visão e Orientação
* **Mapas Grandes e Fixos:** Layout procedural grande (90x90 no Andar 1) gerado uma única vez por run, mantendo-se fixo durante toda a semana.
* **Fog of War (3 Estados):** Não explorado (preto), Explorado fora de visão (acinzentado/estático), Em visão atual (iluminado pela tocha + PER, bloqueado por rochas/estalagmites).
* **Sem Minimapa:** Por padrão não existe minimapa. Apenas o **Rastreador** possui o *Mapa de Giz* (tecla `M`).
* **Marcação com Giz:** Todas as classes podem marcar o chão/paredes com giz (tecla `G`, sem custo de turno) para se orientar.

### 3.3. Barras de Sobrevivência
* **Fome (100% → 0%):** Abaixo de 20% reduz recuperação de Estamina pela metade e drena HP.
* **Cansaço (0% → 100%):** Alerta em 85%; ao atingir o limite causa desmaio involuntário (3 turnos). Dormir no chão (`R`) avança 20 turnos, recupera Cansaço/Estamina e consome Fome/Tocha.
* **Tocha (100% → 0%):** Encolhe o raio de luz até o breu. **Ocupa a Mão Secundária** (equipar escudo ou arma de duas mãos guarda a tocha e reduz a visão).
* **Sanidade (100% → 0%):** Cai 3x mais rápido no escuro. Afetada por poções, cadáveres, habilidades inimigas e amputações.

---

## 4. Sistema de Portais (Regra Sem Retorno)

### 4.1. Entrada Semanal
* O Grande Portal na superfície abre em **local fixo**, 1 vez por semana, por **apenas 1 hora**. Perder o horário deixa o jogador preso na superfície a semana inteira (ainda pagando a taxa semanal).
* Toda semana começa obrigatoriamente no **Andar 1**, com as equipes caindo **espalhadas** pela caverna.
* **Sem Retorno:** Descer de andar é caminho sem volta até o puxão do Dia 7. Não existe portal de fuga antecipada.

### 4.2. Tipos de Portais
1. **Portal Azul (Avanço Padrão):** Leva ao próximo andar sequencial (1 → 2). No Andar 1 já existe desde o Dia 1; a partir do Andar 2 nasce em local aleatório.
2. **Portal Vermelho (Anomalia / Atalho):** 1 por mapa. Pula aleatoriamente para andares mais fundos/hostis respeitando os limites:
   * Andar 1 → até Andar 3 | Andar 3 → até Andar 5 | Andar 5 → até Andar 7 | Andar 7 → até Andar 9.
   * Chance **alta** de drop de Essências e **Itens Nomeados**.
3. **Portal Dourado / Roxo (Fenda Oculta):** Temporário (fica aberto por poucas horas). Exige encontrar sua localização **E** gastar um **Catalisador de Fenda** (dropado apenas de monstros Lendários ou Bosses).
   * **Estrutura do Andar Dourado (Salas 1 a 15):** Progressão linear em ciclos de 3 salas (`Monstros Aleatórios de qualquer andar → Mini-chefes → Chefes`), escalando de 1 até 5:
     * **Ciclo 1:** Sala 1 (Aleatórios) → Sala 2 (1 Mini-chefe) → Sala 3 (1 Chefe)
     * **Ciclo 2:** Sala 4 (Aleatórios) → Sala 5 (2 Mini-chefes) → Sala 6 (2 Chefes)
     * **Ciclo 3:** Sala 7 (Aleatórios) → Sala 8 (3 Mini-chefes) → Sala 9 (3 Chefes)
     * **Ciclo 4:** Sala 10 (Aleatórios) → Sala 11 (4 Mini-chefes) → Sala 12 (4 Chefes)
     * **Ciclo 5:** Sala 13 (Aleatórios) → Sala 14 (5 Mini-chefes) → Sala 15 (5 Chefes)
   * Chance **muito alta** de drop de Essências e loots escaláveis sala a sala.

---

## 5. Sistema de Combate (Frontal Tático com Desmembramento)

### 5.1. Iniciativa, Cerco e Economia de Ações
* **Iniciativa:** Quem inicia o combate ataca primeiro (jogador avança sobre monstro = turno do jogador; emboscada/armadilha/monstro encosta = turno inimigo).
* **Cerco no Mapa:** Todos os inimigos a até 3m entram juntos na mesma tela de batalha (máximo 3 simultâneos).
* **Economia por Estamina:** O jogador pode executar múltiplas ações no mesmo turno enquanto tiver Estamina suficiente (`Atacar`, `Habilidade`, `Defender`, `Intimidar`, `Fugir`, `Encerrar Turno`).
* **Sem Cara ou Coroa:** 100% tático. Ataques pesados/mutiladores são **telegrafados 1 turno antes** — o jogador pode cortar o membro atacante ou usar **Defender** (reduz 60% do dano e bloqueia amputação).
* **Permadeath:** 0 HP = morte direta e imediata.

### 5.2. Mira Anatômica e Perda de Membros do Jogador
* **Inimigos:** Destruir **Tronco** ou **Cabeça** mata o alvo. A **Cabeça** inicia com baixa precisão (25%), mas destruir as **Pernas** derruba o inimigo e eleva a precisão na Cabeça para 85%. Destruir o **Braço Armado** neutraliza a arma/mutilação.
* **Amputação no Jogador (`membros_intactos`):** O jogador pode perder Braço Esq/Dir e Perna Esq/Dir permanentemente na run:
  * **-1 Braço:** -35% dano pesado/duas mãos e -35% raio da tocha. **-2 Braços:** impede uso de armas.
  * **-1 Perna:** -2m movimento (mín 1m) e metade da chance de fuga. **-2 Pernas:** 1m movimento e sem fuga.
  * **Choque e Pânico:** Perder membro drena **-25 Sanidade** na hora, causa Sangramento Grave e ativa `trauma_mutilacao` e `panico_party_aura` (Sanidade cai 2.5x mais rápido e abala o moral de aliados NPCs).
  * **Regeneração:** Apenas pagando caro na **Catedral da cidade** ou com magia avançada do **Sacerdote** (travada no início por exigir alta Mana).

### 5.3. Poções e Regra de XP Único
* **Poções (tecla `Q`):** **BLOQUEADAS em combate** (única exceção: classe secreta *Profeta do Vazio*). Fora de combate restauram 40% do HP, estancam sangramento e **drenam Sanidade**.
* **XP Único (Todas as Dificuldades):** O 1º abate de cada variante de monstro concede XP cheio; a partir do 2º abate da mesma variante concede **exatamente 1 XP**.

---

## 6. Sistema de Essências
* **Raridade de Drop:** Raro em andares normais (2%–7% comuns/épicos, 12% Lendário, **75% no Boss do andar**). Taxa alta no Andar Vermelho e muito alta no Andar Dourado (`multiplicador_drop_essencia`).
* **Tempo Limite:** Flutua como orbe sobre o cadáver por **20 minutos (2 turnos)** antes de se dissipar.
* **Armazenamento:** Apenas um **Mago** com um **Frasco de Essência** (item caríssimo) pode engarrafar uma Essência para guardar na mochila.
* **Informação Oculta:** Essências inéditas exibem apenas `Nome [Rank] — Efeitos: ???` até serem absorvidas (ou compradas na cidade).
* **Regras de Absorção:**
  * **Sem rejeição** e **sem efeitos negativos** (um Nv 1 pode absorver Essência de Boss do Andar 9).
  * **Eficiência de Build:** O aproveitamento da habilidade da Essência escala com os atributos compatíveis do personagem.
  * **Bônus:** Contidos nos monstros iniciais; salto real de poder apenas na Essência do **Boss do andar**. Toda Essência dá atributos base + 1 habilidade ativa ou passiva do monstro.
* **Slots, Repetidas e Xamã:**
  * **5 slots fixos** e travados permanentemente.
  * É permitido equipar **Essências repetidas**.
  * Remover no **Xamã da cidade** arranca **todas as cópias iguais de uma vez**, com custo exponencial (ex: 1 = 10k, 2 = 35k, 3 = 85k) e perda severa de **Sanidade**.
* **Classe Secreta Quimera *(Universal)*:** Equipa **4 Essências idênticas de raridade Lendária + 1 Essência de Boss de Andar** → sobe o limite de **5 para 9 slots**.

---

## 7. Equipamentos, Mochila e Itens Nomeados
* **Sem trava de classe:** Qualquer classe equipa qualquer item, mas sofre penalidade de aptidão se não tiver os atributos recomendados.
* **Equipado vs. Mochila:** Itens **equipados no corpo** são isentos do imposto de 25% na cidade (mas ficam visíveis e atraem rivais/caçadores). Itens na **Mochila** sofrem o imposto.
* **Largar Mochila (tecla `B`):** Solta a mochila inteira no quadrado atual do mapa fixo para zerar o peso e fugir/lutar leve; pode ser recolhida depois com `E`.
* **Itens Não-Identificados e Amaldiçoados:** Podem ser equipados no escuro (arriscando maldição) para burlar o imposto.
* **Itens Nomeados:** Relíquias únicas douradas com atributos especiais (*Senso Mágico, Detecção Mágica, Olho de Avaliador, Intimidação, Passo Fantasma*).

---

## 8. Andar 1 Fechado: Cavernas dos Goblins
* **Ambiente:** Caverna escura sem mini-chefes (mini-chefes só a partir do Andar 2).
* **Família Goblin (5 Mutações):**
  1. `[Base]` **Goblin Comum** (30 XP | Essência: +1 AGI, *Instinto de Fuga*)
  2. `[Comum]` **Goblin Arqueiro** (50 XP | Essência: +1 PER, *Mira de Fresta*)
  3. `[Raro]` **Goblin Caçador** (80 XP | Armadilhas invisíveis no escuro | Essência: +2 PER, *Lançar Rede*)
  4. `[Épico]` **Goblin Xamã** (120 XP | Dreno de Sanidade | Essência: +2 INT, *Sussurro Sombrio*)
  5. `[Lendário]` **Hobgoblin** (220 XP | 1–2 por caverna, dropa Catalisador de Fenda | Essência: +2 FOR/+2 VIT, *Impacto Pesado*)
* **Boss Opcional — Cérbero da Caverna:**
  * **Gatilho Oculto:** Abater pelo menos 1 de cada uma das 5 mutações de Goblin na semana + estar no **Dia 7**. Todos os Goblins fogem da caverna.
  * **Combate:** Aura de Pavor (-Sanidade por turno). 5 partes: **Cabeça Rubra** (Sangramento/Fratura/Mutilação), **Cabeça Pútrida** (Veneno/Infecção), **Cabeça Sombria** (Sanidade/Tocha), **Patas** e **Corpo**. Cada cabeça cortada **regenera em 2 turnos**.
  * **Recompensas:** 500 XP único, **75% Essência do Cérbero** (`+4 FOR, +4 VIT, +1m movimento`, *Mordida Dilacerante*, imunidade a pânico e regeneração fora de combate), Catalisador de Fenda e 1 Item Nomeado.
* **Itens Nomeados do Andar 1:** *Coleira de Ferro do Cérbero*, *Presa Tríplice de Kael*, *Adaga Dentada de Snik*, *Cajado Totêmico de Grak*.

---

## 9. Próximas Fases (Planejamento Fechado para Implementação Futura)
* **Cidade Semanal e Economia:** Praça da Alfândega (25% de imposto na mochila + Contrabando/Mercado Negro), Taxa Semanal do Reino, Agiotas (dívidas/cobradores), Catedral (regeneração de membros), Xamã (remoção cara de Essências), Avaliador, Taverna (contratos de divisão de loot e boatos).
* **Anciões das 6 Classes Base:** 5 trilhas de 5 níveis por Ancião; escolha permanente de 1 trilha por run; Níveis 2–5 ocultos (`???`) até comprar informação.
* **38 Classes Secretas:** 8 Universais (*Quimera, Andarilho do Breu, Algoz, Portador de Maldições, Lâmina Arcana, Lobo Solitário, Devedor do Submundo, Colecionador de Relíquias*) + 5 exclusivas para cada uma das 6 classes base.
* **Mundo Vivo e IA de NPCs:** Equipes aliadas e rivais com Sanidade própria (risco de pânico e traição em vigília/loot), Reputação + sistema de Testemunhas (crimes só mancham reputação se houver sobrevivente), Cadáveres/Placas da Guilda e Organização Caçadora de Aventureiros.

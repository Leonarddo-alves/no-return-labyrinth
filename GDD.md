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
Cada classe mantém sua identidade base mesmo após desbloquear Classes Secretas (com **limite oculto de até 3 Classes Secretas** em `classes_secretas`, nunca exibido como `X/3` na UI, e bloqueio por conflito de alinhamento sagrado/profano):
* **Bárbaro:** FOR 8, VIT 8, AGI 4, INT 2, PER 3
* **Guerreiro:** FOR 6, VIT 7, AGI 5, INT 3, PER 4
* **Ladino:** FOR 3, VIT 4, AGI 8, INT 4, PER 6
* **Patrulheiro:** FOR 4, VIT 5, AGI 6, INT 4, PER 8 *(única classe base que desbloqueia o Minimapa; alta tolerância a Carne de Monstro)*
* **Mago:** FOR 2, VIT 3, AGI 4, INT 9, PER 6 *(única classe capaz de usar Frascos de Essência)*
* **Sacerdote:** FOR 4, VIT 6, AGI 4, INT 7, PER 5 *(cura Sanidade/ferimentos; possui magia tardia de regeneração de membros bloqueada por alto custo de Mana; sujeito à **Corrupção Oculta da Fé**)*

### 2.2.1. Corrupção Oculta do Sacerdote (Sem Barra ou Número na UI)
* Variáveis ocultas no backend (`corrupcao_fe` 0–100, `estagio_corrupcao` 0–4, `cargo_igreja`, `prestigio_igreja`):
  * **Gatilhos no Andar 1:** Comer Carne de Monstro (`+12` Pequena, `+18` Média, `+25` Grande — ou `75%` desses valores se **Assada** na fogueira: `+9`/`+14`/`+19`), equipar Item Amaldiçoado (`+15`), absorver Essência sombria/abissal (`Goblin Xamã +15`, `Cérbero +25`), profanar Altar (`+22`), passar turnos em combate com Sanidade `< 15%` (`+2/turno`, ou `+5/turno` em Colapso `0%`) e permanecer em Colapso `0%` na exploração (`+3/turno`). **Purificar Altar** reduz `-10` de Corrupção (se ainda não excomungado).
  * **Estágio 0 (0–19):** Íntegro (`Clérigo Reconhecido`, prestígio `100`).
  * **Estágio 1 (20–44):** Sinais Sutis (`Clérigo Sob Suspeita`, prestígio `75`) — aviso diegético no log (reflexo na água).
  * **Estágio 2 (45–69):** Rebaixado (`Clérigo Rebaixado`, prestígio `40`) — preces ecoam frias; a Ordem notará a mancha.
  * **Estágio 3 (70–99):** Alerta Crítico (`Clérigo Em Penitência`, prestígio `15`) — à beira da expulsão da Catedral.
  * **Estágio 4 (100):** **Excomungado** (`prestigio_igreja = 0`) — `classe_base` converte para **`Sacerdote Corrompido`**, inverte o paladar (Carne de Monstro drena muito menos Sanidade; `Pão Consagrado` passa a causar Nojo) e converte `"Prece de Clareza"` em **`"Prece Profana"`** (custa Vida + Estamina com pulso sombrio).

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
* **1 turno na dungeon = 30 minutos.**
* **Duração da expedição:** 7 dias completos — do **Dia 1 (00:00)** até o **Dia 7 (23:59)** (`168 horas / 48 turnos por dia / 336 turnos totais`).
* **Puxão Automático:** Ao encerrar o Dia 7, todos os sobreviventes são puxados instantaneamente de volta à superfície (mesmo em combate ou morrendo), caindo diretamente em uma **praça vigiada pela guarda real**.

### 3.2. Mapa, Visão e Orientação
* **Mapas Grandes e Fixos:** Layout procedural grande (90x90 no Andar 1) gerado uma única vez por run, mantendo-se fixo durante toda a semana.
* **Fog of War (3 Estados):** Não explorado (preto), Explorado fora de visão (acinzentado/estático), Em visão atual (iluminado pela tocha + PER, bloqueado por rochas/estalagmites).
* **Minimapa Exclusivo do Patrulheiro e Mapas de Cadáver (tecla `M`):**
  * O **Patrulheiro** mantém exclusividade do minimapa vivo, automático e 100% confiável (*Mapa de Giz*, tecla `M`). Caso colete um Mapa de Cadáver, pode alternar (`M`) para consultá-lo em estética de pergaminho sem nunca corromper seu mapa real.
  * Para classes sem minimapa, o slot inferior direito permanece oculto até o jogador encontrar um **Mapa de Cadáver** (`mapa_cadaver`) em um cadáver de explorador (auto-equipado se o slot estiver vazio; gerenciável em `I` para abrir/descartar e alternável/ocultável com `M`).
  * **3 Tipos Secretos (nomes neutros — nunca revelados no título):**
    1. **Tipo A — Incompleto (45%):** Recorte real (~30–40% da caverna) com 1 Portal ou Ponto de Interesse real marcado com `"X"`; estático (não se atualiza ao explorar).
    2. **Tipo B — Errado / Falso (35%):** Estética legítima com posição estimada, mas deliberadamente distorcido (corredores falsos em rocha sólida, paredes falsas ocultando passagens reais e `"X"` falsos em becos/áreas vazias).
    3. **Tipo C — Rabisco de Louco (20%):** Rabiscos caóticos desconexos da caverna real; drena `-5` de Sanidade na primeira vez em que é equipado/visualizado.
  * **Descoberta Orgânica de Erros:** Ao caminhar e revelar tiles reais (ou alcançar um `"X"` vazio) que contradigam o pergaminho ativo, as contradições são riscadas em **tinta vermelha** no pergaminho inferior e o log dispara aviso imersivo na primeira descoberta (`"Algo não bate... Este mapa está errado!"`).
* **Marcação com Giz:** Todas as classes podem marcar o chão/paredes com giz (tecla `G`, sem custo de turno) para se orientar.
* **Movimentação Contínua e Indicador de Passos:** Segurar WASD/Setas move continuamente (~0.18s delay inicial, ~0.11s repetição) com **freios de segurança obrigatórios** (interrompe imediatamente ao avistar inimigo/iniciar combate, bater em parede/estalagmite, ficar adjacente a armadilha revelada/portal/orbe de Essência ou disparar alerta crítico de Cansaço ≥ 85%, Fome < 20% ou Tocha apagando). O indicador flutuante acima do sprite mostra os passos restantes do turno (`● ● ○ ○  2/4m`), destacando quando resta 1 movimento.

### 3.3. Barras de Sobrevivência
* **Fome (100% → 0%) — Baseada em Atividade:**
  * Dreno passivo por turno de exploração (30 min): `-1.5` de Fome.
  * Movimentação: `-0.4` de Fome extra por metro percorrido (`-0.8/m` se Sobrecarregado).
  * Combate: `-2.0` de Fome por rodada de combate + `-1.5` extra por ação de `[Atacar]`, `[Habilidade]` ou `[Fugir]`.
  * **Infecção** dobra toda perda de Fome (`2x`). Abaixo de `20%` (Fome crítica), reduz a recuperação de Estamina pela metade, drena HP e exibe alerta.
* **Cansaço (0% → 100%):** Escala calibrada para 48 turnos/dia (`+2.8/turno`, `+1.4` ao gastar todos os passos, `1.5x` se Sobrecarregado). Alerta em `85%`; ao atingir o limite causa desmaio involuntário (3 turnos). **Dormir no chão (`R`)** avança **12 horas (24 turnos)** de uma só vez, recuperando Cansaço (`-75`) e Estamina, consumindo `-25` de Fome e reduzindo a Tocha (`-30`, mantendo o risco da escuridão).
* **Tocha (100% → 0%):** Encolhe o raio de luz até o breu (`-2.2/turno`). **Ocupa a Mão Secundária** (equipar escudo ou arma de duas mãos guarda a tocha e reduz a visão).
* **Sanidade (100% → 0%) e Consequências em 3 Faixas:** Cai `3x` mais rápido no escuro (`-0.30/turno` base). Afetada por poções, cadáveres, habilidades inimigas, amputações e pergaminhos insanos. O estado mental aparece discretamente ao lado da barra de Sanidade abaixo de 41%:
  * **Abalado (21%–40%):** `-10%` de precisão em partes pequenas (`Cabeça`, `Braços`, `Mão das Armadilhas`) + sussurros paranoicos periódicos no log de exploração.
  * **Delírio (1%–20%):** Chance periódica de alucinar um **"Vulto Falso"** (silhueta sombria semelhante a um Goblin) na borda da visão — nunca inicia combate real e se dissipa a `≤ 2m` (`-3` Sanidade); `-20%` de precisão em combate; `15%` de chance no início do turno em combate de hesitar por pânico (`-1` ataque do limite `get_max_ataques_turno()` no turno e pausa o Ataque Automático).
  * **Colapso (0%):** Alucinações frequentes no mapa; `-30%` de precisão em combate; custo de Estamina de `[Fugir]` dobrado (`36`); `20%` de chance ao andar de dar um passo em pânico para uma direção adjacente válida aleatória; ganho acelerado de `corrupcao_fe` oculta para o Sacerdote (`+3/turno` na exploração, `+5/turno` em combate).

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
* **Economia por Estamina e Limite Dinâmico de Ataques por Turno:**
  * Limite dinâmico modular em `PlayerCharacter`: `get_max_ataques_turno() = min(ataques_turno_teto_absoluto [5], ataques_turno_base [2] + bonus_ataques_item + bonus_ataques_essencia)`.
  * Exibido no topo do combate como `"Ataques: X/Y"`. Apenas ações ofensivas (`[Atacar]` e `[Habilidade]` ofensiva) consomem o contador; ao zerar, novas ofensivas são bloqueadas mesmo sobrando Estamina (mantendo `[Defender]`, `[Intimidar]`, `[Fugir]` e `[Encerrar Turno]` livres).
  * Custos em combate: **Atacar `22`**, **Habilidade `28–35`** (Guerreiro/Sacerdote `28`, Ladino/Patrulheiro `30`, Bárbaro `34`, Mago `35`), **Defender `12`**, **Intimidar `12`**, **Fugir `18`**.
  * Recuperação de Estamina no início do turno do jogador em combate: `16 + VIT` (metade se Fome `< 20%`).
* **Ataque Automático com Mira Inteligente (Configurações em Pausa `Esc` + Botão `[Auto: OFF/ON]` no Combate):** Quando ligado, ao ativar `[Auto: ON]` ou iniciar o turno do jogador, escolhe automaticamente (sem precisar de clique manual) a **parte intacta com a maior % de acerto** entre os inimigos vivos (desempate: partes letais `Cabeça`/`Tronco` → menor HP da parte → menor HP do inimigo). Se a parte/inimigo cair no meio do turno e ainda houver ataques e Estamina, recalcula na hora e segue atacando até encerrar o turno automaticamente (`~0.35s` entre golpes). **Interrupções de segurança obrigatórias** (pausa o automático com aviso no log): qualquer inimigo telegrafando golpe pesado/mutilador, HP do jogador `< 35%`, amputação sofrida ou arma equipada com durabilidade `< 5%` / quebrada (`0%`).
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
* **Tempo Limite:** Flutua como orbe sobre o cadáver por **2 turnos de exploração** (60 minutos na escala de 30 min/turno) antes de se dissipar.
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

## 7. Equipamentos, Mochila, Durabilidade, Saque e Comida/Paladar
* **Sem trava de classe:** Qualquer classe equipa qualquer item, mas sofre penalidade de aptidão se não tiver os atributos recomendados.
* **Equipado vs. Mochila:** Itens **equipados no corpo** são isentos do imposto de 25% na cidade (mas ficam visíveis e atraem rivais/caçadores). Itens na **Mochila** sofrem o imposto.
* **Largar Mochila (tecla `B`):** Solta a mochila inteira no quadrado atual do mapa fixo para zerar o peso e fugir/lutar leve; pode ser recolhida depois com `E`.
* **Itens Não-Identificados e Amaldiçoados:** Podem ser equipados no escuro (arriscando maldição) para burlar o imposto. Equipar item amaldiçoado sobe `+15` na Corrupção Oculta do Sacerdote.
* **Itens Nomeados:** Relíquias únicas douradas com atributos especiais (*Senso Mágico, Detecção Mágica, Olho de Avaliador, Intimidação, Passo Fantasma*).
* **Loot Garantido e Painel de Saque:** Todo inimigo abatido gera saque garantido (separado do drop raro de Essências). Ao vencer combate ou pressionar `E` no marcador de saque no chão, abre o painel de **Saque** com peso, durabilidade/estado, `[Pegar]` e `[Pegar Tudo]`. Equipamentos dropados vêm com **30%–75%** de durabilidade.
* **Durabilidade e Alertas Progressivos:** Armas perdem `1–2` pontos por golpe físico; Armaduras/Escudos perdem `1–3` ao receber dano ou `[Defender]`.
  * `< 50%` `[Desgastado]` (amarelo): `-20%` dano/defesa.
  * `< 25%` `[Danificado]` (laranja): `-35%` dano/defesa.
  * `< 5%` `[Crítico]` (vermelho): `-50%` dano/defesa + **pausa automaticamente o Ataque Automático**.
  * `0%` `[QUEBRADO]` (vermelho): perde funcionalidade + **pausa o Ataque Automático** + aviso `"QUEBROU! Visite o Ferreiro da cidade para reparar."` (custo de reparo mais caro se quebrado a 0%).
* **Comida por Tamanho, Estado e Paladar Híbrido:**
  * **Tamanhos:** Pequena (`+18` Fome / `0.3kg`), Média (`+38` / `0.7kg`), Grande (`+68` / `1.4kg`).
  * **Estados (envelhecem pelo relógio, inclusive nas 12h de sono):** Fresca (`100%` Fome), Passada (`75%` Fome, `-4` Sanidade), Estragada (`40%` Fome, `-12` Sanidade, `50%` Infecção — metade no Patrulheiro em carne de monstro).
  * **Carne de Monstro (base antes do multiplicador da classe):** Pequena `-12`, Média `-18`, Grande `-26` Sanidade. Tolerância por classe: Patrulheiro `25%`, Bárbaro `60%`, Guerreiro/Ladino `100%`, Mago `150%`, Sacerdote `175%` (`35%` se Corrompido).
  * **Paladar Híbrido (Classe + Sorteio Individual):** Além dos gostos/nojos da classe, cada run sorteia `+1` gosto pessoal e `+1` nojo pessoal neutro (sem conflitar com a comida inicial). Exibido na Ficha (`C`) e sinalizado no tooltip da comida.
  * **Favorita (se Fresca):** `+8` Sanidade e `+15%` Fome extra.
  * **Nojo e Vômito:** `25%` de chance de vomitar se Fresca, `45%` se Passada/Estragada (metade no Patrulheiro em carne de monstro). Ao vomitar: consome o item sem ganho, perde `-14` Fome, `-12` Sanidade e emite **4m de ruído** na caverna. Se engolir: `-25%` Fome e `-10` Sanidade extra.
  * **Comida Automática Regulável (Configurações em `Esc` + Indicador no Inventário `I`, persistido em `user://config.cfg`):**
    * Toggle `Comida Automática` (padrão Desligado), `Limiar de Fome` regulável de `10%` a `80%` em passos de `5%` (padrão `35%`) e sub-toggle de segurança `Permitir comida arriscada (Nojo / Estragada / Carne de Monstro)` (padrão Desligado).
    * Dispara **apenas fora de combate** (após cada passo/turno, ao sair de combate e ao acordar do sono de 12h) se `Fome <= limiar`: prioriza comidas seguras **Frescas** com menor validade restante → **Passadas** seguras; se arriscada estiver ligada e não houver segura, segue `Carne de Monstro Fresca/Passada → Nojo → Estragada`. Usa a mesma lógica de consumo (paladar, vômito e corrupção oculta) e exibe aviso único no log quando não houver comida elegível.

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
* **Pontos de Interesse da Caverna 90x90 (12 POIs fora da zona segura de 10m, interativos com `E`, respeitando Fog of War):**
  1. **Cadáveres de Exploradores (5):** 1 equipamento desgastado (`20%–60%` de durabilidade, chance de Não-Identificado/Amaldiçoado), suprimentos variados (giz, óleo ou comida `Passada`), 1 bilhete sombrio aleatório de lore, `65%` de chance de **Mapa de Cadáver** e chance rara (`25%`) de **Tempero Caro** (`95` ouro).
  2. **Altares Profanados (2):** Modal de escolha — `[Rezar / Purificar (1 turno)]` (`+10` Sanidade; Sacerdote `+18` Sanidade e `-10` `corrupcao_fe` oculta), `[Profanar / Vasculhar]` (Pedra Mágica ou relíquia, `-12` Sanidade; Sacerdote `+22` `corrupcao_fe`), `[Afastar-se]`.
  3. **Colônias de Cogumelos (3):** Coletáveis como comida Pequena (`cogumelo_caverna`, tags `ervas`, `crua`), sorteados secretamente como *Comestível*, *Alucinógeno* (`-15` Sanidade) ou *Venenoso* (`Infecção`). **Patrulheiro** ou personagem com **`PER >= 7`** identifica o tipo real antes da coleta e no Inventário.
  4. **Acampamentos Abandonados (2):** Concedem 1 suprimento (óleo de tocha ou `+6` giz), oferecem bônus ao acender fogueira (metade do recurso / `20%` Tocha e o dobro de duração: `12 turnos / 6h`) e reduzem drasticamente o risco de emboscada ao usar Dormir (`R`) a até `2m` (`5%`, anulando o aumento de risco da fogueira/cheiro).
* **Fogueira e Preparo de Carne de Monstro (Tecla `F` / `E` no Acampamento ou Fogueira Acesa):**
  * **Montar / Acender:** Gasta `1 Óleo de Tocha` (ou alternativa de `40%` da carga da Tocha) + `1 turno` (30 min); em **Acampamento Abandonado** gasta metade do recurso (ou `20%` da Tocha) e dura o dobro (`12 turnos / 6h` vs `6 turnos / 3h` em chão comum). Bloqueado em combate ou com inimigos visíveis a `< 4m`. Ao acabar, vira *"Brasas Apagadas"*. `[Apagar Fogueira]` corta imediatamente a luz por `0 turnos`.
  * **Luz e Conforto:** Ilumina **8m** reais no Fog of War (anulando penalidade de escuro mesmo com a Tocha guardada). Encerrar turno a `≤ 2m` recupera `+3 Sanidade` (até teto de `60%`) e reduz em `20%` o ganho de Cansaço.
  * **Assar (`E`, `1 turno` por item):** Permite assar Carne de Monstro (desde que **NÃO** esteja `Estragada`; recupera `Passada`) e Cogumelos:
    - **Carne de Monstro Assada:** Marca `assada = true`, renomeia para `"Carne de [Monstro] Assada"`, troca tag `crua` por `assada`, reinicia validade (`Fresca` por **24h / 48 turnos** + `Passada` por **12h / 24 turnos**), corta a perda base de Sanidade pela **metade** (`-6` Pequena / `-9` Média / `-13` Grande). **Patrulheiro** sofre **0 perda de Sanidade** e **0% vômito**. **Tempero Caro** reduz a perda restante em mais **50%** e bloqueia vômito por nojo. No **Sacerdote**, `eh_carne_monstro` permanece `true` (`75%` da corrupção oculta da carne crua).
    - **Cogumelos Assados:** Neutraliza a toxicidade da variante *Venenoso* (torna seguro) e reduz o efeito da variante *Alucinógeno* pela metade (`-7.5` Sanidade).
  * **Atração de Inimigos (Luz e Cheiro Persistente):**
    - **Sinal de Luz (14m):** A cada turno com fogueira acesa, inimigos dentro de 14m têm alta chance de investigar o clarão.
    - **Nuvem de Cheiro (20m pelos corredores):** Cada uso de `[Assar]` cria marcador de cheiro de **4 turnos (2h)** que **persiste mesmo apagando a fogueira**, atraindo monstros pelos túneis com aviso tenso no log. Quando um inimigo entra no círculo iluminado de 8m da fogueira, dispara alerta imediato e freio de movimento.
  * **Integração com Dormir 12h (`R` a `≤ 2m` da fogueira acesa):** Consome a fogueira (virando brasas ao acordar), concede **`+15 Sanidade` extra**, evita perda por escuro e melhora a recuperação de Cansaço (`-90`) e HP (`+15%`, mín `10`). Em chão comum aumenta o risco de emboscada (`45%`, ou `65%` com cheiro ativo); em **Acampamento Abandonado** a proteção mantém o risco em `5%`.

---

## 9. Próximas Fases (Planejamento Fechado para Implementação Futura)
* **Cidade Semanal e Economia:** Praça da Alfândega (25% de imposto na mochila + Contrabando/Mercado Negro), Taxa Semanal do Reino, Agiotas (dívidas/cobradores), **Ferreiro da Cidade** (reparo de equipamentos desgastados/quebrados, mais caro a 0%), **Catedral** (penitência para reduzir Corrupção, perda de cargo/prestígio, expulsão do Sacerdote Corrompido e regeneração cara de membros), Xamã (remoção cara de Essências), Avaliador, Taverna (contratos de divisão de loot e boatos) e venda de **Tempero Caro** (`95` ouro).
* **Anciões das 6 Classes Base:** 5 trilhas de 5 níveis por Ancião; escolha permanente de 1 trilha por run; Níveis 2–5 ocultos (`???`) até comprar informação.
* **38 Classes Secretas (Limite Oculto de 3):** 8 Universais (*Quimera, Andarilho do Breu, Algoz, Portador de Maldições, Lâmina Arcana, Lobo Solitário, Devedor do Submundo, Colecionador de Relíquias*) + 5 exclusivas para cada uma das 6 classes base.
* **Mundo Vivo e IA de NPCs:** Equipes aliadas e rivais com Sanidade própria, paladar individual (reutilizando `FoodDB`), reações aos estágios de Corrupção do Sacerdote, Reputação + sistema de Testemunhas (crimes só mancham reputação se houver sobrevivente), Cadáveres/Placas da Guilda e Organização Caçadora de Aventureiros.

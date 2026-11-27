# Decisões

- Arte 100% gerada por código (`pixel_art.gd`), sem asset externo. 16 px por metro, exibido a 32 px.
- Caverna procedural por semente, gerada uma vez em `Caverna.criar`; nunca regenera por turno.
  Layout validado por flood-fill e até 14 tentativas antes da rede de segurança.
- Névoa em `CanvasLayer` próprio (fora do `CanvasModulate`), máscara 1 px por célula escalada x32.
  Visível = transparente, explorado = cinza-escuro 88%, desconhecido = preto opaco.
- Portais são dados da caverna (`portal_azul`, `portal_vermelho`, `celula_fenda`); a cena só reage.
  Azul 45+ m do spawn, vermelho único, fenda agendada no turno 144–828 e aberta por 36 turnos.
- Giz sem custo de turno: marca a célula atual (ou a parede à frente); G de novo no mesmo ponto
  cicla o símbolo; Shift+G troca o símbolo sem gastar carga.
- Minimapa é exclusivo do Rastreador e só pinta o que a névoa já explorou; M alterna 3 estados.
- Dados em `RefCounted` (`PlayerCharacter`, `SurvivalState`, `TurnClock`); a cena só orquestra.
- Tecla segurada não repete passo; buffer de 120 ms para um toque durante a animação.
- Tocha: escala da luz acompanha `raio_visao` (tocha + PER); energia 0,30 a 1,75; ambiente 0,185.
- Fome/cansaço/sanidade/tocha exibidos com 1 decimal (drenos lentos não podem parecer parados).
- Base 1280x720 com stretch `canvas_items`: 16:9 em qualquer janela, texto nítido.
- Combate em dados puros: `Inimigo`/`Armadilha` são `RefCounted`; `Combate` devolve ações e a cena anima.
  Nenhum nó de cena decide dano, cerco ou XP.
- Dano por classe em `CombatRules`: FOR pesa em Bárbaro/Guerreiro, AGI no Ladino, INT no Mago,
  PER+AGI no Rastreador e FOR+INT no Sacerdote.
- `em_combate` é derivado a cada atualização (alerta OU goblin dentro da névoa), nunca setado à mão
  pela IA; isso mantém HUD, poções e descanso coerentes.
- Ruído usa um campo de distâncias BFS próprio do ponto do som quando o goblin não vê o jogador;
  assim ele anda em direção ao som, não em direção ao jogador.
- Armadilhas só existem como dado invisível até a revelação; o sprite nasce oculto e o disparo
  sempre revela a célula, mesmo sem PER.
- Fratura/Infecção curam ao dormir 20 turnos; Sangramento tem contagem própria por turno.
- XP é por variante em `bestiario_abatidos`; a primeira morte paga o valor cheio, as demais pagam 1.
- Hobgoblin é mutação Lendária comum (sem barra de chefe); o drop seta `possui_chave_fenda`.
- Combate Fear & Hunger em BattleState (dados) + BattleOverlay (UI). O mapa só dispara o encontro;
  dano, partes, telegrafias, rede, amputação e XP são resolvidos sem nós de cena.
- Partes do inimigo persistem entre encontros (fugir não cura o goblin); DoT pode matar e registra XP/drop.
- A mira é por parte clicável; Cabeça 25% (85% com Pernas cortadas), Tronco/Cabeça matam.
- Defender aplica 0.4 de dano e limpa a amputação do telegrafado; destruir a parte telegrafada cancela.
- Amputação usa membros_intactos e multiplicador_luz_tocha/multiplicador_dano_arma/multiplicador_fuga.
- HUD é ocultado durante a batalha; o overlay é a única UI. Ao fechar, HUD volta e o turno avança.
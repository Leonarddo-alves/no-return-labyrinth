# No Return: Labyrinth — Fila Executável de Tarefas (`tasks.md`)

> **Regra de Execução:** Trabalhe uma tarefa por vez respeitando as dependências. Cada tarefa só pode ser marcada `[x]` após integração real no fluxo jogável, verificação no Godot 4.7.2 (**0 erros e 0 warnings**) e atualização documental quando aplicável.  
> **Referências:** [GDD.md](GDD.md) · [ARQUITETURA.md](ARQUITETURA.md) · [morte_sistema.md](morte_sistema.md) · [roadmap.md](roadmap.md)

---

## MILESTONE 1 — Loop Completo da Expedição & Reestruturação Base

### Bloco A — Saneamento de Balanceamento & Arquitetura de Dados Permanentes/Temporários

- [ ] **M1-01 · Saneamento rápido da base atual**
  - *Escopo:* Em `scripts/model/battle_state.gd`, restringir amputação instantânea de `Mordida Dilacerante` apenas a membros (`braco`, `pernas`, `mao`), bloqueando insta-kill em `tronco`/`corpo` e cabeças de Boss; em `scripts/model/player_character.gd`, limitar `bonus_alcance_essencia` a `+1m` por Boss único (teto `+3m`) e deduplicar habilidades ativas repetidas em `essencias_ativas()`; remover atalho de teste `F9` de `scripts/game/game.gd`.
  - *Dependências:* Nenhuma.
  - *Validação:* Simulação headless confirmando Cérbero sem insta-kill, movimento da Quimera ≤ 8m e 0 erros/warnings.

- [ ] **M1-02 · Criar `CharacterRecord` e vincular `PlayerCharacter`**
  - *Escopo:* Criar `scripts/model/character_record.gd` armazenando todos os **dados permanentes** (identidade, nome, `eh_protagonista`, classe base, classes secretas, atributos permanentes, nível/XP/bestiário, Essências seladas, `membros_intactos`, Corrupção Oculta/cargo/prestígio na Igreja, cicatrizes, traumas, reputação, histórico, paladar, equipamentos persistentes, estado vivo/morto + dados de morte). Adaptar `PlayerCharacter` para carregar/sincronizar com `CharacterRecord` e serializar (`to_dict()` / `from_dict()`).
  - *Dependências:* `M1-01`.
  - *Validação:* Teste headless de round-trip `to_dict -> from_dict` preservando amputações, corrupção, essências, inventário e paladar.

- [ ] **M1-03 · Criar `ExpeditionState`, `ExpeditionRecord` e evoluir `RunState` → `GameManager`**
  - *Escopo:* Criar `scripts/model/expedition_state.gd` (dados temporários da expedição, `seed`, `generator_version`, `party: Array[PlayerCharacter]`, sobrevivência por integrante) e `scripts/model/expedition_record.gd` (resumo histórico imutável). Evoluir `scripts/core/run_state.gd` mantendo compatibilidade enquanto adiciona estado persistente da campanha (`campanha_id`, `ouro`, `semana_atual`, `bau`, `cemiterio`, `roster_taverna`, `protagonista_ativo`, `expedicao_ativa`, `historico_expedicoes`).
  - *Dependências:* `M1-02`.
  - *Validação:* Encerrar expedição limpa dados temporários sem alterar nem corromper dados permanentes.

- [ ] **M1-04 · Implementar `SaveManager` (Ironman Atômico)**
  - *Escopo:* Criar `scripts/core/save_manager.gd` gravando JSON versionado (`save_version = 1`) em `user://saves/campaign_<id>.json` via escrita atômica (`.tmp` → rename). Implementar auto-save obrigatório em eventos críticos (morte, fim de combate, entrada/saída da cidade e encerramento de expedição) e bloqueio de reload após morte.
  - *Dependências:* `M1-03`.
  - *Validação:* Teste headless de salvar → recarregar campanha preservando Baú, Cemitério, NPCs, protagonista e morte permanente.

---

### Bloco B — Hub Mínimo da Cidade (`city_hub.tscn`)

- [ ] **M1-05 · Criar cena `city_hub.tscn` e fluxo de navegação completo**
  - *Escopo:* Criar cena compacta da cidade (`city_hub.tscn` + `scripts/ui/city_hub.gd`) conectando `main.tscn` (Nova Campanha / Continuar Campanha Ironman) → `city_hub.tscn` → `game.tscn` (Entrar no Portal) → Resumo da Expedição → `city_hub.tscn`. Incluir criação de novo protagonista (herdeiro) após morte total preservando legado da cidade (regra anti-softlock).
  - *Dependências:* `M1-04`.
  - *Validação:* Navegar ciclo completo Menu → Cidade → Caverna → Cidade sem vazamento de estado nem erros.

- [ ] **M1-06 · Implementar serviços mínimos do Hub (Taverna, Mercador, Reparo, Baú e Cemitério)**
  - *Escopo:* Implementar painéis funcionais no Hub:
    1. **Taverna:** gera pool de NPCs (`CharacterRecord`), permite contratar/dispensar até 3 integrantes para a party.
    2. **Mercador:** compra/venda de itens (Óleo, Comida, Tempero Caro, equipamentos) e reparo básico chamando `Inventory.calcular_custo_reparo()` / `reparar_completo()`.
    3. **Baú:** transferir itens entre Baú da cidade e inventário do grupo.
    4. **Cemitério:** listar todos os mortos com nome, classe, nível, títulos, equipamentos, dias sobrevividos, causa e andar da morte.
  - *Dependências:* `M1-05`.
  - *Validação:* Contratar 3 NPCs, comprar/reparar item, guardar no Baú, salvar, reiniciar e confirmar tudo intacto.

---

### Bloco C — Party de 4 Integrantes (Exploração, Sobrevivência e Combate)

- [ ] **M1-07 · Integrar Party de até 4 integrantes na Exploração e Sobrevivência**
  - *Escopo:* Adaptar `game.gd`, `hud.gd`, `inventory_screen.gd` e `character_sheet.gd` para exibir e alternar entre os até 4 integrantes da party (`1–4` ou abas). Aplicar Fome, Cansaço, Sanidade, Fogueira, Sono 12h e Auto-Comida individualmente para cada integrante vivo da equipe.
  - *Dependências:* `M1-06`.
  - *Validação:* Expedição com 4 integrantes consome/recupera sobrevivência individualmente e persiste estados na troca de telas.

- [ ] **M1-08 · Expandir Combate (`BattleState` / `BattleOverlay`) para Party de 4 + Automação + Sinergias**
  - *Escopo:* Refatorar `BattleState` para suportar `aliados: Array[PlayerCharacter]` (até 4) contra até 3 inimigos, com contador de ataques (`2` base, até `5`) por integrante, escolha de alvo inimigo entre aliados vivos e comportamento automático configurável por NPC (sempre permitindo assumir controle manual). Atualizar Zona Esquerda (30%) do `BattleOverlay` (1280×720) para mostrar os 4 integrantes sem cortes. Implementar sinergias cooperativas iniciais das 6 classes (sem obrigatoriedade de classe).
  - *Dependências:* `M1-07`.
  - *Validação:* Batalha 4×3 com controle manual + automático misto, amputação individual, morte de 1 NPC registrada em combate e 0 cortes em `1280×720`.

---

### Bloco D — Gerador Procedural Controlado & Reformulação do Andar 1

- [ ] **M1-09 · Versionar gerador procedural e suportar Salas/Arenas Manuais + Arena do Cérbero**
  - *Escopo:* Em `scripts/world/caverna.gd`, adicionar `generator_version`, separar sub-RNGs (layout, inimigos, POIs, loot) e criar sistema de carimbo de salas desenhadas à mão preservadas antes da conexão por corredores + flood-fill. Criar a **Arena Fixa do Cérbero** no Andar 1 e integrar o despertar do Cérbero no Dia 7 a ela.
  - *Dependências:* `M1-03`.
  - *Validação:* Mesma `seed` + `generator_version` gera mapa idêntico 100% das vezes; Arena do Cérbero sempre acessível via flood-fill.

- [ ] **M1-10 · Reformular Cartografia do Patrulheiro**
  - *Escopo:* Remover o minimapa automático completo exclusivo do Patrulheiro em `scripts/ui/minimap.gd` e `scripts/game/game.gd` (o slot inferior agora exibe apenas Mapas de Cadáver/anotações). Implementar a nova vantagem cartográfica do Patrulheiro: detecção e marcação ativa de estruturas próximas, armadilhas e Pontos de Interesse (POIs) sem revelar o mapa inteiro gratuitamente.
  - *Dependências:* `M1-09`.
  - *Validação:* Patrulheiro inicia sem minimapa completo, detecta POIs/armadilhas/estruturas ao se aproximar e usa Mapas de Cadáver normalmente.

---

### Bloco E — Permadeath, Cadáveres Persistentes e Sucessão (*Sem Retorno*)

- [ ] **M1-11 · Permadeath Ironman, Cemitério e Cadáveres de Expedições Anteriores**
  - *Escopo:* Conectar morte de qualquer integrante (protagonista ou NPC) à gravação imediata no `SaveManager` + entrada no Cemitério. Em `scripts/model/poi_db.gd`, permitir substituir até **2 dos 5 Cadáveres de Exploradores** do andar por cadáveres reais de personagens mortos ali anteriormente (marcando como saqueados ao recolher para não duplicar itens).
  - *Dependências:* `M1-06`, `M1-08`.
  - *Validação:* Morrer no Andar 1 grava Cemitério imediatamente; nova expedição pode encontrar o cadáver real e recuperar o equipamento uma única vez.

- [ ] **M1-12 · Sistema de Sucessão e Desfecho de Sobreviventes (*Sem Retorno*)**
  - *Escopo:* Criar avaliador de desfecho quando o protagonista morre com NPCs vivos (`Continuidade` sob controle do jogador até o Puxão do Dia 7, `Recuo Tático` simulado até o Puxão, `Fuga Desesperada` largando carga até o Puxão, ou `Colapso`), considerando Moral/Sanidade, personalidade, ferimentos, suprimentos e liderança. Conectar ao retorno para `city_hub.tscn`.
  - *Dependências:* `M1-11`.
  - *Validação:* Testar os 4 desfechos (incluindo assumir NPC vivo até o Puxão do Dia 7 com protagonista original mantido morto no Cemitério).

- [ ] **M1-13 · Validação Integrada do Milestone 1**
  - *Escopo:* Executar bateria completa de testes funcionais (headless + runtime Godot 4.7.2) validando todos os critérios do Milestone 1 em [roadmap.md](roadmap.md) e atualizar `docs/ARQUITETURA.md` e `.summer/memory/progresso.md`.
  - *Dependências:* `M1-01` a `M1-12`.

---

## Backlog dos Próximos Milestones (Detalhar ao concluir o Milestone 1)

- **Milestone 2:** Menu/Inventário Diablo + `Total Power`, HUD Anatômica (4 integrantes), Identificação Seletiva (**Ocultista**), Alfândega 25% + Taxa Semanal + Catedral + Xamã, Cicatrizes/Traumas/Reputação de NPCs e Tutorial Contextual.
- **Milestone 3:** Andares 2–9 + Arenas de Chefes, Andar Vermelho, Andar Dourado (15 salas), 6 Anciões, 38 Classes Secretas, Equipes Rivais e Sistema de Testemunhas.
- **Milestone 4:** Cidade Caminhável (Fast Travel `M`), Contratos Avançados, Economia Fluida + Moradia (3 tiers), Títulos/Patrocínio/Nobreza Real, 4 Finais, Arte Final (sprites + desmembramento) e Polimento Steam.

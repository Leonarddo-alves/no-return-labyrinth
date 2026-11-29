# No Return: Labyrinth — Diretrizes de Design

> Manifesto curto dos pilares do projeto. Para fórmulas, números e regras fechadas, consulte [GDD.md](GDD.md); para permadeath e sucessão, consulte [morte_sistema.md](morte_sistema.md).

## 1. Filosofia Central

**No Return: Labyrinth** é um Roguelike Tático 2D Top-Down de Fantasia Sombria e Sobrevivência focado em expedições perigosas, gerenciamento de grupo, escassez e consequências permanentes.

A experiência se apoia em quatro pilares inegociáveis:

- **Sem Retorno (*No Return*):** descer no labirinto é caminho sem volta até o Puxão Automático do fim do 7º dia. Não existe portal de fuga antecipada.
- **Permadeath total (Ironman):** personagens mortos (protagonista ou NPCs) nunca podem ser ressuscitados nem recuperados por carregamento de save anterior.
- **Party como experiência principal:** o jogador lidera um grupo de até **4 integrantes** (protagonista + até 3 NPCs contratáveis) com identidade, estado anatômico, sobrevivência e consequências individuais.
- **Labirinto procedural controlado:** cada expedição gera um layout procedural por `seed` versionada, preservando arenas de chefes e salas especiais desenhadas à mão.

## 2. Morte, Sucessão e Legado

- Toda morte é permanente e registrada no **Cemitério** da cidade (nome, classe, nível, títulos, equipamentos, dias sobrevividos, causa e local da morte).
- Cadáveres de personagens mortos podem reaparecer em expedições futuras preservando equipamentos e informações.
- **Quando o protagonista morre com NPCs vivos:** o jogo preserva a regra *Sem Retorno* e avalia o grupo entre **Continuidade** (um NPC elegível assume a liderança sob controle do jogador até o Puxão do Dia 7), **Sobrevivência/Fuga até o Puxão** (resolução fora de tela até o Dia 7) ou **Colapso** (dispersão/morte). O protagonista original permanece morto no Cemitério.
- Patrimônio da cidade (Baú, melhorias, histórico e Cemitério) persiste como legado entre protagonistas, garantindo que nenhuma derrota cause softlock permanente.

## 3. Grupo e Combate Tático

- Cada integrante da party pode sofrer ferimentos, sangramentos, traumas e amputações individuais.
- Combate frontal tático com mira por membros, controle manual individual e automação configurável (nunca impedindo o jogador de assumir o controle).
- Classes possuem sinergias cooperativas, mas **nenhuma classe é obrigatória** para concluir uma expedição.

## 4. Exploração, Cartografia e Ciclo de 7 Dias

- **Fog of War** em 3 estados e fontes de luz limitadas (Tocha e Fogueiras).
- **Giz** para marcação manual sem custo de turno.
- **Cartografia:** o **Patrulheiro** detecta e identifica estruturas, armadilhas e Pontos de Interesse (sem revelar o mapa inteiro automaticamente); mapas no slot inferior vêm de **Mapas de Cadáver** (incompletos, errados ou insanos) e do conhecimento regional de NPCs veteranos.
- **Ciclo de 7 dias (336 turnos de 30 min):** exige equilibrar exploração, combate, Fome, Cansaço, Sanidade, Tocha e Corrupção Oculta. O Dia 7 representa escalada máxima de ameaça (incluindo o evento do Cérbero no Andar 1) culminando no Puxão Automático para a cidade.

## 5. Diretriz de Desenvolvimento

- Priorizar o **Milestone 1 (Loop Completo da Expedição)** — Cidade mínima → Party → Labirinto procedural controlado → Combate/Sobrevivência → Morte/Puxão → Persistência Ironman — antes de expandir UI avançada, novos andares, economia fluida, moradia, nobreza e finais.
- Reestruturar e evoluir os sistemas já funcionais do projeto sem criar gerenciadores duplicados.

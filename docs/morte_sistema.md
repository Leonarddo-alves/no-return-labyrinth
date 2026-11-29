# No Return: Labyrinth — Sistema de Morte, Sucessão, Cicatrizes e Legado

**Estúdio:** Octa Interactive  
**Projeto:** No Return: Labyrinth  
**Engine:** Godot 4.7.2  
**Status:** Especificação oficial (alinhada ao [GDD.md](GDD.md) e [roadmap.md](roadmap.md))

---

## 1. Objetivo do Sistema

Criar consequências permanentes para o protagonista e para os NPCs sobreviventes das expedições. Companheiros não são descartáveis: cada sobrevivente carrega histórico, cicatrizes, amputações, traumas, reputação e memória das expedições anteriores.

---

## 2. Morte Permanente (Permadeath / Ironman)

- Todos os personagens (protagonista e NPCs contratados) estão sujeitos à morte permanente (`0 HP` = morte imediata).
- Personagens mortos **não podem ser ressuscitados**.
- **Modo Ironman:** não existe carregamento de saves anteriores para desfazer mortes; a morte é gravada imediatamente no disco pelo `SaveManager`.
- Toda morte é registrada no **Cemitério da Cidade**.
- O patrimônio guardado na cidade (Baú, moradia, histórico, Cemitério) permanece como legado, permitindo criar um novo protagonista sem causar softlock.

---

## 3. Sucessão e Desfecho de Sobreviventes (Compatível com *Sem Retorno*)

A morte do protagonista **não quebra a regra *Sem Retorno*** (não existe fuga antecipada da dungeon antes do Puxão do Dia 7) e **não encerra automaticamente** o destino dos companheiros vivos.

Quando o protagonista morre com NPCs vivos na party, o sistema avalia o grupo considerando:
- **Moral** (derivada da Sanidade atual + personalidade + eventos recentes).
- **Ferimentos e amputações** de cada sobrevivente.
- **Suprimentos disponíveis** (comida, tocha, poções) e dias restantes até o Dia 7.
- **Condições ambientais** (andar atual, combate ativo, proximidade de inimigos).
- **Liderança e experiência** dos sobreviventes.

### Desfechos Possíveis

1. **Continuidade (Controle Transferido):**
   - Disponível quando ao menos um NPC vivo possui moral estável e capacidade de liderança.
   - O jogador pode escolher assumir o controle desse NPC como líder temporário até o **Puxão Automático do Dia 7** (tentando sobreviver e trazer o saque).
   - O protagonista original **permanece permanentemente morto** no Cemitério; a continuidade não concede progressão gratuita.
2. **Recuo Tático até o Puxão (Retirada Simulada):**
   - Se o jogador optar por encerrar a expedição ou o grupo decidir apenas sobreviver escondido, os NPCs tentam resistir fora de tela até o **Puxão Automático do Dia 7**, retornando à cidade com os espólios que conseguirem carregar (sujeitos a desgaste de suprimentos e risco calculado pelos fatores acima).
3. **Fuga Desesperada até o Puxão:**
   - Em condições hostis (pouca comida/luz ou combate severo), os sobreviventes abandonam parte dos equipamentos/mochila para aumentar as chances de sobreviver até o Puxão do Dia 7. Os itens largados podem permanecer no labirinto.
4. **Colapso:**
   - Com moral destruída, ferimentos graves ou falta crítica de suprimentos, o grupo perde coesão, dispersa ou morre antes do Dia 7. Mortos são registrados no Cemitério e seus cadáveres entram no pool de persistência.

---

## 4. Cicatrizes e Sequelas Físicas *(Milestone 2)*

Sobreviventes que sofrem ferimentos graves, críticos ou amputações retornam à cidade com marcas permanentes registradas em `CharacterRecord`.

| Sequela / Cicatriz | Gatilho | Consequência |
| :--- | :--- | :--- |
| **Rosto marcado / Queimaduras / Cicatriz profunda** | Sobreviver a dano crítico, fogo ou combate com HP `< 20%` | Alteração visual/descritiva permanente e reações narrativas (sem penalidade obrigatória de atributo) |
| **Olho perdido** | Ferimento grave na cabeça em combate extremo | `-1 PER` permanente (não acumulável além de 1 olho) |
| **Braço amputado** | Amputação em combate | Bloqueia slots/armas incompatíveis, `-35%` dano/luz (ou bloqueia armas se perder ambos); regenerável apenas na Catedral ou magia tardia de Sacerdote |
| **Perna amputada** | Amputação em combate | `-2m` movimento (mín `1m`) e metade da chance de fuga (sem fuga se perder ambas); regenerável na Catedral/Sacerdote |

---

## 5. Traumas Psicológicos e Recuperação *(Milestone 2)*

### Regras de Balanceamento de Traumas
- Um personagem pode carregar no máximo **2 traumas ativos simultaneamente** (impedindo acúmulo infinito de penalidades).
- Nem toda morte gera trauma; a rolagem ocorre apenas quando o sobrevivente testemunha eventos extremos ou termina a expedição com Sanidade em *Delírio/Colapso*.
- Traumas nunca inutilizam um NPC permanentemente.

### Catálogo Inicial de Traumas
- **Medo de Criatura (`[família]`):** adquirido após quase morrer para uma família específica; `-8` Sanidade inicial ao iniciar combate contra essa criatura e diálogos temáticos.
- **Trauma de Combate:** adquirido após testemunhar mortes repetidas de aliados; `10%` de chance de hesitar quando Sanidade `< 30%`.
- **Medo da Escuridão:** adquirido após exposição prolongada sem tocha/fogueira; `+25%` dreno de Sanidade no escuro.
- **Trauma de Abandono:** adquirido após fuga/colapso em que aliados foram deixados para trás; exige pagamento maior nos contratos e reage negativamente a decisões egoístas.
- **Trauma de Sobrevivência:** adquirido ao ser o único sobrevivente de uma expedição; alterações de diálogo e postura cautelosa.

### Recuperação Psicológica (na Cidade)
- Acontece gradualmente entre expedições (nunca instantânea e não depende apenas de ouro):
  - Descanso na **Estalagem** / moradia (avança recuperação por semanas de folga).
  - Interações na **Taverna** e eventos narrativos com companheiros.
  - Tratamento especializado na **Catedral** (reduz gravidade ou cura traumas não-permanentes).
- Alguns traumas severos podem deixar uma marca permanente mais branda após tratados.

---

## 6. Reputação, Experiência e Memória dos NPCs *(Milestone 2)*

NPCs sobreviventes persistem seus dados em `CharacterRecord`:
- **Histórico real:** expedições concluídas/fracassadas, monstros e chefes enfrentados, companheiros perdidos, dias sobrevividos, andares alcançados, cicatrizes, traumas e títulos.
- **Títulos emergentes (exemplos):** *Sobrevivente do Cérbero*, *Último Sobrevivente*, *Matador de Goblins*, *Explorador Veterano*, *Desertor*.
- **Impacto prático:** influencia disponibilidade na Taverna, valor exigido nos contratos, diálogos, relações entre NPCs e interesse de Casas Nobres *(Milestone 4)*.
- **Vantagens moderadas de veterania:** reconhecer armadilhas já enfrentadas, bônus leve contra famílias de monstros já estudadas e **conhecimento regional** (dicas/marcações parciais sobre tipos de perigo de andares já visitados — sem revelar automaticamente o layout de uma nova seed).

---

## 7. Cemitério e Cadáveres Persistentes *(Milestone 1)*

O **Cemitério** da cidade registra permanentemente cada morto:
- Nome, classe, nível, títulos, equipamentos na morte, dias sobrevividos, causa da morte, expedição/seed, companheiros sobreviventes e andar/local da morte.

**Cadáveres de personagens antigos no labirinto:**
- A cada geração de andar, o sistema pode substituir **até 2 dos 5 Cadáveres de Exploradores** do andar por cadáveres reais de personagens mortos naquele mesmo andar em expedições anteriores (preservando os equipamentos/itens que não foram saqueados).
- Uma vez saqueado em uma expedição futura, o cadáver é marcado como recolhido para não duplicar itens infinitamente.

---

## 8. Separação de Dados (Permanentes vs. Temporários)

Alinhado a [ARQUITETURA.md](ARQUITETURA.md) e [roadmap.md](roadmap.md):

- **Dados Permanentes (`CharacterRecord`):** identidade, nome, classe base, classes secretas, atributos permanentes, nível/XP/bestiário, Essências seladas, **amputações/membros intactos**, **corrupção oculta/cargo/prestígio na Igreja**, cicatrizes, traumas, reputação, histórico, paladar, equipamentos persistentes, estado vivo/morto e disponibilidade na cidade.
- **Dados Temporários da Expedição (`ExpeditionState`):** posição no mapa, HP atual, Estamina atual, Fome, Cansaço, Sanidade atual, Tocha, ferimentos temporários (Sangramento/Fratura/Infecção), inventário/mochila da expedição, `seed` + `generator_version`, Fog of War, POIs, fogueiras, cheiros, inimigos e armadilhas.

> **Sequenciamento de Implementação:** siga o cronograma oficial em [roadmap.md](roadmap.md) (Milestone 1: Permadeath, Ironman, Cemitério, Cadáveres Persistentes e Sucessão; Milestone 2: Cicatrizes, Traumas, Recuperação e Reputação; Milestone 4: Eventos sociais, Nobreza e Legado final).

# Decisões

- Fonte oficial de verdade: `docs/GDD.md`; arquitetura real e plano de reestruturação em `docs/ARQUITETURA.md`; roadmap em 4 Milestones em `docs/roadmap.md`; fila executável em `docs/tasks.md`.
- Dados puros em `RefCounted` (`scripts/model/`, `scripts/core/`); cenas apenas orquestram e renderizam.
- Vocabulário oficial unificado: `Cansaço` (não Fadiga), `Sanidade` (com Moral derivada no M1), `Patrulheiro` (não Rastreador) e `Ocultista` (não Avaliador).
- Arte procedural atual em `scripts/art/` serve como placeholder funcional; será substituída por pixel art final no Milestone 4.
- Escala de tempo fechada: 30 min/turno, 48 turnos/dia, 336 turnos em 7 dias; Dormir (`R`) = 12h (24 turnos); Fenda Oculta = 12 turnos (6h).
- Regra *Sem Retorno* preservada em todos os desfechos de sobreviventes (Continuidade até o Puxão do Dia 7 ou Recuo/Fuga simulados até o Puxão; sem fuga antecipada da dungeon).
- Identificação Seletiva (M2): itens comuns sempre vêm identificados; apenas Itens Nomeados e Únicos exigem identificação no **Ocultista**.
- Reformulação do Andar 1 (M1): gerador procedural controlado (`seed` + `generator_version`) com Arena Fixa manual do Cérbero; Patrulheiro passa de minimapa automático completo para detecção/identificação de estruturas, armadilhas e POIs.
- Separação permanente vs. temporário: **Amputações** e **Corrupção Oculta do Sacerdote** são dados permanentes em `CharacterRecord`.
- Combate Fear & Hunger (`BattleState` + `BattleOverlay` 3 zonas em 1280x720): limite dinâmico de ataques (2 base, teto 5) por integrante, mira anatômica, telegrafias canceláveis por corte ou `Defender` (-60% dano, sem amputação).
- Balanceamento M1-01: `Mordida Dilacerante` amputa apenas membros (sem insta-kill em tronco/boss); `bonus_alcance_essencia` limitado a +1m por Boss único (máx +3m).

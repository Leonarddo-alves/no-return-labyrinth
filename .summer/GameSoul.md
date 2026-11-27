# No Return: Labyrinth — Alma do Jogo

## Premissa
RPG roguelike tático 2D top-down, fantasia sombria, pixel art. O jogador desce ao labirinto
de pedra fossilizada e não há retorno pelo caminho de cima. A caverna é gerada uma vez por run
e então fica imutável; nada de mapa na tela. O portal de volta só existe depois de 7 dias completos — e ele não pergunta se
você sobreviveu.

## Pilares
- Turnos por quadrado. 1 quadrado = 1 metro. Cada ação gasta tempo; o tempo é o recurso real.
- Sobrevivência sempre pressionando: fome, cansaço, combustível da tocha e sanidade.
- Escuridão é perigo: a tocha encolhe e a sanidade cai mais rápido no breu.
- Sem tutorial e sem mão na tela: o HUD só mostra o que importa agora.
- Nada volta. A decisão é registrada no relógio, não em um menu de desfazer.

## Sensação
Silêncio, pedra úmida, chama curta. Paleta: rocha quase preta, musgo frio, terra úmida e ouro
velho. O único calor da tela vem da tocha. UI minimalista, dourado fosco sobre painéis escuros.

## Cânone técnico
- Godot 4.7, 2D, GDScript. Base 1280x720 (16:9), filtro nearest, snap de pixel.
- 10 minutos por turno, 144 turnos por dia, 1008 turnos (7 dias). Fim do Dia 7 = 23:59.
- Movimento: min(5, 2 + floor(AGI/2)) + essências; 2 de estamina por metro.
- HP 60+VIT*10 · Estamina 40+AGI*6 · Peso 50+FOR*10.
- Caverna 90x90 metros, salas amplas ligadas por túneis, becos, estalagmites e bolsões de acampamento.
- Névoa de guerra em 3 estados com linha de visão real (rocha e estalagmite bloqueiam).
- Família Goblin do Andar 1 com IA por turno, cerco, ruído, armadilhas e ferimentos; morte é permanente.
- Etapa atual: sem inventário completo, sem os 5 slots de Essências ativos e sem o Boss Cérbero.
  Os portais do Andar 1 ainda levam a placeholders.

## Controles
WASD/Setas mover ou atacar por bump · Clique atacar à distância (Rastreador/Mago) · Espaço encerra turno · R dorme no chão · C ficha · G giz (Shift troca o símbolo) · E portal/fenda/desarmar · M minimapa (Rastreador) · Q poção (fora de combate) · H prece (Sacerdote) · Esc menu.

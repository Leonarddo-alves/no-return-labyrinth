# Projeto

No Return: Labyrinth. RPG roguelike tático 2D top-down, fantasia sombria, pixel art.
Godot 4.7 / GDScript. Base 1280x720 (16:9), nearest, snap de pixel. UI em português.

Escala: 1 célula = 1 metro (32 px). Andar 1: caverna procedural 90x90, gerada uma vez por run
(35x35 feito à mão sobrevive apenas como fundo do menu).
Tempo: 10 min por turno, 144 turnos por dia, 1008 turnos, 7 dias.
Movimento: min(5, 2 + floor(AGI/2)) + bônus de essência; 2 de estamina por metro.
HP 60+VIT*10 · Estamina 40+AGI*6 · Peso 50+FOR*10.
Estado inicial: classe_secreta "Nenhuma", 5 slots de essência vazios, nível 1, xp 0.
Visão: shadowcasting com raio 2 + PER*0.15 + tocha*(4.5 + PER*0.35) metros.
Giz: 30 usos, símbolos X / Ponto / Círculo, sem custo de turno.

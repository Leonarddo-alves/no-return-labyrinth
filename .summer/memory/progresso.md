# Progresso

Etapa 1 (base jogável) — concluída e verificada por sonda automática, 12/12.
Etapa 2 (caverna grande, névoa, giz e portais) — concluída e verificada por sonda, 26/26 + 2/2 frames.

Funciona: menu com 5 dificuldades e 6 classes (intacto); Andar 1 procedural 90x90 fixo por run,
com salas, túneis, becos, estalagmites e bolsões; nascimento aleatório sobre portal apagado;
conectividade total validada por flood-fill; névoa de 3 estados com LOS por shadowcasting;
tocha encolhendo o raio até quase breu; giz (30 usos, X/Ponto/Círculo, Shift troca, sem custo de turno);
portal azul a 45+ m, portal vermelho único e fenda dourada/roxa entre o Dia 2 e o Dia 6 (36 turnos);
log de 3 linhas; minimapa só para Rastreador com M; câmera 1,4x com limites.
Turnos, sobrevivência, desmaio, descanso e Puxão do Portal no turno 1008 seguem iguais.

Testes: sonda em `.godot/summer_verify/` (26 asserções). Geração até a caverna pronta: ~1,1 s.
Capturas: `andar1-inicio.jpg`, `andar1-explorado.jpg`, `caverna-90x90.jpg`.

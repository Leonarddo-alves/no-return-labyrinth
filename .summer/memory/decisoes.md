# Decisões

- Arte 100% gerada por código (`pixel_art.gd`), sem asset externo. 16 px por metro, exibido a 32 px.
- Mapa fixo e determinístico; sem salas procedurais nesta fase.
- Dados em `RefCounted` (`PlayerCharacter`, `SurvivalState`, `TurnClock`); a cena só orquestra.
- Tecla segurada não repete passo; buffer de 120 ms para um toque durante a animação.
- Tocha: raio 0,32x a 4,15x e energia 0,30 a 1,75; ambiente 0,185 para a rocha ainda ser lida.
- Fome/cansaço/sanidade/tocha exibidos com 1 decimal (drenos lentos não podem parecer parados).
- Base 1280x720 com stretch `canvas_items`: 16:9 em qualquer janela, texto nítido.

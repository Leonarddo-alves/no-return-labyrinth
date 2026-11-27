# Erros já pagos

- Corpo do jogador precisa ser `AnimatedSprite2D`; `Sprite2D` ignora o SpriteFrames.
- Relógio: clampar o minuto exibido em 10079, senão o turno 1008 mostra "Dia 7 - 00:00".
- Tecla segurada gera `echo`; filtrar ou o personagem atravessa vários quadrados.
- Sonda de verificação: tipar variáveis (`var x: bool = ...`) para não quebrar a inferência.
- Capturas de verificação exigem nome com extensão (`menu.jpg`), não só o rótulo.
- `SimulateInput` de mouse usa coordenadas da janela, não do viewport 1280x720.
- `PackedByteArray.has()` recebe índice `int`; para checar uma célula use `vistos[y*largura+x]`.
- Textura de parede 90x90 por pixel é cara: amostrar ruído a cada 4 px (grade 5x5) derrubou a
  geração para ~1,1 s. Não voltar a chamar `fbm` 256 vezes por célula de borda.
- `var x := jogo.hud._algo` (Variant) quebra a inferência de tipo na sonda; tipar (`var x: float =`).
- `InputEventAction` enviado por `get_tree().root.push_input` chega em `_unhandled_input`; serve
  para testar teclas sem depender de `SimulateInput`.
- `CanvasLayer.follow_viewport_enabled` exige `Camera2D` atual; a névoa também precisa de
  `light_mask = 0`, ou a tocha a ilumina e apaga a memória.
- Mudar `custom_minimum_size` de um Control ancorado em BOTTOM_RIGHT não reaplica o preset:
  recalcular `offset_left/top` explicitamente.
- Sonda: `_pegar("comum")` devolve sempre o primeiro vivo; ao montar flanqueamento use inimigos
  distintos (`Array[Inimigo]` + `pop_back()`), senão o segundo `_posicionar` repete a mesma célula.
- Sonda: procurar `/m` em `Mov: 4/4m` falha (o formato é `/4m`). Conferir o texto real no `report`.
- Sonda: teletransportar o jogador com `position` e capturar logo depois gera frame preto por causa
  do `position_smoothing` da câmera. Sincronizar `camera.global_position` e chamar `reset_smoothing`.
- IA por som: usar o campo BFS do jogador fazia o goblin perseguir o jogador, não o ruído.
  Calcular o campo a partir de `alvo_som` (com cache por origem) e cair no campo do jogador se o alvo for inalcançável.
- Retornar `cache[origem]` (Variant) de uma função tipada `PackedInt32Array` exige variável tipada intermediária.
- DoT que zera HP antes do golpe fazia _matar abortar; checar mortos.has(e) em vez de e.vivo.
- _resolver_telegrafo precisa copiar e.telegrafo antes de limpar, senão perde o membro a amputar.
- Corpo do inimigo no card deve ser SHRINK_CENTER para os botões de partes acompanharem o sprite.
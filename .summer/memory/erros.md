# Erros já pagos

- Corpo do jogador precisa ser `AnimatedSprite2D`; `Sprite2D` ignora o SpriteFrames.
- Relógio: clampar o minuto exibido em 10079, senão o turno 1008 mostra "Dia 7 - 00:00".
- Tecla segurada gera `echo`; filtrar ou o personagem atravessa vários quadrados.
- Sonda de verificação: tipar variáveis (`var x: bool = ...`) para não quebrar a inferência.
- Capturas de verificação exigem nome com extensão (`menu.jpg`), não só o rótulo.
- `SimulateInput` de mouse usa coordenadas da janela, não do viewport 1280x720.

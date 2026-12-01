# AGENTS.md — Regras Permanentes do Projeto (No Return: Labyrinth)

## Regra Obrigatória de Ferramentas de Arte (Fallback Automático)
1. Priorize usar o **PixelForge** (`pixelforge` MCP) para cenários/santuários e artes detalhadas, e o **Pixelbolt** para spritesheets e tilesets (quando disponível no ambiente).
2. Se o **PixelForge** retornar qualquer erro de cota excedida (`429` / `Quota Exceeded` / `Resource Exhausted`) ou falha de chave/autenticação, **NÃO pare nem peça confirmação**: troque imediatamente para o **Pixelbolt** (ou gerador local de spritesheets/tilesets caso o Pixelbolt não esteja instalado no MCP) e continue gerando todos os arquivos restantes localmente até finalizar 100% do projeto.

## Direção de Arte Unificada
- **Estilo:** Pixel art dark fantasy medieval (inspirado em *Surviving as a Barbarian*), paleta sombria coesa, contorno escuro definido, iluminação dramática e fundo 100% transparente (PNG).
- **Escalas padrão:**
  - `32x32` px por frame para personagens jogáveis, NPCs, inimigos comuns e tilesets.
  - `64x64` px por frame para chefes (*Cérbero* e *Wyvern Noturno*).
  - Spritesheets animados horizontais com `hframes = 4` (frente e `_back.png`).
- **Filtro obrigatório:** `CanvasItem.TEXTURE_FILTER_NEAREST` em todos os sprites e tiles.

## Regra Obrigatória de Áudio (Fallback Automático)
1. Priorize usar a ferramenta `generate_sound_effect` do servidor MCP **elevenlabs** para gerar efeitos sonoros (SFX) e trilhas/ambiências atmosféricas em estilo dark fantasy medieval realista (prompts detalhados em inglês).
2. Se o **elevenlabs** retornar qualquer erro de cota/créditos insuficientes (`401` / `402` / `429`) ou falha de rede, **NÃO pare nem peça confirmação**: gere todos os áudios restantes localmente via script Node.js ou GDScript criando arquivos `.wav` sintetizados limpos (sem depender de DLLs externas do Python) até concluir 100% da lista.
3. Mantenha total compatibilidade com `scripts/core/AudioManager.gd` e `default_bus_layout.tres` (barramentos `Master`, `Music` e `SFX`, e loops configurados nos `.import` de BGM/ambiências).

# No Return: Labyrinth

Versão atual: `0.1.0-demo` (Godot 4.7)

## Onde fica o executável (`.exe`)

O executável do jogo para Windows está localizado dentro da pasta do projeto em:

```text
builds/windows/NoReturnLabyrinth_Demo.exe
```

### Como jogar

1. Abra a pasta `builds/windows/`.
2. Execute o arquivo **`NoReturnLabyrinth_Demo.exe`** com um duplo clique.

> **Nota:** O executável é **standalone** (os arquivos do jogo já estão embutidos no `.exe`, sem precisar de um arquivo `.pck` separado). Você pode copiá-lo ou movê-lo para outra pasta se preferir.

## Como gerar um novo `.exe` (Exportação)

As configurações de exportação já estão salvas em `export_presets.cfg`. Para atualizar o executável após novas alterações:

1. Abra o projeto (`project.godot`) no Godot Engine.
2. Vá em **Projeto > Exportar...** (`Project > Export...`).
3. Selecione o preset do Windows e clique em **Exportar Projeto** (`Export Project`).
4. Salve em `builds/windows/NoReturnLabyrinth_Demo.exe`.

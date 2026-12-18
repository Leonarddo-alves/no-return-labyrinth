# No Return: Labyrinth

Versão atual: `0.1.0-demo` (Godot 4.7)

## Download do Jogo (Windows)

Para baixar a versão mais recente pronta para jogar (sem precisar do Godot instalado):

👉 **[Baixar última versão (GitHub Releases)](https://github.com/Leonarddo-alves/no-return-labyrinth/releases/latest)**

1. Acesse o link acima e baixe o arquivo **`NoReturnLabyrinth_Demo.exe`** (ou o `.zip` para Windows) na seção **Assets**.
2. Execute o `NoReturnLabyrinth_Demo.exe` com um duplo clique.

> **Nota:** O executável é **standalone** (os arquivos do jogo já estão embutidos no `.exe`, sem precisar de `.pck` separado ou do Godot instalado). Caso o Windows exiba o aviso do SmartScreen na primeira execução, clique em **Mais informações** → **Executar assim mesmo**.

## Executável local (para desenvolvimento)

A pasta `builds/` está no `.gitignore` para manter o repositório leve. Ao exportar localmente no Godot, o executável de Windows fica em:

```text
builds/windows/NoReturnLabyrinth_Demo.exe
```

## Como gerar um novo `.exe` (Exportação)

As configurações de exportação já estão salvas em `export_presets.cfg`. Para gerar uma nova build:

1. Abra o projeto (`project.godot`) no Godot Engine.
2. Vá em **Projeto > Exportar...** (`Project > Export...`).
3. Selecione o preset **Windows Desktop (Demo)** e clique em **Exportar Projeto** (`Export Project`).
4. Salve em `builds/windows/NoReturnLabyrinth_Demo.exe`.
5. Publique o arquivo gerado em uma nova release na aba [Releases](https://github.com/Leonarddo-alves/no-return-labyrinth/releases/new) do GitHub.

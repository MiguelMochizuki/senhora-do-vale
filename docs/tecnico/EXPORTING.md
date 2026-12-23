# Executáveis

Como gerar o jogo, conferir o resultado e lançar uma versão. É um presente: os pacotes ficam só no repositório privado.

## Antes

Instale os modelos de exportação oficiais da mesma versão do Godot, na pasta `export_templates` do perfil dele. Feche o jogo, se estiver aberto.

## Gerar

```bash
bash tools/export.sh                  # Windows e Linux
PACK=1 bash tools/export.sh macos     # um sistema, também em zip
```

Leva cerca de um minuto e escreve uma pasta por sistema em `build/`, com o jogo, o instalador e `LICENCAS.txt`: entregue tudo junto.

## Conferir

- O executável ignora `--script`. Teste-o pela tela, fora da pasta do projeto e com um APPDATA só dele.
- Para uma foto do menu sem mexer na tela: `--write-movie pasta/q.png --fixed-fps 10 --quit-after 20`.
- Para saber se algum arquivo ficou de fora, sem os modelos de exportação, gere só o pacote e abra-o de uma pasta vazia:

```bash
"$GODOT" --headless --export-pack Windows build/windows/teste.pck
"$GODOT" --main-pack caminho/completo/teste.pck
```

O que ainda falta nos executáveis está em [KNOWN_ISSUES](../projeto/KNOWN_ISSUES.md).

## Lançar uma versão

1. `bash tools/release.sh` decide o número pelos commits, grava em `project.godot` e cria a tag. A regra está em [CONTRIBUTING](../../CONTRIBUTING.md#número-da-versão).
2. `git push origin main vX.Y.Z`.
3. O GitHub repete os testes, gera os três pacotes e cria o release. Ele se recusa se o repositório deixar de ser privado.

A cada envio para a `main`, o workflow Testes confere o padrão, os documentos e a suíte inteira.

## Desinstalar

Os instaladores não apagam nada. Para remover o jogo, apague a pasta e o atalho:

| Sistema | Jogo | Atalho |
|---|---|---|
| Windows | `%LOCALAPPDATA%\Programs\Senhora do Vale` | área de trabalho e menu Iniciar |
| Linux | `~/.local/share/senhora-do-vale` | `~/.local/share/applications/senhora-do-vale.desktop` |
| macOS | `~/Applications/Senhora do Vale.app` | |

As partidas ficam em outra pasta, que manteve o nome antigo do jogo, `A Senhora do Vale`, para que nenhuma se perdesse na mudança.

# Executáveis

Como gerar o jogo para Windows e Linux e conferir o resultado. É um presente: não publique nem envie para fora.

## Antes

Instale os modelos de exportação oficiais da mesma versão do Godot, na pasta `export_templates` do perfil dele. Feche o jogo, se estiver aberto.

## Gerar

```bash
bash tools/export.sh
```

Leva cerca de 30 segundos e escreve em `build/windows/` e `build/linux/`. Ao lado de cada executável fica `LICENCAS.txt`: entregue os dois juntos.

## Conferir

- O executável ignora `--script`. Teste-o pela tela, fora da pasta do projeto e com um APPDATA só dele.
- Para uma foto do menu sem mexer na tela: `--write-movie pasta/q.png --fixed-fps 10 --quit-after 20`.
- Para saber se algum arquivo ficou de fora, sem os modelos de exportação, gere só o pacote e abra-o de uma pasta vazia:

```bash
"$GODOT" --headless --export-pack Windows build/windows/teste.pck
"$GODOT" --main-pack caminho/completo/teste.pck
```

O que ainda falta nos executáveis está em [KNOWN_ISSUES](../projeto/KNOWN_ISSUES.md).

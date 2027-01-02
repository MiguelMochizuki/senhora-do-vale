# Contribuir com Senhora do Vale

Projeto de fã, sem fins comerciais. O que o jogo precisa fazer está em
[docs/projeto/REQUISITOS.md](docs/projeto/REQUISITOS.md); os testes, em
[docs/tecnico/TESTING.md](docs/tecnico/TESTING.md).

## Pastas

- Arquivos e pastas em `snake_case`. O que é usado junto fica junto.
- `scripts/` é dividido por assunto: `core`, `persistence`, `characters`
  (com `physics`), `combat`, `dialogue`, `ai`, `ui` e `missions/<missão>`.
- Referências entre scripts usam o caminho completo
  (`preload("res://scripts/characters/actor.gd")`), que continua valendo
  quando o arquivo que o cita muda de pasta.
- O `.uid` anda sempre com o seu `.gd`.

## Modularidade

- Nenhum arquivo de `core` ou `persistence` cita uma missão pelo nome. Pergunte a `missions/catalog.gd`.
- O que duas missões fazem igual vai para `missions/mission.gd`. O que só uma faz fica nela.
- Diferença entre personagens é dado, em `data/characters/people.json`, e não um `if` com o nome.
- O controlador de uma missão não cita as paralelas dela. Quem as conhece é `missions/road/aside.gd`, e `aside_test` confere.
- Só crie uma abstração quando houver dois usos de verdade.

O porquê e o passo a passo para incluir uma missão estão em [docs/tecnico/ARCHITECTURE.md](docs/tecnico/ARCHITECTURE.md).

## Como se trabalha

Práticas de [XP](http://www.extremeprogramming.org/), as que servem a um projeto deste tamanho:

- **Teste primeiro.** Regra nova ou defeito começa por um teste que falha pelo motivo certo. Depois vem o menor código que o faz passar, e só então a limpeza.
- **Defeito relatado** vira teste antes do conserto. O teste precisa falhar no código antigo.
- **O que se vê** (gesto, câmera, roupa, faísca) não cabe num teste: tire a foto, olhe, e anote o que foi conferido assim.
- **Passos pequenos.** Cada commit deixa o jogo funcionando, com a suíte inteira passando.
- **Desenho simples.** Nada para um uso que ainda não existe. A segunda repetição é a hora de extrair.
- **Refatorar** não muda comportamento: os testes de antes passam sem mudança.

## Fim de linha

Todo arquivo de texto usa LF, no Windows e no Linux. O `.gitattributes` garante isso sem depender da configuração de cada computador.

## Commits

[Conventional Commits](https://www.conventionalcommits.org/pt-br/), um assunto
por commit. O escopo é a pasta de `scripts/` ou a missão: `feat(characters): ...`,
`fix(road): ...`, `docs: ...`. Rode `bash tests/run_all.sh` antes.

## Número da versão

[SemVer](https://semver.org/lang/pt-BR/), decidido pelos commits e não por opinião. `python -X utf8 tools/version.py` responde qual é a próxima.

| Desde a última versão houve | Antes da 1.0.0 | A partir da 1.0.0 |
|---|---|---|
| Só `docs`, `test`, `refactor`, `chore`... | nenhum release | nenhum release |
| `fix` ou `perf` | 0.1.0 → 0.1.1 | 1.0.0 → 1.0.1 |
| `feat` | 0.1.0 → 0.1.1 | 1.0.0 → 1.1.0 |
| `feat(ato)`: um ato novo entra no jogo | 0.1.1 → 0.2.0 | 1.0.0 → 1.1.0 |
| `!` ou `BREAKING CHANGE:`: partidas antigas deixam de abrir | 0.1.1 → 0.2.0 | 1.1.0 → 2.0.0 |

A 0.1.0 é o Ato I. A 1.0.0 é a história completa, e só ela se decide à mão.

## Documentation Conventions

Duas ferramentas conferem estas regras. Rode as duas antes de um commit:

```powershell
python -X utf8 tools/format_code.py
python -X utf8 tools/check_docs.py
```

Comentários de código em inglês, porque o código é em inglês. Textos que a
jogadora lê e documentos ficam em português.

### GDScript

Padrão oficial do Godot: comentários `##`, que aparecem na ajuda do editor.

- Todo arquivo tem um cabeçalho `##` na linha depois de `extends`, seguido de uma
  linha em branco: uma frase do que ele é e, se preciso, o que não é óbvio.
- Funções públicas, internas pouco óbvias e todas com mais de 12 linhas levam
  `##` logo acima, em frase curta com ponto final.
- `[param nome]` só quando o nome e o tipo não bastam.
- Espaços do guia de estilo do Godot: duas linhas em branco entre funções, uma
  entre grupos de membros, espaço em volta de operadores e depois de vírgulas.
- `#` fica para explicar uma linha dentro da função.
- Não se documenta o evidente (`_ready`, um getter, uma função de uma linha
  com bom nome).

```gdscript
extends RefCounted
## A long open sleeve hung at the elbow (SleeveHang* of a *_cloth.glb).
##
## The piece is rigid, but its own weight aims it: whatever the forearm does,
## it falls towards the ground and stays outside the skirt.

## Aims the sleeve for this frame. [param floor_y] is the ground under her,
## in world space.
func update(actor: Node3D, shape: RefCounted, floor_y: float, delta: float) -> void:
```

### Python

PEP 257 simples, sem seções `Args`/`Returns`.

- Todo arquivo começa com uma docstring: uma frase do que gera e uma linha `Run:`.
- Funções pouco óbvias levam uma frase; mais texto só quando faz falta.

```python
def on_face(x, y, lift):
    """A point just above her skin, or above the skull where that is higher."""
```

### Documentos

- Markdown, em português, com um só título `#`, que diz o que o documento é, e
  uma frase de abertura. PDF recebido passa por `tools/pdf2md.py` uma vez;
  daí em diante vale o Markdown, e o PDF não entra no Git.
- Cada um na sua pasta de `docs/`: `projeto` (o que se quer e o que existe),
  `arte`, `tecnico` ou `historia` (tudo o que conta a história). Documento novo
  ganha uma linha em [docs/README.md](docs/README.md).
- Um assunto por arquivo. O texto descreve o jogo de hoje; o que aconteceu em
  cada sessão vai só para `PROGRESS.md`.
- Documentos se citam por link relativo, e não só pelo nome do arquivo.
- Seções datadas terminam com a data entre parênteses: `(22/12/2026)`.
- Documento que conta a história leva o aviso para a Bebel no topo.

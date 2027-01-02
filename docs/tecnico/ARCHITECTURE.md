> **Cita cenas das missões. Bebel, melhor não abrir.**

# Arquitetura

Como o código está dividido e o que cada parte faz.

- [Pastas](#pastas)
- [Quem conhece quem](#quem-conhece-quem)
- [Fluxo de um quadro](#fluxo-de-um-quadro)
- [Partidas gravadas](#partidas-gravadas)
- [Conversas e textos](#conversas-e-textos)
- [Modelos e aparência](#modelos-e-aparência)
- [Física de tecido e cabelo](#física-de-tecido-e-cabelo)
- [Teclas e botões](#teclas-e-botões)
- [Onde ela pode agir](#onde-ela-pode-agir)
- [Som dos passos](#som-dos-passos)
- [Guardas de Winterfell](#guardas-de-winterfell)

## Pastas

`scripts/` é dividido por assunto, como sugere a [documentação do Godot](https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html): o que é usado junto fica junto.

| Pasta | Conteúdo |
|---|---|
| `core/` | `main.gd` (partida e missão aberta), jogadora, câmera, configurações e som |
| `persistence/` | estado do mundo, gravação e lista de partidas |
| `characters/` | ator, roupa, gestos, passos, cavalo, lobo |
| `characters/physics/` | capa, cabelo, mangas e aquilo com que colidem |
| `combat/` | luta de lâmina |
| `dialogue/` | duelo de conversa e câmera das conversas |
| `ai/` | rotinas do Ninho e de Winterfell |
| `ui/` | página de texto, HUD, leitura, ateliê do rosto e guarda-roupa |
| `missions/` | contrato (`mission.gd`) e catálogo (`catalog.gd`) das missões |
| `missions/<missão>/` | controlador, cenário e grafo de cada missão |

Referências entre scripts usam o caminho completo (`res://scripts/...`). As regras de código estão em [CONTRIBUTING](../../CONTRIBUTING.md).

## Quem conhece quem

O jogo segue os princípios SOLID onde eles resolvem um problema real. Não há interface com uma só implementação nem camada só para constar.

| Princípio | Como aparece aqui |
|---|---|
| Uma responsabilidade por arquivo | `main.gd` cuida da partida; `player.gd`, do corpo dela; `view.gd`, da câmera; `settings.gd`, das preferências; `reader.gd`, da leitura; `eyrie.gd`, da Missão 1 |
| Crescer sem mexer no que existe | Missão nova: uma linha em `catalog.gd`. Personagem novo: uma entrada em `data/characters/people.json` |
| Trocar sem quebrar | Toda missão estende `mission.gd` e pode ocupar o lugar de outra, inclusive a do Ninho |
| Contrato enxuto | A missão só sobrescreve o que faz de diferente; o resto já tem um padrão |
| Depender do contrato | `main.gd`, a gravação e a lista de partidas perguntam ao catálogo. Nenhum cita uma missão pelo nome |

`tests/mission_test.gd` falha se uma missão fugir do contrato ou se um desses arquivos voltar a citar uma missão.

### Incluir uma missão

1. Crie `scripts/missions/<missão>/` com o controlador, que estende `mission.gd`, e a história.
2. A história responde `valid(data)`, `summary(data)` e `stage(data)`, sem construir cenário.
3. Inclua a linha em `catalog.gd`. A chave é também o nome da parte dela no save.
4. A missão anterior chama `game.enter("<chave>")`.
5. `ground(at)` diz o chão de cada ponto, para o som dos passos. Sem ela, é pedra.

### O que ficou como está

- As missões recebem o jogo inteiro (`game`) e usam dele a página, o corpo, a personagem e a câmera. É o acoplamento que resta. Separar isso agora daria mais código sem facilitar nada que esteja planejado.

## Fluxo de um quadro

`main.tscn` abre `scripts/core/main.gd`, que guarda a partida e a missão aberta. A cada quadro ele chama `mission.step`; depois `mission.rest`, se há uma página aberta, ou `mission.drive` e `mission.hud`. Enquanto outra missão está aberta, o Ninho sai da árvore de cenas, e volta no menu.

O eixo norte é −Z. `panel.gd` recompõe as páginas com botões e Callables. `direction.gd` coordena o sonho e os retratos em plano e contraplano, e o retorno à exploração interrompe os movimentos de câmera. `sound.gd` gera vento e notas no próprio computador, exceto em headless.

## Menu, passagens e encenação

| Arquivo | Responsabilidade |
|---|---|
| `scripts/core/title.gd` | o quadro vivo atrás do menu, um ponto de vista por página, e a aproximação até o rosto em "Novo jogo" |
| `scripts/ui/panel.gd` | um único cartão: `page()` na coluna da esquerda, `speech()` embaixo, nas conversas |
| `scripts/ui/veil.gd` | troca de quadro por fusão (`cross`) e passagem de lugar pelo escuro, com título (`scene`) |
| `scripts/dialogue/cues.gd` | que gesto e que rosto acompanham cada fala ou rubrica, a partir de `data/dialogues/gestos.json` |
| `scripts/dialogue/blocking.gd` | andar, sentar, levantar durante a cena; `strike()` devolve todos aos lugares |
| `scripts/characters/acting.gd` | os 27 gestos de ação, e a troca de um gesto por outro |
| `scripts/characters/musing.gd` | os 30 gestos reflexivos, descritos em dados: duas poses e o caminho entre elas |
| `scripts/missions/eyrie/cyvasse.gd` | a mesa do tabuleiro e os movimentos de cada rubrica da Missão 1 |

`main.enter()`, `start()` e `reload_game()` encerram o menu antes de abrir qualquer missão. Sem isso, os dois disputam a câmera.

### Um rosto, duas implementações

`actor.gd` guarda o rosto em `_mask` e só chama `move(sentimento, relógio, delta, sílaba)`. Quem responde é `face.gd`, o rosto pintado de Eleonora, ou `mask.gd`, o das outras pessoas. Os nomes dos sentimentos são os mesmos nos dois.

Só `face.gd` tem `sculpt()`, que o ateliê alcança por `visage`. Os outros rostos não têm essa porta, e por isso a jogadora não os edita. Para dar um rosto pintado a mais alguém, basta entregar outro `face.gd` a `_mask`, sem preencher `visage`.

O sentimento de uma fala vem de `data/dialogues/feicoes.json`. Se não houver, vem do gesto, por `FACES` em `cues.gd`.

## Partidas gravadas

- `scripts/persistence/nights.gd` tem o relógio, as noites e o preço do cansaço; `scripts/ui/bedtime.gd` mostra a cama e os sonhos. Cada missão chama `game.bedtime.open(cama, fim_de_capítulo, depois)`.
- `scripts/persistence/world_state.gd` guarda os valores iniciais e a gravação v1, escrita num arquivo temporário e depois renomeada.
- `scripts/persistence/library.gd` cuida da lista de partidas: arquivos numerados, lixeira por renomeação e o antigo `vale1.json`.
- Cada missão guarda a sua parte numa chave própria e opcional. `valid(data)`, na história dela, recusa dados estragados. Roupa e penteado também são chaves opcionais.
- Winterfell publica ao encerrar `theon_nome`, `olhos_bolton`, `saida_winterfell`, `theon_final`, `roose` e `custo_roose`.
- As preferências ficam em `prefs.cfg`, separadas das partidas.

## Conversas e textos

As falas vêm dos livros, pelos identificadores deles (cena-NNN, como 1.2-004; a abertura de cada cena é cena-000). `data/dialogues/livro.json` tem os textos; o grafo de cada missão, em `data/dialogues/`, diz a ordem, as escolhas e os efeitos. `tools/book.py` e `tools/texts.py` levam os textos dos livros em Markdown ([DIALOGOS](../historia/DIALOGOS.md) e [TEXTOS](../historia/TEXTOS.md)) até `data/`; o começo de cada um explica como o livro é lido.

- **Missão 1:** `duel.gd` percorre `tordo.json`. `open(state, nó)` e `choose(state, índice, segundos)` devolvem falas, opções e se a conversa terminou. Os medidores ficam em `state.duel`; "set" e "add" mudam o estado do mundo. `eyrie.gd` mostra uma fala por página e a entrega com o gesto do tom.
- **Missões 2 a 5:** a história de cada uma lê o seu JSON. O primeiro campo de cada sequência é o prefixo do livro. Números selecionam falas, objetos abrem escolhas e textos aplicam efeitos.
- **Leituras:** diário, livros e lembranças em `data/items/textos.json`; onde achá-los no Ninho, em `eyrie_items.json`.
- **Câmera:** nas conversas sentadas do Castelo Negro, ela gira e abre até todos os rostos caberem ao lado do painel (`FREE`).

## Modelos e aparência

Os modelos de `assets/` são importados pelo Godot e carregados com `load(...).instantiate()`. As instâncias dividem malhas e materiais: quem muda uma cor duplica o material antes. As opções de importação ficam em `project.godot` (`importer_defaults`), sem compressão, porque o corpo é medido a partir dos vértices. As pastas `build/` e `refs/` têm `.gdignore` para ficarem fora da importação.

- `actor.gd` controla juntas, expressões e transições. A velocidade vem do deslocamento real do corpo.
- `ink.gd` adapta os materiais a `shaders/illustration.gdshader`. Os nomes de malha Cape, Robe e Eleonora selecionam deformações próprias de capa, saia e cabelo: não os mude.
- `wardrobe.gd` guarda as roupas (`DRESSES`) e os penteados (`HAIRS`), `actor.gd` os aplica em `wear()` e `scripts/ui/dressing.gd` é a página com o espelho.
- `vale.gd` junta o cenário do Ninho às colisões, à luz e ao céu.

Como os modelos são feitos está em [LIKENESS](../arte/LIKENESS.md).

## Física de tecido e cabelo

Fica em `scripts/characters/physics/`. Todo personagem herda o mesmo comportamento. `actor.gd` guarda uma `BodyShape` e uma lista `soft_bodies`, e a cada quadro, depois da pose, chama `shape.update` e depois `update` de cada corpo macio, na ordem em que entraram: primeiro a capa, depois o cabelo.

- `soft_body.gd`: classe base. Partículas em grade presas a uma linha de âncoras. Tem inércia em espaço de mundo (Verlet), gravidade, arrasto do ar, ligações de distância e restrições da subclasse no fim de cada iteração. O cálculo é feito no espaço do torso.
- `body_shape.gd`: aquilo com que os corpos macios colidem.
  - Personagem com roupa: casco radial medido em Robe, Doublet e Cuirass (2 cm por 32 setores), mais um casco externo que inclui o Mantle.
  - Personagem sem roupa: cápsula de tronco.
  - Todos: cápsulas de braços e pernas na pose atual, esfera da cabeça, pescoço e o ar relativo.
- `cape.gd`: capa dos `*_cloth.glb` (ossos Train e Anchor de tools/cloth.py). Cada partícula leva como sondas os vértices mais internos que ela move, e cada sonda precisa ficar fora do casco no ponto em que está. Assim as pregas, e não só a partícula, não atravessam o corpo.
- `hair.gd`: cabelo longo.
  - Origem das cadeias: os ossos Hair de `portrait_<penteado>.glb` (tools/portrait.py), ou os nós de mechas de cabeças primitivas (Mya, Criada).
  - Restrições: puxão para o penteado, cabeça e pescoço, casco externo, membros, e o lado de fora da capa.
  - `hangs()` separa trança, rabo e véu do cabelo largo. Os primeiros ficam além da profundidade da capa na mesma altura, o que vale para qualquer dobra. O cabelo largo usa o ponto mais próximo da capa.
- `hanging_sleeve.gd`: manga aberta pendurada no cotovelo (peças SleeveHang). É rígida, mas o peso aponta sempre para o chão; atrasa quando ela anda, desvia da saia e encurta quando ela se senta.

`cloth.gd` cuida só do traje: carrega o GLB, controla as molas da barra da saia e gira as calotas do manto e os cantos da capa junto com os braços.

## Teclas e botões

`scripts/core/controls.gd` é o único lugar que conhece teclas. O resto do jogo pergunta por uma ação e escreve as dicas com o nome dela entre chaves.

```gdscript
if Controls.held("run"):
	speed = RUN
label.text = Controls.text("{interact}   •   Sair")
```

Uma ação nova é uma linha em `ACTIONS`: nome na página, tecla, botão e onde vale. Duas ações só podem dividir uma tecla se nunca valem ao mesmo tempo, como interagir e golpear. As escolhas ficam em `prefs.cfg`, separadas das partidas.

## Onde ela pode agir

Cada missão responde `marks()`: rótulo, lugar, alcance e altura do círculo. `nearby()`, em `mission.gd`, tira dali o que está ao alcance, e `scripts/ui/markers.gd` desenha tudo. Um lugar novo é uma linha em `marks()`; a missão não sabe como o círculo é.

## Som dos passos

O pé que pousa chama o grupo `steps` (`footing.gd`); o cavalo faz o mesmo com os cascos. Quem anda não sabe quem ouve. `scripts/core/steps.gd` pergunta à missão qual é o chão e toca o som naquele ponto. Um chão novo é uma linha em `GROUNDS`. Em Winterfell, os guardas ouvem o mesmo sinal.

## Guardas de Winterfell

`scripts/ai/watcher.gd` guarda o que um guarda pensa dela: suspeita, humor (`calmo`, `atento`, `procura`) e o último lugar. Não conhece cena, mapa nem missão, então serve para outros castelos. `winter_house.gd` diz o que ele vê e ouve e o leva até lá; `winter.gd` decide o que é suspeito em cada momento da história e mostra na tela. A suspeita não vai para o save; o posto para onde ele deve voltar, sim.

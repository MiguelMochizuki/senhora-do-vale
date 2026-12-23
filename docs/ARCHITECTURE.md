# Arquitetura

Como o código está dividido e o que cada parte faz.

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

Referências entre scripts usam o caminho completo (`res://scripts/...`). As regras de código estão em [CONTRIBUTING.md](../CONTRIBUTING.md).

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

## Fluxo

Os modelos de assets/ são importados pelo Godot e carregados com `load(...).instantiate()`. As instâncias dividem malhas e materiais: quem muda uma cor duplica o material antes. As opções de importação ficam em project.godot (`importer_defaults`), sem compressão, porque o corpo é medido a partir dos vértices. As pastas build/ e refs/ têm `.gdignore` para ficarem fora da importação.

main.tscn abre scripts/core/main.gd, que guarda a partida e a missão aberta. A cada quadro ele chama `mission.step`; depois `mission.rest`, se há uma página aberta, ou `mission.drive` e `mission.hud`. vale.gd cria arquitetura, iluminação e colisões. actor.gd anima modelos locais. panel.gd recompõe as ações com botões e Callables.

duel.gd percorre o grafo de data/dialogues/tordo.json, cujas falas vêm de data/dialogues/livro.json pelos identificadores do livro de diálogos (cena-NNN, como 1.2-004; a abertura de cada cena é cena-000). open(state, nó) e choose(state, índice, segundos) devolvem uma batida com falas, opções e se a conversa terminou. Os medidores ficam em state.duel; efeitos "set" e "add" mudam o estado do mundo. eyrie.gd mostra uma fala por página, com plano e contraplano, e entrega a fala escolhida com o gesto do tom. Textos de leitura (diário, livros, lembranças) ficam em data/items/textos.json, e onde achá-los no Ninho em data/items/eyrie_items.json. tools/book.py e tools/texts.py regeneram os dois JSON a partir dos PDFs em docs/, usando as fontes do PDF para separar falas, narração, opções e notas. world_state.gd centraliza valores iniciais, partida e gravação v1 em arquivo temporário com renomeação. Configurações ficam em prefs.cfg. O eixo norte é −Z.

direction.gd coordena o sonho e os retratos em plano e contraplano. O retorno à exploração interrompe os movimentos de câmera. A saída usa um Tween paralelo e o ambiente volta ao dia sem reconstruir o céu. sound.gd gera um ciclo de vento e notas localmente, exceto em headless. O painel usa fonte de sistema com alternativas e recorta a folha do menu com AtlasTexture. Veja LIKENESS.md para os módulos exportados pelo Blender.

scripts/characters/ink.gd adapta materiais locais ao shader shaders/illustration.gdshader. Os nomes Cape, Robe e Eleonora selecionam deformações específicas de capa, saia e cabelo. scripts/characters/actor.gd controla juntas modulares, expressões e transições de movimento. A velocidade vem do deslocamento real do CharacterBody3D. scripts/missions/eyrie/vale.gd combina o GLB visual com as colisões existentes. O mundo permanece no formato de save v1.

## Física de tecido e cabelo (scripts/characters/physics/)

Todo personagem herda o mesmo comportamento. `actor.gd` guarda uma `BodyShape` e uma lista `soft_bodies`, e a cada quadro, depois da pose, chama `shape.update` e depois `update` de cada corpo macio, na ordem em que entraram: primeiro a capa, depois o cabelo.

- `soft_body.gd`: classe base. Partículas em grade presas a uma linha de âncoras. Tem inércia em espaço de mundo (Verlet), gravidade, arrasto do ar, ligações de distância e restrições da subclasse no fim de cada iteração. O cálculo é feito no espaço do torso.
- `body_shape.gd`: aquilo com que os corpos macios colidem.
  - Personagem com roupa: casco radial medido em Robe, Doublet e Cuirass (2 cm por 32 setores), mais um casco externo que inclui o Mantle.
  - Personagem sem roupa: cápsula de tronco.
  - Todos: cápsulas de braços e pernas na pose atual, esfera da cabeça, pescoço e o ar relativo.
- `cape.gd`: capa dos `*_cloth.glb` (ossos Train e Anchor de tools/cloth.py). Cada partícula leva como sondas os vértices mais internos que ela move, e cada sonda precisa ficar fora do casco no ponto em que está. Assim as pregas, e não só a partícula, não atravessam o corpo.
- `hair.gd`: cabelo longo.
  - Origem das cadeias: os ossos Hair de `portrait_<penteado>.glb` (tools/portrait.py), ou os nós de mechas de cabeças primitivas (Mya, Criada).
  - Restrições: puxão para o penteado, cabeça e pescoço, casco externo, membros, e o lado de fora da capa.

- `hanging_sleeve.gd`: manga aberta pendurada no cotovelo (peças SleeveHang). É rígida, mas o peso aponta sempre para o chão; atrasa quando ela anda, desvia da saia e encurta quando ela se senta.

`cloth.gd` cuida só do traje: carrega o GLB, controla as molas da barra da saia e gira as calotas do manto e os cantos da capa junto com os braços.

## Norte e persistência

main.gd tira o Ninho da árvore enquanto outra missão está aberta e o devolve no menu. O controlador scripts/missions/winterfell/winter.gd reutiliza a movimentação, a câmera e os atores. scripts/missions/winterfell/winter_story.gd lê data/dialogues/winter.json. O primeiro campo de cada sequência é o prefixo do livro. Números selecionam falas, objetos abrem escolhas e strings aplicam efeitos. Os textos vêm de livro.json e textos.json.

O save v1 aceita a chave opcional winter. O controlador salva ao terminar cenas e publica theon_nome, olhos_bolton, saida_winterfell, theon_final, roose e custo_roose ao encerrar. O gerenciador scripts/persistence/library.gd usa arquivos numéricos e lixeira por renomeação, além do legado vale1.json. A transição para Winterfell cria uma ramificação independente.

## Castelo Negro e guarda-roupa

scripts/missions/castle_black/castle.gd conduz a Missão 5, castle_story.gd lê o grafo e castle_land.gd constrói o lugar. Nas conversas sentadas, a câmera gira e abre até todos os rostos caberem ao lado do painel (FREE).

scripts/characters/wardrobe.gd guarda as roupas (DRESSES) e os penteados (HAIRS). scripts/ui/dressing.gd é a página com o espelho. actor.gd aplica a escolha em wear(). O save v1 ganha as chaves opcionais vestido e penteado.

Em scripts/characters/physics/hair.gd, hangs() separa trança, rabo e véu do cabelo largo. Os primeiros ficam além da profundidade da capa na mesma altura, o que vale para qualquer dobra. O cabelo largo usa o ponto mais próximo da capa.

## Teclas e botões

`scripts/core/controls.gd` é o único lugar que conhece teclas. O resto do jogo pergunta por uma ação e escreve as dicas com o nome dela entre chaves.

```gdscript
if Controls.held("run"):
	speed = RUN
label.text = Controls.text("{interact}   •   Sair")
```

Uma ação nova é uma linha em `ACTIONS`: nome na página, tecla, botão e onde vale. Duas ações só podem dividir uma tecla se nunca valem ao mesmo tempo, como interagir e golpear. As escolhas ficam em `prefs.cfg`, separadas das partidas.

## Som dos passos

O pé que pousa chama o grupo `steps` (`footing.gd`); o cavalo faz o mesmo com os cascos. Quem anda não sabe quem ouve. `scripts/core/steps.gd` pergunta à missão qual é o chão e toca o som naquele ponto. Um chão novo é uma linha em `GROUNDS`. Em Winterfell, os guardas ouvem o mesmo sinal.

## Guardas de Winterfell

`scripts/ai/watcher.gd` guarda o que um guarda pensa dela: suspeita, humor (`calmo`, `atento`, `procura`) e o último lugar. Não conhece cena, mapa nem missão, então serve para outros castelos. `winter_house.gd` diz o que ele vê e ouve e o leva até lá; `winter.gd` decide o que é suspeito em cada momento da história e mostra na tela. A suspeita não vai para o save; o posto para onde ele deve voltar, sim.

## Onde ela pode agir

Cada missão responde `marks()`: rótulo, lugar, alcance e altura do círculo. `nearby()`, em `mission.gd`, tira dali o que está ao alcance, e `scripts/ui/markers.gd` desenha tudo. Um lugar novo é uma linha em `marks()`; a missão não sabe como o círculo é.

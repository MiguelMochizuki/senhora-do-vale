# Arquitetura

Como o código está dividido e o que cada parte faz.

## Pastas

`scripts/` é dividido por assunto, como sugere a [documentação do Godot](https://docs.godotengine.org/en/stable/tutorials/best_practices/project_organization.html): o que é usado junto fica junto.

| Pasta | Conteúdo |
|---|---|
| `core/` | `main.gd` (fluxo, câmera, Missão 1) e som |
| `persistence/` | estado do mundo, gravação e lista de partidas |
| `characters/` | ator, roupa, gestos, passos, cavalo, lobo |
| `characters/physics/` | capa, cabelo, mangas e aquilo com que colidem |
| `combat/` | luta de lâmina |
| `dialogue/` | duelo de conversa e câmera das conversas |
| `ai/` | rotinas do Ninho e de Winterfell |
| `ui/` | página de texto, HUD e guarda-roupa |
| `missions/<missão>/` | controlador, cenário e grafo de cada missão |

Referências entre scripts usam o caminho completo (`res://scripts/...`). As regras de código estão em [CONTRIBUTING.md](../CONTRIBUTING.md).

## Fluxo

Os modelos de assets/ são importados pelo Godot e carregados com `load(...).instantiate()`. As instâncias dividem malhas e materiais: quem muda uma cor duplica o material antes. As opções de importação ficam em project.godot (`importer_defaults`), sem compressão, porque o corpo é medido a partir dos vértices. As pastas build/ e refs/ têm `.gdignore` para ficarem fora da importação.

main.tscn monta o cenário, a personagem e a interface. scripts/core/main.gd coordena o fluxo e interrompe movimento quando o painel está aberto. vale.gd cria arquitetura, iluminação e colisões. actor.gd anima modelos locais. panel.gd recompõe as ações com botões e Callables.

duel.gd percorre o grafo de data/dialogues/tordo.json, cujas falas vêm de data/dialogues/livro.json pelos identificadores do livro de diálogos (cena-NNN, como 1.2-004; a abertura de cada cena é cena-000). open(state, nó) e choose(state, índice, segundos) devolvem uma batida com falas, opções e se a conversa terminou. Os medidores ficam em state.duel; efeitos "set" e "add" mudam o estado do mundo. main.gd mostra uma fala por página, com plano e contraplano, e entrega a fala escolhida com o gesto do tom. Textos de leitura (diário, livros, lembranças) ficam em data/items/textos.json, e onde achá-los no Ninho em data/items/eyrie_items.json. tools/book.py e tools/texts.py regeneram os dois JSON a partir dos PDFs em docs/, usando as fontes do PDF para separar falas, narração, opções e notas. world_state.gd centraliza valores iniciais, partida e gravação v1 em arquivo temporário com renomeação. Configurações ficam em prefs.cfg. O eixo norte é −Z.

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

scripts/core/main.gd tira o Vale da árvore durante a Missão 3 e o reinsere no menu. O controlador scripts/missions/winterfell/winter.gd reutiliza a movimentação, a câmera e os atores. scripts/missions/winterfell/winter_story.gd lê data/dialogues/winter.json. O primeiro campo de cada sequência é o prefixo do livro. Números selecionam falas, objetos abrem escolhas e strings aplicam efeitos. Os textos vêm de livro.json e textos.json.

O save v1 aceita a chave opcional winter. O controlador salva ao terminar cenas e publica theon_nome, olhos_bolton, saida_winterfell, theon_final, roose e custo_roose ao encerrar. O gerenciador scripts/persistence/library.gd usa arquivos numéricos e lixeira por renomeação, além do legado vale1.json. A transição para Winterfell cria uma ramificação independente.

## Castelo Negro e guarda-roupa

scripts/missions/castle_black/castle.gd conduz a Missão 5, castle_story.gd lê o grafo e castle_land.gd constrói o lugar. Nas conversas sentadas, a câmera gira e abre até todos os rostos caberem ao lado do painel (FREE).

scripts/characters/wardrobe.gd guarda as roupas (DRESSES) e os penteados (HAIRS). scripts/ui/dressing.gd é a página com o espelho. actor.gd aplica a escolha em wear(). O save v1 ganha as chaves opcionais vestido e penteado.

Em scripts/characters/physics/hair.gd, hangs() separa trança, rabo e véu do cabelo largo. Os primeiros ficam além da profundidade da capa na mesma altura, o que vale para qualquer dobra. O cabelo largo usa o ponto mais próximo da capa.

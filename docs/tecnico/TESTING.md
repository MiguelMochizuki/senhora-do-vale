> **Cita cenas das missões. Bebel, melhor não abrir.**

# Testes

Como conferir o jogo e o que cada teste cobre.

- [Tudo de uma vez](#tudo-de-uma-vez)
- [Um teste por vez](#um-teste-por-vez)
- [O que cada teste cobre](#o-que-cada-teste-cobre)
- [Imagens](#imagens)
- [Medidas de desempenho](#medidas-de-desempenho)
- [Código, documentos e livros](#código-documentos-e-livros)
- [Quando algo dá errado](#quando-algo-dá-errado)

## Tudo de uma vez

```bash
bash tests/run_all.sh
```

Leva cerca de cinco minutos no Git Bash. Cada teste tem um perfil próprio, então as partidas de verdade não são tocadas. O relatório de cada parte fica em `build/tests/`. Rode antes de cada commit.

A suíte não abre janela: as [imagens](#imagens) são outra etapa, e toda mudança visual passa por ela.

## Um teste por vez

No PowerShell, na raiz, com o executável de console:

```powershell
$g = "$HOME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe"
$env:APPDATA = "$PWD/build/perfil_de_teste"
& $g --headless --fixed-fps 60 --script tests/road_test.gd -- --viagem=1
```

A segunda linha separa o teste do seu perfil de jogo. Ela vale só para aquele terminal. O que vem depois de `--` são opções do próprio teste.

A taxa fixa (`--fixed-fps`) sincroniza teclas simuladas e física. Use a que a suíte usa: 60 em quase todos, 30 em `motion` e `rig_test`, nenhuma nas medidas de desempenho.

## O que cada teste cobre

### Partida, menus e contrato

| Teste | Confere | Opções |
|---|---|---|
| `acceptance` | a Missão 1 pela interface, página a página, com teclas e cliques simulados: recusa, Royce, baú, despedidas, permissão plena, vigiada e fuga. Olha os limites da tela com letra grande | `--read`, em outro processo, reabre e compara |
| `library_test` | lista de partidas, lixeira, restauração. Apagar para sempre pede confirmação e não toca nas outras | |
| `mission_test` | toda missão do catálogo segue `mission.gd`, recusa save estragado, e o núcleo não cita missão pelo nome | |
| `controls_test` | tabela de teclas, troca, gravação e um controle simulado em todas as telas. Não substitui um controle de verdade | `--shots` |
| `marker_test` | círculos: anel de longe, tecla de perto, o que some e a opção de desligar, em cada missão | `--shots` |
| `steps_test` | som de cada chão, ritmo do pé e dos cascos, chão de todos os lugares. Com janela, mede o volume | `--wav` grava `build/passos.wav` |

### Missões

| Teste | Confere | Opções |
|---|---|---|
| `duel_test` | os 25.062 caminhos da conversa da Missão 1: nenhum ponto sem opção, todo fim é plena, vigiada ou recusa, e a trava de romance barra menores, Mindinho e Ramsay | |
| `game_test` | a Missão 1 jogada com o teclado e gravada | `--read`, em seguida, compara; `--shots` |
| `routine_test` | 900 s da rotina do Ninho: ninguém preso, paradas visitadas, portão ora vigiado, ora livre | |
| `road_test` | todas as escolhas da Estrada em 16 combinações de escolta, estandarte e fuga, e três viagens com o teclado | `--viagem=1` a `3` |
| `night_test` | as 31 noites por qualquer caminho, o relógio, o preço do cansaço, o capítulo que só abre depois de dormir e os sonhos | |
| `aside_test` | os sinais da estalagem, a carroça (vencida, perdida, deixada e reaberta) e o minimapa | `--shots` |
| `winter_test` | o grafo de Winterfell contra o livro e cada saída. Põe a personagem no lugar e injeta níveis de Nome | `--shots` |
| `winter_flow` | Winterfell do começo ao fim, sem injetar valores | `--read` |
| `winter_walk` | quem segue Eleonora não atravessa paredes | |
| `winter_routine` | as rondas do castelo em tempo acelerado | |
| `memory_test` | os quatro desafios de lembrança, vencidos e perdidos | |
| `guard_test` | em quantos segundos a sentinela denuncia, de perto, de longe, em pé e agachada; audição, procura e volta ao posto | `--shots` |
| `wall_test` | as escolhas da Missão 4 em 54 estados iniciais e quatro viagens com o teclado, reabrindo em cada parada | `--viagem=0` só o grafo; `1` a `4` uma viagem |
| `castle_test` | a Missão 5; veja abaixo | |
| `melee_test` | a luta: parada perde, quem apara vence, a derrota oferece nova luta, ninguém atravessa a estalagem nem tapa a câmera, e os alvos mudam | `--style=cuidadosa` ou `afobada` joga dez lutas; `--shots` |

O grafo da Missão 5 leva minutos num processo só, por isso é dividido:

| Opção | O que faz |
|---|---|
| `--partida=0` a `9` | percorre uma das dez chegadas possíveis e guarda o que viu |
| `--soma` | depois das dez, cobra todas as falas e todos os desfechos |
| `--viagem=0` | o mesmo grafo, num processo só |
| `--viagem=1` a `5` | joga uma noite com o teclado, gravando e reabrindo em cada lugar |
| `--viagem=6` | fala com todos no pátio em 15 situações |
| `--viagem=7` | rotas e travas do romance |

Os estados iniciais das Missões 4 e 5 são montados pelos testes, não vêm de uma partida jogada desde o Vale.

### Aparência e movimento

| Teste | Confere | Opções |
|---|---|---|
| `stage_test` | gestos e rostos citados nos dados existem, todos mostram os mesmos sentimentos, a cena devolve cada um ao lugar, um painel de cada vez | |
| `presence_test` | quem fala está em cena, visível, perto dela e com o próprio rosto; só ficam sem corpo as vozes que a história pede | `--parte=vale`, `estrada`, `norte`, `muro` ou `castelo` |
| `wardrobe_test` | toda roupa e todo penteado abrem, e a escolha é gravada | |
| `face_test` | os sentimentos das falas e as expressões | |
| `face_room_test` | o ateliê usado como uma pessoa usaria | `--read` reabre em outro processo |
| `clip_test` | milímetros de roupa e cabelo dentro do corpo; o limite é 12 | `--look=roupa+penteado`, `--role=X`, `--pose=X`, `--hide=A,B`, `--list`, `--nocape`, `--shots` |
| `motion` | marcha, corrida, salto e pouso sem trancos | `--frames` |
| `rig_test` | sola que não desliza mais de 2 mm e os quatro gestos por tom | `--frames` grava 360 quadros em `build/rig/` |

`clip_test` não está na suíte. Rode as combinações em paralelo, cada uma com o seu APPDATA. Com `--pose`, o excesso perde a referência da posição parada. `--nocape` desliga a colisão do cabelo com a capa, para provar que a medida pega cruzamentos.

## Imagens

Precisam de janela e gravam em `build/`. Olhe todas: já houve defeito visível com os testes verdes.

```powershell
& $g --resolution 864x486 --script tests/castle_shots.gd
& $g --script tests/look_shots.gd -- banquete+alta corte+rede
```

| Script | Mostra | Arquivos |
|---|---|---|
| `road_shots`, `wall_shots`, `castle_shots` | cada parada das Missões 2, 4 e 5 | `estrada_*`, `muro_*`, `castelo_*` |
| `menu_shots` | menu, páginas e a passagem até o rosto | `menu_*` |
| `gesture_shots` | cada gesto, nela e em Mindinho | `gesto_*` |
| `mood_shots` | as emoções de Eleonora numa folha só | `emocoes.png` |
| `scene_shots` | a cena do tabuleiro; aceita rubricas, como `-- 1.2-012` | `cena_*` |
| `room_shots` | salas de Winterfell e memória de textura | `sala_*` |
| `look_shots` | roupa e penteado de todos os lados; `--andando` | `look_*` |
| `dressing_shots` | a página do guarda-roupa | `guarda_*` |
| `face_shots` | o rosto em cada expressão | `rosto_*` |
| `face_sweep` | os extremos de cada controle do ateliê e quantos pontos do rosto ele muda | `controles_*` |
| `game_test -- --shots` | menu, sonho, duelo, escolta e fuga | `menu`, `dream`, `duel`… |

`tools/face_room.gd -- folha` fotografa todas as expressões em `build/expressoes.png`, sem guardar nada. Para um filme do movimento, rode `motion` com `--frames` e depois `tools/preview.py` no Blender: sai `build/Vale.mp4`.

## Medidas de desempenho

```powershell
& $g --headless --fixed-fps 60 --script tests/bench.gd
& $g --resolution 1280x720 --disable-vsync --script tests/frame_test.gd
& $g --resolution 1280x720 --disable-vsync --script tests/wall_shots.gd -- --fps
```

`bench` mede o processador sem desenhar. `frame_test` mede 150 quadros por câmera, depois de 35 de aquecimento. Meça com a máquina livre: outros testes em paralelo derrubam os números.

## Código, documentos e livros

```powershell
python -X utf8 tools/format_code.py --check
python -X utf8 tools/check_docs.py
```

O primeiro confere espaços e linhas em branco; sem `--check`, corrige. O segundo confere cabeçalhos, descrições, links entre documentos e se todo documento está no [índice](../README.md).

Todo PDF recebido vira Markdown, e daí em diante só o Markdown vale:

```powershell
python -X utf8 tools/pdf2md.py ENTRADA.pdf docs/PASTA/SAIDA.md "aviso opcional no topo"
```

As falas e os textos do jogo saem dos dois livros em `docs/historia/`. Depois de mudar um deles, regenere e confira:

```powershell
python -X utf8 tools/book.py
python -X utf8 tools/texts.py
python -X utf8 -m unittest tests/book_test.py tests/version_test.py
```

`tools/likeness.py` mede a semelhança do rosto com a folha: veja [LIKENESS](../arte/LIKENESS.md).

## Quando algo dá errado

| Sintoma | Causa provável |
|---|---|
| `Parse Error` em um script novo | rode uma vez `--headless --import`, que também cria o `.uid` |
| Um modelo mudou e o jogo mostra o antigo | o mesmo `--headless --import` |
| `game_test` falha só com outros testes ao lado | ele é sensível a máquina ocupada; a suíte o roda sozinho |
| `rig_test` perde a sincronia | faltou `--fixed-fps 30` |
| Aviso de duas texturas ao fechar `winter_test -- --shots` | conhecido, sem crescimento durante a partida |

## O que só uma pessoa confere

Dificuldade, sons, um controle de verdade e Linux num computador de verdade. A lista está em [KNOWN_ISSUES](../projeto/KNOWN_ISSUES.md).

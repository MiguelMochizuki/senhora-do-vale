# Testes

Como conferir o jogo e o que cada teste cobre.

## Tudo de uma vez

A suíte inteira, com cada teste em um perfil próprio, leva de cinco a oito minutos no Git Bash:

```bash
bash tests/run_all.sh
```

Os comandos abaixo rodam cada parte em separado. As imagens não entram na suíte: olhe também as de `*_shots.gd`.

## Executáveis

`bash tools/export.sh` gera os dois em build/windows e build/linux, em cerca de 30 segundos. Precisa dos modelos de exportação oficiais da mesma versão do Godot, na pasta `export_templates` do perfil dele.

O executável final ignora `--script`: teste-o pela tela, fora da pasta do projeto e com APPDATA isolado. Para uma foto do menu sem mexer na tela, use `--write-movie pasta/q.png --fixed-fps 10 --quit-after 20`.

## Pacote exportado

O pacote não precisa dos modelos de exportação e mostra se algum arquivo ficou de fora. Abra-o a partir de uma pasta vazia, com APPDATA isolado.

```bash
"$GODOT" --headless --export-pack Windows build/windows/teste.pck
"$GODOT" --main-pack caminho/completo/teste.pck
```

## Um teste por vez

No PowerShell, na raiz, use o executável de console.

```powershell
$g = "$HOME/Downloads/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe"
& $g --headless --quit-after 3
& $g --headless --script tests/duel_test.gd
& $g --headless --fixed-fps 60 --script tests/game_test.gd
& $g --headless --script tests/game_test.gd -- --read
```

A última execução compara a partida gravada pela anterior com o estado esperado. Os testes usam test-vale.json separado do slot real. Para imagens locais, crie build/ e rode `& $g --resolution 800x450 --fixed-fps 60 --script tests/game_test.gd -- --shots`. O modo gráfico encurta as caminhadas depois do primeiro encontro. A integração chama os métodos de conversa diretamente.

Verificação manual pendente de ponta a ponta com os botões reais. Tente Verdade, procure Royce, assuma a responsabilidade e volte com Dever. Confirme Lothor nos portões mesmo escolhendo Mya. Em outra partida, use Luto doce e leve Mya sem Lothor. Teste também a saída após recusa sem procurar Royce.

## Aceite pelo menu

Execute na sequência, com a mesma variável $g acima.

```powershell
& $g --headless --fixed-fps 60 --script tests/acceptance.gd
& $g --headless --fixed-fps 60 --script tests/acceptance.gd -- --read
```

O primeiro processo usa o slot isolado acceptance-vale.json. O segundo compara o estado, obtém apoio e conclui três rotas. O teste simula teclas e pressionar e soltar o botão esquerdo no centro dos controles. Verifica os limites da tela com fonte 24 nas páginas percorridas. O teste gráfico separado gera menu, dream, walk, duel, hero, royce, escort e escape em build/.

## Movimento e prévia local

Com $g definido acima, use 30 fps fixos para sincronizar a sequência de entradas com a física. O teste cobre marcha, corrida, salto, pouso, repouso e gesto da mão esquerda. A opção gráfica substitui os 360 quadros locais da prévia. A última linha os codifica sem áudio.

```powershell
& $g --headless --fixed-fps 30 --script tests/motion.gd
& $g --resolution 1280x720 --fixed-fps 30 --script tests/motion.gd -- --frames
& "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe" --background --factory-startup --python-exit-code 1 --python tools/preview.py
```

Confira build/Vale.mp4. O teste de integração também verifica que uma fuga depois de uma partida com escolta não mostra os antigos acompanhantes.

## Rig, apoio dos pés e gestos por tom

Use 30 fps fixos. Sem taxa fixa, os temporizadores do duelo avançam em tempo real e o teste perde a sincronia com os quadros.

```powershell
& $g --headless --fixed-fps 30 --script tests/rig_test.gd
& $g --resolution 1280x720 --fixed-fps 30 --script tests/rig_test.gd -- --frames
```

Confere 12 ossos nos membros, tecido com pesos em Eleonora, Mindinho e Royce, deslizamento e altura da sola abaixo de 2 mm em marcha, passo rápido e corrida, quatro gestos distintos e pulsos à frente do corpete e da gola da capa. A opção gráfica grava 360 quadros em build/rig/. Quadros 117, 183, 249 e 315 mostram firme, doce, frio e irônico.

## Rotinas do Ninho

```powershell
& $g --headless --script tests/routine_test.gd
```

Simula 900 s em passos de 0,1 s. Confere que ninguém fica preso por 3 s, que nenhum trajeto passa de 60 s, que cada parada recebe pelo menos três visitas e que o portão passa mais de 120 s vigiado e mais de 120 s livre. Confere também a percepção local (vê à frente, não vê às costas nem através da parede) e que esperar a troca da guarda termina antes de 240 s. O teste espera um caminho real antes de simular, porque a região entra no mapa uma sincronização depois do próprio mapa.

## Contrato das missões

mission_test.gd confere que toda missão do catálogo segue mission.gd, que cada história recusa dados estragados do save e que main.gd, a gravação e a lista de partidas não citam nenhuma missão pelo nome.

```powershell
& $g --headless --script tests/mission_test.gd
```

## Livro de diálogos na Missão 1

duel_test.gd percorre todos os caminhos do grafo da Missão 1 (25.062 caminhos com estados repetidos podados) e confere: toda fala referenciada existe no livro; nenhum ponto sem opção; todo caminho termina em plena, vigiada ou recusa; Verdade leva a Exposição a 100; Ameaça só com o corredor; as leituras de Mindinho disparam; cada alavanca leva à permissão plena; a fuga leva Mya ou não; as cenas laterais e as despedidas terminam; a trava de romance barra menores, Mindinho e Ramsay. acceptance.gd joga pela interface, página a página, os caminhos de recusa, Royce, baú, segunda subida, despedidas com Harry, permissão plena com contraproposta, vigiada e fuga com Mya. game_test.gd confere que toda página de texto de leitura cabe na tela com o texto grande.

Para regenerar os dados a partir dos PDFs:

```powershell
python -I tools/book.py docs/a_senhora_do_vale_dialogos.pdf data/dialogues/livro.json
python -I tools/texts.py docs/a_senhora_do_vale_textos.pdf data/items/textos.json
```

## Colisão de roupa e cabelo

Rode `Godot --path . -s tests/clip_test.gd --fixed-fps 60 --resolution 900x900 -- --shots`. O teste precisa de janela.
- Ele mede os membros dentro dos corpetes, a roupa contra a capa e o cabelo contra a capa. O limite é 12 mm.
- As capturas ficam em build/clip e devem ser olhadas, não só os números.
- Flags:
  - `--role=X` e `--pose=X` restringem o teste a um papel ou a uma pose. Com `--pose`, o excesso perde a referência da parada.
  - `--hide=A,B` esconde malhas.
  - `--list` lista as malhas visíveis.
  - `--nocape` desliga a colisão do cabelo com a capa, para provar que a medida pega cruzamentos.

## Partidas, Winterfell e desempenho (22/12/2026)

Use o executável de console em $g conforme acima. Rode os comandos em sequência e mantenha os testes separados do perfil de jogo. Os testes funcionais usam arquivos próprios.

```powershell
& $g --headless --script tests/library_test.gd
& $g --headless --script tests/memory_test.gd
& $g --headless --fixed-fps 60 --script tests/winter_test.gd
& $g --headless --fixed-fps 60 --script tests/winter_walk.gd
& $g --headless --fixed-fps 60 --script tests/bench.gd
& $g --resolution 1280x720 --disable-vsync --script tests/frame_test.gd
& $g --resolution 864x486 --fixed-fps 60 --script tests/winter_test.gd -- --shots
```

winter_test usa botões, reposiciona a personagem entre áreas e injeta níveis de Nome para testar limites. Os 281 IDs e 54 opções são uma contagem do grafo, não uma exploração exaustiva de caminhos. A vitória do arco é injetada na integração. memory_test testa os quatro desafios separadamente. winter_walk usa movimento real com teclado e força a etapa de saída para verificar o seguidor. bench mede o tempo de CPU sem renderização. frame_test mede 150 quadros depois de 35 de aquecimento em cada câmera. Sem --fixed-fps na medição gráfica.

## Winterfell contínuo e A Estrada (22/12/2026)

```powershell
& $g --headless --fixed-fps 60 --script tests/winter_flow.gd
& $g --headless --fixed-fps 60 --script tests/winter_routine.gd
& $g --headless --fixed-fps 60 --script tests/road_test.gd
& $g --resolution 1280x720 --disable-vsync --script tests/road_shots.gd
```

winter_flow joga Winterfell do começo ao fim sem injetar valores. winter_routine testa as rondas. road_test percorre todas as escolhas de cada parada em 16 combinações de escolta, estandarte e fuga, e depois joga três viagens. Entre as paradas ele reposiciona Eleonora perto de quem fala e da saída; a perseguição é jogada com o teclado. road_shots precisa de janela, grava build/estrada_*.png e mede o FPS com a escolta parada. Os testes de Winterfell pulam a Estrada com game.leave_road().

## Interiores e combate (22/12/2026)

```powershell
& $g --headless --fixed-fps 60 --script tests/melee_test.gd
& $g --headless --fixed-fps 60 --script tests/melee_test.gd -- --style=cuidadosa
& $g --headless --fixed-fps 60 --script tests/melee_test.gd -- --style=afobada
& $g --resolution 864x486 --script tests/melee_test.gd -- --shots
& $g --resolution 864x486 --script tests/room_shots.gd
& $g --headless --fixed-fps 60 --script tests/road_test.gd -- --viagem=1
```

melee_test joga com o teclado: parada perde, quem apara vence, a derrota oferece nova luta, as emboscadas aparecem onde devem. --style joga dez lutas em um só estilo e imprime vitórias e vida restante. --shots grava build/luta_*.png. room_shots grava build/sala_*.png e mede a memória de textura em entradas repetidas. road_test aceita --viagem=1, 2 ou 3; sem o argumento roda o grafo e as três viagens, que agora incluem as lutas.

Os testes podem rodar em paralelo desde que cada um tenha seu próprio APPDATA. game_test deve rodar sozinho.

## Rumo à Muralha (22/12/2026)

```powershell
& $g --headless --fixed-fps 60 --script tests/wall_test.gd
& $g --headless --fixed-fps 60 --script tests/wall_test.gd -- --viagem=0
& $g --resolution 864x486 --script tests/wall_shots.gd
& $g --resolution 1280x720 --disable-vsync --script tests/wall_shots.gd -- --fps
```

wall_test percorre as escolhas em 54 estados iniciais (três desfechos de Theon, seis valores de Nome, três saídas) e confere que toda fala 4.x do livro é dita. Depois joga quatro viagens com o teclado: pão, riacho, alcançada com luta, e sozinha. Salva e reabre em cada parada. --viagem=0 roda só o grafo; de 1 a 4, uma viagem. Os estados iniciais são montados pelo teste, não vêm de uma partida jogada desde o Vale. wall_shots grava build/muro_*.png; com --fps, mede cada lugar. Meça o FPS com a máquina livre: outros testes em paralelo derrubam os números.

library_test também confere que apagar para sempre pede confirmação, só age na lixeira e não toca nas outras partidas.

## Castelo Negro (22/12/2026)

```powershell
& $g --headless --fixed-fps 60 --script tests/castle_test.gd
& $g --headless --fixed-fps 60 --script tests/castle_test.gd -- --viagem=0
& $g --resolution 864x486 --script tests/castle_shots.gd
& $g --resolution 1280x720 --disable-vsync --script tests/castle_shots.gd -- --fps
```

castle_test percorre o grafo (`--viagem=0`) e joga cinco noites (`--viagem=1` a `5`). O grafo sozinho leva cerca de um minuto com a máquina livre e quase três com a suíte inteira rodando junto. castle_shots grava 23 imagens em build/castelo_*.png.

## Aparência de Eleonora (22/12/2026)

```powershell
& $g --headless --fixed-fps 60 --script tests/wardrobe_test.gd
& $g --headless --fixed-fps 60 --script tests/clip_test.gd -- --look=viagem+sela
& $g --script tests/look_shots.gd -- banquete+alta corte+rede
& $g --script tests/look_shots.gd -- --andando banquete+alta corte+rede
& $g --script tests/face_shots.gd -- costume+vale
& $g --script tests/dressing_shots.gd
```

- wardrobe_test veste as combinações, salva e reabre.
- face_room_test usa o ateliê como uma pessoa, em dois processos: controles, estilos, arrasto, partida nova, gravação e reabertura. face_sweep, com janela, mede quantos pontos do rosto cada controle muda e fotografa os extremos em build/controles_1.png e seguintes.
- tools/likeness.py mede a semelhança com a folha (LIKENESS.md).
- face_test confere os sentimentos das falas e as expressões. `tools/face_room.gd -- folha` fotografa todas em build/expressoes.png, sem guardar nada.
- clip_test aceita `--look=roupa+penteado` e, sem `--shots`, roda sem janela. Rode as combinações em paralelo, cada uma com seu APPDATA. O cabelo largo é medido contra o ponto mais próximo da capa. Trança, rabo e véu são medidos pela profundidade da capa na mesma altura.
- As outras gravam imagens em build/ (look_*, guarda_*). Olhe as imagens: a medida já errou para os dois lados.

## PDF para Markdown

```powershell
python -X utf8 tools/pdf2md.py ENTRADA.pdf docs/SAIDA.md "aviso opcional no topo"
```

Todo PDF recebido passa por aqui. Os dois livros em PDF continuam em docs/ porque tools/book.py e tools/texts.py leem deles as falas do jogo.

## Código e documentação

```powershell
python -X utf8 tools/format_code.py --check
python -X utf8 tools/check_docs.py
```

O primeiro confere espaços e linhas em branco; sem `--check`, corrige. O segundo confere cabeçalhos, descrições e títulos.

## Controles

controls_test confere a tabela de teclas, a troca, a gravação e a página de controles. Um controle simulado anda, escolhe, abre o guarda-roupa e o ateliê e resolve as quatro lembranças. Com `--shots` e janela, as imagens vão para build/controles_*.png. Não substitui um teste com um controle de verdade.

## Passos

steps_test confere os sons de cada chão, o ritmo ao andar, correr, pular e parar, os cascos e o chão de todos os lugares. Com `--wav`, grava build/passos.wav com todos os chãos em sequência, para ouvir. Com janela, mede o volume que sai da caixa de som.

## Guardas

guard_test mede em quantos segundos a sentinela denuncia Eleonora de perto, de longe, em pé e agachada. Confere também a audição, a procura, a volta ao posto, um lugar inalcançável e que Roose não sai do lugar. Com `--shots` e janela, as imagens vão para build/guardas_*.png.

## Círculos

marker_test confere o anel de longe, a tecla de perto, o que some atrás da câmera e sob uma página, a opção de desligar e um lugar em cada missão. Com `--shots` e janela, as imagens vão para build/circulo_*.png.

## Missão 5 em partes

O grafo inteiro leva minutos num processo só. `--partida=0` a `--partida=9` percorrem uma chegada cada, e `--soma`, depois das dez, cobra todas as falas e todos os desfechos. `--viagem=6` fala com todos no pátio em 15 situações, com e sem cena por vir. A suíte faz tudo isso sozinha.

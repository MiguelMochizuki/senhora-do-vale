# Personagens e modelos

Como os rostos, cabelos e roupas são feitos e refeitos no Blender.

## Referência

A referência de Eleonora é assets/concept/eleonora.png. As escolhas iniciais para os campos em aberto foram pele oliva clara, olhos verde-acinzentados, sobrancelhas marcadas e cabelo castanho-escuro. A modelagem estilizada interpreta essa folha. Não há fotos pessoais nem reprodução de atores. A única comparação de rostos é a dela com a própria folha desenhada, a pedido de Miguel: veja Semelhança com a folha.

## Refazer os modelos

Só é preciso para mudar um modelo. Os GLB em assets/characters são substituídos.

```powershell
$b = "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe"
& $b --background --factory-startup --python-exit-code 1 --python tools/hands.py
```

| Script | O que gera |
|---|---|
| `portrait.py` | Mindinho e Royce; com `--style`, a cabeça e um penteado de Eleonora |
| `north_faces.py` | rostos do elenco do Norte |
| `lords.py` | os trajes do conselho |
| `cloth.py` | os ossos desses trajes; rode depois do anterior |
| `limbs.py`, `hands.py` | braços, pernas e mãos de todos |
| `eyrie.py`, `winter.py` | o salão do Ninho e o pátio de Winterfell |

Os penteados e vestidos de Eleonora têm um atalho, no Git Bash:

```bash
bash tools/blender.sh hair vale rede
bash tools/blender.sh dress costume corte luto
```

Testado no Blender 5.3.1. A API use_nodes emite aviso de descontinuação para o Blender 6. A cabeça usa como origem a cabeça do ator, o vestido usa o tronco e Cape tem pivô próprio.

## Rosto, penteados e vestidos (22/12/2026)

Direção de beleza: Bebel. Sem VRoid. A folha dela está em [ELEONORA_LOOKS](ELEONORA_LOOKS.md) e as referências de figurino em [ELEONORA_REFERENCIAS](ELEONORA_REFERENCIAS.md). Uma roupa por vez, e a próxima só depois do sim dela.

- tools/portrait.py esculpe a cabeça e faz os fios e o rig do cabelo. shaders/face.gdshader pinta olhos, sobrancelhas, nariz e boca, e move a pele.
- scripts/characters/face.gd guarda as expressões (POSES), cada uma feita de movimentos separados que se misturam. O pedido da Bebel está em [ELEONORA_ROSTO](ELEONORA_ROSTO.md). Os movimentos equivalem às Shape Keys do pedido, mas ficam no shader, não no Blender.
- O globo do olho é uma esfera calculada em shaders/face.gdshader, atrás da abertura das pálpebras: a íris fica sob a córnea e gira com a cabeça.
- scripts/ui/face_room.gd é o ateliê do rosto, dentro do jogo. Formas, limites, estilos e cores estão em scripts/characters/features.gd.
- data/characters/rosto.json é o rosto oficial, aprovado em 22/12/2026, com que toda partida nova começa. Não o mude sem pedir. `atelie.cmd` abre o ateliê fora do jogo e muda esse arquivo. O rosto que a Bebel esculpiu antes está no histórico do Git, no commit "guarda o rosto esculpido pela Bebel".
- As mechas são folhas achatadas, com fios finos e pontas desfiadas desenhados em shaders/hair.gdshader.
- tools/hairstyles.py faz os treze penteados: `portrait.py -- --style sela`. O nome da malha decide o movimento: Waves e Tail soltam aos poucos a partir da raiz, Tie vai inteira com a trança. Uma fita chamada Tail fica presa à cabeça.
- curtain(), em hairstyles.py, traz as mechas da frente para junto da testa e das têmporas.
- A pele de Eleonora usa a opção soft de illustration.gdshader: a luz passa aos poucos, sem faixa dura.
- tools/wardrobe.py costura as oito roupas da folha, a camisola e cinco vestidos novos: `realeza`, `vinho`, `lua`, `esmeralda` e `aurora`. O id `costume` é o azul da casa.
- O aspecto de pano vem de duas partes. `weave()`, em tools/cloth.py, grava em cada vértice os metros de tecido e quanta luz entra na dobra. shaders/illustration.gdshader usa isso para a trama, o amassado, a sombra das pregas e os pontos do bordado.
- O nome do material escolhe o tecido: Veludo clareia na beirada, Seda brilha, Brocado ganha um desenho de flores no próprio tom, Tule deixa passar a luz, Ouro e Prata viram fio de metal.
- tools/hands.py modela a mão. Palma e dedos têm materiais separados, para a luva sem dedos.
- Em tools/hairstyles.py, `combed()` mede a superfície do cabelo já penteado e `hugged()` deita uma trança sobre ela. Use os dois para qualquer enfeite novo: com altura fixa, a trança flutua no alto da cabeça.
- shaders/hair.gdshader dá o brilho e depende das tangentes exportadas. shaders/sheer.gdshader faz o tule e o blush.

## Semelhança do cabelo com a folha

tools/hair_likeness.py faz com o cabelo o que a seção seguinte faz com o rosto. Rosto, roupa e fundo são apagados, e três redes de imagens gerais comparam só o cabelo.

| Rede | Parâmetros | Origem e licença |
|---|---|---|
| DINOv2 base | 86,6 milhões | `Xenova/dinov2-base`, Apache 2.0 |
| CLIP ViT-B/32, parte visual | 87,8 milhões | `Xenova/clip-vit-base-patch32`, MIT |
| ResNet50 v2 | 25,6 milhões | ONNX Model Zoo, `resnet50-v2-7.onnx`, Apache 2.0 |

Os arquivos ficam em build/modelos, como dinov2.onnx, clip.onnx e resnet50.onnx, fora do Git e do jogo. Contra o cabelo neutro, os outros desenhos da mesma folha fazem 90,1% e 96,2%: esse é o teto prático. O penteado "Meio preso em ondas" foi de 71,7% para 85,0%. Como no rosto, o número ajuda a escolher e a imagem decide.

## Semelhança com a folha

tools/likeness.py compara o rosto do jogo com o rosto neutro de assets/concept/eleonora_expressoes.png. Só entram desenhos de gente que não existe, e tudo roda neste computador. O início do arquivo traz o comando com `uv`.

| Rede | Parâmetros | Origem e licença |
|---|---|---|
| ArcFace ResNet100 | 65,2 milhões | ONNX Model Zoo, `arcfaceresnet100-8.onnx`, Apache 2.0 |
| SFace | 9,7 milhões | OpenCV Zoo, `face_recognition_sface_2021dec.onnx`, Apache 2.0 |
| dlib ResNet | 5,6 milhões | pacote `face_recognition_models` 0.3.0 |

Os dois `.onnx` ficam em build/modelos, como arcface.onnx e sface.onnx, fora do Git e do jogo. A soma SHA-256 é conferida ao abrir. O resultado é a média dos cossenos, ponderada pelos parâmetros.

O teto prático vem da própria folha: contra o rosto neutro, as outras expressões da mesma mulher desenhada fazem de 65,6% a 86,3%. Por isso 99,5% não é uma meta possível entre um desenho e um modelo 3D. O rosto oficial mede 61,5% (ArcFace 58,5%, SFace 61,7%, dlib 94,9%). Uma versão chegou a 65,9%, com mandíbula quadrada e olhar felino, e foi recusada na imagem. O número serve para escolher entre duas versões, e a imagem decide: uma busca que só olhe o número deforma o nariz.

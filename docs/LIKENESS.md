# Personagens e modelos

Como os rostos, cabelos e roupas são feitos e refeitos no Blender.

## Referência

A referência de Eleonora é assets/concept/eleonora.png. As escolhas iniciais para os campos em aberto foram pele oliva clara, olhos verde-acinzentados, sobrancelhas marcadas e cabelo castanho-escuro. A modelagem estilizada interpreta essa folha. Não há referência biométrica, fotos pessoais, reprodução de atores ou teste de similaridade.

## Refazer os modelos

Só é preciso para mudar um modelo. Os GLB em assets/characters são substituídos.

```powershell
$b = "C:/Program Files/Blender Foundation/Blender 5.3/blender.exe"
& $b --background --factory-startup --python-exit-code 1 --python tools/costume.py
```

| Script | O que gera |
|---|---|
| `portrait.py` | Mindinho e Royce; com `--style`, a cabeça e um penteado de Eleonora |
| `north_faces.py` | rostos do elenco do Norte |
| `costume.py`, `lords.py` | o vestido azul e os trajes do conselho |
| `cloth.py` | os ossos desses trajes; rode depois dos dois acima |
| `limbs.py` | braços e pernas de todos |
| `eyrie.py`, `winter.py` | o salão do Ninho e o pátio de Winterfell |

Os penteados e vestidos de Eleonora têm um atalho, no Git Bash:

```bash
bash tools/blender.sh hair vale rede
bash tools/blender.sh dress corte luto
```

Testado no Blender 5.3.1. A API use_nodes emite aviso de descontinuação para o Blender 6. A cabeça usa como origem a cabeça do ator, o vestido usa o tronco e Cape tem pivô próprio.

## Rosto, penteados e vestidos (22/12/2026)

Direção de beleza: Bebel. Sem VRoid. A folha dela está em ELEONORA_LOOKS.md e as referências de figurino em ELEONORA_REFERENCIAS.md. Uma roupa por vez, e a próxima só depois do sim dela.

- tools/portrait.py esculpe a cabeça e faz os fios e o rig do cabelo. shaders/face.gdshader pinta olhos, sobrancelhas, nariz e boca, e move a pele.
- scripts/characters/face.gd guarda as expressões (POSES), cada uma feita de movimentos separados que se misturam. O pedido da Bebel está em ELEONORA_ROSTO.md. Os movimentos equivalem às Shape Keys do pedido, mas ficam no shader, não no Blender.
- `atelie.cmd` abre o ateliê do rosto (tools/face_room.gd), com controles ao vivo. O resultado fica em data/characters/rosto.json, que o jogo lê. É da Bebel: não apague nem edite sem falar com ela.
- As mechas são folhas achatadas, com fios finos e pontas desfiadas desenhados em shaders/hair.gdshader.
- tools/hairstyles.py faz os doze penteados: `portrait.py -- --style sela`. O nome da malha decide o movimento: Waves e Tail soltam aos poucos a partir da raiz, Tie vai inteira com a trança. Uma fita chamada Tail fica presa à cabeça.
- curtain(), em hairstyles.py, traz as mechas da frente para junto da testa e das têmporas.
- A pele de Eleonora usa a opção soft de illustration.gdshader: a luz passa aos poucos, sem faixa dura.
- tools/wardrobe.py costura as oito roupas da folha e a camisola.
- Em tools/hairstyles.py, `combed()` mede a superfície do cabelo já penteado e `hugged()` deita uma trança sobre ela. Use os dois para qualquer enfeite novo: com altura fixa, a trança flutua no alto da cabeça.
- shaders/hair.gdshader dá o brilho e depende das tangentes exportadas. shaders/sheer.gdshader faz o tule e o blush.

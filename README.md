# Senhora do Vale

![O guarda-roupa do jogo: Eleonora gira diante do espelho e troca de vestido e de penteado](docs/arte/guarda_roupa.gif)

Jogo 3D de ação e intriga em português brasileiro, feito em Godot. São cinco missões, que formam o Ato I.

É um presente para a minha noiva, Bebel, que contribuiu com a história e os designs de roupas e penteados. Eu cuidei da parte técnica: mecânicas, física, performance e processo de desenvolvimento.

Projeto de fã, sem fins comerciais, ambientado no universo de *As Crônicas de Gelo e Fogo*.

## Como abrir

**Só jogar.** Baixe o pacote do seu sistema na página de releases, extraia e abra o instalador que vem dentro. Ele instala só para você e nunca mexe nas partidas.

| Sistema | Instalador |
|---|---|
| Windows | `Instalar.cmd` |
| Linux e macOS | `bash install.sh` |

**Mexer no projeto.** O preparo baixa o Godot oficial para `.godot-engine/`, confere a soma e importa os recursos.

| Sistema | Preparo |
|---|---|
| Windows | `powershell -ExecutionPolicy Bypass -File tools\setup\setup.ps1`, depois `Jogar.cmd` |
| Linux e macOS | `bash tools/setup/setup.sh`, que mostra no fim como abrir |

Para gerar os executáveis e lançar uma versão, veja [EXPORTING](docs/tecnico/EXPORTING.md).

## Controles

| Ação | Teclado e mouse | Controle (Xbox) |
|---|---|---|
| Andar | W A S D | alavanca esquerda |
| Girar a câmera | mouse | alavanca direita |
| Aproximar a câmera | roda | |
| Correr ou galopar | Shift | L3 |
| Interagir | E | X |
| Pular | Espaço | A |
| Passo leve | Ctrl | LB |
| Montar e desmontar | F | Y |
| Mapa | M | View |
| Diário | J ou Tab | direcional para cima |
| Golpe | clique ou E | RT |
| Guarda | botão direito ou Q | LT |
| Esquiva | Espaço | B |
| Pausa | Esc | Menu |

Em Configurações, Controles, cada ação pode receber outra tecla. Os menus aceitam mouse, setas e Enter. Um círculo aparece sobre o que dá para usar; em Configurações ele pode ser desligado.

Em Configurações dá também para mudar som, tela cheia, tamanho do texto, sensibilidade e suavização.

## Partidas

Cada novo jogo tem seu próprio arquivo quando você salva. Continuar abre a partida válida mais recente. Use Carregar partida para consultar detalhes, duplicar, carregar, mover para a lixeira ou restaurar. Na lixeira, Apagar para sempre remove uma partida e Esvaziar lixeira remove todas, depois de confirmar. Os arquivos estão em `user://partidas/`. O arquivo original `user://vale1.json` continua disponível. A saída do Vale é salva automaticamente.

## Guarda-roupa

Em qualquer missão, abra a pausa com Esc e escolha Guarda-roupa. São catorze roupas e treze penteados, que combinam livremente. Arraste a imagem para girar Eleonora e use a roda ou Ver de perto para aproximar. Vestir guarda a escolha na partida.

## Organização do projeto

```
senhora-do-vale/
├── assets/
│   ├── characters/      modelos gerados no Blender (.glb)
│   ├── concept/         folha original de Eleonora
│   └── environments/    Ninho da Águia e Winterfell
├── data/
│   ├── characters/      rotinas dos moradores
│   ├── dialogues/       falas do livro e o grafo de cada missão
│   └── items/           textos de leitura e onde achá-los
├── docs/
│   ├── projeto/         requisitos, próximos passos e limitações
│   ├── arte/            aparência e modelos
│   ├── tecnico/         arquitetura, testes e executáveis
│   └── historia/        roteiro, livros e regras do jogo
├── scripts/
│   ├── core/            fluxo do jogo, câmera e som
│   ├── persistence/     estado do mundo e partidas
│   ├── characters/      corpo, roupa, gestos e física de tecido e cabelo
│   ├── combat/          luta de lâmina
│   ├── dialogue/        duelo de conversa
│   ├── ai/              rotinas de guardas e moradores
│   ├── ui/              páginas e guarda-roupa
│   └── missions/        uma pasta por missão
├── shaders/             traço ilustrado, cabelo e tule
├── tests/               testes automáticos e capturas de imagem
├── tools/               geradores de modelos e de dados
├── main.tscn
└── project.godot
```

## Ferramentas

- **Godot 4.8**, com GDScript tipado, no modo de vídeo Compatibility.
- **Blender 5.3**, só para refazer os modelos de `assets/`, pelos scripts de `tools/`.
- **Python 3**, para levar os livros de `docs/historia/` até `data/` e para as conferências. Só `tools/pdf2md.py`, que converte PDF recebido, precisa de pypdf.

## Documentos

O índice completo está em [docs/README.md](docs/README.md).

| Pasta | Conteúdo |
|---|---|
| `docs/projeto/` | [requisitos](docs/projeto/REQUISITOS.md), [próximos passos](docs/projeto/ROADMAP.md) e limitações |
| `docs/arte/` | rosto, roupas, penteados e modelos |
| `docs/tecnico/` | [arquitetura](docs/tecnico/ARCHITECTURE.md), [testes](docs/tecnico/TESTING.md) e executáveis |
| `docs/historia/` | **conta a história inteira. Bebel, não abra** |

O padrão de código e de documentos está em [CONTRIBUTING.md](CONTRIBUTING.md).

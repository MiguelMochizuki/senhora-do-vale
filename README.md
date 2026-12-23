# A Senhora do Vale

Jogo privado em português brasileiro. No Windows deste computador, abra Jogar.cmd ou importe project.godot no Godot 4.8 e pressione F5. No Linux com Godot instalado, execute `godot --headless --import` na primeira vez e depois `godot --path .`. O projeto roda a partir dos fontes. Para gerar os executáveis privados, rode `bash tools/export.sh`.

## O Tordo

Escolha Novo jogo e avance pelo sonho. Siga o tapete para o norte. Aproxime-se de uma pessoa ou lugar e pressione E. A Porta da Lua fica a leste e Royce a oeste. Os portões ficam atrás do ponto inicial, ao sul.

WASD move, Shift corre, Espaço pula, mouse gira, roda aproxima. M abre o mapa textual, J e Tab mostram o diário. Esc durante a exploração permite salvar, carregar e mudar opções. Os menus aceitam mouse, setas e Enter; Esc volta.

As teclas deste texto são as originais. Em Configurações, Controles, cada ação pode receber outra. O jogo também aceita controle de videogame: a alavanca esquerda anda, a direita gira a câmera, X interage, A pula e escolhe, B esquiva e volta. As dicas na tela acompanham o que estiver em uso.

## Partidas

Cada novo jogo tem seu próprio arquivo quando você salva. Continuar abre a partida válida mais recente. Use Carregar partida para consultar detalhes, duplicar, carregar, mover para a lixeira ou restaurar. Na lixeira, Apagar para sempre remove uma partida e Esvaziar lixeira remove todas, depois de confirmar. Os arquivos estão em `user://partidas/`. O arquivo original `user://vale1.json` continua disponível. A saída do Vale é salva automaticamente.

## A Estrada

Ao terminar O Tordo, escolha Seguir viagem. O jogo cria outra partida e preserva o desfecho do Vale. F monta e desmonta, Shift galopa, E fala com quem espera em cada parada. Depois da conversa, siga até o fim da estrada e aperte E. As paradas mudam com a escolta e o estandarte.

Em algumas paradas há luta. Clique ou E golpeia, botão direito ou Q levanta a guarda, Espaço esquiva. Levantar a guarda quando a lâmina do adversário brilha apara o golpe e abre a defesa dele.

## Guarda-roupa

Em qualquer missão, abra a pausa com Esc e escolha Guarda-roupa. São catorze roupas e treze penteados, que combinam livremente. Arraste a imagem para girar Eleonora e use a roda ou Ver de perto para aproximar. Vestir guarda a escolha na partida.

## Winterfell

Winterfell começa quando a Estrada termina, na mesma partida.

Procure o salão ao norte. M mostra as áreas e J abre o diário. E abre ações perto de um local. Ctrl permite andar devagar. Observe a ronda, espere que a sentinela vire e procure lembranças no canil, na cozinha e no bosque. As conversas concluídas geram salvamentos automáticos. Duplique uma partida antes de experimentar outra rota. No desfecho, escolha Seguir para o norte.

## Rumo à Muralha

A Missão 4 continua na mesma partida. Se Theon veio, fuja das tochas a pé. Shift corre, mas cansa Theon; ande para ele recuperar o fôlego e aperte E para levantá-lo se cair. Se alcançarem vocês, há luta. Depois, siga pela estrada e aperte E para sentar e conversar. A missão termina na Vila Toupeira.

## Castelo Negro

A Missão 5 fecha o Ato I. Converse no pátio e na torre. Depois a noite é livre: M diz onde cada pessoa está, e a fogueira encerra a noite. Visite quem quiser antes de se sentar.

## Organização do projeto

```
SenhoraDoVale/
├── assets/
│   ├── characters/      modelos gerados no Blender (.glb)
│   ├── concept/         folha original de Eleonora
│   └── environments/    Ninho da Águia e Winterfell
├── data/
│   ├── characters/      rotinas dos moradores
│   ├── dialogues/       falas do livro e o grafo de cada missão
│   └── items/           textos de leitura e onde achá-los
├── docs/                requisitos, arquitetura, testes e história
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
- **Python 3 com pypdf**, só para transformar os livros em PDF em `data/` e em Markdown.

O padrão de código e de comentários está em [CONTRIBUTING.md](CONTRIBUTING.md).

## Documentos

| Documento | Conteúdo |
|---|---|
| [REQUISITOS](docs/REQUISITOS.md) | o que o jogo precisa fazer e o estado de cada item |
| [ROADMAP](docs/ROADMAP.md) e [PROGRESS](docs/PROGRESS.md) | o que vem a seguir e o que já foi feito |
| [KNOWN_ISSUES](docs/KNOWN_ISSUES.md) | limitações conhecidas |
| [TESTING](docs/TESTING.md) | como testar |
| [ARCHITECTURE](docs/ARCHITECTURE.md) | como o código está dividido |
| [REFERENCIAS_GODOT](docs/REFERENCIAS_GODOT.md) | o que aprendemos com outros jogos em Godot |
| [GAME_DESIGN](docs/GAME_DESIGN.md) | regras e números de cada sistema (contém a história) |
| [ART_DIRECTION](docs/ART_DIRECTION.md) e [LIKENESS](docs/LIKENESS.md) | visual e modelos no Blender |
| [ELEONORA_LOOKS](docs/ELEONORA_LOOKS.md), [ELEONORA_REFERENCIAS](docs/ELEONORA_REFERENCIAS.md) e [ELEONORA_ROSTO](docs/ELEONORA_ROSTO.md) | roupas, penteados, referências e rosto, da Bebel |
| [ASSET_LICENSES](docs/ASSET_LICENSES.md) | origem dos recursos |
| [HISTORIA](docs/HISTORIA.md), [REQUISITOS_NARRATIVA](docs/REQUISITOS_NARRATIVA.md), [DIALOGOS](docs/DIALOGOS.md) e [TEXTOS](docs/TEXTOS.md) | **contam a história inteira. Bebel, não abra** |

Blender é opcional para jogar. Em Configurações dá para mudar som, tela cheia, tamanho do texto, sensibilidade e suavização.

# Referências em Godot

O que cinco projetos abertos em Godot fazem, comparado com o nosso jogo. Leitura de 22/12/2026. O código deles foi só lido, nunca executado, e nada foi copiado para cá.

## Os projetos

Estão em `C:\Users\Miguel\git\godot-referencias`, só com a versão atual, sem histórico.

| Projeto | O que é | Por que interessa | Licença |
|---|---|---|---|
| [tps-demo](https://github.com/godotengine/tps-demo) | Demonstração oficial em terceira pessoa | Opções gráficas, carregamento, oclusão | Código aberto no estilo MIT; arte CC-BY 3.0 |
| [Third-person controller](https://github.com/gdquest-demos/godot-4-3d-third-person-controller) | Controle de personagem do GDQuest | Cenas e scripts pequenos | Código MIT; arte CC-BY-NC-SA 4.0 |
| [Cogito](https://codeberg.org/Phazorknight/Cogito) | Base de simulação imersiva | Componentes, troca de cena, gravação | MIT |
| [Thrive](https://github.com/Revolutionary-Games/Thrive) | Jogo completo em C#, em desenvolvimento desde 2013 | Predefinições gráficas, medição, testes | GPL no código |
| [Skelerealms](https://github.com/SlashScreen/skelerealms) | Estrutura para RPG de mundo aberto, parada desde 2024 | Percepção de guardas; a nossa já faz o mesmo | MIT |

Da Thrive aproveitamos ideias, nunca código: a GPL obrigaria o nosso a seguir a mesma licença.

## Onde estamos

Medido na RTX 3050 de notebook, com o executável de desenvolvimento do Godot, que é mais lento que o jogo exportado. Os números variam de uma execução para outra.

| Medida | Resultado |
|---|---|
| Física de Eleonora com capa e cabelo solto | era 6,7 a 9,2 ms por passo; agora 2,8 a 3,8 ms |
| Sem capa, cabelo solto (corte) | era 5,0 ms; agora 2,6 ms |
| Trocar de vestido | 116 a 457 ms, com a tela parada |
| Ninho, 1280×720 | era 62 FPS, com p95 de 41 ms; agora 100 FPS, com p95 de 17 ms |
| Winterfell, 1280×720 | era 75 FPS, com p95 de 26 ms; agora 83 a 87 FPS, com p95 de 19 a 21 ms |

A primeira versão deste documento citava 15 a 22 ms por passo. Aquela medida foi feita com downloads em curso e não vale. As de agora comparam a versão antiga e a nova lado a lado.

A 60 quadros por segundo há 16,7 ms para tudo. **O nosso gargalo era o processador, na capa e no cabelo.**

## O que vale aproveitar

Em ordem de ganho.

1. **Acelerar a colisão da capa e do cabelo. Feito.** Vem da nossa medição. Os pontos longe do corpo são descartados cedo, e o laço não chama funções. Em sete trajes, 240 passos cada, o tempo caiu entre 47% e 65%, e a maior diferença de posição foi de 0,014 mm.
2. **Carregar em segundo plano.** O tps-demo e a Cogito pedem a próxima cena com `ResourceLoader.load_threaded_request` e mostram o progresso. Nós carregamos tudo na hora. Serve para a troca de missão e para o guarda-roupa.
3. **Predefinições gráficas.** A Thrive oferece níveis prontos, do muito baixo ao alto, que mudam juntos escala de resolução, sombra e suavização. O tps-demo também expõe a escala de resolução. Nós só ligamos e desligamos a suavização. Ajuda em computador sem placa dedicada.
4. **Oclusão.** O tps-demo usa um oclusor feito à mão no cenário, para não desenhar o que está atrás de parede. Pode servir nos interiores de Winterfell e do Ninho. O ganho aqui não foi medido.
5. **Quadro lento, e não só a média.** O nosso `frame_test` já calcula o p95, mas a documentação cita quase sempre a média. É o p95 que se sente como engasgo.

## O que a jogadora sente

Segunda leitura, sobre controle, som, furtividade e acesso. Os pontos 1 a 5 e a câmera invertida foram feitos em 22/12/2026; o resto, não. Cada ponto foi conferido no nosso código. A ordem é a sugerida.

| # | O que eles fazem | Como estamos | O que ganhamos | Esforço |
|---|---|---|---|---|
| 1 | **Ações em vez de teclas.** tps-demo, GDQuest e Cogito perguntam por "correr", e não por "Shift". A Cogito e a Thrive deixam trocar as teclas | **Feito.** Eram 62 usos de teclas fixas, em 9 arquivos | Remapear teclas (RF2.7), controle de videogame e avisos com a tecla certa | Médio |
| 2 | **Som por superfície.** A Cogito escolhe o som do passo pelo chão. O tps-demo muda o eco conforme a sala | **Passos feitos.** Tudo ainda sai por um canal só, sem eco por sala | Neve, pedra e madeira soam diferentes; volumes separados (RF8.7) | Médio |
| 3 | **Suspeita que se vê crescer.** Na Cogito, um indicador enche antes de o guarda agir, mais devagar de longe | O aviso diz quem está olhando, mas não quanto falta. De longe e de perto, enche igual | A falha parece justa | Pequeno |
| 4 | **Guarda que procura.** Na Cogito e na Skelerealms, ele vai até o último lugar em que a viu, olha em volta e desiste | O guarda segue a rotina como se nada fosse | Winterfell mais viva e tensa | Médio |
| 5 | **Ouvir.** Na Cogito, correr faz barulho, e o barulho atrai | Só a visão conta, mais um círculo curto em volta do guarda | Sentido para o passo leve | Pequeno, junto com o 4 |
| 6 | **Tremor de câmera.** O tps-demo treme conforme a força e para aos poucos | O golpe tem pausa, clarão e recuo, sem tremor | Impacto na luta e no galope. Precisa poder ser desligado | Pequeno |
| 7 | **Apertar ou segurar.** A Cogito tem opção para agachar com um toque. O tps-demo distingue toque de pressão longa | Ctrl e Shift precisam ficar apertados | Conforto em partidas longas | Pequeno, junto com o 1 |
| 8 | **Imagem na partida gravada.** A Thrive guarda uma foto da tela em cada gravação | A lista mostra só texto | Achar a partida certa, com o vestido do momento | Pequeno |
| 9 | **Dica que aparece uma vez.** A Thrive lembra quais dicas já foram vistas e permite desligá-las | Avisos fixos na tela, sempre os mesmos | Menos texto na tela depois de aprender | Pequeno |

Também vale oferecer câmera vertical invertida, que o GDQuest, a Cogito e a Thrive têm e nós não.

**O 1 está feito**, e apertar ou segurar ficou fácil. Os pontos 3, 4 e 5 também, mas mexeram na dificuldade de Winterfell: os números pedem gente jogando.

## Organização

| Aspecto | Eles | Nós |
|---|---|---|
| Pastas por assunto | Todos | Igual |
| Tamanho dos arquivos | tps-demo: maior com 460 linhas. GDQuest: maior com 296 | `main.gd` tinha 942 e agora tem cerca de 310; `castle.gd`, 821 |
| Configurações | tps-demo: um arquivo próprio, com valores iniciais e aplicação num lugar só | Igual, desde a refatoração: `settings.gd` |
| Regras escritas de código | Thrive: guia de estilo, revisão e testes | [CONTRIBUTING](../../CONTRIBUTING.md), [TESTING](TESTING.md) e duas ferramentas de conferência |
| Testes automáticos | Thrive: sim | 36 partes em paralelo, com viagens inteiras jogadas |
| Formatação conferida antes do commit | Thrive: sozinha | Manual |

A separação das configurações já foi feita, e as regras estão em [ARCHITECTURE](ARCHITECTURE.md). Falta rodar `format_code.py` e `check_docs.py` sozinhos antes de cada commit.

## Documentação

| Projeto | Como organiza | O que adotamos em 23/12/2026 |
|---|---|---|
| Thrive | README aponta para `doc/`, com um assunto por arquivo: testes, gravação, exportação. Cada um vai de requisitos a problemas comuns. Regras de código em [CONTRIBUTING](../../CONTRIBUTING.md) | [TESTING](TESTING.md) por assunto, com tabela de problemas; [EXPORTING](EXPORTING.md) à parte |
| Skelerealms | Separa conceitos de guia de uso e abre com um índice | Pastas `projeto`, `arte`, `tecnico` e `historia`, com índice em `docs/README.md` |
| tps-demo | README curto: como rodar, controles, links | README com tabela de controles e sem dicas de missão |
| Cogito | README com recursos e princípios; manual numa wiki pública | Nada: o README e `docs/` bastam para um projeto deste tamanho |

Nenhum guarda diário de trabalho entre os manuais. O nosso fica só em [PROGRESS](../projeto/PROGRESS.md).

## O que não copiar

- **Descobrir o chão pelo material, da Cogito:** o próprio código avisa que é caro. Basta marcar cada piso com o seu tipo.
- **Rotina por hora do dia, da Skelerealms:** as nossas já escolhem o próximo lugar pelo tempo de espera, e as missões não têm relógio que justifique a troca.
- **Gravação da Skelerealms:** formato próprio, com a leitura de listas ainda marcada como pendente. O nosso JSON com versão é mais seguro.
- **Pré-compilação de shaders da Cogito:** cria o material e o descarta sem desenhar nada, então não garante que o shader fique pronto.
- **Iluminação global e escala FSR 2 do tps-demo:** dependem do modo Forward+, e nós usamos o Compatibility.
- **Trocar a nossa estrutura pela da Cogito ou da Skelerealms:** seria refazer o jogo sem ganho para quem joga.

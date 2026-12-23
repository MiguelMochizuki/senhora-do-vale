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
| Física de Eleonora com o azul da casa e o cabelo solto | 15 a 22 ms por passo |
| Só a capa | 7 a 11 ms por passo |
| Só o cabelo, solto | 6 a 11 ms por passo |
| Sem capa e com o cabelo preso (banquete, aurora) | cerca de 0,5 ms por passo |
| Trocar de vestido | 116 a 457 ms, com a tela parada |
| Ninho, 1280×720 | 78 FPS; o quadro lento (p95) leva 26 ms |
| Winterfell, 1280×720 | 82 FPS; o quadro lento (p95) leva 23 ms |

A 60 quadros por segundo há 16,7 ms para tudo. **O nosso gargalo é o processador, na capa e no cabelo**, e não a placa de vídeo.

## O que vale aproveitar

Em ordem de ganho.

1. **Acelerar a colisão da capa e do cabelo.** Vem da nossa medição. Um protótipo da capa descarta cedo os pontos longe do corpo e evita chamadas de função no laço. Em três trajes, 240 passos cada, a capa caiu de 4,1 a 6,8 ms para 1,5 a 2,7 ms, e a maior diferença de posição foi de 0,009 mm. O cabelo deve aceitar o mesmo tratamento, mas isso ainda não foi testado.
2. **Carregar em segundo plano.** O tps-demo e a Cogito pedem a próxima cena com `ResourceLoader.load_threaded_request` e mostram o progresso. Nós carregamos tudo na hora. Serve para a troca de missão e para o guarda-roupa.
3. **Predefinições gráficas.** A Thrive oferece níveis prontos, do muito baixo ao alto, que mudam juntos escala de resolução, sombra e suavização. O tps-demo também expõe a escala de resolução. Nós só ligamos e desligamos a suavização. Ajuda em computador sem placa dedicada.
4. **Oclusão.** O tps-demo usa um oclusor feito à mão no cenário, para não desenhar o que está atrás de parede. Pode servir nos interiores de Winterfell e do Ninho. O ganho aqui não foi medido.
5. **Quadro lento, e não só a média.** O nosso `frame_test` já calcula o p95, mas a documentação cita quase sempre a média. É o p95 que se sente como engasgo.

## Organização

| Aspecto | Eles | Nós |
|---|---|---|
| Pastas por assunto | Todos | Igual |
| Tamanho dos arquivos | tps-demo: maior com 460 linhas. GDQuest: maior com 296 | `main.gd` tem 942; `castle.gd`, 840; `actor.gd`, 809 |
| Configurações | tps-demo: um arquivo próprio, com valores iniciais e aplicação num lugar só | Dentro de `main.gd` |
| Regras escritas de código | Thrive: guia de estilo, revisão e testes | CONTRIBUTING.md, TESTING.md e duas ferramentas de conferência |
| Testes automáticos | Thrive: sim | 36 partes em paralelo, com viagens inteiras jogadas |
| Formatação conferida antes do commit | Thrive: sozinha | Manual |

Duas melhorias saem daqui: tirar as configurações de `main.gd` para um arquivo próprio, junto com as predefinições gráficas, e rodar `format_code.py` e `check_docs.py` sozinhos antes de cada commit.

## O que não copiar

- **Gravação da Skelerealms:** formato próprio, com a leitura de listas ainda marcada como pendente. O nosso JSON com versão é mais seguro.
- **Pré-compilação de shaders da Cogito:** cria o material e o descarta sem desenhar nada, então não garante que o shader fique pronto.
- **Iluminação global e escala FSR 2 do tps-demo:** dependem do modo Forward+, e nós usamos o Compatibility.
- **Trocar a nossa estrutura pela da Cogito ou da Skelerealms:** seria refazer o jogo sem ganho para quem joga.

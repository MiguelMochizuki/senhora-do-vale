# Requisitos do jogo

Registro de tudo o que o jogo precisa fazer, com o estado real em 22/12/2026. Este arquivo não conta a história e pode ser lido pela Bebel. Os requisitos de narrativa, com spoilers, estão em [REQUISITOS_NARRATIVA](../historia/REQUISITOS_NARRATIVA.md).

**Estados**

- **Testado:** implementado, com teste automático passando.
- **Sem teste:** implementado, conferido só em imagem ou uso pontual.
- **Parcial:** funciona, mas falta parte do que foi pedido.
- **Planejado:** ainda não começou.
- **Bloqueado:** depende de algo de fora.

Nenhuma missão foi jogada do começo ao fim por uma pessoa. Dificuldade e ritmo foram medidos só por robôs de teste.

## Requisitos funcionais

### RF1. Partida

| ID | Requisito | Estado |
|---|---|---|
| RF1.1 | Menu com Novo jogo, Continuar, Carregar partida, Configurações, Créditos e Sair | Testado |
| RF1.1a | Menu sobre o Ninho ao vivo, com a câmera indo até o rosto dela em "Novo jogo" | Testado; imagem conferida |
| RF1.1b | Passagens de lugar pelo escuro, com título, e trocas de quadro por fusão | Implementado; imagem conferida |
| RF1.2 | O jogo começa direto na Missão 1 | Testado |
| RF1.3 | Salvar, fechar, reabrir e encontrar o mesmo estado | Testado |
| RF1.4 | Uma partida por arquivo, com duplicar, mover para a lixeira e restaurar | Testado |
| RF1.5 | Apagar de vez pela lixeira, com confirmação | Testado |
| RF1.6 | Saves antigos (v1 e `vale1.json`) continuam abrindo | Testado |
| RF1.7 | Salvamento automático ao fim de cada etapa das missões 2 a 5 | Testado |
| RF1.8 | Cinco missões principais em sequência, com consequências de uma para outra | Testado |
| RF1.9 | Mundo aberto entre as missões | Parcial: áreas jogáveis ligadas por cenas de viagem |
| RF1.9a | Pequenas missões paralelas, de combate e enigma | Parcial: um enigma e um combate na Estrada, testados; falta o pedido, ver [ROADMAP](ROADMAP.md) |
| RF1.9b | Minimapa com paredes, lugares e norte, que pode ser desligado | Testado |
| RF1.9c | Relógio e noites: ela dorme toda noite, o capítulo só abre depois de dormir a partir das 21h, e não dormir pesa na história | Testado; telas conferidas |
| RF1.9d | Sonhos ruins ao dormir | Testado com frases de exemplo; faltam as da Bebel |
| RF1.10 | Falha volta ao último ponto e oferece nova tentativa | Testado |

### RF2. Controle e câmera

| ID | Requisito | Estado |
|---|---|---|
| RF2.1 | WASD anda, mouse gira, Shift corre, Espaço pula, E interage | Testado |
| RF2.2 | Ctrl anda devagar, para passar sem ser notada | Testado |
| RF2.3 | F monta e desmonta; Shift galopa | Testado |
| RF2.4 | J e Tab abrem o diário, M o mapa, Esc a pausa | Testado |
| RF2.5 | Câmera em terceira pessoa com colisão, suavização e zoom | Testado |
| RF2.6 | Câmera de conversa com plano e contraplano, sem o painel cobrir quem fala | Imagem conferida nas cinco missões |
| RF2.7 | Teclas e botões remapeáveis, com aviso quando duas ações trocam de lugar | Testado |
| RF2.7a | Controle de videogame em todo o jogo, com as dicas na tela conforme o aparelho em uso | Testado com controle simulado; falta um controle de verdade |
| RF2.7b | Câmera vertical normal ou invertida | Implementado, sem teste próprio |
| RF2.8 | Inventário separado do diário | Planejado |

### RF3. Conversas

| ID | Requisito | Estado |
|---|---|---|
| RF3.1 | Duelo de conversa guiado por dados, com medidores escondidos | Testado |
| RF3.2 | A resposta depende do conteúdo e do tom; o tom não é mostrado à jogadora | Testado |
| RF3.3 | O outro lado lembra o que foi dito e percebe repetição e contradição | Testado |
| RF3.4 | Opções aparecem conforme o que já aconteceu | Testado |
| RF3.5 | Nenhuma conversa termina sem saída | Testado |
| RF3.6 | Falas vêm do livro de diálogos, pelo identificador | Testado |
| RF3.7 | Expressões e gestos acompanham o tom | Testado |
| RF3.7a | Gestos e movimentos seguem as rubricas do livro, e todos os personagens têm os mesmos sentimentos no rosto | Testado |
| RF3.7b | Cenas com ação no ambiente | Parcial: a mesa do tabuleiro, na Missão 1; caminhadas no Castelo Negro |
| RF3.8 | Dublagem | Planejado |

### RF4. Furtividade e mundo vivo

| ID | Requisito | Estado |
|---|---|---|
| RF4.1 | Moradores e guardas seguem rotinas por navegação | Testado |
| RF4.2 | Guardas só sabem o que viram ou ouviram | Testado |
| RF4.3 | Medidor de vigilância de 0 a 5, que passa de uma missão para outra | Testado |
| RF4.3a | Suspeita de cada guarda à vista, que enche conforme a distância e o comportamento | Testado; números sem partida humana |
| RF4.3b | Guardas ouvem os passos, procuram no último lugar e voltam ao posto | Testado; números sem partida humana |
| RF4.4 | Rotinas também dentro das salas | Planejado |

### RF5. Combate e perseguição

| ID | Requisito | Estado |
|---|---|---|
| RF5.1 | Luta de lâmina: golpe, guarda, aparar e esquiva | Testado |
| RF5.1a | Dano não linear: a proteção rende cada vez menos, para ela e para os inimigos | Testado |
| RF5.1b | Impacto do golpe: pausa curta, clarão, recuo e instante de proteção, para os dois lados | Testado |
| RF5.2 | Escolta e aliados lutam junto | Testado |
| RF5.2a | Inimigos e aliados escolhem e trocam de adversário durante a luta, com temperamento por tipo de inimigo | Testado |
| RF5.3 | Emboscadas na viagem conforme as escolhas | Testado |
| RF5.4 | Perseguição a cavalo e fuga a pé | Testado |
| RF5.5 | Socos, agarrões, arco e luta montada | Planejado |
| RF5.6 | Dificuldade ajustada por gente jogando | Planejado |

### RF6. Romance

| ID | Requisito | Estado |
|---|---|---|
| RF6.1 | Três pretendentes, com afeto que sobe e desce | Testado |
| RF6.2 | A jogadora pode escolher um deles ou ninguém | Testado |
| RF6.3 | Ciúme entre pretendentes | Testado |
| RF6.4 | Trava que impede qualquer romance com menores e com os vilões | Testado |
| RF6.5 | Nenhum casamento imposto | Testado |
| RF6.6 | Números de afeto calibrados por gente jogando | Planejado |

### RF7. Aparência de Eleonora

Referência: [ELEONORA_LOOKS](../arte/ELEONORA_LOOKS.md). Direção de beleza: Bebel.

| ID | Requisito | Estado |
|---|---|---|
| RF7.1 | Rosto de princesa, mais desenhado, feito no Blender e sem VRoid | Aprovado em 22/12/2026 |
| RF7.2 | Cabelo com fios, ondas e brilho | Conferido em imagem; medida em [LIKENESS](../arte/LIKENESS.md) |
| RF7.3 | Blush leve e boca natural | Sem teste: aguarda a opinião da Bebel |
| RF7.4 | Dez vestidos de gala, três roupas de uso (estrada, disfarce e manto antigo) e uma camisola | Três aprovados pela Bebel; seis refeitos em cores sóbrias a pedido dela e o cinza de Winterfell igual, à espera do sim |
| RF7.5 | Oito penteados da folha e mais cinco | Testado |
| RF7.6 | Maquiagem, brincos e luvas próprios de cada roupa | Sem teste |
| RF7.7 | Guarda-roupa na pausa de todas as missões, com combinação livre | Testado |
| RF7.8 | A escolha fica no save | Testado |
| RF7.9 | Roupa e cabelo com física, sem atravessar o corpo | Parcial: ver [KNOWN_ISSUES](KNOWN_ISSUES.md) |
| RF7.10 | Cor dos olhos definida pela Bebel | Implementado e testado: azul-claro acinzentado ([ELEONORA_ROSTO](../arte/ELEONORA_ROSTO.md)) |
| RF7.11 | Ateliê do rosto dentro do jogo, com 80 controles, 40 estilos prontos e arrasto direto no rosto | Testado |
| RF7.12 | Toda partida nova começa no ateliê, com o rosto da folha, antes da história | Testado |
| RF7.13 | O rosto fica guardado em cada partida e pode ser mudado depois | Testado |
| RF7.14 | Rosto inicial próximo da folha de expressões | Aprovado em 22/12/2026; medida em [LIKENESS](../arte/LIKENESS.md) |

### RF8. Diário, textos e som

| ID | Requisito | Estado |
|---|---|---|
| RF8.1 | Diário com o que foi lido e vivido | Testado |
| RF8.2 | Cartas, livros e lembranças para achar e ler | Testado |
| RF8.3 | Mapa | Parcial: em texto |
| RF8.4 | Vento, cães, lâminas e música gerados no computador | Sem teste: ninguém ouviu ainda |
| RF8.4a | Som de passos e de cascos em sete chãos, conforme onde o pé pousa | Instante, lugar e volume testados; ninguém ouviu ainda |
| RF8.5 | Música própria por missão | Planejado |
| RF8.6 | Configurações de som, tela, texto, sensibilidade e suavização | Testado |
| RF8.6a | Círculos sobre o que se pode usar: anel de longe, tecla e nome de perto; dá para desligar | Testado |
| RF8.7 | Volumes separados e opções de legenda | Planejado |

## Requisitos não funcionais

| ID | Requisito | Estado |
|---|---|---|
| RNF1 | Presente privado e sem fins comerciais: nada de publicação, upload ou vídeo público | Atendido |
| RNF2 | Nenhum dado pessoal enviado para fora | Atendido |
| RNF3 | Funciona sem internet e sem serviço pago | Atendido |
| RNF4 | Nada extraído da série: nem imagem, logo, trilha ou fala literal | Atendido |
| RNF5 | Rostos originais, sem foto pessoal nem ator. A única comparação de rosto é com a folha desenhada da própria Eleonora | Atendido |
| RNF6 | Crueldade nunca aparece na tela; romance vai no máximo até um beijo | Atendido |
| RNF7 | Tudo em português do Brasil, com os nomes consagrados aqui | Atendido |
| RNF8 | Godot 4.8 com GDScript tipado; modelos feitos no Blender por script | Atendido |
| RNF9 | Diálogos e missões em JSON, separados do código | Atendido |
| RNF10 | Rodar bem numa RTX 3050 Laptop com 16 GB | Parcial: cerca de 100 FPS no Ninho e 83 a 87 em Winterfell com a câmera parada; falta medir um percurso inteiro |
| RNF11 | Windows 11 | Atendido: executável abre, joga e salva; uma partida inteira jogada nele |
| RNF12a | macOS | Implementado sem teste: gerado no GitHub, nunca aberto num Mac |
| RNF12b | Instaladores para Windows, Linux e macOS | Parcial: Windows e Linux testados; macOS não |
| RNF12 | Linux (Ubuntu) | Parcial: executável abre até o menu no Ubuntu 24.04; falta jogar |
| RNF13 | Executáveis privados para os dois sistemas | Atendido: `bash tools/export.sh` gera os dois, com os avisos de licença |
| RNF14 | Texto legível, com opção de letra maior | Testado |
| RNF15 | Testes não tocam nas partidas de verdade | Atendido |
| RNF16 | Toda mudança visual é conferida em imagem, não só em teste | Atendido |
| RNF17 | Licença de cada material registrada em [ASSET_LICENSES](../arte/ASSET_LICENSES.md) | Atendido |
| RNF18 | Toda documentação em Markdown, com índice em [docs/README.md](../README.md); PDF recebido vira Markdown, que passa a ser a fonte | Testado: links e índice por `check_docs.py`, livros por `book_test.py` |
| RNF19 | Documentos com a história avisam a Bebel no topo | Atendido |
| RNF20 | Código modular: missão e personagem novos entram sem mexer no que já existe | Testado, para as missões, por `mission_test.gd` |

## Como manter

Ao mudar o jogo, atualize o estado aqui na mesma sessão. Só marque **Testado** com teste automático passando. PDF novo entra por `tools/pdf2md.py`.

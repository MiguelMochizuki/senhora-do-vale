> **Cita cenas das missões. Bebel, melhor não abrir.**

# Progresso

Diário de cada sessão de trabalho, da mais antiga para a mais nova. Não é manual: o que vale hoje está nos outros documentos, e o estado atual está em [REQUISITOS](REQUISITOS.md).

## Fase 1, O Tordo (21/12/2026)

Os sete critérios de aceite funcional da primeira entrega passaram no Godot 4.8 stable no Windows. Consulte [TESTING](../tecnico/TESTING.md) para reproduzir.

| Critério | Evidência automatizada |
| --- | --- |
| 1. Abrir e iniciar | Menu, Novo jogo e Levantar |
| 2. Controlar Eleonora | Percurso físico com WASD e interação E |
| 3. Reações à fala e ao tom | Resposta do livro conferida na interface e 25.062 caminhos do grafo |
| 4. Reverter a recusa | Verdade, conversa com Royce, reconsideração e nova audiência |
| 5. Sair por caminhos diferentes | Permissão plena, vigiada e fuga |
| 6. Escolher escolta e partir | Mya com Lothor obrigatório, Mya com homens de Royce e fuga solitária |
| 7. Salvar e reabrir | Salvar na recusa, encerrar o processo e continuar em outro com estado comparado. Carregar o salvamento automático da fuga |

**Implementado e testado.** As verificações acima usam eventos de entrada simulados. Integração, reabertura e duelo sem falhas. Execução gráfica na RTX 3050 Laptop e revisão de capturas em build/ do menu, sonho, salão, três retratos e duas saídas. GLBs gerados no Blender 5.3.1. Corrigidos os materiais do cabelo e o recorte do menu. Execução gráfica final sem aviso de texturas.

**Implementado sem teste manual completo.** Som sintetizado, configurações, atalho Jogar.cmd. Não houve avaliação auditiva nem uma partida humana integral.

**Parcial.** Animação procedural, ambiente compacto, diário, mapa e apresentação da abertura. Veja [KNOWN_ISSUES](KNOWN_ISSUES.md).

**Planejado.** Polimento e rotinas do Vale, seguidos da próxima fase conforme [ROADMAP](ROADMAP.md). Nenhuma missão posterior foi iniciada.

**Bloqueado.** Exportações independentes não foram geradas. O perfil verificado não tinha templates instalados. O projeto roda pelos fontes. A comparação facial foi retirada do projeto.

## Segunda revisão visual da Fase 1 (21/12/2026)

Galeria e figurinos gerados no Blender 5.3.1. As três malhas de retrato foram simplificadas para cerca de 24,5 mil triângulos cada. Revisadas as imagens do Godot com sombras em blocos, bordado nas costas, tapete, relevos e montanhas. Nova animação articulada com inclinação nas curvas, salto, pouso e gestos. A câmera acompanha a altura e a velocidade com suavização.

Validados no Godot 4.8 o movimento a 30 fps fixos, 1.787 sequências do duelo, integração, reabertura e os sete critérios de aceite. Zero falhas. A primeira captura da fuga expôs acompanhantes residuais ao trocar de partida diretamente. Corrigido, testado e confirmado visualmente. Prévia de 360 quadros locais em build/Vale.mp4, 1280 × 720, 30 fps, sem áudio. Avaliação por quadros selecionados. A taxa fixa é de captura e não mede desempenho em tempo real.

## Rig, apoio e gestos por tom (21/12/2026)

Concluída a etapa iniciada na sessão anterior. Membros com esqueleto de 12 ossos gerado por tools/limbs.py, tecidos com pesos por tools/cloth.py, apoio dos pés em scripts/characters/footing.gd e gestos em scripts/characters/gesture.gd.

Corrigidos dois defeitos. O teste calculava a sola com precedência errada e com o eixo do osso invertido, o que indicava 69 mm de folga inexistente. Na marcha, o alcance limitado a 0,30 m fazia o quadril passar do limiar e o pé era reposicionado durante o apoio, com 68 mm de deslizamento. O apoio agora encurta quando o passo excede o alcance. Medido 0,03 mm de deslizamento e 0 mm de folga em 178 amostras.

Os gestos usavam ângulos fixos e as mãos atravessavam o corpete e a gola nos tons doce e frio. Agora usam IK de dois ossos com alvos de pulso à frente do corpo e cotovelo orientado para baixo e para fora. Firme marca a frase com a mão adiante, doce leva a mão espalmada ao coração, frio cruza os antebraços e irônico vira a palma ao lado do quadril. Conferido em quadros renderizados na RTX 3050.

**Implementado e testado.** Integração, reabertura, aceite em dois processos, 1.787 sequências do duelo, movimento a 30 fps e rig_test sem falhas no Godot 4.8. Capturas do jogo regeneradas sem falhas.

## Escolta com tecido e rotinas do Ninho (21/12/2026)

Implementado e testado. Lothor, Mya e os guardas usam os trajes bronze e counsel com tecido de pesos, tingidos por material em scripts/characters/actor.gd. A capa de Eleonora cobre os dois ombros. scripts/ai/household.gd assa a NavigationMesh a partir dos colisores do Vale. scripts/ai/routine.gd move cada morador entre paradas por utilidade (peso vezes tempo desde a última visita), cede passagem a Eleonora e guarda só o que viu. As paradas ficam em data/characters/eyrie_routines.json. Na recusa, os Portões da Lua só deixam fugir com o posto vazio, ou depois de "Esperar a troca da guarda".

Resultados (Godot 4.8): duel_test com 1.787 sequências e 0 falhas, game_test e --read sem falhas, as duas etapas de acceptance OK, motion a 30 fps sem falhas, rig_test a 30 fps sem falhas, routine_test com 0 falhas (portão vigiado 257 s e livre 643 s, espera de 16,3 s) e --quit-after 3 limpo. A captura build/household.png mostra o guarda e a criada andando.

Próximos passos: falas de mundo F.1 do livro de diálogos para guardas e criados, incorporar as cenas 1.1 a 1.11 do livro à Missão 1 e a partida humana integral.

## Livro de diálogos na Missão 1 (21/12/2026)

Implementado e testado. O livro de diálogos e o livro de textos do usuário estão no jogo, com os mesmos identificadores. O usuário aprovou os pontos listados nos PDFs (números, medidores novos, personagens de apoio, filhos do moleiro, Mindinho sem cobiça, D3, D6, D10, D14 e 10 pontos de Nome por lembrança).

- Cenas 1.1 a 1.11 completas: sonho e Robin pela manhã, primeira resposta, duas abordagens com duas escolhas cada, isca, leituras, veredicto com contraproposta, Ameaça, Verdade, "Ele entendeu tudo", alavancas (Royce, baú, Mord nas celas do céu), segunda subida, fuga com Mya e despedidas.
- Falas de mundo F.1 dos guardas e da criada, sem repetir na sessão.
- Diário e livros legíveis no Ninho: caderno azul, baú, papéis soltos, lareira, estante e banco. Diário (J) lista o que foi lido.
- Interface: uma fala por página, plano e contraplano, escolhas longas na base da tela.

Resultados (Godot 4.8): duel_test com 25.062 caminhos e 0 falhas (recusa 11.639, vigiada 11.516, plena 1.907), game_test e --read sem falhas, acceptance nas duas etapas OK, motion e rig_test a 30 fps sem falhas, routine_test sem falhas, --quit-after 3 limpo. Capturas conferidas: sonho, duelo, página de escolha, Royce, Eleonora no gesto, texto de livro.

Próximos passos: partida humana inteira para calibrar números e ritmo; depois a Fase 2, Winterfell (lembranças L1 a L5 e 3.6 já extraídas).

## Física de tecido e cabelo para todo o elenco (21/12/2026)

**Implementado e testado.** A física agora fica em scripts/physics/ e todos os personagens a herdam: uma classe base de corpo macio, com a capa e o cabelo como subclasses, e uma forma de corpo por personagem. Detalhes em [ARCHITECTURE](../tecnico/ARCHITECTURE.md).
- A capa colide pelas próprias pregas: as sondas são os vértices mais internos de cada partícula. As manchas do peitoral de Royce, Lothor e Guarda que apareciam entre as dobras sumiram nas capturas.
- O cabelo esculpido de Eleonora e as mechas de Mya e da Criada simulam contra a cabeça, o pescoço, o corpo com o manto, os membros e o lado de fora da capa.
- tests/clip_test.gd terminou assim:
  - Roupa: pior excesso de 8,7 mm, nenhum par acima de 12 mm.
  - Cabelo contra capa: 0 vértices por dentro.
- Capturas conferidas em build/clip.
- O espaço não escolhe mais opções de diálogo. Ele é a tecla de pular; Enter e o mouse continuam escolhendo.
- Foi corrigido `posmod` em floats no casco, trocado por `fposmod`. Antes o casco tinha um setor só.

**Pendente.**
- Passe de beleza em Eleonora comparado com assets/concept/eleonora.png. Inclui os triângulos pontudos no alto do cabelo.
- Pontos do percurso da Missão 1 listados em [KNOWN_ISSUES](KNOWN_ISSUES.md).

## Eleonora do VRoid, abandonada depois (21/12/2026)

- `tools/gown.py` (Blender): veste o corpo VRoid (`assets/characters/eleanor_arryn_body.vrm`) com o vestido de princesa (painel marfim bordado, gola e punhos), pele mais bronzeada, capa caída por simulação de tecido do Blender (rente ao vestido, com ossos `Anchor_*`/`Train_*`), broche, trança em coroa opcional (malha `HairBraid`) e cabelo alongado por cima da capa. Saída: `assets/characters/eleanor_arryn.glb` e prévias em `build/gown/`.
- `scripts/characters/avatar.gd`: o esqueleto VRM segue o rig de pivôs do ator (retarget de rotações, T-pose como repouso). `actor.gd` usa o modelo para "Eleonora" e esconde as primitivas.
- Testado: boot sem erros; game_test com imagens (Integration failures 0; Eleonora nova em build/walk.png e build/hero.png); motion, rig_test, routine_test com 0 falhas; acceptance passo 1 OK.
- Pendente: física da capa e do cabelo para este modelo (hoje a capa acompanha o peito rigidamente e o cabelo não se mexe); expressões e boca com os blend shapes do rosto; penteados (a usuária não gostou do cabelo atual, quer tranças como opção); clip_test ainda mede o modelo antigo; menos narrativa no começo (memórias iniciais em revisão).

## Eleonora volta ao modelo do Blender (21/12/2026)

- A pedido do usuário, o jogo voltou a usar a Eleonora feita no Blender (`AVATARS` vazio em `scripts/characters/actor.gd`). O modelo VRoid (`eleanor_arryn.glb`, `scripts/characters/avatar.gd`) fica guardado como referência.
- Rosto: mesmos formatos de traços dos outros personagens; só as cores são dela (íris azul `4f7896`, sobrancelhas `6e3826`, boca rosada). Tentativa de rosto "kawaii" (olhos maiores, rubor, rosto afinado) desfeita: o usuário quer o rosto na mesma linha dos outros.
- Testado: game_test sozinho com imagens, Integration failures 0 (uma falha "walk north" apareceu só quando três Godot rodavam em paralelo); acceptance passo 1 OK; rig_test falhas 0. Retrato em build/rosto.png.

## Winterfell jogável, Fase 2 parcial (22/12/2026)

Miguel prioriza o detalhe 3D em Winterfell antes da Estrada e do final. Recomendo manter Godot 4.8. Nenhuma migração iniciada.

- Implementado e testado. Abrir Jogar.cmd, carregar o fim de O Tordo e escolher Seguir para Winterfell. A ponte provisória cria outra partida. A biblioteca permite consultar, duplicar, remover com confirmação e restaurar. Em empate de segundos o slot novo precede vale1.json. O teste compara a cópia à linha selecionada e altera a cópia verificando o original.
- Parcial. Chegada, conversas do livro, ronda com visibilidade, captura, fuga, Nome, quatro lembranças ilustradas, cinco leituras no diário, saídas e estado final de Theon. winter_test cobre rotas com reposicionamento e valores injetados. winter_walk cobre caminhada no pátio e seguidor com etapa de fuga preparada. Falta jogar do começo ao fim sem injeção.
- Integração futura. Conferir corvo_interceptado, resposta_fosso_id e mesa_frey na Fase 3. Preservar theon_nome, olhos_bolton, theon_final, saida_winterfell, roose e custo_roose para a perseguição. Reavaliar os limites de Nome e a vigilância.
- tests/frame_test.gd, RTX 3050 Laptop, 1280×720, sem VSync, 35 quadros de aquecimento e 150 de amostra por câmera. Com MultiMesh, menos cascatas de sombra, atualização espaçada à distância e MSAA desligado por padrão, Ninho de 19,9 a 37,7 FPS e Winterfell de 19,5 a 30,1 FPS. P95 final de 41,84 e 46,34 ms. Os valores iniciais já incluíam ajustes de CPU. Medir novamente em movimento. MSAA opcional nas configurações.
- Validação em APPDATA temporário conforme [TESTING](../tecnico/TESTING.md). Passaram os 25.062 caminhos do duelo, game_test e releitura, acceptance nos dois processos, motion, rig, routine, library, memory, winter e winter_walk. Após os últimos ajustes repeti library, winter e routine. Conferi build/norte.png, roose.png e theon.png. O teste gráfico com --shots registrou duas texturas OpenGL de 349524 bytes ainda alocadas na saída mesmo após queue_free e cinco quadros. Isolar com e sem capturas e verificar ciclos de troca de cena.
- Próxima sessão. Validar uma partida contínua com retomada após reiniciar. Trabalhar interiores, navegação de Theon nas curvas, rotinas de criados e guardas, lembranças em 3D e legibilidade da neve ao sol. Depois ligar a Estrada e avançar para as missões 4 e 5. O Ato I continua aberto.

## Missão 2, A Estrada: primeira versão jogável (22/12/2026)

O fim de O Tordo agora oferece "Seguir viagem". A Estrada termina em Winterfell e leva as consequências para lá. A ponte provisória deixou de existir; saves antigos que já estão em Winterfell continuam abrindo lá.

- **Implementado e testado (tests/road_test.gd).** Oito paradas com falas do livro (2.1 a 2.8), no grafo data/dialogues/road.json lido por scripts/missions/road/road_story.gd. As paradas dependem das escolhas: Gêmeas só com estandarte, Gargalo só disfarçada, corvo só com Lothor, cavaleiros do Vale só na fuga sem permissão. Perseguição a cavalo no desfiladeiro, com captura e nova tentativa. Save e recarga no meio da viagem.
- **Consequências ligadas a Winterfell.** corvo_interceptado, resposta_fosso_id, mesa_frey, olhos_bolton. Perder a compostura nas Gêmeas soma um ponto aos Olhos.
- **Cenário e montaria.** scripts/missions/road/road.gd (controle), scripts/missions/road/road_land.gd (cenários por código), scripts/characters/horse.gd (cavalo por código), `seated` em scripts/characters/actor.gd (pose na sela). F monta e desmonta, Shift galopa.
- **Conferido em imagem.** tests/road_shots.gd grava build/estrada_*.png. A primeira captura mostrou Eleonora sob o cavalo e o relevo invisível com os testes verdes; olhe as imagens sempre.
- **Parcial.** As paradas são áreas curtas ligadas por cartões, não mundo aberto. Cenários ainda são primitivas. Shella, Walder e o cranogmano reusam trajes e feições. Compostura e favor de Walder são gravados, mas o favor ainda não muda nada depois.
- **Textos fora do livro, aprovados por Miguel em 22/12.** Os avisos curtos de captura e de fuga vencida em scripts/missions/road/road.gd (`caught` e `escaped`) e as notas do diário da Estrada (`journal`).
- **Próximos passos.** Fechar o que falta na Fase 2 (KNOWN_ISSUES.md), partida humana inteira e depois Missões 4 e 5 com as falas 4.x, 5.x e R.x do livro.
- **Validação.** Suíte completa de [TESTING](../tecnico/TESTING.md) mais winter_flow, winter_routine e road_test, tudo com 0 falhas em APPDATA isolado. Estrada em 1280×720 com a escolta parada: 63 a 81 FPS por parada. Falta medir em movimento e na perseguição.

## Interiores de Winterfell e combate na Estrada (22/12/2026)

**Winterfell.** Cozinha, canil e quarto das crianças são salas próprias, com porta de entrada e saída (scripts/missions/winterfell/winter_room.gd). O solar recebe as conversas com Roose. A detenção acontece no quarto, com a porta trancada; saves antigos nessa etapa abrem dentro dele. A neve do pátio usa um material mais escuro com ondulação e não estoura mais ao sol. Medido com corrida em curvas fechadas, Theon se afasta no máximo 0,11 m do caminho de Eleonora: não corta curvas.

**Nome, simulado só com as escolhas de diálogo.** Melhores escolhas: 66 sem lembranças, 78 com uma, 100 com três ou mais. Escolhas ao acaso: média 27, 39, 51, 56 e 73 com 0 a 4 lembranças. Sem lembrança ninguém chega a 70. Limites mantidos.

**Combate corpo a corpo.** scripts/combat/melee.gd (regras) e scripts/combat/fighter.gd (tempos e poses). Golpe em sequência de três, guarda, aparo, esquiva e fôlego. Cada acompanhante segura um adversário. Sem sangue: os vencidos caem. Perder oferece nova luta com mais vida e golpes mais anunciados.

| Luta | Quando |
| --- | --- |
| Corvos de Pedra | Montanhas da Lua, conforme a resposta a Shella. Substitui a fuga a cavalo que havia ali |
| Homens quebrados | Ao deixar a Estalagem, com menos de três acompanhantes |
| Desertores | Depois de Fosso Cailin, sempre |

As duas últimas não estão no livro nem em [HISTORIA](../historia/HISTORIA.md). Usam só textos curtos de interface, sem falas. A fuga dos cavaleiros do Vale continua sendo a cavalo.

Dez lutas por estilo, jogadas pelo robô contra os Corvos de Pedra, em grupos de cinco (sozinha e com Lothor):

- cuidadosa  [] vitórias 5/5, sem fim 0, vida média 3.2, 11 s
- cuidadosa  ["Lothor"] vitórias 5/5, sem fim 0, vida média 3.2, 16 s
- afobada    [] vitórias 5/5, sem fim 0, vida média 3.2, 10 s
- afobada    ["Lothor"] vitórias 5/5, sem fim 0, vida média 1.8, 15 s

Suíte completa sem falhas em 22/12, com perfis isolados.

## Missão 4, Rumo à Muralha (22/12/2026)

**Implementado e testado por robô.** Da fuga à Vila Toupeira, com as falas 4.x do livro. Fuga a pé por três planos (correr, riacho, pão), fôlego de Theon, quedas e luta se forem alcançados. Fogueira, conversas na estrada, o segredo dos meninos, a escolha de Theon entre o mar e a Muralha, a linha branca e a taverna. Eleonora segue sozinha se Theon ficou em Winterfell ou partiu.

- Grafo: 5.070 caminhos em 54 estados iniciais, 114 falas, nenhuma fala 4.x sem uso.
- Quatro viagens jogadas com o teclado, salvando e reabrindo em cada parada.
- Correndo com pausas para Theon, o robô escapou com 59 m de vantagem. Correndo sem parar, foi alcançado.
- A captura não limpava a perseguição e travava a luta. O teste encontrou o erro, já corrigido.
- FPS em 1280×720: fuga 62, demais lugares de 58 a 94. Antes de agrupar o cenário, a fuga ficava entre 19 e 29. As medições variam bastante de uma execução para outra.
- As imagens mostraram Theon na frente da câmera, rostos laranja junto ao fogo e conversas fora do quadro. Corrigido e conferido de novo.

**Fora do livro.** Títulos, objetivos, botões, avisos da fuga e notas do diário são textos curtos de interface, ainda não revisados por Miguel.

**Lixeira.** Apagar para sempre e Esvaziar lixeira, com confirmação. Testado em library_test.

**Neve da Estrada.** Material mais escuro com ondulação também na Estrada do Rei e nas Montanhas da Lua. Conferido em imagem.

Suíte completa sem falhas em 22/12, com perfis isolados. Depois do último ajuste de câmera, repetidos wall_test e library_test, também sem falhas.

**Planejado.** Missão 5, Castelo Negro, e os finais do Ato I.

## Castelo Negro, aparência e requisitos (22/12/2026)

**Implementado e testado**
- Missão 5 completa, com noite livre e todos os finais do Ato I. O teste de caminhos percorreu 75.907 caminhos, 15.433 noites e 292 falas, e chegou a 23 desfechos.
- Guarda-roupa em todas as missões, com nove roupas e doze penteados. A escolha fica no save.
- Trança, rabo e véu não afundam mais na capa na corrida. A medida caiu de 400 mm para 8 mm no véu.

**Implementado, conferido em imagem**
- Rosto, cabelo com brilho, boca e blush refeitos a pedido da Bebel. Falta a opinião dela.
- Câmera das conversas sentadas em Castelo Negro: os dois rostos aparecem ao lado do texto.

**Defeitos achados e corrigidos**
- A fita da trança estava presa à cabeça e ficava para trás na corrida.
- clip_test contava a cabeça inteira como cabelo solto e acusava pernas debaixo da saia.

**Documentação**
- [REQUISITOS](REQUISITOS.md) e [REQUISITOS_NARRATIVA](../historia/REQUISITOS_NARRATIVA.md) registram todos os requisitos e o estado de cada um.
- Os três PDFs viraram [DIALOGOS](../historia/DIALOGOS.md), [TEXTOS](../historia/TEXTOS.md) e [ELEONORA_LOOKS](../arte/ELEONORA_LOOKS.md).

**Pendente:** partida humana, revisão dos textos de interface das missões 4 e 5, calibração do afeto e cor dos olhos.

## Aparência, organização e limpeza (22/12/2026)

- **Implementado e testado.** Scripts separados por assunto, com todas as referências em caminho completo. Cabeçalho `##` em todo script e teste, e descrição em toda função pública, pouco óbvia ou longa. Espaços e linhas em branco uniformes. Padrão em [CONTRIBUTING](../../CONTRIBUTING.md), conferido por `tools/format_code.py` e `tools/check_docs.py`.
- **Implementado e testado.** Mangas abertas com queda própria (`hanging_sleeve.gd`). clip_test do vestido de corte: de 5 atravessamentos para 0.
- **Implementado, conferido em imagem, aguarda a opinião da Bebel.** Mechas junto da testa e das têmporas nos penteados soltos, sombra suave na pele, olhos, cílios e boca redesenhados, vestido de corte novo.
- **Implementado e testado.** `tests/run_all.sh` roda a suíte inteira em paralelo, cada teste com perfil próprio.
- **Limpeza.** Saíram os arquivos do VRoid, `avatar.gd`, `gown.py`, `portrait.glb` e o ramo de `portrait.py` que o gerava. O rosto, dois penteados e o vestido de corte foram refeitos numa cópia depois disso: arquivos idênticos.
- **Desempenho.** Medidas e escolha do modo de vídeo em [KNOWN_ISSUES](KNOWN_ISSUES.md).

## Modelos importados, pacote e regras escritas (22/12/2026)

- **Causa do bloqueio.** Um arquivo .blend de rascunho em build/ interrompia a importação do Godot inteira. build/ e refs/ agora ficam fora dela.
- **Implementado e testado.** Modelos e desenho do menu carregados como recursos importados. As 49 imagens de antes e depois foram comparadas: os modelos estão iguais.
- **Implementado e testado.** Pacote exportado de 66 MB, sem testes nem documentos, aberto de uma pasta vazia no menu, no Ninho e em Winterfell.
- **Implementado e testado em parte.** Executáveis de Windows (163 MB) e Linux (136 MB) por `tools/export.sh`. No Windows: menu, abertura, conversa, caminhada e gravação feitas à mão. No Ubuntu 24.04: abre até o menu.
- **Documentação.** [GAME_DESIGN](../historia/GAME_DESIGN.md) passou a ter as regras e os números de todos os sistemas, não só do duelo com Mindinho.
- **Fim de linha.** Todos os arquivos de texto em LF, inclusive Jogar.cmd.
- **Implementado e testado.** Combate com dano não linear e impacto de golpe iguais para Eleonora e para os inimigos. Falta sentir o ritmo jogando.
- **Corrigido.** A vida de um inimigo podia ficar negativa e o indicador da luta acusava erro.

## Tranças, rede e pescoço (22/12/2026)

- **Conferido em imagem, aguarda a opinião da Bebel.** As tranças da rede de prata e da trança de sela deitam sobre a superfície real do cabelo, medida por raios, em vez de flutuar 3 cm acima do crânio.
- **Conferido em imagem, aguarda a opinião da Bebel.** Rede em losangos, com pontos de pérola nos cruzamentos, presa entre as quatro tranças e o broche. Fio de prata trançado nas quatro.
- **Conferido em imagem.** Pescoço mais fino e com curva até o ombro, nas oito roupas de wardrobe.py e no vestido azul.
- **Corrigido.** O coque e a trança de ninguém tinham um vão aberto na risca. A trança de ninguém perdeu a risca torta de lado que a folha pede: hoje é penteada para trás.

## Rosto, expressões e cabelo de Eleonora (22/12/2026, noite)

- Rosto pintado sobre a cabeça esculpida, mais oval, e quatorze expressões conforme a folha da Bebel.
- Ateliê do rosto (`atelie.cmd`), com controles ao vivo, desfazer e gravação automática.
- Os doze penteados refeitos com mechas achatadas. A Bebel pausou o cabelo para cuidar do rosto primeiro.
- Conferido: face_test, wardrobe_test, rig_test e duel_test sem falhas; dez combinações medidas, só com os cruzamentos já conhecidos.
- Falta: suíte inteira, novos executáveis e o sim da Bebel para o rosto.

## Ateliê no jogo e rosto da folha (22/12/2026, noite)

- **Implementado e testado.** O ateliê do rosto faz parte do jogo: abre ao criar uma partida e pelo guarda-roupa. Cada partida guarda o seu rosto.
- **Implementado e testado.** 80 controles, cinco regiões com oito estilos prontos, cores com amostras e arrasto direto no rosto, conforme o que The Sims 4 oferece.
- **Implementado, conferido em imagem.** Olho com globo de verdade, íris sob a córnea e pálpebras com espessura. Antes era pintado sobre a pele.
- **Implementado, conferido em imagem.** Rosto cheio, bochechas redondas e traços suaves, contra o aspecto macilento.
- **Rosto inicial aprovado em 22/12/2026.** Rosto e penteado refeitos pela folha de expressões. O penteado ainda aguarda opinião. A meta de 99,5% não foi atingida e não é possível: veja [LIKENESS](../arte/LIKENESS.md).

## Cabelo, vestidos e mãos (22/12/2026, noite)

- **Implementado, conferido em imagem.** Penteado "Meio preso em ondas" refeito pela folha: testa aberta, risca fina, laterais presas em ondas e fios soltos. A semelhança é medida só no cabelo, com três redes: veja [LIKENESS](../arte/LIKENESS.md).
- **Implementado, conferido em imagem.** Azul da casa refeito pela folha: painel marfim, videiras em relevo, gola aberta, manta franzida e falcão de prata.
- **Implementado, conferido em imagem.** Lavanda da corte com bordado só no decote e no alto do braço e mangas de tule até o chão. Azul do banquete com plumas de prata, pérolas e uma cauda de chiffon sobre o veludo.
- **Implementado, conferido em imagem.** Mãos modeladas, com unhas e anel, para todos os personagens.
- **Implementado, conferido em imagem.** Tecido com trama, amassado, sombra nas dobras e brilho próprio em todas as roupas.
- **Corrigido.** Peças costuradas pelo avesso ficavam sem luz, porque o shader virava a normal duas vezes.
- **Implementado e testado.** Os três vestidos com o penteado novo: nenhum fio entra na capa, que antes entrava 6 mm correndo.
- **Aprovado pela Bebel em 22/12/2026.** Os três vestidos. A suíte inteira passou.

## Dez vestidos (22/12/2026, noite)

- **Implementado, conferido em imagem.** Cinco vestidos novos: brocado real, vinho das rosas, marfim da lua, verde da hera e rosa da aurora. O cinza de Winterfell e o celeste foram refeitos no mesmo nível.
- **Implementado e testado.** Os sete medidos em movimento: nenhum fio entra na capa. O maior contato é da capa do brocado real com o braço, 6,5 mm na corrida, abaixo do limite de 12 mm.
- **Implementado, conferido em imagem.** Brocado com desenho de flores, decotes de corte limpo e tule que não faz sombra dura.
- **Implementado, conferido em imagem.** Um pescoço só para os 14 trajes: antes, as golas fechadas mostravam um cilindro antigo, mais escuro. Ele agora entra na cabeça sem canto e tem contorno fino.
- **Implementado, conferido em imagem.** As frases dos cinco vestidos novos e da camisola, registradas em [ELEONORA_LOOKS](../arte/ELEONORA_LOOKS.md).
- Falta o sim da Bebel para os sete.

## Referências em Godot (22/12/2026, noite)

- **Análise feita.** Cinco projetos abertos comparados com o nosso em [REFERENCIAS_GODOT](../tecnico/REFERENCIAS_GODOT.md). Os clones ficam fora deste repositório.
- **Implementado e testado.** Colisão da capa e do cabelo reescrita para todos os personagens: de 5,0 a 9,2 ms para 2,6 a 3,8 ms por passo, com o mesmo movimento (diferença máxima de 0,014 mm). Medidas em [REFERENCIAS_GODOT](../tecnico/REFERENCIAS_GODOT.md).
- **Planejado.** Nove melhorias de controle, som, furtividade e acesso, tiradas das mesmas referências. A primeira é trocar teclas fixas por ações, que abre o remapeamento e o controle de videogame.

## Modularidade (22/12/2026, noite)

- **Implementado e testado.** `main.gd` caiu de 942 para cerca de 310 linhas. Jogadora, câmera, configurações, leitura e Missão 1 têm cada uma o seu arquivo.
- **Implementado e testado.** Toda missão segue `mission.gd` e entra no jogo por uma linha em `catalog.gd`. A gravação e a lista de partidas também perguntam ao catálogo. `mission_test.gd` impede a volta atrás.
- **Implementado e testado.** Cores, tamanho, roupa e rosto de cada personagem saíram do código para `data/characters/people.json`. As peças, posições e cores de 26 personagens, antes e depois, são idênticas.
- Nada muda para quem joga, e os saves antigos continuam valendo.
- Regras em [CONTRIBUTING](../../CONTRIBUTING.md); o desenho e o que ficou de fora, em [ARCHITECTURE](../tecnico/ARCHITECTURE.md).

## Controles (22/12/2026, noite)

- **Implementado e testado.** Todas as teclas viraram ações em `controls.gd`. A página Controles troca teclas e botões e grava em prefs.cfg.
- **Implementado e testado com controle simulado.** Exploração, páginas, guarda-roupa, ateliê e lembranças funcionam sem mouse. Falta provar com um controle de verdade.
- As dicas na tela mudam conforme a jogadora usa teclado ou controle.
- Esc ou B voltam das páginas, e uma tecla ainda apertada ao fechar uma página não faz mais Eleonora pular ou golpear.
- Câmera vertical invertida nas Configurações.

## Som dos passos (22/12/2026, noite)

- **Implementado e testado.** Eleonora, companheiros, guardas e cavalos soam em mármore, passadeira, pedra, madeira, terra, neve e água. O som sai do lugar do pé, mais forte ao correr e ao pousar de um pulo.
- Os sons são gerados no computador, como os demais, em segundo plano ao abrir o jogo.
- **Falta ouvir.** Os testes medem instante, volume e diferença entre os chãos, e não se o som agrada.
- As pernas do cavalo giram mais rápido que as de um cavalo real; os cascos têm ritmo próprio e não batem exatamente com elas.

## Guardas de Winterfell (22/12/2026, noite)

- **Implementado e testado.** Cada guarda tem a própria suspeita, que se vê na tela e sobre a cabeça dele. Ela enche mais devagar de longe e esvazia com o tempo.
- **Implementado e testado.** Eles ouvem os passos conforme o chão, param para encarar, procuram no último lugar e voltam ao posto.
- **Falta calibrar.** Os números saíram de simulação. Uma pessoa precisa jogar a Missão 3 para dizer se está justa.
- Corrigido o chão de Winterfell no som dos passos: lajes no pátio e madeira no salão.

## Círculos de interação (22/12/2026, noite)

- **Implementado e testado.** Pedido de Miguel: círculos que aparecem quando ela se aproxima do que pode usar, nas cinco missões. Imagens conferidas em sala escura, neve, noite e salão claro.
- O padrão de anel de longe e tecla de perto vem dos indicadores de proximidade do Roblox (https://devforum.roblox.com/t/proximity-prompt-indicators/3976368). Nenhum código foi copiado.

## Executáveis novos (22/12/2026, 23h16)

- **Implementado e testado em parte.** Windows (207 MB) e Linux (180 MB), com controles, passos, guardas e círculos. No de Windows, fora da pasta do projeto e com perfil separado: ateliê, abertura, caminhada, círculos, gravação, fechar, reabrir e Continuar.
- O de Linux foi gerado, mas não foi aberto desta vez.
- Falta uma partida inteira no executável.

## Miguel mudo no Castelo Negro (23/12/2026)

- **Corrigido e testado.** Miguel jogou a partida até o fim no executável e não conseguiu falar com Miguel Vellar. O afeto estava em 15 e a primeira cena pedia 20: nada se abria e nada avisava.
- As cartas agora abrem com 10. Quem está no pátio sempre responde.

## Documentação reorganizada (23/12/2026)

- Documentos em quatro pastas, com índice em [docs/README.md](../README.md), a partir do que os cinco projetos de referência fazem.
- Testes, arquitetura e limitações reescritos por assunto, sem datas. Exportação e guia das missões ganharam arquivo próprio.
- O documento da Bebel sobre o rosto estava truncado desde 22/12, por erro na gravação. Foi recuperado inteiro da mensagem original.
- `check_docs.py` agora acusa link quebrado e documento fora do índice.

## Menu vivo, encenação e rostos (23/12/2026)

- **Menu.** O mesmo desenho em todas as páginas, sobre o Ninho ao entardecer. "Novo jogo" leva a câmera até o rosto dela, já na posição do ateliê.
- **Conversas.** Cartão embaixo, texto que se escreve, câmera que se aproxima devagar, 27 gestos e movimentos tirados das rubricas, e mais 30 reflexivos, pedidos pela Bebel, conferidos um a um em imagem.
- **Rostos.** Todos mostram os 14 sentimentos, e não só três. Cerca de duzentas falas ganharam sentimento próprio.
- **Theon.** Cabelo completo: a nuca era lisa e havia um buraco na testa. Os outros personagens ficam como estão, por decisão da Bebel, para dar destaque à Eleonora.
- **Tabuleiro.** Na Missão 1, os dois sentam, movem as peças, levantam e andam.
- **Cenário.** A estante do Ninho saiu de dentro do pilar. Uma busca por peças sobrepostas nos cenários montados por código não achou outro móvel atravessado; só montes de neve sobre a escada da Muralha, corrigidos. O pátio de Winterfell é um modelo único e foi conferido só em imagem.
- **Corrigido.** Entrar numa missão sem passar pelo menu deixava as duas câmeras disputando. O fim de uma cena devolvia Theon ao pátio depois de ele entrar na passagem de Winterfell, e a saída não abria.

## Coerência das interações (23/12/2026)

Pedido de Miguel: nenhuma interação pode pressupor alguém ausente. `presence_test` percorre as conversas das cinco missões e compara o nome da fala com os corpos em volta. Segue quase sempre a primeira resposta de cada escolha, então não ouve todas as falas. Na Missão 4 não havia conflito.

- **Ninho.** Robin está no quarto quando ela acorda. Nos Portões, Robin, Mya, Harrold e Lothor esperam a despedida. Mya aparece na fuga.
- **Estrada.** Nas montanhas, quem espera depende de como ela partiu: Shella, o capitão do Vale ou Mya. Antes, o capitão falava com o rosto de Shella. Com comitiva grande e sem Mya, ninguém a detém.
- **Winterfell.** A lavadeira, a ajudante e o menino do canil têm corpo e lugar. Ramsay espera na galeria. Theon está onde a lembrança acontece e vai com ela às criptas e à muralha. A lavadeira não fala dele na frente dele. Atrás da porta e atrás da parede, só vozes.
- **Castelo Negro.** Miguel vem até Harrold quando os dois conversam.
- **Rostos.** Crianças ganharam rosto de criança; o genérico tinha barba.

## Luta na estalagem (23/12/2026)

Miguel relatou um defeito em um salvamento. Reproduzido numa cópia; três causas em `melee.gd`:

- **Faíscas no meio do campo.** Nasciam na origem da cena, porque o emissor só ia para o lugar depois de entrar nela, e voavam todas para o mesmo lado. Agora saem do encontro das lâminas.
- **Gente dentro da casa.** Inimigos e companheiros ignoravam as paredes. Agora deslizam ao longo delas.
- **Luta que escorregava.** Quem lutava com um companheiro recuava sem parar até a borda do campo. Agora a luta fica onde começou.

A pedido de Miguel, os pares fixos deram lugar a uma tática (`combat/tactics.gd`): cada um escolhe o alvo e a posição, e ninguém para entre a câmera e Eleonora. Regras em [GAME_DESIGN](../historia/GAME_DESIGN.md#combate). Em quatro lutas simuladas por caso, quem apara vence os salteadores 4 em 4 com 72 de vida, e quem só ataca, 4 em 4 com 29; contra os desertores, com só Mya ao lado, 3 em 4. São números do jogador simulado; falta gente jogando.

`melee_test` cobre as paredes, o recuo, a troca de alvos e a visão da câmera; os dois primeiros falham no código antigo. As faíscas foram conferidas em imagem, porque não existem sem tela.

## Minimapa e missões paralelas (23/12/2026)

- **Minimapa** (`ui/minimap.gd`): lê os colisores em volta dela, então vale para todas as missões sem mapa desenhado à mão. Gira com a câmera e some sob as páginas.
- **Estalagem:** três sinais levam a uma pergunta. Acertar tira um homem da emboscada seguinte. Sem emboscada, os sinais não aparecem.
- **Estrada do Rei:** defender uma carroça baixa um olho dos Bolton. Pode ser deixada depois de uma derrota.
- **Ninho:** Eleonora acorda ao lado da cama, a câmera respeita o dossel e "Já li" só aparece numa visita sem nada novo.
- Partidas antigas abrem sem mudança: o registro das paralelas é criado quando falta.

## Nome, versão, instaladores e GitHub (23/12/2026)

- O jogo passou a se chamar Senhora do Vale, na versão 0.1.0. A pasta das partidas manteve o nome antigo, com teste.
- `tools/version.py` decide o número da versão pelos commits, com oito testes escritos antes do código.
- Preparo e instalador do Windows testados. No Ubuntu, a partir de uma cópia limpa: preparo, quatro testes, instalação e abertura do jogo sem tela. No macOS nada foi testado.
- A suíte inteira passou em 389 s antes da mudança de nome. Depois dela, a rodada local foi interrompida porque o computador estava ocupado com outro programa: uma partida simulada passou do limite de tempo, e os testes levavam de 2 a 9 vezes mais. Passaram os testes de partidas, contrato das missões, controles e percurso do Ninho. A suíte completa ficou a cargo do GitHub.
- Repositório privado criado e conferido com um clone novo, idêntico ao local.

## Livros em Markdown e páginas de leitura (23/12/2026)

- As falas e os textos do jogo saem de [DIALOGOS](../historia/DIALOGOS.md) e [TEXTOS](../historia/TEXTOS.md). `book_test.py` confere que o livro e o jogo dizem o mesmo. Os PDFs saíram do histórico do Git.
- Suíte inteira no Windows: passou em 551 s. No GitHub, 59 de 60: duas páginas de leitura passavam da tela com a letra do Linux.
- As páginas de leitura agora são medidas com a letra em uso. `reader_test.gd` abre todas com três letras e dois tamanhos.

## Versão 0.1.0 (23/12/2026)

- Suíte inteira verde no GitHub, já com a correção das páginas (589 s). O workflow Release rodou de primeira e criou os três pacotes no repositório privado.
- Pacotes baixados e conferidos pela soma. Windows: instalado numa pasta de teste, abre até o menu. Ubuntu 24.04: instalado, abre sem tela e sem erros. macOS: só examinado por dentro, nunca aberto num Mac.

## Noites, relógio e vestidos sóbrios (23/12/2026)

- **Implementado e testado.** Relógio, 31 noites no ato por qualquer caminho, capítulos que só abrem depois de dormir e cansaço de 0 a 3 com efeito no Nome, na mesa dos Frey, em Jon, na suspeita, nas lutas e nas fugas. Números em [GAME_DESIGN](../historia/GAME_DESIGN.md). Partidas antigas continuam abrindo.
- **Implementado e testado, sem conteúdo.** Sonhos ruins: o lugar está pronto em `data/dialogues/sonhos.json`, vazio até a Bebel mandar as frases.
- **Implementado, conferido em imagem.** Cinco vestidos redesenhados e o celeste do luto com cores mais fechadas, a pedido da Bebel.
- **Falta.** Falas de quem percebe o cansaço dela: são do Miguel. O véu do luto, a gola de pelo do cinza e o cabelo de lado continuam como estavam.

## Repositório público e README (02/01/2027)

- O repositório passou a ser público. Os documentos, o aviso de `LICENCAS.txt` e o workflow Release não falam mais em projeto privado. O workflow não recusa mais um repositório público; isso ainda não foi provado com um lançamento.
- O README abre com um GIF do guarda-roupa, só com vestidos aprovados.
- Pacotes da 0.1.0 baixados de novo da página pública: somas certas; Windows e Ubuntu (WSL) instalam e abrem até o menu. macOS continua sem teste.

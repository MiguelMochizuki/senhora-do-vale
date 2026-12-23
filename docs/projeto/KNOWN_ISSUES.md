> **Cita cenas das missões. Bebel, melhor não abrir.**

# Limitações conhecidas

O que falta, o que tem defeito e o que ninguém conferiu ainda.

## Partidas

- A lixeira é local. Não há sincronização externa. Duplicar cria uma cópia independente. Salvamentos automáticos substituem o último progresso da partida ativa.
- Uma partida apagada da lixeira não pode ser recuperada. As partidas também não têm cópia de segurança.

## Executáveis

- O executável de Linux abriu até o menu no Ubuntu 24.04 deste computador, sem placa de vídeo. Falta jogá-lo num Linux de verdade. O de Windows foi aberto fora da pasta do projeto, com abertura, conversa, caminhada e gravação feitas à mão, e Miguel jogou nele uma partida até o fim.
- Os executáveis não têm ícone próprio nem assinatura digital. O Windows pode avisar que o programa é desconhecido. A medição no Windows cobre câmeras fixas e não representa todos os percursos.

## Controles e opções

- Mapa textual e diário compartilhado com Tab. Faltam inventário independente, opções completas de áudio e legendas.
- Controle de videogame provado só com botões simulados. Com ele, não há zoom da câmera, e a escolha livre de cor do ateliê é incômoda; as cores prontas funcionam.

## O Tordo

- O Ninho é um nível compacto. Os NPCs do conselho ficam em posições fixas. Dois guardas e uma criada seguem rotinas por navegação, mas ainda não falam nem reagem ao que viram além de vigiar o portão.
- A abertura mostra a lembrança do portão nevado. O despertar é narrado. Os retratos e as saídas combinam câmera animada e texto. O movimento labial não possui dublagem. A animação é modular e pode apresentar interseções de tecido, cabelo e ombros.
- Mya e Lothor usam os trajes do conselho tingidos, com tecido de pesos. Um representante indica o grupo de Royce. O fim da missão usa uma travessia encenada. 
- Livro de diálogos: a leitura 1.5-009 (olhar para a janela da Porta da Lua durante o duelo) não está ligada, porque o aposento não tem essa janela em cena. As falas de mundo do Septão e do Cavalariço (F.1-003 e F.1-004) aguardam esses personagens no Ninho.
- Robin e Harry falam nas despedidas sem corpo em cena; Harry parte com o figurino genérico. Mord usa o traje dos guardas.
- O duelo de O Tordo precisa de calibração humana. A permissão plena ocorre em cerca de 8% dos caminhos explorados.
- Eleonora não acorda ao lado da cama.
- A opção de abordagem se repete como fala extra.
- O botão Continuar muda de posição entre as falas.
- A câmera atravessa o dossel da cama e as cabeças.
- O sonho não tem imagem.
- "Já li…" aparece cedo demais.
- A fala 1.1-000 revela o Ninho antes da hora.
- O cabelo de Eleonora tem triângulos pontudos no alto da nuca, um artefato do modelo.

## Winterfell

- L1 a L5 estão disponíveis no pátio de Winterfell. Outras leituras de missões posteriores aguardam integração.
- Saves feitos em Winterfell antes da Estrada não têm a resposta de Fosso Cailin; a fala de Roose assume silêncio. O corvo de Lothor acrescenta um ponto de vigilância se não houver registro de interceptação.
- Cozinha, canil e quarto das crianças são salas em que se anda; o solar de Eddard Stark só aparece nas conversas com Roose. O Grande Salão continua sendo a fachada no pátio.
- As rotinas não entram nas salas: lá dentro ninguém vigia Eleonora. A vigilância acontece na porta.
- Os quatro desafios de lembrança são ilustrados. Flashbacks com modelos jovens em 3D, rotinas completas do castelo, dublagem e teste humano seguem pendentes. Uma sentinela faz a ronda.
- Personagens do Norte têm retratos e cores próprios, mas compartilham bases de roupas. Os números de Nome foram simulados (ver PROGRESS.md) e mantidos; os de vigilância e de suspeita saíram de simulação e ainda não foram calibrados. Nenhum dos dois foi jogado por uma pessoa.
- No encerramento de winter_test.gd com --shots, OpenGL relata duas texturas de 349524 bytes ainda alocadas. Não há crescimento durante a partida: 160 entradas em salas e 4 trocas de região mantiveram 12,7 MB.

## A Estrada

- Na perseguição, os cavalos da escolta e dos perseguidores atravessam as pedras. Só Eleonora colide.
- Nas Gêmeas a escolta fica na entrada e não acompanha Eleonora até a mesa.
- O portão de pedra dos Portões da Lua fica atrás de Eleonora; só aparece girando a câmera.
- A dificuldade da perseguição foi medida por um robô de teste, não por uma pessoa.

## Combate

- A dificuldade foi medida por um robô de teste, não por uma pessoa. O som das lâminas não foi ouvido.
- Só há golpes de lâmina: não há socos, agarrões, arco nem luta a cavalo.
- Os adversários de cada luta usam o mesmo rosto e a mesma roupa. Eles e a escolta não colidem com pedras e árvores.
- Com inimigos próximos, a capa de Eleonora ainda cobre parte do adversário em alguns ângulos.

## Rumo à Muralha

- A escolta da viagem não aparece na Missão 4. Só Theon acompanha Eleonora.
- A dificuldade da fuga e da luta foi medida por um robô de teste, não por uma pessoa. Os latidos sintetizados não foram ouvidos.
- Os perseguidores são tochas até alcançarem Eleonora. Os cães são só som.
- Theon não desvia das árvores ao correr atrás dela.
- A Muralha é vista de longe. A missão termina na Vila Toupeira.

## Castelo Negro

- Os valores de afeto foram escolhidos para teste. Uma pessoa jogou a noite livre, uma vez.
- Os textos de interface das missões 4 e 5 não vêm do livro e aguardam a revisão de Miguel.
- Sentada, Eleonora usa a mesma saia de pé, e as pernas aparecem por fora dela em algumas cenas.

## Aparência de Eleonora

- Os gestos por tom foram ajustados para a câmera de diálogo. Não há teste de colisão entre as mãos e o broche fora dessa pose.
- Os rostos dos outros personagens são de formas simples: mudam de expressão, mas com menos nuance que o dela.
- Bochecha de Eleonora ainda faz um canto duro de três quartos.
- Esquerda e direita só se movem em separado em alguns movimentos do rosto.
- No penteado "Meio preso em ondas", a risca ainda faz um pequeno corte no contorno do alto da cabeça.
- Num gesto frio, a mão esquerda encosta 6 mm no broche do vestido azul.
- Nos penteados soltos, uma mecha faz uma pequena alça no alto da risca.
- A cauda do vestido de banquete tem cerca de 0,9 m, não 1,5 m, e é rígida.
- Com o vestido de viagem, a capa toca o braço esquerdo por 12 mm na corrida.
- Com capa e cabelo solto, a física de Eleonora custa de 2,8 a 3,8 ms por passo no processador, no executável de desenvolvimento. Com o computador ocupado, pode dobrar.
- Os vestidos novos a cavalo não foram conferidos em imagem.
- Em preto, quatro roupas têm quase o mesmo contorno: Azul do Vale, Discreta, Celeste e Manto.
- As mãos não fecham: os dedos têm uma pose só, curvada e solta.
- A trança de ninguém está penteada para trás, sem a risca torta de lado da folha.

## Desempenho

- Medido em 1280×720 numa RTX 3050 de notebook, sem VSync, com a câmera parada. A placa de vídeo gasta de 8 a 11 ms por quadro; o resto é processador, quase todo em roupa, cabelo e pose.
- Com o computador ocupado, um passo de física passa de 16 ms. O jogo recupera no máximo 3 passos por quadro: fica mais lento em vez de engasgar.
- Forward+ custou cerca de 15 ms de placa de vídeo com a mesma cena e muda as cores, porque a luz foi ajustada para o modo Compatibility. Trocar exige refazer a luz de cada lugar.
- Os modelos são cenas importadas pelo Godot, com níveis de detalhe automáticos. Os triângulos desenhados caíram de 1,27 milhão para 970 mil no Ninho e de 1,08 milhão para 554 mil em Winterfell. Os quadros por segundo foram de 86 para 93 a 98 no Ninho e de 74 para 83 a 86 em Winterfell.

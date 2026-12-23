> **Aviso: contém a história inteira. Bebel, se for você, pare aqui: o resto é surpresa.**

# Regras do jogo

As regras e os números de cada sistema, conferidos no código em 22/12/2026. A história está em [HISTORIA](HISTORIA.md) e o estado de cada requisito em [REQUISITOS](../projeto/REQUISITOS.md). Quem mudar um número no jogo muda aqui também.

## Duelo com Mindinho (Missão 1)

A jogadora pode manter o motivo em segredo ou pagar pela franqueza. O duelo segue o livro de diálogos ([DIALOGOS](DIALOGOS.md)), com os números sugeridos nele, aprovados para calibrar em teste:

- Desconfiança começa em 30, Interesse e Exposição em 0. A primeira resposta (1.2) já mexe nos medidores. O tom de cada opção não aparece: ela vê só a frase.
- Duas abordagens (Dever, Ambição, Luto), depois a isca (1.4) e o veredicto (1.6). Ameaça (exige o corredor) e Verdade encerram o duelo na hora.
- Veredicto: Exposição a partir de 40 leva a "Ele entendeu tudo" (1.8b). Interesse 45 ou mais abre a contraproposta; aceita, dá permissão plena com Desconfiança até 25 e vigiada acima disso. Interesse de 20 a 44 com Desconfiança até 50 dá vigiada. O resto é recusa.
- Ameaça: Desconfiança até 40, sem Theon revelado, faz Mindinho ceder (aliado temeroso). Acima disso ele finge ceder e manda ordens secretas a Lothor.
- Leituras de Mindinho (1.5), uma vez cada e com pausa visível: luto repetido ou depois do tom doce, o mesmo tom três vezes, "nada" seguido de ambição, abordagem repetida, demora acima de 8 s, resposta abaixo de 1 s, Desconfiança abaixo de 15 ou acima de 70.
- Recusa abre três alavancas (Royce, a carta do baú, a moeda das celas do céu), cada uma levando à segunda subida (1.9d) com permissão plena, e a fuga noturna com ou sem Mya (1.10).
- Despedidas nos Portões (1.11): Robin, Harry (pode entrar na escolta, com afeto), Mya e, na vigiada, Lothor.

Os valores estão em `data/dialogues/tordo.json`.

A Porta da Lua habilita Ameaça. Após recusa, Royce abre nova audiência. A revelação sobre Theon sobrevive à negociação. A fuga abre mão da escolta e do estandarte. Lothor é obrigatório na permissão vigiada. O roteiro completo está em [HISTORIA](HISTORIA.md).

## A Estrada (Missão 2)

As paradas dependem das escolhas da Missão 1:

| Parada | Quando aparece |
|---|---|
| Portões da Lua, Montanhas da Lua, Estalagem da Encruzilhada, Fosso Cailin, Estrada do Rei | Sempre |
| O corvo de Lothor | Só com Lothor na escolta |
| Gêmeas | Só viajando com o estandarte |
| Gargalo | Só viajando disfarçada |

- **Compostura nas Gêmeas:** começa em 0 e cada resposta soma ou tira pontos, de -50 a +20. Com 30 ou mais, Walder fica devendo um favor. Abaixo de 0, a notícia chega a Roose e os Olhos dos Bolton sobem 1.
- **Cavalo:** trote de 7,5 m/s e galope de 11,5 m/s.
- **Cavaleiros do Vale:** perseguem quem fugiu do Ninho. Saem 21 m atrás, ou 30 m com Mya na escolta. Começam a 8 m/s e aceleram até 93% do galope. Ela escapa ao percorrer 170 m e é alcançada a menos de 2,4 m.
- **Emboscadas:** Corvos de Pedra se ela responder com frieza a Shella; salteadores depois da estalagem, só com até dois companheiros; desertores depois de Fosso Cailin, sempre.

## Missões paralelas da Estrada

| Onde | O que fazer | O que muda |
|---|---|---|
| Estalagem da Encruzilhada, só se houver emboscada à espera | Ler três sinais e dizer onde os homens se escondem; uma tentativa | Acertar: um salteador a menos na luta. Errar: nada |
| Estrada do Rei | Defender uma carroça dos desertores | Vencer: um olho dos Bolton a menos. Deixar: só uma nota no diário |

Ignorar as duas não fecha nenhum final.

## Combate

| Ação | Tecla | Custo em fôlego |
|---|---|---|
| Golpe, em sequência de até três | Botão esquerdo ou E | 12 |
| Guarda | Botão direito ou Q | 24 por golpe recebido |
| Esquiva | Espaço | 20 |

- O fôlego vai até 100 e volta 26 por segundo quando ela não está atacando nem em guarda.
- Aparar é levantar a guarda até 0,24 s antes do golpe. Não gasta fôlego e deixa o inimigo aberto por 1,5 s; nesse tempo, a proteção dele vale zero.
- Sem fôlego, a guarda quebra e ela cambaleia por 0,7 s.
- **Dano não linear**, a mesma regra para ela e para os inimigos: `dano = força² ÷ (força + proteção)`, sobre 100 de vida. Cada ponto de proteção vale menos que o anterior, o golpe forte rende mais que a sua força, e todo golpe tira pelo menos 1.

| Quem apanha | Proteção | Golpe comum | Terceiro golpe |
|---|---|---|---|
| Salteador | 10 | 28 | 38 |
| Corvo de Pedra | 15 | 25 | 35 |
| Desertor | 22 | 22 | 31 |
| Caçador de Ramsay | 28 | 20 | 29 |
| Qualquer inimigo aberto | 0 | 36 | 46 |
| Eleonora | 15 | 19 | 26 |

- A força é 36 no golpe comum e 46 no terceiro. A dos inimigos é 80% disso. A vida aparece em cinco marcas.
- Depois de dois golpes seguidos, o inimigo se defende e revida mais rápido. Golpes nesse revide machucam, mas não o interrompem: a saída é aparar ou esquivar.
- **Impacto de um golpe**, igual para ela e para os inimigos: o jogo para por um instante (hit stop, 0,05 s no inimigo e 0,07 s nela), quem apanha clareia, cambaleia e é empurrado (knockback, de 20 a 55 cm). Depois fica um tempo sem levar outro golpe (i-frames): 0,9 s ela, 0,2 s eles. O terceiro golpe seguido empurra mais.
- Vêm dois inimigos, mais um por companheiro, até quatro no total. Pelo menos um está sempre atrás dela.
- **Cada um escolhe o adversário** e reavalia a cada 0,8 s, nunca no meio de um golpe. Pesa a distância, quem o acertou por último, quem cambaleia, quem está fraco e quantos já estão no mesmo alvo. Com companheiros de pé, no máximo dois vão nela.
- Na vez dele, o inimigo avança; depois do golpe recua e rodeia, pelo lado que nenhum outro ocupa. Só um golpeia Eleonora por vez, e nunca pelas costas.
- Os companheiros deixam para ela quem ela enfrenta, mas acodem se há mais de um sobre ela ou se ela está com menos de 45 de vida.

| Inimigo | Jeito de lutar |
|---|---|
| Corvo de Pedra | ousado, recua pouco |
| Salteador | procura quem está fraco ou aberto |
| Desertor | cauteloso; ferido, mantém distância |
| Caçador de Ramsay | ousado e atento a brechas |

- Ninguém morre em cena: quem perde larga as armas. Se ela cai, a luta recomeça mais fácil: até três derrotas, cada uma dá mais 8 de proteção a ela e deixa os inimigos 0,14 s mais lentos.

## Winterfell (Missão 3)

### Olhos dos Bolton

Vão de 0 a 5 e passam de uma missão para outra. Um corvo de Lothor não interceptado soma 1 na chegada.

- Guardas, Ramsay e Roose enxergam a 6 m, mais 0,45 m por olho. Agachada, a distância cai para 73%. Paredes escondem, e pelas costas eles só percebem quem está muito perto.
- Cada um tem a sua suspeita, que aparece na tela e enche sobre a cabeça dele. Andar à vista não pesa. Pesa correr ou chegar a menos de 2,3 m; na fuga, basta estar em pé, e agachada enche mais devagar.
- De perto enche em cerca de 1 s, e a 6 m em mais de 2 s. Cheia, sobe 1 olho, e aquele guarda leva 3 s para poder denunciar de novo.
- Eles ouvem. Correr na neve se ouve a 7 m, na pedra a 9 m e na madeira a 10 m; andar chega a pouco mais da metade, e o passo leve a cerca de um quarto. O som só desperta suspeita: sozinho, nunca sobe olho.
- Com a suspeita em um terço, ele para e encara. Se a perde de vista com ela pela metade, vai até o último lugar em que a viu ou ouviu, olha em volta por 4 s e volta ao posto. Roose nunca sai do lugar.
- Cada 28 s sem ser vista nem procurada tira 1 olho. Algumas respostas também sobem ou descem o medidor.
- Quanto mais olhos, mais rápidas as rondas. Com 3 ou mais, o canil fica vigiado até ela falar com o menino ou com a lavadeira, e Roose nega a audiência a quem não fez favor nem descobriu o que ele quer.
- Com 5, ela vira hóspede: presa no quarto antigo, foge pela terceira pedra e os olhos caem 3.

### Nome de Theon

Vai de 0 a 100. Paciência e escuta sobem o Nome; ordem, pressa e pena derrubam.

| Lembrança | Onde | Nome |
|---|---|---|
| Arco | Canil | +12 |
| Torta | Cozinha | +12 |
| Robb | Bosque Sagrado, depois da torta | +14, ou -5 se ela falar por Robb |
| Portão | Bosque Sagrado, na hora da saída | +18 |

| Nome | O que muda |
|---|---|
| 45 | Aceita descer às criptas |
| 50 | Ela pode dizer o nome dele no bosque |
| 65 | Salta da muralha sem hesitar |
| 35 a 69 | Hesita diante de Ramsay, e a resposta dela decide |
| 70 | Coloca-se entre ela e Ramsay |

Abaixo de 65, na muralha, ele hesita. Se os dois viveram a lembrança do arco, ela pode estender a mão esquerda. Abaixo de 35, ele não sai sem que ela recuse deixá-lo.

### Saídas

- **Barganha:** Roose aceita trigo, não agressão ou uma promessa futura, e vira aliado político.
- **Criptas** e **muralha:** Roose vira inimigo.
- Em qualquer uma, Theon escolhe diante de Ramsay conforme o Nome.

## Rumo à Muralha (Missão 4)

Na fuga dos cães, a primeira resposta escolhe o caminho:

| Caminho | Vantagem inicial | Velocidade das tochas | Particularidade |
|---|---|---|---|
| Correr | 44 m | 4,3 m/s | Theon cansa mais: 15 de fôlego por segundo |
| Riacho | 27 m | 4,9 m/s, ou 1,9 m/s com ela na água | Nome +5 |
| Perguntar a Theon | 32 m | 4,3 m/s | Os cães param por 15 s; Nome +10 |

- Theon tem fôlego de 0 a 100. Correr gasta e andar recupera 20 por segundo. Em 0 ele cai, e ela volta para levantá-lo.
- Se as tochas chegam a menos de 3 m, começa uma luta contra dois caçadores.
- **Segredo de Bran e Rickon:** contado, a reação depende do Nome (40 e 70). Com 70, o Nome sobe 15.
- **Pyke ou Muralha:** deixá-lo escolher pede Nome 50 e convencer pela razão pede 40; abaixo disso ele parte. Pedir sempre funciona e custa 5 de Nome.

## Castelo Negro (Missão 5)

### Duelo com Jon

A confiança começa em 40. Ela usa até três abordagens, sem repetir, e pode parar depois da primeira.

| Abordagem | Efeito |
|---|---|
| Contar de Bran e Rickon | +35 se Theon sabe do segredo e tem Nome 40 ou mais; senão, -5 |
| Contar quem abriu o portão | +15 pela noite inteira ou por admitir que não sabe; -10 se fizer a conta |
| Invocar a lei | +30 com Nome 70, +20 com Nome 40, +15 abaixo disso |
| Apelo de Miguel | +15, só com Miguel aliado ou com afeto 20 |

Com 70 ou mais Jon confia, de 40 a 69 tolera e abaixo de 40 rompe. Sem Theon, a conversa é outra e Jon confia.

### Romance

O afeto de Miguel começa em 10; o de Jon, em 0; o de Harry vem da viagem. Só adultos, só com escolha dela, e recusar todos é sempre possível.

| Cena | Condição |
|---|---|
| Cartas, na biblioteca | Miguel 10, ou seja, não distante (o livro pedia 20) |
| Estrela errante, na torre | Miguel 40, depois das cartas |
| Confissão, na torre | Miguel 50, depois da estrela |
| Perto do fogo, no gabinete | Jon confia, com confiança 50 |
| Juramento, no alto da Muralha | Jon 20 e coração livre |
| Proposta de Harry | Harry na escolta, com afeto 25 |
| Carta de Harry | Harry no Vale, com afeto 15 |
| Ciúme de Miguel | Atração por Jon 10 e afeto de Miguel 20 |

Quem está no pátio sempre responde: se não há mais cena, com um gesto. Quando Jon confia, o afeto dele sobe 10. Os números de afeto ainda esperam a revisão de Miguel.

## O relógio e as noites

Pedido da Bebel: Eleonora dorme toda noite, e cada capítulo só se abre depois que ela dorme.

- **O relógio** aparece no canto de cima, à direita, com o dia, a hora e o cansaço. Andando, um segundo é um minuto. A luz de cada lugar não muda, então o relógio espera por ela no fim da tarde, ou da noite nos lugares noturnos.
- **A cama** só abre às 21h. No fim de um capítulo, se ainda é dia, ela espera a noite cair.
- **O ato tem 31 noites**, por qualquer caminho:

| Trecho | Noites | Por quê |
|---|---|---|
| Depois do Ninho | 1 | A partida |
| A Estrada | 14 | As duas semanas de viagem da história |
| Winterfell | 7 | Os seis dias que Roose conta (3.8-001) e a noite da saída |
| Rumo à Muralha | 8 | Do sal à Muralha são quatro dias (4.4-010) |
| Castelo Negro | 1 | A última do ato |

- Trechos longos passam numa tela só: o que ela faz nessa noite vale para todas as do trecho.
- **Entre lugares** ela pode passar a noite em claro. **Entre capítulos**, não: pode adiar até as 3h, mas só dormindo o próximo se abre.

| Quando dorme | Cansaço |
|---|---|
| Antes da meia-noite | Volta a 0 |
| À meia-noite | Cai 1 |
| Às 3h | Sobe 1 |
| Não dorme | Sobe 1, ou 2 num trecho de várias noites |

O cansaço vai de 0 a 3. Em 3 o corpo decide, e a única opção é dormir. Cada ponto custa:

| Onde | Efeito |
|---|---|
| Theon | Cada ganho de Nome vale 1 a menos, no mínimo 1: falta paciência |
| Mesa dos Frey | A Compostura começa 5 abaixo |
| Jon | A confiança começa 5 abaixo |
| Winterfell | A suspeita de quem a vê enche 15% mais rápido |
| Lutas | O fôlego começa 20 abaixo |
| Fugas | 2 m a menos de vantagem |

Assim, o cansaço pode mudar o destino de Theon e a resposta de Jon, mas nunca fecha a história.

**Sonhos.** São ruins e só vêm quando ela dorme. Quem fica acordada foge deles e paga em cansaço. As frases são da Bebel e entram em `data/dialogues/sonhos.json`, na ordem em que serão sonhadas: `{"texto": ["primeira frase", "segunda frase"]}`. Enquanto a lista está vazia, ela dorme sem sonhar.

## Círculos de interação

Valem nas cinco missões.

- A 9 m surge um anel pequeno, inteiro a partir de 7 m. Ao alcance da ação, ele se abre na tecla com o nome do que ela faz.
- Só um abre por vez: o mais próximo. Paredes escondem, e não aparece nenhum nas costas dela, em luta, em fuga ou com uma página aberta.
- A tecla mostrada é a escolhida em Controles, no teclado ou no controle. Os círculos podem ser desligados em Configurações.

## Gravado, mas ainda sem efeito

O jogo guarda estas escolhas e nenhuma cena as usa por enquanto: o favor de Walder, o respeito dos clãs, o aviso dos Bolton nas Gêmeas, a resposta a Mindinho na estrada e a atração por Miguel.

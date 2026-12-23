# Rosto e expressões de Eleonora

Documento da Bebel, de 22/12/2026, com a folha `assets/concept/eleonora_expressoes.png`. O nome "Lenora Arin" do texto é Eleonora Arryn. As palavras são dela; só os títulos e as listas foram formatados.

Documento técnico de direção artística, modelagem facial e implementação de Blend Shapes

- **Projeto:** Personagem feminina para videogame
- **Software de referência:** Blender
- **Estilo visual:** 3D semirrealista, inspirado na estética de The Sims 4
- **Referência expressiva:** Natalie Portman como Padmé Amidala, especialmente nas expressões de vulnerabilidade, tristeza, surpresa e determinação.

## 1. OBJETIVO GERAL

O objetivo é desenvolver um modelo facial tridimensional de Lenora Arin que possua uma identidade visual própria, expressividade natural e capacidade de reproduzir diferentes emoções sem perder a consistência de suas características físicas.

A personagem deve apresentar uma estética intermediária entre o realismo e a estilização de videogames. Não queremos um rosto excessivamente realista, com poros, rugas e imperfeições hiper-realistas, tampouco um rosto cartunesco ou excessivamente simplificado.

A referência de The Sims 4 serve principalmente para orientar a construção de um rosto reproduzível em 3D, com volumes bem definidos, superfícies limpas e expressões facilmente controláveis.

O resultado deve parecer uma personagem de videogame com acabamento artístico refinado.

O princípio fundamental é: todas as expressões devem pertencer à mesma personagem. Não se deve alterar a estrutura facial de Lenora para produzir emoções diferentes.

## 2. IDENTIDADE VISUAL E ESTRUTURA DO ROSTO

Antes de desenvolver as expressões, é necessário estabelecer um modelo neutro definitivo.

Características que devem permanecer constantes:

- Cabelo: ruivo acobreado, com tonalidade castanho-avermelhada profunda. Cabelos volumosos, com ondas e alguns cachos delicados próximos ao rosto.
- Olhos: azul-claros, levemente acinzentados, grandes e expressivos.
- Sobrancelhas: ruivas escuras ou castanho-avermelhadas, com arco natural e delicado.
- Pele: clara, com acabamento suave e tonalidade natural.
- Nariz: delicado, proporcional ao rosto, sem exagerar na projeção ou no afinamento.
- Boca: lábios naturalmente definidos, com volume moderado e contorno suave.
- Formato facial: oval delicado, com leve afunilamento em direção ao queixo.
- Maçãs do rosto: discretamente definidas, sem aparência excessivamente esculpida.
- Queixo: delicado e proporcional, sem ser pontudo demais.

A personagem deve transmitir delicadeza, inteligência, sensibilidade e certa nobreza na expressão.

É importante evitar olhos exageradamente grandes, lábios excessivamente volumosos, nariz artificialmente pequeno ou sobrancelhas muito arqueadas na posição neutra.

## 3. MODELO-BASE: EXPRESSÃO NEUTRA

A primeira etapa consiste em construir a cabeça em sua posição neutra.

Essa será a referência de todas as alterações posteriores.

O modelo deve apresentar:

- Olhos abertos naturalmente, sem arregalamento.
- Pálpebras superiores acompanhando suavemente a curvatura dos olhos.
- Sobrancelhas em repouso, sem tensão.
- Boca fechada, mas sem compressão dos lábios.
- Mandíbula relaxada.
- Bochechas em posição natural.
- Testa sem rugas ou marcas de tensão.

Recomenda-se desenvolver o modelo em vista frontal, lateral e em três quartos.

A geometria precisa permitir deformações suaves ao redor dos olhos, da boca e das sobrancelhas. Evitar uma malha excessivamente rígida nessas regiões.

Importante: não construir expressões diretamente na geometria principal. Criar uma forma neutra preservada e desenvolver as expressões por meio de Shape Keys.

## 4. SISTEMA DE BLEND SHAPES

Os Blend Shapes, chamados de Shape Keys no Blender, devem controlar as deformações faciais de maneira independente.

Cada expressão deve ser formada pela combinação de movimentos menores, permitindo que o jogo misture diferentes intensidades emocionais.

Sugestão de organização:

### A. SOBRANCELHAS

Criar controles independentes para:

1. `Brow_Inner_Up`: elevar a parte interna das sobrancelhas.
2. `Brow_Outer_Up`: elevar a parte externa.
3. `Brow_Down`: abaixar as sobrancelhas.
4. `Brow_Furrow`: aproximar as sobrancelhas, criando tensão.
5. `Brow_Asymmetry`: permitir pequenas diferenças entre os lados.

Essa região é especialmente importante para Lenora.

A personagem deve conseguir demonstrar tristeza e vulnerabilidade através do arqueamento da parte interna das sobrancelhas, sem precisar recorrer a deformações exageradas da boca.

### B. OLHOS E PÁLPEBRAS

Criar controles para:

1. `Eye_Open`: abertura natural dos olhos.
2. `Eye_Wide`: ampliação da abertura ocular.
3. `Eye_Close`: fechamento completo.
4. `Eye_Squint`: estreitamento dos olhos.
5. `Eye_Blink`: piscada.
6. `Upper_Lid_Down`: abaixamento das pálpebras superiores.
7. `Lower_Lid_Raise`: elevação das pálpebras inferiores.

Os movimentos devem preservar a anatomia ocular e evitar que as pálpebras atravessem os globos oculares.

### C. BOCA E LÁBIOS

Criar controles para:

1. `Mouth_Smile`: elevação dos cantos da boca.
2. `Mouth_Smile_Open`: sorriso com abertura.
3. `Mouth_Frown`: rebaixamento dos cantos.
4. `Mouth_Open`: abertura da mandíbula e dos lábios.
5. `Mouth_Press`: compressão dos lábios.
6. `Mouth_Pout`: leve projeção dos lábios.
7. `Mouth_O`: arredondamento da boca.
8. `Mouth_Asymmetry`: assimetria dos cantos.

Evitar sorrisos excessivamente largos. Lenora deve possuir uma expressividade delicada, com movimentos labiais relativamente sutis.

### D. BOCHECHAS E MANDÍBULA

Criar controles adicionais:

- `Cheek_Raise`: elevação das bochechas.
- `Cheek_Puff`: expansão das bochechas.
- `Jaw_Open`: abertura da mandíbula.
- `Jaw_Left`: deslocamento lateral da mandíbula.
- `Jaw_Right`: deslocamento lateral da mandíbula.
- `Chin_Raise`: tensão na região do queixo.

Esses controles devem complementar as expressões, e não substituir os movimentos principais dos olhos e da boca.

## 5. EXPRESSÕES FACIAIS PRINCIPAIS

Abaixo estão as expressões que devem ser desenvolvidas como combinações dos controles anteriores.

### 01. NEUTRA

Objetivo: estabelecer o rosto original de Lenora.

- Sobrancelhas relaxadas.
- Olhos naturalmente abertos.
- Lábios unidos sem tensão.
- Mandíbula em repouso.
- Ausência de rugas ou contrações artificiais.

Esta expressão será a referência de comparação de todas as outras.

### 02. ALEGRIA

Objetivo: representar felicidade genuína.

- Cantos da boca elevados.
- Bochechas ligeiramente levantadas.
- Olhos suavemente estreitados.
- Pequena elevação das pálpebras inferiores.
- Sobrancelhas discretamente relaxadas.

O sorriso deve ser espontâneo, sem parecer uma expressão publicitária ou artificial.

### 03. SORRISO DISCRETO

Objetivo: criar uma expressão de satisfação, simpatia ou felicidade contida.

- Elevação moderada dos cantos da boca.
- Lábios preferencialmente fechados.
- Olhos suavemente relaxados.
- Pequena elevação das bochechas.

Essa expressão deve ser particularmente natural, adequada a diálogos cotidianos.

### 04. SURPRESA

Objetivo: transmitir espanto imediato.

- Elevação das duas sobrancelhas.
- Abertura ampliada dos olhos.
- Elevação das pálpebras superiores.
- Boca ligeiramente aberta.
- Mandíbula discretamente abaixada.

Não exagerar na abertura ocular. A surpresa deve continuar parecendo humana.

### 05. TRISTEZA — EXPRESSÃO PRIORITÁRIA

Esta é uma das expressões mais importantes da personagem e merece tratamento especial.

A principal inspiração é a expressividade de Natalie Portman como Padmé Amidala.

O elemento mais característico é o arqueamento da região interna das sobrancelhas para cima.

A execução deve seguir estes parâmetros:

- Elevar significativamente as extremidades internas das sobrancelhas.
- Manter as extremidades externas relativamente estáveis ou discretamente rebaixadas.
- Produzir um arco ascendente na região central das sobrancelhas.
- Abaixar suavemente as pálpebras superiores.
- Produzir uma leve elevação das pálpebras inferiores.
- Rebaixar discretamente os cantos da boca.
- Manter os lábios ligeiramente separados ou suavemente comprimidos.
- Evitar franzimento agressivo da testa.

A expressão deve transmitir vulnerabilidade, sofrimento emocional, decepção e tristeza profunda.

Atenção: não confundir essa expressão com raiva. O movimento interno das sobrancelhas deve ser ascendente, e não simplesmente convergente e descendente.

É importante criar pelo menos três intensidades:

- Tristeza leve: olhos suavemente abatidos e sobrancelhas discretamente elevadas.
- Tristeza moderada: arqueamento mais perceptível e cantos da boca rebaixados.
- Tristeza intensa: olhos marejados, sobrancelhas bastante elevadas na região interna e lábios ligeiramente trêmulos ou comprimidos.

### 06. MEDO

Objetivo: representar apreensão e insegurança.

- Elevação das sobrancelhas, especialmente na região interna.
- Olhos bastante abertos.
- Pálpebras inferiores tensionadas.
- Boca ligeiramente aberta.
- Pequena retração dos lábios.

Diferenciar do espanto: no medo, existe tensão muscular e uma sensação de vulnerabilidade.

### 07. IRRITAÇÃO

Objetivo: demonstrar descontentamento.

- Sobrancelhas aproximadas.
- Região interna das sobrancelhas discretamente abaixada.
- Olhos estreitados.
- Lábios comprimidos.
- Pequena tensão na mandíbula.

Evitar transformar toda irritação em uma expressão de raiva extrema.

### 08. RAIVA

Objetivo: representar indignação ou fúria.

- Sobrancelhas fortemente aproximadas e abaixadas.
- Olhos estreitados.
- Região inferior da testa tensionada.
- Lábios comprimidos ou ligeiramente abertos.
- Mandíbula contraída.

A intensidade deve ser ajustável.

### 09. DETERMINAÇÃO

Objetivo: transmitir firmeza e confiança.

- Sobrancelhas levemente abaixadas.
- Olhar direcionado e concentrado.
- Pálpebras discretamente estreitadas.
- Lábios fechados e firmes.
- Mandíbula estável.

A expressão deve transmitir convicção, não agressividade.

### 10. DESCONFIANÇA

Objetivo: demonstrar dúvida ou suspeita.

- Uma sobrancelha ligeiramente elevada.
- A outra permanece relativamente neutra ou discretamente abaixada.
- Olhos estreitados.
- Pequena assimetria na boca.
- Cabeça opcionalmente inclinada.

A assimetria é fundamental para essa expressão.

### 11. TERNURA

Objetivo: transmitir afeto e delicadeza.

- Sobrancelhas relaxadas.
- Olhos suavemente estreitados.
- Bochechas discretamente elevadas.
- Pequeno sorriso.
- Lábios relaxados.

É uma expressão calorosa, sem necessariamente representar alegria intensa.

### 12. DECEPÇÃO

Objetivo: demonstrar tristeza acompanhada de frustração.

- Sobrancelhas internas elevadas, mas menos intensamente do que na tristeza profunda.
- Olhar direcionado ligeiramente para baixo.
- Pálpebras superiores discretamente abaixadas.
- Cantos da boca rebaixados.
- Lábios levemente comprimidos.

A diferença entre tristeza e decepção deve ser perceptível.

## 6. RECOMENDAÇÕES PARA A IMPLEMENTAÇÃO NO BLENDER

A organização técnica deve facilitar a utilização posterior das expressões dentro do jogo.

Estrutura recomendada:

1. Criar uma malha facial neutra.
2. Aplicar topologia adequada às regiões dos olhos, boca e sobrancelhas.
3. Criar Shape Keys individuais para os movimentos musculares simulados.
4. Combinar essas Shape Keys para produzir as expressões completas.
5. Desenvolver expressões em diferentes intensidades.
6. Criar correções para evitar deformações indesejadas durante combinações.
7. Testar as expressões em diferentes ângulos de câmera.

Cada Shape Key deve ter controles de intensidade de 0 a 1, permitindo interpolação gradual.

Também é importante desenvolver controles independentes para o lado esquerdo e direito do rosto. Isso permitirá expressões assimétricas e movimentos mais naturais.

Não criar apenas doze Shape Keys correspondentes às doze emoções. O ideal é construir um sistema modular, no qual os movimentos faciais básicos possam ser combinados para gerar essas emoções e outras variações.

## 7. CONSISTÊNCIA E QUALIDADE DAS DEFORMAÇÕES

Durante o desenvolvimento, observar especialmente:

- Ausência de interseções entre pálpebras e globos oculares.
- Preservação do formato original dos olhos.
- Ausência de deformações abruptas nas bochechas.
- Preservação do contorno dos lábios.
- Movimento coerente da mandíbula.
- Continuidade da superfície facial.
- Ausência de alterações indesejadas na silhueta do rosto.
- Coerência entre as expressões em vistas frontais e laterais.

É recomendável testar combinações de expressões, como tristeza com surpresa, alegria com surpresa, tristeza com decepção e determinação com irritação.

As transições entre as expressões devem ser suaves, sem mudanças repentinas de volume.

## 8. DIREÇÃO ARTÍSTICA FINAL

A referência de Natalie Portman como Padmé deve ser utilizada principalmente para compreender como as emoções aparecem no rosto, especialmente nos olhos e nas sobrancelhas.

Não se pretende reproduzir literalmente os traços físicos da atriz.

Lenora precisa manter sua própria identidade facial.

A estética final deve combinar:

- A delicadeza de uma personagem de fantasia histórica.
- A expressividade de uma atriz em uma interpretação dramática.
- A clareza geométrica de um modelo de personagem de videogame.
- A suavidade visual de uma escultura digital semirrealista.

O cabelo ruivo e os olhos azul-claros são elementos fundamentais de reconhecimento e devem permanecer consistentes em todas as versões.

## 9. RESULTADO ESPERADO

Ao finalizar, esperamos ter:

1. Um modelo facial neutro definitivo de Lenora Arin.
2. Um conjunto modular de Shape Keys.
3. Doze expressões emocionais principais.
4. Controles para diferentes intensidades de cada emoção.
5. Possibilidade de expressões assimétricas.
6. Um sistema que permita combinar emoções sem comprometer a anatomia.
7. Um rosto facilmente reconhecível em qualquer estado emocional.

## PRINCÍPIO FINAL DE EXECUÇÃO

Não queremos apenas um rosto bonito com várias expressões desenhadas. Queremos uma estrutura facial tridimensional funcional, com deformações controláveis, anatomicamente coerentes e suficientemente versáteis para sustentar a atuação de uma personagem dentro de um videogame.

Lenora deve conseguir comunicar emoções complexas sem precisar de animações exageradas. Seu olhar e suas sobrancelhas devem ser os principais instrumentos de interpretação.

A tristeza, em particular, deve ser reconhecível pelo arqueamento ascendente das sobrancelhas internas, pelo abatimento delicado das pálpebras e pela tensão sutil dos lábios.

A prioridade é preservar a identidade de Lenora enquanto se amplia sua capacidade expressiva.

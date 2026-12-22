# Regras do jogo

Os números e as condições do duelo da Missão 1.

## O Tordo

A jogadora pode manter o motivo em segredo ou pagar pela franqueza. O duelo segue o livro de diálogos (docs/a_senhora_do_vale_dialogos.pdf), com os números sugeridos nele, aprovados para calibrar em teste:

- Desconfiança começa em 30, Interesse e Exposição em 0. A primeira resposta (1.2) já mexe nos medidores. O tom de cada opção não aparece: ela vê só a frase.
- Duas abordagens (Dever, Ambição, Luto), depois a isca (1.4) e o veredicto (1.6). Ameaça (exige o corredor) e Verdade encerram o duelo na hora.
- Veredicto: Exposição a partir de 40 leva a "Ele entendeu tudo" (1.8b). Interesse 45 ou mais abre a contraproposta; aceita, dá permissão plena com Desconfiança até 25 e vigiada acima disso. Interesse de 20 a 44 com Desconfiança até 50 dá vigiada. O resto é recusa.
- Ameaça: Desconfiança até 40, sem Theon revelado, faz Mindinho ceder (aliado temeroso). Acima disso ele finge ceder e manda ordens secretas a Lothor.
- Leituras de Mindinho (1.5), uma vez cada e com pausa visível: luto repetido ou depois do tom doce, o mesmo tom três vezes, "nada" seguido de ambição, abordagem repetida, demora acima de 8 s, resposta abaixo de 1 s, Desconfiança abaixo de 15 ou acima de 70.
- Recusa abre três alavancas (Royce, a carta do baú, a moeda das celas do céu), cada uma levando à segunda subida (1.9d) com permissão plena, e a fuga noturna com ou sem Mya (1.10).
- Despedidas nos Portões (1.11): Robin, Harry (pode entrar na escolta, com afeto), Mya e, na vigiada, Lothor.

Os valores estão em data/dialogues/tordo.json.

A Porta da Lua habilita Ameaça. Após recusa, Royce abre nova audiência. A revelação sobre Theon sobrevive à negociação. A fuga abre mão da escolta e do estandarte. Lothor é obrigatório na permissão vigiada. O roteiro completo está em HISTORIA.md.

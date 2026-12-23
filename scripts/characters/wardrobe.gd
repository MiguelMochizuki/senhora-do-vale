extends RefCounted
## What Eleonora can wear, after docs/arte/ELEONORA_LOOKS.md. Dresses come from
## tools/wardrobe.py, hairstyles from
## tools/hairstyles.py. The two choices live in the save as "vestido" and
## "penteado"; any dress goes with any hairstyle, "par" is the suggestion.
##
## coat, lining, thread, leather and sole colour sleeves, hose and shoes.
## rosto: colours for the drawn features, by material name. corado: strength
## of the blush. brinco: earring colour. luva: glove colour, dedos if the
## fingers are covered too.

const DRESSES := {
	"costume": {"nome": "O azul da casa", "par": "vale",
		"frase": "O azul é da casa. A maneira de respirar dentro dele, tive de aprender sozinha.",
		"coat": "6886a6", "lining": "384563", "thread": "edcb8d", "leather": "432c2b", "sole": "211922", "brinco": "d5dbe6"},
	"banquete": {"nome": "O azul do banquete", "par": "alta",
		"frase": "Num banquete, ninguém escuta o que eu digo. Olham para a cauda. Eu aproveito.",
		"coat": "1d2a5c", "lining": "131c42", "thread": "d5dbe6", "leather": "1b2348", "sole": "10152c", "brinco": "f3eee6",
		"rosto": {"Sombra": "55608f", "Labio": "94434f", "LabioBaixo": "a95a63", "LabioLuz": "bd757a"}},
	"corte": {"nome": "A lavanda da corte", "par": "rede",
		"frase": "Com estas mangas não se segura nada. Na corte é uma vantagem: quem tem as mãos cheias já está pedindo.",
		"coat": "9a96ae", "lining": "7d7894", "thread": "e0e3ec", "leather": "8a84a5", "sole": "55506e", "brinco": "e0e3ec",
		"rosto": {"Sombra": "b8a3c4", "Labio": "b0676b", "LabioBaixo": "c18183", "LabioLuz": "d09a99"}},
	"realeza": {"nome": "O brocado real", "par": "vale",
		"frase": "Dizem que governar pesa. O brocado pesa mais, e ninguém me viu curvar.",
		"coat": "363e4c", "lining": "262c38", "thread": "8b8a86", "leather": "22262f", "sole": "14171d", "brinco": "cfccc4",
		"rosto": {"Sombra": "8b93b5"}},
	"vinho": {"nome": "O vinho das rosas", "par": "folha",
		"frase": "Nesta cor, o vinho derramado não aparece. Num banquete, nem tudo o que se derrama é vinho.",
		"coat": "43252d", "lining": "75595a", "thread": "8f7a5a", "leather": "2f1a20", "sole": "1c0f13", "brinco": "8f7a5a",
		"rosto": {"Sombra": "b98078", "Labio": "9c3f49", "LabioBaixo": "b0565e", "LabioLuz": "c4757a"}},
	"lua": {"nome": "O marfim da lua", "par": "rede",
		"frase": "Contei as pérolas uma vez, para não responder a um lorde. Ele desistiu antes de mim.",
		"coat": "8f9197", "lining": "85888f", "thread": "74777f", "leather": "7b7d84", "sole": "55575d", "brinco": "d9d6cf",
		"rosto": {"Sombra": "bfb3c0", "Labio": "b86a6c", "LabioBaixo": "c98683", "LabioLuz": "d8a29c"}},
	"esmeralda": {"nome": "O verde da hera", "par": "folha",
		"frase": "A hera não pede licença à pedra. Sobe devagar, e um dia é ela que segura a torre.",
		"coat": "38463e", "lining": "2c3832", "thread": "857a5c", "leather": "2a332d", "sole": "171d19", "brinco": "857a5c",
		"rosto": {"Sombra": "b58f6e"}},
	"aurora": {"nome": "O rosa da aurora", "par": "coroa",
		"frase": "Acham que é vestido de menina. Deixo que achem, até a hora da conversa.",
		"coat": "8a7272", "lining": "96807c", "thread": "8f7f68", "leather": "6f5b5a", "sole": "4a3c3b", "brinco": "d6cec6",
		"rosto": {"Sombra": "dba7a0", "Labio": "bb6569", "LabioBaixo": "cc8281", "LabioLuz": "da9f9a"}},
	"viagem": {"nome": "O marfim da estrada", "par": "sela",
		"frase": "Enfim, uma roupa que me pergunta para onde, e não com quem.",
		"coat": "efe4cc", "lining": "e6dabf", "thread": "d8ad5c", "leather": "5a1f2b", "sole": "33141b", "luva": "5a1f2b", "dedos": true,
		"corado": 0.05, "rosto": {"Sombra": "dc9f86"}},
	"winterfell": {"nome": "O cinza de Winterfell", "par": "norte",
		"frase": "De longe, é só cinza. De perto, é a cor de casa.",
		"coat": "545a64", "lining": "434852", "thread": "3a3d44", "leather": "3b3938", "sole": "1f1e1f",
		"corado": 0.05, "rosto": {"Sombra": "cc9182"}},
	"discreta": {"nome": "O verde de ninguém", "par": "ninguem",
		"frase": "O rosto se esconde com um capuz. Difícil é esconder que me ensinaram a entrar primeiro.",
		"coat": "646846", "lining": "4d5136", "thread": "4a3322", "leather": "5d3f2b", "sole": "2c1f18", "luva": "7a7360",
		"corado": 0.02, "rosto": {"Sombra": "b98775", "Labio": "b06d62", "LabioBaixo": "c18577", "LabioLuz": "cd9688"}},
	"luto": {"nome": "O celeste do luto", "par": "recolhida",
		"frase": "O véu não esconde que choro. Esconde quando paro.",
		"coat": "8595a3", "lining": "353f55", "thread": "8a909b", "leather": "2c3547", "sole": "1a202c",
		"corado": 0.012, "rosto": {"Sombra": "dba58f", "Labio": "c08278", "LabioBaixo": "cf9a8e", "LabioLuz": "dbab9e"}},
	"manto": {"nome": "O manto dos catorze anos", "par": "catorze",
		"frase": "Já não me serve. Nunca foi por isso que o guardei.",
		"coat": "6f8197", "lining": "62738a", "thread": "565b62", "leather": "5a4a40", "sole": "2a2320",
		"rosto": {"Sombra": "dba189"}},
	"camisola": {"nome": "A camisola de linho", "par": "ondas",
		"frase": "Linho liso, nenhum bordado. À noite, ninguém me pede que eu seja a casa inteira.",
		"coat": "f5eee1", "lining": "f5eee1", "thread": "a9c1de", "leather": "d8c7b4", "sole": "a8937f",
		"rosto": {"Sombra": "dba189"}},
}
const HAIRS := {
	"folha": "Meio preso em ondas", "vale": "A coroa do Vale", "alta": "A coroa alta", "rede": "A rede de prata", "sela": "A trança de sela",
	"norte": "A coroa do Norte", "ninguem": "A trança de ninguém", "recolhida": "A trança recolhida",
	"catorze": "A trança dos catorze anos", "ondas": "Ondas soltas", "coroa": "Coroa de flores",
	"coque": "Coque com pérolas", "rabo": "Rabo alto trançado",
}


static func dress_of(state: Dictionary) -> String:
	var id: Variant = state.get("vestido", "costume")
	return id if id is String and DRESSES.has(id) else "costume"


static func hair_of(state: Dictionary) -> String:
	var id: Variant = state.get("penteado", "vale")
	return id if id is String and HAIRS.has(id) else "vale"

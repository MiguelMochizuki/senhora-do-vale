extends RefCounted
## What Eleonora can wear, after docs/ELEONORA_LOOKS.md. Dresses come from
## tools/wardrobe.py (and costume.py for the first), hairstyles from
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
		"coat": "9dbfdc", "lining": "2b4482", "thread": "7ea8d0", "leather": "27438f", "sole": "16244f",
		"corado": 0.012, "rosto": {"Sombra": "dba58f", "Labio": "c08278", "LabioBaixo": "cf9a8e", "LabioLuz": "dbab9e"}},
	"manto": {"nome": "O manto dos catorze anos", "par": "catorze",
		"frase": "Já não me serve. Nunca foi por isso que o guardei.",
		"coat": "6f8197", "lining": "62738a", "thread": "565b62", "leather": "5a4a40", "sole": "2a2320",
		"rosto": {"Sombra": "dba189"}},
	"camisola": {"nome": "A camisola de linho", "par": "ondas", "frase": "",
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

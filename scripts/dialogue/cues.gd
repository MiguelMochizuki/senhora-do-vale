extends RefCounted
## What the book asks of the body. A stage direction names who moves and how;
## a spoken line gets its gesture from the book, from what it says, or from
## the habits of whoever says it (data/dialogues/gestos.json).

const FILE := "res://data/dialogues/gestos.json"
## Words that open a line and the gesture they bring.
const OPENINGS := {"Não": "nega", "Nunca": "nega", "Nem ": "nega", "Sim": "assente", "Está bem": "concorda", "Eu sei": "concorda", "Obrigad": "despede", "Talvez": "pondera", "Se ": "pondera",
	"Espere": "acalma", "Calma": "acalma", "Desculp": "recolhe", "Perdão": "recolhe", "Adeus": "despede", "Venha": "convida", "Vem": "convida"}
## Words anywhere in the line.
const WORDS := {
	"conta": ["primeiro", "três ", "quatro ", "sete ", "mil "],
	"aponta": ["Olhe ", "Veja ", " ali", "aquele ", "aquela "],
	"guarda": ["coração", "saudade", "eu juro", "prometo"],
	"lembra": ["minha mãe", "meu pai", "lembr", "criança", "quando eu era"],
	"sonha": ["estrela", "sonh"],
	"pesa": ["escolh", " ou "],
	"une": ["junt", "nós dois"],
	"traca": ["mapa", "caminho", "estrada"],
	"suspira": ["cansad", "tarde demais"],
}
const QUESTIONS := ["duvida", "lado", "aproxima", "palmas", "escuta", "procura"]
## The face that comes with a gesture when the line has none of its own.
const FACES := {
	"ri": "sorridente", "chora": "triste", "encolhe": "medo", "baixa": "decepcionada", "queixo": "desconfiada", "cruza": "irritada", "peito": "terna",
	"boca": "surpresa", "vira": "surpresa", "espada": "determinada", "conta": "determinada", "nega": "determinada", "reverencia": "discreto",
	"palmas": "discreto", "oferece": "terna", "inclina": "discreto",
	"duvida": "desconfiada", "hesita": "decepcionada", "recolhe": "triste", "abraca": "triste", "firme": "determinada", "guarda": "terna",
	"lembra": "terna", "sonha": "discreto", "suspira": "decepcionada", "convida": "discreto", "aproxima": "terna", "despede": "terna",
	"cora": "discreto", "tempora": "decepcionada", "afasta": "decepcionada", "ombro": "desconfiada", "acalma": "terna", "concorda": "discreto",
}
## A line this short is said with the head alone.
const BRIEF := 24
const HEAD_ONLY := {"pondera": "lado", "procura": "longe", "traca": "assente", "pesa": "lado", "duvida": "lado", "convida": "inclina", "lembra": "longe",
	"une": "assente", "aproxima": "inclina", "acalma": "assente", "maos": "baixa", "palmas": "lado", "conta": "assente", "aberta": "assente", "cruza": "quieta", "aponta": "ergue", "espada": "ergue"}

var _table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FILE))
var _last := ""


## Who acts in the narration [param id] and how: [who, gesture] and perhaps
## the steps and the turn; empty when it moves nobody.
func direction(id: String) -> Array:
	return _table.rubricas.get(id, [])


## The gesture for a spoken line. Never the same twice in a row, unless the
## book asks for it.
func gesture(said: Dictionary) -> String:
	var id: String = said.get("id", "")
	if _table.falas.has(id):
		_last = _table.falas[id]
		return _last
	var text: String = said.get("text", "")
	var found := _from_words(text)
	if found == "" or found == _last:
		var habits: Array = _table.repertorio.get(said.get("who", ""), _table.repertorio[""])
		var turn := hash(id + text)
		found = habits[turn % habits.size()]
		if found == _last:
			found = habits[(turn + 1) % habits.size()]
	if text.length() < BRIEF:
		found = HEAD_ONLY.get(found, found)
	_last = found
	return found


func face(gesture_name: String) -> String:
	return FACES.get(gesture_name, "neutral")


func _from_words(text: String) -> String:
	for opening: String in OPENINGS:
		if text.begins_with(opening):
			return OPENINGS[opening]
	for name: String in WORDS:
		for word: String in WORDS[name]:
			if word in text:
				return name
	return QUESTIONS[text.length() % QUESTIONS.size()] if text.ends_with("?") else ""

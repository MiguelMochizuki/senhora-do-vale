extends RefCounted
## What she can read: diaries, books and memories, split into pages that fit
## the card.

const TEXTS := "res://data/items/textos.json"
## Tallest text of a sheet, leaving room for the title and two buttons.
const SHEET := 470.0

var texts: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TEXTS))
var ui: CanvasLayer


func _init(panel: CanvasLayer) -> void:
	ui = panel


## Splits a text into sheets that fit the card, measured with the letters in
## use: the serif is wider on some computers than on others.
func pages(id: String) -> Array:
	var entry: Dictionary = texts[id]
	var result := []
	var current := ""
	for paragraph: String in ([entry.note] if entry.note else []) + Array(entry.text.split("\n\n", false)):
		var longer: String = current + ("\n\n" if current else "") + paragraph
		if current and ui.height_of(longer) > SHEET:
			result.append(current)
			longer = paragraph
		current = longer
	result.append(current)
	return result


## One page of a diary, book or memory; [param back] is the way out.
func show(id: String, part: int, back: Callable) -> void:
	var sheets := pages(id)
	var kind: String = {"diario": "Diário", "livro": "Livro", "lembranca": "Lembrança"}[texts[id].kind]
	var title: String = kind + "   /   " + texts[id].title + ("   %d/%d" % [part + 1, sheets.size()] if sheets.size() > 1 else "")
	var choices := {}
	if part + 1 < sheets.size():
		choices["Continuar"] = show.bind(id, part + 1, back)
	choices["Voltar"] = back
	ui.page(title, sheets[part], choices)

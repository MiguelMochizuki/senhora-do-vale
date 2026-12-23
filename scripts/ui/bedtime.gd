extends RefCounted
## The pages between two days: the bed, the hours awake and the dreams.

const Nights = preload("res://scripts/persistence/nights.gd")
const DREAMS := "res://data/dialogues/sonhos.json"
const AWAKE := {24.0: "Meia-noite. O fogo baixa e ninguém mais fala.", 27.0: "Três da manhã. As mãos ficam frias e as ideias, lentas."}
const WORN := ["", "Os olhos pesam. Dormir cedo resolve.", "Tudo chega um pouco atrasado: as palavras, as mãos, a paciência.", "O corpo não aguenta outra noite em claro."]

## How dark the picture is while she is still awake.
const DUSK := 0.62

var game: Node
var bed := ""
var count := 1
## A chapter ends here: she must sleep before the next one.
var chapter := false
var after: Callable


func _init(owner_game: Node) -> void:
	game = owner_game


static func read() -> Array:
	return JSON.parse_string(FileAccess.get_file_as_string(DREAMS)).sonhos


## Lies down at [param place], a bed of nights.gd; [param then] is the
## morning. Where no night passes, it is called at once.
func open(place: String, ends_chapter: bool, then: Callable) -> void:
	bed = place
	count = Nights.length(game.state, bed)
	chapter = ends_chapter
	after = then
	if count == 0:
		then.call()
		return
	if not chapter:
		Nights.dusk(game.state)
	page()


## The bed at this hour: wait, sleep or stay awake.
func page() -> void:
	var state: Dictionary = game.state
	var title := "Noite %d   •   %s" % [int(Nights.of(state).dia), Nights.clock(state)]
	if not Nights.may_sleep(state):
		game.ui.page(title.replace("Noite", "Dia"), "Ainda é cedo para dormir. O próximo capítulo começa depois desta noite.", {"Esperar a noite cair": wait})
		return
	darken(DUSK)
	var text: String = AWAKE.get(float(Nights.of(state).hora), "É hora de dormir.")
	if count > 1:
		text += "\n\nSão %d noites até o próximo lugar. O que ela fizer hoje, fará em todas." % count
	if Nights.tired(state):
		text += "\n\n" + WORN[Nights.tired(state)]
	var choices := {"Dormir": sleep}
	if Nights.may_stay_up(state) and not (chapter and float(state.noites.hora) >= Nights.VIGIL[2]):
		choices["Ficar acordada"] = stay
	game.ui.page(title, text, choices)


func wait() -> void:
	Nights.dusk(game.state)
	page()


func stay() -> void:
	Nights.stay_up(game.state)
	if float(game.state.noites.hora) < Nights.VIGIL.back():
		page()
		return
	Nights.vigil(game.state, count)
	wake()


func sleep() -> void:
	Nights.sleep(game.state, count)
	var night: Dictionary = game.state.noites
	if int(night.sonhos) >= game.dreams.size():
		wake()
		return
	var lines: Array = game.dreams[int(night.sonhos)].texto
	night.sonhos = int(night.sonhos) + 1
	game.ui.veil.scene()
	darken(1.0)
	dream(lines, 0)


func darken(strength: float) -> void:
	game.ui.night.modulate.a = strength
	game.ui.night.show()


## A bad dream, one sentence at a time over the dark.
func dream(lines: Array, at: int) -> void:
	if at + 1 < lines.size():
		game.ui.speech("Sonho", lines[at], {"Continuar": dream.bind(lines, at + 1)})
	else:
		game.ui.speech("Sonho", lines[at], {"Acordar": wake})


func wake() -> void:
	game.ui.night.hide()
	after.call()

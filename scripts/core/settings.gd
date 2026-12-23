extends RefCounted
## The player's preferences: read at the start, changed on their own page and
## written to a file apart from the saved games.

const Controls = preload("res://scripts/core/controls.gd")
const ControlsPage = preload("res://scripts/ui/controls_page.gd")
const FILE := "user://prefs.cfg"
const LOUD := -8.0
const MUTE := -80.0

var view: Camera3D
var ui: CanvasLayer
var music: AudioStreamPlayer
## Where Voltar leads.
var leave: Callable


## Keeps what the preferences change and applies the file, if there is one.
func setup(camera: Camera3D, panel: CanvasLayer, sound: AudioStreamPlayer, back: Callable) -> void:
	view = camera
	ui = panel
	music = sound
	leave = back
	music.volume_db = LOUD
	Controls.reset()
	var prefs := ConfigFile.new()
	if prefs.load(FILE) != OK:
		return
	view.sensitivity = prefs.get_value("game", "mouse", view.sensitivity)
	view.inverted = prefs.get_value("game", "inverted", false)
	Controls.read(prefs)
	ui.font_size = prefs.get_value("game", "size", 20)
	ui.gradual = prefs.get_value("game", "gradual", true)
	ui.markers.wanted = prefs.get_value("game", "marks", true)
	ui.minimap.wanted = prefs.get_value("game", "minimap", true)
	music.volume_db = prefs.get_value("game", "volume", LOUD)
	view.get_viewport().msaa_3d = prefs.get_value("game", "msaa", Viewport.MSAA_2X)


func save() -> void:
	var prefs := ConfigFile.new()
	prefs.set_value("game", "mouse", view.sensitivity)
	prefs.set_value("game", "inverted", view.inverted)
	Controls.write(prefs)
	prefs.set_value("game", "size", ui.font_size)
	prefs.set_value("game", "gradual", ui.gradual)
	prefs.set_value("game", "marks", ui.markers.wanted)
	prefs.set_value("game", "minimap", ui.minimap.wanted)
	prefs.set_value("game", "volume", music.volume_db)
	prefs.set_value("game", "msaa", view.get_viewport().msaa_3d)
	prefs.save(FILE)


## The page of settings, each line with its present value.
func page() -> void:
	var window := view.get_window()
	ui.page("Configurações", "", {
		"Controles\tteclas e botões": open_controls,
		"Sensibilidade\t%.1f" % (view.sensitivity * 1000): _change.bind(_next_sensitivity),
		"Câmera na vertical\t" + ("invertida" if view.inverted else "normal"): _change.bind(_invert),
		"Tamanho do texto\t" + ("grande" if ui.font_size > 20 else "normal"): _change.bind(_next_size),
		"Texto das falas\t" + ("aos poucos" if ui.gradual else "inteiro"): _change.bind(_toggle_gradual),
		"Círculos nos lugares\t" + ("ligados" if ui.markers.wanted else "desligados"): _change.bind(_toggle_marks),
		"Minimapa\t" + ("ligado" if ui.minimap.wanted else "desligado"): _change.bind(_toggle_minimap),
		"Som\t" + ("desligado" if _silent() else "ligado"): _change.bind(_toggle_sound),
		"Suavização de bordas\t" + ("desligada" if view.get_viewport().msaa_3d == 0 else "ligada"): _change.bind(_toggle_smoothing),
		"Tela cheia\t" + ("ligada" if window.mode == Window.MODE_FULLSCREEN else "desligada"): _change.bind(_toggle_fullscreen),
		"Voltar": leave})


## Opens the page of keys and buttons over this one.
func open_controls() -> void:
	var keys := ControlsPage.new()
	ui.add_sibling(keys)
	keys.changed.connect(save)
	keys.closed.connect(page)
	ui.sleep(true)
	keys.open(ui)


func _invert() -> void:
	view.inverted = not view.inverted


func _change(action: Callable) -> void:
	action.call()
	save()
	page()


func _silent() -> bool:
	return music.volume_db < -50


func _next_sensitivity() -> void:
	view.sensitivity = 0.0015 if view.sensitivity > 0.004 else view.sensitivity + 0.0015


func _next_size() -> void:
	ui.font_size = 24 if ui.font_size == 20 else 20


func _toggle_gradual() -> void:
	ui.gradual = not ui.gradual


func _toggle_marks() -> void:
	ui.markers.wanted = not ui.markers.wanted


func _toggle_minimap() -> void:
	ui.minimap.wanted = not ui.minimap.wanted


func _toggle_sound() -> void:
	music.volume_db = LOUD if _silent() else MUTE


func _toggle_smoothing() -> void:
	var screen := view.get_viewport()
	screen.msaa_3d = Viewport.MSAA_2X if screen.msaa_3d == 0 else Viewport.MSAA_DISABLED


func _toggle_fullscreen() -> void:
	var window := view.get_window()
	window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

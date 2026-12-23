extends RefCounted
## The player's preferences: read at the start, changed on their own page and
## written to a file apart from the saved games.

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
	var prefs := ConfigFile.new()
	if prefs.load(FILE) != OK:
		return
	view.sensitivity = prefs.get_value("game", "mouse", view.sensitivity)
	ui.font_size = prefs.get_value("game", "size", 20)
	music.volume_db = prefs.get_value("game", "volume", LOUD)
	view.get_viewport().msaa_3d = prefs.get_value("game", "msaa", Viewport.MSAA_2X)


func save() -> void:
	var prefs := ConfigFile.new()
	prefs.set_value("game", "mouse", view.sensitivity)
	prefs.set_value("game", "size", ui.font_size)
	prefs.set_value("game", "volume", music.volume_db)
	prefs.set_value("game", "msaa", view.get_viewport().msaa_3d)
	prefs.save(FILE)


func page() -> void:
	ui.page("Configurações", "Sensibilidade  %.1f    •    Texto  %d px" % [view.sensitivity * 1000, ui.font_size], {
		"Alternar sensibilidade": _change.bind(_next_sensitivity), "Alternar tamanho do texto": _change.bind(_next_size),
		"Som   •   " + ("desligado" if _silent() else "ligado"): _change.bind(_toggle_sound),
		"Suavização de bordas   •   " + ("desligada" if view.get_viewport().msaa_3d == 0 else "ligada"): _change.bind(_toggle_smoothing),
		"Alternar tela cheia": _toggle_fullscreen, "Voltar": leave})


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


func _toggle_sound() -> void:
	music.volume_db = LOUD if _silent() else MUTE


func _toggle_smoothing() -> void:
	var screen := view.get_viewport()
	screen.msaa_3d = Viewport.MSAA_2X if screen.msaa_3d == 0 else Viewport.MSAA_DISABLED


func _toggle_fullscreen() -> void:
	var window := view.get_window()
	window.mode = Window.MODE_WINDOWED if window.mode == Window.MODE_FULLSCREEN else Window.MODE_FULLSCREEN

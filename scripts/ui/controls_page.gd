extends CanvasLayer
## The page where the player gives each action another key or button.

signal changed
signal closed

const Controls = preload("res://scripts/core/controls.gd")
const INK := Color("f3eddf")
const GOLD := Color("eac98b")
const HELP := "Escolha uma ação e aperte a tecla ou o botão novo."

var said := Label.new()
## The action being changed and whether it is the controller's side.
var waiting: Array = []
var _panel: CanvasLayer
## [action, pad] to its button.
var _buttons := {}


## Lays out one row for each action.
func open(panel: CanvasLayer) -> void:
	_panel = panel
	layer = 6
	var paper := ColorRect.new()
	paper.color = Color("0a1b2e")
	paper.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(paper)
	var list := VBoxContainer.new()
	list.position = Vector2(140, 14)
	list.size = Vector2(1000, 690)
	list.add_theme_constant_override("separation", 5)
	add_child(list)
	_label(list, "Controles", 28, GOLD)
	list.add_child(said)
	_ink(said, 16, INK)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 3)
	list.add_child(grid)
	for title: String in ["Ação", "Teclado e mouse", "Controle"]:
		_label(grid, title, 16, GOLD)
	for action: String in Controls.ACTIONS:
		_label(grid, Controls.ACTIONS[action][0], 16, INK).custom_minimum_size.x = 330
		for pad: bool in [false, true]:
			if pad and not Controls.pads[action]:
				_label(grid, "Alavanca esquerda", 16, INK)
			else:
				_buttons[[action, pad]] = _button(grid, "", ask.bind(action, pad), 320)
	_label(list, "No controle, a alavanca direita gira a câmera, A escolhe e B volta.", 15, INK)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	list.add_child(row)
	_button(row, "Voltar ao original", restore, 220)
	_button(row, "Pronto", leave, 220)
	_show(HELP)
	(_buttons[["move_forward", false]] as Button).grab_focus()


func _ink(item: Control, size_px: int, colour: Color) -> void:
	item.add_theme_font_override("font", _panel.serif)
	item.add_theme_font_size_override("font_size", size_px)
	item.add_theme_color_override("font_color", colour)


func _label(parent: Control, text: String, size_px: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	_ink(label, size_px, colour)
	parent.add_child(label)
	return label


func _button(parent: Control, text: String, action: Callable, width: float) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size.x = width
	_ink(button, 16, INK)
	for state: String in ["normal", "hover", "pressed"]:
		button.add_theme_stylebox_override(state, _panel.style("20374b" if state == "normal" else "415e71", 4))
	button.add_theme_stylebox_override("focus", _panel.ring(4))
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _show(message: String) -> void:
	said.text = message
	for place: Array in _buttons:
		_buttons[place].text = "..." if place == waiting else Controls.name_of((Controls.pads if place[1] else Controls.keys)[place[0]])


## Waits for the new key of [param action], or button if [param pad].
func ask(action: String, pad: bool) -> void:
	waiting = [action, pad]
	_show("%s: aperte %s. Esc cancela." % [Controls.ACTIONS[action][0], "o botão novo no controle" if pad else "a tecla nova"])


func restore() -> void:
	Controls.reset()
	changed.emit()
	_show("Os controles voltaram ao original.")


func leave() -> void:
	closed.emit()
	queue_free()


func _input(event: InputEvent) -> void:
	Controls.notice(event)
	if waiting.is_empty():
		if event.is_action_pressed("ui_cancel"):
			get_viewport().set_input_as_handled()
			leave()
		return
	if event is InputEventMouseMotion:
		return
	get_viewport().set_input_as_handled()
	var action: String = waiting[0]
	var pad: bool = waiting[1]
	# Esc is safe to cancel with, except while choosing the pause key itself.
	var gives_up: bool = (event is InputEventKey and event.is_action_pressed("ui_cancel") and (pad or action != "pause")) or (not pad and event is InputEventJoypadButton and event.pressed)
	if gives_up:
		waiting = []
		_show(HELP)
		return
	var binding := Controls.binding_of(event, pad)
	if not binding:
		if event is InputEventKey and event.pressed and not pad:
			_show("Essa tecla já serve às páginas. Escolha outra.")
		return
	var other := Controls.bind(action, binding, pad)
	waiting = []
	changed.emit()
	var table := Controls.pads if pad else Controls.keys
	var news: String = "%s agora é %s." % [Controls.ACTIONS[action][0], Controls.name_of(binding)]
	if other:
		news += " %s passou para %s." % [Controls.ACTIONS[other][0], Controls.name_of(table[other])]
	_show(news)

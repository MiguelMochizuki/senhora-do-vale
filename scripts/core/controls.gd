extends RefCounted
## What each key and controller button does. The rest of the game asks for an
## action ("interact"), never for a key, and writes its hints with names
## between braces: text("{interact}   •   Sair").
##
## A binding is a word: "key:69", "mouse:2", "pad:0" or "axis:5" (a trigger).

const DEADZONE := 0.35
## Action: its name on the controls page, its key, its controller button and
## where it is used. Two actions may share a key if they never meet.
const ACTIONS := {
	"move_forward": ["Andar para a frente", KEY_W, "", "all"],
	"move_back": ["Andar para trás", KEY_S, "", "all"],
	"move_left": ["Andar para a esquerda", KEY_A, "", "all"],
	"move_right": ["Andar para a direita", KEY_D, "", "all"],
	"run": ["Correr ou galopar", KEY_SHIFT, "pad:7", "all"],
	"pause": ["Pausa", KEY_ESCAPE, "pad:6", "all"],
	"interact": ["Interagir", KEY_E, "pad:2", "walk"],
	"jump": ["Pular", KEY_SPACE, "pad:0", "walk"],
	"sneak": ["Passo leve", KEY_CTRL, "pad:9", "walk"],
	"mount": ["Montar e desmontar", KEY_F, "pad:3", "walk"],
	"map": ["Mapa", KEY_M, "pad:4", "walk"],
	"journal": ["Diário", KEY_J, "pad:11", "walk"],
	"strike": ["Golpe", KEY_E, "axis:5", "fight"],
	"guard": ["Guarda", KEY_Q, "axis:4", "fight"],
	"dodge": ["Esquiva", KEY_SPACE, "pad:1", "fight"],
	"retry": ["Recomeçar a lembrança", KEY_R, "pad:3", "memory"],
}
## The left stick always walks: action to its axis and side.
const STICK := {"move_left": [JOY_AXIS_LEFT_X, -1.0], "move_right": [JOY_AXIS_LEFT_X, 1.0], "move_forward": [JOY_AXIS_LEFT_Y, -1.0], "move_back": [JOY_AXIS_LEFT_Y, 1.0]}
## Second ways in, dropped when their key is given to another action.
const EXTRA := {"strike": "mouse:1", "guard": "mouse:2", "journal": "key:%d" % KEY_TAB}
## Keys that pages need: nobody may take them for something else.
const RESERVED := ["key:%d" % KEY_ENTER, "key:%d" % KEY_KP_ENTER]
## Actions that wait for a new press after a page closes, so that the button
## that picked an answer does not also make her jump.
const FRESH := ["interact", "jump", "strike", "guard", "dodge"]
const KEY_NAMES := {KEY_SPACE: "Espaço", KEY_ESCAPE: "Esc", KEY_SHIFT: "Shift", KEY_CTRL: "Ctrl", KEY_ALT: "Alt", KEY_TAB: "Tab",
	KEY_UP: "Seta para cima", KEY_DOWN: "Seta para baixo", KEY_LEFT: "Seta para a esquerda", KEY_RIGHT: "Seta para a direita",
	KEY_BACKSPACE: "Apagar", KEY_DELETE: "Delete", KEY_CAPSLOCK: "Caps Lock"}
const MOUSE_NAMES := {1: "Clique", 2: "Botão direito", 3: "Botão do meio", 8: "Botão lateral 1", 9: "Botão lateral 2"}
const XBOX := {"pad:0": "A", "pad:1": "B", "pad:2": "X", "pad:3": "Y", "pad:4": "View", "pad:6": "Menu", "pad:7": "L3", "pad:8": "R3",
	"pad:9": "LB", "pad:10": "RB", "pad:11": "Direcional para cima", "pad:12": "Direcional para baixo", "pad:13": "Direcional para a esquerda",
	"pad:14": "Direcional para a direita", "axis:4": "LT", "axis:5": "RT"}
## What a PlayStation controller calls the same buttons.
const PLAYSTATION := {"pad:0": "Cruz", "pad:1": "Círculo", "pad:2": "Quadrado", "pad:3": "Triângulo", "pad:4": "Create", "pad:6": "Options",
	"pad:9": "L1", "pad:10": "R1", "axis:4": "L2", "axis:5": "R2"}

## Action to its binding, for the keyboard and mouse and for the controller.
static var keys := {}
static var pads := {}
## Whether the player last touched a controller.
static var with_pad := false
static var _held_over := {}
static var _names := {}


static func _static_init() -> void:
	reset()
	# The engine leaves the pages without A and B.
	for page_key: Array in [["ui_accept", "pad:0"], ["ui_cancel", "pad:1"]]:
		InputMap.action_add_event(page_key[0], _event(page_key[1]))


## Goes back to the original bindings.
static func reset() -> void:
	for action: String in ACTIONS:
		keys[action] = "key:%d" % ACTIONS[action][1]
		pads[action] = ACTIONS[action][2]
	_apply()


## Reads the bindings kept in [param prefs]; whatever is missing or wrong
## stays as the original.
static func read(prefs: ConfigFile) -> void:
	reset()
	for action: String in ACTIONS:
		for pad: bool in [false, true]:
			var kept: Variant = prefs.get_value("pad" if pad else "keys", action, "")
			if kept is String and _fits(kept, pad) and (not pad or pads[action]):
				(pads if pad else keys)[action] = kept
	# A file changed by hand could leave two actions on one key.
	for table: Dictionary in [keys, pads]:
		for action: String in ACTIONS:
			if _rival(table, action, table[action]):
				reset()
				return
	_apply()


static func write(prefs: ConfigFile) -> void:
	for action: String in ACTIONS:
		prefs.set_value("keys", action, keys[action])
		if pads[action]:
			prefs.set_value("pad", action, pads[action])


## Gives [param binding] to [param action]. If another action it can meet had
## it, the two trade places; the name of that action is returned.
static func bind(action: String, binding: String, pad: bool) -> String:
	var table := pads if pad else keys
	if not _fits(binding, pad) or table[action] == "":
		return ""
	var before: String = table[action]
	var traded := ""
	table[action] = binding
	# The key it leaves may in turn belong to a third one: E is both to
	# interact and to strike.
	var other := _rival(table, action, binding)
	while other:
		traded = traded if traded else other
		table[other] = before
		if _rival(table, other, before):
			table[other] = _spare(table, pad)
		other = _rival(table, action, binding)
	_apply()
	return traded


## The binding in an event, or "" if it cannot be one.
static func binding_of(event: InputEvent, pad: bool) -> String:
	var word := ""
	if event is InputEventKey and event.pressed and not event.echo:
		word = "key:%d" % event.keycode
	elif event is InputEventMouseButton and event.pressed:
		word = "mouse:%d" % event.button_index
	elif event is InputEventJoypadButton and event.pressed:
		word = "pad:%d" % event.button_index
	elif event is InputEventJoypadMotion and event.axis_value > 0.6:
		word = "axis:%d" % event.axis
	return word if _fits(word, pad) else ""


static func _fits(binding: String, pad: bool) -> bool:
	var parts := binding.split(":")
	if parts.size() != 2 or not parts[1].is_valid_int() or binding in RESERVED:
		return false
	var number := int(parts[1])
	match parts[0]:
		"key": return not pad and number > 0
		"mouse": return not pad and number > 1 and MOUSE_NAMES.has(number)
		"pad", "axis": return pad and XBOX.has(binding)
	return false


## Another action that may be pressed at the same moment with this binding.
static func _rival(table: Dictionary, action: String, binding: String) -> String:
	var place: String = ACTIONS[action][3]
	for other: String in ACTIONS:
		if other != action and binding and table[other] == binding and (place == ACTIONS[other][3] or "all" in [place, ACTIONS[other][3]]):
			return other
	return ""


## An original binding nobody has now.
static func _spare(table: Dictionary, pad: bool) -> String:
	var all: Array = XBOX.keys() if pad else ACTIONS.values().map(func(one: Array) -> String: return "key:%d" % one[1])
	if not pad:
		for code in range(KEY_A, KEY_Z + 1):
			all.append("key:%d" % code)
	for binding: String in all:
		if binding not in table.values():
			return binding
	return ""


## Writes the bindings where the engine reads them.
static func _apply() -> void:
	_names.clear()
	_held_over.clear()
	for action: String in ACTIONS:
		if InputMap.has_action(action):
			InputMap.action_erase_events(action)
		else:
			InputMap.add_action(action, DEADZONE)
		var ways: Array = [keys[action], pads[action]]
		if EXTRA.has(action) and not _rival(keys, action, EXTRA[action]) and keys[action] != EXTRA[action]:
			ways.append(EXTRA[action])
		for binding: String in ways:
			if binding:
				InputMap.action_add_event(action, _event(binding))
		if STICK.has(action):
			var tilt := InputEventJoypadMotion.new()
			tilt.axis = STICK[action][0]
			tilt.axis_value = STICK[action][1]
			tilt.device = -1
			InputMap.action_add_event(action, tilt)


## The engine's event for a binding, from any device.
static func _event(binding: String) -> InputEvent:
	var number := int(binding.get_slice(":", 1))
	var event: InputEvent
	match binding.get_slice(":", 0):
		"key":
			event = InputEventKey.new()
			event.keycode = number
		"mouse":
			event = InputEventMouseButton.new()
			event.button_index = number
		"pad":
			event = InputEventJoypadButton.new()
			event.button_index = number
		"axis":
			event = InputEventJoypadMotion.new()
			event.axis = number
			event.axis_value = 1.0
	event.device = -1
	return event


# --- reading ----------------------------------------------------------------


## Whether [param action] is down now.
static func held(action: String) -> bool:
	var down := Input.is_action_pressed(action)
	if _held_over.has(action):
		if down:
			return false
		_held_over.erase(action)
	return down


## Ignores what is down until it is let go: a page has just closed.
static func settle() -> void:
	for action: String in FRESH:
		if Input.is_action_pressed(action):
			_held_over[action] = true


## Where the player pushes: x to the right, y backwards, at most 1 long.
static func direction() -> Vector2:
	return Input.get_vector("move_left", "move_right", "move_forward", "move_back", DEADZONE)


## The right stick, with its dead centre taken out.
static func gaze() -> Vector2:
	var there := Input.get_connected_joypads()
	if there.is_empty():
		return Vector2.ZERO
	var tilt := Vector2(Input.get_joy_axis(there[0], JOY_AXIS_RIGHT_X), Input.get_joy_axis(there[0], JOY_AXIS_RIGHT_Y))
	return tilt.normalized() * smoothstep(0.15, 1.0, tilt.length())


## The action an event starts, among [param wanted]; "" if none.
static func pressed(event: InputEvent, wanted: Array) -> String:
	for action: String in wanted:
		# A trigger or a stick speaks at every hair's breadth: count one push.
		if event.is_action_pressed(action) and (event is not InputEventJoypadMotion or Input.is_action_just_pressed(action)):
			return action
	return ""


## Notices whether the player is on the keyboard or on a controller.
static func notice(event: InputEvent) -> void:
	var pad: bool = event is InputEventJoypadButton or (event is InputEventJoypadMotion and absf(event.axis_value) > 0.5)
	var desk: bool = event is InputEventKey or event is InputEventMouseButton
	if (pad or desk) and pad != with_pad:
		with_pad = pad
		_names.clear()


# --- names ------------------------------------------------------------------


## [param template] with {action} replaced by what the player must press.
## {walk} is the four ways to walk and {steer} the two sides.
static func text(template: String) -> String:
	if _names.is_empty():
		for action: String in ACTIONS:
			_names[action] = _called(action)
		_names["walk"] = "Alavanca esquerda" if with_pad else _four()
		_names["steer"] = "Alavanca esquerda" if with_pad else name_of(keys.move_left) + " / " + name_of(keys.move_right)
	return template.format(_names)


## Everything that starts an action: "Clique ou E".
static func _called(action: String) -> String:
	if with_pad:
		return name_of(pads[action]) if pads[action] else "Alavanca esquerda"
	var main := name_of(keys[action])
	var extra: String = EXTRA.get(action, "")
	if extra.begins_with("mouse") and extra != keys[action] and not _rival(keys, action, extra):
		return name_of(extra) + " ou " + main
	return main


static func _four() -> String:
	var names: Array = ["move_forward", "move_left", "move_back", "move_right"].map(func(action: String) -> String: return name_of(keys[action]))
	return ("" if names.all(func(one: String) -> bool: return one.length() == 1) else " / ").join(names)


## What to call a binding on screen.
static func name_of(binding: String) -> String:
	var number := int(binding.get_slice(":", 1))
	match binding.get_slice(":", 0):
		"key": return KEY_NAMES.get(number, OS.get_keycode_string(number))
		"mouse": return MOUSE_NAMES[number]
		"pad", "axis":
			var there := Input.get_connected_joypads()
			var model := Input.get_joy_name(there[0]).to_lower() if there else ""
			for word in ["ps3", "ps4", "ps5", "dualsense", "dualshock", "playstation", "sony"]:
				if word in model:
					return PLAYSTATION.get(binding, XBOX[binding])
			return XBOX[binding]
	return "—"

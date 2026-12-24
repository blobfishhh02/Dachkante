extends RefCounted
## Einstellungen und Tastenbelegung, gespeichert in user://einstellungen.cfg.

const PATH := "user://einstellungen.cfg"
const ACTIONS := [
	["vor", "Vorwärts"], ["zurueck", "Rückwärts"], ["links", "Links"], ["rechts", "Rechts"],
	["sprung", "Springen"], ["sprint", "Gehen / Sprinten"], ["rutschen", "Rutschen / Stampfer"],
	["dash", "Dash"], ["haken", "Schwingen (halten)"], ["zip", "Zip zum Ziel"], ["neustart", "Neustart"],
]
# Zahlen unter 32 sind Maustasten, alles andere physische Tasten (Leertaste = 32).
const FIRST_KEY := 32
const DEFAULT_BINDS := {
	"vor": KEY_W, "zurueck": KEY_S, "links": KEY_A, "rechts": KEY_D, "sprung": KEY_SPACE,
	"sprint": KEY_SHIFT, "rutschen": KEY_CTRL, "dash": KEY_E, "haken": MOUSE_BUTTON_LEFT,
	"zip": MOUSE_BUTTON_RIGHT, "neustart": KEY_R,
}
const DEFAULTS := {
	"sensitivity": 1.0, "fov": 78.0, "always_sprint": true, "camera_effects": true,
	"invert_y": false, "fullscreen": false,
}

static var values: Dictionary = DEFAULTS.duplicate()
static var binds: Dictionary = DEFAULT_BINDS.duplicate()


static func load_settings() -> void:
	values = DEFAULTS.duplicate()
	binds = DEFAULT_BINDS.duplicate()
	var file := ConfigFile.new()
	if file.load(PATH) == OK:
		for key in DEFAULTS:
			values[key] = file.get_value("allgemein", key, DEFAULTS[key])
		for action in DEFAULT_BINDS:
			binds[action] = file.get_value("tasten", action, DEFAULT_BINDS[action])
	apply()


static func save_settings() -> void:
	var file := ConfigFile.new()
	for key in values:
		file.set_value("allgemein", key, values[key])
	for action in binds:
		file.set_value("tasten", action, binds[action])
	file.save(PATH)


static func apply() -> void:
	for action in binds:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		InputMap.action_erase_events(action)
		InputMap.action_add_event(action, _event(binds[action]))
	if DisplayServer.get_name() != "headless":
		var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		if (DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN) != values.fullscreen:
			DisplayServer.window_set_mode(mode)


static func _event(code: int) -> InputEvent:
	if code < FIRST_KEY:
		var mouse := InputEventMouseButton.new()
		mouse.button_index = code
		return mouse
	var key := InputEventKey.new()
	key.physical_keycode = code
	return key


## Belegt eine Aktion neu. War die Taste schon vergeben, wird getauscht.
static func rebind(action: String, code: int) -> void:
	for other in binds:
		if other != action and binds[other] == code:
			binds[other] = binds[action]
	binds[action] = code
	apply()
	save_settings()


static func reset() -> void:
	values = DEFAULTS.duplicate()
	binds = DEFAULT_BINDS.duplicate()
	apply()
	save_settings()


static func key_name(code: int) -> String:
	var mouse_names := {MOUSE_BUTTON_LEFT: "Linke Maustaste", MOUSE_BUTTON_RIGHT: "Rechte Maustaste",
		MOUSE_BUTTON_MIDDLE: "Mittlere Maustaste", MOUSE_BUTTON_XBUTTON1: "Maustaste 4",
		MOUSE_BUTTON_XBUTTON2: "Maustaste 5", MOUSE_BUTTON_WHEEL_UP: "Mausrad hoch",
		MOUSE_BUTTON_WHEEL_DOWN: "Mausrad runter"}
	if code < FIRST_KEY:
		return mouse_names.get(code, "Maustaste %d" % code)
	var names := {KEY_SPACE: "Leertaste", KEY_SHIFT: "Shift", KEY_CTRL: "Strg", KEY_ALT: "Alt"}
	if names.has(code):
		return names[code]
	if DisplayServer.get_name() != "headless":
		code = DisplayServer.keyboard_get_keycode_from_physical(code)
	return OS.get_keycode_string(code)

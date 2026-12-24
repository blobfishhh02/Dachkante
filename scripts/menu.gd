extends CanvasLayer
## Hauptmenue, Pausenmenue und Einstellungen.

signal restart_requested
signal playing_changed(playing: bool)

const Settings := preload("res://scripts/settings.gd")
const Player := preload("res://scripts/player.gd")

enum Screen { NONE, MAIN, PAUSE, SETTINGS }

var player: Player

var _screen := Screen.MAIN
var _back_to := Screen.MAIN
var _root: Control
var _shade: ColorRect
var _panel: PanelContainer
var _box: VBoxContainer
var _waiting_for := ""
var _bind_buttons := {}
var _tab := 0
var _orbit: Camera3D
var _angle := 0.6


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	layer = 5
	_orbit = Camera3D.new()
	_orbit.fov = 55
	_orbit.far = 900
	_orbit.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_orbit)

	_root = Control.new()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.theme = _make_theme()
	add_child(_root)
	_shade = ColorRect.new()
	_shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(_shade)
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.add_child(center)
	_panel = PanelContainer.new()
	center.add_child(_panel)
	show_screen(Screen.MAIN)


func _make_theme() -> Theme:
	var theme := Theme.new()
	theme.default_font_size = 22
	var styles := {"normal": Color(0.13, 0.15, 0.2), "hover": Color(0.85, 0.18, 0.45),
		"pressed": Color(0.65, 0.12, 0.34), "focus": Color(1, 1, 1, 0)}
	for key in styles:
		var style := StyleBoxFlat.new()
		style.bg_color = styles[key]
		style.set_corner_radius_all(8)
		style.set_content_margin_all(10)
		if key == "focus":
			style.draw_center = false
			style.set_border_width_all(2)
			style.border_color = Color(0.3, 0.9, 0.95)
		theme.set_stylebox(key, "Button", style)
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color(0.06, 0.07, 0.11, 0.92)
	panel.set_corner_radius_all(14)
	panel.set_content_margin_all(34)
	theme.set_stylebox("panel", "PanelContainer", panel)
	return theme


func start_game() -> void:
	show_screen(Screen.NONE)


func show_screen(screen: Screen) -> void:
	_screen = screen
	_waiting_for = ""
	_bind_buttons.clear()
	if _box:
		_panel.remove_child(_box)
		_box.queue_free()
		_box = null
	var playing := screen == Screen.NONE
	_root.visible = not playing
	get_tree().paused = not playing
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if playing else Input.MOUSE_MODE_VISIBLE
	var in_main := screen == Screen.MAIN or (screen == Screen.SETTINGS and _back_to == Screen.MAIN)
	if in_main:
		_orbit.make_current()
	elif player:
		player.camera.make_current()
	_shade.color = Color(0, 0, 0, 0.15 if in_main else 0.45)
	playing_changed.emit(playing)
	if playing:
		return
	_box = VBoxContainer.new()
	_box.add_theme_constant_override("separation", 12)
	_panel.add_child(_box)
	match screen:
		Screen.MAIN:
			_title("DACHKANTE", 68)
			_title("Parkour über den Dächern", 20)
			_button("Spielen", func(): restart_requested.emit(); start_game()).grab_focus()
			_button("Einstellungen", _open_settings)
			_button("Beenden", func(): get_tree().quit())
		Screen.PAUSE:
			_title("Pause", 44)
			_button("Weiter", start_game).grab_focus()
			_button("Zurück zum Start", func(): restart_requested.emit(); start_game())
			_button("Einstellungen", _open_settings)
			_button("Hauptmenü", func(): show_screen(Screen.MAIN))
			_button("Beenden", func(): get_tree().quit())
		Screen.SETTINGS:
			_build_settings()


func _open_settings() -> void:
	_back_to = _screen
	show_screen(Screen.SETTINGS)


func _title(text: String, size: int) -> void:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", size)
	_box.add_child(label)


func _button(text: String, action: Callable, parent: Control = null) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(340, 0)
	button.pressed.connect(action)
	(parent if parent else _box).add_child(button)
	return button


func _row(parent: Control, text: String, control: Control) -> void:
	var row := HBoxContainer.new()
	var label := Label.new()
	label.text = text
	label.custom_minimum_size = Vector2(300, 0)
	row.add_child(label)
	control.custom_minimum_size = Vector2(300, 0)
	row.add_child(control)
	parent.add_child(row)


func _build_settings() -> void:
	_title("Einstellungen", 40)
	var tabs := TabContainer.new()
	tabs.custom_minimum_size = Vector2(660, 520)
	_box.add_child(tabs)

	var scroll := ScrollContainer.new()
	scroll.name = "Steuerung"
	tabs.add_child(scroll)
	var keys := VBoxContainer.new()
	keys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	keys.add_theme_constant_override("separation", 6)
	scroll.add_child(keys)
	for entry in Settings.ACTIONS:
		var action: String = entry[0]
		var button := Button.new()
		button.pressed.connect(_wait_for_key.bind(action))
		_bind_buttons[action] = button
		_row(keys, entry[1], button)
	_refresh_binds()

	var general := VBoxContainer.new()
	general.name = "Allgemein"
	general.add_theme_constant_override("separation", 14)
	tabs.add_child(general)
	_slider(general, "Mausempfindlichkeit", "sensitivity", 0.2, 3.0, 0.05)
	_slider(general, "Sichtfeld", "fov", 60.0, 100.0, 1.0)
	_check(general, "Immer sprinten", "always_sprint")
	_check(general, "Kameraeffekte (Neigen, Wippen)", "camera_effects")
	_check(general, "Maus oben/unten umkehren", "invert_y")
	_check(general, "Vollbild", "fullscreen")

	tabs.current_tab = _tab
	tabs.tab_changed.connect(func(i): _tab = i)
	_button("Standard wiederherstellen", func(): Settings.reset(); show_screen(Screen.SETTINGS))
	_button("Zurück", func(): show_screen(_back_to)).grab_focus()


func _slider(parent: Control, text: String, key: String, low: float, high: float, step: float) -> void:
	var box := HBoxContainer.new()
	var slider := HSlider.new()
	slider.min_value = low
	slider.max_value = high
	slider.step = step
	slider.value = Settings.values[key]
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var number := Label.new()
	number.custom_minimum_size = Vector2(60, 0)
	number.text = str(slider.value)
	slider.value_changed.connect(func(v):
		Settings.values[key] = v
		number.text = str(v)
		Settings.save_settings())
	box.add_child(slider)
	box.add_child(number)
	_row(parent, text, box)


func _check(parent: Control, text: String, key: String) -> void:
	var check := CheckButton.new()
	check.button_pressed = Settings.values[key]
	check.toggled.connect(func(on):
		Settings.values[key] = on
		Settings.apply()
		Settings.save_settings())
	_row(parent, text, check)


func _wait_for_key(action: String) -> void:
	_refresh_binds()
	_waiting_for = action
	_bind_buttons[action].text = "Taste drücken … (Esc bricht ab)"


func _refresh_binds() -> void:
	for action in _bind_buttons:
		_bind_buttons[action].text = Settings.key_name(Settings.binds[action])


func _input(event: InputEvent) -> void:
	if _waiting_for != "":
		var code := 0
		if event is InputEventKey and event.pressed and not event.echo:
			code = 0 if event.physical_keycode == KEY_ESCAPE else event.physical_keycode
		elif event is InputEventMouseButton and event.pressed:
			code = event.button_index
		else:
			return
		if code:
			Settings.rebind(_waiting_for, code)
		_waiting_for = ""
		_refresh_binds()
		get_viewport().set_input_as_handled()
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE:
		match _screen:
			Screen.NONE:
				show_screen(Screen.PAUSE)
			Screen.PAUSE:
				start_game()
			Screen.SETTINGS:
				show_screen(_back_to)
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# Beim Wegklicken aus dem Fenster pausieren.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _screen == Screen.NONE and _root:
		show_screen.call_deferred(Screen.PAUSE)


func _process(delta: float) -> void:
	if _orbit.current:
		_angle += delta * 0.05
		_orbit.position = Vector3(cos(_angle) * 120.0, 72.0, sin(_angle) * 120.0)
		_orbit.look_at(Vector3(0, 16, 0))

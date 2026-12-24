extends CanvasLayer
## Fadenkreuz, Zielmarke, Tempo und Trick-Kombo.

const Player := preload("res://scripts/player.gd")

var player: Player

var _combo_points := 0
var _combo_count := 0
var _recent: Array[String] = []
var _total := 0
var _best := 0
var _idle := 0.0

var _cross: Control
var _speed: Label
var _combo: Label
var _score: Label


func _ready() -> void:
	_cross = Control.new()
	_cross.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cross.draw.connect(_draw_cross)
	add_child(_cross)
	_speed = _label(24, Control.PRESET_BOTTOM_RIGHT, Vector2(-220, -60), Vector2(200, 40))
	_speed.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_combo = _label(24, Control.PRESET_CENTER_BOTTOM, Vector2(-500, -130), Vector2(1000, 100))
	_combo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_score = _label(20, Control.PRESET_TOP_RIGHT, Vector2(-320, 16), Vector2(300, 60))
	_score.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	player.trick.connect(_on_trick)
	player.respawned.connect(_reset_combo)


func _label(size: int, preset: Control.LayoutPreset, offset: Vector2, box: Vector2) -> Label:
	var label := Label.new()
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
	label.add_theme_constant_override("outline_size", 6)
	add_child(label)
	label.set_anchors_preset(preset)
	label.offset_left = offset.x
	label.offset_top = offset.y
	label.offset_right = offset.x + box.x
	label.offset_bottom = offset.y + box.y
	return label


func _draw_cross() -> void:
	var center := _cross.size / 2
	_cross.draw_circle(center, 2.5, Color(1, 1, 1, 0.8))
	# Der Ring sitzt dort, wo der Haken wirklich greifen wird.
	if player.has_aim and not player.camera.is_position_behind(player.aim_point):
		var view := _cross.get_viewport_rect().size
		var pos := player.camera.unproject_position(player.aim_point)
		if Rect2(Vector2.ZERO, view).has_point(pos):
			_cross.draw_arc(pos, 10, 0, TAU, 32, Color(1.0, 0.25, 0.6), 2.5, true)


func _on_trick(trick_name: String, points: int) -> void:
	# Wiederholungen bringen weniger.
	var repeats := _recent.count(trick_name)
	_combo_points += maxi(5, points >> repeats)
	_combo_count += 1
	_recent.append(trick_name)
	if _recent.size() > 5:
		_recent.pop_front()
	_idle = 0.0


func _reset_combo() -> void:
	_combo_points = 0
	_combo_count = 0
	_recent.clear()


func _process(delta: float) -> void:
	_cross.queue_redraw()
	_speed.text = "%d km/h" % roundi(player.velocity.length() * 3.6)
	# Kombo wird gutgeschrieben, wenn man kurz ruhig auf dem Boden ist.
	if player.is_on_floor() and player.state == Player.State.NORMAL:
		_idle += delta
	else:
		_idle = 0.0
	if _idle > 1.2 and _combo_count > 0:
		var gained := _combo_points * mini(_combo_count, 10)
		_total += gained
		_best = maxi(_best, gained)
		_reset_combo()
	_combo.text = "" if _combo_count == 0 else "%s\n%d  x%d" % [
		" + ".join(_recent), _combo_points, mini(_combo_count, 10)]
	_score.text = "" if _total == 0 else "Punkte %d\nBeste Kombo %d" % [_total, _best]

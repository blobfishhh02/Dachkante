extends Node3D
## Leute in der Stadt: Fussgaenger auf den Gehwegen und Grueppchen am Platz.
## Sie haben bewusst keine Kollision, damit sie den Parkour-Schwung nicht stoppen.

const Player := preload("res://scripts/player.gd")

const NAMES := ["mann_basis", "frau_jacke", "frau_kleid", "frau_sport", "mann_hoodie",
	"mann_anzug", "mann_bauarbeiter", "senior"]
const BLOCK_PITCH := 54.0
const GROUND := 0.18
# Abstand der Laufspuren von der Blockmitte: zwischen Hauswand (17 m) und Laternen/Baeumen.
const LANE_INNER := 17.45
const LANE_OUTER := 18.05
const WALK_SPEED := 1.45
const RUN_SPEED := 3.8

# Am Platz: [Name, Position (x, z), Blickpunkt (x, z), Animation]
const PLAZA := [
	["frau_kleid", Vector2(-7.6, 9.4), Vector2(-6.4, 10.0), "talk"],
	["mann_anzug", Vector2(-6.4, 10.0), Vector2(-7.6, 9.4), "idle"],
	["mann_hoodie", Vector2(7.0, -1.2), Vector2(7.6, -2.3), "talk"],
	["frau_jacke", Vector2(8.3, -1.6), Vector2(7.4, -2.0), "idle"],
	["senior", Vector2(7.3, -2.7), Vector2(7.6, -1.6), "talk"],
	["mann_bauarbeiter", Vector2(-8.2, -4.6), Vector2(-6.8, -5.2), "idle"],
	["frau_sport", Vector2(-6.8, -5.2), Vector2(-8.2, -4.6), "talk"],
	["frau_jacke", Vector2(-1.0, 14.8), Vector2(-4.0, 20.0), "wave"],
	["mann_basis", Vector2(6.2, 9.0), Vector2(0.0, 4.0), "idle"],
	["senior", Vector2(11.8, 2.2), Vector2(10.4, 2.8), "talk"],
	["frau_kleid", Vector2(10.4, 2.8), Vector2(11.8, 2.2), "talk"],
]

var player: Player
var walkers: Array[Dictionary] = []

var _rng := RandomNumberGenerator.new()
var _scenes := {}


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rng.seed = 11
	for name in NAMES:
		_scenes[name] = load("res://models/npc/%s.glb" % name)
	_add_walkers()
	_add_plaza()


func _spawn(name: String) -> Dictionary:
	var node: Node3D = _scenes[name].instantiate()
	add_child(node)
	return {"name": name, "node": node, "anim": node.find_child("AnimationPlayer", true, false)}


func _play(npc: Dictionary, animation: String, speed := 1.0) -> void:
	var anim: AnimationPlayer = npc.anim
	anim.play(animation, 0.25, speed)
	# Nicht alle im Gleichschritt.
	anim.seek(_rng.randf() * anim.current_animation_length, true)


func _add_walkers() -> void:
	var next := 0
	for i in [-1, 0, 1]:
		for j in [-1, 0, 1]:
			var center := Vector2(i * BLOCK_PITCH, j * BLOCK_PITCH)
			# Zwei Spuren mit Gegenverkehr; in einer Spur haben alle dasselbe Tempo.
			var jogger: bool = (i + j * 2) % 3 == 0 and not (i == 0 and j == 0)
			var count := 2 if i == 0 and j == 0 else 4
			for k in count:
				var direction := 1.0 if k % 2 == 0 else -1.0
				var lane := LANE_OUTER if direction > 0 else LANE_INNER
				var name: String = NAMES[next % NAMES.size()]
				next += 1
				var speed := WALK_SPEED
				var runs := jogger and k == 0
				if runs:
					name = "frau_sport"
					speed = RUN_SPEED
				var npc := _spawn(name)
				npc.merge({"center": center, "lane": lane, "direction": direction, "speed": speed,
					"distance": (k / float(count) + _rng.randf() * 0.1) * lane * 8.0, "stopped": false,
					"gait": "run" if runs else "walk"})
				walkers.append(npc)
				_place_walker(npc, 1.0)
				_play(npc, npc.gait, _stride_speed(npc))


## Abspieltempo, damit die Fuesse zum Lauftempo passen.
func _stride_speed(npc: Dictionary) -> float:
	if npc.gait == "run":
		return npc.speed / 4.4
	return npc.speed / (1.2 if npc.name == "frau_kleid" else 1.65)


## Punkt auf dem Rundweg um einen Block: {pos, dir}.
func path_point(center: Vector2, lane: float, distance: float, direction: float) -> Dictionary:
	var side := lane * 2.0
	var d := fposmod(distance, side * 4.0)
	var edge := int(d / side) % 4
	var t := d - edge * side - lane
	var pos: Vector2 = [Vector2(t, -lane), Vector2(lane, t), Vector2(-t, lane), Vector2(-lane, -t)][edge]
	var dir: Vector2 = [Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT, Vector2.UP][edge]
	return {"pos": Vector3(center.x + pos.x, GROUND, center.y + pos.y),
		"dir": Vector3(dir.x, 0, dir.y) * direction}


func _place_walker(npc: Dictionary, turn: float) -> void:
	var point := path_point(npc.center, npc.lane, npc.distance, npc.direction)
	var node: Node3D = npc.node
	node.position = point.pos
	node.rotation.y = lerp_angle(node.rotation.y, atan2(-point.dir.x, -point.dir.z), turn)


func _add_plaza() -> void:
	for entry in PLAZA:
		var npc := _spawn(entry[0])
		var pos: Vector2 = entry[1]
		var look: Vector2 = entry[2] - pos
		npc.node.position = Vector3(pos.x, GROUND, pos.y)
		npc.node.rotation.y = atan2(-look.x, -look.y)
		_play(npc, entry[3])


func _process(delta: float) -> void:
	for npc in walkers:
		var node: Node3D = npc.node
		# Steht der Spieler direkt im Weg, warten sie kurz.
		var blocked := false
		if player:
			var to := player.global_position - node.global_position
			var ahead := -node.global_basis.z
			blocked = absf(to.y - 0.9) < 1.2 and Vector2(to.x, to.z).length() < 1.6 and ahead.dot(to) > 0.0
		if blocked != npc.stopped:
			npc.stopped = blocked
			npc.anim.play("idle" if blocked else npc.gait, 0.25, 1.0 if blocked else _stride_speed(npc))
		if not blocked:
			npc.distance += npc.speed * npc.direction * delta
			_place_walker(npc, minf(1.0, 9.0 * delta))

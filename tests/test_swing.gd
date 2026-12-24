extends SceneTree
## Schwingt drei Mal hintereinander eine Strasse entlang und misst Strecke, Tempo und Tiefpunkt.

func _initialize() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await physics_frame


func _run() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	await _frames(20)
	var settings = load("res://scripts/settings.gd")
	settings.values = settings.DEFAULTS.duplicate()
	settings.binds = settings.DEFAULT_BINDS.duplicate()
	settings.apply()
	main.menu.start_game()
	var player = main.player
	var failed := 0
	for street in [[Vector3(-27, 14, 70), 0.0], [Vector3(27, 14, -70), PI], [Vector3(-70, 14, 27), -PI / 2]]:
		player._set_state(0)
		player.global_position = street[0]
		player.yaw = street[1]
		player.pitch = 0.55
		var forward: Vector3 = Basis(Vector3.UP, street[1]) * Vector3.FORWARD
		player.velocity = forward * 12.0
		player.reset_physics_interpolation()
		await _frames(2)
		var start: Vector3 = player.global_position
		var lowest := 100.0
		var total_speed := 0.0
		var samples := 0
		var swings := 0
		for swing in 3:
			# Abwechselnd auf die Fassaden links und rechts zielen.
			# Wie ein Spieler: eine Stelle suchen, an der wirklich eine Wand ist, dann druecken.
			var side := 1.0 if swing % 2 == 0 else -1.0
			for aim in [[0.45, 0.55], [0.3, 0.5], [-0.45, 0.55], [0.6, 0.4], [-0.3, 0.45], [0.2, 0.3]]:
				player.yaw = street[1] + aim[0] * side
				player.pitch = aim[1]
				await _frames(2)
				if player.has_aim and player.aim_point.y > player.global_position.y + 6.0:
					break
			Input.action_press("haken")
			for i in 130:
				await physics_frame
				lowest = minf(lowest, player.global_position.y)
				total_speed += player.velocity.length()
				samples += 1
			if player.state == 3:
				swings += 1
			Input.action_release("haken")
			for i in 35:
				await physics_frame
				lowest = minf(lowest, player.global_position.y)
		var travelled: float = (player.global_position - start).dot(forward)
		var speed := total_speed / samples
		var ok := swings >= 2 and travelled > 50.0 and lowest > 1.5 and speed > 15.0
		if not ok:
			failed += 1
		print("OK    " if ok else "FEHLER", "  Schwuenge %d, Strecke %.0f m, Tempo %.0f m/s, Tiefpunkt %.1f m" % [swings, travelled, speed, lowest])
	print("Fehlgeschlagen: ", failed)
	quit(1 if failed else 0)

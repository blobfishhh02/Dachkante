extends SceneTree
## Prueft, dass Fussgaenger nirgends in Haeusern oder Gegenstaenden stecken und sich bewegen.

func _initialize() -> void:
	var main = load("res://main.tscn").instantiate()
	root.add_child(main)
	for i in 5:
		await physics_frame
	var crowd = main.crowd
	var space: PhysicsDirectSpaceState3D = main.get_world_3d().direct_space_state
	var probe := CylinderShape3D.new()
	probe.radius = 0.25
	probe.height = 1.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = probe
	query.collision_mask = 1
	var failed := 0

	var checked := {}
	var hits: Array[String] = []
	for npc in crowd.walkers:
		var key := [npc.center, npc.lane]
		if checked.has(key):
			continue
		checked[key] = true
		for step in int(npc.lane * 8.0 / 0.25):
			var p: Vector3 = crowd.path_point(npc.center, npc.lane, step * 0.25, 1.0).pos
			query.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.95, 0))
			if not space.intersect_shape(query, 1).is_empty():
				hits.append("(%.1f, %.1f)" % [p.x, p.z])
	if hits:
		failed += 1
	print("OK    " if hits.is_empty() else "FEHLER", "  Wege frei: %d Spuren, %d Hindernisse %s" % [checked.size(), hits.size(), hits.slice(0, 12)])

	var stuck: Array[String] = []
	for entry in crowd.PLAZA:
		query.transform = Transform3D(Basis.IDENTITY, Vector3(entry[1].x, 1.13, entry[1].y))
		if not space.intersect_shape(query, 1).is_empty():
			stuck.append(str(entry[1]))
	if stuck:
		failed += 1
	print("OK    " if stuck.is_empty() else "FEHLER", "  Leute am Platz stehen frei ", stuck)

	main.menu.start_game()
	var before: Array = crowd.walkers.map(func(n): return n.node.position)
	for i in 120:
		await process_frame
		await physics_frame
	var moved := 0
	for i in before.size():
		if crowd.walkers[i].node.position.distance_to(before[i]) > 0.3:
			moved += 1
	var ok := moved == before.size()
	if not ok:
		failed += 1
	print("OK    " if ok else "FEHLER", "  %d von %d Fussgaengern laufen, %d Leute insgesamt" % [moved, before.size(), crowd.get_child_count()])
	print("Fehlgeschlagen: ", failed)
	quit(1 if failed else 0)

## Headless verification of the Godot slice:
##  1. data files load and every deck parses
##  2. reachability: spawn reaches every interactable on every deck
##  3. the deck scenes and data/maps.json describe the same ship
##  4. in the running game, every tile blocks or lets through as the data says
##  5. GDScript inference benchmark (the go/no-go number for a native backend)
## Run: godot --headless --path . -s res://tests/headless_test.gd
extends SceneTree

func _initialize() -> void:
	var ship: Node = load("res://scripts/ShipData.gd").new()
	ship._ready()
	var fails := 0

	for i in ship.decks.size():
		var d: Dictionary = ship.parse_deck(i)
		# flood fill from spawn over non-solid tiles; interactables count as
		# reachable when adjacent to a reached tile
		var reached := {}
		var q: Array = [d["spawn"]]
		reached[d["spawn"]] = true
		while not q.is_empty():
			var p: Vector2i = q.pop_back()
			for off in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = p + off
				if reached.has(n):
					continue
				if not ship.solid_at(d, n.x, n.y, {}, true):
					reached[n] = true
					q.append(n)
		var unreachable := 0
		for e in d["entities"]:
			var pos := Vector2i(int(e["x"]), int(e["y"]))
			var ok := false
			for off in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				if reached.has(pos + off):
					ok = true
			if not ok:
				unreachable += 1
				print("  UNREACHABLE on %s: %s at %s" % [d["src"]["id"], e["type"], pos])
		if unreachable > 0:
			fails += 1
		print("deck %s: %d tiles reached, %d entities, %d unreachable" % [d["src"]["id"], reached.size(), d["entities"].size(), unreachable])

	fails += _check_sync()
	fails += await _check_running_game(ship)

	print("story archives: ", ship.story["archives"].keys())
	print("tuning o2_tank_seconds: ", ship.tuning["economy"]["o2_tank_seconds"])

	var bench: Dictionary = load("res://scripts/LMBench.gd").run()
	print("GDScript matvec: %.1f MFLOPS -> est %.2f tokens/s (need ~15+ for play; JS engine does ~100)" % [bench["mflops"], bench["est_tokens_per_s"]])

	print("HEADLESS TEST " + ("FAILED" if fails > 0 else "PASSED"))
	quit(1 if fails > 0 else 0)

func _check_sync() -> int:
	var sync: RefCounted = load("res://tools/deck_sync.gd").new()
	var text: String = sync.build()
	for e in sync.errors:
		print("  DECK ERROR  ", e)
	var fails := 0 if sync.errors.is_empty() else 1
	for path in sync.TARGETS:
		var on_disk := FileAccess.get_file_as_string(ProjectSettings.globalize_path(path))
		if on_disk != text:
			print("  OUT OF SYNC: %s does not match the deck scenes. Run 'make decks'." % path)
			fails += 1
	print("deck scenes match maps.json: ", fails == 0)
	return fails

func _check_running_game(ship: Node) -> int:
	var main: Node2D = load("res://scenes/Main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	var fails := 0
	for i in ship.decks.size():
		main.goto_deck(i)
		await physics_frame
		await physics_frame
		var d: Dictionary = ship.parse_deck(i)
		# a small circle, not a point: a point can fall on the seam between
		# two merged wall shapes and miss both
		var probe := CircleShape2D.new()
		probe.radius = 6.0
		var query := PhysicsShapeQueryParameters2D.new()
		query.shape = probe
		query.exclude = [main.player.get_rid()]
		var wrong := 0
		for y in int(d["h"]):
			for x in int(d["w"]):
				if d["grid"][y][x] == ship.T.VOID:
					continue
				query.transform = Transform2D(0.0, Vector2(x + 0.5, y + 0.5) * ship.TILE)
				var blocked := not main.get_world_2d().direct_space_state.intersect_shape(query).is_empty()
				if blocked != ship.solid_at(d, x, y):
					wrong += 1
					print("  COLLISION WRONG on %s at %d,%d" % [d["src"]["id"], x, y])
		var at_spawn: bool = Vector2i(main.player.position / ship.TILE) == d["spawn"]
		print("scene %s: collisions %s, spawn %s" % [d["src"]["id"], "ok" if wrong == 0 else "WRONG", "ok" if at_spawn else "WRONG"])
		if wrong > 0 or not at_spawn:
			fails += 1
	main.queue_free()
	return fails

## make decks: writes data/maps.json and godot/data/maps.json from the scenes.
extends SceneTree

func _initialize() -> void:
	var sync: RefCounted = load("res://tools/deck_sync.gd").new()
	var ok: bool = sync.write()
	for e in sync.errors:
		printerr("DECK ERROR  " + e)
	print("decks written to maps.json" if ok else "nothing written")
	quit(0 if ok else 1)

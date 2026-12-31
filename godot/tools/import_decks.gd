## The other direction: rebuilds the deck scenes from data/maps.json. This
## REPLACES the scenes, including art and nodes added by hand, so it skips any
## deck that already has one unless run with "-- --force".
## godot --headless --path godot -s res://tools/import_decks.gd
extends SceneTree

const SYMBOLS := [".", "#", "W", "G", "H", "~", "%", "*"]
const SOLID := ["#", "W", "%", "*"]
const TILE := 32

func _initialize() -> void:
	var ship: Node = load("res://scripts/ShipData.gd").new()
	var force := "--force" in OS.get_cmdline_user_args()
	ship.decks = ship._load_json("res://data/maps.json")["decks"]
	for i in ship.decks.size():
		var path: String = ship.deck_scene(i)
		if FileAccess.file_exists(path) and not force:
			print("kept     ", path, " (--force replaces it)")
			continue
		var err := _build(ship.parse_deck(i), path)
		print("written  " if err == OK else "FAILED   ", path)
	ship.free()
	quit()

func _tileset(id: String) -> TileSet:
	var path := "res://tilesets/%s.tres" % id
	if ResourceLoader.exists(path):
		return load(path)
	var ts := TileSet.new()
	ts.tile_size = Vector2i(TILE, TILE)
	ts.add_physics_layer()
	ts.add_custom_data_layer()
	ts.set_custom_data_layer_name(0, "symbol")
	ts.set_custom_data_layer_type(0, TYPE_STRING)
	var src := TileSetAtlasSource.new()
	src.texture = load("res://art/tiles/%s.svg" % id)
	src.texture_region_size = Vector2i(TILE, TILE)
	ts.add_source(src, 0)
	var half := TILE / 2.0
	for i in SYMBOLS.size():
		src.create_tile(Vector2i(i, 0))
		var td := src.get_tile_data(Vector2i(i, 0), 0)
		td.set_custom_data("symbol", SYMBOLS[i])
		if SYMBOLS[i] in SOLID:
			td.add_collision_polygon(0)
			td.set_collision_polygon_points(0, 0, PackedVector2Array([Vector2(-half, -half), Vector2(half, -half), Vector2(half, half), Vector2(-half, half)]))
	ResourceSaver.save(ts, path)
	ts.take_over_path(path)
	return ts

func _build(d: Dictionary, path: String) -> Error:
	var src: Dictionary = d["src"]
	var root := Node2D.new()
	root.set_script(load("res://scripts/Deck.gd"))
	root.name = String(src["name"]).to_pascal_case()
	root.id = src["id"]
	root.deck_name = src["name"]
	root.hue = int(src["hue"])
	root.intro = src["intro"]
	root.map_size = Vector2i(d["w"], d["h"])
	var tiles := TileMapLayer.new()
	tiles.name = "Tiles"
	tiles.tile_set = _tileset(src["id"])
	root.add_child(tiles)
	tiles.owner = root
	var holder := Node2D.new()
	holder.name = "Entities"
	root.add_child(holder)
	holder.owner = root
	for y in int(d["h"]):
		var line: String = src["map"][y]
		for x in line.length():
			var ch := line[x]
			if ch != " ":
				tiles.set_cell(Vector2i(x, y), 0, Vector2i(max(0, SYMBOLS.find(ch)), 0))
	var all: Array = [{"type": "spawn", "x": d["spawn"].x, "y": d["spawn"].y}] + d["entities"]
	for data in all:
		var e: Node2D = load("res://scenes/entities/%s.tscn" % data["type"]).instantiate(PackedScene.GEN_EDIT_STATE_INSTANCE)
		for f in e.FIELDS.get(e.kind, []):
			if f == "needs":
				e.needs = data["needs"] if data["needs"] else "nothing"
			elif f == "to":
				e.to = int(data["to"])
			elif data.has(f):
				e.set(f, PackedStringArray(data[f]) if f == "clues" else data[f])
		if e.FIELDS.has(e.kind):
			e.map_digit = int(src["map"][data["y"]][data["x"]])
		e.position = Vector2(data["x"] + 0.5, data["y"] + 0.5) * TILE
		e.name = String(e.label if e.label != "" else e.kind).validate_node_name()
		holder.add_child(e, true)
		e.owner = root
	var packed := PackedScene.new()
	packed.pack(root)
	var err := ResourceSaver.save(packed, path)
	root.free()
	return err

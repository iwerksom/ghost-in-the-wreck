## Turns the deck scenes back into the map data the HTML build uses.
## In the editor: Project > Tools > Sync decks to map data.
## From a shell:  make decks
@tool
extends RefCounted

const DeckEntity := preload("res://scripts/DeckEntity.gd")
const ShipDataScript := preload("res://scripts/ShipData.gd")
const TARGETS := ["res://data/maps.json", "res://../data/maps.json"]

var errors: Array[String] = []

## The full text of maps.json as the scenes describe it. Check `errors` after.
func build() -> String:
	errors.clear()
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TARGETS[0]))
	data["tile_size"] = int(data["tile_size"])
	var decks := []
	for i in ShipDataScript.DECK_IDS.size():
		var packed: PackedScene = ResourceLoader.load(ShipDataScript.deck_scene(i), "", ResourceLoader.CACHE_MODE_IGNORE)
		var deck := packed.instantiate()
		decks.append(_deck_data(deck))
		deck.free()
	data["decks"] = decks
	return JSON.stringify(data, " ", false)

func write() -> bool:
	var text := build()
	if not errors.is_empty():
		return false
	for path in TARGETS:
		var f := FileAccess.open(ProjectSettings.globalize_path(path), FileAccess.WRITE)
		if f == null:
			errors.append("could not write " + path)
			return false
		f.store_string(text)
	return true

func _deck_data(deck: Node) -> Dictionary:
	var chars := {}
	var tiles: TileMapLayer = deck.get_node("Tiles")
	for c in tiles.get_used_cells():
		var td := tiles.get_cell_tile_data(c)
		if td:
			chars[c] = td.get_custom_data("symbol")
	var metas := {}
	var taken := {}
	var spawns := 0
	var numbered := []
	for e in deck.get_node("Entities").get_children():
		var t: Vector2i = e.tile()
		var where := "%s: %s at tile %s" % [deck.deck_name, e.title(), t]
		if taken.has(t):
			errors.append(where + " shares its tile with " + taken[t])
			continue
		taken[t] = e.title()
		if chars.get(t, " ") != ".":
			errors.append(where + " must stand on a plain floor tile")
			continue
		if DeckEntity.LETTERS.has(e.kind):
			chars[t] = DeckEntity.LETTERS[e.kind]
			if e.kind == "spawn":
				spawns += 1
		else:
			numbered.append(e)
	if spawns != 1:
		errors.append("%s: needs exactly one spawn, has %d" % [deck.deck_name, spawns])
	# keep the digits already set, then number new and duplicated entities
	var waiting := []
	for e in numbered:
		if e.map_digit > 0 and not metas.has(e.map_digit):
			metas[e.map_digit] = e
		else:
			waiting.append(e)
	for e in waiting:
		var free_digits := range(1, 10).filter(func(n): return not metas.has(n))
		if free_digits.is_empty():
			errors.append("%s: more than 9 terminals, doors, lifts and so on" % deck.deck_name)
			break
		metas[free_digits[0]] = e
	var entities := {}
	var digits := metas.keys()
	digits.sort()
	for n in digits:
		var e: Node2D = metas[n]
		chars[e.tile()] = str(n)
		entities[str(n)] = _entity_data(e)
	# maps.json starts at 0,0, so anything painted left of or above that shifts the map
	var first := Vector2i.ZERO
	var last: Vector2i = deck.map_size - Vector2i.ONE
	for c in chars:
		first = first.min(c)
		last = last.max(c)
	var rows := []
	for y in range(first.y, last.y + 1):
		var row := ""
		for x in range(first.x, last.x + 1):
			row += chars.get(Vector2i(x, y), " ")
		rows.append(row)
	return {"id": deck.id, "name": deck.deck_name, "hue": deck.hue, "intro": deck.intro, "map": rows, "entities": entities}

func _entity_data(e: Node) -> Dictionary:
	var out := {"type": e.kind}
	for f in DeckEntity.FIELDS[e.kind]:
		var v = e.get(f)
		if f == "needs" and v == "nothing":
			v = null
		elif f == "clues":
			if v.is_empty():
				continue
			v = Array(v)
		out[f] = v
	return out

## A deck of the Vesper. Paint on "Tiles", drag things under "Entities".
## Press F6 with a deck open to walk around in it.
@tool
extends Node2D

@export var id := ""
@export var deck_name := ""
## Colour of the deck in the HTML build, and of the doors here (0-360).
@export_range(0, 359) var hue := 195
## Shown the first time the player arrives.
@export_multiline var intro := ""
## Smallest size of the map in maps.json; it grows if you paint further out.
@export var map_size := Vector2i(36, 18)

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	if get_tree().current_scene == self:
		ShipData.start_deck = ShipData.DECK_IDS.find(id)
		get_tree().change_scene_to_file.call_deferred("res://scenes/Main.tscn")
		return
	for e in $Entities.get_children():
		e.position = (Vector2(e.tile()) + Vector2(0.5, 0.5)) * ShipData.TILE

func spawn_position() -> Vector2:
	for e in $Entities.get_children():
		if e.kind == "spawn":
			return e.position
	return Vector2.ZERO

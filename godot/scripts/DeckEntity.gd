## One thing placed on a deck: terminal, door, lift, body, canister, spawn...
## Drag it in the 2D editor; the settings that matter for its kind show up in
## the Inspector. It belongs to the tile its centre is on.
@tool
extends Node2D

const TILE := 32
## Settings each kind uses, in the order maps.json lists them. Kinds that are
## missing here are plain map letters with no settings.
const FIELDS := {
	"terminal": ["author", "label", "clues"],
	"intercom": ["label"],
	"archive": ["key", "label"],
	"socket": ["opens", "label"],
	"lift": ["to", "needs", "label"],
	"echodoor": ["persona", "opens", "label", "lore"],
	"corealtar": ["label"],
	"hangar": ["label"],
}
const LETTERS := {"spawn": "S", "o2": "O", "cell": "P", "body": "B", "door": "D"}
const INTERACTIVE := ["terminal", "archive", "socket", "lift", "echodoor", "intercom", "body", "corealtar", "hangar"]

## Set by the entity scene; not meant to be changed on a deck.
@export var kind := ""
## The digit marking this in maps.json. 0 = pick a free one when syncing.
@export_range(0, 9) var map_digit := 0
@export var label := "":
	set(v):
		label = v
		queue_redraw()
## Whose logs this terminal holds.
@export_enum("KIT", "OKAFOR", "CHO", "VEGA", "REYNE") var author := "KIT"
## Clue ids from story.json that can be found here.
@export var clues := PackedStringArray()
## Recording id from "archives" in story.json.
@export var key := ""
## Whose voice opens this door.
@export_enum("KIT", "OKAFOR", "CHO", "VEGA", "REYNE") var persona := "KIT"
## What this unlocks: "lift", or a name of your own.
@export var opens := ""
@export_enum("Docking Ring:0", "Hydroponics:1", "Med Bay:2", "Engineering:3", "Bridge:4", "The Core:5") var to := 0
## What must be done before the lift runs.
@export_enum("nothing", "socket", "echodoor", "echodoor+power") var needs := "nothing"
@export_multiline var lore := ""

func _ready() -> void:
	if kind in ["door", "echodoor"] and get_parent() and get_parent().get_parent():
		var hue = get_parent().get_parent().get("hue")
		if hue != null:
			$Sprite.self_modulate = Color.from_hsv(float(hue) / 360.0, 0.35, 1.0)
	if kind == "spawn" and not Engine.is_editor_hint():
		hide()

func tile() -> Vector2i:
	return Vector2i((position / TILE).floor())

func title() -> String:
	return label if label != "" else {"body": "A Sleeper"}.get(kind, kind)

func _validate_property(property: Dictionary) -> void:
	var n: String = property.name
	var settings := ["map_digit", "label", "author", "clues", "key", "persona", "opens", "to", "needs", "lore"]
	if n == "kind":
		property.usage |= PROPERTY_USAGE_READ_ONLY
	elif n in settings:
		var used: Array = FIELDS.get(kind, [])
		if not (n in used or (n == "map_digit" and not used.is_empty())):
			property.usage &= ~PROPERTY_USAGE_EDITOR

func _draw() -> void:
	if Engine.is_editor_hint() and label != "":
		draw_string(ThemeDB.fallback_font, Vector2(-60, 27), label, HORIZONTAL_ALIGNMENT_CENTER, 120, 9)

@tool
extends EditorPlugin

const MENU := "Sync decks to map data"

func _enter_tree() -> void:
	add_tool_menu_item(MENU, _sync)

func _exit_tree() -> void:
	remove_tool_menu_item(MENU)

func _sync() -> void:
	EditorInterface.save_all_scenes()
	var sync: RefCounted = load("res://tools/deck_sync.gd").new()
	var dialog := AcceptDialog.new()
	dialog.title = "Deck sync"
	if sync.write():
		dialog.dialog_text = "maps.json is up to date.\nRun \"make data\" to update the HTML game as well."
	else:
		dialog.dialog_text = "Nothing was written. Fix this first:\n\n" + "\n".join(sync.errors)
	dialog.confirmed.connect(dialog.queue_free)
	dialog.canceled.connect(dialog.queue_free)
	EditorInterface.popup_dialog_centered(dialog)

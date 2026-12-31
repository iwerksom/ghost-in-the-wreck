## Walk the ship: loads one deck scene at a time from scenes/decks/.
extends Node2D

const DeckEntity := preload("res://scripts/DeckEntity.gd")

var deck: Node2D
var near_entity: Node2D
var message_time := 0.0

@onready var player: CharacterBody2D = $Player
@onready var prompt: Label = $UI/Prompt

func _ready() -> void:
	goto_deck(ShipData.start_deck)

func goto_deck(idx: int) -> void:
	if deck:
		$DeckHolder.remove_child(deck)
		deck.queue_free()
	near_entity = null
	deck = load(ShipData.deck_scene(idx)).instantiate()
	$DeckHolder.add_child(deck)
	player.position = deck.spawn_position()
	player.velocity = Vector2.ZERO
	$Player/Camera.reset_smoothing()
	_say(deck.deck_name)

func _process(delta: float) -> void:
	message_time -= delta
	near_entity = null
	var best := 46.0
	for e in deck.get_node("Entities").get_children():
		var d := player.position.distance_to(e.position)
		if e.kind == "door":
			e.modulate.a = move_toward(e.modulate.a, 0.2 if d < 52.0 else 1.0, delta * 4.0)
		elif e.kind in DeckEntity.INTERACTIVE and d < best:
			best = d
			near_entity = e
	if message_time <= 0.0:
		prompt.text = "[E] " + near_entity.title() if near_entity else ""

func _unhandled_input(event: InputEvent) -> void:
	var e_key: bool = event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_E
	if near_entity and (e_key or event.is_action_pressed("ui_accept")):
		_interact(near_entity)

func _say(text: String) -> void:
	prompt.text = text
	message_time = 2.5

func _interact(e: Node2D) -> void:
	match e.kind:
		"lift":
			# Not a game rule yet: the lift ignores "needs" until power and saves are ported.
			goto_deck(e.to)
		"echodoor":
			if LMBridge.is_loaded():
				print("voice judgment: ", LMBridge.judge_voice("The seedlings need misting today."))
			_say("%s opens (demo: ECHO is not listening yet)" % e.title())
			e.modulate.a = 0.2
			e.get_node("Blocker/Shape").set_deferred("disabled", true)
		"terminal":
			_say("%s: %s's logs (demo: not connected yet)" % [e.title(), e.author.capitalize()])
		_:
			_say("%s (demo: not connected yet)" % e.title())

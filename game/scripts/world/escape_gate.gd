extends StaticBody3D
class_name EscapeGate

## Main Gate (Tarangkahan) 3-step escape objective:
## 1. Cut rusted chains (Bolt Cutter)
## 2. Dispel blood curse seal (Asin / Rock Salt)
## 3. Unlock heavy padlock (Heavy Iron Key)

signal locks_updated(chains_cut: bool, seal_broken: bool, padlock_open: bool)
signal player_escaped(route_id: String)

var chains_cut: bool = false
var seal_broken: bool = false
var padlock_open: bool = false
var _audio: AudioStreamPlayer3D = null


func _ready() -> void:
	collision_layer = 9 # Layer 1 (World) + Layer 4 (Interactables)
	if ResourceLoader.exists("res://assets/audio/sfx/chains_cut.ogg"):
		_audio = AudioStreamPlayer3D.new()
		_audio.stream = load("res://assets/audio/sfx/chains_cut.ogg")
		_audio.max_distance = 22.0
		add_child(_audio)
	locks_updated.emit(chains_cut, seal_broken, padlock_open)


func is_fully_unlocked() -> bool:
	return chains_cut and seal_broken and padlock_open


func get_prompt(player: Node) -> String:
	if is_fully_unlocked():
		return "[E] Open Tarangkahan & ESCAPE!"
	var held: String = str(player.get("held_item_id"))
	if not chains_cut and held == "bolt_cutter":
		return "[E] Cut Rusted Chains (Bolt Cutter)"
	if not seal_broken and held == "asin":
		return "[E] Dispel Curse Seal (Asin / Rock Salt)"
	if not padlock_open and held == "iron_key":
		return "[E] Unlock Heavy Padlock (Iron Key)"

	var missing: Array[String] = []
	if not chains_cut:
		missing.append("Bolt Cutter")
	if not seal_broken:
		missing.append("Asin")
	if not padlock_open:
		missing.append("Iron Key")
	return "Tarangkahan Locked — Need: " + ", ".join(missing)


func interact(player: Node) -> void:
	if is_fully_unlocked():
		player_escaped.emit("tarangkahan")
		return

	var held: String = str(player.get("held_item_id"))
	if not chains_cut and held == "bolt_cutter":
		chains_cut = true
		player.call("consume_held_item")
		if _audio: _audio.play()
		HauntingDirector.emit_noise(global_position, 18.0, 1.0, "chains_cut")
		player.emit_signal("status_message", "Rusted chains snapped! The noise echoed through the house!")
		locks_updated.emit(chains_cut, seal_broken, padlock_open)
	elif not seal_broken and held == "asin":
		seal_broken = true
		player.call("consume_held_item")
		if _audio: _audio.play()
		HauntingDirector.emit_noise(global_position, 12.0, 0.75, "seal_broken")
		player.emit_signal("status_message", "The dark seal sizzled away with Asin!")
		locks_updated.emit(chains_cut, seal_broken, padlock_open)
	elif not padlock_open and held == "iron_key":
		padlock_open = true
		player.call("consume_held_item")
		if _audio: _audio.play()
		HauntingDirector.emit_noise(global_position, 10.0, 0.65, "padlock_open")
		player.emit_signal("status_message", "Heavy padlock unlocked!")
		locks_updated.emit(chains_cut, seal_broken, padlock_open)
	else:
		player.emit_signal("status_message", get_prompt(player))

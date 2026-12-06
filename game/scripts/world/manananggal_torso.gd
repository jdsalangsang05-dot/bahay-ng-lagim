extends StaticBody3D
class_name ManananggalTorso

## The hidden severed lower torso of the Manananggal.
## Pouring Asin (Rock Salt) on it permanently banishes the Manananggal for the rest of the run!

signal torso_salted()

var is_salted: bool = false
var _audio: AudioStreamPlayer3D = null


func _ready() -> void:
	collision_layer = 9 # World + Interactables
	if ResourceLoader.exists("res://assets/audio/sfx/ritual_banish.ogg"):
		_audio = AudioStreamPlayer3D.new()
		_audio.stream = load("res://assets/audio/sfx/ritual_banish.ogg")
		_audio.max_distance = 22.0
		add_child(_audio)


func get_prompt(player: Node) -> String:
	if is_salted:
		return "Salted Lower Torso (Manananggal Banished)"
	if str(player.get("held_item_id")) == "asin":
		return "[E] Pour Asin (Rock Salt) on Severed Torso!"
	return "Manananggal's Hidden Lower Torso — Needs Asin (Rock Salt)"


func interact(player: Node) -> void:
	if is_salted:
		return
	if str(player.get("held_item_id")) == "asin":
		is_salted = true
		player.call("consume_held_item")
		if _audio:
			_audio.play()
		for m in get_tree().get_nodes_in_group("manananggal"):
			if m.has_method("banish_permanently"):
				m.call("banish_permanently")
		player.emit_signal("status_message", "You salted the severed torso! The Manananggal shrieked and perished!")
		torso_salted.emit()
	else:
		player.emit_signal("status_message", "Find Asin (Rock Salt) to salt this severed torso!")

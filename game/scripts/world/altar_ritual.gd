extends StaticBody3D
class_name AltarRitual

## Escape Route 3 (True Folklore Ending): Orasyon Banishment at the 2nd Floor Santo Altar.
## Collect & place 3 torn Orasyon prayer pages to shatter the house's curse before dawn.

signal pages_updated(placed_count: int, required_count: int)
signal player_escaped(route_id: String)

const REQUIRED_PAGES: int = 3
var pages_placed: int = 0
var _audio: AudioStreamPlayer3D = null


func _ready() -> void:
	collision_layer = 9 # World + Interactables
	if ResourceLoader.exists("res://assets/audio/sfx/ritual_banish.ogg"):
		_audio = AudioStreamPlayer3D.new()
		_audio.stream = load("res://assets/audio/sfx/ritual_banish.ogg")
		_audio.max_distance = 24.0
		add_child(_audio)
	pages_updated.emit(pages_placed, REQUIRED_PAGES)


func is_ritual_ready() -> bool:
	return pages_placed >= REQUIRED_PAGES


func get_prompt(player: Node) -> String:
	if is_ritual_ready():
		return "[E] Recite the Dawn Orasyon & BANISH THE CURSE!"
	if str(player.get("held_item_id")) == "orasyon_page":
		return "[E] Place Orasyon Page on Santo Altar (%d/%d)" % [pages_placed, REQUIRED_PAGES]
	return "Santo Altar (%d/%d Orasyon Pages) — Find torn Orasyon scrolls" % [pages_placed, REQUIRED_PAGES]


func interact(player: Node) -> void:
	if is_ritual_ready():
		if _audio:
			_audio.play()
		player_escaped.emit("orasyon")
		return

	if str(player.get("held_item_id")) == "orasyon_page":
		pages_placed += 1
		player.call("consume_held_item")
		if _audio:
			_audio.play()
		HauntingDirector.emit_noise(global_position, 15.0, 0.9, "orasyon_placed")
		if is_ritual_ready():
			player.emit_signal("status_message", "All 3 Orasyon pages assembled! Interact again to banish the darkness!")
		else:
			player.emit_signal("status_message", "Placed Orasyon page on the altar (%d/%d). The candles flare!" % [pages_placed, REQUIRED_PAGES])
		pages_updated.emit(pages_placed, REQUIRED_PAGES)
	else:
		player.emit_signal("status_message", get_prompt(player))

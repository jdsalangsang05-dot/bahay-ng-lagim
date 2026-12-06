extends StaticBody3D
class_name VehicleEscape

## Escape Route 2: Lumang Tricycle (Back Shed).
## Requires 4 vehicle parts: Battery, Spark Plug, Gasoline Can, and Ignition Key.

signal parts_updated(done_count: int, total_count: int)
signal player_escaped(route_id: String)

var has_battery: bool = false
var has_spark_plug: bool = false
var has_gas: bool = false
var has_ignition_key: bool = false
var _audio: AudioStreamPlayer3D = null


func _ready() -> void:
	collision_layer = 9 # World + Interactables
	if ResourceLoader.exists("res://assets/audio/sfx/engine_start.ogg"):
		_audio = AudioStreamPlayer3D.new()
		_audio.stream = load("res://assets/audio/sfx/engine_start.ogg")
		_audio.max_distance = 24.0
		add_child(_audio)
	parts_updated.emit(get_done_count(), 4)


func get_done_count() -> int:
	return int(has_battery) + int(has_spark_plug) + int(has_gas) + int(has_ignition_key)


func is_ready_to_drive() -> bool:
	return has_battery and has_spark_plug and has_gas and has_ignition_key


func get_prompt(player: Node) -> String:
	if is_ready_to_drive():
		return "[E] Start Lumang Tricycle & RAM THE BACK GATE!"
	var held: String = str(player.get("held_item_id"))
	if not has_battery and held == "battery":
		return "[E] Install Car Battery"
	if not has_spark_plug and held == "spark_plug":
		return "[E] Install Spark Plug"
	if not has_gas and held == "gas_can":
		return "[E] Pour Gasoline into Tank"
	if not has_ignition_key and held == "ignition_key":
		return "[E] Insert Ignition Key"

	var missing: Array[String] = []
	if not has_battery:
		missing.append("Battery")
	if not has_spark_plug:
		missing.append("Spark Plug")
	if not has_gas:
		missing.append("Gas Can")
	if not has_ignition_key:
		missing.append("Ignition Key")
	return "Lumang Tricycle (%d/4) — Need: %s" % [get_done_count(), ", ".join(missing)]


func interact(player: Node) -> void:
	if is_ready_to_drive():
		if _audio:
			_audio.play()
		player_escaped.emit("vehicle")
		return

	var held: String = str(player.get("held_item_id"))
	if not has_battery and held == "battery":
		has_battery = true
		player.call("consume_held_item")
		HauntingDirector.emit_noise(global_position, 14.0, 0.85, "vehicle_repair")
		player.emit_signal("status_message", "Battery installed in the Tricycle! (%d/4)" % get_done_count())
	elif not has_spark_plug and held == "spark_plug":
		has_spark_plug = true
		player.call("consume_held_item")
		HauntingDirector.emit_noise(global_position, 12.0, 0.75, "vehicle_repair")
		player.emit_signal("status_message", "Spark plug fitted! (%d/4)" % get_done_count())
	elif not has_gas and held == "gas_can":
		has_gas = true
		player.call("consume_held_item")
		HauntingDirector.emit_noise(global_position, 12.0, 0.75, "vehicle_repair")
		player.emit_signal("status_message", "Gasoline tank filled! (%d/4)" % get_done_count())
	elif not has_ignition_key and held == "ignition_key":
		has_ignition_key = true
		player.call("consume_held_item")
		HauntingDirector.emit_noise(global_position, 10.0, 0.65, "vehicle_repair")
		player.emit_signal("status_message", "Ignition key inserted! (%d/4)" % get_done_count())
	else:
		player.emit_signal("status_message", get_prompt(player))
		return

	parts_updated.emit(get_done_count(), 4)

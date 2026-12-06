extends StaticBody3D
class_name InteractiveDoor

## Swinging colonial wooden door that opens/closes smoothly and emits creak noise.

@export var door_label: String = "Wooden Door"
@export var open_angle_deg: float = 95.0
@export var swing_speed: float = 4.5

var is_open: bool = false
var _closed_yaw: float = 0.0
var _target_yaw: float = 0.0
var _audio: AudioStreamPlayer3D = null


func _ready() -> void:
	collision_layer = 9 # Layer 1 (World) + Layer 4 (Interactables = 8)
	_closed_yaw = rotation.y
	_target_yaw = _closed_yaw
	if ResourceLoader.exists("res://assets/audio/sfx/door_creak.ogg"):
		_audio = AudioStreamPlayer3D.new()
		_audio.stream = load("res://assets/audio/sfx/door_creak.ogg")
		_audio.max_distance = 14.0
		add_child(_audio)


func _process(delta: float) -> void:
	rotation.y = lerp_angle(rotation.y, _target_yaw, clampf(delta * swing_speed, 0.0, 1.0))


func get_prompt(_player: Node) -> String:
	return "[E] %s %s" % ["Close" if is_open else "Open", door_label]


func interact(_player: Node) -> void:
	is_open = not is_open
	_target_yaw = _closed_yaw + (deg_to_rad(open_angle_deg) if is_open else 0.0)
	if _audio:
		_audio.pitch_scale = randf_range(0.9, 1.12)
		_audio.play()
	HauntingDirector.emit_noise(global_position, 8.5, 0.65, "door_creak")

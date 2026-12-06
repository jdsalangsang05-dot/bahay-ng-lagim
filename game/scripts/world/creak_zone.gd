extends Area3D
class_name CreakZone

## Creaking narra floorboards: safe if crouched, loud alert to creatures if walked/sprinted on.

@export var noise_radius: float = 15.0
@export var cooldown_sec: float = 3.0

var _cooldown: float = 0.0
var _audio: AudioStreamPlayer3D = null


func _ready() -> void:
	collision_layer = 32 # Layer 6: NoiseTriggers
	collision_mask = 2   # Layer 2: Player
	body_entered.connect(_on_body_entered)
	if ResourceLoader.exists("res://assets/audio/sfx/creak_narra.ogg"):
		_audio = AudioStreamPlayer3D.new()
		_audio.stream = load("res://assets/audio/sfx/creak_narra.ogg")
		_audio.max_distance = 16.0
		add_child(_audio)


func _process(delta: float) -> void:
	if _cooldown > 0.0:
		_cooldown -= delta


func _on_body_entered(body: Node3D) -> void:
	if _cooldown > 0.0:
		return
	if body.is_in_group("player") and not bool(body.get("is_crouching")):
		_cooldown = cooldown_sec
		if _audio:
			_audio.pitch_scale = randf_range(0.88, 1.12)
			_audio.play()
		HauntingDirector.emit_noise(global_position, noise_radius, 1.0, "narra_creak")
		if body.has_signal("status_message"):
			body.emit_signal("status_message", "The narra floorboards creak loudly! Crouch [C] to sneak.")

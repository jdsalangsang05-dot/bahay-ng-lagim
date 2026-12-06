extends Node3D
class_name KapreAI

## Courtyard / Balete Tree Guardian: Kapre.
## Alternates between DORMANT and WATCHING cycles. When WATCHING, its amber eyes
## flare and cigar smoke thickens. Moving openly in the Courtyard with your Gasera lamp
## ON triggers Naliligaw (temporary camera disorientation + noise pulse alerting stalkers).

enum State {
	DORMANT,
	WATCHING,
}

signal state_changed(new_state: State)

@export var creature_id: String = "kapre"
@export var watch_radius: float = 12.5

@onready var visual_root: Node3D = $VisualRoot
@onready var glare_light: OmniLight3D = $AmberGlare
@onready var laugh_audio: AudioStreamPlayer3D = $LaughAudio

var state: State = State.DORMANT
var state_timer: float = 12.0
var disorient_cooldown: float = 0.0
var active_ai: bool = true
var _player: Node3D = null


func _ready() -> void:
	add_to_group("creatures")
	add_to_group("kapre")
	if ResourceLoader.exists("res://assets/audio/sfx/kapre_laugh.ogg"):
		laugh_audio.stream = load("res://assets/audio/sfx/kapre_laugh.ogg")
	_apply_state_visuals()


func setup_guardian(player_ref: Node3D) -> void:
	_player = player_ref
	state = State.DORMANT
	state_timer = randf_range(9.0, 14.0)
	_apply_state_visuals()


func reset_for_night(_spawn_pos: Vector3) -> void:
	active_ai = true
	disorient_cooldown = 0.0
	state = State.DORMANT
	state_timer = 10.0
	_apply_state_visuals()


func _process(delta: float) -> void:
	if not active_ai:
		return

	if disorient_cooldown > 0.0:
		disorient_cooldown -= delta

	# Slow ominous breathing sway in the Balete tree
	if visual_root:
		visual_root.position.y = sin(Time.get_ticks_msec() * 0.0018) * 0.06

	state_timer -= delta
	if state_timer <= 0.0:
		if state == State.DORMANT:
			state = State.WATCHING
			state_timer = randf_range(8.5, 13.0)
			if laugh_audio.stream:
				laugh_audio.play()
		else:
			state = State.DORMANT
			state_timer = randf_range(11.0, 16.0)
		_apply_state_visuals()
		state_changed.emit(state)

	if state == State.WATCHING and disorient_cooldown <= 0.0:
		_check_courtyard_gaze()


func _apply_state_visuals() -> void:
	if glare_light:
		glare_light.light_energy = 2.6 if state == State.WATCHING else 0.45
		glare_light.omni_range = 14.0 if state == State.WATCHING else 6.0


func _check_courtyard_gaze() -> void:
	if not _player or bool(_player.get("input_locked")) or bool(_player.get("is_hidden")):
		return
	var p: Vector3 = _player.global_position
	if p.z < 8.5:
		return # Safe inside the house
	var dist: float = global_position.distance_to(p)
	if dist > watch_radius:
		return

	var lamp_on: bool = bool(_player.get("light_on"))
	var crouched: bool = bool(_player.get("is_crouching"))
	# Counterplay: crouching with lamp OFF lets you sneak through the yard safely!
	if crouched and not lamp_on and dist > 5.5:
		return

	disorient_cooldown = 9.5
	if _player.has_method("apply_disorientation"):
		_player.call("apply_disorientation", 5.5)
	HauntingDirector.emit_noise(p, 16.0, 0.9, "kapre_naliligaw")

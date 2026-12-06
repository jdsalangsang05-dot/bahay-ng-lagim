extends CharacterBody3D
class_name ManananggalAI

## Aerial Philippine folklore predator: Manananggal.
## Patrols above the Azotea balcony and Courtyard. Strongly attracted to the player's
## Gasera light outdoors; swoops down to catch exposed players.
## Permanently banished when the player pours Asin (Rock Salt) onto its hidden lower torso.

enum State {
	AERIAL_PATROL,
	SWOOP,
	STUNNED,
	BANISHED,
}

signal state_changed(new_state: State)

@export var creature_id: String = "manananggal"
@export var patrol_speed: float = 4.2
@export var swoop_speed: float = 6.2
@export var catch_distance: float = 1.65

@onready var eyes_marker: Node3D = $EyesMarker
@onready var visual_root: Node3D = $VisualRoot
@onready var wing_audio: AudioStreamPlayer3D = $WingAudio
@onready var sting_audio: AudioStreamPlayer = $StingAudio

var state: State = State.AERIAL_PATROL
var flight_points: Array[Vector3] = []
var current_wp: int = 0
var speed_mult: float = 1.0
var active_ai: bool = true

var state_timer: float = 0.0
var flap_timer: float = 1.0
var anim_time: float = 0.0
var _player: Node3D = null


func _ready() -> void:
	add_to_group("creatures")
	add_to_group("manananggal")
	collision_layer = 4 # Creatures
	collision_mask = 0  # Flies freely above Azotea & Courtyard

	var cfg: Dictionary = HauntingDirector.get_difficulty_config(GameState.current_difficulty)
	speed_mult = float(cfg.get("speed_mult", 1.0))

	if ResourceLoader.exists("res://assets/audio/sfx/manananggal_wings.ogg"):
		wing_audio.stream = load("res://assets/audio/sfx/manananggal_wings.ogg")
	if ResourceLoader.exists("res://assets/audio/sfx/scare_sting.ogg"):
		sting_audio.stream = load("res://assets/audio/sfx/scare_sting.ogg")


func setup_flight_path(points: Array[Vector3], player_ref: Node3D) -> void:
	flight_points = points
	_player = player_ref
	current_wp = 0
	if flight_points.size() > 0:
		global_position = flight_points[0]
	_set_state(State.AERIAL_PATROL)


func reset_for_night(spawn_pos: Vector3) -> void:
	if state == State.BANISHED:
		return # Stays banished once its lower torso was salted!
	global_position = spawn_pos
	velocity = Vector3.ZERO
	active_ai = true
	_set_state(State.AERIAL_PATROL)


func apply_stun(duration: float) -> void:
	if state == State.BANISHED:
		return
	state_timer = duration
	_set_state(State.STUNNED)
	velocity = Vector3.ZERO
	if ResourceLoader.exists("res://assets/audio/sfx/stun_recoil.ogg"):
		sting_audio.stream = load("res://assets/audio/sfx/stun_recoil.ogg")
		sting_audio.play()


func banish_permanently() -> void:
	active_ai = false
	_set_state(State.BANISHED)
	if ResourceLoader.exists("res://assets/audio/sfx/stun_recoil.ogg"):
		sting_audio.stream = load("res://assets/audio/sfx/stun_recoil.ogg")
		sting_audio.volume_db = 0.0
		sting_audio.play()
	visible = false
	collision_layer = 0


func _physics_process(delta: float) -> void:
	if not active_ai or state == State.BANISHED:
		return

	if not _player:
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			_player = players[0] as Node3D

	_update_flight_anim(delta)

	match state:
		State.STUNNED:
			velocity = Vector3.ZERO
			visual_root.rotation.z = sin(Time.get_ticks_msec() * 0.028) * 0.25
			state_timer -= delta
			if state_timer <= 0.0:
				visual_root.rotation.z = 0.0
				_set_state(State.AERIAL_PATROL)
		State.AERIAL_PATROL:
			if _can_spot_exposed_player():
				if sting_audio.stream:
					sting_audio.volume_db = -5.0
					sting_audio.play()
				_set_state(State.SWOOP)
			elif flight_points.size() > 0:
				var target: Vector3 = flight_points[current_wp]
				_fly_toward(target, patrol_speed * speed_mult, delta)
				if global_position.distance_to(target) < 1.2:
					current_wp = (current_wp + 1) % flight_points.size()
		State.SWOOP:
			if not _is_player_exposed_outdoors():
				_set_state(State.AERIAL_PATROL)
			else:
				var dive_target: Vector3 = _player.global_position + Vector3(0.0, 0.7, 0.0)
				_fly_toward(dive_target, swoop_speed * speed_mult, delta)
				if global_position.distance_to(_player.global_position) <= catch_distance:
					_catch_player()

	move_and_slide()


func _fly_toward(target: Vector3, speed: float, delta: float) -> void:
	var dir: Vector3 = target - global_position
	if dir.length() > 0.08:
		var n: Vector3 = dir.normalized()
		velocity = velocity.lerp(n * speed, clampf(delta * 5.0, 0.0, 1.0))
		var yaw: float = atan2(-n.x, -n.z)
		rotation.y = lerp_angle(rotation.y, yaw, clampf(delta * 6.0, 0.0, 1.0))


func _is_player_exposed_outdoors() -> bool:
	if not _player or bool(_player.get("input_locked")) or bool(_player.get("is_hidden")):
		return false
	var p: Vector3 = _player.global_position
	var on_courtyard: bool = p.z > 8.4 and p.y > -1.0
	var on_azotea: bool = p.z > 4.2 and p.y > 3.2
	return on_courtyard or on_azotea


func _can_spot_exposed_player() -> bool:
	if not _is_player_exposed_outdoors():
		return false
	var dist: float = global_position.distance_to(_player.global_position)
	var lamp_on: bool = bool(_player.get("light_on"))
	var crouched: bool = bool(_player.get("is_crouching"))
	var detect_range: float = 18.5 if lamp_on else (6.8 if crouched else 11.5)
	return dist <= detect_range


func _update_flight_anim(delta: float) -> void:
	if not visual_root:
		return
	var freq: float = 9.0 if state == State.SWOOP else 5.2
	anim_time += delta * freq
	visual_root.position.y = sin(anim_time) * 0.22
	visual_root.rotation.x = lerpf(visual_root.rotation.x, -0.35 if state == State.SWOOP else -0.1, clampf(delta * 5.0, 0.0, 1.0))

	flap_timer -= delta
	if flap_timer <= 0.0:
		flap_timer = 0.65 if state == State.SWOOP else 1.25
		if wing_audio.stream:
			wing_audio.pitch_scale = randf_range(0.88, 1.12)
			wing_audio.play()


func _catch_player() -> void:
	if not _player:
		return
	active_ai = false
	velocity = Vector3.ZERO
	if sting_audio.stream:
		sting_audio.volume_db = 0.0
		sting_audio.play()
	if _player.has_method("trigger_caught"):
		_player.call("trigger_caught", creature_id, eyes_marker.global_position)


func _set_state(new_state: State) -> void:
	if state != new_state:
		state = new_state
		state_changed.emit(new_state)

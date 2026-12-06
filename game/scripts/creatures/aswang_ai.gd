extends CharacterBody3D
class_name AswangAI

## Primary Philippine folklore stalker: Aswang / Tiktik.
## Patrols via NavigationAgent3D, investigates HauntingDirector noise alerts,
## chases on line-of-sight, remembers hiding spots on higher difficulties,
## and features the signature Tiktik inverted-volume audio cue.

enum State {
	PATROL,
	INVESTIGATE,
	CHASE,
	SEARCH,
	STUNNED,
}

signal state_changed(new_state: State)

@export var creature_id: String = "aswang"
@export var base_patrol_speed: float = 2.35
@export var base_investigate_speed: float = 3.2
@export var base_chase_speed: float = 4.55
@export var catch_distance: float = 1.45
@export var vision_fov_deg: float = 115.0
@export var gravity: float = 18.0

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var eyes_marker: Node3D = $EyesMarker
@onready var tiktik_audio: AudioStreamPlayer = $TiktikAudio
@onready var sting_audio: AudioStreamPlayer = $StingAudio
@onready var body_visual: Node3D = $VisualRoot

var state: State = State.PATROL
var patrol_points: Array[Vector3] = []
var current_patrol_index: int = 0
var target_position: Vector3 = Vector3.ZERO
var last_seen_player_pos: Vector3 = Vector3.ZERO
var saw_player_hide: bool = false

var state_timer: float = 0.0
var tiktik_timer: float = 1.8
var anim_time: float = 0.0
var speed_mult: float = 1.0
var hearing_mult: float = 1.0
var active_ai: bool = true

var _player: Node3D = null


func _ready() -> void:
	add_to_group("creatures")
	collision_layer = 4 # Layer 3: Creatures
	collision_mask = 1  # Collide with World
	HauntingDirector.noise_emitted.connect(_on_noise_emitted)

	var cfg: Dictionary = HauntingDirector.get_difficulty_config(GameState.current_difficulty)
	speed_mult = float(cfg.get("speed_mult", 1.0))
	hearing_mult = float(cfg.get("hearing_mult", 1.0))

	nav_agent.path_desired_distance = 0.65
	nav_agent.target_desired_distance = 0.75

	if ResourceLoader.exists("res://assets/audio/sfx/tiktik.ogg"):
		tiktik_audio.stream = load("res://assets/audio/sfx/tiktik.ogg")
	if ResourceLoader.exists("res://assets/audio/sfx/scare_sting.ogg"):
		sting_audio.stream = load("res://assets/audio/sfx/scare_sting.ogg")


func setup_patrol(points: Array[Vector3], player_ref: Node3D) -> void:
	patrol_points = points
	_player = player_ref
	current_patrol_index = 0
	if patrol_points.size() > 0:
		_set_state(State.PATROL)
		nav_agent.target_position = patrol_points[0]


func reset_for_night(spawn_pos: Vector3) -> void:
	global_position = spawn_pos
	velocity = Vector3.ZERO
	saw_player_hide = false
	active_ai = true
	_set_state(State.PATROL)
	if patrol_points.size() > 0:
		current_patrol_index = randi() % patrol_points.size()
		nav_agent.target_position = patrol_points[current_patrol_index]


func apply_stun(duration: float) -> void:
	state_timer = duration
	_set_state(State.STUNNED)
	velocity = Vector3.ZERO
	if ResourceLoader.exists("res://assets/audio/sfx/stun_recoil.ogg"):
		sting_audio.stream = load("res://assets/audio/sfx/stun_recoil.ogg")
		sting_audio.volume_db = -3.0
		sting_audio.play()


func _physics_process(delta: float) -> void:
	if not active_ai:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	if not _player:
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			_player = players[0] as Node3D

	_update_tiktik_sound(delta)
	_update_stalk_motion(delta)

	match state:
		State.STUNNED:
			velocity.x = 0.0
			velocity.z = 0.0
			body_visual.rotation.z = sin(Time.get_ticks_msec() * 0.03) * 0.14
			state_timer -= delta
			if state_timer <= 0.0:
				body_visual.rotation.z = 0.0
				_set_state(State.PATROL)
		State.PATROL:
			if _can_see_player():
				_enter_chase()
			else:
				_move_along_nav(base_patrol_speed * speed_mult, delta)
				if nav_agent.is_navigation_finished():
					state_timer -= delta
					if state_timer <= 0.0:
						_pick_next_patrol_point()
		State.INVESTIGATE:
			if _can_see_player():
				_enter_chase()
			else:
				_move_along_nav(base_investigate_speed * speed_mult, delta)
				if nav_agent.is_navigation_finished():
					state_timer = 4.0
					_set_state(State.SEARCH)
		State.CHASE:
			if _player and not bool(_player.get("input_locked")):
				var player_hidden: bool = bool(_player.get("is_hidden"))
				if player_hidden and not saw_player_hide:
					# Lost player into hiding spot without seeing them enter
					nav_agent.target_position = last_seen_player_pos
					state_timer = 4.5
					_set_state(State.SEARCH)
				else:
					last_seen_player_pos = _player.global_position
					nav_agent.target_position = last_seen_player_pos
					_move_along_nav(base_chase_speed * speed_mult, delta)
					if global_position.distance_to(_player.global_position) <= catch_distance:
						_catch_player()
					elif not _can_see_player() and not saw_player_hide:
						state_timer -= delta
						if state_timer <= 0.0:
							state_timer = 5.0
							_set_state(State.SEARCH)
					else:
						state_timer = 3.2
			else:
				_set_state(State.PATROL)
		State.SEARCH:
			if _can_see_player():
				_enter_chase()
			else:
				velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 6.0, 0.0, 1.0))
				velocity.z = lerpf(velocity.z, 0.0, clampf(delta * 6.0, 0.0, 1.0))
				rotate_y(delta * 1.15)
				state_timer -= delta
				if state_timer <= 0.0:
					_check_nearby_hiding_spots_if_hard()
					_set_state(State.PATROL)
					_pick_next_patrol_point()

	move_and_slide()


func _move_along_nav(speed: float, delta: float) -> void:
	if nav_agent.is_navigation_finished():
		velocity.x = 0.0
		velocity.z = 0.0
		return
	var next_pos: Vector3 = nav_agent.get_next_path_position()
	var dir: Vector3 = next_pos - global_position
	dir.y = 0.0
	if dir.length() > 0.05:
		dir = dir.normalized()
		velocity.x = lerpf(velocity.x, dir.x * speed, clampf(delta * 8.0, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, dir.z * speed, clampf(delta * 8.0, 0.0, 1.0))
		var desired_yaw: float = atan2(-dir.x, -dir.z)
		rotation.y = lerp_angle(rotation.y, desired_yaw, clampf(delta * 7.5, 0.0, 1.0))


func _can_see_player() -> bool:
	if not _player or bool(_player.get("input_locked")):
		return false
	if bool(_player.get("is_hidden")):
		return saw_player_hide and global_position.distance_to(_player.global_position) < 6.0

	var max_sight: float = float(_player.call("get_visibility_range"))
	if max_sight <= 0.1:
		return false

	var eye_pos: Vector3 = eyes_marker.global_position
	var player_pos: Vector3 = _player.global_position + Vector3(0.0, 1.1, 0.0)
	var to_player: Vector3 = player_pos - eye_pos
	var dist: float = to_player.length()
	if dist > max_sight:
		return false

	# Always detect if practically touching
	if dist > 2.2:
		var forward: Vector3 = -global_transform.basis.z
		var angle_deg: float = rad_to_deg(forward.angle_to(to_player.normalized()))
		if angle_deg > vision_fov_deg * 0.5:
			return false

	# Line-of-sight occlusion raycast against World (layer 1) + Player (layer 2)
	var query := PhysicsRayQueryParameters3D.create(eye_pos, player_pos, 3)
	query.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return true
	var collider: Object = hit.get("collider")
	if collider == _player:
		return true
	return false


func _enter_chase() -> void:
	if state != State.CHASE:
		if ResourceLoader.exists("res://assets/audio/sfx/scare_sting.ogg"):
			sting_audio.stream = load("res://assets/audio/sfx/scare_sting.ogg")
			sting_audio.volume_db = -4.0
			sting_audio.play()
	state_timer = 3.5
	saw_player_hide = false
	_set_state(State.CHASE)


func _on_noise_emitted(world_position: Vector3, radius: float, _intensity: float, source_tag: String) -> void:
	if state == State.STUNNED or not active_ai:
		return
	var dist: float = global_position.distance_to(world_position)
	if dist <= radius:
		if state == State.CHASE and source_tag != "chains_cut":
			return
		target_position = world_position
		nav_agent.target_position = target_position
		_set_state(State.INVESTIGATE)


func _check_nearby_hiding_spots_if_hard() -> void:
	if not _player or not bool(_player.get("is_hidden")):
		return
	var cfg: Dictionary = HauntingDirector.get_difficulty_config(GameState.current_difficulty)
	var mem: float = float(cfg.get("hiding_memory", 0.45))
	if global_position.distance_to(_player.global_position) <= 4.2 and randf() < mem * 0.55:
		saw_player_hide = true
		_enter_chase()


func _pick_next_patrol_point() -> void:
	if patrol_points.is_empty():
		return
	current_patrol_index = (current_patrol_index + 1 + (randi() % 2)) % patrol_points.size()
	nav_agent.target_position = patrol_points[current_patrol_index]
	state_timer = randf_range(1.2, 2.8)


func _catch_player() -> void:
	if not _player:
		return
	active_ai = false
	velocity = Vector3.ZERO
	if ResourceLoader.exists("res://assets/audio/sfx/scare_sting.ogg"):
		sting_audio.stream = load("res://assets/audio/sfx/scare_sting.ogg")
		sting_audio.volume_db = 0.0
		sting_audio.play()
	if _player.has_method("trigger_caught"):
		_player.call("trigger_caught", creature_id, eyes_marker.global_position)


func _update_tiktik_sound(delta: float) -> void:
	if not _player or state == State.STUNNED or not tiktik_audio.stream:
		return
	tiktik_timer -= delta
	if tiktik_timer <= 0.0:
		tiktik_timer = 1.2 if state == State.CHASE else randf_range(1.9, 2.9)
		var dist: float = global_position.distance_to(_player.global_position)
		# Signature Philippine folklore inversion: quieter when dangerously close!
		tiktik_audio.volume_db = AudioManager.compute_tiktik_volume_db(dist)
		tiktik_audio.pitch_scale = randf_range(0.92, 1.08)
		tiktik_audio.play()


func _set_state(new_state: State) -> void:
	if state != new_state:
		state = new_state
		state_changed.emit(new_state)


func _update_stalk_motion(delta: float) -> void:
	if not body_visual or state == State.STUNNED:
		return
	var speed_horiz: float = Vector2(velocity.x, velocity.z).length()
	var freq: float = 9.5 if state == State.CHASE else (5.2 if speed_horiz > 0.3 else 2.0)
	anim_time += delta * freq
	body_visual.position.y = absf(sin(anim_time)) * (0.08 if speed_horiz > 0.3 else 0.02)
	body_visual.rotation.z = sin(anim_time) * (0.08 if state == State.CHASE else 0.04)
	body_visual.rotation.x = lerpf(body_visual.rotation.x, -0.18 if state == State.CHASE else 0.0, clampf(delta * 6.0, 0.0, 1.0))

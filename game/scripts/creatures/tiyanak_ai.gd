extends CharacterBody3D
class_name TiyanakAI

## Secondary Philippine folklore threat: Tiyanak.
## Lurks in dark rooms/Silong mimicking a crying baby to lure players.
## Ambushes rapidly when approached; repelled by Bawang (Garlic), Asin, or Buntot Pagi.

enum State {
	LURE,
	RELOCATE,
	CHASE,
	FLEE,
	STUNNED,
}

signal state_changed(new_state: State)

@export var creature_id: String = "tiyanak"
@export var base_relocate_speed: float = 2.9
@export var base_chase_speed: float = 5.15
@export var base_flee_speed: float = 5.6
@export var ambush_trigger_dist: float = 7.2
@export var catch_distance: float = 1.25
@export var gravity: float = 18.0

@onready var nav_agent: NavigationAgent3D = $NavigationAgent3D
@onready var eyes_marker: Node3D = $EyesMarker
@onready var visual_root: Node3D = $VisualRoot
@onready var cry_audio: AudioStreamPlayer3D = $CryAudio
@onready var screech_audio: AudioStreamPlayer3D = $ScreechAudio

var state: State = State.LURE
var ambush_points: Array[Vector3] = []
var current_spot_index: int = 0
var speed_mult: float = 1.0
var active_ai: bool = true

var state_timer: float = 18.0
var cry_timer: float = 2.5
var anim_time: float = 0.0
var _player: Node3D = null


func _ready() -> void:
	add_to_group("creatures")
	add_to_group("tiyanak")
	collision_layer = 4 # Creatures
	collision_mask = 1  # World

	var cfg: Dictionary = HauntingDirector.get_difficulty_config(GameState.current_difficulty)
	speed_mult = float(cfg.get("speed_mult", 1.0))

	nav_agent.path_desired_distance = 0.6
	nav_agent.target_desired_distance = 0.7

	if ResourceLoader.exists("res://assets/audio/sfx/tiyanak_cry.ogg"):
		cry_audio.stream = load("res://assets/audio/sfx/tiyanak_cry.ogg")
	if ResourceLoader.exists("res://assets/audio/sfx/tiyanak_screech.ogg"):
		screech_audio.stream = load("res://assets/audio/sfx/tiyanak_screech.ogg")


func setup_ambush_spots(points: Array[Vector3], player_ref: Node3D) -> void:
	ambush_points = points
	_player = player_ref
	current_spot_index = 0
	state_timer = randf_range(16.0, 26.0)
	_set_state(State.LURE)


func reset_for_night(spawn_pos: Vector3) -> void:
	global_position = spawn_pos
	velocity = Vector3.ZERO
	active_ai = true
	state_timer = randf_range(15.0, 24.0)
	_set_state(State.LURE)


func apply_bawang_repel(duration: float = 14.0) -> void:
	## Garlic ward makes the Tiyanak shriek and flee to the farthest ambush point.
	state_timer = duration
	_set_state(State.FLEE)
	if ResourceLoader.exists("res://assets/audio/sfx/stun_recoil.ogg"):
		screech_audio.stream = load("res://assets/audio/sfx/stun_recoil.ogg")
		screech_audio.play()
	_pick_farthest_spot()


func apply_stun(duration: float) -> void:
	state_timer = duration
	_set_state(State.STUNNED)
	velocity = Vector3.ZERO
	if ResourceLoader.exists("res://assets/audio/sfx/stun_recoil.ogg"):
		screech_audio.stream = load("res://assets/audio/sfx/stun_recoil.ogg")
		screech_audio.play()


func _physics_process(delta: float) -> void:
	if not active_ai:
		return

	if not is_on_floor():
		velocity.y -= gravity * delta

	if not _player:
		var players := get_tree().get_nodes_in_group("player")
		if players.size() > 0:
			_player = players[0] as Node3D

	_update_procedural_anim(delta)

	match state:
		State.STUNNED:
			velocity.x = 0.0
			velocity.z = 0.0
			state_timer -= delta
			if state_timer <= 0.0:
				_set_state(State.LURE)
				state_timer = 16.0
		State.LURE:
			velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 8.0, 0.0, 1.0))
			velocity.z = lerpf(velocity.z, 0.0, clampf(delta * 8.0, 0.0, 1.0))
			_update_crying_lure(delta)
			if _should_ambush_player():
				_enter_chase()
			else:
				state_timer -= delta
				if state_timer <= 0.0 and ambush_points.size() > 1:
					current_spot_index = (current_spot_index + 1 + (randi() % 2)) % ambush_points.size()
					nav_agent.target_position = ambush_points[current_spot_index]
					_set_state(State.RELOCATE)
		State.RELOCATE:
			if _should_ambush_player():
				_enter_chase()
			else:
				_move_along_nav(base_relocate_speed * speed_mult, delta)
				if nav_agent.is_navigation_finished():
					state_timer = randf_range(16.0, 25.0)
					_set_state(State.LURE)
		State.CHASE:
			if _player and not bool(_player.get("input_locked")) and not bool(_player.get("is_hidden")):
				nav_agent.target_position = _player.global_position
				_move_along_nav(base_chase_speed * speed_mult, delta)
				var dist: float = global_position.distance_to(_player.global_position)
				if dist <= catch_distance:
					_catch_player()
				elif dist > 14.5:
					# Give up long chase and slink back to lure
					state_timer = 14.0
					_set_state(State.LURE)
			else:
				state_timer = 14.0
				_set_state(State.LURE)
		State.FLEE:
			_move_along_nav(base_flee_speed * speed_mult, delta)
			state_timer -= delta
			if state_timer <= 0.0:
				state_timer = 18.0
				_set_state(State.LURE)

	move_and_slide()


func _update_crying_lure(delta: float) -> void:
	cry_timer -= delta
	if cry_timer <= 0.0:
		cry_timer = randf_range(3.6, 5.8)
		if cry_audio.stream:
			cry_audio.pitch_scale = randf_range(0.92, 1.1)
			cry_audio.play()


func _should_ambush_player() -> bool:
	if not _player or bool(_player.get("input_locked")) or bool(_player.get("is_hidden")):
		return false
	var dist: float = global_position.distance_to(_player.global_position)
	var effective_trigger: float = ambush_trigger_dist * (0.65 if bool(_player.get("is_crouching")) else 1.0)
	if dist > effective_trigger:
		return false
	var query := PhysicsRayQueryParameters3D.create(eyes_marker.global_position, _player.global_position + Vector3(0.0, 1.0, 0.0), 3)
	query.exclude = [get_rid()]
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	return hit.is_empty() or hit.get("collider") == _player


func _enter_chase() -> void:
	if state != State.CHASE:
		if ResourceLoader.exists("res://assets/audio/sfx/tiyanak_screech.ogg"):
			screech_audio.stream = load("res://assets/audio/sfx/tiyanak_screech.ogg")
			screech_audio.play()
	_set_state(State.CHASE)


func _pick_farthest_spot() -> void:
	if ambush_points.is_empty():
		return
	var best_pos: Vector3 = ambush_points[0]
	var best_dist: float = -1.0
	var ref_pos: Vector3 = _player.global_position if _player else global_position
	for pt in ambush_points:
		var d: float = pt.distance_to(ref_pos)
		if d > best_dist:
			best_dist = d
			best_pos = pt
	nav_agent.target_position = best_pos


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
		velocity.x = lerpf(velocity.x, dir.x * speed, clampf(delta * 10.0, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, dir.z * speed, clampf(delta * 10.0, 0.0, 1.0))
		rotation.y = lerp_angle(rotation.y, atan2(-dir.x, -dir.z), clampf(delta * 9.0, 0.0, 1.0))


func _update_procedural_anim(delta: float) -> void:
	if not visual_root:
		return
	anim_time += delta * (14.0 if state == State.CHASE or state == State.FLEE else 3.5)
	if state == State.STUNNED:
		visual_root.rotation.z = sin(anim_time * 4.0) * 0.2
	elif state == State.CHASE or state == State.FLEE:
		visual_root.position.y = absf(sin(anim_time)) * 0.09
		visual_root.rotation.z = sin(anim_time) * 0.12
	else:
		# Subtle eerie sobbing tremble while luring
		visual_root.position.y = sin(anim_time) * 0.02
		visual_root.rotation.z = sin(anim_time * 0.7) * 0.05


func _catch_player() -> void:
	if not _player:
		return
	active_ai = false
	velocity = Vector3.ZERO
	if ResourceLoader.exists("res://assets/audio/sfx/tiyanak_screech.ogg"):
		screech_audio.stream = load("res://assets/audio/sfx/tiyanak_screech.ogg")
		screech_audio.play()
	if _player.has_method("trigger_caught"):
		_player.call("trigger_caught", creature_id, eyes_marker.global_position)


func _set_state(new_state: State) -> void:
	if state != new_state:
		state = new_state
		state_changed.emit(new_state)

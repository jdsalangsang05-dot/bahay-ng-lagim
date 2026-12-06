extends CharacterBody3D
class_name PlayerController

## First-person stealth controller supporting both PC (Keyboard + Mouse)
## and Mobile (Virtual Joystick + Touch Look + Contextual Buttons).

signal prompt_changed(prompt_text: String)
signal held_item_changed(item_id: String, display_name: String)
signal stamina_changed(ratio: float)
signal state_changed(is_crouching: bool, is_hidden: bool, light_on: bool)
signal status_message(text: String)
signal caught_by_creature(creature_id: String)
signal danger_proximity_changed(intensity: float)

@export var walk_speed: float = 3.6
@export var sprint_speed: float = 5.8
@export var crouch_speed: float = 1.9
@export var gravity: float = 18.0
@export var max_stamina: float = 100.0
@export var stamina_drain_rate: float = 24.0
@export var stamina_regen_rate: float = 15.0

const STAND_HEIGHT: float = 1.75
const CROUCH_HEIGHT: float = 1.05
const STAND_CAM_Y: float = 1.55
const CROUCH_CAM_Y: float = 0.88

@onready var collision_shape: CollisionShape3D = $CollisionShape3D
@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var interact_ray: RayCast3D = $Head/Camera3D/InteractRay
@onready var gasera_holder: Node3D = $Head/Camera3D/GaseraHolder
@onready var gasera_light: SpotLight3D = $Head/Camera3D/GaseraLight
@onready var gasera_fill: OmniLight3D = $Head/Camera3D/GaseraFill
@onready var step_audio: AudioStreamPlayer3D = $StepAudio
@onready var ward_audio: AudioStreamPlayer = $WardAudio
@onready var heartbeat_audio: AudioStreamPlayer = $HeartbeatAudio

var pitch: float = 0.0
var stamina: float = 100.0
var stamina_exhausted: bool = false
var is_crouching: bool = false
var is_hidden: bool = false
var light_on: bool = true
var input_locked: bool = false

var current_hiding_spot: Node = null
var pre_hide_transform: Transform3D
var held_item_id: String = ""
var held_item_name: String = ""
var held_item_scene_path: String = ""

var step_distance_accum: float = 0.0
var bob_time: float = 0.0
var light_flicker_time: float = 0.0
var disorient_timer: float = 0.0
var heartbeat_timer: float = 0.0
var jumpscare_shake_timer: float = 0.0
var gasera_base_pos: Vector3 = Vector3(0.28, -0.34, -0.45)

# Mobile virtual inputs fed by GameHUD
var touch_move_vec: Vector2 = Vector2.ZERO
var touch_sprint: bool = false

var _last_prompt: String = ""


func _ready() -> void:
	add_to_group("player")
	stamina = max_stamina
	if step_audio and ResourceLoader.exists("res://assets/audio/sfx/footstep.ogg"):
		step_audio.stream = load("res://assets/audio/sfx/footstep.ogg")
	if ward_audio and ResourceLoader.exists("res://assets/audio/sfx/ward_use.ogg"):
		ward_audio.stream = load("res://assets/audio/sfx/ward_use.ogg")
	if heartbeat_audio and ResourceLoader.exists("res://assets/audio/sfx/heartbeat.ogg"):
		heartbeat_audio.stream = load("res://assets/audio/sfx/heartbeat.ogg")
	if gasera_holder:
		gasera_base_pos = gasera_holder.position
	_update_light_visuals()
	state_changed.emit(is_crouching, is_hidden, light_on)
	stamina_changed.emit(1.0)
	held_item_changed.emit("", "")


func capture_mouse_if_desktop() -> void:
	if not GameState.is_mobile_platform() and not input_locked:
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func release_mouse() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _unhandled_input(event: InputEvent) -> void:
	if input_locked:
		return

	if event is InputEventMouseMotion and Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
		apply_look_delta(event.relative * GameState.mouse_sensitivity)
	elif event is InputEventMouseButton and event.pressed and not GameState.is_mobile_platform():
		if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
			Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			return

	if event.is_action_pressed("crouch"):
		toggle_crouch()
	elif event.is_action_pressed("toggle_light"):
		toggle_light()
	elif event.is_action_pressed("interact"):
		trigger_interact()
	elif event.is_action_pressed("drop_item"):
		trigger_drop_item()
	elif event.is_action_pressed("use_item"):
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED or GameState.is_mobile_platform():
			trigger_use_item()


func apply_look_delta(delta_rad: Vector2) -> void:
	if input_locked:
		return
	var invert_sign: float = -1.0 if disorient_timer > 0.0 else 1.0
	if is_hidden:
		# Subtle peek rotation while hidden inside aparador/bed
		head.rotation.y = clampf(head.rotation.y - delta_rad.x * 0.6 * invert_sign, deg_to_rad(-35.0), deg_to_rad(35.0))
	else:
		rotate_y(-delta_rad.x * invert_sign)
		head.rotation.y = 0.0
	pitch = clampf(pitch - delta_rad.y * invert_sign, deg_to_rad(-78.0), deg_to_rad(78.0))
	camera.rotation.x = pitch


func _physics_process(delta: float) -> void:
	_update_light_flicker(delta)
	_update_danger_heartbeat(delta)
	if disorient_timer > 0.0:
		disorient_timer = maxf(0.0, disorient_timer - delta)

	if input_locked:
		velocity = Vector3.ZERO
		if jumpscare_shake_timer > 0.0:
			jumpscare_shake_timer = maxf(0.0, jumpscare_shake_timer - delta)
			camera.h_offset = randf_range(-0.11, 0.11)
			camera.v_offset = randf_range(-0.11, 0.11)
			camera.fov = lerpf(camera.fov, 54.0, clampf(delta * 10.0, 0.0, 1.0))
		else:
			camera.h_offset = 0.0
			camera.v_offset = 0.0
		return

	if is_hidden:
		velocity = Vector3.ZERO
		_update_prompt("Press [E] / Exit to leave hiding spot")
		return

	_handle_movement(delta)
	_update_crouch_shape(delta)
	_update_interaction_ray()


func _handle_movement(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= gravity * delta

	var input_dir := Vector2.ZERO
	if touch_move_vec.length() > 0.05:
		input_dir = touch_move_vec.limit_length(1.0)
	else:
		input_dir = Input.get_vector("move_left", "move_right", "move_forward", "move_back")

	var wants_sprint: bool = (Input.is_action_pressed("sprint") or touch_sprint) and not is_crouching and input_dir.length() > 0.2
	var is_sprinting: bool = wants_sprint and not stamina_exhausted and stamina > 0.0

	if is_sprinting:
		stamina = maxf(0.0, stamina - stamina_drain_rate * delta)
		if stamina <= 1.0:
			stamina_exhausted = true
	else:
		stamina = minf(max_stamina, stamina + stamina_regen_rate * delta)
		if stamina_exhausted and stamina >= 25.0:
			stamina_exhausted = false
	stamina_changed.emit(stamina / max_stamina)

	var target_speed: float = walk_speed
	if is_crouching:
		target_speed = crouch_speed
	elif is_sprinting:
		target_speed = sprint_speed

	var move_dir: Vector3 = (transform.basis * Vector3(input_dir.x, 0.0, input_dir.y)).normalized()
	if move_dir.length() > 0.01:
		velocity.x = lerpf(velocity.x, move_dir.x * target_speed, clampf(delta * 12.0, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, move_dir.z * target_speed, clampf(delta * 12.0, 0.0, 1.0))
	else:
		velocity.x = lerpf(velocity.x, 0.0, clampf(delta * 14.0, 0.0, 1.0))
		velocity.z = lerpf(velocity.z, 0.0, clampf(delta * 14.0, 0.0, 1.0))

	move_and_slide()

	# Footsteps, head bob & sound propagation
	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	if is_on_floor() and horiz_speed > 0.35:
		step_distance_accum += horiz_speed * delta
		bob_time += delta * (11.0 if is_sprinting else (6.0 if is_crouching else 8.5))
		var step_interval: float = 1.65 if is_sprinting else (2.1 if is_crouching else 1.85)
		if step_distance_accum >= step_interval:
			step_distance_accum = 0.0
			_play_footstep(is_sprinting)
	else:
		step_distance_accum = 0.0


func _play_footstep(is_sprinting: bool) -> void:
	if step_audio and step_audio.stream:
		step_audio.pitch_scale = randf_range(0.88, 1.12)
		step_audio.volume_db = -14.0 if is_crouching else (-4.0 if is_sprinting else -9.0)
		step_audio.play()

	if is_sprinting:
		HauntingDirector.emit_noise(global_position, 13.5, 1.0, "player_sprint")
	elif not is_crouching:
		HauntingDirector.emit_noise(global_position, 6.0, 0.5, "player_walk")


func _update_crouch_shape(delta: float) -> void:
	var cap := collision_shape.shape as CapsuleShape3D
	if cap:
		var target_h: float = CROUCH_HEIGHT if is_crouching else STAND_HEIGHT
		cap.height = lerpf(cap.height, target_h, clampf(delta * 10.0, 0.0, 1.0))
		collision_shape.position.y = cap.height * 0.5

	var base_cam_y: float = CROUCH_CAM_Y if is_crouching else STAND_CAM_Y
	var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
	var bob_offset: float = sin(bob_time) * (0.04 if horiz_speed > 0.4 else 0.0)
	head.position.y = lerpf(head.position.y, base_cam_y + bob_offset, clampf(delta * 10.0, 0.0, 1.0))


func _update_light_flicker(delta: float) -> void:
	if gasera_holder:
		var target_y: float = gasera_base_pos.y if light_on else (gasera_base_pos.y - 0.14)
		var horiz_speed: float = Vector2(velocity.x, velocity.z).length()
		var sway_x: float = cos(bob_time * 0.5) * (0.018 if horiz_speed > 0.35 else 0.003)
		var sway_y: float = sin(bob_time) * (0.016 if horiz_speed > 0.35 else 0.004)
		gasera_holder.position.x = lerpf(gasera_holder.position.x, gasera_base_pos.x + sway_x, clampf(delta * 8.0, 0.0, 1.0))
		gasera_holder.position.y = lerpf(gasera_holder.position.y, target_y + sway_y, clampf(delta * 8.0, 0.0, 1.0))
	if not light_on:
		return
	light_flicker_time += delta * 7.5
	var flicker: float = 1.0 + sin(light_flicker_time) * 0.04 + sin(light_flicker_time * 2.9) * 0.03
	gasera_light.light_energy = 3.4 * flicker
	gasera_fill.light_energy = 0.75 * flicker


func _update_danger_heartbeat(delta: float) -> void:
	if input_locked:
		danger_proximity_changed.emit(0.0)
		return
	var closest: float = 999.0
	for creature in get_tree().get_nodes_in_group("creatures"):
		if creature is Node3D:
			closest = minf(closest, global_position.distance_to(creature.global_position))
	var danger: float = clampf(1.0 - ((closest - 2.0) / 10.0), 0.0, 1.0)
	danger_proximity_changed.emit(danger)
	if danger > 0.15 and heartbeat_audio and heartbeat_audio.stream:
		heartbeat_timer -= delta
		if heartbeat_timer <= 0.0:
			heartbeat_timer = lerpf(0.95, 0.42, danger)
			heartbeat_audio.volume_db = lerpf(-22.0, -4.0, danger)
			heartbeat_audio.play()


func _update_light_visuals() -> void:
	if gasera_light:
		gasera_light.visible = light_on
	if gasera_fill:
		gasera_fill.visible = light_on


func toggle_crouch() -> void:
	if is_hidden or input_locked:
		return
	is_crouching = not is_crouching
	state_changed.emit(is_crouching, is_hidden, light_on)


func toggle_light() -> void:
	if input_locked:
		return
	light_on = not light_on
	_update_light_visuals()
	state_changed.emit(is_crouching, is_hidden, light_on)


func _update_interaction_ray() -> void:
	if interact_ray.is_colliding():
		var collider: Object = interact_ray.get_collider()
		if collider and collider.has_method("get_prompt"):
			_update_prompt(str(collider.call("get_prompt", self)))
			return
	_update_prompt("")


func _update_prompt(text: String) -> void:
	if text != _last_prompt:
		_last_prompt = text
		prompt_changed.emit(text)


func trigger_interact() -> void:
	if input_locked:
		return
	if is_hidden:
		exit_hiding_spot()
		return
	if interact_ray.is_colliding():
		var collider: Object = interact_ray.get_collider()
		if collider and collider.has_method("interact"):
			collider.call("interact", self)


func enter_hiding_spot(spot: Node, hide_transform: Transform3D, spot_id: String) -> void:
	if is_hidden:
		return
	pre_hide_transform = global_transform
	current_hiding_spot = spot
	is_hidden = true
	is_crouching = false
	collision_shape.disabled = true
	global_transform = hide_transform
	head.position.y = 0.0
	head.rotation.y = 0.0
	pitch = 0.0
	camera.rotation.x = 0.0
	if light_on:
		light_on = false
		_update_light_visuals()

	var suspicion: float = HauntingDirector.record_hiding_spot_use(spot_id)
	if suspicion >= 0.55:
		status_message.emit("You've hidden here often... something senses your scent.")
	state_changed.emit(is_crouching, is_hidden, light_on)


func exit_hiding_spot() -> void:
	if not is_hidden:
		return
	is_hidden = false
	current_hiding_spot = null
	global_transform = pre_hide_transform
	collision_shape.disabled = false
	head.rotation.y = 0.0
	head.position.y = STAND_CAM_Y
	HauntingDirector.emit_noise(global_position, 4.0, 0.35, "hide_exit")
	state_changed.emit(is_crouching, is_hidden, light_on)


func pickup_item(item_id: String, display_name: String, scene_path: String) -> bool:
	if held_item_id != "":
		trigger_drop_item()
	held_item_id = item_id
	held_item_name = display_name
	held_item_scene_path = scene_path
	held_item_changed.emit(held_item_id, held_item_name)
	status_message.emit("Picked up: " + display_name)
	return true


func consume_held_item() -> void:
	held_item_id = ""
	held_item_name = ""
	held_item_scene_path = ""
	held_item_changed.emit("", "")


func has_item(item_id: String) -> bool:
	return held_item_id == item_id


func trigger_drop_item() -> void:
	if is_hidden or input_locked or held_item_id == "":
		return
	var item_scene: PackedScene = load("res://scenes/world/pickup_item.tscn") as PackedScene
	if item_scene:
		var dropped: Node3D = item_scene.instantiate() as Node3D
		get_tree().current_scene.add_child(dropped)
		var drop_pos: Vector3 = camera.global_position + (-camera.global_transform.basis.z * 0.9)
		dropped.global_position = drop_pos
		if dropped.has_method("configure"):
			dropped.call("configure", held_item_id, held_item_name)
		if dropped is RigidBody3D:
			dropped.linear_velocity = -camera.global_transform.basis.z * 2.2 + Vector3(0.0, 0.5, 0.0)
	# Dropping items makes loud noise (signature Granny tension!)
	HauntingDirector.emit_noise(global_position, 16.0, 1.0, "item_drop")
	status_message.emit("Dropped " + held_item_name + " (loud noise!)")
	consume_held_item()


func trigger_use_item() -> void:
	if is_hidden or input_locked or held_item_id == "":
		return
	match held_item_id:
		"buntot_pagi":
			_use_buntot_pagi()
		"asin":
			_use_asin_ward()
		"bawang":
			_use_bawang_ward()
		_:
			status_message.emit("Use %s on a matching lock or ritual spot." % held_item_name)


func _use_buntot_pagi() -> void:
	if ward_audio and ward_audio.stream:
		ward_audio.play()
	var hit_any: bool = false
	for creature in get_tree().get_nodes_in_group("creatures"):
		if creature is Node3D and creature.has_method("apply_stun"):
			var dist: float = global_position.distance_to(creature.global_position)
			var dir_to: Vector3 = (creature.global_position - camera.global_position).normalized()
			var facing: float = (-camera.global_transform.basis.z).dot(dir_to)
			if dist <= 4.5 and facing > 0.45:
				creature.call("apply_stun", 7.0)
				hit_any = true
	HauntingDirector.emit_noise(global_position, 10.0, 0.8, "buntot_pagi")
	if hit_any:
		status_message.emit("Buntot Pagi struck the creature! Run!")
	else:
		status_message.emit("Whipped Buntot Pagi — too far from any creature.")


func _use_bawang_ward() -> void:
	if ward_audio and ward_audio.stream:
		ward_audio.play()
	var repelled_tiyanak: bool = false
	var flinched_other: bool = false
	for creature in get_tree().get_nodes_in_group("creatures"):
		if creature is Node3D:
			var dist: float = global_position.distance_to(creature.global_position)
			if creature.has_method("apply_bawang_repel") and dist <= 9.0:
				creature.call("apply_bawang_repel", 14.0)
				repelled_tiyanak = true
			elif creature.has_method("apply_stun") and dist <= 3.8:
				creature.call("apply_stun", 3.5)
				flinched_other = true
	if repelled_tiyanak:
		status_message.emit("Bawang (Garlic) drove the Tiyanak shrieking into the dark!")
		consume_held_item()
	elif flinched_other:
		status_message.emit("The pungent Bawang briefly staggered the stalker!")
		consume_held_item()
	else:
		status_message.emit("No creature close enough — keep holding your Bawang.")


func _use_asin_ward() -> void:
	## Places a protective rock-salt ward on the floor ahead of the player (consumes item only if used on gate; here we let salt pouch have a ward placement or gate seal).
	var ward_script: Script = load("res://scripts/world/salt_ward.gd") as Script
	if ward_script:
		var ward: Node3D = Area3D.new()
		ward.set_script(ward_script)
		get_tree().current_scene.add_child(ward)
		var place_pos: Vector3 = global_position + (-transform.basis.z * 1.4)
		place_pos.y = global_position.y + 0.05
		ward.global_position = place_pos
		status_message.emit("Poured Asin (Rock Salt) ward! Creatures recoil from it.")
		consume_held_item()


func apply_disorientation(seconds: float) -> void:
	disorient_timer = maxf(disorient_timer, seconds)
	status_message.emit("Naliligaw... the Kapre's smoke clouds your senses!")


func get_visibility_range() -> float:
	if is_hidden:
		return 0.0
	if light_on:
		return 17.0
	return 6.5 if is_crouching else 10.0


func trigger_caught(creature_id: String, creature_head_pos: Vector3) -> void:
	if input_locked:
		return
	if is_hidden:
		exit_hiding_spot()
	input_locked = true
	jumpscare_shake_timer = 0.68
	look_at(Vector3(creature_head_pos.x, global_position.y, creature_head_pos.z), Vector3.UP)
	caught_by_creature.emit(creature_id)


func reset_for_night(spawn_transform: Transform3D) -> void:
	if is_hidden:
		is_hidden = false
		current_hiding_spot = null
		collision_shape.disabled = false
	global_transform = spawn_transform
	velocity = Vector3.ZERO
	pitch = 0.0
	jumpscare_shake_timer = 0.0
	camera.h_offset = 0.0
	camera.v_offset = 0.0
	camera.fov = 72.0
	head.rotation.y = 0.0
	head.position.y = STAND_CAM_Y
	camera.rotation.x = 0.0
	stamina = max_stamina
	stamina_exhausted = false
	is_crouching = false
	light_on = true
	_update_light_visuals()
	input_locked = false
	state_changed.emit(is_crouching, is_hidden, light_on)
	stamina_changed.emit(1.0)
	capture_mouse_if_desktop()

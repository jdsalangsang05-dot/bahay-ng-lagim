extends Node3D

## Main Level Controller for Bahay ng Lagim: Bago Mag-Umaga (Phase 4 Full Folklore Build).
## Orchestrates:
## - Full randomized folklore roster by difficulty (Aswang, Tiyanak, Manananggal + Torso, Kapre, Duwende)
## - All 3 Escape Routes (Tarangkahan Main Gate, Back Shed Lumang Tricycle, Santo Altar Orasyon)
## - Dynamic storm lightning, Alulong/Haunting Director scares, jumpscares, and graphics quality scaling.

@onready var world_env: WorldEnvironment = $WorldEnvironment
@onready var moon_light: DirectionalLight3D = $MoonLight
@onready var nav_region: NavigationRegion3D = $NavWorld
@onready var interactables_root: Node3D = $Interactables
@onready var items_root: Node3D = $Items
@onready var creatures_root: Node3D = $Creatures
@onready var player: PlayerController = $Player
@onready var hud: Node = $GameHUD
@onready var ambient_audio: AudioStreamPlayer = $AmbientAudio

var house_builder: BahayHouseBuilder = null
var spawned_creatures: Array[Dictionary] = []
var sfx_event_audio: AudioStreamPlayer = null
var base_moon_energy: float = 0.35
var lightning_timer: float = 24.0
var duwende_timer: float = 42.0


func _ready() -> void:
	if not GameState.run_active:
		GameState.start_new_run(GameState.current_difficulty)

	sfx_event_audio = AudioStreamPlayer.new()
	add_child(sfx_event_audio)

	_apply_difficulty_atmosphere()
	apply_graphics_quality()

	house_builder = BahayHouseBuilder.new()
	house_builder.name = "HouseBuilder"
	add_child(house_builder)
	house_builder.build_house(nav_region, interactables_root)

	_bake_runtime_navmesh()
	house_builder.spawn_randomized_items(items_root)

	# Wire all 3 Escape Routes
	if house_builder.escape_gate:
		house_builder.escape_gate.locks_updated.connect(_on_gate_locks_updated)
		house_builder.escape_gate.player_escaped.connect(_on_player_escaped)
	if house_builder.vehicle_escape:
		house_builder.vehicle_escape.parts_updated.connect(_on_vehicle_parts_updated)
		house_builder.vehicle_escape.player_escaped.connect(_on_player_escaped)
	if house_builder.altar_ritual:
		house_builder.altar_ritual.pages_updated.connect(_on_orasyon_pages_updated)
		house_builder.altar_ritual.player_escaped.connect(_on_player_escaped)

	player.caught_by_creature.connect(_on_player_caught)
	player.reset_for_night(Transform3D(Basis.IDENTITY, house_builder.player_spawn_pos))

	if hud and hud.has_method("bind_player"):
		hud.call("bind_player", player)
	if hud and hud.has_method("bind_level"):
		hud.call("bind_level", self)
	HauntingDirector.haunt_event_triggered.connect(_on_haunt_event)

	_spawn_folklore_roster()

	if ResourceLoader.exists("res://assets/audio/sfx/ambient_night.ogg"):
		var stream: AudioStream = load("res://assets/audio/sfx/ambient_night.ogg")
		if stream is AudioStreamOggVorbis:
			stream.loop = true
		ambient_audio.stream = stream
		ambient_audio.volume_db = -13.0
		ambient_audio.play()

	if hud and hud.has_method("show_night_banner"):
		hud.call("show_night_banner", GameState.current_night, GameState.max_nights)


func _process(delta: float) -> void:
	if not GameState.run_active:
		return
	lightning_timer -= delta
	if lightning_timer <= 0.0:
		lightning_timer = randf_range(26.0, 48.0)
		_trigger_storm_lightning()

	if GameState.active_creatures.has("duwende"):
		duwende_timer -= delta
		if duwende_timer <= 0.0:
			duwende_timer = randf_range(38.0, 62.0)
			_trigger_duwende_mischief()


func apply_graphics_quality() -> void:
	var q: String = GameState.graphics_quality
	var shadows_on: bool = q != "low"
	if moon_light:
		moon_light.shadow_enabled = q == "high"
	if player and player.gasera_light:
		player.gasera_light.shadow_enabled = shadows_on
	if world_env and world_env.environment:
		world_env.environment.fog_enabled = q != "low"


func _trigger_storm_lightning() -> void:
	if not moon_light:
		return
	moon_light.light_energy = 2.6
	if ResourceLoader.exists("res://assets/audio/sfx/thunder.ogg"):
		sfx_event_audio.stream = load("res://assets/audio/sfx/thunder.ogg")
		sfx_event_audio.volume_db = -7.0
		sfx_event_audio.play()
	await get_tree().create_timer(0.11).timeout
	if not is_inside_tree():
		return
	moon_light.light_energy = base_moon_energy
	await get_tree().create_timer(0.09).timeout
	if not is_inside_tree():
		return
	moon_light.light_energy = 1.9
	await get_tree().create_timer(0.14).timeout
	if is_inside_tree() and moon_light:
		moon_light.light_energy = base_moon_energy


func _trigger_duwende_mischief() -> void:
	## Duwende trickster relocates one unattended world item to another room!
	var items := items_root.get_children()
	if items.is_empty():
		return
	var candidates: Array[Node3D] = []
	for child in items:
		if child is Node3D and player.global_position.distance_to(child.global_position) > 6.5:
			candidates.append(child)
	if candidates.is_empty():
		return
	var picked: Node3D = candidates[randi() % candidates.size()]
	var drop_spots: Array[Vector3] = [
		Vector3(-6.8, 1.2, -3.2), # Parlor table
		Vector3(8.2, 1.2, -4.6),  # Kusina counter
		Vector3(-3.0, -2.2, 5.8), # Silong crate
		Vector3(1.2, 4.1, 6.0),   # Azotea
	]
	picked.global_position = drop_spots[randi() % drop_spots.size()]
	if ResourceLoader.exists("res://assets/audio/sfx/duwende_giggle.ogg"):
		sfx_event_audio.stream = load("res://assets/audio/sfx/duwende_giggle.ogg")
		sfx_event_audio.volume_db = -6.0
		sfx_event_audio.play()
	if hud and hud.has_method("show_status_toast"):
		hud.call("show_status_toast", "A faint mischievous giggle echoes... a Duwende moved an item!")


func _apply_difficulty_atmosphere() -> void:
	var cfg: Dictionary = HauntingDirector.get_difficulty_config(GameState.current_difficulty)
	var darkness: float = float(cfg.get("darkness_level", 0.6))

	if world_env and world_env.environment:
		var env: Environment = world_env.environment
		env.ambient_light_energy = lerpf(0.32, 0.04, darkness)
		env.fog_density = lerpf(0.018, 0.06, darkness)
	base_moon_energy = lerpf(0.55, 0.14, darkness)
	if moon_light:
		moon_light.light_energy = base_moon_energy


func _bake_runtime_navmesh() -> void:
	var nav_mesh := NavigationMesh.new()
	nav_mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	nav_mesh.geometry_collision_mask = 1
	nav_mesh.cell_size = 0.25
	nav_mesh.cell_height = 0.25
	nav_mesh.agent_radius = 0.5
	nav_mesh.agent_height = 2.0
	nav_mesh.agent_max_climb = 0.5
	nav_mesh.agent_max_slope = 45.0
	nav_region.navigation_mesh = nav_mesh
	nav_region.bake_navigation_mesh(false)


func _spawn_folklore_roster() -> void:
	spawned_creatures.clear()
	var roster: Array[String] = GameState.active_creatures

	# 1. Aswang / Tiktik
	if roster.has("aswang"):
		var aswang_scene: PackedScene = load("res://scenes/creatures/aswang.tscn") as PackedScene
		if aswang_scene:
			var aswang: Node3D = aswang_scene.instantiate() as Node3D
			creatures_root.add_child(aswang)
			aswang.global_position = house_builder.aswang_spawn_pos
			if aswang.has_method("setup_patrol"):
				aswang.call("setup_patrol", house_builder.patrol_waypoints, player)
			spawned_creatures.append({"node": aswang, "spawn": house_builder.aswang_spawn_pos})

	# 2. Tiyanak
	if roster.has("tiyanak"):
		var tiyanak_scene: PackedScene = load("res://scenes/creatures/tiyanak.tscn") as PackedScene
		if tiyanak_scene:
			var tiyanak: Node3D = tiyanak_scene.instantiate() as Node3D
			creatures_root.add_child(tiyanak)
			tiyanak.global_position = house_builder.tiyanak_spawn_pos
			if tiyanak.has_method("setup_ambush_spots"):
				tiyanak.call("setup_ambush_spots", house_builder.tiyanak_ambush_spots, player)
			spawned_creatures.append({"node": tiyanak, "spawn": house_builder.tiyanak_spawn_pos})

	# 3. Manananggal + Hidden Lower Torso
	if roster.has("manananggal"):
		var man_scene: PackedScene = load("res://scenes/creatures/manananggal.tscn") as PackedScene
		if man_scene:
			var man: Node3D = man_scene.instantiate() as Node3D
			creatures_root.add_child(man)
			var start_flight: Vector3 = house_builder.manananggal_flight_points[0]
			man.global_position = start_flight
			if man.has_method("setup_flight_path"):
				man.call("setup_flight_path", house_builder.manananggal_flight_points, player)
			spawned_creatures.append({"node": man, "spawn": start_flight})
			house_builder.spawn_manananggal_torso(interactables_root)

	# 4. Kapre in the Balete Tree
	if roster.has("kapre"):
		var kapre_scene: PackedScene = load("res://scenes/creatures/kapre.tscn") as PackedScene
		if kapre_scene:
			var kapre: Node3D = kapre_scene.instantiate() as Node3D
			creatures_root.add_child(kapre)
			kapre.global_position = house_builder.kapre_perch_pos
			kapre.rotation_degrees = Vector3(0.0, 145.0, 0.0)
			if kapre.has_method("setup_guardian"):
				kapre.call("setup_guardian", player)
			spawned_creatures.append({"node": kapre, "spawn": house_builder.kapre_perch_pos})


func _on_gate_locks_updated(chains_cut: bool, seal_broken: bool, padlock_open: bool) -> void:
	if hud and hud.has_method("update_gate_objectives"):
		hud.call("update_gate_objectives", chains_cut, seal_broken, padlock_open)


func _on_vehicle_parts_updated(done_count: int, total_count: int) -> void:
	if hud and hud.has_method("update_vehicle_objectives"):
		hud.call("update_vehicle_objectives", done_count, total_count)


func _on_orasyon_pages_updated(placed_count: int, required_count: int) -> void:
	if hud and hud.has_method("update_orasyon_objectives"):
		hud.call("update_orasyon_objectives", placed_count, required_count)


func _on_player_caught(creature_id: String) -> void:
	if hud and hud.has_method("trigger_jumpscare_flash"):
		hud.call("trigger_jumpscare_flash")
	# Brief violent jumpscare hold before night transition or Game Over
	await get_tree().create_timer(0.68).timeout
	if not is_inside_tree():
		return

	var has_nights_left: bool = GameState.on_player_caught(creature_id)
	if has_nights_left:
		if hud and hud.has_method("show_caught_transition"):
			hud.call("show_caught_transition", GameState.current_night, GameState.max_nights)
		await get_tree().create_timer(2.2).timeout
		if not is_inside_tree():
			return
		player.reset_for_night(Transform3D(Basis.IDENTITY, house_builder.player_spawn_pos))
		for entry in spawned_creatures:
			var c: Node = entry["node"]
			if is_instance_valid(c) and c.has_method("reset_for_night"):
				c.call("reset_for_night", entry["spawn"])
	else:
		player.release_mouse()
		if hud and hud.has_method("show_game_over"):
			hud.call("show_game_over", creature_id)


func _on_player_escaped(route_id: String) -> void:
	player.input_locked = true
	player.release_mouse()
	for entry in spawned_creatures:
		var c: Node = entry["node"]
		if is_instance_valid(c):
			c.set("active_ai", false)
	if route_id == "orasyon" and moon_light:
		# Golden dawn breaks across the Bahay na Bato!
		moon_light.light_color = Color(1.0, 0.86, 0.55)
		moon_light.light_energy = 2.8
	var elapsed: int = maxi(1, int(round(Time.get_unix_time_from_system() - GameState.run_start_unix)))
	GameState.end_run("escaped", route_id)
	if hud and hud.has_method("show_victory"):
		hud.call("show_victory", route_id, elapsed)


func _on_haunt_event(event_id: String, _meta: Dictionary) -> void:
	if not hud or not hud.has_method("show_status_toast"):
		return
	match event_id:
		"alulong_dog_howl":
			if ResourceLoader.exists("res://assets/audio/sfx/alulong.ogg"):
				sfx_event_audio.stream = load("res://assets/audio/sfx/alulong.ogg")
				sfx_event_audio.volume_db = -8.0
				sfx_event_audio.play()
			hud.call("show_status_toast", "A distant dog howls into the night... (Alulong)")
		"capiz_window_rattle":
			hud.call("show_status_toast", "The capiz windows rattle violently against the storm.")
		"brownout_surge", "lamp_flicker":
			hud.call("show_status_toast", "A sudden chill dims your gasera flame...")
			if player and player.light_on:
				player.toggle_light()
				await get_tree().create_timer(1.6).timeout
				if is_instance_valid(player) and not player.is_hidden and not player.light_on:
					player.toggle_light()
		"phantom_footsteps_upstairs":
			hud.call("show_status_toast", "Heavy footsteps pace somewhere above you...")
		"distant_whisper":
			hud.call("show_status_toast", "A faint whisper drifts through the sala: 'Tabi-tabi po...'")
